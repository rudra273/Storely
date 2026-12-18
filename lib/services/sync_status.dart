import 'package:flutter/foundation.dart';

import '../db/database_helper.dart';

/// What is waiting to upload and what failed, refreshed after each sync and
/// after local changes.
class SyncStatus extends ChangeNotifier {
  static final SyncStatus instance = SyncStatus._();

  SyncStatus._();

  Map<String, int> pending = const {};
  List<SyncConflict> conflicts = const [];

  int get pendingTotal => pending.values.fold(0, (s, n) => s + n);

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
    'native_sale_postings' => 'Invoice posting',
    'native_billing_commands' => 'Billing follow-ups',
    'expenses' => 'Expenses',
    'audit_log' => 'History',
    'held_bills' => 'Held carts and drafts',
    'user_preferences' => 'Display preferences',
    _ => table,
  };
}
