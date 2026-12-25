import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:excel/excel.dart' as xl;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../db/database_helper.dart';
import '../invoice/invoice_renderer.dart';
import '../invoice/invoice_view.dart';
import '../models/bill.dart';
import '../models/bill_settings.dart';
import '../models/bill_totals.dart';
import '../models/ca_records.dart';
import '../models/checkout_settlement.dart';
import '../models/expense.dart';
import '../models/gst_states.dart';
import '../models/party.dart';
import '../models/product.dart';
import '../models/purchase_document.dart';
import '../models/shop_job.dart';
import '../models/shop_profile.dart';
import '../utils/money.dart';
import '../utils/pdf_theme.dart';
import 'gstr1_export.dart';

/// The files an accountant gets for one month.
enum CaFile {
  gstr1('GSTR1'),
  gstSummary('GST_summary'),
  sales('Sales'),
  purchases('Purchases'),
  expenses('Expenses'),
  money('Money_in_and_out'),
  balances('To_collect_and_to_pay'),
  stock('Closing_stock'),
  profit('Profit_and_loss', extension: 'pdf'),
  billsPdf('All_bills', extension: 'pdf');

  final String fileName;
  final String extension;

  const CaFile(this.fileName, {this.extension = 'xlsx'});
}

/// An item sold without an HSN code. [productId] is null for a one-off line.
typedef CaItemWithoutHsn = ({int? productId, String name});

typedef CaSheets = Map<String, List<List<Object?>>>;

/// One month of the shop's records, and the files made from them. The files
/// are in English, as accountants and the GST portal use them.
class CaMonth {
  final DateTime month;
  final DateTime today;
  final ShopProfile? shop;

  /// Every bill dated in the month, cancelled ones included.
  final List<Bill> bills;
  final Map<int, String> itemHsn;

  /// False when this person may not see supplier bills: those files and
  /// amounts are left out.
  final bool seesPurchases;
  final List<PurchaseDocument> purchases;

  /// With all their GST, the part inside an item's cost included.
  final List<({PurchaseReturnRecord entry, String gst})> purchaseReturns;

  /// Stock added straight to an item, without a supplier bill.
  final List<PurchaseRow> stockAdded;
  final List<Expense> expenses;
  final List<CaMoneyEntry> money;
  final List<CaBalance> balances;
  final List<StockValueRow> stock;
  final ProfitAndLoss profit;

  /// Suppliers by uuid.
  final Map<String, Party> suppliers;

  CaMonth({
    required this.month,
    required this.today,
    required this.shop,
    required this.bills,
    this.itemHsn = const {},
    this.seesPurchases = true,
    this.purchases = const [],
    this.purchaseReturns = const [],
    this.stockAdded = const [],
    this.expenses = const [],
    this.money = const [],
    this.balances = const [],
    this.stock = const [],
    required this.profit,
    this.suppliers = const {},
  });

  static String _iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  static Future<CaMonth> load(DateTime month, {DateTime? now}) async {
    final db = DatabaseHelper.instance;
    final from = _iso(DateTime(month.year, month.month));
    final to = _iso(DateTime(month.year, month.month + 1, 0));
    final sees = db.allows(ShopJob.purchases);
    return CaMonth(
      month: DateTime(month.year, month.month),
      today: now ?? DateTime.now(),
      shop: await db.getShopProfile(),
      bills: await db.getBillsBetween(from, to, includeCancelled: true),
      itemHsn: await db.itemHsnCodes(),
      seesPurchases: sees,
      purchases: sees ? await db.purchaseDocumentsBetween(from, to) : const [],
      purchaseReturns: sees
          ? await db.purchaseReturnsBetween(from, to)
          : const [],
      stockAdded: sees
          ? [
              for (final row in await db.purchaseRegister(from: from, to: to))
                if (!row.fromBill) row,
            ]
          : const [],
      expenses: await db.getExpenses(from: from, to: to),
      money: await db.moneyMovements(from, to),
      balances: await db.balancesAsOf(to),
      stock: await db.stockValuation(asOf: to),
      profit: await db.profitAndLoss(from: from, to: to),
      suppliers: sees
          ? {
              for (final party in await db.getParties(type: PartyType.supplier))
                party.uuid: party,
            }
          : const {},
    );
  }

  bool get gstRegistered => shop?.gstRegistered ?? false;

