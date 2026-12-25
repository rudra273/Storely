part of 'database_helper.dart';

mixin DatabasePurchaseDocuments {
  Future<Database> get database;

  Future<Map<String, dynamic>> supplierAccounting(String supplier) async {
    if (!DatabaseHelper.instance.allows(ShopJob.purchases)) {
      throw StateError(jobRefused);
    }
    final db = await database;
    return _supplierAccounting(db, await _activeShopId(db), supplier);
  }

  Future<SupplierBalanceSummary> supplierBalanceSummary(String supplier) async {
    final accounting = await supplierAccounting(supplier);
    return accounting['summary'] as SupplierBalanceSummary;
  }

  /// What the shop owes each supplier: opening balance plus unpaid purchases,
  /// as on the supplier's own page. Needs the purchases job.
  Future<SupplierDues> supplierDues() async {
    if (!DatabaseHelper.instance.allows(ShopJob.purchases)) {
      throw StateError(jobRefused);
    }
    final db = await database;
    final shopId = await _activeShopId(db);
    // Decode the purchases once, not once per supplier.
    final documents = await _livePurchases(db, shopId);
    final withPurchases = {for (final d in documents) d.supplierUuid};
    final parties = await db.query(
      'parties',
      columns: ['id', 'uuid', 'name', 'phone', 'opening_balance'],
      where: "shop_id = ? AND party_type = 'supplier' AND deleted_at IS NULL",
      whereArgs: [shopId],
    );
    final rows = <SupplierDueRow>[];
    for (final party in parties) {
      final uuid = party['uuid'] as String;
      var owed = -(party['opening_balance'] as num).toDouble();
      if (withPurchases.contains(uuid)) {
        final accounting = await _supplierAccountingFrom(
          db,
          shopId,
          uuid,
          documents,
        );
        owed += double.parse(accounting['projected_balance'] as String);
      }
      if (owed <= 0.005) continue;
      rows.add(
        SupplierDueRow(
          partyId: party['id'] as int,
          name: party['name'] as String,
          phone: party['phone'] as String?,
          amount: roundMoney(owed),
        ),
      );
    }
    return SupplierDues(
      rows: rows..sort((a, b) => b.amount.compareTo(a.amount)),
      purchasesWithoutPayment: documents
          .where((d) => !d.isReversed && d.isNotRecorded)
          .length,
    );
  }

  Future<Map<String, dynamic>> _supplierAccounting(
    DatabaseExecutor db,
    String shop,
    String supplier,
  ) async => _supplierAccountingFrom(
    db,
    shop,
    supplier,
    await _livePurchases(db, shop),
  );

  Future<List<PurchaseDocument>> _livePurchases(
    DatabaseExecutor db,
    String shop,
  ) async => [
    for (final row in await db.query(
      'purchase_documents',
      where: 'shop_id = ? AND deleted_at IS NULL',
      whereArgs: [shop],
    ))
      _purchaseFromRow(row),
  ];

  /// [documents] is every live purchase of the shop, so a caller that needs
  /// many suppliers reads them once.
  Future<Map<String, dynamic>> _supplierAccountingFrom(
    DatabaseExecutor db,
    String shop,
    String supplier,
    List<PurchaseDocument> documents,
  ) async {
    final receipts = documents
        .where((r) => r.supplierUuid == supplier)
        .toList();
    final queue = await db.query(
      'supplier_payment_queue',
      where: 'shop_id = ? AND supplier_uuid = ?',
      whereArgs: [shop, supplier],
      orderBy: 'created_at, request_key',
    );
    BigInt cents(String amount) {
      if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(amount)) {
        throw const FormatException('Invalid currency amount');
      }
      return decimalScaledInteger(amount, scale: 2);
    }

    var confirmedBalance = BigInt.zero;
    var unrecordedReceiptsCount = 0;
    final known = <String>{};
    DateTime? latestSyncedReceiptAt;
    for (final receipt in receipts) {
      for (final payment in receipt.payments) {
        final uuid = payment['uuid'];
        if (uuid is String && uuid.isNotEmpty) {
          known.add(uuid);
        }
      }
      if (receipt.syncState == 'synced') {
        final parsed = DateTime.tryParse(receipt.createdAt);
        if (parsed != null &&
            (latestSyncedReceiptAt == null ||
                parsed.isAfter(latestSyncedReceiptAt))) {
          latestSyncedReceiptAt = parsed;
        }
      }
      if (receipt.isReversed) continue;
      if (receipt.isNotRecorded) {
        unrecordedReceiptsCount++;
      }
      if (receipt.balanceDue != null) {
        confirmedBalance += cents(receipt.balanceDue!);
      }
    }

    var pendingPaymentsTotal = BigInt.zero;
    var failedPaymentsCount = 0;
    for (final row in queue) {
      final syncState = row['sync_state'] as String?;
      final commandState = row['command_state'] as String?;
      final isFailed =
          syncState == 'error' ||
          commandState == 'rejected' ||
          commandState == 'conflict';
      if (isFailed) {
        failedPaymentsCount++;
        continue;
      }
      final cloudUuid = row['cloud_uuid'];
      final isUnreflectedPendingOrSynced =
          (syncState == 'pending' || syncState == 'synced') &&
          !known.contains(cloudUuid);
      if (isUnreflectedPendingOrSynced) {
        final amount =
            (jsonDecode(row['payload'] as String) as Map)['amount'] as String;
        pendingPaymentsTotal += cents(amount);
      }
    }

    final projectedRaw = confirmedBalance - pendingPaymentsTotal;
    final projectedBalance = projectedRaw < BigInt.zero
        ? BigInt.zero
        : projectedRaw;

    DateTime? lastSyncedAt;
    final syncRows = await db.query(
      'cloud_sync_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['last_sync_at'],
      limit: 1,
    );
    if (syncRows.isNotEmpty && syncRows.single['value'] is String) {
      lastSyncedAt = DateTime.tryParse(syncRows.single['value'] as String);
    }
    lastSyncedAt ??= latestSyncedReceiptAt;

    final summary = SupplierBalanceSummary(
      confirmedBalance: purchaseCentsText(confirmedBalance),
      pendingPaymentsTotal: purchaseCentsText(pendingPaymentsTotal),
      failedPaymentsCount: failedPaymentsCount,
      projectedBalance: purchaseCentsText(projectedBalance),
      unrecordedReceiptsCount: unrecordedReceiptsCount,
      lastSyncedAt: lastSyncedAt,
    );

    return {
      'balance': summary.projectedBalance,
      'confirmed_balance': summary.confirmedBalance,
      'pending_payments_total': summary.pendingPaymentsTotal,
      'failed_payments_count': summary.failedPaymentsCount,
      'projected_balance': summary.projectedBalance,
      'unrecorded_receipts_count': summary.unrecordedReceiptsCount,
      'last_synced_at': summary.lastSyncedAt?.toIso8601String(),
      'summary': summary,
      'receipts': receipts,
      'queue': queue,
    };
  }

  Future<void> queueSupplierPayment(
    String supplier,
    String amount,
    String method,
    String date, {
    String? purchaseUuid,
    String? reference,
    String? notes,
  }) async {
    if (!DatabaseHelper.instance.allows(ShopJob.purchases)) {
      throw StateError(jobRefused);
    }
    if (!RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(amount)) {
      throw ArgumentError('Enter an amount with up to two decimal places.');
    }
    final parsed = DateTime.tryParse(date);
    if (parsed == null ||
        _dateOnly(parsed) != date ||
        date.compareTo(_dateOnly(DateTime.now())) > 0) {
      throw ArgumentError('Choose a valid payment date up to today.');
    }
    final paymentMethod = supplierPaymentMethodCode(method);
    if (![
      'cash',
      'upi',
      'card',
      'bank_transfer',
      'online',
    ].contains(paymentMethod)) {
      throw ArgumentError('Choose a payment method.');
    }
    BigInt cents(String value) => decimalScaledInteger(value, scale: 2);

    final paid = cents(amount);
    if (paid <= BigInt.zero) {
      throw ArgumentError('Payment must be greater than zero.');
    }
    final cleanedPurchaseUuid =
        purchaseUuid == null || purchaseUuid.trim().isEmpty
        ? null
        : purchaseUuid.trim();
    final cleanedReference = reference == null || reference.trim().isEmpty
        ? null
        : reference.trim();
    final cleanedNotes = notes == null || notes.trim().isEmpty
        ? null
        : notes.trim();
    final db = await database;
    final shop = await _activeShopId(db);
    await db.transaction((txn) async {
      final suppliers = await txn.query(
        'parties',
        where:
            "shop_id = ? AND uuid = ? AND party_type = 'supplier' "
            'AND deleted_at IS NULL',
        whereArgs: [shop, supplier],
      );
      if (suppliers.isEmpty) {
        throw StateError('Supplier is no longer available.');
      }
      final statement = await _supplierAccounting(txn, shop, supplier);
      if (paid > cents(statement['balance'] as String)) {
        throw StateError(
          'Payment cannot exceed the recorded supplier balance.',
        );
      }
      if (cleanedPurchaseUuid != null) {
        final receipts = statement['receipts'] as List<PurchaseDocument>;
        PurchaseDocument? target;
        for (final r in receipts) {
          if (r.uuid == cleanedPurchaseUuid) {
            target = r;
            break;
          }
        }
        if (target == null || target.isReversed || target.balanceDue == null) {
          throw StateError(
            'Selected purchase receipt is not open for payment.',
          );
        }
        if (paid > cents(target.balanceDue!)) {
          throw StateError(
            'Payment cannot exceed the selected invoice balance.',
          );
        }
      }
      final key = _newUuid();
      final payloadMap = <String, Object?>{
        'request_key': key,
        'amount': purchaseCentsText(paid),
        'payment_date': date,
        'payment_method': paymentMethod,
        'purchase_uuid': ?cleanedPurchaseUuid,
        'reference': cleanedReference,
        'notes': cleanedNotes,
      };
      await txn.insert('supplier_payment_queue', {
        'request_key': key,
        'shop_id': shop,
        'supplier_uuid': supplier,
        'payload': jsonEncode(payloadMap),
        'sync_state': 'pending',
        'created_at': _nowIso(),
      });
    });
  }

  Future<List<Map<String, Object?>>> pendingSupplierPayments({
    String? shopId,
  }) async {
    final db = await database;
    return db.query(
      'supplier_payment_queue',
      where:
          "shop_id = ? AND sync_state = 'pending' AND command_state IN ('ready','unknown')",
      whereArgs: [shopId ?? await _activeShopId(db)],
      orderBy: 'created_at, request_key',
    );
  }

  /// Whether a payment recorded here may not have reached the cloud yet.
  Future<bool> hasWaitingSupplierPayments(String shopId) async {
    final db = await database;
    final rows = await db.query(
      'supplier_payment_queue',
      columns: ['request_key'],
      where:
          "shop_id = ? AND sync_state = 'pending' AND command_state IN ('ready','sending','unknown')",
      whereArgs: [shopId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Claim one saved request before any network call. Competing sync engines
  /// cannot both send it, and its payload/id remain unchanged through recovery.
  Future<bool> beginSupplierPaymentAttempt(
    String key, {
    required String shopId,
  }) async {
    final db = await database;
    return await db.rawUpdate(
          """UPDATE supplier_payment_queue SET command_state = 'sending',
        attempt_count = attempt_count + 1, last_attempt_at = ?, last_error = NULL
        WHERE shop_id = ? AND request_key = ? AND sync_state = 'pending'
          AND command_state IN ('ready','unknown')""",
          [_nowIso(), shopId, key],
        ) ==
        1;
  }

  Future<void> markSupplierPaymentUncertain(
    String key, {
    required String shopId,
  }) async {
    final db = await database;
    await db.update(
      'supplier_payment_queue',
      {
        'command_state': 'unknown',
        'last_error':
            'Payment confirmation is unknown. Sync to recover the saved request.',
      },
      where:
          "shop_id = ? AND request_key = ? AND sync_state = 'pending' AND command_state = 'sending'",
      whereArgs: [shopId, key],
    );
  }

  Future<void> setSupplierPaymentSync(
    String key, {
    required String shopId,
    String? cloudUuid,
    String? error,
    bool isConflict = false,
  }) async {
    final db = await database;
    await db.update(
      'supplier_payment_queue',
      {
        'sync_state': error == null
            ? 'synced'
            : isConflict
            ? 'pending'
            : 'error',
        'command_state': error == null
            ? 'accepted'
            : isConflict
            ? 'conflict'
            : 'rejected',
        'cloud_uuid': cloudUuid,
        'last_error': error,
      },
      where:
          "shop_id = ? AND request_key = ? AND sync_state = 'pending' AND command_state = 'sending'",
      whereArgs: [shopId, key],
    );
  }

  Future<List<PurchaseDocument>> getPurchaseDocuments({
    int limit = 50,
    int offset = 0,
  }) async {
    if (!DatabaseHelper.instance.allows(ShopJob.purchases)) {
      throw StateError(jobRefused);
    }
    final db = await database;
    final shop = await _activeShopId(db);
    final rows = await db.query(
      'purchase_documents',
      where: 'shop_id = ? AND deleted_at IS NULL',
      whereArgs: [shop],
      orderBy: 'purchase_date DESC, created_at DESC, uuid DESC',
      limit: limit,
      offset: offset,
    );
    return [for (final row in rows) _purchaseFromRow(row)];
  }

  Future<PurchaseDocument?> getPurchaseDocumentByUuid(String uuid) async {
    if (!DatabaseHelper.instance.allows(ShopJob.purchases)) {
      throw StateError(jobRefused);
    }
    final db = await database;
    final shop = await _activeShopId(db);
    final rows = await db.query(
      'purchase_documents',
      where: 'shop_id = ? AND uuid = ? AND deleted_at IS NULL',
      whereArgs: [shop, uuid],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _purchaseFromRow(rows.single);
  }

  PurchaseDocument _purchaseFromRow(Map<String, Object?> row) =>
      PurchaseDocument.fromJson(
        Map<String, dynamic>.from(jsonDecode(row['payload'] as String) as Map),
        syncState: row['sync_state'] as String,
        syncError: row['last_error'] as String?,
      );

  /// A saved purchase that looks like this bill: the same number from the same
  /// supplier or, for a bill without a number, the same date and total.
  Future<PurchaseDocument?> findRecordedPurchase({
    required String? supplier,
    required String? invoiceNumber,
    required DateTime date,
    required String? total,
  }) async {
    if (supplier == null) return null;
    final db = await database;
    final shop = await _activeShopId(db);
    if (invoiceNumber != null) {
      return _findPurchaseInvoice(
        db,
        shop: shop,
        supplierUuid: null,
        supplierName: supplier,
        invoiceNumber: invoiceNumber,
        date: date,
      );
    }
    if (total == null) return null;
    final rows = await db.query(
      'purchase_documents',
      where: 'shop_id = ? AND deleted_at IS NULL AND purchase_date = ?',
      whereArgs: [shop, _dateOnly(date)],
    );
    return [for (final row in rows) _purchaseFromRow(row)]
        .where(
          (p) =>
              !p.isReversed &&
              p.supplier?.trim().toLowerCase() ==
                  supplier.trim().toLowerCase() &&
              purchasePaiseOrNull(p.total ?? p.subtotal) ==
                  purchasePaise(total),
        )
        .firstOrNull;
  }

  /// What earlier purchases teach the next one: which item each supplier's own
  /// name meant, and the pack an item was last bought in.
  Future<PurchaseMemory> getPurchaseMemory() async {
    if (!DatabaseHelper.instance.allows(ShopJob.purchases)) {
      return const PurchaseMemory();
    }
    final db = await database;
    final rows = await db.query(
      'purchase_documents',
      columns: ['payload'],
      where: 'shop_id = ? AND deleted_at IS NULL',
      whereArgs: [await _activeShopId(db)],
      orderBy: 'purchase_date DESC, created_at DESC',
      limit: 500,
    );
    final items = <String, String>{};
    final packs = <String, PurchasePack>{};
    for (final row in rows) {
      final document = jsonDecode(row['payload'] as String) as Map;
      if (document['reversed_at'] != null) continue;
      final supplier = document['supplier_name'] as String?;
      for (final line in document['items'] as List) {
        final item = line as Map;
        final product = item['product_uuid'] as String;
        final name = item['supplier_item_name'] as String?;
        if (supplier != null && name != null) {
          items.putIfAbsent(PurchaseMemory.key(supplier, name), () => product);
        }
        final size = item['pack_size']?.toString();
        if (size != null) {
          packs.putIfAbsent(product, () {
            return (name: item['pack_name'] as String?, size: size);
          });
        }
      }
    }
    return PurchaseMemory(items: items, packs: packs);
  }

  Future<List<PurchaseDocument>> pendingPurchaseDocuments() async {
    final db = await database;
    final shop = await _activeShopId(db);
    final rows = await db.query(
      'purchase_documents',
      where: "shop_id = ? AND sync_state IN ('pending','error')",
      whereArgs: [shop],
      orderBy: 'created_at, uuid',
    );
    return [for (final row in rows) _purchaseFromRow(row)];
  }

  Future<bool> purchaseStockUploaded(PurchaseDocument receipt) async {
    final db = await database;
    final shop = await _activeShopId(db);
    for (final item in receipt.items) {
      final rows = await db.query(
        'stock_movements',
        columns: ['sync_dirty'],
        where: 'shop_id = ? AND uuid = ? AND deleted_at IS NULL',
        whereArgs: [shop, item['movement_uuid']],
      );
      if (rows.length != 1 || rows.single['sync_dirty'] != 0) return false;
    }
    return true;
  }

  Future<void> setPurchaseSyncError(String uuid, String error) async {
    final db = await database;
    await db.update(
      'purchase_documents',
      {'sync_state': 'error', 'last_error': error},
      where: 'uuid = ? AND shop_id = ?',
      whereArgs: [uuid, await _activeShopId(db)],
    );
  }

  Future<void> keepPendingPurchasesLocal() async {
    final db = await database;
    await db.update(
      'supplier_payment_queue',
      {'sync_state': 'local'},
      where: "shop_id = ? AND sync_state IN ('pending','error')",
      whereArgs: [await _activeShopId(db)],
    );
    await db.update(
      'purchase_documents',
      {'sync_state': 'local', 'last_error': null},
      where: "shop_id = ? AND sync_state IN ('pending','error')",
      whereArgs: [await _activeShopId(db)],
    );
  }

  Future<SyncConflict?> importPurchaseDocument(
    Map<String, dynamic> json, {
    required String shopId,
  }) async {
    final receipt = PurchaseDocument.fromJson(json);
    final db = await database;
    final shop = await _activeShopId(db);
    if (shop != shopId) {
      throw StateError('The active shop changed during purchase sync.');
    }
    return db.transaction((txn) async {
      final rows = await txn.query(
        'purchase_documents',
        where: 'uuid = ?',
        whereArgs: [receipt.uuid],
      );
      if (rows.isNotEmpty) {
        if (rows.single['shop_id'] != shop ||
            (rows.single['sync_state'] != 'synced' &&
                !_purchaseFromRow(rows.single).sameBusinessContent(receipt))) {
          const message =
              'Cloud purchase differs from the local receipt. Stock is preserved; review purchase history.';
          await txn.update(
            'purchase_documents',
            {'sync_state': 'error', 'last_error': message},
            where: 'uuid = ? AND shop_id = ?',
            whereArgs: [receipt.uuid, shop],
          );
          return SyncConflict(
            table: 'purchase_documents',
            key: receipt.uuid,
            message: message,
          );
        }
      }
      await txn.insert('purchase_documents', {
        'uuid': receipt.uuid,
        'shop_id': shop,
        'payload': jsonEncode(receipt.toJson()),
        'origin': receipt.origin,
        'sync_state': 'synced',
        'last_error': null,
        'created_at': receipt.createdAt,
        'purchase_date': receipt.date,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return null;
    });
  }
}

/// Supplier bill numbers start again each financial year (April to March).
int _financialYear(DateTime date) => date.year - (date.month <= 3 ? 1 : 0);

String _duplicateInvoice(PurchaseDocument existing) =>
    'Bill ${existing.invoiceNumber} from this supplier is already recorded, '
    'dated ${existing.date}. Check Purchases before adding it again.';

/// The purchase already recorded for this supplier's bill number, if any.
Future<PurchaseDocument?> _findPurchaseInvoice(
  DatabaseExecutor executor, {
  required String shop,
  required String? supplierUuid,
  required String? supplierName,
  required String invoiceNumber,
  required DateTime date,
}) async {
  String same(String? value) => value?.trim().toLowerCase() ?? '';
  final year = _financialYear(date);
  final rows = await executor.query(
    'purchase_documents',
    columns: ['payload'],
    where:
        'shop_id = ? AND deleted_at IS NULL '
        'AND purchase_date BETWEEN ? AND ?',
    whereArgs: [shop, '$year-04-01', '${year + 1}-03-31'],
  );
  for (final row in rows) {
    final document = PurchaseDocument.fromJson(
      Map<String, dynamic>.from(jsonDecode(row['payload'] as String) as Map),
    );
    if (document.isReversed ||
        same(document.invoiceNumber) != same(invoiceNumber)) {
      continue;
    }
    if ((supplierUuid != null && document.supplierUuid == supplierUuid) ||
        same(document.supplier) == same(supplierName)) {
      return document;
    }
  }
  return null;
}

Future<void> _captureNativePurchase(
  DatabaseExecutor txn,
  String receiptUuid,
  DateTime date, {
  List<({PurchaseLineBill? bill, bool costIncludesTax})> billed = const [],
  PurchaseComposerDraft? draft,
}) async {
  final shop = await _activeShopId(txn);
  final rows = await txn.rawQuery(
    '''
    SELECT m.*, p.name AS product_name, u.name AS unit_name, s.name AS supplier_name
    FROM stock_movements m JOIN products p ON p.uuid = m.product_uuid
    LEFT JOIN units u ON u.id = p.unit_id LEFT JOIN parties s ON s.uuid = m.supplier_uuid
    WHERE m.shop_id = ? AND m.source_document_type = 'native_purchase'
      AND m.source_document_uuid = ? ORDER BY m.id
  ''',
    [shop, receiptUuid],
  );
  if (rows.isEmpty) throw StateError('A purchase must receive stock.');
  final suppliers = rows.map((row) => row['supplier_uuid']).toSet();
  if (suppliers.length != 1) throw StateError('Use one supplier per purchase.');
  var subtotal = BigInt.zero;
  final items = <Map<String, dynamic>>[];
  if (draft != null && billed.length != rows.length) {
    throw StateError('The purchase lines do not match the stock received.');
  }
  for (final (index, row) in rows.indexed) {
    final quantity = purchaseDecimal(row['quantity_delta'] as num);
    final cost = purchaseDecimal(row['unit_cost'] as num);
    final amount = purchaseLineCents(quantity, cost);
    subtotal += amount;
    items.add({
      'uuid': _newUuid(),
      'movement_uuid': row['uuid'],
      'product_uuid': row['product_uuid'],
      'product_name': purchaseText(row['product_name'], 200),
      'unit_name': purchaseText(row['unit_name'], 30),
      'quantity': quantity,
      'unit_cost': cost,
      'amount': purchaseCentsText(amount),
      'batch_no': row['batch_no'],
      'expiry_date': row['expiry_date'],
      'line_number': items.length + 1,
      if (draft != null)
        ...?billed[index].bill?.documentFields(
          costIncludesTax: billed[index].costIncludesTax,
        ),
    });
  }
  final now = _nowIso();
  final details = draft?.details ?? const PurchaseBillDetails();
  final totals = draft?.totals;
  // Unlike the bill, the receipt holds only lines that brought stock.
  if (totals != null && totals.subtotal != subtotal) {
    throw StateError(
      'Remove items without a quantity before saving this purchase.',
    );
  }
  final payload = {
    'uuid': receiptUuid,
    'purchase_date': _dateOnly(date),
    'created_at': now,
    'origin': 'android',
    'subtotal': purchaseCentsText(subtotal),
    'payment_status': 'not_recorded',
    'supplier_uuid': rows.first['supplier_uuid'],
    'supplier_name': purchaseText(rows.first['supplier_name'], 120),
    'invoice_number': purchaseText(details.invoiceNumber, 100),
    'notes': purchaseText(details.notes, 500),
    if (totals != null) ..._billFields(details, totals),
    'items': items,
  };
  await txn.insert('purchase_documents', {
    'uuid': receiptUuid,
    'shop_id': shop,
    'payload': jsonEncode(payload),
    'origin': 'android',
    'sync_state': 'pending',
    'created_at': now,
    'purchase_date': _dateOnly(date),
  });
}

/// The rest of the bill. A field the bill does not have is left out, so a plain
/// purchase is sent exactly as earlier app versions sent it.
Map<String, dynamic> _billFields(
  PurchaseBillDetails details,
  PurchaseBillTotals totals,
) {
  final recorded = details.payment != PurchaseBillDetails.notRecorded;
  final paid = switch (details.payment) {
    PurchaseBillDetails.paid => totals.total,
    PurchaseBillDetails.partial => purchasePaise(details.paidNow),
    _ => BigInt.zero,
  };
  return {
    if (totals.tax != BigInt.zero) 'tax_amount': purchaseCentsText(totals.tax),
    if (totals.charges != BigInt.zero)
      'charges_amount': purchaseCentsText(totals.charges),
    if (totals.discount != BigInt.zero)
      'discount_amount': purchaseCentsText(totals.discount),
    if (totals.roundOff != BigInt.zero)
      'round_off': purchaseCentsText(totals.roundOff),
    if (totals.printed != null)
      'printed_total': purchaseCentsText(totals.printed!),
    if (recorded || totals.total != totals.subtotal)
      'total': purchaseCentsText(totals.total),
    if (recorded) ...{
      'payment_status': paid == totals.total
          ? PurchaseBillDetails.paid
          : paid > BigInt.zero
          ? PurchaseBillDetails.partial
          : PurchaseBillDetails.unpaid,
      'paid_amount': purchaseCentsText(paid),
      'balance_due': purchaseCentsText(totals.total - paid),
      if (paid > BigInt.zero) 'paid_now': purchaseCentsText(paid),
      if (paid > BigInt.zero) 'payment_method': details.paymentMethod,
      if (details.dueDate != null && paid != totals.total)
        'due_date': _dateOnly(details.dueDate!),
    },
    if (details.fileKeys.isNotEmpty) 'file_keys': details.fileKeys,
  };
}
