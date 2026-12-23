part of 'database_helper.dart';

// ── KPI Query Mixin ──
// All queries run against local SQLite (offline-first).
// Date strings stored as ISO-8601 TEXT (e.g. "2024-03-15T10:30:00.000").
// SQLite date functions use substr() on that prefix.

// Definitions used across the dashboard (match Home and GST law):
// - Sales / revenue = every non-cancelled bill (invoice value), paid or not.
//   GST is owed on the invoice, not on payment.
// - Collected = payments actually received (bill_payments).
// - Line profit = (taxable value after discount - cost) x qty. GST is never
//   profit, and the bill discount reduces it. A line with no cost price (cost 0)
//   has no known profit, so it is left out of profit and margin.
const _lineProfit =
    '(CASE WHEN bi.cost_snapshot > 0 THEN '
    '(bi.taxable_value_snapshot - bi.cost_snapshot) * bi.quantity END)';
const _lineNetRevenue =
    '(CASE WHEN bi.cost_snapshot > 0 THEN '
    'bi.taxable_value_snapshot * bi.quantity END)';
const _lineAmount =
    '((bi.taxable_value_snapshot + bi.gst_snapshot) * bi.quantity)';

typedef HomeFinancials = ({
  double booked,
  double previousBooked,
  double collected,
  double cash,
  double upi,
  double card,
  double other,
  double? grossProfit,
  // Invoices in the period (cancelled bills and credit notes left out).
  int billCount,
  // Still owed on bills made in the period.
  double unpaid,
  // Sales per hour of day (24 values) and per local date (yyyy-MM-dd) in
  // the period, for the Home bars.
  List<double> salesByHour,
  Map<String, double> salesByDay,
});

