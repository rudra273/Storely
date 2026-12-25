part of 'database_helper.dart';

const storelyCloudTables = [
  'app_settings',
  'bill_settings',
  'categories',
  'units',
  'suppliers',
  'customers',
  'products',
  'party_item_prices',
  'godowns',
  'invoice_series',
  'bills',
  'bill_items',
  'bill_payments',
  'stock_movements',
  'expenses',
  'audit_log',
  'held_bills',
  'user_preferences',
];

// Sync progress is kept per business (shop): switching businesses never
// mixes one shop's cursors, last-sync time or conflicts into another's.

/// Pull cursor of [table] for [shopId].
String pullCursorKey(String shopId, String table) =>
    'pull_cursor:$shopId:$table';

/// When [shopId] last finished a sync.
String lastSyncKey(String shopId) => 'last_successful_cloud_sync_at:$shopId';

/// Set when the cloud said [shopId] belongs to another account
/// (`shop_taken`): sync stops asking until the person acts.
String ownedElsewhereKey(String shopId) => 'shop_owned_elsewhere:$shopId';

/// Purchase-document feed position of [shopId].
String purchaseSequenceKey(String shopId) =>
    'purchase_document_sequence:$shopId';

String _conflictsKeyFor(String shopId) => 'sync_conflicts:$shopId';

String _preferenceCursorScopeKey(String shopId) =>
    'user_preferences_cursor_scope:$shopId';

/// Wire tables the Storely API still keeps apart. On this device both live
/// in `parties`, told apart by `party_type`; their rows keep the same UUIDs.
const partyWireTypes = {
  'customers': PartyType.customer,
  'suppliers': PartyType.supplier,
};

/// The local table that holds rows of the cloud [table].
String localSyncTable(String table) =>
    partyWireTypes.containsKey(table) ? 'parties' : table;

/// Local tables carrying sync state, one per synced cloud table.
final localSyncTrackedTables = {
  for (final table in ['shops', ...storelyCloudTables]) localSyncTable(table),
}.toList();

/// Restricts a `parties` query to the party type of [table], if any.
({String where, List<Object?> args}) _partyTypeFilter(String table) {
  final type = partyWireTypes[table];
  return type == null
      ? (where: '', args: const [])
      : (where: ' AND party_type = ?', args: [type]);
}

/// Billing records whose deletion (cancellation) is final: a stale copy from
/// another device can never bring them back. Mirrors the server rule in
/// the API database sticky-cancellation migration.
const _stickyDeleteTables = {
  'bills',
  'bill_items',
  'bill_payments',
  'stock_movements',
  'held_bills',
};

/// A row that could not be applied locally or uploaded. It is skipped (and
/// kept queued if it was an upload) instead of blocking the whole sync.
class SyncConflict {
  final String table;
  final String key;
  final String message;

  const SyncConflict({
    required this.table,
    required this.key,
    required this.message,
  });

  Map<String, String> toJson() => {
    'table': table,
    'key': key,
    'message': message,
  };

  factory SyncConflict.fromJson(Map<String, dynamic> json) => SyncConflict(
    table: json['table']?.toString() ?? '',
    key: json['key']?.toString() ?? '',
    message: json['message']?.toString() ?? '',
  );

  @override
  String toString() => '$table/$key: $message';
}

