import 'dart:math' as math;

import 'package:http/http.dart' show ClientException;
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart' show Database;
import 'package:uuid/uuid.dart';

import '../../db/database_helper.dart';
import '../../models/bill_totals.dart' show roundMoney;
import '../../models/party.dart';
import '../../models/product.dart';
import '../../models/sale_quantity.dart';
import '../../utils/money.dart';
import '../api/api_client.dart' show ApiException;
import 'assist.dart';
import 'item_match.dart';

/// What one tool call produced: the result for the model, an optional card for
/// the chat (shown only when the answer lists its call id), and for
/// `propose_bill` the items asked for, with the ones that are already sure.
class ToolOutcome {
  final ToolResult result;
  final Json? card;
  final BillItems? bill;
  const ToolOutcome(this.result, {this.card, this.bill});

  /// Every item is matched, so the merchant may open the draft in checkout.
  Map<AssistAdd, Product>? get draft =>
      bill == null || bill!.ask.isNotEmpty ? null : bill!.lines;
}

String _qty(num v) => NumberFormat('0.###', 'en_IN').format(v);

/// The items of one proposed bill and what they matched so far.
class BillItems {
  final List<AssistAdd> ops;
  final Map<AssistAdd, Product> lines;

  /// Items with something similar in the catalog. The rest were not found.
  final Set<AssistAdd> similar;
  const BillItems(this.ops, this.lines, this.similar);

  factory BillItems.match(List<AssistAdd> ops, ItemMatcher matcher) {
    final found = {for (final op in ops) op: matcher.find(op)};
    return BillItems(
      ops,
      {for (final e in found.entries) e.key: ?e.value.sure},
      {
        for (final e in found.entries)
          if (e.value.options.isNotEmpty) e.key,
      },
    );
  }

  /// Items the merchant still has to choose.
  List<AssistAdd> get ask => [
    for (final op in ops)
      if (!lines.containsKey(op)) op,
  ];

  BillItems pick(Map<AssistAdd, Product> chosen) => BillItems(ops, {
    for (final op in ops) op: ?(chosen[op] ?? lines[op]),
  }, similar);

  double get total => lines.entries.fold(
    0,
    (sum, e) => sum + e.value.sellingPrice * e.key.quantity,
  );

  Json card() => {
    'kind': 'bill',
    'title': ops.first.customerName ?? 'Walk-in',
    'rows': [for (final op in ops) _row(op, lines[op])],
    if (ask.isEmpty) 'total': rupees(total),
  };

  Json _row(AssistAdd op, Product? p) => {
    'name': p?.name ?? op.mention,
    'detail':
        '${_qty(op.quantity)} ${p?.unit ?? (op.unit == 'catalog' ? '' : op.unit)} · “${op.mention}”'
            .trim(),
    'value': p != null
        ? rupees(op.quantity * p.sellingPrice)
        : similar.contains(op)
        ? 'Choose item'
        : 'Not found',
    'warn': p == null,
  };
}

class _Invalid implements Exception {
  final String reason;
  const _Invalid(this.reason);
}

/// Read-only shop tools for Storely AI chat (docs/AI_CHAT_CONTRACT.md §4).
///
/// Every tool runs against this phone's SQLite for the captured [scope] only.
/// Nothing here writes: no bills, stock, parties or payments. The local role
/// is enforced again here even though the server already filters tools.
class AssistTools {
  final DatabaseHelper db;
  final CheckoutScope scope;
  final bool admin;
  final DateTime Function() now;

  /// Throws when the account, shop or role changed since [scope] was captured.
  final Future<void> Function() check;

  AssistTools(
    this.db,
    this.scope, {
    required this.admin,
    DateTime Function()? now,
    Future<void> Function()? check,
  }) : now = now ?? DateTime.now,
       check = check ?? _noCheck;

  static Future<void> _noCheck() async {}

  static const staffTools = {'low_stock', 'search_products', 'propose_bill'};
  static const ownerTools = {
    ...staffTools,
    'sales_summary',
    'sales_by_day',
    'top_items',
    'customer_dues',
    'supplier_dues',
    'customer_activity',
    'list_bills',
    'purchases_summary',
    'profit_summary',
    'inventory_overview',
  };

  /// Progress text while a tool runs.
  static String label(String tool) => switch (tool) {
    'low_stock' || 'inventory_overview' => 'Checking stock…',
    'search_products' => 'Looking up items…',
    'sales_summary' || 'sales_by_day' => 'Adding up your sales…',
    'top_items' => 'Reading what sold…',
    'customer_dues' || 'supplier_dues' => 'Checking balances…',
    'customer_activity' => 'Checking the customer…',
    'list_bills' => 'Finding bills…',
    'purchases_summary' => 'Reading purchases…',
    'profit_summary' => 'Working out profit…',
    'propose_bill' => 'Matching your items…',
    _ => 'Checking Storely…',
  };