  late final List<Bill> live = [
    for (final bill in bills)
      if (bill.deletedAt == null) bill,
  ];
  late final List<Bill> cancelled = [
    for (final bill in bills)
      if (bill.deletedAt != null) bill,
  ];
  int get invoiceCount => live.where((b) => !b.isCreditNote).length;
  int get returnCount => live.where((b) => b.isCreditNote).length;

  late final List<PurchaseDocument> livePurchases = [
    for (final document in purchases)
      if (!document.isReversed) document,
  ];

  /// The files this shop and this person can send.
  List<CaFile> get files => [
    if (gstRegistered) ...[CaFile.gstr1, CaFile.gstSummary],
    CaFile.sales,
    if (seesPurchases) CaFile.purchases,
    CaFile.expenses,
    CaFile.money,
    CaFile.balances,
    CaFile.stock,
    CaFile.profit,
    if (live.isNotEmpty) CaFile.billsPdf,
  ];

  /// Nothing was sold, bought, spent or paid.
  bool get isEmpty =>
      bills.isEmpty && purchases.isEmpty && expenses.isEmpty && money.isEmpty;

  // ── To fix first ─────────────────────────────────────────────────────────

  late final List<CaItemWithoutHsn> itemsWithoutHsn = () {
    if (!gstRegistered) return const <CaItemWithoutHsn>[];
    final found = <Object, CaItemWithoutHsn>{};
    for (final bill in live) {
      for (final item in bill.items) {
        if (item.taxTypeSnapshot == TaxType.none ||
            Gstr1Export.hsnOf(item, itemHsn).isNotEmpty) {
          continue;
        }
        found[item.productId ?? item.productName.toLowerCase()] = (
          productId: item.productId,
          name: item.productName,
        );
      }
    }
    return found.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }();

  /// Bills with GST from a supplier whose GSTIN is missing.
  late final List<PurchaseDocument> purchasesWithoutGstin = [
    if (gstRegistered)
      for (final document in livePurchases)
        if (_amount(document.gstTotal) > 0.004 && _gstin(document).isEmpty)
          document,
  ];

  String _gstin(PurchaseDocument document) =>
      suppliers[document.supplierUuid]?.gstin?.trim() ?? '';

  // ── Sheets ───────────────────────────────────────────────────────────────

  static final _dayFormat = DateFormat('dd-MMM-yyyy');
  static String _date(DateTime date) => _dayFormat.format(date);
  static String _dateText(String text) {
    final date = DateTime.tryParse(text);
    return date == null ? text : _date(date);
  }