mixin DatabaseSync {
  Future<Database> get database;
  Future<void> _syncProductQuantityCache(
    DatabaseExecutor executor,
    int productId,
  );
  Future<void> _updateBillPaymentSummary(
    DatabaseExecutor executor,
    int billId,
    String billUuid,
  );

  static const _deviceIdKey = 'device_id';

  Future<void> bindCloudUserData(
    String userId, {
    bool bindPreferences = true,
  }) async {
    final db = await database;
    final shop = await _activeShopId(db);
    final device = await localDeviceId();
    await db.transaction((txn) async {
      final previousOwner = await _checkoutOwner(txn);
      final localCarts = await txn.query(
        'held_bills',
        where:
            'shop_id = ? AND origin_device_id = ? AND owner_user_id IS NULL AND deleted_at IS NULL',
        whereArgs: [shop, device],
      );
      if (previousOwner == null) {
        final other = await txn.rawQuery(
          "SELECT 1 FROM checkout_draft_state m JOIN held_bills h ON h.uuid = m.cart_uuid WHERE m.owner IS NULL AND m.device_id = ? AND m.shop_id <> ? AND h.deleted_at IS NULL LIMIT 1",
          [device, shop],
        );
        if (other.isNotEmpty) {
          throw StateError(
            'Recover local checkout drafts in their original shop before attaching this account.',
          );
        }
        for (final cart in localCarts) {
          final metadata = await txn.query(
            'checkout_draft_state',
            where: 'cart_uuid = ?',
            whereArgs: [cart['uuid']],
          );
          if (metadata.isEmpty) continue;
          final row = metadata.single;
          if (row['owner'] != null ||
              row['shop_id'] != shop ||
              row['device_id'] != device) {
            throw StateError(
              'Checkout ownership must be resolved before attaching this account.',
            );
          }
          final state =
              jsonDecode(row['payload'] as String) as Map<String, dynamic>;
          if (state['pending'] != null) {
            throw StateError(
              'Recover the pending local checkout before attaching a cloud account.',
            );
          }
          if (state['raw'] is Map) {
            state['raw'] = {
              ...Map<String, dynamic>.from(state['raw'] as Map),
              'settlement': null,
              'consent': false,
            };
          }
          await txn.update(
            'checkout_draft_state',
            {
              'owner': userId,
              'revision': (row['revision'] as int) + 1,
              'payload': jsonEncode(state),
            },
            where: 'cart_uuid = ?',
            whereArgs: [cart['uuid']],
          );
        }
        await txn.update(
          'held_bills',
          {'owner_user_id': userId, 'updated_at': _nowIso()},
          where:
              'shop_id = ? AND origin_device_id = ? AND owner_user_id IS NULL',
          whereArgs: [shop, device],
        );
        await txn.update(
          'biller_drafts',
          {'owner': userId},
          where: "shop_id = ? AND device_id = ? AND owner = ''",
          whereArgs: [shop, device],
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await txn.insert('cloud_sync_state', {
        'key': 'preference_owner',
        'value': userId,
        'updated_at': _nowIso(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    if (!bindPreferences) return;
    final pending = await db.query(
      'user_preferences',
      where: "shop_id = ? AND owner_user_id = 'local'",
      whereArgs: [shop],
    );
    for (final row in pending) {
      final key = row['key'] as String;
      await db.insert('user_preferences', {
        ...row,
        'id': null,
        'uuid': '$shop:$userId:$key',
        'owner_user_id': userId,
        'sync_dirty': 1,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await db.delete(
        'user_preferences',
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

  Future<void> savePortablePreferenceForScope(
    String key,
    String value, {
    required String shopId,
    required String userId,
    bool onlyIfMissing = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      if (await _activeShopId(txn) != shopId ||
          await _checkoutOwner(txn) != userId) {
        throw StateError('Preference shop or account changed before saving.');
      }
      final rows = await txn.query(
        'user_preferences',
        where: 'shop_id = ? AND owner_user_id = ? AND key = ?',
        whereArgs: [shopId, userId, key],
      );
      if (rows.isNotEmpty &&
          (onlyIfMissing ||
              (rows.single['value'] == value &&
                  rows.single['deleted_at'] == null))) {
        return;
      }
      final now = _nowIso();
      if (rows.isEmpty) {
        await txn.insert('user_preferences', {
          'uuid': '$shopId:$userId:$key',
          'shop_id': shopId,
          'owner_user_id': userId,
          'key': key,
          'value': value,
          'created_at': now,
          'updated_at': now,
        });
      } else {
        await txn.update(
          'user_preferences',
          {
            'value': value,
            'deleted_at': key == 'app_theme_preference'
                ? null
                : rows.single['deleted_at'],
            'updated_at': now,
          },
          where: 'id = ?',
          whereArgs: [rows.single['id']],
        );
      }
    });
    notifyDatabaseChanged();
  }

  Future<List<Map<String, Object?>>> portablePreferencesForScope({
    required String shopId,
    required String userId,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      if (await _activeShopId(txn) != shopId ||
          await _checkoutOwner(txn) != userId) {
        throw StateError(
          'Preference shop or account changed before restoring.',
        );
      }
      return txn.query(
        'user_preferences',
        where: 'shop_id = ? AND owner_user_id = ? AND deleted_at IS NULL',
        whereArgs: [shopId, userId],
      );
    });
  }

  Future<String> ensurePortablePreferenceCursorScope(String shopId) async {
    final db = await database;
    return db.transaction((txn) async {
      if (await _activeShopId(txn) != shopId) {
        throw StateError('Preference shop changed during sync.');
      }
      final scope = jsonEncode([shopId, await _checkoutOwner(txn)]);
      final rows = await txn.query(
        'cloud_sync_state',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: [_preferenceCursorScopeKey(shopId)],
      );
      if (rows.isEmpty || rows.single['value'] != scope) {
        await txn.delete(
          'cloud_sync_state',
          where: 'key = ?',
          whereArgs: [pullCursorKey(shopId, 'user_preferences')],
        );
        await txn.insert('cloud_sync_state', {
          'key': _preferenceCursorScopeKey(shopId),
          'value': scope,
          'updated_at': _nowIso(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      return scope;
    });
  }

  Future<void> savePortablePreferenceCursor(
    String expected,
    String timestamp, {
    bool Function()? isTransportCurrent,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      if (isTransportCurrent?.call() == false) {
        throw StateError('Account changed during preference sync.');
      }
      final shopId = await _activeShopId(txn);
      if (jsonEncode([shopId, await _checkoutOwner(txn)]) != expected) {
        throw StateError('Preference scope changed during sync.');
      }
      await txn.insert('cloud_sync_state', {
        'key': pullCursorKey(shopId, 'user_preferences'),
        'value': timestamp,
        'updated_at': _nowIso(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<void> assertPortablePreferenceCursorScope(String expected) async {
    final db = await database;
    await db.transaction((txn) async {
      if (jsonEncode([await _activeShopId(txn), await _checkoutOwner(txn)]) !=
          expected) {
        throw StateError('Preference scope changed during sync.');
      }
    });
  }

  /// Origin of this account database, including any pending billing commands.
  Future<String> localDeviceId() async {
    final existing = await getCloudSyncState(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = _newUuid();
    await setCloudSyncState(_deviceIdKey, id);
    return id;
  }

  Future<void> setDeviceCode(String shopId, String code) =>
      setCloudSyncState(_deviceCodeKey(shopId), code);

  /// Bills on this device with an item that uses one of [productUuids]
  /// (free plan: a bill is held back with the items it sells).
  Future<Set<String>> billUuidsUsingProducts(Set<String> productUuids) async {
    if (productUuids.isEmpty) return {};
    final db = await database;
    return db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      final ids = productUuids.toList();
      final bills = <String>{};
      for (var start = 0; start < ids.length; start += 500) {
        final part = ids.sublist(
          start,
          start + 500 < ids.length ? start + 500 : ids.length,
        );
        final rows = await txn.query(
          'bill_items',
          columns: ['DISTINCT bill_uuid'],
          where:
              'shop_id = ? AND bill_uuid IS NOT NULL AND product_uuid IN '
              '(${List.filled(part.length, '?').join(',')})',
          whereArgs: [shopId, ...part],
        );
        bills.addAll(rows.map((row) => row['bill_uuid'] as String));
      }
      return bills;
    });
  }

  /// Rows changed on this device and not yet uploaded, in cloud shape.
  Future<List<Map<String, dynamic>>> cloudDirtyRows(String table) async {
    return [await for (final page in cloudDirtyPages(table)) ...page];
  }

  /// Seek on the unfiltered SQLite rows. Held and reserved rows can fill
  /// an entire page, and acknowledged rows disappear between requests.
  Stream<List<Map<String, dynamic>>> cloudDirtyPages(
    String table, {
    int limit = 200,
    String? expectedShop,
  }) async* {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
    final db = await database;
    String? stamp;
    int? id;
    while (true) {
      final page = await db.transaction((txn) async {
        final shopId = await _activeShopId(txn);
        final party = _partyTypeFilter(table);
        if (expectedShop != null && shopId != expectedShop) {
          throw StateError('Shop changed during upload.');
        }
        final scope = table == 'shops'
            ? 'uuid = ?'
            : 'shop_id = ?${party.where}';
        final rows = await txn.query(
          localSyncTable(table),
          columns: ['rowid AS _page_id', '*'],
          where:
              'sync_dirty = 1 AND $scope'
              "${stamp == null ? '' : " AND (coalesce(updated_at,''),rowid) > (?,?)"}",
          whereArgs: [
            shopId,
            ...party.args,
            if (stamp != null) ...[stamp, id],
          ],
          orderBy: "coalesce(updated_at,'') ASC, rowid ASC",
          limit: limit,
        );
        if (rows.isNotEmpty) {
          stamp = rows.last['updated_at']?.toString() ?? '';
          id = rows.last['_page_id'] as int;
        }
        final reserved = await _reservedSaleRows(txn, table, shopId);
        final owner = await _checkoutOwner(txn);
        return (
          more: rows.length == limit,
          records: <Map<String, dynamic>>[
            for (final row in rows)
              if (!reserved.contains(table, row) &&
                  ((table != 'held_bills' && table != 'user_preferences') ||
                      (row['owner_user_id'] != null &&
                          (owner == null || row['owner_user_id'] == owner))))
                await _toCloudMap(txn, table, Map.of(row)..remove('_page_id')),
          ],
        );
      });
      if (page.records.isNotEmpty) yield page.records;
      if (!page.more) return;
    }
  }

  String _versionKey(String shop, String table, String uuid) =>
      jsonEncode(['edit_version', shop, table, uuid]);

  Future<Map<String, String?>> editVersions(
    String shop,
    String table,
    List<Map<String, dynamic>> rows,
  ) async {
    final db = await database;
    final ids = {
      for (final row in rows)
        _versionKey(shop, table, row['uuid'] as String): row['uuid'] as String,
    };
    final stored = await db.query(
      'cloud_sync_state',
      columns: ['key', 'value'],
      where: 'key IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids.keys.toList(),
    );
    return {
      for (final id in ids.values) id: null,
      for (final row in stored) ids[row['key']]!: row['value'] as String,
    };
  }

  Future<void> _saveEditVersion(
    DatabaseExecutor txn,
    String shop,
    String table,
    String uuid,
    String stamp,
  ) async {
    await txn.insert('cloud_sync_state', {
      'key': _versionKey(shop, table, uuid),
      'value': stamp,
      'updated_at': _nowIso(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Marks uploaded rows as in sync — unless they were edited again while
  /// the upload was in flight (updated_at moved on), which keeps them queued.
  Future<void> markCloudRowsClean(
    String table,
    List<Map<String, dynamic>> uploaded, {
    Map<String, String>? versions,
  }) async {
    if (uploaded.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final row in uploaded) {
        final version = versions?[row['uuid']];
        if (version != null) {
          // An edit made in flight now builds on the acknowledged version.
          await _saveEditVersion(
            txn,
            row['shop_id'] as String,
            table,
            row['uuid'] as String,
            version,
          );
        }
        if (table == 'app_settings') {
          await txn.update(
            table,
            {'sync_dirty': 0},
            where: 'shop_id = ? AND key = ? AND updated_at = ?',
            whereArgs: [row['shop_id'], row['key'], row['updated_at']],
          );
        } else {
          await txn.update(
            localSyncTable(table),
            {'sync_dirty': 0},
            where: 'uuid = ? AND updated_at = ?',
            whereArgs: [row['uuid'], row['updated_at']],
          );
        }
      }
    });
  }

  /// Stops uploading one row (see `CloudSyncEngine.useCloudCopy`).
  Future<void> markRowSynced(String table, String key) async {
    if (!['shops', ...storelyCloudTables].contains(table)) return;
    final db = await database;
    final shopId = await _activeShopId(db);
    await db.update(
      localSyncTable(table),
      // Older than any real edit, so the cloud's copy wins when pulled.
      {'sync_dirty': 0, 'updated_at': DatabaseHelper._placeholderTimestamp},
      where: table == 'app_settings'
          ? 'shop_id = ? AND key = ?'
          : table == 'shops'
          ? 'uuid = ? AND uuid = ?'
          : 'shop_id = ? AND uuid = ?',
      whereArgs: [shopId, key],
    );
  }

  /// "Start fresh" first sync: existing local rows are not uploaded.
  Future<void> markAllCloudRowsClean() async {
    final db = await database;
    final owner = await getCloudSyncState('preference_owner') ?? 'local';
    await db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      for (final table in localSyncTrackedTables) {
        final private = table == 'held_bills' || table == 'user_preferences';
        final scope = table == 'shops' ? 'uuid = ?' : 'shop_id = ?';
        await txn.update(
          table,
          {'sync_dirty': 0},
          where: private
              ? '$scope AND (owner_user_id IS NULL OR owner_user_id = ? OR owner_user_id = ?)'
              : scope,
          whereArgs: private ? [shopId, owner, 'local'] : [shopId],
        );
      }
    });
  }

  /// Rows changed on this device and not uploaded yet, per table.
  Future<Map<String, int>> pendingSyncCounts() async {
    final db = await database;
    final counts = <String, int>{};
    final owner = await getCloudSyncState('preference_owner') ?? 'local';
    final shopId = await _activeShopId(db);
    for (final table in ['shops', ...storelyCloudTables]) {
      final private = table == 'held_bills' || table == 'user_preferences';
      final party = _partyTypeFilter(table);
      final rows = await db.rawQuery(
        'SELECT COUNT(*) AS n FROM ${localSyncTable(table)} '
        'WHERE ${table == 'shops' ? 'uuid' : 'shop_id'} = ? '
        'AND sync_dirty = 1${party.where}'
        '${private ? " AND (owner_user_id IS NULL OR owner_user_id = ? OR owner_user_id = ?)" : ""}',
        [
          shopId,
          ...party.args,
          if (private) ...[owner, 'local'],
        ],
      );
      final n = (rows.first['n'] as num).toInt();
      if (n > 0) counts[table] = n;
    }
    if (DatabaseHelper.instance.allows(ShopJob.purchases)) {
      final rows = await db.rawQuery(
        "SELECT COUNT(*) AS n FROM purchase_documents WHERE shop_id = ? AND sync_state IN ('pending','error')",
        [shopId],
      );
      final n = (rows.single['n'] as num).toInt();
      if (n > 0) counts['purchase_documents'] = n;
      final payments = await db.rawQuery(
        "SELECT COUNT(*) AS n FROM supplier_payment_queue WHERE shop_id = ? AND sync_state IN ('pending','error')",
        [shopId],
      );
      final paymentCount = (payments.single['n'] as num).toInt();
      if (paymentCount > 0) counts['supplier_payment_queue'] = paymentCount;
    }
    return counts;
  }

  /// Items and bills (not deleted) of the open business.
  Future<({int products, int bills})> activeShopCounts() async {
    final db = await database;
    final shopId = await _activeShopId(db);
    Future<int> count(String table) async {
      final rows = await db.rawQuery(
        'SELECT COUNT(*) AS n FROM $table '
        'WHERE shop_id = ? AND deleted_at IS NULL',
        [shopId],
      );
      return (rows.first['n'] as num).toInt();
    }

    return (products: await count('products'), bills: await count('bills'));
  }

  /// Records not in the cloud yet, per business on this phone, free-plan
  /// held-back rows included. Used before signing out, switching account or
  /// removing this account's data.
  Future<Map<String, int>> unsyncedCountsByShop() async {
    final db = await database;
    final counts = <String, int>{};
    void add(Object? shop, Object? n) {
      final count = (n as num?)?.toInt() ?? 0;
      if (shop == null || count == 0) return;
      counts.update(shop.toString(), (v) => v + count, ifAbsent: () => count);
    }

    for (final table in ['shops', ...storelyCloudTables]) {
      final key = table == 'shops' ? 'uuid' : 'shop_id';
      final party = _partyTypeFilter(table);
      final rows = await db.rawQuery(
        'SELECT $key AS shop, COUNT(*) AS n FROM ${localSyncTable(table)} '
        'WHERE sync_dirty = 1${party.where} GROUP BY $key',
        party.args,
      );
      for (final row in rows) {
        add(row['shop'], row['n']);
      }
    }
    for (final table in const [
      'purchase_documents',
      'supplier_payment_queue',
    ]) {
      final rows = await db.rawQuery(
        "SELECT shop_id AS shop, COUNT(*) AS n FROM $table "
        "WHERE sync_state IN ('pending','error') GROUP BY shop_id",
      );
      for (final row in rows) {
        add(row['shop'], row['n']);
      }
    }
    return counts;
  }

  /// Bills (and credit notes) not uploaded yet.
  Future<Set<String>> unsyncedBillUuids() async {
    final db = await database;
    final rows = await db.query(
      'bills',
      columns: ['uuid'],
      where: 'shop_id = ? AND sync_dirty = 1',
      whereArgs: [await _activeShopId(db)],
    );
    return {for (final r in rows) r['uuid'] as String};
  }

  /// Conflicts of [shopId] (default: the active shop).
  Future<void> saveSyncConflicts(
    List<SyncConflict> conflicts, {
    String? shopId,
  }) async {
    shopId ??= await _activeShopId(await database);
    await setCloudSyncState(
      _conflictsKeyFor(shopId),
      conflicts.isEmpty
          ? null
          : jsonEncode([for (final c in conflicts) c.toJson()]),
    );
  }

  Future<List<SyncConflict>> getSyncConflicts({String? shopId}) async {
    shopId ??= await _activeShopId(await database);
    final raw = await getCloudSyncState(_conflictsKeyFor(shopId));
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw) as List;
    return [
      for (final item in decoded)
        SyncConflict.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<String?> getCloudSyncState(String key) async {
    final db = await database;
    final rows = await db.query(
      'cloud_sync_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['value'] as String?;
  }

  Future<void> setCloudSyncState(String key, String? value) async {
    final db = await database;
    await db.insert('cloud_sync_state', {
      'key': key,
      'value': value,
      'updated_at': _nowIso(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Removes a single cloud-sync-state key (e.g. the last-sync watermark). Only
  /// touches the one key — migration markers in this table are left intact.
  /// Forgets every "belongs to another account" mark: the shop's owner has
  /// just opened this data.
  Future<void> clearOwnedElsewhereMarks() async {
    final db = await database;
    await db.delete(
      'cloud_sync_state',
      where: 'key LIKE ?',
      whereArgs: ['${ownedElsewhereKey('')}%'],
    );
  }

  Future<void> clearCloudSyncState(String key) async {
    final db = await database;
    await db.delete('cloud_sync_state', where: 'key = ?', whereArgs: [key]);
  }

  Future<List<Map<String, dynamic>>> cloudExportRows(
    String table, {
    String? updatedAfter,
  }) async {
    final db = await database;
    final shopId = await _activeShopId(db);
    final whereParts = <String>[];
    final whereArgs = <Object?>[];
    if (table == 'shops') {
      whereParts.add('uuid = ?');
      whereArgs.add(shopId);
    } else if (table != 'profiles' && table != 'cloud_sync_state') {
      whereParts.add('shop_id = ?');
      whereArgs.add(shopId);
    }
    if (partyWireTypes[table] case final type?) {
      whereParts.add('party_type = ?');
      whereArgs.add(type);
    }
    if (updatedAfter != null) {
      whereParts.add('updated_at > ?');
      whereArgs.add(updatedAfter);
    }
    final rows = await db.query(
      localSyncTable(table),
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'updated_at ASC',
    );
    final mapped = <Map<String, dynamic>>[];
    for (final row in rows) {
      mapped.add(await _toCloudMap(db, table, row));
    }
    return mapped;
  }

  Future<bool> hasLocalBusinessDataForCloud() async {
    final db = await database;
    final shopId = await _activeShopId(db);
    for (final table in [
      'categories',
      'parties',
      'products',
      'bills',
      'bill_items',
      'bill_payments',
      'stock_movements',
      'expenses',
      'held_bills',
      'purchase_documents',
    ]) {
      final rows = await db.query(
        table,
        columns: ['rowid'],
        where: 'shop_id = ? AND deleted_at IS NULL',
        whereArgs: [shopId],
        limit: 1,
      );
      if (rows.isNotEmpty) return true;
    }
    // Older Android SQLite builds do not consistently include JSON functions.
    final drafts = await db.query(
      'purchase_drafts',
      columns: ['payload'],
      where: "shop_id = ? AND status = 'editing'",
      whereArgs: [shopId],
      limit: 1,
    );
    if (drafts.isEmpty) return false;
    try {
      return ((jsonDecode(drafts.single['payload'] as String) as Map)['lines']
              as List)
          .isNotEmpty;
    } catch (_) {
      return true; // Preserve an unreadable draft for backup/recovery.
    }
  }

  /// Applies pulled cloud rows. A row that cannot be applied (e.g. a unique
  /// clash with a different local record) is reported as a conflict and
  /// skipped; it never aborts the rest of the page.
  Future<List<SyncConflict>> cloudImportRows(
    String table,
    List<Map<String, dynamic>> rows, {
    void Function()? onReservedSale,
    bool versioned = false,
    bool discardLocal = false,
  }) async {
    if (rows.isEmpty) return const [];
    final conflicts = <SyncConflict>[];
    final privateOwner = (table == 'held_bills' || table == 'user_preferences')
        ? await getCloudSyncState('preference_owner')
        : null;
    final db = await database;
    await db.transaction((txn) async {
      final activeShopId = await _activeShopId(txn);
      final reserved = await _reservedSaleRows(txn, table, activeShopId);
      final touchedBillUuids = <String>{};
      final touchedProducts = <int>{};
      // The server may carry columns this app version no longer has.
      final localTable = localSyncTable(table);
      final localColumns = {
        for (final info in await txn.rawQuery('PRAGMA table_info($localTable)'))
          info['name'] as String,
      };
      for (final row in rows) {
        if (reserved.contains(table, row)) {
          onReservedSale?.call();
          continue;
        }
        final key = table == 'app_settings'
            ? row['key']?.toString() ?? ''
            : row['uuid']?.toString() ?? '';
        try {
          final localMap = await _fromCloudMap(txn, table, row);
          if (localMap == null) {
            throw StateError(
              'Missing related record. Sync will retry after its parent arrives.',
            );
          }
          localMap.removeWhere((column, _) => !localColumns.contains(column));
          // Defense-in-depth tenant isolation: never write a row that belongs
          // to a different shop into the local database. The pull query
          // already filters by shop_id, but a server-side RLS gap or a shared
          // cloud project must not be able to leak another shop's data onto
          // this device (and from there back up on the next push).
          if (!_belongsToActiveShop(table, localMap, activeShopId)) continue;
          if ((table == 'held_bills' || table == 'user_preferences') &&
              (privateOwner == null ||
                  localMap['owner_user_id'] != privateOwner)) {
            continue;
          }
          if (table == 'app_settings') {
            await _upsertAppSetting(txn, localMap);
            continue;
          }
          if (key.isEmpty) continue;
          if (table == 'stock_movements') {
            final previous = await txn.query(
              'stock_movements',
              columns: ['product_id'],
              where: 'uuid = ? AND shop_id = ?',
              whereArgs: [key, activeShopId],
            );
            if (previous.isNotEmpty && previous.single['product_id'] != null) {
              touchedProducts.add(previous.single['product_id'] as int);
            }
            touchedProducts.add(localMap['product_id'] as int);
          }
          if (versioned) {
            final stamp = row['server_updated_at'];
            if (stamp is! String || DateTime.tryParse(stamp) == null) {
              throw const FormatException('Missing record version');
            }
            final local = await txn.query(
              localTable,
              columns: ['sync_dirty'],
              where: 'shop_id=? AND uuid=?',
              whereArgs: [activeShopId, key],
            );
            // Keep both the pending edit and its original base. The server
            // performs the comparison even if a newer row arrived on pull.
            if (!discardLocal &&
                local.isNotEmpty &&
                local.single['sync_dirty'] == 1) {
              continue;
            }
            await _upsertUuidRow(
              txn,
              localTable,
              key,
              localMap,
              authoritative: true,
            );
            await _saveEditVersion(txn, activeShopId, table, key, stamp);
          } else {
            await _upsertUuidRow(txn, localTable, key, localMap);
          }
          if (table == 'products') {
            final id = await _idForUuid(txn, 'products', key);
            if (id != null) touchedProducts.add(id);
          }
          if (table == 'bills') touchedBillUuids.add(key);
          if (table == 'bill_payments') {
            final billUuid = row['bill_uuid']?.toString();
            if (billUuid != null) touchedBillUuids.add(billUuid);
          }
        } on DatabaseException catch (error) {
          conflicts.add(
            SyncConflict(table: table, key: key, message: '$error'),
          );
        } on FormatException catch (error) {
          conflicts.add(
            SyncConflict(table: table, key: key, message: error.message),
          );
        } on StateError catch (error) {
          conflicts.add(
            SyncConflict(table: table, key: key, message: error.message),
          );
        }
      }
      // Derived data is recomputed locally, never taken from another device.
      for (final id in touchedProducts) {
        await _syncProductQuantityCache(txn, id);
      }
      for (final billUuid in touchedBillUuids) {
        final bill = await txn.query(
          'bills',
          columns: ['id'],
          where: 'uuid = ?',
          whereArgs: [billUuid],
          limit: 1,
        );
        if (bill.isNotEmpty) {
          await _updateBillPaymentSummary(
            txn,
            bill.single['id'] as int,
            billUuid,
          );
        }
      }
    });
    return conflicts;
  }

  /// True when [map] either has no tenant column or its `shop_id` matches the
  /// active shop. Rows for any other shop are rejected outright.
  bool _belongsToActiveShop(
    String table,
    Map<String, dynamic> map,
    String activeShopId,
  ) {
    if (!map.containsKey('shop_id')) return true;
    final rowShopId = map['shop_id']?.toString();
    if (rowShopId == null || rowShopId.isEmpty) return false;
    return rowShopId == activeShopId;
  }

  Future<Map<String, dynamic>> _toCloudMap(
    DatabaseExecutor executor,
    String table,
    Map<String, dynamic> row,
  ) async {
    final map = Map<String, dynamic>.from(row)
      ..remove('id')
      ..remove('sync_dirty');
    switch (table) {
      case 'held_bills':
        final items = <Map<String, dynamic>>[];
        for (final value in jsonDecode(row['items_json'] as String) as List) {
          final item = Map<String, dynamic>.from(value as Map);
          item['product_uuid'] ??= await _uuidForId(
            executor,
            'products',
            item['product_id'] as int?,
          );
          item.remove('id');
          item.remove('product_id');
          item.remove('bill_id');
          items.add(item);
        }
        map['items_json'] = jsonEncode(items);
        break;
      case 'products':
        map
          ..remove('category_id')
          ..remove('supplier_id')
          ..remove('unit_id')
          ..['category_uuid'] = await _uuidForId(
            executor,
            'categories',
            row['category_id'] as int?,
          )
          ..['supplier_uuid'] = await _uuidForId(
            executor,
            'parties',
            row['supplier_id'] as int?,
          )
          ..['unit_uuid'] = await _uuidForId(
            executor,
            'units',
            row['unit_id'] as int?,
          );
        break;
      case 'bill_settings':
        // Strip retired columns that may remain in pre-upgrade SQLite files.
        map
          ..remove('round_off_total')
          ..remove('round_off_mode')
          ..remove('round_off_increment');
        break;
      case 'bills':
        map
          ..remove('customer_id')
          ..remove('round_off_amount')
          ..remove('round_off_mode')
          ..remove('round_off_increment')
          ..['customer_uuid'] =
              await _uuidForId(
                executor,
                'parties',
                row['customer_id'] as int?,
              ) ??
              row['customer_uuid'];
        break;
      case 'bill_items':
        map
          ..remove('bill_id')
          ..remove('product_id');
        break;
      case 'stock_movements':
        map
          ..remove('product_id')
          ..remove('supplier_id')
          ..remove('source_document_id')
          ..['supplier_uuid'] =
              map['supplier_uuid'] ??
              await _uuidForId(executor, 'parties', row['supplier_id'] as int?);
        break;
      case 'party_item_prices':
        // The row's ids are the truth: a party can adopt a cloud UUID after
        // its price was saved (see [_mergeMatchingRow]).
        map
          ..remove('party_id')
          ..remove('product_id')
          ..['party_uuid'] =
              await _uuidForId(executor, 'parties', row['party_id'] as int?) ??
              row['party_uuid']
          ..['product_uuid'] =
              await _uuidForId(
                executor,
                'products',
                row['product_id'] as int?,
              ) ??
              row['product_uuid'];
        break;
      case 'customers':
      case 'suppliers':
        map
          ..remove('party_type')
          ..['address'] = map.remove('billing_address');
        break;
    }
    return map;
  }

  Future<Map<String, dynamic>?> _fromCloudMap(
    DatabaseExecutor executor,
    String table,
    Map<String, dynamic> row,
  ) async {
    final map = Map<String, dynamic>.from(row)
      ..remove('id')
      ..remove('server_updated_at')
      ..['sync_dirty'] = DatabaseSchema.syncDirtyFromCloud;
    switch (table) {
      case 'held_bills':
        final items = <Map<String, dynamic>>[];
        for (final value in jsonDecode(row['items_json'] as String) as List) {
          final item = Map<String, dynamic>.from(value as Map);
          item['product_id'] = await _idForUuid(
            executor,
            'products',
            item['product_uuid']?.toString(),
          );
          items.add(item);
        }
        map['items_json'] = jsonEncode(items);
        break;
      case 'products':
        map
          // Stock is rebuilt from the synced ledger, never copied.
          ..remove('quantity_cache')
          ..remove('category_uuid')
          ..remove('supplier_uuid')
          ..remove('unit_uuid')
          ..['category_id'] = await _idForUuid(
            executor,
            'categories',
            row['category_uuid']?.toString(),
          )
          ..['supplier_id'] = await _idForUuid(
            executor,
            'parties',
            row['supplier_uuid']?.toString(),
          )
          ..['unit_id'] = await _idForUuid(
            executor,
            'units',
            row['unit_uuid']?.toString(),
          );
        break;
      case 'invoice_series':
        // Sequence counters are per device (numbers carry a device letter).
        map
          ..remove('next_sequence')
          ..remove('last_sequence_key');
        break;
      case 'bills':
        map['customer_id'] = await _idForUuid(
          executor,
          'parties',
          row['customer_uuid']?.toString(),
        );
        break;
      case 'bill_items':
        final billId = await _idForUuid(
          executor,
          'bills',
          row['bill_uuid']?.toString(),
        );
        if (billId == null) return null;
        map
          ..['bill_id'] = billId
          ..['product_id'] = await _idForUuid(
            executor,
            'products',
            row['product_uuid']?.toString(),
          );
        break;
      case 'stock_movements':
        final productId = await _idForUuid(
          executor,
          'products',
          row['product_uuid']?.toString(),
        );
        if (productId == null) return null;
        map
          ..['product_id'] = productId
          ..['supplier_id'] = await _idForUuid(
            executor,
            'parties',
            row['supplier_uuid']?.toString(),
          )
          ..['source_document_id'] = row['source_document_type'] == 'bill'
              ? await _idForUuid(
                  executor,
                  'bills',
                  row['source_document_uuid']?.toString(),
                )
              : null;
        break;
      case 'party_item_prices':
        final partyId = await _idForUuid(
          executor,
          'parties',
          row['party_uuid']?.toString(),
        );
        final productId = await _idForUuid(
          executor,
          'products',
          row['product_uuid']?.toString(),
        );
        if (partyId == null || productId == null) return null;
        map
          ..['party_id'] = partyId
          ..['product_id'] = productId;
        break;
      case 'customers':
      case 'suppliers':
        map
          ..['party_type'] = partyWireTypes[table]
          ..['billing_address'] = map.remove('address');
        break;
    }
    return map;
  }

  Future<void> _upsertUuidRow(
    DatabaseExecutor executor,
    String table,
    String uuid,
    Map<String, dynamic> map, {
    bool authoritative = false,
  }) async {
    final existing = await executor.query(
      table,
      columns: ['id', 'updated_at', 'deleted_at'],
      where: 'uuid = ?',
      whereArgs: [uuid],
      limit: 1,
    );
    if (existing.isEmpty) {
      // No row with this UUID locally. Try inserting.
      try {
        await executor.insert(table, map..remove('id'));
      } on DatabaseException catch (e) {
        if (e.isUniqueConstraintError()) {
          await _mergeOnUniqueConflict(executor, table, map);
        } else {
          rethrow;
        }
      }
      return;
    }
    final local = existing.single;
    final localDeleted = local['deleted_at'] != null;
    final cloudDeleted = map['deleted_at'] != null;
    // Cancelled billing records stay cancelled.
    if (_stickyDeleteTables.contains(table) && localDeleted && !cloudDeleted) {
      return;
    }
    final localUpdatedAt = local['updated_at']?.toString();
    final cloudUpdatedAt = map['updated_at']?.toString();
    if (!authoritative && !_cloudIsNewer(localUpdatedAt, cloudUpdatedAt)) {
      // An older copy still carries a deletion: apply just that.
      if (cloudDeleted && !localDeleted) {
        await executor.update(
          table,
          {
            'deleted_at': map['deleted_at'],
            if (table == 'bills') ...{
              'lifecycle_status': map['lifecycle_status'],
              'cancelled_at': map['cancelled_at'],
              'cancel_reason': map['cancel_reason'],
            },
          },
          where: 'id = ?',
          whereArgs: [local['id']],
        );
      }
      return;
    }
    await executor.update(
      table,
      map..remove('id'),
      where: 'id = ?',
      whereArgs: [local['id']],
    );
  }

  /// Insert failed because a cloud row's UUID is new locally but collides with
  /// an existing local row on some other unique constraint. We merge ONLY when
  /// we can unambiguously identify the single live local row that represents the
  /// same entity, and only when the cloud copy is newer. Otherwise we rethrow
  /// rather than risk overwriting an unrelated record.
  Future<void> _mergeOnUniqueConflict(
    DatabaseExecutor executor,
    String table,
    Map<String, dynamic> map,
  ) async {
    final shopId = map['shop_id']?.toString();
    if (shopId == null || shopId.isEmpty) return;

    // bill_settings is unique per shop (partial index on shop_id where not
    // deleted), so the colliding row is the shop's single live settings row.
    if (table == 'user_preferences') {
      final owner = map['owner_user_id'];
      final key = map['key'];
      if (owner is! String || key is! String || owner.isEmpty || key.isEmpty) {
        throw StateError('Invalid private preference identity.');
      }
      await _mergeMatchingRow(
        executor,
        table,
        map,
        where: 'shop_id = ? AND owner_user_id = ? AND key = ?',
        whereArgs: [shopId, owner, key],
      );
      return;
    }

    if (table == 'bill_settings') {
      await _mergeMatchingRow(
        executor,
        table,
        map,
        where: 'shop_id = ? AND deleted_at IS NULL',
        whereArgs: [shopId],
      );
      return;
    }

    // categories and units have a live-row unique index on (shop_id, name)
    // (idx_categories_shop_name / idx_units_shop_name), so a name collision
    // identifies the same entity. Products are excluded: they collide on
    // product_code/barcode, not name.
    const nameMergeTables = {'categories', 'units'};
    if (nameMergeTables.contains(table)) {
      final name = map['name']?.toString();
      if (name == null) return;
      await _mergeMatchingRow(
        executor,
        table,
        map,
        where: 'shop_id = ? AND name = ? COLLATE NOCASE AND deleted_at IS NULL',
        whereArgs: [shopId, name],
      );
      return;
    }

    // A different bill with the same number already exists here. Two bills
    // are never merged by number (that mixed up two real sales); with a
    // device letter in every number this only happens for bills made before
    // the device joined the shop. Report it instead.
    if (table == 'bills') {
      throw StateError(
        'Bill number ${map['bill_number']} already used by another bill on '
        'this device',
      );
    }

    // A party's name is unique per type (idx_parties_shop_type_name), so a
    // name collision within the same type identifies the same party.
    if (table == 'parties') {
      await _mergeMatchingRow(
        executor,
        table,
        map,
        where:
            'shop_id = ? AND party_type = ? AND name = ? COLLATE NOCASE '
            'AND deleted_at IS NULL',
        whereArgs: [shopId, map['party_type'], map['name']],
      );
      return;
    }

    // One live price per party + item (idx_party_item_prices_party_product):
    // another device priced the same item for the same customer.
    if (table == 'party_item_prices') {
      await _mergeMatchingRow(
        executor,
        table,
        map,
        where: 'party_id = ? AND product_id = ? AND deleted_at IS NULL',
        whereArgs: [map['party_id'], map['product_id']],
      );
      return;
    }

    // A godown's name is unique per shop (idx_godowns_shop_name). Each
    // device creates its own "Main godown", so the same name is the same
    // place: adopt the cloud identity and move this device's stock with it.
    if (table == 'godowns') {
      final matches = await executor.query(
        table,
        columns: ['uuid'],
        where: 'shop_id = ? AND name = ? AND deleted_at IS NULL',
        whereArgs: [shopId, map['name']],
        limit: 2,
      );
      if (matches.length != 1) return;
      final localUuid = matches.single['uuid'] as String;
      await _mergeMatchingRow(
        executor,
        table,
        map,
        where: 'uuid = ?',
        whereArgs: [localUuid],
      );
      // Re-uploaded with the same updated_at, which the server accepts.
      await executor.update(
        'stock_movements',
        {'godown_uuid': map['uuid']},
        where: 'shop_id = ? AND godown_uuid = ?',
        whereArgs: [shopId, localUuid],
      );
      return;
    }

    // Unknown unique conflict (e.g. product barcode/code): no safe merge key,
    // so surface it instead of silently clobbering the wrong row.
    throw StateError(
      'Unresolvable unique conflict importing $table (uuid=${map['uuid']})',
    );
  }

  /// Update the single live local row identified by [where]/[whereArgs] to adopt
  /// the cloud row's UUID and data — but only if it is the only match and the
  /// cloud copy is newer than the local one. Parties, party item prices and
  /// godowns always adopt the cloud identity for the same natural key,
  /// retaining newer local fields for upload.
  Future<void> _mergeMatchingRow(
    DatabaseExecutor executor,
    String table,
    Map<String, dynamic> map, {
    required String where,
    required List<Object?> whereArgs,
  }) async {
    final matches = await executor.query(
      table,
      columns: ['id', 'updated_at'],
      where: where,
      whereArgs: whereArgs,
      limit: 2,
    );
    // Ambiguous (more than one candidate) or none: do not guess.
    if (matches.length != 1) return;
    final localUpdatedAt = matches.single['updated_at']?.toString();
    final cloudUpdatedAt = map['updated_at']?.toString();
    if (!_cloudIsNewer(localUpdatedAt, cloudUpdatedAt)) {
      if (const {
        'parties',
        'user_preferences',
        'party_item_prices',
        'godowns',
      }.contains(table)) {
        // The cloud owns the UUID for an existing party. Keep newer
        // local details dirty, but upload them against that canonical identity.
        await executor.update(
          table,
          {'uuid': map['uuid']},
          where: 'id = ?',
          whereArgs: [matches.single['id']],
        );
      }
      return;
    }
    await executor.update(
      table,
      map..remove('id'),
      where: 'id = ?',
      whereArgs: [matches.single['id']],
    );
  }

  Future<void> _upsertAppSetting(
    DatabaseExecutor executor,
    Map<String, dynamic> map,
  ) async {
    final key = map['key']?.toString();
    final shopId = map['shop_id']?.toString();
    if (key == null || shopId == null) return;
    final existing = await executor.query(
      'app_settings',
      columns: ['updated_at'],
      where: 'shop_id = ? AND key = ?',
      whereArgs: [shopId, key],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final localUpdatedAt = existing.single['updated_at']?.toString();
      final cloudUpdatedAt = map['updated_at']?.toString();
      if (!_cloudIsNewer(localUpdatedAt, cloudUpdatedAt)) return;
    }
    await executor.insert(
      'app_settings',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

bool _cloudIsNewer(String? localUpdatedAt, String? cloudUpdatedAt) {
  if (cloudUpdatedAt == null || cloudUpdatedAt.isEmpty) return false;
  if (localUpdatedAt == null || localUpdatedAt.isEmpty) return true;
  final local = DateTime.tryParse(localUpdatedAt);
  final cloud = DateTime.tryParse(cloudUpdatedAt);
  if (local != null && cloud != null) return cloud.isAfter(local);
  return cloudUpdatedAt.compareTo(localUpdatedAt) > 0;
}

Future<String?> _uuidForId(
  DatabaseExecutor executor,
  String table,
  int? id,
) async {
  if (id == null) return null;
  final rows = await executor.query(
    table,
    columns: ['uuid'],
    where: 'id = ?',
    whereArgs: [id],
    limit: 1,
  );
  return rows.isEmpty ? null : rows.single['uuid'] as String?;
}

Future<int?> _idForUuid(
  DatabaseExecutor executor,
  String? table,
  String? uuid,
) async {
  if (table == null || uuid == null || uuid.isEmpty) return null;
  final rows = await executor.query(
    table,
    columns: ['id'],
    where: 'uuid = ?',
    whereArgs: [uuid],
    limit: 1,
  );
  return rows.isEmpty ? null : rows.single['id'] as int?;
}

String _deviceCodeKey(String shopId) => 'device_code:$shopId';

/// This device's bill-number letter for [shopId]: '' until the cloud assigns
/// one (and always '' for a shop without cloud sync).
Future<String> _deviceCodeFor(DatabaseExecutor executor, String shopId) async {
  final rows = await executor.query(
    'cloud_sync_state',
    columns: ['value'],
    where: 'key = ?',
    whereArgs: [_deviceCodeKey(shopId)],
    limit: 1,
  );
  if (rows.isEmpty) {
    final pending = await executor.rawQuery(
      "SELECT 1 FROM cloud_sync_state WHERE key = 'restored_numbering_id' "
      "UNION ALL SELECT 1 FROM shops WHERE uuid = ? AND created_at = ? LIMIT 1",
      [shopId, DatabaseHelper._placeholderTimestamp],
    );
    if (pending.isNotEmpty) {
      throw StateError('Sync this business online to set up bill numbers.');
    }
  }
  return rows.isEmpty ? '' : rows.single['value']?.toString() ?? '';
}