  Future<ToolOutcome> run(ToolCall call) async {
    ToolOutcome error(String reason) => ToolOutcome(
      ToolResult(call.callId, call.name, {'error': reason}, isError: true),
    );
    if (!ownerTools.contains(call.name)) return error('Unknown tool');
    if (!admin && !staffTools.contains(call.name)) {
      return error('Not allowed for this staff role');
    }
    try {
      await check();
      final a = call.arguments;
      final (result, card, bill) = switch (call.name) {
        'low_stock' => await _lowStock(_limit(a)),
        'search_products' => await _searchProducts(
          _text(a, 'query', required: true)!,
          AssistAdd.readNames(a['names']),
          _limit(a),
        ),
        'sales_summary' => await _salesSummary(_range(a)),
        'sales_by_day' => await _salesByDay(_range(a)),
        'top_items' => await _topItems(
          _range(a),
          _choice(a, 'by', {'quantity', 'revenue'}, 'quantity'),
          _choice(a, 'order', {'top', 'bottom'}, 'top'),
          _limit(a),
        ),
        'customer_dues' => await _dues(
          PartyType.customer,
          _text(a, 'name'),
          _limit(a),
        ),
        'supplier_dues' => await _dues(
          PartyType.supplier,
          _text(a, 'name'),
          _limit(a),
        ),
        'customer_activity' => await _customerActivity(
          _text(a, 'name', required: true)!,
          _range(a, optional: true),
        ),
        'list_bills' => await _listBills(
          _range(a),
          _text(a, 'customer'),
          _choice(a, 'status', {'all', 'unpaid', 'paid'}, 'all'),
          _limit(a),
        ),
        'purchases_summary' => await _purchases(
          _range(a),
          _text(a, 'supplier'),
        ),
        'profit_summary' => await _profit(_range(a)),
        'inventory_overview' => await _inventory(),
        'propose_bill' => await _proposeBill(a),
        _ => throw const _Invalid('Unknown tool'),
      };
      await check();
      return ToolOutcome(
        ToolResult(call.callId, call.name, {
          ...result,
          'source': 'phone',
          'as_of': now().toIso8601String(),
        }),
        card: card,
        bill: bill,
      );
    } on _Invalid catch (e) {
      return error(e.reason);
    }
  }

  // ── Argument validation ──

  static final _date = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  int _limit(Json a) {
    final raw = a['limit'];
    if (raw == null) return 10;
    final value = raw is num
        ? raw
        : raw is String
        ? num.tryParse(raw)
        : null;
    if (value == null || value != value.roundToDouble()) {
      throw const _Invalid('limit must be a whole number');
    }
    if (value < 1 || value > 50) {
      throw const _Invalid('limit must be 1 to 50');
    }
    return value.toInt();
  }

  String? _text(Json a, String key, {bool required = false}) {
    final raw = a[key];
    if (raw == null || (raw is String && raw.trim().isEmpty)) {
      if (required) throw _Invalid('$key is required');
      return null;
    }
    if (raw is! String || raw.trim().length > 100) {
      throw _Invalid('$key must be text up to 100 characters');
    }
    return raw.trim();
  }

  String _choice(Json a, String key, Set<String> allowed, String fallback) {
    final raw = a[key] ?? fallback;
    if (raw is! String || !allowed.contains(raw)) {
      throw _Invalid('$key must be one of ${allowed.join(', ')}');
    }
    return raw;
  }

  DateTime _day(Object? raw, String key) {
    if (raw is! String || !_date.hasMatch(raw)) {
      throw _Invalid('$key must be a date YYYY-MM-DD');
    }
    final parsed = DateTime.tryParse(raw);
    if (parsed == null || _fmt(parsed) != raw) {
      throw _Invalid('$key is not a real date');
    }
    return parsed;
  }

  ({String from, String to})? _range(Json a, {bool optional = false}) {
    if (optional && a['from'] == null && a['to'] == null) return null;
    final from = _day(a['from'], 'from'), to = _day(a['to'], 'to');
    if (to.isBefore(from)) throw const _Invalid('from must not be after to');
    if (_days(from, to) > 366) {
      throw const _Invalid('date range must be at most 366 days');
    }
    return (from: _fmt(from), to: _fmt(to));
  }

