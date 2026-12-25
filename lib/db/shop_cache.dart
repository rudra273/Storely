part of 'database_helper.dart';

/// Used on a disposable backup snapshot, or on a confirmed removed
/// membership after checking that no pending operations would be lost.
Future<void> removeShopRows(DatabaseExecutor db, String id) async {
  if (!_safeShopId.hasMatch(id)) throw StateError('Invalid shop identifier.');
  final tables = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
  );
  await db.execute('PRAGMA defer_foreign_keys = ON');
  for (final table in tables) {
    final name = table['name'] as String;
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(name)) {
      throw StateError('Invalid table.');
    }
    final columns = await db.rawQuery('PRAGMA table_info("$name")');
    if (columns.any((c) => c['name'] == 'shop_id')) {
      await db.delete(name, where: 'shop_id = ?', whereArgs: [id]);
    }
  }
  await db.delete(
    'cloud_sync_state',
    where:
        "instr(':' || key || ':', ?) > 0 OR instr(key, ?) > 0 OR "
        "(key IN ('native_sale_scope','native_billing_commands_scope') AND instr(value, ?) > 0) OR "
        "(key = ? AND value = ?)",
    whereArgs: [
      ':$id:',
      jsonEncode(id),
      jsonEncode(id),
      activeShopStateKey,
      id,
    ],
  );
  await db.delete('shops', where: 'uuid = ?', whereArgs: [id]);
}

/// What a staff member's phone holds of a shop: 'cost,purchases,expenses'.
/// Not kept for an owner or admin, whose phone holds everything.
String _memberViewKey(String shop) => 'member_view:$shop';
const _viewWaiting = 'waiting';

extension StaffCache on DatabaseHelper {
  /// Keeps this phone's copy of [shop] to what a member's jobs show: without
  /// [cost] the cost, profit and suppliers go, without [purchases] the supplier bills go,
  /// without [expenses] the expenses go. The details in the history are for the
  /// owner and admins. Records still waiting to upload are
  /// left alone until they have. Nothing here is an edit: no upload, no
  /// deletion mark. An owner or admin ([full]) keeps everything.
  ///
  /// Returns true when the jobs now show more than this phone holds; the sync
  /// position is then reset, so the next sync reads every record again.
  Future<bool> alignMemberView(
    String shop, {
    required bool full,
    required bool cost,
    required bool purchases,
    required bool expenses,
  }) async {
    final saved = await getCloudSyncState(_memberViewKey(shop));
    if (full && saved == null) return false;
    final view = {
      if (full || cost) 'cost',
      if (full || purchases) 'purchases',
      if (full || expenses) 'expenses',
      if (full) 'history',
    };
    final held = saved?.split(',').toSet() ?? view;
    final gained = view.any((part) => !held.contains(part));
    final db = await database;
    await db.transaction((txn) async {
      const fromCloud = DatabaseSchema.syncDirtyFromCloud;

      /// Blanks [values] on uploaded rows. A sale the server has not confirmed
      /// yet keeps its figures: they are compared when it answers.
      Future<void> blank(String table, Map<String, Object?> values) async {
        final where =
            'shop_id = ? AND sync_dirty = 0 AND '
            '(${values.entries.map((e) => e.value == null ? '${e.key} IS NOT NULL' : '${e.key} <> 0').join(' OR ')})';
        final set = {...values, 'sync_dirty': fromCloud};
        final reserved = await _reservedSaleRows(txn, table, shop);
        if (reserved.bills.isEmpty && reserved.uuids.isEmpty) {
          await txn.update(table, set, where: where, whereArgs: [shop]);
          return;
        }
        for (final row in await txn.query(
          table,
          where: where,
          whereArgs: [shop],
        )) {
          if (reserved.contains(table, row)) continue;
          await txn.update(
            table,
            set,
            where: 'uuid = ?',
            whereArgs: [row['uuid']],
          );
        }
      }

      if (!view.contains('cost')) {
        // The same fields the server leaves out.
        await blank('products', {
          'purchase_price': 0,
          'purchase_tax_mode': null,
          'supplier_id': null,
        });
        await blank('bill_items', {
          'purchase_price_snapshot': 0,
          'cost_snapshot': 0,
          'profit_snapshot': 0,
          'commission_snapshot': 0,
        });
        await blank('bills', {'profit_commission_percent': 0});
        await blank('stock_movements', {
          'unit_cost': null,
          'supplier_id': null,
          'supplier_uuid': null,
        });
        // Suppliers are purchase-side data. One that a record waiting to
        // upload still names goes once that record has uploaded.
        await txn.rawDelete(
          "DELETE FROM parties WHERE shop_id = ? AND party_type = 'supplier' "
          'AND sync_dirty = 0 '
          'AND NOT EXISTS (SELECT 1 FROM products p WHERE p.supplier_id = parties.id) '
          'AND NOT EXISTS (SELECT 1 FROM stock_movements m WHERE m.supplier_id = parties.id)',
          [shop],
        );
      }
      if (!view.contains('history')) {
        await blank('audit_log', {'details': null});
      }
      if (!view.contains('purchases')) {
        await txn.delete(
          'purchase_documents',
          where: "shop_id = ? AND sync_state = 'synced'",
          whereArgs: [shop],
        );
        await txn.delete(
          'supplier_payment_queue',
          where: "shop_id = ? AND sync_state = 'synced'",
          whereArgs: [shop],
        );
        await txn.delete(
          'purchase_drafts',
          where: "shop_id = ? AND status = 'posted'",
          whereArgs: [shop],
        );
      }
      if (!view.contains('expenses')) {
        await txn.delete(
          'expenses',
          where: 'shop_id = ? AND sync_dirty = 0',
          whereArgs: [shop],
        );
      }
      if (gained) {
        // Older than any real edit, so the cloud copy wins on every record
        // with nothing waiting to upload.
        for (final table in const [
          'products',
          'bills',
          'bill_items',
          'stock_movements',
          'audit_log',
          'expenses',
        ]) {
          await txn.update(
            table,
            {
              'updated_at': DatabaseHelper._placeholderTimestamp,
              'sync_dirty': fromCloud,
            },
            where: 'shop_id = ? AND sync_dirty = 0',
            whereArgs: [shop],
          );
        }
        for (final position in [
          'shared_feed_v1:$shop',
          purchaseSequenceKey(shop),
          for (final table in ['shops', ...storelyCloudTables])
            // Private records are this person's own; no job hides them.
            if (!const {'held_bills', 'user_preferences'}.contains(table))
              pullCursorKey(shop, table),
        ]) {
          await txn.delete(
            'cloud_sync_state',
            where: 'key = ?',
            whereArgs: [position],
          );
        }
      }
    });
    final waiting = gained || held.contains(_viewWaiting);
    if (full && !waiting) {
      await clearCloudSyncState(_memberViewKey(shop));
    } else {
      await setCloudSyncState(
        _memberViewKey(shop),
        [...view, if (waiting) _viewWaiting].join(','),
      );
    }
    return gained;
  }

