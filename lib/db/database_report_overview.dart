part of 'database_helper.dart';

// The Reports page. Formulas: docs/reports-kpis.md.
//
// Every figure is built from the same rows as Home and the detailed reports,
// so a card always agrees with the report it opens:
// - Cancelled bills are soft-deleted with their items and payments, so they
//   count nowhere.
// - Credit notes are stored with negative amounts and quantities, so they
//   reduce sales, profit and items sold on the day of the return.

/// One bar of the sales card. [end] is exclusive.
class SalesBar {
  final DateTime start;
  final DateTime end;
  final double sales;

  const SalesBar({required this.start, required this.end, required this.sales});
}

/// Sales and money received in one period.
class SalesFigures {
  /// Invoice value including GST, less returns, paid or not.
  final double sales;

  /// What is still owed today on this period's bills.
  final double stillToCome;

  /// Money that came in during the period, for any bill (old dues too), less
  /// refunds.
  final double received;

  /// [received] by method: cash, upi, card, bank... Methods with nothing
  /// received are left out.
  final Map<String, double> receivedByMethod;

  /// Invoices made. Credit notes are not bills.
  final int billCount;

  const SalesFigures({
    required this.sales,
    required this.stillToCome,
    required this.received,
    required this.receivedByMethod,
    required this.billCount,
  });

  /// The part of [sales] already paid. With [stillToCome] it always adds up to
  /// [sales]; [received] does not, as it includes payments for older bills.
  double get receivedOnSales => roundMoney(sales - stillToCome);

  double get averageBill => billCount == 0 ? 0 : roundMoney(sales / billCount);
}

/// What the shop owes one supplier.
class SupplierDueRow {
  final int partyId;
  final String name;
  final String? phone;
  final double amount;

  const SupplierDueRow({
    required this.partyId,
    required this.name,
    required this.phone,
    required this.amount,
  });
}

/// What the shop owes its suppliers now, biggest first.
class SupplierDues {
  final List<SupplierDueRow> rows;

  /// Purchases saved without saying whether they were paid. They are not in
  /// [total], so the shop may owe more.
  final int purchasesWithoutPayment;

  const SupplierDues({
    required this.rows,
    required this.purchasesWithoutPayment,
  });

  double get total => roundMoney(rows.fold(0.0, (s, r) => s + r.amount));
}

/// Everything the top of the Reports page shows.
class ReportOverview {
  final ReportPeriod period;
  final SalesFigures current;
  final SalesFigures previous;

  /// Sales over the period, with empty bars where nothing was sold.
  final List<SalesBar> bars;

  /// Returns (credit notes) already taken off [current] sales, as a positive
  /// amount, and how many there were.
  final double returns;
  final int returnCount;

  /// Owed by customers now, on all bills and opening balances.
  final double toCollect;
  final int customersToCollect;

  /// The part of [toCollect] older than 30 days.
  final double overdue;

  /// Tracked items at or below their minimum stock, sold-out ones included.
  final int lowStockCount;
  final int outOfStockCount;

  // Owner and admin only: null when costs were not asked for.
  final ProfitAndLoss? profit;
  final ProfitAndLoss? previousProfit;

  /// Stock received on supplier bills, as on the Purchases screen.
  final double? purchases;
  final double? previousPurchases;

  /// Stock added straight to items, without a supplier bill.
  final double? stockAdded;
  final SupplierDues? toPay;

  /// Stock on hand at cost, as in the stock value report.
  final double? stockValue;

  const ReportOverview({
    required this.period,
    required this.current,
    required this.previous,
    required this.bars,
    required this.returns,
    required this.returnCount,
    required this.toCollect,
    required this.customersToCollect,
    required this.overdue,
    required this.lowStockCount,
    required this.outOfStockCount,
    this.profit,
    this.previousProfit,
    this.purchases,
    this.previousPurchases,
    this.stockAdded,
    this.toPay,
    this.stockValue,
  });
}

/// One item's sales in a period, net of returns.
class ItemSalesRow {
  final int? productId;
  final String name;
  final String? unit;
  final double quantity;

  /// Including GST, after discount.
  final double sales;

  /// Null when no sale of the item has a cost price.
  final double? profit;

  const ItemSalesRow({
    required this.productId,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.sales,
    required this.profit,
  });
}

enum ItemSalesOrder { sales, quantity, profit }

/// One customer's bills in a period, net of returns.
class CustomerSalesRow {
  final int? partyId;