  static String _fmt(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
  static int _days(DateTime from, DateTime to) =>
      DateTime.utc(
        to.year,
        to.month,
        to.day,
      ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
      1;

  // ── Result helpers ──

  static double _round(double v) {
    final r = roundMoney(v);
    return r.abs() < 0.005 ? 0 : r;
  }

  /// Money for the model: exact 2-dp string plus the display text.
  static Json _money(num v) {
    final r = _round(v.toDouble());
    return {'amount': r.toStringAsFixed(2), 'display': rupees(r)};
  }

  static double _num(Object? v) => (v as num?)?.toDouble() ?? 0;

  Future<Database> get _sql => db.database;

  // ── Tools ──

  Future<(Json, Json?, BillItems?)> _lowStock(int limit) async {
    final threshold = await db.getLowStockThreshold();
    final count = await db.getLowStockCount(
      shopId: scope.shopId,
      threshold: threshold,
    );
    final low = await db.getLowStockProducts(
      shopId: scope.shopId,
      threshold: threshold,
      limit: 500,
    );
    double reorder(Product p) => p.reorderLevel ?? threshold;
    low.sort(
      (a, b) => (a.quantity - reorder(a)).compareTo(b.quantity - reorder(b)),
    );
    final items = [
      for (final p in low.take(limit))
        (p: p, order: math.max(1, (reorder(p) - p.quantity + 1).ceil())),
    ];
    return (
      {
        'threshold': _qty(threshold),
        'low_stock_count': count,
        'out_of_stock_count': low.where((p) => p.quantity <= 0).length,
        'items': [
          for (final i in items)
            {
              'name': i.p.name,
              'quantity': _qty(i.p.quantity),
              'unit': i.p.unit ?? '',
              'reorder_level': _qty(reorder(i.p)),
              'suggested_order_quantity': _qty(i.order),
            },
        ],
      },
      {
        'kind': 'stock',
        'title': 'Low stock · $count item${count == 1 ? '' : 's'}',
        'rows': [
          for (final i in items)
            {
              'name': i.p.name,
              'detail': 'Order ${_qty(i.order)} ${i.p.unit ?? ''}'.trim(),
              'value': '${_qty(i.p.quantity)} left',
              'warn': true,
            },
        ],
      },
      null,
    );
  }

  Future<(Json, Json?, BillItems?)> _searchProducts(
    String query,
    List<String> names,
    int limit,
  ) async {
    final products = await db.listCheckoutProducts(scope, limit: null);
    final lower = query.toLowerCase();
    final fuzzy = ItemMatcher(products)
        .find(AssistAdd('q', query, 'catalog', 1, names: names), limit: limit)
        .options;
    final found = <Product>{
      ...fuzzy,
      for (final p in products)
        if ([
          p.name,
          p.productCode,
          p.barcode,
          p.category,
        ].any((s) => s != null && s.toLowerCase().contains(lower)))
          p,
    }.take(limit).toList();
    return (
      {
        'query': query,
        'items': [
          for (final p in found)
            {
              'name': p.name,
              'stock': p.trackStock ? _qty(p.quantity) : 'not tracked',
              'unit': p.unit ?? '',
              'selling_price': _money(p.sellingPrice),
              'category': ?p.category,
              'barcode': ?p.barcode,
              if (admin) 'cost_price': _money(p.purchasePrice),
            },
        ],
      },
      {
        'kind': 'items',
        'title': 'Items · “$query”',
        'rows': [
          for (final p in found)
            {
              'name': p.name,
              'detail': [
                if (p.trackStock)
                  '${_qty(p.quantity)} ${p.unit ?? ''} in stock',
                ?p.category,
              ].join(' · '),
              'value': rupees(p.sellingPrice),
              'warn': p.trackStock && p.quantity <= 0,
            },
        ],
      },
      null,
    );
  }

  /// Net sales (invoices less credit notes), invoice count and what is still
  /// owed on those invoices. Cancelled bills never count.
  Future<({double net, double invoices, double returns, int count, double due})>
  _sales(String from, String to) async {
    final row = (await (await _sql).rawQuery(
      '''
      SELECT COUNT(CASE WHEN document_type != 'credit_note' THEN 1 END) AS cnt,
             COALESCE(SUM(CASE WHEN document_type != 'credit_note'
                               THEN total_amount END), 0) AS invoices,
             COALESCE(SUM(CASE WHEN document_type = 'credit_note'
                               THEN ABS(total_amount) END), 0) AS returns,
             COALESCE(SUM(CASE WHEN document_type != 'credit_note'
                                AND balance_due > 0.005
                               THEN balance_due END), 0) AS due
      FROM bills
      WHERE shop_id = ? AND deleted_at IS NULL AND cancelled_at IS NULL
        AND substr(created_at, 1, 10) BETWEEN ? AND ?
      ''',
      [scope.shopId, from, to],
    )).single;
    final invoices = _num(row['invoices']), returns = _num(row['returns']);
    return (
      net: _round(invoices - returns),
      invoices: _round(invoices),
      returns: _round(returns),
      count: (row['cnt'] as num).toInt(),
      due: _round(_num(row['due'])),
    );
  }

  Future<(Json, Json?, BillItems?)> _salesSummary(
    ({String from, String to})? range,
  ) async {
    final r = range!;
    final sales = await _sales(r.from, r.to);
    final from = DateTime.parse(r.from), to = DateTime.parse(r.to);
    final days = _days(from, to);
    final before = _fmt(from.subtract(Duration(days: days)));
    final beforeEnd = _fmt(from.subtract(const Duration(days: 1)));
    final previous = await _sales(before, beforeEnd);
    final payments = await (await _sql).rawQuery(
      '''
      SELECT p.payment_method AS method, ROUND(SUM(p.amount), 2) AS amount
      FROM bill_payments p
      JOIN bills b ON b.uuid = p.bill_uuid AND b.shop_id = p.shop_id
      WHERE p.shop_id = ? AND p.deleted_at IS NULL AND b.deleted_at IS NULL
        AND p.payment_method <> 'credit_note'
        AND substr(p.received_at, 1, 10) BETWEEN ? AND ?
      GROUP BY p.payment_method
      ORDER BY amount DESC
      ''',
      [scope.shopId, r.from, r.to],
    );
    final byMethod = {
      for (final p in payments) p['method'] as String: _num(p['amount']),
    };
    final collected = byMethod.values.fold(0.0, (a, b) => a + b);
    List<double>? hours;
    if (days == 1) {
      hours = List.filled(24, 0.0);
      final rows = await (await _sql).rawQuery(
        '''
        SELECT CAST(substr(created_at, 12, 2) AS INTEGER) AS hour,
               SUM(CASE WHEN document_type = 'credit_note'
                        THEN -ABS(total_amount) ELSE total_amount END) AS total
        FROM bills
        WHERE shop_id = ? AND deleted_at IS NULL AND cancelled_at IS NULL
          AND substr(created_at, 1, 10) = ?
        GROUP BY hour
        ''',
        [scope.shopId, r.from],
      );
      for (final row in rows) {
        final h = (row['hour'] as num?)?.toInt() ?? -1;
        if (h >= 0 && h < 24) hours[h] = math.max(0, _num(row['total']));
      }
    }
    final delta = sales.net - previous.net;
    final label = days == 1 ? 'previous day' : 'previous $days days';
    return (
      {
        'from': r.from,
        'to': r.to,
        'net_sales': _money(sales.net),
        'invoice_total': _money(sales.invoices),
        'credit_notes': _money(sales.returns),
        'bills': sales.count,
        'average_bill': _money(
          sales.count == 0 ? 0 : sales.invoices / sales.count,
        ),
        'collected': _money(collected),
        'still_due': _money(sales.due),
        'payments_by_method': [
          for (final e in byMethod.entries)
            {'method': e.key, ..._money(e.value)},
        ],
        'previous_period': {
          'from': before,
          'to': beforeEnd,
          'net_sales': _money(previous.net),
          'bills': previous.count,
        },
        'note':
            'Net sales are invoices less credit notes. Collected is money '
            'received in the period, including old bills.',
      },
      {
        'kind': 'sales',
        'title': rupees(sales.net),
        'change': '${delta >= 0 ? '▲' : '▼'} ${rupees(delta.abs())} vs $label',
        'hours': ?hours,
        'payments': [
          for (final v in byMethod.values)
            if (v > 0) v,
        ],
        'rows': [
          {
            'name': days == 1 ? r.from : '${r.from} – ${r.to}',
            'detail': '${sales.count} bill${sales.count == 1 ? '' : 's'}',
            'value': rupees(sales.net),
          },
          for (final e in byMethod.entries)
            {'name': e.key.toUpperCase(), 'value': rupees(e.value)},
        ],
        'due': rupees(sales.due),
      },
      null,
    );
  }

  Future<(Json, Json?, BillItems?)> _salesByDay(
    ({String from, String to})? range,
  ) async {
    final r = range!;
    final from = DateTime.parse(r.from), to = DateTime.parse(r.to);
    final days = _days(from, to);
    final rows = await (await _sql).rawQuery(
      '''
      SELECT substr(created_at, 1, 10) AS day,
             SUM(CASE WHEN document_type = 'credit_note'
                      THEN -ABS(total_amount) ELSE total_amount END) AS net,
             COUNT(CASE WHEN document_type != 'credit_note' THEN 1 END) AS cnt
      FROM bills
      WHERE shop_id = ? AND deleted_at IS NULL AND cancelled_at IS NULL
        AND substr(created_at, 1, 10) BETWEEN ? AND ?
      GROUP BY day
      ''',
      [scope.shopId, r.from, r.to],
    );
    final byDay = {
      for (final row in rows)
        row['day'] as String: (_num(row['net']), (row['cnt'] as num).toInt()),
    };
    // At most 50 rows: days, then weeks from [from], then calendar months.
    final granularity = days <= 50
        ? 'day'
        : (days / 7).ceil() <= 50
        ? 'week'
        : 'month';
    final buckets = <({String start, String end, double net, int bills})>[];
    var cursor = from;
    while (!cursor.isAfter(to)) {
      var end = switch (granularity) {
        'day' => cursor,
        'week' => cursor.add(const Duration(days: 6)),
        _ => DateTime(cursor.year, cursor.month + 1, 0),
      };
      if (end.isAfter(to)) end = to;
      var net = 0.0, bills = 0;
      for (
        var d = cursor;
        !d.isAfter(end);
        d = d.add(const Duration(days: 1))
      ) {
        final v = byDay[_fmt(d)];
        if (v != null) {
          net += v.$1;
          bills += v.$2;
        }
      }
      buckets.add((
        start: _fmt(cursor),
        end: _fmt(end),
        net: net,
        bills: bills,
      ));
      cursor = DateTime(end.year, end.month, end.day + 1);
    }
    final total = buckets.fold(0.0, (a, b) => a + b.net);
    return (
      {
        'from': r.from,
        'to': r.to,
        'granularity': granularity,
        'total_net_sales': _money(total),
        'rows': [
          for (final b in buckets)
            {
              granularity == 'day' ? 'date' : 'from': b.start,
              if (granularity != 'day') 'to': b.end,
              'net_sales': _money(b.net),
              'bills': b.bills,
            },
        ],
      },
      {
        'kind': 'sales',
        'title': 'Sales · ${r.from} – ${r.to}',
        'rows': [
          for (final b in buckets)
            {
              'name': granularity == 'day' ? b.start : '${b.start} – ${b.end}',
              'detail': '${b.bills} bill${b.bills == 1 ? '' : 's'}',
              'value': rupees(_round(b.net)),
            },
        ],
        'total': rupees(_round(total)),
      },
      null,
    );
  }

  Future<(Json, Json?, BillItems?)> _topItems(
    ({String from, String to})? range,
    String by,
    String order,
    int limit,
  ) async {
    final r = range!;
    final metric = by == 'revenue' ? 'revenue' : 'qty';
    // Credit-note lines carry negative quantities, so returns net out.
    final rows = await (await _sql).rawQuery(
      '''
      SELECT MAX(bi.product_name) AS name, MAX(bi.unit_name) AS unit,
             SUM(bi.quantity) AS qty,
             SUM((bi.taxable_value_snapshot + bi.gst_snapshot) * bi.quantity)
               AS revenue
      FROM bill_items bi
      JOIN bills b ON b.id = bi.bill_id AND b.shop_id = bi.shop_id
      WHERE b.shop_id = ? AND b.deleted_at IS NULL AND b.cancelled_at IS NULL
        AND bi.deleted_at IS NULL
        AND substr(b.created_at, 1, 10) BETWEEN ? AND ?
      GROUP BY COALESCE(bi.product_uuid,
                        bi.product_name || '|' || COALESCE(bi.unit_name, ''))
      HAVING SUM(bi.quantity) > 0.0005
      ORDER BY $metric ${order == 'top' ? 'DESC' : 'ASC'}, name COLLATE NOCASE
      LIMIT ?
      ''',
      [scope.shopId, r.from, r.to, limit],
    );
    return (
      {
        'from': r.from,
        'to': r.to,
        'by': by,
        'order': order,
        'note': order == 'bottom'
            ? 'Only items sold at least once in the period are ranked.'
            : 'Net of returns.',
        'items': [
          for (final row in rows)
            {
              'name': row['name'],
              'quantity': _qty(_num(row['qty'])),
              'unit': row['unit'] ?? '',
              'revenue': _money(_num(row['revenue'])),
            },
        ],
      },
      {
        'kind': 'sales',
        'title':
            '${order == 'top' ? 'Top' : 'Slowest'} items by $by · '
            '${r.from} – ${r.to}',
        'rows': [
          for (final (i, row) in rows.indexed)
            {
              'name': '${i + 1}   ${row['name']}',
              'detail': '${_qty(_num(row['qty']))} ${row['unit'] ?? ''}'.trim(),
              'value': rupees(_round(_num(row['revenue']))),
            },
        ],
      },
      null,
    );
  }

  Future<(Json, Json?, BillItems?)> _dues(
    String type,
    String? name,
    int limit,
  ) async {
    final customer = type == PartyType.customer;
    double owed(PartySummary p) => customer ? p.toCollect : p.toPay;
    final parties =
        (await db.getPartySummaries(
            type: type,
            search: name ?? '',
          )).where((p) => owed(p) > 0).toList()
          ..sort((a, b) => owed(b).compareTo(owed(a)));
    final total = parties.fold(0.0, (a, p) => a + owed(p));
    final shown = parties.take(limit).toList();
    final key = customer ? 'to_collect' : 'to_pay';
    return (
      {
        'filter': ?name,
        'count': parties.length,
        'total_$key': _money(total),
        customer ? 'customers' : 'suppliers': [
          for (final p in shown)
            {
              'name': p.party.name,
              key: _money(owed(p)),
              'phone': ?p.party.phone,
              'last_activity': ?(p.lastActivityAt == null
                  ? null
                  : _fmt(p.lastActivityAt!.toLocal())),
            },
        ],
      },
      {
        'kind': customer ? 'dues' : 'supplier_dues',
        'title':
            '${customer ? 'To collect' : 'To pay'} · ${rupees(_round(total))}',
        'rows': [
          for (final p in shown)
            {
              'name': p.party.name,
              'detail': customer ? 'To collect' : 'To pay',
              'value': rupees(owed(p)),
            },
        ],
      },
      null,
    );
  }

  Future<(Json, Json?, BillItems?)> _customerActivity(
    String name,
    ({String from, String to})? range,
  ) async {
    final matches = await db.getPartySummaries(
      type: PartyType.customer,
      search: name,
      limit: 5,
    );
    final customers = <Json>[];
    final rows = <Json>[];
    for (final c in matches) {
      Json? period;
      if (range != null) {
        final row = (await (await _sql).rawQuery(
          '''
          SELECT COUNT(CASE WHEN document_type != 'credit_note' THEN 1 END)
                   AS cnt,
                 COALESCE(SUM(CASE WHEN document_type = 'credit_note'
                                   THEN -ABS(total_amount)
                                   ELSE total_amount END), 0) AS net
          FROM bills
          WHERE shop_id = ? AND customer_id = ? AND deleted_at IS NULL
            AND cancelled_at IS NULL
            AND substr(created_at, 1, 10) BETWEEN ? AND ?
          ''',
          [scope.shopId, c.party.id, range.from, range.to],
        )).single;
        period = {
          'from': range.from,
          'to': range.to,
          'bills': (row['cnt'] as num).toInt(),
          'spend': _money(_num(row['net'])),
        };
      }
      customers.add({
        'name': c.party.name,
        'phone': ?c.party.phone,
        'bills_all_time': c.billCount,
        'spend_all_time': _money(c.totalBilled),
        'last_visit': ?(c.lastActivityAt == null
            ? null
            : _fmt(c.lastActivityAt!.toLocal())),
        'to_collect': _money(c.toCollect),
        'in_period': ?period,
      });
      rows.add({
        'name': c.party.name,
        'detail': [
          '${period?['bills'] ?? c.billCount} bills',
          if (c.lastActivityAt != null)
            'last ${_fmt(c.lastActivityAt!.toLocal())}',
          if (c.toCollect > 0) 'due ${rupees(c.toCollect)}',
        ].join(' · '),
        'value': period == null
            ? rupees(c.totalBilled)
            : (period['spend'] as Json)['display'],
        'warn': c.toCollect > 0,
      });
    }
    return (
      {'query': name, 'customers': customers},
      {'kind': 'customers', 'title': 'Customer · “$name”', 'rows': rows},
      null,
    );
  }

  Future<(Json, Json?, BillItems?)> _listBills(
    ({String from, String to})? range,
    String? customer,
    String status,
    int limit,
  ) async {
    final r = range!;
    final where = StringBuffer(
      'shop_id = ? AND deleted_at IS NULL AND cancelled_at IS NULL '
      'AND substr(created_at, 1, 10) BETWEEN ? AND ?',
    );
    final args = <Object>[scope.shopId, r.from, r.to];
    if (customer != null) {
      where.write(' AND instr(lower(customer_name), lower(?)) > 0');
      args.add(customer);
    }
    if (status == 'unpaid') {
      where.write(
        " AND document_type != 'credit_note' AND balance_due > 0.005",
      );
    } else if (status == 'paid') {
      where.write(' AND balance_due <= 0.005');
    }
    final sql = await _sql;
    final totals = (await sql.rawQuery(
      'SELECT COUNT(*) AS cnt, COALESCE(SUM(total_amount), 0) AS total, '
      'COALESCE(SUM(CASE WHEN balance_due > 0.005 THEN balance_due END), 0) '
      'AS due FROM bills WHERE $where',
      args,
    )).single;
    final bills = await sql.rawQuery(
      'SELECT bill_number, created_at, customer_name, total_amount, '
      'balance_due, document_type FROM bills WHERE $where '
      'ORDER BY created_at DESC, id DESC LIMIT ?',
      [...args, limit],
    );
    final count = (totals['cnt'] as num).toInt();
    return (
      {
        'from': r.from,
        'to': r.to,
        'status': status,
        'customer': ?customer,
        'matching_bills': count,
        'matching_total': _money(_num(totals['total'])),
        'matching_due': _money(_num(totals['due'])),
        'bills': [
          for (final b in bills)
            {
              'invoice_no': b['bill_number'],
              'date': (b['created_at'] as String).substring(0, 10),
              'customer': b['customer_name'],
              'total': _money(_num(b['total_amount'])),
              'due': _money(math.max(0, _num(b['balance_due']))),
              if (b['document_type'] == 'credit_note') 'type': 'credit_note',
            },
        ],
      },
      {
        'kind': 'bills',
        'unpaid': status == 'unpaid',
        'title': 'Bills · $count',
        'rows': [
          for (final b in bills)
            {
              'name': '${b['bill_number']} · ${b['customer_name']}',
              'detail': [
                (b['created_at'] as String).substring(0, 10),
                if (_num(b['balance_due']) > 0.005)
                  'due ${rupees(_num(b['balance_due']))}',
              ].join(' · '),
              'value': rupees(_num(b['total_amount'])),
              'warn': _num(b['balance_due']) > 0.005,
            },
        ],
      },
      null,
    );
  }

  Future<(Json, Json?, BillItems?)> _purchases(
    ({String from, String to})? range,
    String? supplier,
  ) async {
    final r = range!;
    double dec(String? s) => double.tryParse(s ?? '') ?? 0;
    final docs =
        <({String? supplier, double total, double paid, double due})>[];
    var notRecorded = 0;
    // Newest first; stop once a page reaches dates before [from].
    for (var page = 0; page < 40; page++) {
      final batch = await db.getPurchaseDocuments(offset: page * 50);
      for (final d in batch) {
        final date = d.date.length >= 10 ? d.date.substring(0, 10) : d.date;
        if (d.isReversed ||
            date.compareTo(r.from) < 0 ||
            date.compareTo(r.to) > 0 ||
            (supplier != null &&
                !(d.supplier ?? '').toLowerCase().contains(
                  supplier.toLowerCase(),
                ))) {
          continue;
        }
        if (d.isNotRecorded) notRecorded++;
        docs.add((
          supplier: d.supplier,
          total: dec(d.total ?? d.subtotal),
          paid: dec(d.paidAmount),
          due: dec(d.balanceDue),
        ));
      }
      if (batch.length < 50 ||
          batch.last.date
                  .substring(0, math.min(10, batch.last.date.length))
                  .compareTo(r.from) <
              0) {
        break;
      }
    }
    final bySupplier = <String, double>{};
    for (final d in docs) {
      final name = d.supplier ?? 'No supplier';
      bySupplier[name] = (bySupplier[name] ?? 0) + d.total;
    }
    final top = bySupplier.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    double sum(
      double Function(
        ({String? supplier, double total, double paid, double due}),
      )
      f,
    ) => docs.fold(0.0, (a, d) => a + f(d));
    final total = sum((d) => d.total), paid = sum((d) => d.paid);
    final due = sum((d) => d.due);
    return (
      {
        'from': r.from,
        'to': r.to,
        'supplier': ?supplier,
        'purchases': docs.length,
        'total': _money(total),
        'paid': _money(paid),
        'due': _money(due),
        'without_payment_terms': notRecorded,
        'top_suppliers': [
          for (final e in top.take(5)) {'name': e.key, ..._money(e.value)},
        ],
      },
      {
        'kind': 'purchases',
        'title': 'Purchases · ${rupees(_round(total))}',
        'rows': [
          {
            'name': '${r.from} – ${r.to}',
            'detail': '${docs.length} purchase${docs.length == 1 ? '' : 's'}',
            'value': rupees(_round(total)),
          },
          {'name': 'Paid', 'value': rupees(_round(paid))},
          {
            'name': 'Still to pay',
            'value': rupees(_round(due)),
            'warn': due > 0.005,
          },
          for (final e in top.take(5))
            {
              'name': e.key,
              'detail': 'Supplier',
              'value': rupees(_round(e.value)),
            },
        ],
      },
      null,
    );
  }

  Future<(Json, Json?, BillItems?)> _profit(
    ({String from, String to})? range,
  ) async {
    final r = range!;
    final pl = await db.profitAndLoss(from: r.from, to: r.to);
    final missing = (await (await _sql).rawQuery(
      '''
      SELECT COUNT(DISTINCT COALESCE(bi.product_uuid, bi.product_name)) AS cnt
      FROM bill_items bi
      JOIN bills b ON b.id = bi.bill_id AND b.shop_id = bi.shop_id
      WHERE b.shop_id = ? AND b.deleted_at IS NULL AND bi.deleted_at IS NULL
        AND bi.cost_snapshot <= 0
        AND substr(b.created_at, 1, 10) BETWEEN ? AND ?
      ''',
      [scope.shopId, r.from, r.to],
    )).single;
    final costed = pl.sales - pl.salesWithoutCost;
    final margin = costed.abs() < 0.005 ? null : pl.grossProfit / costed * 100;
    return (
      {
        'from': r.from,
        'to': r.to,
        'revenue_ex_gst': _money(pl.sales),
        'cost_of_goods': _money(pl.costOfGoods),
        'gross_profit': _money(pl.grossProfit),
        'margin_percent': margin?.toStringAsFixed(1),
        'items_missing_cost': (missing['cnt'] as num).toInt(),
        'sales_without_cost': _money(pl.salesWithoutCost),
        'expenses': _money(pl.expenses),
        'net_profit': _money(pl.netProfit),
        'note':
            'Net of returns, excluding GST. Sales of items without a cost '
            'price are left out of gross profit.',
      },
      {
        'kind': 'sales',
        'title': 'Gross profit · ${rupees(pl.grossProfit)}',
        'rows': [
          {'name': 'Sales (ex GST)', 'value': rupees(pl.sales)},
          {'name': 'Cost of goods', 'value': rupees(pl.costOfGoods)},
          if (margin != null)
            {'name': 'Margin', 'value': '${margin.toStringAsFixed(1)}%'},
          {'name': 'Expenses', 'value': rupees(pl.expenses)},
          {'name': 'Net profit', 'value': rupees(pl.netProfit)},
          if ((missing['cnt'] as num) > 0)
            {
              'name': 'Items without cost price',
              'value': '${missing['cnt']}',
              'warn': true,
            },
        ],
      },
      null,
    );
  }

  Future<(Json, Json?, BillItems?)> _inventory() async {
    final threshold = await db.getLowStockThreshold();
    final items = await db.getProductCount(shopId: scope.shopId);
    final value = await db.kpiTotalInventoryValue();
    final out = await db.kpiOutOfStockCount();
    final low = await db.getLowStockCount(
      shopId: scope.shopId,
      threshold: threshold,
    );
    final dead = await db.kpiDeadStock();
    return (
      {
        'items': items,
        'inventory_value_at_cost': _money(value),
        'out_of_stock': out,
        'low_stock': low,
        'dead_stock_30_days': dead.length,
        'dead_stock_examples': [
          for (final d in dead.take(10))
            {'name': d['name'], 'quantity': _qty(_num(d['quantity']))},
        ],
      },
      {
        'kind': 'stock',
        'title': 'Inventory · $items items',
        'rows': [
          {'name': 'Stock value at cost', 'value': rupees(value)},
          {'name': 'Out of stock', 'value': '$out', 'warn': out > 0},
          {'name': 'Low stock', 'value': '$low', 'warn': low > 0},
          {
            'name': 'Not sold in 30 days',
            'detail': dead.take(3).map((d) => d['name']).join(', '),
            'value': '${dead.length}',
          },
        ],
      },
      null,
    );
  }

  static final _customer = RegExp(
    r"^[\p{L}][\p{L}\p{M} .’'-]*$",
    unicode: true,
  );
  static final _quantity = RegExp(r'^[0-9]{1,6}(\.[0-9]{1,3})?$');

  /// Matches items against this phone's catalog exactly like voice billing.
  /// Never saves a bill or touches stock; the merchant opens the draft.
  Future<(Json, Json?, BillItems?)> _proposeBill(Json a) async {
    final customer = _text(a, 'customer_name');
    if (customer != null &&
        (customer.runes.length > 80 || !_customer.hasMatch(customer))) {
      throw const _Invalid('customer_name must be a plain name');
    }
    final raw = a['items'];
    if (raw is! List || raw.isEmpty || raw.length > 10) {
      throw const _Invalid('items must list 1 to 10 items');
    }
    final ops = <AssistAdd>[];
    for (final item in raw) {
      if (item is! Map) throw const _Invalid('each item must be an object');
      final mention = item['mention'];
      final unit = item['unit'] ?? 'catalog';
      final q = item['quantity'] is num
          ? _qty(item['quantity'] as num)
          : item['quantity'];
      final quantity = q is String && _quantity.hasMatch(q)
          ? saleQuantityValue(q)
          : null;
      if (mention is! String ||
          mention.trim().isEmpty ||
          mention.trim().length > 100) {
        throw const _Invalid('each item needs a mention');
      }
      if (quantity == null || quantity <= 0) {
        throw const _Invalid('quantity must be a positive decimal string');
      }
      if (unit is! String || !{'kg', 'pack', 'pc', 'catalog'}.contains(unit)) {
        throw const _Invalid('unit must be kg, pack, pc or catalog');
      }
      ops.add(
        AssistAdd(
          const Uuid().v4(),
          mention.trim(),
          unit,
          quantity,
          customerName: customer,
          names: AssistAdd.readNames(item['names']),
        ),
      );
    }
    final matcher = ItemMatcher(
      await db.listCheckoutProducts(scope, limit: null),
    );
    final bill = BillItems.match(ops, matcher);
    final results = <Json>[
      for (final op in ops)
        if (bill.lines[op] case final p?)
          {
            'mention': op.mention,
            'status': 'matched',
            'product': p.name,
            'quantity': _qty(op.quantity),
            'unit': p.unit ?? '',
            'price': _money(p.sellingPrice),
            'amount': _money(p.sellingPrice * op.quantity),
            if (p.trackStock) 'stock': _qty(p.quantity),
          }
        else
          {
            'mention': op.mention,
            'status': bill.similar.contains(op) ? 'needs_choice' : 'not_found',
            'quantity': _qty(op.quantity),
            'unit': op.unit == 'catalog' ? '' : op.unit,
            if (bill.similar.contains(op))
              'options': [
                for (final p in matcher.find(op, limit: 5).options)
                  {
                    'name': p.name,
                    'unit': p.unit ?? '',
                    'price': _money(p.sellingPrice),
                  },
              ],
          },
    ];
    final complete = bill.ask.isEmpty;
    return (
      {
        'customer_name': ?customer,
        'items': results,
        'all_matched': complete,
        if (complete) 'draft_total': _money(bill.total),
        'saved': false,
        'note': complete
            ? 'Nothing is saved. The merchant can open this draft with the '
                  'Open in New Bill button and save it in checkout.'
            : 'Nothing is saved. The app now lets the merchant pick the '
                  'unclear items from the catalog.',
      },
      bill.card(),
      bill,
    );
  }
}

typedef ChatTurnResult = ({
  String answer,
  List<Json> cards,
  Map<String, BillItems> bills,
  List<Json> history,
  AssistAccess? allowance,
});

/// Sends one step. The server keeps a step idempotent, so the identical request
/// is resent once when the connection drops (a pooled connection can close as
/// it is reused) and once when the provider is busy, instead of losing the turn.
Future<ChatReply> _sendStep(
  AssistClient client,
  AssistTools tools,
  ChatTurn request,
) async {
  var dropped = false, busy = false;
  while (true) {
    Duration wait;
    try {
      return await client.chat(request);
    } on ClientException {
      if (dropped) rethrow;
      dropped = true;
      wait = const Duration(milliseconds: 500);
    } on ApiException catch (e) {
      final advised = e.retryAfter;
      if (busy ||
          advised == null ||
          advised > const Duration(seconds: 5) ||
          !{'ai_throttled', 'ai_unavailable'}.contains(e.code)) {
        rethrow;
      }
      busy = true;
      wait = advised;
    }
    await Future<void>.delayed(wait);
    await tools.check();
  }
}

/// Runs one user turn of Storely AI chat (contract §2): step 0 sends
/// [message]; while the model asks for tools, run them here (in parallel)
/// and send the results; stop at the answer. Cards come back in the order
/// the answer lists them. A card with a proposed bill carries a `draft`
/// id that keys [ChatTurnResult.bills]. Nothing is written to the shop.
Future<ChatTurnResult> runChatTurn({
  required AssistClient client,
  required AssistTools tools,
  required String conversationId,
  required String locale,
  required String message,
  required List<Json> history,
  String? turnId,
  void Function(String label)? onStep,
  void Function(List<Json> cards)? onCards,
}) async {
  final turn = turnId ?? const Uuid().v4();
  final cards = <String, Json>{};
  final bills = <String, BillItems>{};
  var steps = boundChatHistory(history);
  var results = <ToolResult>[];
  AssistAccess? allowance;
  for (var n = 0; ; n++) {
    final request = ChatTurn(
      conversationId: conversationId,
      turnId: turn,
      step: n,
      locale: locale,
      history: steps,
      message: n == 0 ? message : null,
      toolResults: results,
    );
    final reply = await _sendStep(client, tools, request);
    await tools.check();
    steps = reply.history;
    allowance = reply.allowance ?? allowance;
    if (reply.done) {
      final shown = [for (final id in reply.cards) ?cards[id]];
      return (
        answer: reply.answer!,
        cards: shown,
        bills: {
          for (final c in shown)
            if (c['draft'] case final String id) id: bills[id]!,
        },
        history: boundChatHistory(steps),
        allowance: allowance,
      );
    }
    if (n + 1 >= ChatTurn.maxSteps) {
      throw const FormatException('Too many steps');
    }
    onStep?.call(AssistTools.label(reply.toolCalls.first.name));
    final outcomes = await Future.wait(reply.toolCalls.map(tools.run));
    results = [for (final o in outcomes) o.result];
    for (final o in outcomes) {
      final card = o.card;
      if (card == null) continue;
      if (o.bill case final bill?) {
        final id = '$turn.${o.result.callId}';
        bills[id] = bill;
        card['draft'] = id;
      }
      cards[o.result.callId] = card;
    }
    // The figures are ready before the model has written about them.
    if (cards.isNotEmpty) onCards?.call([...cards.values]);
  }
}