  /// True from gaining a job until its records have arrived. Costs on this
  /// phone may still be blank then, so nothing may be bought on top of them.
  Future<bool> isMemberViewWaiting(String shop) async =>
      (await getCloudSyncState(
        _memberViewKey(shop),
      ))?.split(',').contains(_viewWaiting) ??
      false;

  /// A full sync has finished: the records of a gained job are here.
  Future<void> memberViewArrived(String shop) async {
    final saved = await getCloudSyncState(_memberViewKey(shop));
    if (saved == null || !saved.split(',').contains(_viewWaiting)) return;
    await setCloudSyncState(
      _memberViewKey(shop),
      saved.split(',').where((part) => part != _viewWaiting).join(','),
    );
  }

  Future<bool> discardStaffCache(String id) async {
    final db = await database;
    return db.transaction((txn) async {
      for (final table in localSyncTrackedTables) {
        final column = table == 'shops' ? 'uuid' : 'shop_id';
        if ((await txn.rawQuery(
          'SELECT 1 FROM $table WHERE $column = ? AND sync_dirty = 1 LIMIT 1',
          [id],
        )).isNotEmpty) {
          return false;
        }
      }
      for (final entry in const {
        'purchase_documents': "sync_state IN ('pending','error')",
        'supplier_payment_queue': "sync_state IN ('pending','error')",
        'checkout_acceptances': "native_sale_state IN ('pending','reconcile')",
        'native_billing_commands': "state = 'pending'",
        'purchase_drafts': "status = 'editing'",
        'held_bills': "deleted_at IS NULL",
      }.entries) {
        if ((await txn.rawQuery(
          'SELECT 1 FROM ${entry.key} WHERE shop_id = ? AND ${entry.value} LIMIT 1',
          [id],
        )).isNotEmpty) {
          return false;
        }
      }
      // Keep only numbering state. A staff login must never consume another
      // billing letter or reset the last sequence for this installation.
      final active = await _activeShopId(txn) == id;
      final counters = await txn.query(
        'invoice_series',
        columns: ['uuid', 'next_sequence', 'last_sequence_key'],
        where: 'shop_id = ?',
        whereArgs: [id],
      );
      final credits = await txn.query(
        'cloud_sync_state',
        where: "instr(key,?) = 1",
        whereArgs: ['credit_note_seq:$id:'],
      );
      await removeShopRows(txn, id);
      const stamp = DatabaseHelper._placeholderTimestamp;
      await txn.insert('shops', {
        'uuid': id,
        'name': '',
        'created_at': stamp,
        'updated_at': stamp,
        'sync_dirty': DatabaseSchema.syncDirtyFromCloud,
      });
      if (active) await _setActiveShopPointer(txn, id);
      for (final counter in counters) {
        await txn.insert('invoice_series', {
          ...counter,
          'shop_id': id,
          'name': '',
          'format_template': '',
          'is_active': 0,
          'created_at': stamp,
          'updated_at': stamp,
          'sync_dirty': DatabaseSchema.syncDirtyFromCloud,
        });
      }
      for (final row in credits) {
        await txn.insert('cloud_sync_state', row);
      }
      return true;
    });
  }
}