  /// Null for walk-in sales, which share one row.
  final String? name;
  final String? phone;
  final int billCount;
  final double sales;

  /// Still owed today on these bills.
  final double stillToCome;

  const CustomerSalesRow({
    required this.partyId,
    required this.name,
    required this.phone,
    required this.billCount,
    required this.sales,
    required this.stillToCome,
  });
}

/// One bill's profit. Returns are rows of their own with negative amounts.
class BillProfitRow {
  final int billId;
  final String billNumber;
  final String customerName;
  final DateTime date;
  final bool isReturn;

  /// Bill total including GST.
  final double sales;

  /// Before GST and after discount, for lines with a cost price. Null when no
  /// line has one.
  final double? profit;

  /// Some lines have no cost price, so [profit] covers only part of the bill.
  final bool costMissing;

  const BillProfitRow({
    required this.billId,
    required this.billNumber,
    required this.customerName,
    required this.date,
    required this.isReturn,
    required this.sales,
    required this.profit,
    required this.costMissing,
  });
}

mixin DatabaseReportOverview {
  Future<Database> get database;
  Future<HomeFinancials> getHomeFinancials({
    required String shopId,
    required HomeDateRange current,
    required HomeDateRange previous,
    required bool includeProfit,
  });
  Future<ProfitAndLoss> profitAndLoss({String? from, String? to});
  Future<List<AgeingRow>> receivablesAgeing({DateTime? asOf});
  Future<List<PurchaseRow>> purchaseRegister({
    required String from,
    required String to,
  });
  Future<List<StockValueRow>> stockValuation({String? asOf});
  Future<double> getLowStockThreshold();
  Future<int> getLowStockCount({
    required String shopId,
    required double threshold,
  });
  Future<int> kpiOutOfStockCount();
  Future<SupplierDues> supplierDues();

  /// The sales card and KPI cards. Pass [includeCosts] only for people who may
  /// see costs: profit, purchases, supplier dues and stock value are null
  /// without it. Without [includePurchases] (this phone holds no supplier
  /// bills) purchases and supplier dues are null.
  Future<ReportOverview> reportOverview(
    ReportPeriod period, {
    required bool includeCosts,
    bool includePurchases = true,
  }) async {
    final db = await database;
    final shopId = await _activeShopId(db);
    Future<(HomeFinancials, SalesFigures)> figures(HomeDateRange dates) async {
      final home = await getHomeFinancials(
        shopId: shopId,
        current: dates,
        previous: period.previous,
        includeProfit: false,
      );
      return (
        home,
        SalesFigures(
          sales: roundMoney(home.booked),
          stillToCome: roundMoney(home.unpaid),
          received: roundMoney(home.collected),
          receivedByMethod: await _receivedByMethod(db, shopId, dates),
          billCount: home.billCount,
        ),
      );
    }

    final (home, current) = await figures(period.current);
    final (_, previous) = await figures(period.previous);
    final returns = (await db.rawQuery(
      '''
      SELECT COUNT(*) AS cnt, COALESCE(SUM(-total_amount), 0) AS total
      FROM bills
      WHERE shop_id = ? AND deleted_at IS NULL
        AND document_type = 'credit_note'
        AND created_at >= ? AND created_at < ?
      ''',
      [shopId, period.current.start, period.current.end],
    )).single;
    final dues = await receivablesAgeing();
    final purchases = includeCosts && includePurchases;
    final bought = purchases
        ? await _purchaseTotals(period.from, period.to)
        : null;
    return ReportOverview(
      period: period,
      current: current,
      previous: previous,
      bars: _salesBars(period, home),
      returns: roundMoney((returns['total'] as num).toDouble()),
      returnCount: returns['cnt'] as int,
      toCollect: roundMoney(dues.fold(0.0, (s, r) => s + r.total)),
      customersToCollect: dues.length,
      // The last two ageing buckets are 31-60 and 60+ days.
      overdue: roundMoney(
        dues.fold(0.0, (s, r) => s + r.buckets[2] + r.buckets[3]),
      ),
      lowStockCount: await getLowStockCount(
        shopId: shopId,
        threshold: await getLowStockThreshold(),
      ),
      outOfStockCount: await kpiOutOfStockCount(),
      profit: includeCosts
          ? await profitAndLoss(from: period.from, to: period.to)
          : null,
      previousProfit: includeCosts
          ? await profitAndLoss(
              from: period.previousFrom,
              to: period.previousTo,
            )
          : null,
      purchases: bought?.bills,
      previousPurchases: purchases
          ? (await _purchaseTotals(
              period.previousFrom,
              period.previousTo,
            )).bills
          : null,
      stockAdded: bought?.added,
      toPay: purchases ? await supplierDues() : null,
      stockValue: includeCosts
          ? roundMoney(
              (await stockValuation()).fold(0.0, (s, r) => s + r.costValue),
            )
          : null,
    );
  }

  Future<Map<String, double>> _receivedByMethod(
    Database db,
    String shopId,
    HomeDateRange dates,
  ) async {
    // Adjusting a return against a bill moves no money.
    final rows = await db.rawQuery(
      '''
      SELECT p.payment_method AS method, ROUND(SUM(p.amount), 2) AS amount
      FROM bill_payments p
      JOIN bills b ON b.uuid = p.bill_uuid AND b.shop_id = p.shop_id
      WHERE p.shop_id = ? AND p.deleted_at IS NULL AND b.deleted_at IS NULL
        AND p.payment_method <> 'credit_note'
        AND p.received_at >= ? AND p.received_at < ?
      GROUP BY p.payment_method
      HAVING ABS(SUM(p.amount)) > 0.005
      ORDER BY amount DESC
      ''',
      [shopId, dates.start, dates.end],
    );
    return {
      for (final row in rows)
        row['method'] as String: (row['amount'] as num).toDouble(),
    };
  }

  /// Stock bought in the period: on supplier bills, and added without one.
  Future<({double bills, double added})> _purchaseTotals(
    String from,
    String to,
  ) async {
    final rows = await purchaseRegister(from: from, to: to);
    double total(bool fromBill) => roundMoney(
      rows
          .where((r) => r.fromBill == fromBill)
          .fold(0.0, (s, r) => s + r.amount),
    );
    return (bills: total(true), added: total(false));
  }

  /// Items sold in [from]..[to] (yyyy-MM-dd, both included), best first.
  /// [ItemSalesRow.profit] is for owners and admins.
  Future<List<ItemSalesRow>> itemSales({
    required String from,
    required String to,
    ItemSalesOrder order = ItemSalesOrder.sales,
    int? limit,
  }) async {
    final db = await database;
    final shopId = await _activeShopId(db);
    final dates = _rangeWhere('b.created_at', from, to);
    // With MAX(), SQLite takes name and unit from the item's latest bill.
    final rows = await db.rawQuery(
      '''
      SELECT bi.product_id, bi.product_name AS name, bi.unit_name AS unit,
             MAX(b.created_at) AS last_sold,
             ROUND(SUM(bi.quantity), 3) AS quantity,
             ROUND(SUM(ROUND($_lineAmount, 2)), 2) AS sales,
             ROUND(SUM($_lineProfit), 2) AS profit
      FROM bill_items bi
      JOIN bills b ON b.id = bi.bill_id
      WHERE b.shop_id = ? AND b.deleted_at IS NULL AND bi.deleted_at IS NULL
        ${dates.sql}
      GROUP BY COALESCE('p' || bi.product_id, 'n' || lower(trim(bi.product_name)))
      HAVING ABS(SUM(bi.quantity)) > 0.0005
      ORDER BY ${order.name} DESC, name COLLATE NOCASE ASC
      ${limit == null ? '' : 'LIMIT ?'}
      ''',
      [shopId, ...dates.args, ?limit],
    );
    return [
      for (final row in rows)
        ItemSalesRow(
          productId: row['product_id'] as int?,
          name: row['name'] as String,
          unit: row['unit'] as String?,
          quantity: (row['quantity'] as num).toDouble(),
          sales: (row['sales'] as num).toDouble(),
          profit: (row['profit'] as num?)?.toDouble(),
        ),
    ];
  }

  /// Customers billed in [from]..[to] (yyyy-MM-dd, both included), biggest
  /// sales first.
  Future<List<CustomerSalesRow>> customerSales({
    required String from,
    required String to,
    int? limit,
  }) async {
    final db = await database;
    final shopId = await _activeShopId(db);
    final dates = _rangeWhere('b.created_at', from, to);
    final rows = await db.rawQuery(
      '''
      SELECT party_id, name, phone, who, MAX(created_at) AS last_at,
             COUNT(CASE WHEN document_type <> 'credit_note' THEN 1 END) AS bills,
             ROUND(SUM(total_amount), 2) AS sales,
             ROUND(SUM(CASE WHEN $_outstandingBalance THEN balance_due
                            ELSE 0 END), 2) AS due
      FROM (
        SELECT b.created_at, b.document_type, b.total_amount, b.balance_due,
               p.id AS party_id,
               COALESCE(p.name, trim(b.customer_name)) AS name,
               COALESCE(p.phone, NULLIF(trim(b.customer_phone), '')) AS phone,
               CASE
                 WHEN p.id IS NOT NULL THEN 'p' || p.id
                 WHEN trim(COALESCE(b.customer_phone, '')) <> ''
                   THEN 't' || trim(b.customer_phone)
                 WHEN trim(COALESCE(b.customer_name, ''))
                   IN ('', 'Walk-in', '${Party.walkInName}') THEN 'walk-in'
                 ELSE 'n' || lower(trim(b.customer_name))
               END AS who
        FROM bills b
        LEFT JOIN parties p ON p.id = b.customer_id AND p.deleted_at IS NULL
        WHERE b.shop_id = ? AND b.deleted_at IS NULL ${dates.sql}
      )
      GROUP BY who
      ORDER BY sales DESC, name COLLATE NOCASE ASC
      ${limit == null ? '' : 'LIMIT ?'}
      ''',
      [shopId, ...dates.args, ?limit],
    );
    return [
      for (final row in rows)
        CustomerSalesRow(
          partyId: row['party_id'] as int?,
          name: row['who'] == 'walk-in' ? null : row['name'] as String?,
          phone: row['phone'] as String?,
          billCount: row['bills'] as int,
          sales: (row['sales'] as num).toDouble(),
          stillToCome: (row['due'] as num).toDouble(),
        ),
    ];
  }

  /// Profit on each bill in [from]..[to] (yyyy-MM-dd, both included), newest
  /// first. The profits add up to [ProfitAndLoss.grossProfit]. For owners and
  /// admins.
  Future<List<BillProfitRow>> billProfits({
    required String from,
    required String to,
  }) async {
    final db = await database;
    final shopId = await _activeShopId(db);
    final dates = _rangeWhere('b.created_at', from, to);
    final rows = await db.rawQuery(
      '''
      SELECT b.id, b.bill_number, b.customer_name, b.created_at,
             b.document_type, b.total_amount,
             ROUND(SUM($_lineProfit), 2) AS profit,
             COUNT(CASE WHEN bi.cost_snapshot <= 0 THEN 1 END) AS uncosted
      FROM bills b
      LEFT JOIN bill_items bi ON bi.bill_id = b.id AND bi.deleted_at IS NULL
      WHERE b.shop_id = ? AND b.deleted_at IS NULL ${dates.sql}
      GROUP BY b.id
      ORDER BY b.created_at DESC, b.id DESC
      ''',
      [shopId, ...dates.args],
    );
    return [
      for (final row in rows)
        BillProfitRow(
          billId: row['id'] as int,
          billNumber: row['bill_number'] as String,
          customerName: row['customer_name'] as String,
          date: DateTime.parse(row['created_at'] as String),
          isReturn: row['document_type'] == Bill.documentCreditNote,
          sales: (row['total_amount'] as num).toDouble(),
          profit: (row['profit'] as num?)?.toDouble(),
          costMissing: (row['uncosted'] as int) > 0,
        ),
    ];
  }
}

List<SalesBar> _salesBars(ReportPeriod period, HomeFinancials home) {
  final first = DateTime.parse(period.current.start);
  final end = DateTime.parse(period.current.end);
  if (period.barUnit == SalesBarUnit.hour) {
    return [
      for (final (hour, sales) in home.salesByHour.indexed)
        SalesBar(
          start: DateTime(first.year, first.month, first.day, hour),
          end: DateTime(first.year, first.month, first.day, hour + 1),
          sales: roundMoney(sales),
        ),
    ];
  }
  final bars = <SalesBar>[];
  for (var start = first; start.isBefore(end);) {
    var stop = switch (period.barUnit) {
      SalesBarUnit.month => DateTime(start.year, start.month + 1),
      SalesBarUnit.week => DateTime(start.year, start.month, start.day + 7),
      _ => DateTime(start.year, start.month, start.day + 1),
    };
    if (stop.isAfter(end)) stop = end;
    var sales = 0.0;
    for (
      var day = start;
      day.isBefore(stop);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      sales += home.salesByDay[_dateOnly(day)] ?? 0;
    }
    bars.add(SalesBar(start: start, end: stop, sales: roundMoney(sales)));
    start = stop;
  }
  return bars;
}
