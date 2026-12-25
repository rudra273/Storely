part of 'database_helper.dart';

/// Parties: the customers and suppliers a shop trades with, in one table.
mixin DatabaseParties {
  Future<Database> get database;
  Future<Map<String, dynamic>> _supplierAccounting(
    DatabaseExecutor db,
    String shop,
    String supplier,
  );

  Future<List<Party>> getParties({String? type}) async {
    final db = await database;
    final rows = await db.query(
      'parties',
      where:
          'shop_id = ? AND deleted_at IS NULL'
          '${type == null ? '' : ' AND party_type = ?'}',
      whereArgs: [await _activeShopId(db), ?type],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Party.fromMap).toList();
  }

  Future<Party?> getParty(int id) async {
    final db = await database;
    final rows = await db.query(
      'parties',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Party.fromMap(rows.single);
  }

  /// Unpaid amount on bills with no saved customer, such as walk-in sales.
  /// It is in no party's balance.
  Future<double> walkInDues() async {
    final db = await database;
    final shopId = await _activeShopId(db);
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(b.balance_due), 0) AS due
      FROM bills b
      LEFT JOIN parties p ON p.id = b.customer_id AND p.deleted_at IS NULL
      WHERE b.shop_id = ? AND b.deleted_at IS NULL AND p.id IS NULL
        AND b.document_type <> 'credit_note' AND b.balance_due > 0.005
      ''',
      [shopId],
    );
    return roundMoney((rows.single['due'] as num).toDouble());
  }

  /// Every live party with its balance and sales, sorted by name.
  Future<List<PartySummary>> getPartySummaries({
    String? type,
    String search = '',
    int? limit,
  }) async {
    final db = await database;
    final shopId = await _activeShopId(db);
    final query = search.trim();
    final digits = query.replaceAll(RegExp(r'[^0-9]'), '');
    // One query: each party with its live sales (credit notes count towards
    // dues, not sales).
    final rows = await db.rawQuery(
      '''
      SELECT p.*,
             COALESCE(SUM(b.balance_due), 0) AS due,
             COALESCE(SUM(CASE WHEN b.document_type = 'credit_note' THEN 0
                               ELSE b.total_amount END), 0) AS billed,
             COUNT(CASE WHEN b.document_type != 'credit_note' THEN 1 END)
               AS bills,
             MAX(b.created_at) AS last_at
      FROM parties p
      LEFT JOIN bills b ON b.customer_id = p.id AND b.deleted_at IS NULL
      WHERE p.shop_id = ? AND p.deleted_at IS NULL
        ${type == null ? '' : 'AND p.party_type = ?'}
        ${query.isEmpty ? '' : '''
          AND (instr(lower(p.name), lower(?)) > 0 OR
            (? <> '' AND instr(replace(replace(replace(p.phone, ' ', ''), '-', ''), '+', ''), ?) > 0))
        '''}
      GROUP BY p.id
      ORDER BY p.name COLLATE NOCASE ASC, p.id ASC
      ${limit == null ? '' : 'LIMIT ?'}
      ''',
      [
        shopId,
        ?type,
        if (query.isNotEmpty) ...[query, digits, digits],
        ?limit,
      ],
    );
    final seeSupplierDues = DatabaseHelper.instance.allows(ShopJob.purchases);
    return [
      for (final row in rows)
        if (Party.fromMap(row) case final party)
          PartySummary(
            party: party,
            balance: party.isSupplier
                ? party.openingBalance -
                      (seeSupplierDues
                          ? await _supplierDue(db, shopId, party.uuid)
                          : 0)
                : party.openingBalance + (row['due'] as num).toDouble(),
            totalBilled: (row['billed'] as num).toDouble(),
            billCount: (row['bills'] as num).toInt(),
            lastActivityAt: DateTime.tryParse(row['last_at']?.toString() ?? ''),
          ),
    ];
  }

  Future<PartySummary?> getPartySummary(int id) async {
    final party = await getParty(id);
    if (party == null) return null;
    final summaries = await getPartySummaries(type: party.type);
    return summaries.where((summary) => summary.party.id == id).firstOrNull;
  }

  /// Adds or updates [party]. Names are unique per party type.
  Future<Party> saveParty(Party party) async {
    await _requirePartyAccess(party.type);
    if (party.name.length < 2) {
      throw ArgumentError('Party name must have at least 2 characters');
    }
    final db = await database;
    final saved = await db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      final clash = await txn.query(
        'parties',
        columns: ['id'],
        where:
            'shop_id = ? AND party_type = ? AND name = ? COLLATE NOCASE '
            'AND deleted_at IS NULL${party.id == null ? '' : ' AND id != ?'}',
        whereArgs: [shopId, party.type, party.name, ?party.id],
        limit: 1,
      );
      if (clash.isNotEmpty) {
        throw ArgumentError(
          'A ${PartyType.label(party.type).toLowerCase()} named '
          '"${party.name}" already exists',
        );
      }
      if (party.id != null) {
        final current = await txn.query(
          'parties',
          columns: ['party_type'],
          where: 'id = ? AND shop_id = ?',
          whereArgs: [party.id, shopId],
          limit: 1,
        );
        // Bills and purchases stay linked to the party, so its type is fixed.
        if (current.isNotEmpty && current.single['party_type'] != party.type) {
          throw ArgumentError('A party\'s type cannot be changed');
        }
      }
      final now = DateTime.now().toUtc();
      final row = party
          .copyWith(
            uuid: party.uuid.isEmpty ? _newUuid() : party.uuid,
            shopId: shopId,
            updatedAt: now,
            createdAt: party.id == null ? now : party.createdAt,
          )
          .toMap();
      final id = row.remove('id') as int?;
      if (id == null) {
        return party.copyWith(
          id: await txn.insert('parties', row),
          uuid: row['uuid'] as String,
          shopId: shopId,
        );
      }
      await txn.update('parties', row, where: 'id = ?', whereArgs: [id]);
      return Party.fromMap({...row, 'id': id});
    });
    notifyDatabaseChanged();
    return saved;
  }

  /// Removes [id] from lists. Bills and purchases keep their snapshot of the
  /// party's name and details.
  Future<void> deleteParty(int id) async {
    final party = await getParty(id);
    if (party != null) await _requirePartyAccess(party.type);
    final db = await database;
    final now = _nowIso();
    await db.transaction((txn) async {
      await txn.update(
        'parties',
        {'deleted_at': now, 'updated_at': now},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      await txn.update(
        'party_item_prices',
        {'deleted_at': now, 'updated_at': now},
        where: 'party_id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
    });
    notifyDatabaseChanged();
  }

  Future<PartySettings> getPartySettings() async {
    final db = await database;
    return PartySettings.fromStoredValues({
      for (final key in PartySettings.storageKeys)
        key: await _getSetting(db, key),
    });
  }

  /// Saves the category list and custom fields. [renamedCategories] maps an
  /// old category name to its new one; parties in a category that is no
  /// longer listed lose it.
  Future<void> savePartySettings(
    PartySettings settings, {
    Map<String, String> renamedCategories = const {},
  }) async {
    await _requireAdminMutation();
    final names = <String>{};
    for (final name in settings.categories) {
      if (!names.add(name.toLowerCase())) {
        throw ArgumentError('Category "$name" is listed twice');
      }
    }
    final db = await database;
    await db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      final now = _nowIso();
      for (final entry in renamedCategories.entries) {
        await txn.update(
          'parties',
          {'category': entry.value, 'updated_at': now},
          where: 'shop_id = ? AND category = ? COLLATE NOCASE',
          whereArgs: [shopId, entry.key],
        );
      }
      final listed = settings.categories;
      await txn.update(
        'parties',
        {'category': null, 'updated_at': now},
        where:
            'shop_id = ? AND category IS NOT NULL'
            '${listed.isEmpty ? '' : ' AND category COLLATE NOCASE NOT IN (${List.filled(listed.length, '?').join(', ')})'}',
        whereArgs: [shopId, ...listed],
      );
      for (final entry in settings.toStoredValues().entries) {
        if (await _getSetting(txn, entry.key) != entry.value) {
          await _saveSetting(txn, entry.key, entry.value);
        }
      }
    });
    notifyDatabaseChanged();
  }

  /// [partyId]'s own item prices, by item name.
  Future<List<PartyItemPrice>> getPartyItemPrices(int partyId) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT pp.product_id, pp.price, p.name, p.selling_price
      FROM party_item_prices pp
      JOIN products p ON p.id = pp.product_id AND p.deleted_at IS NULL
      WHERE pp.party_id = ? AND pp.deleted_at IS NULL
      ORDER BY p.name COLLATE NOCASE ASC
      ''',
      [partyId],
    );
    return [
      for (final row in rows)
        PartyItemPrice(
          productId: row['product_id'] as int,
          productName: row['name'] as String,
          price: (row['price'] as num).toDouble(),
          regularPrice: (row['selling_price'] as num?)?.toDouble() ?? 0,
        ),
    ];
  }

  /// Sets [partyId]'s price for [productId]; null removes it (soft delete,
  /// so the removal syncs).
  Future<void> setPartyItemPrice(
    int partyId,
    int productId,
    double? price,
  ) async {
    await _requireAdminMutation();
    if (price != null && (!price.isFinite || price < 0)) {
      throw ArgumentError('Enter a valid price');
    }
    final db = await database;
    await db.transaction((txn) async {
      final now = _nowIso();
      final live = await txn.query(
        'party_item_prices',
        columns: ['id', 'price'],
        where: 'party_id = ? AND product_id = ? AND deleted_at IS NULL',
        whereArgs: [partyId, productId],
        limit: 1,
      );
      if (price == null) {
        if (live.isEmpty) return;
        await txn.update(
          'party_item_prices',
          {'deleted_at': now, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [live.single['id']],
        );
        return;
      }
      final rounded = roundMoney(price);
      if (live.isNotEmpty) {
        if ((live.single['price'] as num).toDouble() == rounded) return;
        await txn.update(
          'party_item_prices',
          {'price': rounded, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [live.single['id']],
        );
        return;
      }
      final party = await txn.query(
        'parties',
        columns: ['uuid', 'shop_id'],
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [partyId],
        limit: 1,
      );
      final product = await txn.query(
        'products',
        columns: ['uuid'],
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [productId],
        limit: 1,
      );
      if (party.isEmpty) throw StateError('This party no longer exists.');
      if (product.isEmpty) throw StateError('This item no longer exists.');
      await txn.insert('party_item_prices', {
        'uuid': _newUuid(),
        'shop_id': party.single['shop_id'],
        'party_id': partyId,
        'party_uuid': party.single['uuid'],
        'product_id': productId,
        'product_uuid': product.single['uuid'],
        'price': rounded,
        'created_at': now,
        'updated_at': now,
      });
    });
    notifyDatabaseChanged();
  }

  /// [partyId]'s prices keyed by product id, for pricing a cart.
  Future<Map<int, double>> getPartyPriceMap(int partyId) async {
    final db = await database;
    final rows = await db.query(
      'party_item_prices',
      columns: ['product_id', 'price'],
      where: 'party_id = ? AND deleted_at IS NULL',
      whereArgs: [partyId],
    );
    return {
      for (final row in rows)
        row['product_id'] as int: (row['price'] as num).toDouble(),
    };
  }

  /// [party]'s ledger, oldest first, with the balance after each line.
  Future<List<PartyStatementEntry>> getPartyStatement(Party party) async {
    final db = await database;
    final lines = <({DateTime date, String title, String? ref, double amount})>[
      if (party.openingBalance.abs() > 0.005)
        (
          date: party.createdAt,
          title: 'Opening balance',
          ref: null,
          amount: party.openingBalance,
        ),
      ...party.isSupplier
          ? await _supplierStatementLines(db, party)
          : await _customerStatementLines(db, party),
    ]..sort((a, b) => a.date.compareTo(b.date));
    var balance = 0.0;
    return [
      for (final line in lines)
        PartyStatementEntry(
          date: line.date,
          title: line.title,
          reference: line.ref,
          amount: line.amount,
          balanceAfter: balance = roundMoney(balance + line.amount),
        ),
    ];
  }

  Future<List<({DateTime date, String title, String? ref, double amount})>>
  _customerStatementLines(DatabaseExecutor db, Party party) async {
    final bills = await db.query(
      'bills',
      columns: [
        'uuid',
        'bill_number',
        'document_type',
        'total_amount',
        'created_at',
      ],
      where: 'customer_id = ? AND deleted_at IS NULL',
      whereArgs: [party.id],
    );
    final payments = bills.isEmpty
        ? const <Map<String, Object?>>[]
        : await db.query(
            'bill_payments',
            where:
                'deleted_at IS NULL AND bill_uuid IN '
                '(${List.filled(bills.length, '?').join(', ')})',
            whereArgs: [for (final bill in bills) bill['uuid']],
          );
    final numbers = {
      for (final bill in bills) bill['uuid']: bill['bill_number']?.toString(),
    };
    return [
      for (final bill in bills)
        (
          date: DateTime.parse(bill['created_at'].toString()),
          title: bill['document_type'] == 'credit_note'
              ? 'Credit note'
              : 'Sale',
          ref: bill['bill_number']?.toString(),
          amount: (bill['total_amount'] as num).toDouble(),
        ),
      for (final payment in payments)
        (
          date: DateTime.parse(payment['received_at'].toString()),
          title: (payment['amount'] as num) < 0
              ? 'Refund paid'
              : 'Payment received',
          ref: numbers[payment['bill_uuid']],
          amount: -(payment['amount'] as num).toDouble(),
        ),
    ];
  }

  Future<List<({DateTime date, String title, String? ref, double amount})>>
  _supplierStatementLines(DatabaseExecutor db, Party party) async {
    if (!DatabaseHelper.instance.allows(ShopJob.purchases)) return const [];
    final accounting = await _supplierAccounting(
      db,
      await _activeShopId(db),
      party.uuid,
    );
    double money(Object? value) =>
        double.tryParse(value?.toString() ?? '') ?? 0;
    DateTime day(Object? value) =>
        DateTime.tryParse(value?.toString() ?? '') ?? party.createdAt;
    return [
      for (final receipt in accounting['receipts'] as List<PurchaseDocument>)
        // A purchase with no payment terms yet owes nothing, as in the balance.
        if (!receipt.isReversed && !receipt.isNotRecorded) ...[
          (
            date: day(receipt.date),
            title: 'Purchase',
            ref: receipt.invoiceNumber,
            amount: -money(receipt.total ?? receipt.subtotal),
          ),
          for (final payment in receipt.payments)
            (
              date: day(payment['payment_date']),
              title: 'Payment made',
              ref: receipt.invoiceNumber,
              amount: money(payment['amount']),
            ),
          // Only the part taken off what is owed; a refund is money back.
          for (final entry in receipt.returns)
            (
              date: day(entry.returnDate),
              title: 'Purchase return',
              ref: entry.returnNumber,
              amount: money(entry.payableCredit),
            ),
        ],
    ];
  }

  /// What the shop still owes supplier [uuid] on purchases.
  Future<double> _supplierDue(
    DatabaseExecutor db,
    String shopId,
    String uuid,
  ) async {
    final accounting = await _supplierAccounting(db, shopId, uuid);
    return double.tryParse(accounting['projected_balance'].toString()) ?? 0;
  }
}

/// The live party of [type] named [name], created when missing.
Future<int> _ensureParty(
  DatabaseExecutor executor, {
  required String type,
  required String name,
}) async {
  final cleaned = Party.cleanText(name);
  if (cleaned == null) throw ArgumentError('Party name is required');
  final shopId = await _activeShopId(executor);
  final existing = await executor.query(
    'parties',
    columns: ['id'],
    where:
        'shop_id = ? AND party_type = ? AND name = ? COLLATE NOCASE '
        'AND deleted_at IS NULL',
    whereArgs: [shopId, type, cleaned],
    limit: 1,
  );
  if (existing.isNotEmpty) return existing.single['id'] as int;
  final now = _nowIso();
  return executor.insert('parties', {
    'uuid': _newUuid(),
    'shop_id': shopId,
    'party_type': type,
    'name': cleaned,
    'created_at': now,
    'updated_at': now,
  });
}

/// Suppliers belong to whoever buys; customers to the owner and admins.
Future<void> _requirePartyAccess(String type) => type == PartyType.supplier
    ? _requireJob(ShopJob.purchases)
    : _requireAdminMutation();
