part of 'database_helper.dart';

const _outstandingBalance = 'balance_due > 0.005';

typedef BillPageCursor = ({String createdAt, int id, String? cancelledAt});
typedef BillDayTotal = ({int count, double total});

typedef BillPageEntry = ({
  Bill bill,
  BillPageCursor cursor,
  bool waitingToSync,
  BillDayTotal? dayTotal,
});

String _billSearchPattern(String needle) {
  final pattern = StringBuffer('*');
  for (final rune in needle.runes) {
    final character = String.fromCharCode(rune);
    if (character == '*' || character == '?' || character == '[') {
      pattern.write('[$character]');
      continue;
    }
    final upper = character.toUpperCase();
    // SQLite LOWER handles ASCII. Include the reversible Unicode case pair
    // in the glob so that names such as Élodie remain case-insensitive.
    if (rune > 127 &&
        upper != character &&
        upper.runes.length == 1 &&
        upper.toLowerCase() == character) {
      pattern.write('[$character$upper]');
    } else {
      pattern.write(character);
    }
  }
  return '${pattern.toString()}*';
}

mixin DatabaseBills {
  Future<Database> get database;
  Future<String> _defaultGodownUuid(DatabaseExecutor executor);
  Future<void> _seedDefaultInvoiceSeries(DatabaseExecutor executor);
  Future<BillSettings> getBillSettings();
  Future<void> _syncProductQuantityCache(
    DatabaseExecutor executor,
    int productId,
  );

  Future<void> _assertSettingsBaseline(
    DatabaseExecutor txn,
    SettingsEditBaseline? baseline,
  );

  /// Local checkout only. Acceptance and invoice effects share one transaction.
  /// A retry must carry the original immutable request, even after settings drift.
  Future<int> insertReviewedCheckout({
    required String attemptId,
    required String expectedShopId,
    required String? expectedOwner,
    required SettingsEditBaseline baseline,
    required String cartSnapshot,
    required String originDeviceId,
    required Bill bill,
    required List<BillItem> items,
    CheckoutCart? expectedCart,
  }) async {
    await DatabaseHelper.instance.authorizeCheckout?.call(expectedShopId);
    if (attemptId.isEmpty || bill.uuid.isEmpty) {
      throw ArgumentError('Missing checkout identity');
    }
    final totalPaise = decimalScaledInteger(
      bill.totalAmount.toString(),
      scale: 2,
    );
    final paidPaise = decimalScaledInteger(
      bill.paidAmount.toString(),
      scale: 2,
    );
    if (totalPaise < BigInt.zero ||
        paidPaise < BigInt.zero ||
        paidPaise > totalPaise ||
        totalPaise > BigInt.from(99999999900)) {
      throw const FormatException('Invalid checkout settlement amount.');
    }
    if (items.any(
      (item) => item.shopId.isNotEmpty && item.shopId != expectedShopId,
    )) {
      throw StateError('Checkout items belong to another shop.');
    }
    final fingerprint = sha256
        .convert(
          utf8.encode(
            jsonEncode({
              'bill': bill.toMap(),
              'reference': bill.transactionReference,
              'cart': cartSnapshot,
              'device': originDeviceId,
              'items': items.map((item) => item.toMap(0)).toList(),
            }),
          ),
        )
        .toString();
    final db = await database;
    return db.transaction((txn) async {
      final owners = await txn.query(
        'cloud_sync_state',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: ['preference_owner'],
      );
      final owner = owners.isEmpty ? null : owners.single['value'];
      if (await _activeShopId(txn) != expectedShopId ||
          owner != expectedOwner ||
          baseline.shopId != expectedShopId ||
          bill.shopId != expectedShopId) {
        throw StateError(
          'Checkout shop or account changed. Return to the original shop to retry.',
        );
      }
      final accepted = await txn.query(
        'checkout_acceptances',
        where: 'attempt_id = ?',
        whereArgs: [attemptId],
      );
      if (accepted.isNotEmpty) {
        final row = accepted.single;
        if (row['shop_id'] != expectedShopId ||
            row['owner'] != expectedOwner ||
            row['request_fingerprint'] != fingerprint) {
          throw StateError('Checkout retry differs from the original request.');
        }
        final invoice = await txn.query(
          'bills',
          columns: ['id'],
          where: 'id = ? AND uuid = ? AND shop_id = ?',
          whereArgs: [row['bill_id'], row['bill_uuid'], expectedShopId],
        );
        if (invoice.isEmpty) {
          throw StateError(
            'Saved checkout invoice is missing. Restore the complete original database before retrying.',
          );
        }
        return row['bill_id'] as int;
      }
      if (expectedCart != null) {
        if (expectedCart.scope.shopId != expectedShopId ||
            expectedCart.scope.owner != expectedOwner ||
            expectedCart.scope.deviceId != originDeviceId) {
          throw StateError('Checkout request and draft ownership differ.');
        }
        await _assertCheckoutScope(txn, expectedCart.scope);
        final live = await txn.query(
          'held_bills',
          where: "uuid = ? AND kind = 'draft' AND deleted_at IS NULL",
          whereArgs: [expectedCart.cart.uuid],
        );
        if (live.isEmpty) {
          throw StateError('The reviewed cart was already consumed or moved.');
        }
        final current = await _checkoutCart(
          txn,
          live.single,
          expectedCart.scope,
        );
        if (current.revision != expectedCart.revision ||
            HeldBill.encodeItems(current.cart.items) != cartSnapshot) {
          throw StateError('The reviewed cart changed before saving.');
        }
      }
      try {
        await _assertSettingsBaseline(txn, baseline);
      } on StateError {
        throw const CheckoutReviewChanged();
      }
      final id = await _insertBillTxn(txn, bill, items);
      final now = _nowIso();
      final consumed = await txn.query(
        'held_bills',
        columns: ['uuid'],
        where:
            "kind = 'draft' AND shop_id = ? AND origin_device_id = ? AND ${expectedOwner == null ? 'owner_user_id IS NULL' : 'owner_user_id = ?'} AND items_json = ? AND deleted_at IS NULL${expectedCart == null ? '' : ' AND uuid = ?'}",
        whereArgs: [
          expectedShopId,
          originDeviceId,
          ?expectedOwner,
          cartSnapshot,
          if (expectedCart != null) expectedCart.cart.uuid,
        ],
      );
      for (final cart in consumed) {
        await txn.delete(
          'checkout_draft_state',
          where: 'cart_uuid = ?',
          whereArgs: [cart['uuid']],
        );
      }
      await txn.update(
        'held_bills',
        {'deleted_at': now, 'updated_at': now},
        where:
            "kind = 'draft' AND shop_id = ? AND origin_device_id = ? AND ${expectedOwner == null ? 'owner_user_id IS NULL' : 'owner_user_id = ?'} AND items_json = ? AND deleted_at IS NULL${expectedCart == null ? '' : ' AND uuid = ?'}",
        whereArgs: [
          expectedShopId,
          originDeviceId,
          ?expectedOwner,
          cartSnapshot,
          if (expectedCart != null) expectedCart.cart.uuid,
        ],
      );
      final postingSnapshot = await _captureReviewedSalePosting(
        txn,
        shopId: expectedShopId,
        billId: id,
        billUuid: bill.uuid,
        originDeviceId: originDeviceId,
        consumedCartUuids: consumed.map((row) => row['uuid'] as String),
      );
      final nativeRequest = await _selectNativeSale(
        txn,
        expectedShopId,
        expectedOwner,
        originDeviceId,
        postingSnapshot,
      );
      await txn.insert('checkout_acceptances', {
        'attempt_id': attemptId,
        'shop_id': expectedShopId,
        'owner': expectedOwner,
        'request_fingerprint': fingerprint,
        'bill_id': id,
        'bill_uuid': bill.uuid,
        'posting_snapshot': postingSnapshot,
        if (nativeRequest != null) ...{
          'native_sale_request': jsonEncode(nativeRequest),
          'native_sale_state': 'pending',
        },
      });
      return id;
    });
  }

  /// Freeze the accepted effects while the invoice transaction still owns them.
  /// The transport must separately negotiate how these effects are published.
  Future<String> _captureReviewedSalePosting(
    Transaction txn, {
    required String shopId,
    required int billId,
    required String billUuid,
    required String originDeviceId,
    required Iterable<String> consumedCartUuids,
  }) async {
    Future<List<Map<String, Object?>>> rows(
      String table,
      String filter,
      Object reference,
    ) => txn.query(
      table,
      where: '$filter AND shop_id = ?',
      whereArgs: [reference, shopId],
      orderBy: 'id',
    );

    final invoice = (await rows('bills', 'id = ?', billId)).single;
    List<Map<String, Object?>> snapshot(
      List<Map<String, Object?>> records,
      List<String> localKeys,
    ) => [
      for (final row in records)
        Map<String, Object?>.of(row)
          ..remove('id')
          ..remove('sync_dirty')
          ..remove('server_updated_at')
          ..removeWhere((key, _) => localKeys.contains(key)),
    ];
    return jsonEncode({
      'version': 1,
      'device_id': originDeviceId,
      'consumed_cart_uuids': consumedCartUuids.toList(),
      'invoice': snapshot([invoice], ['customer_id']).single,
      'items': snapshot(await rows('bill_items', 'bill_id = ?', billId), [
        'bill_id',
        'product_id',
      ]),
      'payments': snapshot(
        await rows('bill_payments', 'bill_uuid = ?', billUuid),
        [],
      ),
      'movements': snapshot(
        await rows(
          'stock_movements',
          "source_document_uuid = ? AND source_document_type = 'bill' AND movement_type = 'sale'",
          billUuid,
        ),
        ['product_id', 'source_document_id', 'supplier_id'],
      ),
    });
  }

  Future<int> insertBill(Bill bill, List<BillItem> items) async {
    final db = await database;
    await DatabaseHelper.instance.authorizeCheckout?.call(
      await _activeShopId(db),
    );
    return db.transaction((txn) => _insertBillTxn(txn, bill, items));
  }

  Future<int> _insertBillTxn(
    Transaction txn,
    Bill bill,
    List<BillItem> items,
  ) async {
    {
      final shopId = await _activeShopId(txn);
      final billUuid = bill.uuid.isEmpty ? _newUuid() : bill.uuid;
      final billNumber = bill.billNumber.isEmpty
          ? await _allocateBillNumber(txn, bill.createdAt, shopId: shopId)
          : _BillNumberAllocation(
              number: bill.billNumber,
              seriesUuid: bill.invoiceSeriesUuid,
            );
      final party = await _billCustomerParty(txn, bill);
      final billMap = {
        ...bill.toMap(),
        'uuid': billUuid,
        'shop_id': bill.shopId.isEmpty || bill.shopId == _legacyShopId
            ? shopId
            : bill.shopId,
        'bill_number': billNumber.number,
        'invoice_series_uuid': billNumber.seriesUuid,
        'customer_id': party?.id,
        'customer_uuid': party?.uuid,
        'created_at': _localIso(bill.createdAt),
        'updated_at': _nowIso(),
      };
      final billId = await txn.insert('bills', billMap..remove('id'));
      for (final item in items) {
        final itemMap = {
          ...item.toMap(billId, billUuid: billUuid),
          'uuid': item.uuid.isEmpty ? _newUuid() : item.uuid,
          'shop_id': item.shopId.isEmpty || item.shopId == _legacyShopId
              ? shopId
              : item.shopId,
          'bill_uuid': billUuid,
          'created_at': _localIso(bill.createdAt),
          'updated_at': _nowIso(),
        };
        await txn.insert('bill_items', itemMap..remove('id'));
        await _applySaleStockMovement(
          txn,
          item: item,
          billId: billId,
          billUuid: billUuid,
          createdAt: bill.createdAt,
        );
      }
      if (bill.paidAmount > 0) {
        await txn.insert('bill_payments', {
          'uuid': _newUuid(),
          'shop_id': bill.shopId.isEmpty || bill.shopId == _legacyShopId
              ? shopId
              : bill.shopId,
          'bill_uuid': billUuid,
          'amount': bill.paidAmount.clamp(0, bill.totalAmount).toDouble(),
          'payment_method': bill.paymentMethod,
          'payment_reference': _normaliseName(bill.transactionReference),
          'received_at': _localIso(bill.createdAt),
          'created_at': bill.createdAt.toIso8601String(),
          'updated_at': _nowIso(),
        });
        await _updateBillPaymentSummary(txn, billId, billUuid);
      }
      notifyDatabaseChanged();
      return billId;
    }
  }

  /// Saved milestones are tenant-scoped and independent of today's totals.
  /// Cancelled originals still count; draft carts and credit notes do not.
  Future<({bool hasProducts, bool hasInvoice})>
  getFirstInvoiceProgress() async {
    final db = await database;
    return db.transaction((txn) async {
      final shop = await _activeShopId(txn);
      final row = (await txn.rawQuery(
        "SELECT EXISTS(SELECT 1 FROM products WHERE shop_id = ? AND deleted_at IS NULL) AS products, EXISTS(SELECT 1 FROM bills WHERE shop_id = ? AND COALESCE(document_type, 'invoice') = 'invoice') AS invoice",
        [shop, shop],
      )).single;
      return (
        hasProducts: row['products'] == 1,
        hasInvoice: row['invoice'] == 1,
      );
    });
  }

  /// Live bills, newest first; only those of customer party [partyId] when
  /// given.
  Future<List<Bill>> getAllBills({int? partyId}) async {
    final db = await database;
    final billMaps = await db.query(
      'bills',
      where:
          'shop_id = ? AND deleted_at IS NULL${partyId == null ? '' : ' AND customer_id = ?'}',
      whereArgs: [await _activeShopId(db), ?partyId],
      orderBy: 'created_at DESC',
    );
    final itemsByBillId = await _itemsByBillId(
      db,
      billMaps,
      includeDeleted: false,
    );
    final refByBillUuid = await _latestPaymentRefByBillUuid(db, billMaps);
    return [
      for (final map in billMaps)
        Bill.fromMap({
          ...map,
          'transaction_reference': refByBillUuid[map['uuid']],
        }, itemsByBillId[map['id']] ?? const []),
    ];
  }

  /// List rows carry bill headers only. Items and payment references are
  /// fetched when opening a bill or duplicating a cancelled one.
  Future<List<BillPageEntry>> getBillPage({
    required String shopId,
    required int limit,
    BillPageCursor? after,
    bool cancelled = false,
    String search = '',
    BillDateRange? dateRange,
    BillStatusFilter? status,
    BillMethodFilter? method,
  }) async {
    final db = await database;
    final conditions = [
      'b.shop_id = ?',
      if (cancelled)
        'b.lifecycle_status = ?'
      else
        'b.deleted_at IS NULL AND b.lifecycle_status <> ?',
      if (status == BillStatusFilter.outstanding)
        _outstandingBalance
      else if (status != null)
        'b.payment_status = ?',
      if (dateRange != null) 'b.created_at >= ? AND b.created_at < ?',
    ];
    final args = <Object?>[
      shopId,
      Bill.lifecycleCancelled,
      ?status?.code,
      if (dateRange != null) ...[dateRange.start, dateRange.end],
    ];
    if (method == BillMethodFilter.credit) {
      conditions.add('b.document_type <> ? AND $_outstandingBalance');
      args.add(Bill.documentCreditNote);
    } else if (method != null) {
      if (cancelled) {
        // Cancellation deletes every payment row, including older reversals.
        // The bill retains the last method from before cancellation.
        conditions.add('ABS(b.paid_amount) > 0.005 AND b.payment_method = ?');
        args.add(method.name);
      } else {
        const livePayments =
            'FROM bill_payments p WHERE p.bill_uuid = b.uuid '
            'AND p.shop_id = b.shop_id AND p.deleted_at IS NULL';
        conditions.add('''
          (EXISTS (SELECT 1 $livePayments
                   AND p.payment_method = ? AND ABS(p.amount) > 0.005)
           OR (NOT EXISTS (SELECT 1 $livePayments)
               AND ABS(b.paid_amount) > 0.005 AND b.payment_method = ?))
        ''');
        args.addAll([method.name, method.name]);
      }
    }
    final needle = search.trim().toLowerCase();
    if (needle.isNotEmpty) {
      final pattern = _billSearchPattern(needle);
      const date = "substr(b.created_at, 1, 10)";
      const month =
          "substr('janfebmaraprmayjunjulaugsepoctnovdec', "
          "(CAST(substr(b.created_at, 6, 2) AS INTEGER) - 1) * 3 + 1, 3)";
      const displayDate =
          "substr(b.created_at, 9, 2) || ' ' || $month || ' ' || substr(b.created_at, 1, 4)";
      final matches = [
        'LOWER(b.bill_number)',
        "CASE WHEN b.bill_number GLOB 'SHOP-LOCAL-local-*' "
            "THEN 'inv-' || LOWER(substr(b.bill_number, 18)) ELSE '' END",
        'LOWER(b.customer_name)',
        if (cancelled) "LOWER(COALESCE(b.cancel_reason, ''))",
        date,
        displayDate,
      ];
      conditions.add(
        '(${matches.map((column) => '$column GLOB ?').join(' OR ')})',
      );
      args.addAll(List.filled(matches.length, pattern));
    }
    final matching = conditions.join(' AND ');
    final cursorClause = after == null
        ? ''
        : cancelled
        ? "AND (COALESCE(b.cancelled_at, ''), b.created_at, b.id) < (?, ?, ?)"
        : 'AND (b.created_at, b.id) < (?, ?)';
    final orderBy = cancelled
        ? 'b.cancelled_at DESC, b.created_at DESC, b.id DESC'
        : 'b.created_at DESC, b.id DESC';

    return db.transaction((txn) async {
      final rows = await txn.rawQuery(
        '''
        SELECT b.* FROM bills b
        WHERE $matching $cursorClause
        ORDER BY $orderBy LIMIT ?
        ''',
        [
          ...args,
          if (after != null) ...[
            if (cancelled) after.cancelledAt ?? '',
            after.createdAt,
            after.id,
          ],
          limit,
        ],
      );
      final dayTotals = <String, BillDayTotal>{};
      if (!cancelled && rows.isNotEmpty) {
        // Use the same filter, without the cursor or limit, to count the
        // whole day even when its matching bills span several pages.
        final newest = DateTime.parse(_billRowDay(rows.first));
        final end = DateTime(newest.year, newest.month, newest.day + 1);
        final totals = await txn.rawQuery(
          '''
          SELECT substr(b.created_at, 1, 10) AS day,
                 COUNT(*) AS bill_count, SUM(b.total_amount) AS total
          FROM bills b
          WHERE $matching AND b.created_at >= ? AND b.created_at < ?
          GROUP BY day
          ''',
          [
            ...args,
            _billRowDay(rows.last),
            end.toIso8601String().substring(0, 10),
          ],
        );
        for (final row in totals) {
          dayTotals[row['day'] as String] = (
            count: row['bill_count'] as int,
            total: (row['total'] as num).toDouble(),
          );
        }
      }
      return [
        for (final row in rows)
          (
            bill: Bill.fromMap(row, const []),
            cursor: (
              createdAt: row['created_at'] as String,
              id: row['id'] as int,
              cancelledAt: row['cancelled_at'] as String?,
            ),
            waitingToSync: row['sync_dirty'] == 1,
            dayTotal: cancelled ? null : dayTotals[_billRowDay(row)],
          ),
      ];
    });
  }

  String _billRowDay(Map<String, Object?> row) =>
      (row['created_at'] as String).substring(0, 10);

  Future<List<Bill>> getBillsForHomeSearch(String shopId) async {
    final db = await database;
    final rows = await db.query(
      'bills',
      columns: [
        'id',
        'uuid',
        'shop_id',
        'bill_number',
        'customer_name',
        'customer_phone',
        'created_at',
        'total_amount',
        'item_count',
        'is_paid',
        'paid_amount',
        'balance_due',
        'payment_status',
        'document_type',
      ],
      where: 'shop_id = ? AND deleted_at IS NULL',
      whereArgs: [shopId],
    );
    return rows.map((row) => Bill.fromMap(row, const [])).toList();
  }

  Future<({int active, int cancelled, int unpaid, double balance})>
  getBillListSummary(String shopId) async {
    final db = await database;
    final row = (await db.rawQuery(
      '''
      SELECT COUNT(CASE WHEN deleted_at IS NULL THEN 1 END) AS active,
             COUNT(CASE WHEN lifecycle_status = ? THEN 1 END) AS cancelled,
             COUNT(CASE WHEN deleted_at IS NULL AND $_outstandingBalance THEN 1 END) AS unpaid,
             COALESCE(SUM(CASE WHEN deleted_at IS NULL AND $_outstandingBalance
                               THEN balance_due END), 0) AS balance
      FROM bills WHERE shop_id = ?
      ''',
      [Bill.lifecycleCancelled, shopId],
    )).single;
    return (
      active: row['active'] as int,
      cancelled: row['cancelled'] as int,
      unpaid: row['unpaid'] as int,
      balance: (row['balance'] as num).toDouble(),
    );
  }

  Future<List<({String customer, double balance})>> getUnpaidCustomerTotals({
    required String shopId,
    required int limit,
    required int offset,
  }) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(NULLIF(TRIM(customer_name), ''), 'Walk-in Customer') AS customer,
             SUM(balance_due) AS balance
      FROM bills
      WHERE shop_id = ? AND deleted_at IS NULL AND $_outstandingBalance
      GROUP BY customer ORDER BY balance DESC, customer ASC
      LIMIT ? OFFSET ?
      ''',
      [shopId, limit, offset],
    );
    return [
      for (final row in rows)
        (
          customer: row['customer'] as String,
          balance: (row['balance'] as num).toDouble(),
        ),
    ];
  }

  Future<({Bill bill, List<BillPayment> payments, bool waitingToSync})?>
  getActiveBillDetails(Bill entry) async {
    final db = await database;
    return db.transaction((txn) async {
      if (entry.shopId != await _activeShopId(txn)) return null;
      final rows = await txn.query(
        'bills',
        where: 'id = ? AND uuid = ? AND shop_id = ? AND deleted_at IS NULL',
        whereArgs: [entry.id, entry.uuid, entry.shopId],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      final bill = rows.single;
      final items = await _itemsByBillId(txn, rows, includeDeleted: false);
      final paymentRows = await txn.query(
        'bill_payments',
        where: 'shop_id = ? AND bill_uuid = ? AND deleted_at IS NULL',
        whereArgs: [entry.shopId, entry.uuid],
        orderBy: 'received_at DESC, id DESC',
      );
      final payments = paymentRows.map(BillPayment.fromMap).toList();
      final reference = payments
          .map((payment) => payment.paymentReference)
          .whereType<String>()
          .where((value) => value.isNotEmpty)
          .firstOrNull;
      return (
        bill: Bill.fromMap({
          ...bill,
          'transaction_reference': reference,
        }, items[bill['id']] ?? const []),
        payments: payments,
        waitingToSync: bill['sync_dirty'] == 1,
      );
    });
  }

  /// Bills dated [from]..[to] (yyyy-MM-dd, inclusive), oldest first, with
  /// their items. Cancelled bills come back too when [includeCancelled]
  /// (their items are left out).
  Future<List<Bill>> getBillsBetween(
    String from,
    String to, {
    bool includeCancelled = false,
  }) async {
    final db = await database;
    final billMaps = await db.query(
      'bills',
      where:
          'shop_id = ? AND substr(created_at, 1, 10) BETWEEN ? AND ?'
          '${includeCancelled ? '' : ' AND deleted_at IS NULL'}',
      whereArgs: [await _activeShopId(db), from, to],
      orderBy: 'created_at ASC, id ASC',
    );
    final itemsByBillId = await _itemsByBillId(
      db,
      billMaps,
      includeDeleted: false,
    );
    return [
      for (final map in billMaps)
        Bill.fromMap(map, itemsByBillId[map['id']] ?? const []),
    ];
  }

  // ── Device-owned held/draft backups ──

  Future<int> holdBill(String label, List<BillItem> items) async {
    final db = await database;
    final now = _nowIso();
    final id = await db.insert('held_bills', {
      'uuid': _newUuid(),
      'shop_id': await _activeShopId(db),
      'owner_user_id': await DatabaseHelper.instance.getCloudSyncState(
        'preference_owner',
      ),
      'origin_device_id': await DatabaseHelper.instance.localDeviceId(),
      'kind': 'held',
      'label': label,
      'items_json': HeldBill.encodeItems(items),
      'created_at': now,
      'updated_at': now,
    });
    notifyDatabaseChanged();
    return id;
  }

  Future<List<HeldBill>> getHeldBills() async {
    final db = await database;
    final deviceId = await DatabaseHelper.instance.localDeviceId();
    final rows = await db.query(
      'held_bills',
      where:
          "shop_id = ? AND deleted_at IS NULL AND (kind = 'held' OR origin_device_id <> ?) AND (owner_user_id IS NULL OR owner_user_id = ?)",
      whereArgs: [
        await _activeShopId(db),
        deviceId,
        await DatabaseHelper.instance.getCloudSyncState('preference_owner') ??
            'local',
      ],
      orderBy: 'created_at DESC',
    );
    return [
      for (final row in rows)
        HeldBill.fromMap({
          ...row,
          'read_only': row['origin_device_id'] == deviceId ? 0 : 1,
        }),
    ];
  }

  /// Atomic local consume: another open sheet cannot resume the same cart twice.
  Future<HeldBill> takeHeldBill(int id) async {
    final db = await database;
    final deviceId = await DatabaseHelper.instance.localDeviceId();
    final shopId = await _activeShopId(db);
    final owner = await DatabaseHelper.instance.getCloudSyncState(
      'preference_owner',
    );
    final result = await db.transaction((txn) async {
      final rows = await txn.query(
        'held_bills',
        where: 'id = ? AND shop_id = ? AND deleted_at IS NULL',
        whereArgs: [id, shopId],
      );
      if (rows.isEmpty) {
        throw StateError('This cart was already resumed or deleted.');
      }
      if (rows.single['origin_device_id'] != deviceId ||
          (rows.single['owner_user_id'] != null &&
              rows.single['owner_user_id'] != owner)) {
        throw StateError('This is a read-only backup from another device.');
      }
      final now = _nowIso();
      await txn.update(
        'held_bills',
        {'deleted_at': now, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
      return HeldBill.fromMap(rows.single);
    });
    notifyDatabaseChanged();
    return result;
  }

  Future<void> deleteHeldBill(int id) async {
    final db = await database;
    final now = _nowIso();
    await db.update(
      'held_bills',
      {'deleted_at': now, 'updated_at': now},
      where:
          'id = ? AND shop_id = ? AND origin_device_id = ? AND deleted_at IS NULL AND (owner_user_id IS NULL OR owner_user_id = ?)',
      whereArgs: [
        id,
        await _activeShopId(db),
        await DatabaseHelper.instance.localDeviceId(),
        await DatabaseHelper.instance.getCloudSyncState('preference_owner') ??
            'local',
      ],
    );
    notifyDatabaseChanged();
  }

  Future<CheckoutCart?> saveCartDraft(
    List<BillItem> items, {
    CheckoutScope? expectedScope,
    CheckoutCart? expectedCart,
    List<String> assistOps = const [],
    Map<String, dynamic>? assistParty,
  }) async {
    if (assistOps.isNotEmpty &&
        (expectedScope == null ||
            items.isEmpty ||
            assistOps.toSet().length != assistOps.length)) {
      throw ArgumentError(
        'Assist needs unique edits and a scoped nonempty cart.',
      );
    }
    final db = await database;
    final shopId = expectedScope?.shopId ?? await _activeShopId(db);
    final device =
        expectedScope?.deviceId ??
        await DatabaseHelper.instance.localDeviceId();
    final owner =
        expectedScope?.owner ??
        await DatabaseHelper.instance.getCloudSyncState('preference_owner');
    final result = await db.transaction<CheckoutCart?>((txn) async {
      if (expectedScope != null) await _assertCheckoutScope(txn, expectedScope);
      final rows = await txn.query(
        'held_bills',
        where:
            "kind = 'draft' AND shop_id = ? AND origin_device_id = ? AND deleted_at IS NULL AND (owner_user_id IS NULL OR owner_user_id = ?)",
        whereArgs: [shopId, device, owner ?? 'local'],
        limit: 1,
      );
      if (expectedScope != null) {
        if (rows.isNotEmpty) {
          final actual = await _checkoutCart(txn, rows.single, expectedScope);
          if (expectedCart == null ||
              actual.cart.uuid != expectedCart.cart.uuid ||
              actual.revision != expectedCart.revision ||
              HeldBill.encodeItems(actual.cart.items) !=
                  HeldBill.encodeItems(expectedCart.cart.items)) {
            throw StateError(
              'The active cart changed in another editor. Reopen it before saving.',
            );
          }
        } else if (expectedCart != null) {
          throw StateError('The active cart was consumed or moved.');
        }
      }
      if (rows.isNotEmpty) {
        final saved = await txn.query(
          'checkout_draft_state',
          where: 'cart_uuid = ?',
          whereArgs: [rows.single['uuid']],
        );
        if (saved.isNotEmpty &&
            (jsonDecode(saved.single['payload'] as String) as Map)['pending'] !=
                null &&
            rows.single['items_json'] != HeldBill.encodeItems(items)) {
          throw StateError(
            'Recover the pending checkout before changing or discarding its cart.',
          );
        }
      }
      final now = _nowIso();
      if (items.isEmpty) {
        if (rows.isNotEmpty) {
          await txn.delete(
            'checkout_draft_state',
            where: 'cart_uuid = ?',
            whereArgs: [rows.single['uuid']],
          );
          await txn.update(
            'held_bills',
            {'deleted_at': now, 'updated_at': now},
            where: 'id = ?',
            whereArgs: [rows.single['id']],
          );
        }
      } else if (rows.isNotEmpty) {
        await txn.update(
          'held_bills',
          {'items_json': HeldBill.encodeItems(items), 'updated_at': now},
          where: 'id = ?',
          whereArgs: [rows.single['id']],
        );
      } else {
        await txn.insert('held_bills', {
          'uuid': _newUuid(),
          'shop_id': shopId,
          'owner_user_id': owner,
          'origin_device_id': device,
          'kind': 'draft',
          'label': 'Unsaved bill',
          'items_json': HeldBill.encodeItems(items),
          'created_at': now,
          'updated_at': now,
        });
      }
      if (expectedScope != null &&
          rows.isNotEmpty &&
          items.isNotEmpty &&
          rows.single['items_json'] != HeldBill.encodeItems(items)) {
        final saved = await txn.query(
          'checkout_draft_state',
          where: 'cart_uuid = ?',
          whereArgs: [rows.single['uuid']],
        );
        if (saved.isEmpty) {
          await txn.insert('checkout_draft_state', {
            'cart_uuid': rows.single['uuid'],
            'shop_id': expectedScope.shopId,
            'owner': expectedScope.owner,
            'device_id': expectedScope.deviceId,
            'revision': 1,
            'payload': jsonEncode({'version': 1}),
          });
        } else {
          await txn.update(
            'checkout_draft_state',
            {'revision': (saved.single['revision'] as int) + 1},
            where: 'cart_uuid = ?',
            whereArgs: [rows.single['uuid']],
          );
        }
      }
      if (expectedScope != null && items.isNotEmpty) {
        final updated = await txn.query(
          'held_bills',
          where:
              "kind = 'draft' AND shop_id = ? AND origin_device_id = ? AND deleted_at IS NULL AND (owner_user_id IS NULL OR owner_user_id = ?)",
          whereArgs: [
            expectedScope.shopId,
            expectedScope.deviceId,
            expectedScope.owner ?? 'local',
          ],
        );
        if (assistOps.isNotEmpty) {
          // Commit the replay guard in the same transaction as the cart.
          // Any duplicate rolls back the entire proposal, including new lines.
          final current = await _checkoutCart(
            txn,
            updated.single,
            expectedScope,
          );
          final ops = (current.state['assist_ops'] as List? ?? [])
              .cast<String>();
          if (current.state['pending'] != null ||
              current.state['reviewed_items'] != null ||
              current.state['reviewed_context'] != null ||
              assistOps.any(ops.contains)) {
            throw StateError('This proposal cannot edit the current draft.');
          }
          await txn.insert('checkout_draft_state', {
            'cart_uuid': current.cart.uuid,
            'shop_id': expectedScope.shopId,
            'owner': expectedScope.owner,
            'device_id': expectedScope.deviceId,
            'revision': current.revision == 0 ? 1 : current.revision,
            'payload': jsonEncode({
              ...current.state,
              'version': 1,
              if (assistParty != null)
                'raw': {...?current.state['raw'] as Map?, ...assistParty},
              'assist_ops': [...ops, ...assistOps],
            }),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        return _checkoutCart(txn, updated.single, expectedScope);
      }
      return null;
    });
    notifyDatabaseChanged();
    return result;
  }

  Future<List<BillItem>> loadCartDraft() async {
    final db = await database;
    final rows = await db.query(
      'held_bills',
      where:
          "kind = 'draft' AND shop_id = ? AND origin_device_id = ? AND deleted_at IS NULL AND (owner_user_id IS NULL OR owner_user_id = ?)",
      whereArgs: [
        await _activeShopId(db),
        await DatabaseHelper.instance.localDeviceId(),
        await DatabaseHelper.instance.getCloudSyncState('preference_owner') ??
            'local',
      ],
      limit: 1,
    );
    return rows.isEmpty
        ? const []
        : HeldBill.decodeItems(rows.single['items_json'] as String);
  }

  // ── Credit notes (sales returns) ──

  static const creditNoteSettleRefund = 'refund';
  static const creditNoteSettleAdjust = 'adjust';

  /// Quantity still returnable per invoice line (sold minus already
  /// returned on active credit notes), keyed by the invoice line uuid.
  Future<Map<String, double>> returnableQuantities(int billId) async {
    final db = await database;
    return _returnableQuantities(db, billId);
  }

  Future<Map<String, double>> _returnableQuantities(
    DatabaseExecutor executor,
    int billId,
  ) async {
    final rows = await executor.rawQuery(
      '''
      SELECT bi.uuid AS uuid, bi.quantity AS sold,
        COALESCE((
          SELECT -SUM(cni.quantity)
          FROM bill_items cni
          JOIN bills cn ON cn.id = cni.bill_id
          WHERE cni.original_item_uuid = bi.uuid
            AND cni.deleted_at IS NULL AND cn.deleted_at IS NULL
        ), 0) AS returned
      FROM bill_items bi
      WHERE bi.bill_id = ? AND bi.deleted_at IS NULL
      ''',
      [billId],
    );
    return {
      for (final row in rows)
        row['uuid'] as String:
            (row['sold'] as num).toDouble() -
            (row['returned'] as num).toDouble(),
    };
  }

  /// Issues a credit note returning [quantities] (invoice line uuid ->
  /// quantity) of invoice [billId]. Returned stock goes back to inventory.
  /// [settlement] is [creditNoteSettleRefund] (money paid back by
  /// [refundMethod]) or [creditNoteSettleAdjust] (reduces what the customer
  /// still owes on the invoice). Returns the credit note's bill id.
  Future<int> createCreditNote({
    required int billId,
    required Map<String, double> quantities,
    required String settlement,
    String refundMethod = 'cash',
    String? reason,
    DateTime? createdAt,
  }) async {
    await _requireAdminMutation();
    if (quantities.values.any(
      (quantity) => saleQuantityThousandths(quantity.toString()) == null,
    )) {
      throw ArgumentError(saleQuantityGuidance);
    }
    final when = createdAt ?? DateTime.now();
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'bills',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [billId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Bill not found or cancelled');
      final original = Bill.fromMap(rows.single);
      if (original.isCreditNote) {
        throw StateError('A credit note cannot be returned');
      }
      final itemRows = await txn.query(
        'bill_items',
        where: 'bill_id = ? AND deleted_at IS NULL',
        whereArgs: [billId],
      );
      final returnable = await _returnableQuantities(txn, billId);
      if (quantities.keys.any((key) => !returnable.containsKey(key))) {
        throw ArgumentError('A selected line is no longer returnable.');
      }
      final lines = <BillItem>[];
      for (final row in itemRows) {
        final item = BillItem.fromMap(row);
        final qty = quantities[item.uuid] ?? 0;
        if (qty <= 0) continue;
        if (qty > returnQuantityLimit(returnable[item.uuid] ?? 0)) {
          throw ArgumentError(
            'Only ${_formatDbQuantity(returnable[item.uuid] ?? 0)} of '
            '"${item.productName}" can be returned',
          );
        }
        lines.add(
          BillItem(
            uuid: _newUuid(),
            productId: item.productId,
            productUuid: item.productUuid,
            productName: item.productName,
            hsnCodeSnapshot: item.hsnCodeSnapshot,
            hsnTypeSnapshot: item.hsnTypeSnapshot,
            unit: item.unit,
            purchasePriceSnapshot: item.purchasePriceSnapshot,
            sellingPriceSnapshot: item.sellingPriceSnapshot,
            costSnapshot: item.costSnapshot,
            profitSnapshot: item.profitSnapshot,
            commissionSnapshot: item.commissionSnapshot,
            gstSnapshot: item.gstSnapshot,
            gstPercentSnapshot: item.gstPercentSnapshot,
            taxableValueSnapshot: item.taxableValueSnapshot,
            cgstAmountSnapshot: item.cgstAmountSnapshot,
            sgstAmountSnapshot: item.sgstAmountSnapshot,
            igstAmountSnapshot: item.igstAmountSnapshot,
            itemTypeSnapshot: item.itemTypeSnapshot,
            taxTypeSnapshot: item.taxTypeSnapshot,
            cessPercentSnapshot: item.cessPercentSnapshot,
            cessAmountSnapshot: item.cessAmountSnapshot,
            quantity: -qty,
            discountMode: item.discountMode,
            discountValue: item.discountValue,
            discountAmount: item.quantity == 0
                ? 0
                : -roundMoney(item.discountAmount * (qty / item.quantity)),
            taxMode: item.taxMode,
            originalItemUuid: item.uuid,
            mrpSnapshot: item.mrpSnapshot,
            createdAt: when,
          ),
        );
      }
      if (lines.isEmpty) throw ArgumentError('Choose at least one item');

      final totals = BillTotals.fromTaxedItems(
        lines,
        billTaxMode: original.taxMode,
      );
      final refund = -totals.grandTotal; // positive amount owed back
      if (settlement == creditNoteSettleAdjust &&
          refund > original.balanceDue + 0.005) {
        throw ArgumentError(
          'Adjustment is more than the ${rupees(original.balanceDue)} due on '
          'this bill. Refund instead.',
        );
      }

      final shopId = await _activeShopId(txn);
      final number = await _allocateCreditNoteNumber(txn, when, shopId);
      final creditNoteId = await _insertBillTxn(
        txn,
        Bill(
          billNumber: number,
          billType: original.billType,
          customerName: original.customerName,
          customerPhone: original.customerPhone,
          customerGstin: original.customerGstin,
          customerGstLegalName: original.customerGstLegalName,
          customerGstTradeName: original.customerGstTradeName,
          customerAddressSnapshot: original.customerAddressSnapshot,
          placeOfSupplyStateCode: original.placeOfSupplyStateCode,
          subtotalAmount: totals.subtotal,
          discountPercent: original.discountPercent,
          discountMode: original.discountMode,
          discountValue: original.discountValue,
          discountAmount: totals.discountAmount,
          taxMode: original.taxMode,
          taxableAmount: totals.taxableAmount,
          cgstAmount: totals.cgstAmount,
          sgstAmount: totals.sgstAmount,
          igstAmount: totals.igstAmount,
          cessAmount: totals.cessAmount,
          totalAmount: totals.grandTotal,
          itemCount: lines.length,
          isPaid: false,
          paidAmount: 0,
          documentType: Bill.documentCreditNote,
          originalBillUuid: original.uuid,
          originalBillNumber: original.billNumber,
          cancelReason: _normaliseName(reason),
          createdAt: when,
        ),
        lines,
      );
      final creditNote = (await txn.query(
        'bills',
        where: 'id = ?',
        whereArgs: [creditNoteId],
        limit: 1,
      )).single;
      final creditNoteUuid = creditNote['uuid'] as String;

      // Returned goods back to stock.
      final commandLines =
          <
            ({
              String lineUuid,
              String originalItemUuid,
              String? movementUuid,
              double quantity,
            })
          >[];
      for (final line in lines) {
        String? movementUuid;
        if (line.productId != null &&
            line.productUuid != null &&
            !line.isService) {
          movementUuid = _newUuid();
          await _insertBillStockMovement(
            txn,
            uuid: movementUuid,
            productId: line.productId!,
            productUuid: line.productUuid!,
            movementType: StockMovementType.returnIn,
            quantityDelta: -line.quantity,
            godownUuid: await _saleGodownUuid(
              txn,
              original.uuid,
              line.productId!,
            ),
            sourceType: 'credit_note',
            sourceDocumentType: 'bill',
            sourceDocumentId: creditNoteId,
            sourceDocumentUuid: creditNoteUuid,
            createdAt: when,
          );
          await _syncProductQuantityCache(txn, line.productId!);
        }
        commandLines.add((
          lineUuid: line.uuid,
          originalItemUuid: line.originalItemUuid!,
          movementUuid: movementUuid,
          quantity: -line.quantity,
        ));
      }

      // Settle: refund money, or reduce what is owed on the invoice. The
      // two adjustment rows cancel out in 'collected', since no cash moves.
      String? notePaymentUuid;
      String? invoiceAdjustmentPaymentUuid;
      if (refund > 0.005) {
        final isAdjust = settlement == creditNoteSettleAdjust;
        final notePayment = await _insertPayment(
          txn,
          billId: creditNoteId,
          bill: creditNote,
          amount: -refund,
          paymentMethod: isAdjust ? 'credit_note' : refundMethod,
          paymentReference: isAdjust ? original.billNumber : null,
          notes: isAdjust ? 'Adjusted against invoice' : 'Refund',
          receivedAt: when,
        );
        notePaymentUuid = notePayment.uuid;
        if (isAdjust) {
          final adjPayment = await _insertPayment(
            txn,
            billId: billId,
            bill: rows.single,
            amount: refund,
            paymentMethod: 'credit_note',
            paymentReference: number,
            notes: 'Credit note',
            receivedAt: when,
          );
          invoiceAdjustmentPaymentUuid = adjPayment.uuid;
        }
      }
      await _logBillAudit(
        txn,
        billUuid: original.uuid,
        action: AuditAction.creditNote,
        details:
            '$number · ${rupees(refund)} '
            '${settlement == creditNoteSettleAdjust ? 'adjusted' : 'refunded'}'
            '${_normaliseName(reason) == null ? '' : ' · ${_normaliseName(reason)}'}',
      );
      final cmdScope = await _currentNativeBillingCommandScope(txn, shopId);
      if (cmdScope != null) {
        final isAdjust = settlement == creditNoteSettleAdjust;
        await _enqueueNativeBillingCommand(
          txn,
          commandId: _newUuid(),
          shopId: shopId,
          owner: cmdScope.owner,
          deviceId: cmdScope.deviceId,
          commandType: 'credit_note',
          billUuid: original.uuid,
          targetUuid: creditNoteUuid,
          request: {
            'credit_note_uuid': creditNoteUuid,
            'credit_note_number': number,
            'device_id': cmdScope.deviceId,
            'created_at': _localIso(when),
            'settlement': settlement,
            'refund_method': refundMethod,
            'reason': _normaliseName(reason),
            'lines': [
              for (final entry in commandLines)
                {
                  'line_uuid': entry.lineUuid,
                  'original_item_uuid': entry.originalItemUuid,
                  if (entry.movementUuid != null)
                    'movement_uuid': entry.movementUuid,
                  'quantity': _formatNativeQuantity(entry.quantity),
                },
            ],
            'note_payment_uuid': notePaymentUuid,
            'invoice_adjustment_payment_uuid': invoiceAdjustmentPaymentUuid,
          },
          reservedUuids: {
            'bills': [creditNoteUuid, if (isAdjust) original.uuid],
            'bill_items': [for (final line in lines) line.uuid],
            'bill_payments': [?notePaymentUuid, ?invoiceAdjustmentPaymentUuid],
            'stock_movements': [
              for (final entry in commandLines)
                if (entry.movementUuid != null) entry.movementUuid!,
            ],
          },
        );
      }
      notifyDatabaseChanged();
      return creditNoteId;
    });
  }

  /// CN/{FY}/{SEQ} with this device's letter; its own per-device counter.
  Future<String> _allocateCreditNoteNumber(
    DatabaseExecutor executor,
    DateTime createdAt,
    String shopId,
  ) async {
    final deviceCode = await _deviceCodeFor(executor, shopId);
    final resetKey = InvoiceNumbering.resetKey(createdAt, 'financial_year');
    final counterKey = 'credit_note_seq:$shopId:$resetKey';
    final stored = await executor.query(
      'cloud_sync_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [counterKey],
      limit: 1,
    );
    var sequence = stored.isEmpty
        ? 1
        : int.tryParse(stored.single['value']?.toString() ?? '') ?? 1;
    String format(int seq) => InvoiceNumbering.format(
      template: 'CN/{FY}/{SEQ}',
      date: createdAt,
      sequence: seq,
      padding: 4,
      deviceCode: deviceCode,
    );
    var number = format(sequence);
    while (await _billNumberExists(executor, shopId, number)) {
      sequence++;
      number = format(sequence);
    }
    await executor.insert('cloud_sync_state', {
      'key': counterKey,
      'value': '${sequence + 1}',
      'updated_at': _nowIso(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    return number;
  }

  /// One bill with its items (including a cancelled one), or null.
  Future<Bill?> getBillById(int id) async {
    final db = await database;
    final billMaps = await db.query(
      'bills',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (billMaps.isEmpty) return null;
    final items = await _itemsByBillId(db, billMaps, includeDeleted: true);
    final refs = await _latestPaymentRefByBillUuid(db, billMaps);
    final map = billMaps.single;
    return Bill.fromMap({
      ...map,
      'transaction_reference': refs[map['uuid']],
    }, items[map['id']] ?? const []);
  }

  /// How many bills each product appeared on in the last [days] days, for
  /// putting frequently sold items first while billing.
  Future<Map<int, int>> getProductSaleCounts({int days = 60}) async {
    final db = await database;
    final since = DateTime.now()
        .subtract(Duration(days: days))
        .toIso8601String()
        .substring(0, 10);
    final rows = await db.rawQuery(
      '''
      SELECT bi.product_id AS product_id, COUNT(DISTINCT bi.bill_id) AS n
      FROM bill_items bi
      WHERE bi.shop_id = ? AND bi.deleted_at IS NULL AND bi.product_id IS NOT NULL
        AND substr(bi.created_at, 1, 10) >= ?
      GROUP BY bi.product_id
      ''',
      [await _activeShopId(db), since],
    );
    return {
      for (final row in rows)
        row['product_id'] as int: (row['n'] as num).toInt(),
    };
  }

  /// Cancelled bills are soft-deleted (deleted_at is set) so they stay out of
  /// every sales/KPI/ledger aggregate, but their lifecycle record is preserved.
  /// This surfaces them for reference/audit, newest first.
  Future<List<Bill>> getCancelledBills() async {
    final db = await database;
    final billMaps = await db.query(
      'bills',
      where: 'shop_id = ? AND lifecycle_status = ?',
      whereArgs: [await _activeShopId(db), Bill.lifecycleCancelled],
      orderBy: 'cancelled_at DESC, created_at DESC',
    );
    final itemsByBillId = await _itemsByBillId(
      db,
      billMaps,
      includeDeleted: true,
    );
    final refByBillUuid = await _latestPaymentRefByBillUuid(db, billMaps);
    return [
      for (final map in billMaps)
        Bill.fromMap({
          ...map,
          'transaction_reference': refByBillUuid[map['uuid']],
        }, itemsByBillId[map['id']] ?? const []),
    ];
  }

  /// Loads the most recent non-empty `payment_reference` for each bill in
  /// [billMaps], keyed by bill uuid. Batched (chunked IN-list) to avoid N+1
  /// queries, mirroring [_itemsByBillId].
  Future<Map<String, String>> _latestPaymentRefByBillUuid(
    DatabaseExecutor executor,
    List<Map<String, Object?>> billMaps,
  ) async {
    final uuids = [
      for (final map in billMaps)
        if ((map['uuid'] as String?)?.isNotEmpty == true) map['uuid'] as String,
    ];
    if (uuids.isEmpty) return const {};
    final result = <String, String>{};
    const chunkSize = 500;
    for (var start = 0; start < uuids.length; start += chunkSize) {
      final chunk = uuids.sublist(
        start,
        start + chunkSize > uuids.length ? uuids.length : start + chunkSize,
      );
      final placeholders = List.filled(chunk.length, '?').join(', ');
      final rows = await executor.query(
        'bill_payments',
        columns: ['bill_uuid', 'payment_reference'],
        where:
            'bill_uuid IN ($placeholders) AND deleted_at IS NULL '
            "AND payment_reference IS NOT NULL AND payment_reference != ''",
        whereArgs: chunk,
        orderBy: 'received_at DESC, id DESC',
      );
      for (final row in rows) {
        final uuid = row['bill_uuid'] as String;
        // First row per bill wins (ordered newest-first), so don't overwrite.
        result.putIfAbsent(uuid, () => row['payment_reference'] as String);
      }
    }
    return result;
  }

  /// Loads the bill_items for every bill in [billMaps] in a single batched query
  /// (grouped by bill_id in memory) instead of one query per bill. Avoids the
  /// N+1 round-trips that made bill lists scale linearly with bill count.
  Future<Map<int, List<BillItem>>> _itemsByBillId(
    DatabaseExecutor executor,
    List<Map<String, Object?>> billMaps, {
    required bool includeDeleted,
  }) async {
    final billIds = [
      for (final map in billMaps)
        if (map['id'] != null) map['id'] as int,
    ];
    if (billIds.isEmpty) return const {};
    final deletedClause = includeDeleted ? '' : 'deleted_at IS NULL AND ';
    final grouped = <int, List<BillItem>>{};
    // Chunk the IN-list so we never exceed SQLite's bound-variable limit
    // (~999) on shops with very large bill counts.
    const chunkSize = 500;
    for (var start = 0; start < billIds.length; start += chunkSize) {
      final chunk = billIds.sublist(
        start,
        start + chunkSize > billIds.length ? billIds.length : start + chunkSize,
      );
      final placeholders = List.filled(chunk.length, '?').join(', ');
      final itemMaps = await executor.query(
        'bill_items',
        where: '${deletedClause}bill_id IN ($placeholders)',
        whereArgs: chunk,
      );
      for (final m in itemMaps) {
        final billId = m['bill_id'] as int;
        (grouped[billId] ??= <BillItem>[]).add(BillItem.fromMap(m));
      }
    }
    return grouped;
  }

  Future<int> cancelBill(int id, {required String reason}) async {
    await _requireAdminMutation();
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'bills',
        columns: ['uuid', 'shop_id', 'total_amount', 'deleted_at'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty || rows.single['deleted_at'] != null) return 0;
      final now = _nowIso();
      final cancelledAtLocal = _localIso();
      final billUuid = rows.single['uuid'] as String;
      final shopId =
          rows.single['shop_id'] as String? ?? await _activeShopId(txn);
      final activeCreditNotes = await txn.query(
        'bills',
        columns: ['bill_number'],
        where: 'original_bill_uuid = ? AND deleted_at IS NULL',
        whereArgs: [billUuid],
      );
      if (activeCreditNotes.isNotEmpty) {
        throw StateError(
          'This bill has credit note '
          '${activeCreditNotes.map((r) => r['bill_number']).join(', ')}. '
          'Cancel the credit note first.',
        );
      }
      final reservedPaymentUuids = <String>[];
      String? originalBillUuid;
      // Cancelling a credit note also undoes its adjustment on the invoice.
      final creditNoteNumber = await txn.query(
        'bills',
        columns: ['bill_number', 'original_bill_uuid'],
        where: "id = ? AND document_type = 'credit_note'",
        whereArgs: [id],
        limit: 1,
      );
      if (creditNoteNumber.isNotEmpty) {
        final originalUuid =
            creditNoteNumber.single['original_bill_uuid'] as String?;
        originalBillUuid = originalUuid;
        final adjPayments = await txn.query(
          'bill_payments',
          columns: ['uuid'],
          where:
              "bill_uuid = ? AND payment_method = 'credit_note' "
              'AND payment_reference = ? AND deleted_at IS NULL',
          whereArgs: [originalUuid, creditNoteNumber.single['bill_number']],
        );
        for (final p in adjPayments) {
          reservedPaymentUuids.add(p['uuid'] as String);
        }
        await txn.update(
          'bill_payments',
          {'deleted_at': now, 'updated_at': now},
          where:
              "bill_uuid = ? AND payment_method = 'credit_note' "
              'AND payment_reference = ? AND deleted_at IS NULL',
          whereArgs: [originalUuid, creditNoteNumber.single['bill_number']],
        );
        final original = await txn.query(
          'bills',
          columns: ['id'],
          where: 'uuid = ?',
          whereArgs: [originalUuid],
          limit: 1,
        );
        if (original.isNotEmpty) {
          await _updateBillPaymentSummary(
            txn,
            original.single['id'] as int,
            originalUuid!,
          );
        }
      }
      final totalAmount =
          (rows.single['total_amount'] as num?)?.toDouble() ?? 0;
      final itemRows = await txn.query(
        'bill_items',
        where: 'deleted_at IS NULL AND bill_id = ?',
        whereArgs: [id],
      );
      final reservedItemUuids = <String>[];
      final reservedVoidMovementUuids = <String>[];
      for (final row in itemRows) {
        final item = BillItem.fromMap(row);
        reservedItemUuids.add(item.uuid);
        if (item.productId != null &&
            item.productUuid != null &&
            !item.isService) {
          final voidMovementUuid = 'void-$billUuid-${item.uuid}';
          reservedVoidMovementUuids.add(voidMovementUuid);
          await _insertBillStockMovement(
            txn,
            // Same id on every device: if two phones cancel the same bill,
            // sync keeps one stock return instead of restoring it twice.
            uuid: voidMovementUuid,
            productId: item.productId!,
            productUuid: item.productUuid!,
            movementType: StockMovementType.voidSale,
            quantityDelta: item.quantity,
            godownUuid: await _saleGodownUuid(txn, billUuid, item.productId!),
            sourceType: 'bill_void',
            sourceDocumentType: 'bill',
            sourceDocumentId: id,
            sourceDocumentUuid: billUuid,
          );
          await _syncProductQuantityCache(txn, item.productId!);
        }
      }
      final billPaymentRows = await txn.query(
        'bill_payments',
        columns: ['uuid'],
        where: 'bill_uuid = ?',
        whereArgs: [billUuid],
      );
      for (final p in billPaymentRows) {
        reservedPaymentUuids.add(p['uuid'] as String);
      }
      await txn.update(
        'bill_items',
        {'deleted_at': now, 'updated_at': now},
        where: 'bill_id = ?',
        whereArgs: [id],
      );
      await txn.update(
        'bill_payments',
        {'deleted_at': now, 'updated_at': now},
        where: 'bill_uuid = ?',
        whereArgs: [billUuid],
      );
      final count = await txn.update(
        'bills',
        {
          'lifecycle_status': Bill.lifecycleCancelled,
          'cancelled_at': now,
          'cancel_reason': _normaliseName(reason) ?? 'Cancelled',
          'deleted_at': now,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await _logBillAudit(
        txn,
        billUuid: billUuid,
        action: AuditAction.cancelled,
        details:
            '${_normaliseName(reason) ?? 'Cancelled'} · '
            '${rupees(totalAmount)} · stock returned',
      );
      final cmdScope = await _currentNativeBillingCommandScope(txn, shopId);
      if (cmdScope != null) {
        await _enqueueNativeBillingCommand(
          txn,
          commandId: _newUuid(),
          shopId: shopId,
          owner: cmdScope.owner,
          deviceId: cmdScope.deviceId,
          commandType: 'cancel',
          billUuid: billUuid,
          targetUuid: billUuid,
          request: {
            'device_id': cmdScope.deviceId,
            'cancelled_at': cancelledAtLocal,
            'reason': _normaliseName(reason),
          },
          reservedUuids: {
            'bills': [billUuid, ?originalBillUuid],
            'bill_items': reservedItemUuids,
            'bill_payments': reservedPaymentUuids,
            'stock_movements': reservedVoidMovementUuids,
          },
        );
      }
      notifyDatabaseChanged();
      return count;
    });
  }

  Future<int> deleteBill(int id) {
    return cancelBill(id, reason: 'Deleted');
  }

  Future<int> updateBillPaidStatus(
    int id,
    bool isPaid, {
    String? paymentMethod,
    String? paymentReference,
  }) async {
    // Marking unpaid voids every recorded payment on the bill, so it is an
    // admin-only correction like cancelling a bill.
    if (!isPaid) await _requireAdminMutation();
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'bills',
        columns: ['uuid', 'shop_id', 'total_amount', 'balance_due'],
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return 0;
      final bill = rows.single;
      final billUuid = bill['uuid'] as String;
      final shopId = bill['shop_id'] as String? ?? await _activeShopId(txn);
      final total = (bill['total_amount'] as num).toDouble();
      final balance = (bill['balance_due'] as num?)?.toDouble() ?? total;
      final now = _nowIso();
      if (!isPaid) {
        // Preserve credit-note adjustment offsets so the credit note stays balanced.
        final removable = await txn.query(
          'bill_payments',
          columns: ['amount'],
          where:
              "bill_uuid = ? AND deleted_at IS NULL "
              "AND COALESCE(payment_method, '') <> 'credit_note'",
          whereArgs: [billUuid],
        );
        final reversed = roundMoney(
          removable.fold<double>(
            0,
            (sum, row) => sum + ((row['amount'] as num?)?.toDouble() ?? 0),
          ),
        );
        await txn.update(
          'bill_payments',
          {'deleted_at': now, 'updated_at': now},
          where:
              "bill_uuid = ? AND deleted_at IS NULL "
              "AND COALESCE(payment_method, '') <> 'credit_note'",
          whereArgs: [billUuid],
        );
        if (reversed > 0.005) {
          await _logBillAudit(
            txn,
            billUuid: billUuid,
            action: AuditAction.markedUnpaid,
            details: '${rupees(reversed)} of payments reversed',
          );
        }
      } else if (balance > 0.005) {
        await _logBillAudit(
          txn,
          billUuid: billUuid,
          action: AuditAction.payment,
          details:
              '${rupees(balance)} ${_auditMethod(paymentMethod ?? 'cash')}'
              ' · marked paid',
        );
        await txn.insert('bill_payments', {
          'uuid': _newUuid(),
          'shop_id': shopId,
          'bill_uuid': billUuid,
          'amount': balance,
          'payment_method': paymentMethod ?? 'cash',
          'payment_reference': _normaliseName(paymentReference),
          'received_at': _localIso(),
          'created_at': now,
          'updated_at': now,
        });
      }
      await _updateBillPaymentSummary(txn, id, billUuid);
      notifyDatabaseChanged();
      return 1;
    });
  }

  Future<int> recordBillPayment(
    int billId, {
    required double amount,
    String paymentMethod = 'cash',
    String? paymentReference,
    String? notes,
    DateTime? receivedAt,
  }) async {
    if (amount <= 0) throw ArgumentError('Payment amount must be positive');
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'bills',
        columns: ['uuid', 'shop_id', 'balance_due', 'deleted_at'],
        where: 'id = ?',
        whereArgs: [billId],
        limit: 1,
      );
      if (rows.isEmpty || rows.single['deleted_at'] != null) return 0;
      final balance = (rows.single['balance_due'] as num?)?.toDouble() ?? 0;
      if (amount > balance + 0.005) {
        throw ArgumentError('Payment cannot exceed balance due');
      }
      final inserted = await _insertPayment(
        txn,
        billId: billId,
        bill: rows.single,
        amount: amount,
        paymentMethod: paymentMethod,
        paymentReference: paymentReference,
        notes: notes,
        receivedAt: receivedAt,
      );
      final shopId =
          rows.single['shop_id'] as String? ?? await _activeShopId(txn);
      final billUuid = rows.single['uuid'] as String;
      final cmdScope = await _currentNativeBillingCommandScope(txn, shopId);
      if (cmdScope != null) {
        await _enqueueNativeBillingCommand(
          txn,
          commandId: _newUuid(),
          shopId: shopId,
          owner: cmdScope.owner,
          deviceId: cmdScope.deviceId,
          commandType: 'payment',
          billUuid: billUuid,
          targetUuid: inserted.uuid,
          request: {
            'payment_uuid': inserted.uuid,
            'device_id': cmdScope.deviceId,
            'received_at': inserted.receivedAt,
            'amount': _formatNativeMoney(amount),
            'method': paymentMethod,
            'reference': _normaliseName(paymentReference),
            'notes': _normaliseName(notes),
          },
          reservedUuids: {
            'bill_payments': [inserted.uuid],
            'bills': [billUuid],
          },
        );
      }
      notifyDatabaseChanged();
      return 1;
    });
  }

  /// One payment from a customer settled against their unpaid bills, oldest
  /// first, in a single transaction. Returns how many bills it touched.
  /// Throws if [amount] is more than they owe on [billIds].
  Future<int> recordCustomerPayment({
    required List<int> billIds,
    required double amount,
    String paymentMethod = 'cash',
    String? paymentReference,
    DateTime? receivedAt,
  }) async {
    if (amount <= 0) throw ArgumentError('Payment amount must be positive');
    if (billIds.isEmpty) return 0;
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'bills',
        columns: ['id', 'uuid', 'shop_id', 'balance_due'],
        where:
            'deleted_at IS NULL AND balance_due > 0.005 '
            'AND id IN (${List.filled(billIds.length, '?').join(',')})',
        whereArgs: billIds,
        orderBy: 'created_at ASC, id ASC',
      );
      final totalDue = rows.fold<double>(
        0,
        (sum, row) => sum + (row['balance_due'] as num).toDouble(),
      );
      if (amount > totalDue + 0.005) {
        throw ArgumentError('Payment cannot exceed the amount due');
      }
      var remaining = amount;
      var touched = 0;
      for (final row in rows) {
        if (remaining <= 0.005) break;
        final balance = (row['balance_due'] as num).toDouble();
        final part = roundMoney(remaining < balance ? remaining : balance);
        await _insertPayment(
          txn,
          billId: row['id'] as int,
          bill: row,
          amount: part,
          paymentMethod: paymentMethod,
          paymentReference: paymentReference,
          notes: 'Customer payment',
          receivedAt: receivedAt,
        );
        remaining = roundMoney(remaining - part);
        touched++;
      }
      notifyDatabaseChanged();
      return touched;
    });
  }

  Future<({String uuid, String receivedAt})> _insertPayment(
    DatabaseExecutor txn, {
    required int billId,
    required Map<String, Object?> bill,
    required double amount,
    required String paymentMethod,
    String? paymentReference,
    String? notes,
    DateTime? receivedAt,
  }) async {
    final now = _nowIso();
    final paymentUuid = _newUuid();
    final receivedAtIso = _localIso(receivedAt);
    final billUuid = bill['uuid'] as String;
    await txn.insert('bill_payments', {
      'uuid': paymentUuid,
      'shop_id': bill['shop_id'] as String? ?? await _activeShopId(txn),
      'bill_uuid': billUuid,
      'amount': amount,
      'payment_method': paymentMethod,
      'payment_reference': _normaliseName(paymentReference),
      'notes': _normaliseName(notes),
      'received_at': receivedAtIso,
      'created_at': now,
      'updated_at': now,
    });
    if (paymentMethod != 'credit_note') {
      await _logBillAudit(
        txn,
        billUuid: billUuid,
        action: AuditAction.payment,
        details: [
          '${amount < 0 ? 'Refund ' : ''}${rupees(amount.abs())} '
              '${_auditMethod(paymentMethod)}',
          ?_normaliseName(notes),
        ].join(' · '),
      );
    }
    await _updateBillPaymentSummary(txn, billId, billUuid);
    return (uuid: paymentUuid, receivedAt: receivedAtIso);
  }

  static String _auditMethod(String method) => switch (method) {
    'upi' => 'UPI',
    'card' => 'card',
    'bank' => 'bank',
    _ => method,
  };

  Future<int> updateBillProfitCommissionPercent(int id, double percent) async {
    await _requireAdminMutation();
    final db = await database;
    final count = await db.transaction((txn) async {
      final before = await txn.query(
        'bills',
        columns: ['uuid', 'profit_commission_percent'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final value = percent.clamp(0, 100).toDouble();
      final count = await txn.update(
        'bills',
        {'profit_commission_percent': value, 'updated_at': _nowIso()},
        where: 'id = ?',
        whereArgs: [id],
      );
      final old = (before.firstOrNull?['profit_commission_percent'] as num?)
          ?.toDouble();
      if (before.isNotEmpty && old != value) {
        await _logBillAudit(
          txn,
          billUuid: before.single['uuid'] as String,
          action: AuditAction.commission,
          details: '${old ?? 0}% → $value%',
        );
      }
      return count;
    });
    notifyDatabaseChanged();
    return count;
  }

  /// Updates only the buyer/customer snapshot fields on a finalized bill.
  /// Amounts, items, GST, and totals are intentionally left untouched — those
  /// snapshots are immutable. GST fields are ignored for non-B2B bills.
  Future<int> updateBillCustomerDetails(
    int id, {
    required String customerName,
    String? customerPhone,
    String? customerGstin,
    String? customerGstLegalName,
    String? customerGstTradeName,
    String? customerAddressSnapshot,
    String? placeOfSupplyStateCode,
    String? notes,
    required bool isB2b,
  }) async {
    await _requireAdminMutation();
    final db = await database;
    final values = <String, Object?>{
      'customer_name': _normaliseName(customerName) ?? 'Walk-in Customer',
      // Stored as typed, like new bills (customers keep the 91-prefixed
      // form for matching).
      'customer_phone': _normaliseName(customerPhone),
      if (notes != null) 'notes': _normaliseName(notes),
      'updated_at': _nowIso(),
    };
    if (isB2b) {
      // Reuse the Bill constructor's canonical cleaning for the GST snapshot
      // fields (GSTIN upper-casing, state-code padding, whitespace collapse).
      final cleaned = Bill(
        totalAmount: 0,
        itemCount: 0,
        customerGstin: customerGstin,
        customerGstLegalName: customerGstLegalName,
        customerGstTradeName: customerGstTradeName,
        customerAddressSnapshot: customerAddressSnapshot,
        placeOfSupplyStateCode: placeOfSupplyStateCode,
      );
      values['customer_gstin'] = cleaned.customerGstin;
      values['customer_gst_legal_name'] = cleaned.customerGstLegalName;
      values['customer_gst_trade_name'] = cleaned.customerGstTradeName;
      values['customer_address_snapshot'] = cleaned.customerAddressSnapshot;
      values['place_of_supply_state_code'] = cleaned.placeOfSupplyStateCode;
    }
    final count = await db.transaction((txn) async {
      final before = await txn.query(
        'bills',
        columns: ['uuid', ...values.keys.where((k) => k != 'updated_at')],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final count = await txn.update(
        'bills',
        values,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (before.isNotEmpty) {
        final old = before.single;
        final changes = [
          for (final key in values.keys)
            if (key != 'updated_at' &&
                (old[key]?.toString() ?? '') != (values[key]?.toString() ?? ''))
              '${_auditField(key)}: ${old[key] ?? '—'} → ${values[key] ?? '—'}',
        ];
        if (changes.isNotEmpty) {
          await _logBillAudit(
            txn,
            billUuid: old['uuid'] as String,
            action: AuditAction.edited,
            details: changes.join('\n'),
          );
        }
      }
      return count;
    });
    notifyDatabaseChanged();
    return count;
  }

  static String _auditField(String column) => switch (column) {
    'customer_name' => 'Name',
    'customer_phone' => 'Phone',
    'customer_gstin' => 'GSTIN',
    'customer_gst_legal_name' => 'Legal name',
    'customer_gst_trade_name' => 'Trade name',
    'customer_address_snapshot' => 'Address',
    'place_of_supply_state_code' => 'Place of supply',
    'notes' => 'Notes',
    _ => column,
  };

  Future<int> getBillCount() async {
    final db = await database;
    final r = await db.rawQuery(
      "SELECT COUNT(*) as c FROM bills WHERE shop_id = ? AND deleted_at IS NULL "
      "AND document_type <> 'credit_note'",
      [await _activeShopId(db)],
    );
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<double> getTodaySales() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final r = await db.rawQuery(
      'SELECT COALESCE(SUM(total_amount),0) as s FROM bills WHERE shop_id = ? AND deleted_at IS NULL AND created_at LIKE ?',
      [await _activeShopId(db), '$today%'],
    );
    return (r.first['s'] as num).toDouble();
  }

  Future<double> getTodayCollected() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final r = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(p.amount), 0) AS s
      FROM bill_payments p
      JOIN bills b ON b.uuid = p.bill_uuid AND b.shop_id = p.shop_id
      WHERE p.shop_id = ? AND p.deleted_at IS NULL
        AND b.deleted_at IS NULL
        AND p.received_at LIKE ?
      ''',
      [await _activeShopId(db), '$today%'],
    );
    return (r.first['s'] as num).toDouble();
  }

  Future<int> getTodayBillCount() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final r = await db.rawQuery(
      "SELECT COUNT(*) as c FROM bills WHERE shop_id = ? AND deleted_at IS NULL "
      "AND document_type <> 'credit_note' AND created_at LIKE ?",
      [await _activeShopId(db), '$today%'],
    );
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<List<Bill>> getUnpaidBills({
    int? limit,
    String? shopId,
    bool oldestFirst = false,
    bool highestBalanceFirst = false,
  }) async {
    final db = await database;
    final shop = shopId ?? await _activeShopId(db);
    final billMaps = await db.query(
      'bills',
      where: 'shop_id = ? AND deleted_at IS NULL AND $_outstandingBalance',
      whereArgs: [shop],
      orderBy: highestBalanceFirst
          ? 'balance_due DESC, created_at DESC, id DESC'
          : oldestFirst
          ? 'created_at ASC, id ASC'
          : 'created_at DESC, id DESC',
      limit: limit,
    );
    final items = await _itemsByBillId(db, billMaps, includeDeleted: false);
    final refs = await _latestPaymentRefByBillUuid(db, billMaps);
    return [
      for (final map in billMaps)
        Bill.fromMap({
          ...map,
          'transaction_reference': refs[map['uuid']],
        }, items[map['id']] ?? const []),
    ];
  }

  /// Predicts the next invoice number on this device without reserving it.
  Future<String> previewNextBillNumber({DateTime? date}) async {
    final db = await database;
    return db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      final preview = await _allocateBillNumber(
        txn,
        date ?? DateTime.now(),
        shopId: shopId,
        reserve: false,
      );
      return preview.number;
    });
  }

  Future<_BillNumberAllocation> _allocateBillNumber(
    DatabaseExecutor executor,
    DateTime createdAt, {
    required String shopId,
    bool reserve = true,
  }) async {
    var rows = await executor.query(
      'invoice_series',
      where:
          'shop_id = ? AND deleted_at IS NULL AND is_active = 1 AND is_default = 1',
      whereArgs: [shopId],
      orderBy: 'id ASC',
      limit: 1,
    );
    if (reserve && rows.isEmpty) {
      await _seedDefaultInvoiceSeries(executor);
      rows = await executor.query(
        'invoice_series',
        where:
            'shop_id = ? AND deleted_at IS NULL AND is_active = 1 AND is_default = 1',
        whereArgs: [shopId],
        orderBy: 'id ASC',
        limit: 1,
      );
    }
    if (reserve && rows.isEmpty) {
      throw StateError('No active invoice series is configured');
    }

    final series = rows.isEmpty ? const <String, Object?>{} : rows.single;
    final resetKey = InvoiceNumbering.resetKey(
      createdAt,
      series['reset_period']?.toString(),
    );
    final storedKey = series['last_sequence_key']?.toString();
    var sequence = storedKey == resetKey
        ? (series['next_sequence'] as num?)?.toInt() ?? 1
        : 1;

    final template =
        series['format_template']?.toString() ??
        InvoiceNumbering.defaultTemplate;
    final padding = (series['sequence_padding'] as num?)?.toInt() ?? 4;
    final deviceCode = await _deviceCodeFor(executor, shopId);
    String format(int seq) => InvoiceNumbering.format(
      template: template,
      date: createdAt,
      sequence: seq,
      padding: padding,
      deviceCode: deviceCode,
    );

    // A sequence reset can land on a number that already exists, e.g. a
    // pattern without date tokens on a daily reset, or a pulled bill from
    // another device. The unique (shop_id, bill_number) index covers
    // cancelled bills too, so a collision would fail the insert and roll the
    // sequence back, blocking every later bill. Skip forward to a free number.
    var number = format(sequence);
    var attempts = 0;
    while (await _billNumberExists(executor, shopId, number)) {
      if (++attempts > 100000) {
        throw StateError(
          'Could not find a free bill number. Check the bill number pattern '
          'in Bill Settings.',
        );
      }
      sequence++;
      number = format(sequence);
    }

    if (reserve) {
      await executor.update(
        'invoice_series',
        // This device's own counter (its numbers carry its device letter), so
        // it is local-only: not synced and no updated_at bump.
        {'next_sequence': sequence + 1, 'last_sequence_key': resetKey},
        where: 'id = ?',
        whereArgs: [series['id']],
      );
    }
    return _BillNumberAllocation(
      number: number,
      seriesUuid: series['uuid']?.toString(),
    );
  }

  Future<bool> _billNumberExists(
    DatabaseExecutor executor,
    String shopId,
    String billNumber,
  ) async {
    final rows = await executor.query(
      'bills',
      columns: ['id'],
      where: 'shop_id = ? AND bill_number = ?',
      whereArgs: [shopId, billNumber],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> _updateBillPaymentSummary(
    DatabaseExecutor executor,
    int billId,
    String billUuid,
  ) async {
    final billRows = await executor.query(
      'bills',
      columns: ['total_amount'],
      where: 'id = ?',
      whereArgs: [billId],
      limit: 1,
    );
    if (billRows.isEmpty) return;
    final total = (billRows.single['total_amount'] as num).toDouble();
    final paymentRows = await executor.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) AS paid
      FROM bill_payments
      WHERE bill_uuid = ? AND deleted_at IS NULL
      ''',
      [billUuid],
    );
    final paid = roundMoney(
      (paymentRows.single['paid'] as num?)?.toDouble() ?? 0,
    );
    // Credit notes are negative (money owed back); compare magnitudes and
    // keep the sign, so an unrefunded credit note is never 'unpaid' dues.
    final sign = total < 0 ? -1.0 : 1.0;
    final totalAbs = total * sign;
    final paidAbs = paid * sign;
    final dueAbs = (totalAbs - paidAbs) <= 0.005
        ? 0.0
        : roundMoney(totalAbs - paidAbs);
    final due = dueAbs * sign;
    final status = paidAbs <= 0.005
        ? Bill.statusUnpaid
        : dueAbs <= 0.005
        ? Bill.statusPaid
        : Bill.statusPartial;
    await executor.update(
      'bills',
      {
        'paid_amount': paid,
        'balance_due': due,
        'payment_status': status,
        'is_paid': status == Bill.statusPaid ? 1 : 0,
        'payment_method': status == Bill.statusUnpaid
            ? 'cash'
            : await _latestPaymentMethod(executor, billUuid),
        // Derived from bill_payments (which sync on their own), so it does not
        // bump updated_at: a payment on one phone must not overwrite another
        // phone's edit or cancellation of the bill row.
      },
      where: 'id = ?',
      whereArgs: [billId],
    );
  }

  Future<String> _latestPaymentMethod(
    DatabaseExecutor executor,
    String billUuid,
  ) async {
    final rows = await executor.query(
      'bill_payments',
      columns: ['payment_method'],
      where: 'bill_uuid = ? AND deleted_at IS NULL',
      whereArgs: [billUuid],
      orderBy: 'received_at DESC, id DESC',
      limit: 1,
    );
    return rows.isEmpty ? 'cash' : rows.single['payment_method'] as String;
  }

  Future<void> _applySaleStockMovement(
    DatabaseExecutor executor, {
    required BillItem item,
    required int billId,
    required String billUuid,
    required DateTime createdAt,
  }) async {
    // Services never move stock: no ledger row, no stock check.
    if (item.quantity <= 0 || item.productId == null || item.isService) return;
    final productRows = await executor.query(
      'products',
      columns: ['uuid'],
      where: 'id = ?',
      whereArgs: [item.productId],
      limit: 1,
    );
    if (productRows.isEmpty) {
      throw StateError('Product "${item.productName}" no longer exists');
    }
    // Selling more than the recorded stock is allowed (the count is often
    // behind the shelf); billing warns first and stock goes negative.
    final productUuid =
        item.productUuid ?? productRows.single['uuid'] as String;
    await _insertBillStockMovement(
      executor,
      productId: item.productId!,
      productUuid: productUuid,
      movementType: StockMovementType.sale,
      quantityDelta: -item.quantity,
      sourceType: 'bill',
      sourceDocumentType: 'bill',
      sourceDocumentId: billId,
      sourceDocumentUuid: billUuid,
      createdAt: createdAt,
    );
    await _syncProductQuantityCache(executor, item.productId!);
  }

  /// The godown [billUuid]'s sale of [productId] took stock from, so a void
  /// or credit note returns it there; null when the sale recorded none.
  Future<String?> _saleGodownUuid(
    DatabaseExecutor executor,
    String billUuid,
    int productId,
  ) async {
    final rows = await executor.query(
      'stock_movements',
      columns: ['godown_uuid'],
      where:
          'source_document_uuid = ? AND product_id = ? AND movement_type = ?',
      whereArgs: [billUuid, productId, StockMovementType.sale],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['godown_uuid'] as String?;
  }

  Future<void> _insertBillStockMovement(
    DatabaseExecutor executor, {
    String? uuid,
    required int productId,
    required String productUuid,
    required String movementType,
    required double quantityDelta,
    String? godownUuid,
    String? sourceType,
    String? sourceDocumentType,
    int? sourceDocumentId,
    String? sourceDocumentUuid,
    DateTime? createdAt,
  }) async {
    final now = DateTime.now().toUtc();
    final shopId = await _activeShopId(executor);
    await executor.insert('stock_movements', {
      'uuid': uuid ?? _newUuid(),
      'shop_id': shopId,
      'product_id': productId,
      'product_uuid': productUuid,
      'movement_type': movementType,
      'quantity_delta': quantityDelta,
      'godown_uuid': godownUuid ?? await _defaultGodownUuid(executor),
      'source_type': sourceType,
      'source_document_type': sourceDocumentType,
      'source_document_id': sourceDocumentId,
      'source_document_uuid': sourceDocumentUuid,
      'created_at': _localIso(createdAt),
      'updated_at': now.toIso8601String(),
    });
  }

  /// The customer party a new bill belongs to: the one picked at checkout,
  /// else the party with the bill's phone, else a new party for it. A bill
  /// without a phone or picked party stays a walk-in sale.
  Future<({int id, String uuid})?> _billCustomerParty(
    DatabaseExecutor executor,
    Bill bill,
  ) async {
    final shopId = await _activeShopId(executor);
    Future<({int id, String uuid})?> find(
      String where,
      List<Object?> args,
    ) async {
      final rows = await executor.query(
        'parties',
        columns: ['id', 'uuid'],
        where:
            "shop_id = ? AND party_type = 'customer' AND deleted_at IS NULL "
            'AND $where',
        whereArgs: [shopId, ...args],
        limit: 1,
      );
      return rows.isEmpty
          ? null
          : (id: rows.single['id'] as int, uuid: rows.single['uuid'] as String);
    }

    if (bill.customerId case final id?) {
      final picked = await find('id = ?', [id]);
      if (picked != null) return picked;
    }
    final phone = Party.cleanPhone(bill.customerPhone);
    if (phone == null) return null;
    final known = await find('phone = ?', [phone]);
    if (known != null) return known;
    final typed = Party.cleanText(bill.customerName);
    final name = typed == null || typed == Party.walkInName ? phone : typed;
    final now = _nowIso();
    final row = {
      'shop_id': shopId,
      'party_type': PartyType.customer,
      'phone': phone,
      'gstin': bill.customerGstin,
      'gst_legal_name': bill.customerGstLegalName,
      'gst_trade_name': bill.customerGstTradeName,
      'gst_source': bill.customerGstin == null ? null : 'manual',
      'gst_verified_at': bill.customerGstin == null ? null : now,
      'place_of_supply_state_code': bill.placeOfSupplyStateCode,
      'billing_address': bill.customerAddressSnapshot,
      'created_at': now,
      'updated_at': now,
    };
    // Names are unique per type: another customer already called [name]
    // has a different phone, so this one is told apart by its number.
    for (final candidate in [name, '$name ($phone)']) {
      final uuid = _newUuid();
      final id = await executor.insert('parties', {
        ...row,
        'uuid': uuid,
        'name': candidate,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      if (id != 0) return (id: id, uuid: uuid);
    }
    return find('name = ? COLLATE NOCASE', ['$name ($phone)']);
  }
}

String _formatDbQuantity(double value) {
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value
            .toStringAsFixed(3)
            .replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '');
}

class _BillNumberAllocation {
  final String number;
  final String? seriesUuid;

  const _BillNumberAllocation({required this.number, required this.seriesUuid});
}

/// Definitive precommit rejection; no invoice effects were attempted.
class CheckoutReviewChanged implements Exception {
  const CheckoutReviewChanged();
  @override
  String toString() =>
      'Shop settings changed. Your entries are kept; close checkout and review again before saving.';
}