  static double _amount(Object? value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;

  /// GSTR-1 leaves cess out, so the page says so when a bill has any.
  bool get hasCess => live.any((b) => b.cessAmount.abs() > 0.004);

  /// The last day the month's figures cover.
  DateTime get asOf {
    final end = DateTime(month.year, month.month + 1, 0);
    final day = DateTime(today.year, today.month, today.day);
    return end.isAfter(day) ? day : end;
  }

  /// A total under [rows] for the number columns in [sum].
  static List<List<Object?>> _withTotal(
    List<Object?> header,
    List<List<Object?>> rows,
    Set<int> sum,
  ) => [
    header,
    ...rows,
    if (rows.isNotEmpty)
      [
        for (var i = 0; i < header.length; i++)
          if (i == 0)
            'Total'
          else if (sum.contains(i))
            roundMoney(
              rows.fold(0.0, (s, r) => s + ((r[i] as num?) ?? 0).toDouble()),
            )
          else
            '',
      ],
  ];

  CaSheets sheets(CaFile file) => switch (file) {
    CaFile.gstr1 => Gstr1Export(
      shop: shop!,
      bills: bills,
      itemHsn: itemHsn,
    ).sheets(),
    CaFile.gstSummary => _gstSummary(),
    CaFile.sales => _sales(),
    CaFile.purchases => _purchases(),
    CaFile.expenses => _expenses(),
    CaFile.money => _money(),
    CaFile.balances => _balances(),
    CaFile.stock => _stock(),
    CaFile.profit || CaFile.billsPdf => const {},
  };

  static String _place(Bill bill, String shopState) {
    final code =
        gstStateCode(bill.placeOfSupplyStateCode) ??
        gstStateCode(bill.customerGstin) ??
        shopState;
    final name = gstStateNames[code];
    return name == null ? code : '$code-$name';
  }

  CaSheets _gstSummary() {
    final shopState = gstStateCode(shop?.gstin) ?? '';
    List<double> none() => [0, 0, 0, 0, 0];
    final taxable = none(), nil = none(), nonGst = none();
    final byRate = <double, List<double>>{};
    final interState = <String, List<double>>{};
    for (final bill in live) {
      for (final item in bill.items) {
        final rate = item.gstPercentSnapshot ?? 0;
        final values = [
          item.totalTaxableValue,
          item.totalIgst,
          item.totalCgst,
          item.totalSgst,
          item.totalCess,
        ];
        void add(List<double> sums) {
          for (var i = 0; i < sums.length; i++) {
            sums[i] += values[i];
          }
        }

        add(
          item.taxTypeSnapshot == TaxType.none
              ? nonGst
              : rate > 0
              ? taxable
              : nil,
        );
        if (rate > 0) {
          add(byRate.putIfAbsent(rate, none));
          if (item.igstAmountSnapshot > 0 &&
              (bill.customerGstin ?? '').trim().isEmpty) {
            add(interState.putIfAbsent(_place(bill, shopState), none));
          }
        }
      }
    }
    List<Object?> row(Object? name, List<double> sums) => [
      name,
      for (final value in sums) roundMoney(value),
    ];
    const columns = ['Taxable value', 'IGST', 'CGST', 'SGST', 'Cess'];
    return {
      '3.1 Sales': [
        ['Type of supply', ...columns],
        row('(a) Taxable sales, less returns', taxable),
        row('(c) Nil rated and exempt sales', nil),
        row('(e) Non-GST sales', nonGst),
      ],
      '3.2 Inter-state': _withTotal(
        ['Place of supply (buyers without GSTIN)', ...columns],
        [
          for (final state in interState.keys.toList()..sort())
            row(state, interState[state]!),
        ],
        {1, 2, 3, 4, 5},
      ),
      'Sales by rate': _withTotal(
        ['GST %', ...columns],
        [
          for (final rate in byRate.keys.toList()..sort())
            row(rate, byRate[rate]!),
        ],
        {1, 2, 3, 4, 5},
      ),
      if (seesPurchases) '4 GST on purchases': _purchaseGst(shopState),
      'Notes': [
        ['Please read'],
        ['Made from the bills and purchases in Storely. Check before filing.'],
        [
          'GST on purchases is as typed from each supplier bill. Match it with '
              'GSTR-2B before claiming credit.',
        ],
        ['Reverse charge, exports and imports are not included.'],
        if (!seesPurchases)
          ['Supplier bills are not included: this person cannot see them.'],
      ],
    };
  }

  List<List<Object?>> _purchaseGst(String shopState) {
    List<Object?> split(
      String date,
      String kind,
      String number,
      Party? party,
      String supplier,
      double tax,
    ) {
      final gstin = party?.gstin?.trim() ?? '';
      final state = gstStateCode(gstin);
      final inter = state != null && state != shopState;
      final cgst = state == null || inter ? 0.0 : roundMoney(tax / 2);
      return [
        _dateText(date),
        kind,
        number,
        supplier,
        gstin,
        inter ? tax : 0,
        cgst,
        state == null || inter ? 0 : roundMoney(tax - cgst),
        state == null ? tax : 0,
        tax,
      ];
    }

    return _withTotal(
      [
        'Date',
        'Type',
        'Number',
        'Supplier',
        'GSTIN',
        'IGST',
        'CGST',
        'SGST',
        'Not split (no GSTIN)',
        'Total GST',
      ],
      [
        for (final p in livePurchases)
          if (_amount(p.gstTotal) > 0.004)
            split(
              p.date,
              'Supplier bill',
              p.invoiceNumber ?? '',
              suppliers[p.supplierUuid],
              p.supplier ?? '',
              _amount(p.gstTotal),
            ),
        for (final (entry: r, :gst) in purchaseReturns)
          if (_amount(gst) > 0.004)
            split(
              r.returnDate,
              'Return',
              r.returnNumber,
              suppliers[r.supplierUuid],
              r.supplierName ?? '',
              -_amount(gst),
            ),
      ],
      {5, 6, 7, 8, 9},
    );
  }

  CaSheets _sales() {
    final shopState = gstStateCode(shop?.gstin) ?? '';
    return {
      'Bills': _withTotal(
        [
          'Date',
          'Bill number',
          'Type',
          'Return of bill',
          'Customer',
          'Phone',
          'GSTIN',
          'Place of supply',
          'Taxable value',
          'CGST',
          'SGST',
          'IGST',
          'Cess',
          'Round off',
          'Total',
          'Payment',
          'Paid (today)',
          'Balance (today)',
        ],
        [
          for (final b in live)
            [
              _date(b.createdAt),
              b.billNumber,
              b.isCreditNote ? 'Return' : 'Sale',
              b.originalBillNumber ?? '',
              b.customerName,
              b.customerPhone ?? '',
              b.customerGstin ?? '',
              gstRegistered ? _place(b, shopState) : '',
              b.taxableAmount,
              b.cgstAmount,
              b.sgstAmount,
              b.igstAmount,
              b.cessAmount,
              roundMoney(
                b.totalAmount -
                    b.taxableAmount -
                    b.cgstAmount -
                    b.sgstAmount -
                    b.igstAmount -
                    b.cessAmount,
              ),
              b.totalAmount,
              // No money moved: the return was taken off what the bill owed.
              if (b.paymentMethod == 'credit_note')
                b.isCreditNote ? 'Adjusted on bill' : 'Credit note'
              else
                paymentMethodLabel(b.paymentMethod),
              b.paidAmount,
              b.balanceDue,
            ],
        ],
        {8, 9, 10, 11, 12, 13, 14, 16, 17},
      ),
      'Items sold': _withTotal(
        [
          'Date',
          'Bill number',
          'Item',
          'HSN',
          'Quantity',
          'Unit',
          'GST %',
          'Taxable value',
          'CGST',
          'SGST',
          'IGST',
          'Cess',
          'Total',
        ],
        [
          for (final b in live)
            for (final i in b.items)
              [
                _date(b.createdAt),
                b.billNumber,
                i.productName,
                Gstr1Export.hsnOf(i, itemHsn),
                i.quantity,
                i.unitLabel,
                i.gstPercentSnapshot ?? 0,
                i.totalTaxableValue,
                i.totalCgst,
                i.totalSgst,
                i.totalIgst,
                i.totalCess,
                i.lineAmount,
              ],
        ],
        {7, 8, 9, 10, 11, 12},
      ),
      if (cancelled.isNotEmpty)
        'Cancelled bills': [
          ['Date', 'Bill number', 'Customer', 'Amount', 'Reason'],
          for (final b in cancelled)
            [
              _date(b.createdAt),
              b.billNumber,
              b.customerName,
              b.totalAmount,
              b.cancelReason ?? '',
            ],
        ],
    };
  }

  CaSheets _purchases() => {
    'Supplier bills': _withTotal(
      [
        'Date',
        'Bill number',
        'Supplier',
        'GSTIN',
        'Items value',
        'GST',
        'Other charges',
        'Discount',
        'Round off',
        'Total',
        'Paid (today)',
        'Balance (today)',
        'Notes',
      ],
      [
        for (final p in livePurchases)
          [
            _dateText(p.date),
            p.invoiceNumber ?? '',
            p.supplier ?? '',
            _gstin(p),
            _amount(p.subtotal),
            _amount(p.taxAmount),
            _amount(p.chargesAmount),
            _amount(p.discountAmount),
            _amount(p.roundOff),
            _amount(p.total ?? p.subtotal),
            _amount(p.paidAmount),
            _amount(p.balanceDue),
            [if (p.isNotRecorded) 'Payment not recorded', ?p.notes].join('. '),
          ],
      ],
      {4, 5, 6, 7, 8, 9, 10, 11},
    ),
    'Items bought': _withTotal(
      [
        'Date',
        'Bill number',
        'Supplier',
        'Item',
        'Quantity',
        'Unit',
        'Cost per unit',
        'Amount',
      ],
      [
        for (final p in livePurchases)
          for (final i in p.lineItems)
            [
              _dateText(p.date),
              p.invoiceNumber ?? '',
              p.supplier ?? '',
              i.productName,
              _amount(i.quantity),
              i.unitName ?? '',
              _amount(i.unitCost),
              _amount(i.amount),
            ],
      ],
      {7},
    ),
    if (purchaseReturns.isNotEmpty)
      'Returned to supplier': _withTotal(
        [
          'Date',
          'Return number',
          'Supplier',
          'Items value',
          'GST',
          'Discount',
          'Total',
        ],
        [
          for (final (entry: r, gst: _) in purchaseReturns)
            [
              _dateText(r.returnDate),
              r.returnNumber,
              r.supplierName ?? '',
              _amount(r.subtotal),
              _amount(r.taxAmount),
              _amount(r.discountAmount),
              _amount(r.total),
            ],
        ],
        {3, 4, 5, 6},
      ),
    if (stockAdded.isNotEmpty)
      'Stock without a bill': _withTotal(
        ['Date', 'Item', 'Supplier', 'Quantity', 'Unit', 'Cost', 'Amount'],
        [
          for (final row in stockAdded.reversed)
            [
              _date(row.date),
              row.productName,
              row.supplier ?? '',
              row.quantity,
              row.unit ?? '',
              row.unitCost,
              row.amount,
            ],
        ],
        {6},
      ),
  };

  CaSheets _expenses() => {
    'Expenses': _withTotal(
      ['Date', 'Category', 'Paid by', 'Amount', 'Notes'],
      [
        for (final e in expenses.reversed)
          [
            _date(e.date),
            e.category,
            CaMoneyEntry(
              date: e.date,
              method: e.paymentMethod,
              what: '',
              amount: 0,
            ).methodLabel,
            e.amount,
            e.notes ?? '',
          ],
      ],
      {3},
    ),
    'By category': _withTotal(
      ['Category', 'Amount'],
      [
        for (final entry in profit.expensesByCategory.entries)
          [entry.key, entry.value],
      ],
      {1},
    ),
  };

  CaSheets _money() {
    double inOf(double v) => v > 0 ? roundMoney(v) : 0;
    double outOf(double v) => v < 0 ? roundMoney(-v) : 0;
    final byMethod = <String, List<double>>{};
    for (final entry in money) {
      final sums = byMethod.putIfAbsent(entry.methodLabel, () => [0, 0]);
      sums[0] += inOf(entry.amount);
      sums[1] += outOf(entry.amount);
    }
    return {
      'Summary': _withTotal(
        ['Method', 'Money in', 'Money out', 'Difference'],
        [
          for (final e in byMethod.entries)
            [
              e.key,
              roundMoney(e.value[0]),
              roundMoney(e.value[1]),
              roundMoney(e.value[0] - e.value[1]),
            ],
        ],
        {1, 2, 3},
      ),
      'Entries': _withTotal(
        [
          'Date',
          'Method',
          'For',
          'Party or category',
          'Reference',
          'Money in',
          'Money out',
        ],
        [
          for (final e in money)
            [
              _date(e.date),
              e.methodLabel,
              e.what,
              e.party,
              e.reference,
              inOf(e.amount),
              outOf(e.amount),
            ],
        ],
        {5, 6},
      ),
      'Notes': [
        ['Please read'],
        [
          'Money recorded in Storely only. Opening cash and bank balances are '
              'not included.',
        ],
        if (!seesPurchases)
          ['Supplier payments are not included: this person cannot see them.'],
      ],
    };
  }

  CaSheets _balances() {
    const header = ['Name', 'Phone', 'GSTIN', 'To collect', 'To pay'];
    List<List<Object?>> list(bool suppliers) => _withTotal(
      header,
      [
        for (final b in balances)
          if (b.isSupplier == suppliers)
            [b.name, b.phone, b.gstin, b.toCollect, b.toPay],
      ],
      {3, 4},
    );
    return {
      'Customers': list(false),
      if (seesPurchases) 'Suppliers': list(true),
      'Notes': [
        ['Balances at the end of ${_date(asOf)}'],
        if (!seesPurchases)
          ['Suppliers are not included: this person cannot see them.'],
      ],
    };
  }

  CaSheets _stock() => {
    'Closing stock': _withTotal(
      ['Item', 'Category', 'Quantity', 'Unit', 'Value at cost'],
      [
        for (final row in stock)
          [
            row.name,
            row.category ?? '',
            row.quantity,
            row.unit ?? '',
            row.costValue,
          ],
      ],
      {4},
    ),
    'Notes': [
      ['Stock at the end of ${_date(asOf)}'],
      ["Valued at each item's cost price on ${_date(today)}."],
      ['An item without a cost price has no value here.'],
    ],
  };

  // ── Files ────────────────────────────────────────────────────────────────

  String nameOf(CaFile file) {
    final label = DateFormat('MMM-yyyy').format(month);
    final gstin = (shop?.gstin ?? '').replaceAll(RegExp('[^A-Za-z0-9]'), '');
    final middle = file == CaFile.gstr1 && gstin.isNotEmpty ? '_$gstin' : '';
    return '${file.fileName}${middle}_$label.${file.extension}';
  }

  Future<Uint8List> bytes(CaFile file) async {
    switch (file) {
      case CaFile.profit:
        return _profitPdf(await storelyPdfFonts());
      case CaFile.billsPdf:
        final saved = await DatabaseHelper.instance.getBillSettings();
        return _billsPdf(live, shop, saved, await storelyPdfFonts());
      default:
        final content = sheets(file);
        return Isolate.run(() => caWorkbook(content));
    }
  }

  /// Writes [chosen] to the phone's temporary folder, one at a time.
  Future<List<File>> write(Iterable<CaFile> chosen) async {
    final root = await getTemporaryDirectory();
    final folder = Directory('${root.path}/ca-files');
    // Last month's files hold customers' details: keep only this set.
    if (await folder.exists()) await folder.delete(recursive: true);
    await folder.create(recursive: true);
    return [
      for (final file in chosen)
        await File(
          '${folder.path}/${nameOf(file)}',
        ).writeAsBytes(await bytes(file)),
    ];
  }

  Future<Uint8List> _profitPdf(StorelyPdfFonts fonts) {
    final pdf = pw.Document(
      title: 'Profit and loss',
      author: shop?.name ?? 'Storely',
      theme: storelyPdfThemeFrom(fonts),
    );
    pw.Widget line(String label, double value, {bool bold = false}) {
      final style = pw.TextStyle(
        fontSize: bold ? 12 : 10.5,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      );
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          children: [
            pw.Expanded(child: pw.Text(label, style: style)),
            pw.Text(rupees(value), style: style),
          ],
        ),
      );
    }