mixin DatabaseKpi {
  Future<Database> get database;

  // ──────────────────────────────────────────
  // 💰 SALES & REVENUE
  // ──────────────────────────────────────────

  Future<HomeFinancials> getHomeFinancials({
    required String shopId,
    required HomeDateRange current,
    required HomeDateRange previous,
    required bool includeProfit,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      Future<double> booked(HomeDateRange dates) async {
        final rows = await txn.rawQuery(
          '''
          SELECT COALESCE(SUM(total_amount), 0) AS total
          FROM bills
          WHERE shop_id = ? AND deleted_at IS NULL
            AND created_at >= ? AND created_at < ?
          ''',
          [shopId, dates.start, dates.end],
        );
        return (rows.single['total'] as num).toDouble();
      }

      final sales = await booked(current);
      final previousSales = await booked(previous);
      final payments = (await txn.rawQuery(
        '''
        SELECT COALESCE(SUM(p.amount), 0) AS total,
               COALESCE(SUM(CASE WHEN p.payment_method = 'cash' THEN p.amount END), 0) AS cash,
               COALESCE(SUM(CASE WHEN p.payment_method = 'upi' THEN p.amount END), 0) AS upi,
               COALESCE(SUM(CASE WHEN p.payment_method = 'card' THEN p.amount END), 0) AS card,
               COALESCE(SUM(CASE WHEN p.payment_method NOT IN ('cash', 'upi', 'card')
                                 THEN p.amount END), 0) AS other
        FROM bill_payments p
        JOIN bills b ON b.uuid = p.bill_uuid AND b.shop_id = p.shop_id
        WHERE p.shop_id = ? AND p.deleted_at IS NULL AND b.deleted_at IS NULL
          AND p.received_at >= ? AND p.received_at < ?
        ''',
        [shopId, current.start, current.end],
      )).single;
      final invoices = (await txn.rawQuery(
        '''
        SELECT COUNT(CASE WHEN cancelled_at IS NULL
                           AND document_type != 'credit_note' THEN 1 END) AS cnt,
               COALESCE(SUM(CASE WHEN $_outstandingBalance THEN balance_due END), 0)
                 AS unpaid
        FROM bills
        WHERE shop_id = ? AND deleted_at IS NULL
          AND created_at >= ? AND created_at < ?
        ''',
        [shopId, current.start, current.end],
      )).single;
      final trendRows = await txn.rawQuery(
        '''
        SELECT substr(created_at, 1, 10) AS day,
               CAST(substr(created_at, 12, 2) AS INTEGER) AS hour,
               COALESCE(SUM(total_amount), 0) AS total
        FROM bills
        WHERE shop_id = ? AND deleted_at IS NULL
          AND created_at >= ? AND created_at < ?
        GROUP BY day, hour
        ''',
        [shopId, current.start, current.end],
      );
      final salesByHour = List<double>.filled(24, 0);
      final salesByDay = <String, double>{};
      for (final row in trendRows) {
        final total = (row['total'] as num).toDouble();
        final hour = (row['hour'] as num?)?.toInt() ?? 0;
        if (hour >= 0 && hour < 24) salesByHour[hour] += total;
        final day = row['day'] as String;
        salesByDay[day] = (salesByDay[day] ?? 0) + total;
      }
      double? grossProfit;
      if (includeProfit) {
        // Reuse the KPI line calculation, but hide the aggregate if any
        // line has an unknown cost rather than displaying partial profit.
        final rows = await txn.rawQuery(
          '''
          SELECT CASE
                   WHEN COUNT(*) = COUNT($_lineProfit)
                   THEN ROUND(SUM($_lineProfit), 2)
                 END AS profit
          FROM bills b
          JOIN bill_items bi ON bi.bill_id = b.id AND bi.shop_id = b.shop_id
          WHERE b.shop_id = ? AND b.deleted_at IS NULL AND bi.deleted_at IS NULL
            AND b.created_at >= ? AND b.created_at < ?
          ''',
          [shopId, current.start, current.end],
        );
        grossProfit = (rows.single['profit'] as num?)?.toDouble();
      }
      return (
        booked: sales,
        previousBooked: previousSales,
        collected: (payments['total'] as num).toDouble(),
        cash: (payments['cash'] as num).toDouble(),
        upi: (payments['upi'] as num).toDouble(),
        card: (payments['card'] as num).toDouble(),
        other: (payments['other'] as num).toDouble(),
        grossProfit: grossProfit,
        billCount: (invoices['cnt'] as num).toInt(),
        unpaid: (invoices['unpaid'] as num).toDouble(),
        salesByHour: salesByHour,
        salesByDay: salesByDay,
      );
    });
  }

  Future<double> kpiTotalRevenue({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    final r = await db.rawQuery('''
      SELECT COALESCE(SUM(total_amount), 0) AS v
      FROM bills b
      WHERE b.deleted_at IS NULL $where
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  /// Payments received in the period, whichever bill they belong to.
  Future<double> kpiCollected({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('p.received_at', from, to) + await _shopScope(db, 'p');
    final r = await db.rawQuery('''
      SELECT COALESCE(SUM(p.amount), 0) AS v
      FROM bill_payments p
      JOIN bills b ON b.uuid = p.bill_uuid
      WHERE p.deleted_at IS NULL AND b.deleted_at IS NULL $where
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<List<Map<String, dynamic>>> kpiDailyRevenueTrend({
    String? from,
    String? to,
  }) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    return db.rawQuery('''
      SELECT substr(b.created_at, 1, 10) AS day,
             COALESCE(SUM(b.total_amount), 0) AS revenue
      FROM bills b
      WHERE b.deleted_at IS NULL $where
      GROUP BY day ORDER BY day ASC
    ''');
  }

  Future<List<Map<String, dynamic>>> kpiRevenueByPaymentMethod({
    String? from,
    String? to,
  }) async {
    final db = await database;
    final where =
        _dateWhere('p.received_at', from, to) + await _shopScope(db, 'p');
    return db.rawQuery('''
      SELECT COALESCE(p.payment_method, 'cash') AS method,
             COALESCE(SUM(p.amount), 0) AS total
      FROM bill_payments p
      JOIN bills b ON b.uuid = p.bill_uuid
      WHERE p.deleted_at IS NULL AND b.deleted_at IS NULL $where
      GROUP BY method ORDER BY total DESC
    ''');
  }

  Future<double> kpiAverageOrderValue({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    final r = await db.rawQuery('''
      SELECT COALESCE(SUM(total_amount), 0) * 1.0
           / NULLIF(SUM((CASE WHEN b.document_type = 'credit_note' THEN 0 ELSE 1 END)), 0) AS v
      FROM bills b
      WHERE b.deleted_at IS NULL $where
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<double> kpiDiscountRate({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    final r = await db.rawQuery('''
      SELECT ROUND(COALESCE(SUM(discount_amount), 0) * 100.0
           / NULLIF(SUM(subtotal_amount), 0), 2) AS v
      FROM bills b
      WHERE b.deleted_at IS NULL $where
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<Map<String, dynamic>> kpiUnpaidBillsValue({String? shopId}) async {
    final db = await database;
    shopId ??= await _activeShopId(db);
    final r = await db.rawQuery(
      '''
      SELECT COUNT(*) AS cnt,
             COALESCE(SUM(balance_due), 0) AS total
      FROM bills
      WHERE deleted_at IS NULL AND $_outstandingBalance
        AND shop_id = ?
      ''',
      [shopId],
    );
    return {
      'count': (r.first['cnt'] as num?)?.toInt() ?? 0,
      'total': (r.first['total'] as num?)?.toDouble() ?? 0.0,
    };
  }

  Future<List<Map<String, dynamic>>> kpiRevenueByCategory({
    String? from,
    String? to,
  }) async {
    final db = await database;
    final where =
        _dateWhere('bi.created_at', from, to) + await _shopScope(db, 'bi');
    return db.rawQuery('''
      SELECT COALESCE(c.name, 'Uncategorised') AS category,
             COALESCE(SUM($_lineAmount), 0) AS revenue
      FROM bill_items bi
      LEFT JOIN products p ON bi.product_id = p.id
      LEFT JOIN categories c ON p.category_id = c.id
      WHERE bi.deleted_at IS NULL $where
      GROUP BY category ORDER BY revenue DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> kpiBusyDayOfWeek({
    String? from,
    String? to,
  }) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    // SQLite: strftime('%w', date) => 0=Sunday, 1=Monday ... 6=Saturday
    return db.rawQuery('''
      SELECT CAST(strftime('%w', substr(b.created_at, 1, 10)) AS INTEGER) AS dow,
             SUM((CASE WHEN b.document_type = 'credit_note' THEN 0 ELSE 1 END)) AS bills,
             COALESCE(SUM(b.total_amount), 0) AS revenue
      FROM bills b
      WHERE b.deleted_at IS NULL $where
      GROUP BY dow ORDER BY dow ASC
    ''');
  }

  // ──────────────────────────────────────────
  // 📈 PROFITABILITY
  // ──────────────────────────────────────────

  Future<double> kpiGrossProfit({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('bi.created_at', from, to) + await _shopScope(db, 'bi');
    final r = await db.rawQuery('''
      SELECT ROUND(COALESCE(SUM($_lineProfit), 0), 2) AS v
      FROM bill_items bi
      WHERE bi.deleted_at IS NULL $where
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<List<Map<String, dynamic>>> kpiMonthlyProfitTrend({
    String? from,
    String? to,
  }) async {
    final db = await database;
    final where =
        _dateWhere('bi.created_at', from, to) + await _shopScope(db, 'bi');
    return db.rawQuery('''
      SELECT substr(bi.created_at, 1, 7) AS month,
             ROUND(COALESCE(SUM($_lineProfit), 0), 2) AS profit
      FROM bill_items bi
      WHERE bi.deleted_at IS NULL $where
      GROUP BY month ORDER BY month ASC
    ''');
  }

  Future<double> kpiGrossMarginPercent({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('bi.created_at', from, to) + await _shopScope(db, 'bi');
    final r = await db.rawQuery('''
      SELECT ROUND(
        COALESCE(SUM($_lineProfit), 0) * 100.0
        / NULLIF(SUM($_lineNetRevenue), 0), 2) AS v
      FROM bill_items bi
      WHERE bi.deleted_at IS NULL $where
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  /// Partner commission set per bill in the profit sheet: a percentage of
  /// that bill's profit (only when the bill made a profit).
  Future<double> kpiTotalCommissionPaid({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    final r = await db.rawQuery('''
      SELECT ROUND(COALESCE(SUM(
        CASE WHEN profit > 0 THEN profit * pct / 100.0 ELSE 0 END
      ), 0), 2) AS v
      FROM (
        SELECT b.profit_commission_percent AS pct,
               SUM($_lineProfit) AS profit
        FROM bills b
        JOIN bill_items bi ON bi.bill_id = b.id AND bi.deleted_at IS NULL
        WHERE b.deleted_at IS NULL AND b.profit_commission_percent > 0 $where
        GROUP BY b.id
      )
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<double> kpiNetProfitAfterCommission({String? from, String? to}) async {
    final profit = await kpiGrossProfit(from: from, to: to);
    final commission = await kpiTotalCommissionPaid(from: from, to: to);
    return double.parse((profit - commission).toStringAsFixed(2));
  }

  Future<List<Map<String, dynamic>>> kpiTopProfitItems({
    String? from,
    String? to,
    int limit = 10,
  }) async {
    final db = await database;
    final where =
        _dateWhere('bi.created_at', from, to) + await _shopScope(db, 'bi');
    return db.rawQuery('''
      SELECT bi.product_name AS name,
             ROUND(COALESCE(SUM($_lineProfit), 0), 2) AS profit
      FROM bill_items bi
      WHERE bi.deleted_at IS NULL $where
      GROUP BY bi.product_id, bi.product_name
      ORDER BY profit DESC LIMIT $limit
    ''');
  }

  Future<List<Map<String, dynamic>>> kpiTopNonProfitItems({
    String? from,
    String? to,
    int limit = 10,
  }) async {
    final db = await database;
    final where =
        _dateWhere('bi.created_at', from, to) + await _shopScope(db, 'bi');
    return db.rawQuery('''
      SELECT bi.product_name AS name,
             ROUND(COALESCE(SUM($_lineProfit), 0), 2) AS profit,
             ROUND(COALESCE(SUM($_lineProfit), 0) * 100.0
                   / NULLIF(SUM($_lineNetRevenue), 0), 2) AS margin_pct
      FROM bill_items bi
      WHERE bi.deleted_at IS NULL $where
      GROUP BY bi.product_id, bi.product_name
      HAVING SUM(bi.quantity) > 0
      ORDER BY margin_pct ASC LIMIT $limit
    ''');
  }

  Future<List<Map<String, dynamic>>> kpiProfitByCategory({
    String? from,
    String? to,
  }) async {
    final db = await database;
    final where =
        _dateWhere('bi.created_at', from, to) + await _shopScope(db, 'bi');
    return db.rawQuery('''
      SELECT COALESCE(c.name, 'Uncategorised') AS category,
             ROUND(COALESCE(SUM($_lineProfit), 0), 2) AS profit
      FROM bill_items bi
      LEFT JOIN products p ON bi.product_id = p.id
      LEFT JOIN categories c ON p.category_id = c.id
      WHERE bi.deleted_at IS NULL $where
      GROUP BY category ORDER BY profit DESC
    ''');
  }

  /// Output GST on all bills raised in the period (owed on the invoice,
  /// whether or not it has been paid).
  Future<double> kpiGstCollected({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    final r = await db.rawQuery('''
      SELECT ROUND(COALESCE(SUM(
        b.cgst_amount + b.sgst_amount + b.igst_amount
      ), 0), 2) AS v
      FROM bills b
      WHERE b.deleted_at IS NULL $where
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  // ──────────────────────────────────────────
  // 📦 INVENTORY
  // ──────────────────────────────────────────

  Future<double> kpiTotalInventoryValue() async {
    final db = await database;
    final r = await db.rawQuery('''
      SELECT ROUND(COALESCE(SUM(quantity_cache * purchase_price), 0), 2) AS v
      FROM products
      WHERE deleted_at IS NULL${await _shopScope(db, '')}
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<int> kpiOutOfStockCount() async {
    final db = await database;
    final r = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM products
      WHERE deleted_at IS NULL AND track_stock = 1 AND quantity_cache <= 0
        ${await _shopScope(db, '')}
    ''');
    return (r.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<List<Map<String, dynamic>>> kpiLowStockProducts({
    double threshold = 5,
  }) async {
    final db = await database;
    return db.rawQuery(
      '''
      SELECT name, quantity_cache AS quantity
      FROM products
      WHERE deleted_at IS NULL
        AND track_stock = 1
        AND quantity_cache > 0
        AND quantity_cache <= COALESCE(reorder_level, ?)
        ${await _shopScope(db, '')}
      ORDER BY quantity_cache ASC
    ''',
      [threshold],
    );
  }

  Future<double> kpiInventoryTurnoverRate({String? from, String? to}) async {
    // Units sold / avg quantity on hand
    final db = await database;
    final where =
        _dateWhere('sm.created_at', from, to) + await _shopScope(db, 'sm');
    final soldR = await db.rawQuery('''
      SELECT COALESCE(SUM(ABS(sm.quantity_delta)), 0) AS sold
      FROM stock_movements sm
      WHERE sm.deleted_at IS NULL AND sm.movement_type = 'sale' $where
    ''');
    final avgR = await db.rawQuery('''
      SELECT COALESCE(AVG(quantity_cache), 0) AS avg_qty
      FROM products WHERE deleted_at IS NULL${await _shopScope(db, '')}
    ''');
    final sold = (soldR.first['sold'] as num?)?.toDouble() ?? 0;
    final avg = (avgR.first['avg_qty'] as num?)?.toDouble() ?? 0;
    if (avg == 0) return 0;
    return sold / avg;
  }

  Future<List<Map<String, dynamic>>> kpiDeadStock({
    int days = 30,
    DateTime? now,
  }) async {
    final db = await database;
    final cutoff = (now ?? DateTime.now())
        .subtract(Duration(days: days))
        .toIso8601String()
        .substring(0, 10);
    return db.rawQuery(
      '''
      SELECT p.name, p.quantity_cache AS quantity
      FROM products p
      WHERE p.deleted_at IS NULL${await _shopScope(db, 'p')}
        AND p.quantity_cache > 0
        AND p.id NOT IN (
          SELECT DISTINCT product_id FROM bill_items
          WHERE deleted_at IS NULL
            AND product_id IS NOT NULL
            AND substr(created_at, 1, 10) >= ?
        )
      ORDER BY p.quantity_cache DESC
    ''',
      [cutoff],
    );
  }

  Future<List<Map<String, dynamic>>> kpiTopSuppliers({
    String? from,
    String? to,
    int limit = 10,
  }) async {
    final db = await database;
    final where =
        _dateWhere('sm.created_at', from, to) + await _shopScope(db, 'sm');
    return db.rawQuery('''
      SELECT COALESCE(s.name, 'Unknown') AS name,
             ROUND(COALESCE(SUM(ABS(sm.quantity_delta)), 0), 2) AS units_received,
             ROUND(COALESCE(SUM(ABS(sm.quantity_delta) * COALESCE(sm.unit_cost, 0)), 0), 2) AS value_received
      FROM stock_movements sm
      LEFT JOIN parties s ON sm.supplier_id = s.id
      WHERE sm.deleted_at IS NULL AND sm.movement_type = 'purchase' $where
        AND sm.supplier_id IS NOT NULL
      GROUP BY sm.supplier_id, s.name
      ORDER BY value_received DESC LIMIT $limit
    ''');
  }

  Future<int> kpiStockAdjustmentFrequency({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('sm.created_at', from, to) + await _shopScope(db, 'sm');
    final r = await db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM stock_movements sm
      WHERE sm.deleted_at IS NULL AND sm.movement_type = 'adjustment' $where
    ''');
    return (r.first['cnt'] as num?)?.toInt() ?? 0;
  }

  // ──────────────────────────────────────────
  // 👥 CUSTOMERS
  // ──────────────────────────────────────────

  /// Per customer party: bills, sales and last bill, from live sales bills.
  static const _customerStats = '''
    WITH stats AS (
      SELECT p.id, p.name, p.phone, p.created_at,
             COUNT(b.id) AS bill_count,
             COALESCE(SUM(b.total_amount), 0) AS total_purchase_amount,
             MAX(b.created_at) AS last_purchase_at
      FROM parties p
      LEFT JOIN bills b ON b.customer_id = p.id AND b.deleted_at IS NULL
        AND b.document_type != 'credit_note'
      WHERE p.party_type = 'customer' AND p.deleted_at IS NULL
        AND p.shop_id = ?
      GROUP BY p.id
    )
  ''';

  Future<int> kpiTotalActiveCustomers() async {
    final db = await database;
    final r = await db.rawQuery(
      '$_customerStats SELECT COUNT(*) AS cnt FROM stats WHERE bill_count > 0',
      [await _activeShopId(db)],
    );
    return (r.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<int> kpiNewCustomersAcquired({String? from, String? to}) async {
    final db = await database;
    final r = await db.rawQuery(
      '$_customerStats SELECT COUNT(*) AS cnt FROM stats WHERE 1 = 1'
      '${from == null ? '' : ' AND substr(created_at, 1, 10) >= ?'}'
      '${to == null ? '' : ' AND substr(created_at, 1, 10) <= ?'}',
      [await _activeShopId(db), ?from, ?to],
    );
    return (r.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<double> kpiRepeatCustomerRate() async {
    final db = await database;
    final r = await db.rawQuery(
      '''
      $_customerStats
      SELECT ROUND(
        CAST(SUM(CASE WHEN bill_count > 1 THEN 1 ELSE 0 END) AS REAL)
        / NULLIF(SUM(CASE WHEN bill_count > 0 THEN 1 ELSE 0 END), 0) * 100, 2
      ) AS v
      FROM stats
    ''',
      [await _activeShopId(db)],
    );
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<double> kpiAvgCustomerLifetimeValue() async {
    final db = await database;
    final r = await db.rawQuery(
      '''
      $_customerStats
      SELECT ROUND(COALESCE(AVG(total_purchase_amount), 0), 2) AS v
      FROM stats WHERE bill_count > 0
    ''',
      [await _activeShopId(db)],
    );
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<List<Map<String, dynamic>>> kpiTop10CustomersByRevenue() async {
    final db = await database;
    return db.rawQuery(
      '''
      $_customerStats
      SELECT name, phone, total_purchase_amount, bill_count
      FROM stats ORDER BY total_purchase_amount DESC LIMIT 10
    ''',
      [await _activeShopId(db)],
    );
  }

  Future<int> kpiLapsedCustomers({int days = 60}) async {
    final db = await database;
    final cutoff = DateTime.now()
        .subtract(Duration(days: days))
        .toIso8601String()
        .substring(0, 10);
    final r = await db.rawQuery(
      '''
      $_customerStats
      SELECT COUNT(*) AS cnt FROM stats
      WHERE bill_count > 0 AND substr(last_purchase_at, 1, 10) < ?
    ''',
      [await _activeShopId(db), cutoff],
    );
    return (r.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<double> kpiAvgBillsPerCustomer() async {
    final db = await database;
    final r = await db.rawQuery(
      '''
      $_customerStats
      SELECT ROUND(COALESCE(AVG(CAST(bill_count AS REAL)), 0), 2) AS v
      FROM stats WHERE bill_count > 0
    ''',
      [await _activeShopId(db)],
    );
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  // ──────────────────────────────────────────
  // 🛍 PRODUCTS
  // ──────────────────────────────────────────

  Future<List<Map<String, dynamic>>> kpiTop10ProductsByRevenue({
    String? from,
    String? to,
  }) async {
    final db = await database;
    final where =
        _dateWhere('bi.created_at', from, to) + await _shopScope(db, 'bi');
    return db.rawQuery('''
      SELECT bi.product_name AS name,
             ROUND(COALESCE(SUM($_lineAmount), 0), 2) AS revenue,
             ROUND(COALESCE(SUM(bi.quantity), 0), 2) AS units
      FROM bill_items bi
      WHERE bi.deleted_at IS NULL $where
      GROUP BY bi.product_id, bi.product_name
      ORDER BY revenue DESC LIMIT 10
    ''');
  }

  Future<List<Map<String, dynamic>>> kpiTop10ProductsByQuantity({
    String? from,
    String? to,
  }) async {
    final db = await database;
    final where =
        _dateWhere('bi.created_at', from, to) + await _shopScope(db, 'bi');
    return db.rawQuery('''
      SELECT bi.product_name AS name,
             ROUND(COALESCE(SUM(bi.quantity), 0), 2) AS units_sold
      FROM bill_items bi
      WHERE bi.deleted_at IS NULL $where
      GROUP BY bi.product_id, bi.product_name
      ORDER BY units_sold DESC LIMIT 10
    ''');
  }

  Future<List<Map<String, dynamic>>> kpiSlowMovingProducts({
    String? from,
    String? to,
    int days = 30,
    double threshold = 3,
  }) async {
    final db = await database;
    final cutoff = DateTime.now()
        .subtract(Duration(days: days))
        .toIso8601String()
        .substring(0, 10);
    return db.rawQuery(
      '''
      SELECT bi.product_name AS name,
             ROUND(COALESCE(SUM(bi.quantity), 0), 2) AS qty_sold
      FROM bill_items bi
      WHERE bi.deleted_at IS NULL${await _shopScope(db, 'bi')}
        AND substr(bi.created_at, 1, 10) >= ?
      GROUP BY bi.product_id, bi.product_name
      HAVING qty_sold < ?
      ORDER BY qty_sold ASC
    ''',
      [cutoff, threshold],
    );
  }

  Future<int> kpiNewProductsAdded({String? from, String? to}) async {
    final db = await database;
    var clause = 'WHERE deleted_at IS NULL${await _shopScope(db, '')}';
    final args = <Object?>[];
    if (from != null) {
      clause += ' AND substr(created_at,1,10) >= ?';
      args.add(from);
    }
    if (to != null) {
      clause += ' AND substr(created_at,1,10) <= ?';
      args.add(to);
    }
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM products $clause',
      args,
    );
    return (r.first['cnt'] as num?)?.toInt() ?? 0;
  }

  // ──────────────────────────────────────────
  // ⚙ OPERATIONS
  // ──────────────────────────────────────────

  Future<double> kpiBillsPerDay({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    final r = await db.rawQuery('''
      SELECT CAST(COUNT(*) AS REAL)
           / NULLIF(COUNT(DISTINCT substr(b.created_at, 1, 10)), 0) AS v
      FROM bills b
      WHERE b.deleted_at IS NULL AND b.document_type <> 'credit_note' $where
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<double> kpiAvgItemsPerBill({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    final r = await db.rawQuery('''
      SELECT ROUND(COALESCE(AVG(CAST(b.item_count AS REAL)), 0), 2) AS v
      FROM bills b
      WHERE b.deleted_at IS NULL AND b.document_type <> 'credit_note' $where
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<double> kpiBillVoidRate() async {
    final db = await database;
    final r = await db.rawQuery('''
      SELECT ROUND(
        CAST(SUM(CASE WHEN deleted_at IS NOT NULL THEN 1 ELSE 0 END) AS REAL)
        / NULLIF(COUNT(*), 0) * 100, 2) AS v
      FROM bills
      WHERE document_type <> 'credit_note'${await _shopScope(db, '')}
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<int> kpiMultiDeviceActivity({String? from, String? to}) async {
    final db = await database;
    final where =
        _dateWhere('b.created_at', from, to) + await _shopScope(db, 'b');
    final r = await db.rawQuery('''
      SELECT COUNT(DISTINCT b.device_id) AS cnt
      FROM bills b
      WHERE b.deleted_at IS NULL AND b.device_id IS NOT NULL $where
    ''');
    return (r.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<double> kpiCatalogCoverage() async {
    final db = await database;
    final r = await db.rawQuery('''
      SELECT ROUND(
        CAST(SUM(CASE WHEN category_id IS NOT NULL THEN 1 ELSE 0 END) AS REAL)
        / NULLIF(COUNT(*), 0) * 100, 2) AS v
      FROM products
      WHERE deleted_at IS NULL${await _shopScope(db, '')}
    ''');
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  // ──────────────────────────────────────────
  // Helper
  // ──────────────────────────────────────────

  String _dateWhere(String col, String? from, String? to) {
    var clause = '';
    final dateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (from != null && dateRegex.hasMatch(from)) {
      clause += " AND substr($col,1,10) >= '$from'";
    }
    if (to != null && dateRegex.hasMatch(to)) {
      clause += " AND substr($col,1,10) <= '$to'";
    }
    return clause;
  }
}
