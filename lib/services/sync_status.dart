import 'package:flutter/foundation.dart';

import '../db/database_helper.dart';
import '../models/shop_job.dart';
import 'sync/cloud_sync_engine.dart';

/// What is waiting to upload and what failed, refreshed after each sync and
/// after local changes.
class SyncStatus extends ChangeNotifier {
  static final SyncStatus instance = SyncStatus._();

  SyncStatus._();

  Map<String, int> pending = const {};
  List<SyncConflict> conflicts = const [];

  int get pendingTotal => pending.values.fold(0, (s, n) => s + n);

  static const _jobTables = {
    ...CloudSyncEngine.jobTables,
    'purchase_documents': {ShopJob.purchases},
    'supplier_payment_queue': {ShopJob.purchases},
  };

  /// Records waiting for work this person no longer has in the shop, by the job
  /// the owner must turn on again. They stay here and upload after that.
  Map<ShopJob, List<String>> get waitingForJob {
    final result = <ShopJob, List<String>>{};
    final tables = [
      for (final table in pending.keys)
        if (_jobTables[table] case final jobs?
            when !jobs.any(DatabaseHelper.instance.allows))
          table,
    ]..sort((a, b) => _jobTables[a]!.length - _jobTables[b]!.length);
    for (final table in tables) {
      final jobs = _jobTables[table]!;
      // One job that covers several records is asked for once.
      final job = jobs.firstWhere(result.containsKey, orElse: () => jobs.first);
      (result[job] ??= []).add(table);
    }
    return result;
  }

  int _generation = 0;

  Future<void> refresh() async {
    final generation = ++_generation;
    final file = DatabaseHelper.databaseFileName;
    bool current() =>
        generation == _generation && file == DatabaseHelper.databaseFileName;
    try {
      final db = DatabaseHelper.instance;
      final counts = await db.pendingSyncCounts();
      if (!current()) return;
      final issues = await db.getSyncConflicts();
      if (!current()) return;
      pending = counts;
      conflicts = issues;
      notifyListeners();
    } catch (error) {
      if (!current()) return;
      debugPrint('Sync status refresh failed: $error');
    }
  }

  /// Plain-language name for a synced table.
  static String label(String table) => switch (table) {
    'shops' => 'Shop profile',
    'app_settings' || 'bill_settings' => 'Settings',
    'categories' => 'Categories',
    'units' => 'Units',
    'customers' || 'suppliers' => 'Parties',
    'products' => 'Products',
    'party_item_prices' => 'Customer prices',
    'godowns' => 'Godowns',
    'invoice_series' => 'Bill numbering',
    'bills' => 'Bills',
    'bill_items' => 'Bill items',
    'bill_payments' => 'Payments',
    'stock_movements' => 'Stock changes',
    'purchase_documents' => 'Purchase documents',
    'supplier_payment_queue' => 'Supplier payments',
    'native_sale_postings' => 'Invoice posting',
    'native_billing_commands' => 'Billing follow-ups',
    'expenses' => 'Expenses',
    'audit_log' => 'History',
    'held_bills' => 'Held carts and drafts',
    'user_preferences' => 'Display preferences',
    _ => table,
  };
}
