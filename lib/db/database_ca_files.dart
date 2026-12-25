part of 'database_helper.dart';

/// The month's records only the accountant's files need.
mixin DatabaseCaFiles {
  Future<Database> get database;

  double _caMoney(Object? value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;

  /// Supplier bills dated [from]..[to], oldest first, reversed ones included.
  /// Needs the purchases job.
  Future<List<PurchaseDocument>> purchaseDocumentsBetween(
    String from,
    String to,
  ) async {
    if (!DatabaseHelper.instance.allows(ShopJob.purchases)) {
      throw StateError(jobRefused);
    }
    final db = await database;
    final rows = await db.query(
      'purchase_documents',
      where:
          'shop_id = ? AND deleted_at IS NULL '
          'AND substr(purchase_date, 1, 10) BETWEEN ? AND ?',
      whereArgs: [await _activeShopId(db), from, to],
      orderBy: 'purchase_date, created_at, uuid',
    );
    return [
      for (final row in rows) DatabaseHelper.instance._purchaseFromRow(row),
    ];
  }

  /// Purchase returns dated [from]..[to], whenever the goods were bought, each
  /// with all its GST.
  Future<List<({PurchaseReturnRecord entry, String gst})>>
  purchaseReturnsBetween(String from, String to) async {
    if (!DatabaseHelper.instance.allows(ShopJob.purchases)) {
      throw StateError(jobRefused);
    }
    final db = await database;
    final documents = await DatabaseHelper.instance._livePurchases(
      db,
      await _activeShopId(db),
    );
    return [
      for (final document in documents)
        for (final entry in document.returns)
          if (_caWithin(entry.returnDate, from, to))
            (entry: entry, gst: document.returnGst(entry)),
    ]..sort((a, b) => a.entry.returnDate.compareTo(b.entry.returnDate));
  }

  bool _caWithin(String date, String from, String to) {
    if (date.length < 10) return false;
    final day = date.substring(0, 10);
    return day.compareTo(from) >= 0 && day.compareTo(to) <= 0;
  }

  /// Money received and paid between [from] and [to], oldest first. Supplier
  /// payments are left out for whoever may not see purchases.
  Future<List<CaMoneyEntry>> moneyMovements(String from, String to) async {
    final helper = DatabaseHelper.instance;
    final db = await database;
    final shopId = await _activeShopId(db);
    final payments = await db.rawQuery(
      '''
      SELECT p.amount, p.payment_method, p.payment_reference, p.received_at,
             b.bill_number, b.customer_name
      FROM bill_payments p
      JOIN bills b ON b.uuid = p.bill_uuid
      WHERE p.shop_id = ? AND p.deleted_at IS NULL AND b.deleted_at IS NULL
        AND p.payment_method <> 'credit_note' AND ABS(p.amount) > 0.004
        AND substr(p.received_at, 1, 10) BETWEEN ? AND ?
    ''',
      [shopId, from, to],
    );
    final entries = <CaMoneyEntry>[
      for (final row in payments)
        CaMoneyEntry(
          date: DateTime.parse(row['received_at'] as String),
          method: row['payment_method'] as String,
          what: (row['amount'] as num) < 0
              ? 'Refund to customer'
              : 'Bill payment',
          party: row['customer_name'] as String? ?? '',
          reference: [
            row['bill_number'] as String? ?? '',
            row['payment_reference'] as String? ?? '',
          ].where((s) => s.isNotEmpty).join(' · '),
          amount: (row['amount'] as num).toDouble(),
        ),
      for (final expense in await helper.getExpenses(from: from, to: to))
        CaMoneyEntry(
          date: expense.date,
          method: expense.paymentMethod,
          what: 'Expense',
          party: expense.category,
          reference: expense.notes ?? '',
          amount: -expense.amount,
        ),
    ];
    if (helper.allows(ShopJob.purchases)) {
      entries.addAll(await _supplierMoney(db, shopId, from, to));
    }
    return entries..sort((a, b) => a.date.compareTo(b.date));
  }

  Future<List<CaMoneyEntry>> _supplierMoney(
    DatabaseExecutor db,
    String shopId,
    String from,
    String to,
  ) async {
    final documents = await DatabaseHelper.instance._livePurchases(db, shopId);
    final known = {
      for (final document in documents)
        for (final payment in document.payments) payment['uuid'],
    };
    final result = <CaMoneyEntry>[];
    void add(
      Object? date,
      Object? method,
      double amount, {
      required String what,
      String? supplier,
      String? reference,
    }) {
      final day = date?.toString() ?? '';
      if (amount.abs() < 0.005 || !_caWithin(day, from, to)) return;
      result.add(
        CaMoneyEntry(
          date: DateTime.parse(day.substring(0, 10)),
          method: method?.toString() ?? '',
          what: what,
          party: supplier ?? '',
          reference: reference ?? '',
          amount: amount,
        ),
      );
    }

    for (final document in documents) {
      if (document.isReversed) continue;
      if (document.payments.isEmpty) {
        // Paid while entering the bill, and not synced yet.
        add(
          document.date,
          document.paidNowMethod,
          -_caMoney(document.paidNow),
          what: 'Supplier payment',
          supplier: document.supplier,
          reference: document.invoiceNumber,
        );
      }
      for (final payment in document.payments) {
        add(
          payment['payment_date'],
          payment['payment_method'],
          -_caMoney(payment['amount']),
          what: 'Supplier payment',
          supplier: document.supplier,
          reference: document.invoiceNumber,
        );
      }
      for (final entry in document.returns) {
        add(
          entry.returnDate,
          entry.refundMethod,
          _caMoney(entry.refundAmount),
          what: 'Refund from supplier',
          supplier: document.supplier,
          reference: entry.returnNumber,
        );
      }
    }
    final names = {
      for (final row in await db.query(
        'parties',
        columns: ['uuid', 'name'],
        where: 'shop_id = ?',
        whereArgs: [shopId],
      ))
        row['uuid']: row['name'] as String,
    };
    for (final row in await _unsyncedSupplierPayments(db, shopId, known)) {
      add(
        row.payload['payment_date'],
        row.payload['payment_method'],
        -_caMoney(row.payload['amount']),
        what: 'Supplier payment',
        supplier: names[row.supplier],
      );
    }
    return result;
  }

  /// Payments recorded here that no downloaded supplier bill shows yet.
  Future<List<({String supplier, Map<String, dynamic> payload})>>
  _unsyncedSupplierPayments(
    DatabaseExecutor db,
    String shopId,
    Set<Object?> known,
  ) async => [
    for (final row in await db.query(
      'supplier_payment_queue',
      where:
          "shop_id = ? AND sync_state IN ('pending', 'synced') "
          "AND command_state NOT IN ('rejected', 'conflict')",
      whereArgs: [shopId],
    ))
      if (!known.contains(row['cloud_uuid']))
        (
          supplier: row['supplier_uuid'] as String,
          payload: Map<String, dynamic>.from(
            jsonDecode(row['payload'] as String) as Map,
          ),
        ),
  ];

  /// What every party owed or was owed at the end of [day]: today's balance
  /// with everything that happened after that day taken back out. Suppliers
  /// are left out for whoever may not see purchases.
  Future<List<CaBalance>> balancesAsOf(String day) async {
    final db = await database;
    final shopId = await _activeShopId(db);
    final bills = await db.rawQuery(
      '''
      SELECT CASE WHEN c.id IS NULL THEN NULL ELSE b.customer_id END AS party,
             SUM(b.balance_due + COALESCE((
               SELECT SUM(p.amount) FROM bill_payments p
               WHERE p.bill_uuid = b.uuid AND p.deleted_at IS NULL
                 AND substr(p.received_at, 1, 10) > ?), 0)) AS due
      FROM bills b
      LEFT JOIN parties c ON c.id = b.customer_id AND c.deleted_at IS NULL
      WHERE b.shop_id = ? AND b.deleted_at IS NULL
        AND substr(b.created_at, 1, 10) <= ?
      GROUP BY party
    ''',
      [day, shopId, day],
    );
    final due = {
      for (final row in bills) row['party']: (row['due'] as num).toDouble(),
    };
    final parties = await db.query(
      'parties',
      where: 'shop_id = ? AND deleted_at IS NULL',
      whereArgs: [shopId],
      orderBy: 'name COLLATE NOCASE, id',
    );
    final seesSuppliers = DatabaseHelper.instance.allows(ShopJob.purchases);
    final owed = seesSuppliers
        ? await _supplierOwedAsOf(db, shopId, day)
        : const <String, double>{};
    return [
      for (final party in parties.map(Party.fromMap))
        if (!party.isSupplier || seesSuppliers)
          CaBalance(
            name: party.name,
            phone: party.phone ?? '',
            gstin: party.gstin ?? '',
            isSupplier: party.isSupplier,
            amount: roundMoney(
              (_caDay(party.createdAt).compareTo(day) <= 0
                      ? party.openingBalance
                      : 0) +
                  (party.isSupplier
                      ? -(owed[party.uuid] ?? 0)
                      : due[party.id] ?? 0),
            ),
          ),
      CaBalance(name: 'Walk-in customers', amount: roundMoney(due[null] ?? 0)),
    ].where((row) => row.amount.abs() > 0.005).toList();
  }

  String _caDay(DateTime date) =>
      date.toLocal().toIso8601String().substring(0, 10);

  Future<Map<String, double>> _supplierOwedAsOf(
    DatabaseExecutor db,
    String shopId,
    String day,
  ) async {
    final documents = await DatabaseHelper.instance._livePurchases(db, shopId);
    bool later(Object? date) {
      final text = date?.toString() ?? '';
      return text.length >= 10 && text.substring(0, 10).compareTo(day) > 0;
    }

    final owed = <String, double>{};
    final known = <Object?>{};
    for (final document in documents) {
      known.addAll([for (final p in document.payments) p['uuid']]);
      final supplier = document.supplierUuid;
      if (supplier == null ||
          document.isReversed ||
          document.isNotRecorded ||
          later(document.date)) {
        continue;
      }
      var balance = _caMoney(document.balanceDue);
      for (final payment in document.payments) {
        if (later(payment['payment_date'])) {
          balance += _caMoney(payment['amount']);
        }
      }
      for (final entry in document.returns) {
        if (later(entry.returnDate)) balance += _caMoney(entry.payableCredit);
      }
      owed[supplier] = (owed[supplier] ?? 0) + balance;
    }
    for (final row in await _unsyncedSupplierPayments(db, shopId, known)) {
      if (later(row.payload['payment_date'])) continue;
      final left = (owed[row.supplier] ?? 0) - _caMoney(row.payload['amount']);
      owed[row.supplier] = left < 0 ? 0 : left;
    }
    return owed;
  }

  /// Each item's HSN code today, for bill lines made before it had one.
  Future<Map<int, String>> itemHsnCodes() async {
    final db = await database;
    final rows = await db.query(
      'products',
      columns: ['id', 'hsn_code'],
      where: "shop_id = ? AND TRIM(COALESCE(hsn_code, '')) <> ''",
      whereArgs: [await _activeShopId(db)],
    );
    return {
      for (final row in rows)
        row['id'] as int: (row['hsn_code'] as String).trim(),
    };
  }
}