    const small = pw.TextStyle(fontSize: 9, color: PdfColors.grey800);
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Text(
            shop?.name ?? 'Storely',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          if ((shop?.gstin ?? '').isNotEmpty)
            pw.Text('GSTIN: ${shop!.gstin}', style: small),
          pw.SizedBox(height: 14),
          pw.Text(
            'Profit and loss, ${DateFormat('MMMM yyyy').format(month)}',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text('Up to ${_date(asOf)}', style: small),
          pw.SizedBox(height: 10),
          line('Sales, less returns (without GST)', profit.sales),
          if (profit.salesWithoutCost.abs() > 0.004)
            line(
              'Less: sales of items with no cost price',
              -profit.salesWithoutCost,
            ),
          line('Less: cost of goods sold', -profit.costOfGoods),
          pw.Divider(),
          line('Gross profit', profit.grossProfit, bold: true),
          pw.SizedBox(height: 10),
          pw.Text(
            'Expenses',
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          if (profit.expensesByCategory.isEmpty)
            pw.Text('None recorded', style: small),
          for (final entry in profit.expensesByCategory.entries)
            line(entry.key, entry.value),
          pw.Divider(),
          line('Total expenses', profit.expenses),
          line('Net profit', profit.netProfit, bold: true),
          pw.SizedBox(height: 14),
          pw.Text(
            'Made from the bills and expenses in Storely. Depreciation, '
            'interest, tax and anything not recorded in Storely are not '
            'included.',
            style: small,
          ),
        ],
      ),
    );
    return pdf.save();
  }

  static Future<Uint8List> _billsPdf(
    List<Bill> bills,
    ShopProfile? shop,
    BillSettings settings,
    StorelyPdfFonts fonts,
  ) => Isolate.run(
    () => InvoiceRenderer.renderBook(
      [
        for (final bill in bills)
          InvoiceView.build(
            bill: bill,
            shop: shop,
            settings: settings,
            paper: InvoicePaper.a4,
            copies: 1,
          ),
      ],
      title: 'All bills',
      fonts: fonts,
    ),
  );
}

/// [sheets] as an Excel file. Text that Excel could run as a formula is
/// quoted.
Uint8List caWorkbook(CaSheets sheets) {
  final book = xl.Excel.createExcel();
  final defaultSheet = book.getDefaultSheet();
  for (final entry in sheets.entries) {
    final sheet = book[entry.key];
    for (final row in entry.value) {
      sheet.appendRow([
        for (final cell in row)
          cell is num
              ? xl.DoubleCellValue(cell.toDouble())
              : xl.TextCellValue(Gstr1Export.safeText(cell)),
      ]);
    }
  }
  if (defaultSheet != null) book.delete(defaultSheet);
  return Uint8List.fromList(book.encode()!);
}
