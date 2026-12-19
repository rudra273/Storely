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

extension StaffCache on DatabaseHelper {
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
