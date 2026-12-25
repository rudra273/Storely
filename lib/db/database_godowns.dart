part of 'database_helper.dart';

/// Godowns and per-godown stock.
///
/// Stock stays a ledger: an item's stock in a godown is the sum of its stock
/// movements recorded there. Every movement stores its godown when it is
/// written (see [_resolveGodownUuid]), so changing the default godown later
/// never moves past stock. Godowns sync with the Storely API; movements
/// carry `godown_uuid`.
mixin DatabaseGodowns {
  Future<Database> get database;
  Future<void> _syncProductQuantityCache(
    DatabaseExecutor executor,
    int productId,
  );
  Future<void> _insertStockMovement(
    DatabaseExecutor executor, {
    required int productId,
    required String productUuid,
    required String movementType,
    required double quantityDelta,
    double? unitCost,
    String? godownUuid,
    String? sourceDocumentType,
    String? sourceDocumentUuid,
    String? notes,
    DateTime? createdAt,
  });

  /// The active shop's godowns, default first. Creates the default godown
  /// the first time a shop needs one.
  Future<List<Godown>> getGodowns() async {
    final db = await database;
    await _defaultGodownUuid(db);
    final rows = await db.query(
      'godowns',
      where: 'shop_id = ? AND deleted_at IS NULL',
      whereArgs: [await _activeShopId(db)],
      orderBy: 'is_default DESC, name ASC',
    );
    return rows.map(Godown.fromMap).toList();
  }

  Future<Godown> addGodown(String name) async {
    await _requireJob(ShopJob.items);
    final cleaned = _requireGodownName(name);
    final db = await database;
    final godown = await db.transaction((txn) async {
      await _defaultGodownUuid(txn);
      final shopId = await _activeShopId(txn);
      await _assertGodownNameFree(txn, shopId, cleaned);
      final now = _nowIso();
      final row = {
        'uuid': _newUuid(),
        'shop_id': shopId,
        'name': cleaned,
        'is_default': 0,
        'created_at': now,
        'updated_at': now,
      };
      final id = await txn.insert('godowns', row);
      return Godown.fromMap({...row, 'id': id});
    });
    notifyDatabaseChanged();
    return godown;
  }

  Future<void> renameGodown(String uuid, String name) async {
    await _requireJob(ShopJob.items);
    final cleaned = _requireGodownName(name);
    final db = await database;
    await db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      await _assertGodownNameFree(txn, shopId, cleaned, exceptUuid: uuid);
      await txn.update(
        'godowns',
        {'name': cleaned, 'updated_at': _nowIso()},
        where: 'uuid = ? AND shop_id = ? AND deleted_at IS NULL',
        whereArgs: [uuid, shopId],
      );
    });
    notifyDatabaseChanged();
  }

  /// Makes [uuid] the godown that sales, purchases and imports use.
  Future<void> setDefaultGodown(String uuid) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    await db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      final now = _nowIso();
      await txn.update(
        'godowns',
        {'is_default': 0, 'updated_at': now},
        where: 'shop_id = ? AND is_default = 1',
        whereArgs: [shopId],
      );
      final updated = await txn.update(
        'godowns',
        {'is_default': 1, 'updated_at': now},
        where: 'uuid = ? AND shop_id = ? AND deleted_at IS NULL',
        whereArgs: [uuid, shopId],
      );
      if (updated != 1) throw StateError('This godown no longer exists.');
    });
    notifyDatabaseChanged();
  }

  /// Removes an empty, non-default godown. Its history stays readable.
  Future<void> deleteGodown(String uuid) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    await db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      if (uuid == await _defaultGodownUuid(txn)) {
        throw StateError('Make another godown the default first.');
      }
      final stocked = await txn.rawQuery(
        '''
        SELECT 1 FROM stock_movements
        WHERE deleted_at IS NULL AND godown_uuid = ?
        GROUP BY product_id
        HAVING ABS(SUM(quantity_delta)) > ?
        LIMIT 1
        ''',
        [uuid, stockQuantityEpsilon],
      );
      if (stocked.isNotEmpty) {
        throw StateError('Move or reduce this godown\'s stock to zero first.');
      }
      await txn.update(
        'godowns',
        {'deleted_at': _nowIso(), 'updated_at': _nowIso()},
        where: 'uuid = ? AND shop_id = ?',
        whereArgs: [uuid, shopId],
      );
    });
    notifyDatabaseChanged();
  }

  /// [productId]'s stock in every godown (zero rows included), default first.
  /// Movements with no godown (written by another device or the web app)
  /// count towards the default godown.
  Future<List<GodownStock>> getGodownStock(int productId) async {
    final godowns = await getGodowns();
    final defaultUuid = godowns.firstWhere((g) => g.isDefault).uuid;
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT godown_uuid, SUM(quantity_delta) AS quantity
      FROM stock_movements
      WHERE deleted_at IS NULL AND product_id = ?
      GROUP BY godown_uuid
      ''',
      [productId],
    );
    final byGodown = <String, double>{};
    for (final row in rows) {
      final uuid = row['godown_uuid'] as String? ?? defaultUuid;
      byGodown[uuid] =
          (byGodown[uuid] ?? 0) + (row['quantity'] as num? ?? 0).toDouble();
    }
    return [
      for (final godown in godowns)
        GodownStock(godown: godown, quantity: byGodown[godown.uuid] ?? 0),
    ];
  }

  /// Moves [quantity] of [productId] from one godown to another. The item's
  /// total stock is unchanged; both legs share one transfer id.
  Future<void> transferStock(
    int productId, {
    required String fromGodownUuid,
    required String toGodownUuid,
    required double quantity,
    DateTime? date,
    String? note,
  }) async {
    await _requireJob(ShopJob.items);
    if (fromGodownUuid == toGodownUuid) {
      throw StateError('Pick two different godowns.');
    }
    if (quantity <= stockQuantityEpsilon) {
      throw StateError('Enter a quantity to move.');
    }
    final db = await database;
    await db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      final rows = await txn.query(
        'products',
        columns: ['uuid', 'purchase_price', 'item_type', 'track_stock'],
        where: 'id = ? AND shop_id = ? AND deleted_at IS NULL',
        whereArgs: [productId, shopId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Item no longer exists.');
      if (rows.single['item_type'] == ItemType.service ||
          rows.single['track_stock'] == 0) {
        throw StateError('This item does not track stock.');
      }
      final live = await txn.query(
        'godowns',
        columns: ['uuid'],
        where: 'shop_id = ? AND uuid IN (?, ?) AND deleted_at IS NULL',
        whereArgs: [shopId, fromGodownUuid, toGodownUuid],
      );
      if (live.length != 2) throw StateError('This godown no longer exists.');
      final productUuid = rows.single['uuid'] as String;
      final unitCost = (rows.single['purchase_price'] as num?)?.toDouble();
      final transferUuid = _newUuid();
      final trimmedNote = _normaliseName(note);
      for (final (godownUuid, delta) in [
        (fromGodownUuid, -quantity),
        (toGodownUuid, quantity),
      ]) {
        await _insertStockMovement(
          txn,
          productId: productId,
          productUuid: productUuid,
          movementType: StockMovementType.transfer,
          quantityDelta: delta,
          unitCost: unitCost,
          godownUuid: godownUuid,
          sourceDocumentType: StockMovementType.transfer,
          sourceDocumentUuid: transferUuid,
          notes: trimmedNote,
          createdAt: date,
        );
      }
      await _syncProductQuantityCache(txn, productId);
    });
    notifyDatabaseChanged();
  }

  /// The default godown's UUID, creating "Main godown" if the shop has none.
  ///
  /// Safe without a transaction: the default can never be deleted, so a
  /// shop has none only before its first godown, and the unique name index
  /// makes a racing second "Main godown" insert a no-op.
  Future<String> _defaultGodownUuid(DatabaseExecutor executor) async {
    final shopId = await _activeShopId(executor);
    Future<String?> find() async {
      final rows = await executor.query(
        'godowns',
        columns: ['uuid'],
        where: 'shop_id = ? AND is_default = 1 AND deleted_at IS NULL',
        whereArgs: [shopId],
        limit: 1,
      );
      return rows.isEmpty ? null : rows.single['uuid'] as String;
    }

    final existing = await find();
    if (existing != null) return existing;
    final now = _nowIso();
    await executor.insert('godowns', {
      'uuid': _newUuid(),
      'shop_id': shopId,
      'name': Godown.defaultName,
      'is_default': 1,
      'created_at': now,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    return (await find())!;
  }

  Future<void> _assertGodownNameFree(
    DatabaseExecutor executor,
    String shopId,
    String name, {
    String? exceptUuid,
  }) async {
    final rows = await executor.query(
      'godowns',
      columns: ['uuid'],
      where: 'shop_id = ? AND name = ? AND deleted_at IS NULL',
      whereArgs: [shopId, name],
    );
    if (rows.any((row) => row['uuid'] != exceptUuid)) {
      throw StateError('A godown named "$name" already exists.');
    }
  }

  static String _requireGodownName(String name) {
    final cleaned = _normaliseName(name);
    if (cleaned == null) throw StateError('Enter a godown name.');
    return cleaned;
  }
}
