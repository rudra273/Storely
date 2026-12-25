import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/bill.dart';
import '../models/bill_filters.dart';
import '../models/bill_settings.dart';
import '../models/bill_totals.dart';
import '../models/ca_records.dart';
import '../models/checkout_settlement.dart';
import '../models/native_sale_posting.dart';
import '../models/sale_quantity.dart';
import '../models/invoice_numbering.dart';
import '../models/party.dart';
import '../models/party_settings.dart';
import '../models/expense.dart';
import '../models/godown.dart';
import '../models/item_settings.dart';
import '../models/held_bill.dart';
import '../models/home_dashboard_period.dart';
import '../models/product.dart';
import '../models/product_purchase.dart';
import '../models/purchase_bill.dart';
import '../models/purchase_document.dart';
import '../models/purchase_composer_draft.dart';
import '../models/report_period.dart';
import '../utils/money.dart';
import '../utils/decimal_text.dart';
import '../utils/units.dart';
import '../models/pricing.dart';
import '../models/low_stock_threshold.dart';
import '../models/shop_job.dart';
import '../models/shop_profile.dart';

part 'database_schema.dart';
part 'database_settings.dart';
part 'database_products.dart';
part 'database_godowns.dart';
part 'database_parties.dart';
part 'database_purchase_documents.dart';
part 'database_purchase_drafts.dart';
part 'database_bills.dart';
part 'database_checkout_drafts.dart';
part 'database_native_sales.dart';
part 'database_native_billing_commands.dart';
part 'database_sync.dart';
part 'shop_cache.dart';
part 'database_kpi.dart';
part 'database_expenses.dart';
part 'database_reports.dart';
part 'database_report_overview.dart';
part 'database_ca_files.dart';
part 'database_audit.dart';

const _uuid = Uuid();
const _legacyShopId = 'local-shop';

/// `cloud_sync_state` key of the business (shop) this phone shows. Every
/// query reads and writes that shop's rows only (see [_activeShopId]).
const activeShopStateKey = 'active_shop_id';

/// A business (shop) kept on this phone.
class LocalShop {
  final String id;
  final String name;

  /// True when the business opens without internet: it was made on this
  /// phone, or a sync of it has finished here. A business added from the
  /// cloud is only a placeholder until its first download completes.
  final bool ready;

  const LocalShop({required this.id, required this.name, required this.ready});
}

class DatabaseHelper
    with
        DatabaseSchema,
        DatabaseSettings,
        DatabaseGodowns,
        DatabaseProducts,
        DatabasePurchaseDocuments,
        DatabaseParties,
        DatabasePurchaseDrafts,
        DatabaseBills,
        DatabaseCheckoutDrafts,
        DatabaseSync,
        DatabaseKpi,
        DatabaseExpenses,
        DatabaseReports,
        DatabaseReportOverview,
        DatabaseCaFiles,
        DatabaseAudit {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static Future<Database>? _openingDatabase;

  /// Database file name: the signed-in account's own file
  /// (lib/db/account_partitions.dart). Tests switch it to simulate several
  /// devices. Change it at run time only through [reopenAs].
  static String databaseFileName = 'storely.db';

  DatabaseHelper._init();

  /// Full path of the database file for authenticated backup and restore.
  static Future<String> databasePath() async =>
      join(await getDatabasesPath(), databaseFileName);

  /// Set while [reopenAs] swaps the file: every caller waits, so nothing
  /// opens the old file again halfway through.
  static Completer<void>? _reopening;

  @override
  Future<Database> get database async {
    while (_reopening != null) {
      await _reopening!.future;
    }
    if (_database != null) return _database!;
    if (_openingDatabase != null) return _openingDatabase!;
    final opening = _initDB(databaseFileName);
    _openingDatabase = opening;
    try {
      final opened = await opening;
      _database = opened;
      return opened;
    } finally {
      if (identical(_openingDatabase, opening)) _openingDatabase = null;
    }
  }

  Future<void> close() async {
    final opening = _openingDatabase;
    if (opening != null) await opening;
    final db = _database;
    if (db == null) return;
    await db.close();
    _database = null;
  }

  /// Closes the open file, runs [whileClosed] (for example renaming files),
  /// then opens [file]. Used when another account's data opens on this phone
  /// (lib/db/account_partitions.dart).
  Future<void> reopenAs(
    String file, {
    Future<void> Function()? whileClosed,
  }) async {
    while (_reopening != null) {
      await _reopening!.future;
    }
    final gate = Completer<void>();
    _reopening = gate;
    try {
      await close();
      await whileClosed?.call();
      databaseFileName = file;
    } finally {
      _reopening = null;
      gate.complete();
    }
    await database;
  }

  /// Businesses on this phone that finished at least one cloud sync.
  Future<Set<String>> syncedShopIds() async {
    final db = await database;
    final prefix = lastSyncKey('');
    return {
      for (final row in await db.query(
        'cloud_sync_state',
        columns: ['key'],
        where: 'key LIKE ?',
        whereArgs: ['$prefix%'],
      ))
        (row['key'] as String).substring(prefix.length),
    };
  }

  VoidCallback? onDatabaseChanged;
  Future<void> Function()? assertAdminMutation;
  Future<void> Function(String shop)? authorizeCheckout;

  /// Read-only check used to skip (rather than throw on) admin-only work that
  /// runs implicitly on screen load — e.g. recomputing display prices. Returns
  /// true when the current user may perform catalog/settings writes. Defaults to
  /// true (local-only / no cloud guard installed).
  bool Function()? isAdminMutationAllowed;

  /// Whether this person has [ShopJob]. Null (no cloud guard installed) means
  /// the jobs follow [isAdminMutationAllowed].
  bool Function(ShopJob job)? isJobAllowed;

  /// True when this person may do any of [job] or the others.
  bool allows(ShopJob job, [ShopJob? or]) {
    bool one(ShopJob job) {
      final check = isJobAllowed;
      if (check != null) return check(job);
      return ShopJob.usual.contains(job) ||
          (isAdminMutationAllowed?.call() ?? true);
    }

    return one(job) || or != null && one(or);
  }

  /// True when this person may see cost price and profit.
  bool get seesCost => allows(ShopJob.purchases, ShopJob.reports);

  /// Whether the open shop is on Premium; null while the phone does not know
  /// yet (e.g. offline since the app opened). Set by the cloud service.
  bool? Function()? isPremiumShop;

  /// Who is making changes, for the audit log (e.g. the cloud user's email).
  /// Null means this phone's owner without a cloud account.
  String? Function()? auditActor;

  Future<String> currentShopId() async {
    final db = await database;
    return _activeShopId(db);
  }

  /// The businesses on this phone, oldest first.
  Future<List<LocalShop>> localShops() async {
    final db = await database;
    final rows = await db.query(
      'shops',
      columns: ['uuid', 'name', 'created_at'],
      where: 'deleted_at IS NULL',
      orderBy: 'id ASC',
    );
    final synced = {
      for (final row in await db.query(
        'cloud_sync_state',
        columns: ['key'],
        where: 'key LIKE ?',
        whereArgs: ['${lastSyncKey('')}%'],
      ))
        (row['key'] as String).substring(lastSyncKey('').length),
    };
    return [
      for (final row in rows)
        LocalShop(
          id: row['uuid'] as String,
          name: (row['name'] as String?)?.trim().isNotEmpty == true
              ? (row['name'] as String).trim()
              : 'My Shop',
          ready:
              synced.contains(row['uuid']) ||
              row['created_at'] != _placeholderTimestamp,
        ),
    ];
  }

  /// True when [shopId] is a business on this phone.
  Future<bool> hasLocalShop(String shopId) async {
    final db = await database;
    final rows = await db.query(
      'shops',
      columns: ['id'],
      where: 'uuid = ? AND deleted_at IS NULL',
      whereArgs: [shopId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Makes [shopId] (a business on this phone) the one every screen, query
  /// and sync uses. The caller rebuilds the app so cached state reloads.
  Future<void> switchShop(String shopId) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'shops',
        columns: ['id'],
        where: 'uuid = ? AND deleted_at IS NULL',
        whereArgs: [shopId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('That business is not on this phone yet.');
      }
      await _setActiveShopPointer(txn, shopId);
    });
  }

  /// Adds a business to this phone without switching to it.
  ///
  /// [fromCloud]: the business already exists in the cloud (another phone or
  /// the web made it), so its profile, units and settings come from the cloud
  /// on its first sync; the row here is a placeholder that loses to the cloud
  /// copy. Otherwise it is a new, empty business: it gets the preset units and
  /// a default invoice series, and its profile uploads on the next sync.
  Future<void> addLocalShop({
    required String shopId,
    required String name,
    bool fromCloud = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final existing = await txn.query(
        'shops',
        columns: ['id'],
        where: 'uuid = ?',
        whereArgs: [shopId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        await txn.update(
          'shops',
          {'deleted_at': null},
          where: 'uuid = ?',
          whereArgs: [shopId],
        );
        return;
      }
      final now = _nowIso();
      await txn.insert('shops', {
        'uuid': shopId,
        'name': name.trim().isEmpty ? 'My Shop' : name.trim(),
        'created_at': fromCloud ? _placeholderTimestamp : now,
        'updated_at': fromCloud ? _placeholderTimestamp : now,
        if (fromCloud) 'sync_dirty': DatabaseSchema.syncDirtyFromCloud,
      });
      if (!fromCloud) {
        await _seedPresetUnitsFor(txn, shopId);
        await _seedDefaultInvoiceSeriesFor(txn, shopId);
      }
    });
  }

  /// Joins this device to an existing cloud shop. Only allowed while the
  /// device has no business data (the sync engine checks), so everything
  /// here is untouched defaults: the cloud is the source of truth for the
  /// shop's profile, settings and catalog. Drop the local defaults and keep
  /// the shop row only as a placeholder that loses to the cloud copy, so a
  /// joining phone can never upload "My Shop" / preset units / default
  /// settings over the shop's real ones.
  Future<void> adoptCloudShopId(String shopId) async {
    final db = await database;
    await db.transaction((txn) async {
      final current = await _activeShopId(txn);
      if (current == shopId) return;
      final already = await txn.query(
        'shops',
        columns: ['id'],
        where: 'uuid = ?',
        whereArgs: [shopId],
        limit: 1,
      );
      if (already.isNotEmpty) {
        // Downloaded before: switch to it; the empty default shop goes.
        await txn.update(
          'shops',
          {'deleted_at': null},
          where: 'uuid = ?',
          whereArgs: [shopId],
        );
        await txn.update(
          'shops',
          {'deleted_at': _nowIso(), 'sync_dirty': 0},
          where: 'uuid = ?',
          whereArgs: [current],
        );
        await _setActiveShopPointer(txn, shopId);
        return;
      }
      final checkout = await txn.rawQuery(
        "SELECT 1 FROM checkout_draft_state m JOIN held_bills h ON h.uuid = m.cart_uuid WHERE m.shop_id = ? AND h.deleted_at IS NULL LIMIT 1",
        [current],
      );
      if (checkout.isNotEmpty) {
        throw StateError(
          'Keep or complete the local checkout in its original shop before joining another shop.',
        );
      }
      for (final table in const [
        'app_settings',
        'bill_settings',
        'invoice_series',
        'units',
        'categories',
        'party_item_prices',
        'parties',
        'godowns',
        'biller_drafts',
      ]) {
        await txn.delete(table, where: 'shop_id = ?', whereArgs: [current]);
      }
      await txn.update(
        'shops',
        {
          'uuid': shopId,
          'created_at': _placeholderTimestamp,
          'updated_at': _placeholderTimestamp,
          'sync_dirty': DatabaseSchema.syncDirtyFromCloud,
        },
        where: 'uuid = ?',
        whereArgs: [current],
      );
      await _setActiveShopPointer(txn, shopId);
    });
  }

  /// Older than any real edit, so the cloud copy always wins.
  static const _placeholderTimestamp = '1970-01-01T00:00:00.000Z';
}

void notifyDatabaseChanged() {
  DatabaseHelper.instance.onDatabaseChanged?.call();
}

Future<void> _requireAdminMutation() async {
  final guard = DatabaseHelper.instance.assertAdminMutation;
  if (guard != null) await guard();
}

/// Refuses a write unless this person has [job] or [or].
Future<void> _requireJob(ShopJob job, [ShopJob? or]) async {
  final db = DatabaseHelper.instance;
  if (db.isJobAllowed == null) return _requireAdminMutation();
  if (!db.allows(job, or)) throw StateError(jobRefused);
}

/// Refuses a new bill or payment from staff without the billing job.
void _requireBilling() {
  if (!DatabaseHelper.instance.allows(ShopJob.billing)) {
    throw StateError(jobRefused);
  }
}

/// Shown when a staff member reaches something they have no job for.
const jobRefused = 'Ask the shop owner to allow this for you.';

/// True when the current user may perform admin-only catalog/settings writes.
/// Used by implicit, load-time recomputes that must NOT crash for staff users
/// (or for a signed-in user whose role hasn't resolved yet) — they simply skip
/// the write instead of throwing the way [_requireAdminMutation] does.
bool _canMutateAsAdmin() {
  final check = DatabaseHelper.instance.isAdminMutationAllowed;
  return check == null || check();
}

String? _normaliseName(String? value) {
  final trimmed = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

String _newUuid() => _uuid.v4();

/// Sync bookkeeping (updated_at, deleted_at): UTC, compared across devices.
String _nowIso() => DateTime.now().toUtc().toIso8601String();

/// Business dates (bill created_at, payment received_at, stock movement
/// created_at): local wall-clock time without a zone, because reports group
/// them by the shop's calendar day with substr(col, 1, 10). Mixing in UTC put
/// anything between 00:00 and 05:30 IST on the previous day.
String _localIso([DateTime? time]) =>
    (time ?? DateTime.now()).toLocal().toIso8601String();

bool _isPresetUnit(String value) {
  return Product.presetUnits.any(
    (unit) => unit.toLowerCase() == value.trim().toLowerCase(),
  );
}

String _dateOnly(DateTime value) {
  final local = DateTime(value.year, value.month, value.day);
  return local.toIso8601String().substring(0, 10);
}

/// Resolves the active shop UUID, migrating a legacy `'local-shop'` row if
/// needed.
///
/// [inImplicitTransaction] must be true when called from `onCreate`/`onUpgrade`
/// (or any other context that already holds sqflite's implicit transaction on a
/// `Database` handle). In that case the legacy migration must NOT open its own
/// transaction — sqflite forbids nesting one on a mid-migration `Database` and
/// doing so throws. The surrounding migration is already atomic, so skipping the
/// extra wrapper is safe.
Future<String> _activeShopId(
  DatabaseExecutor executor, {
  bool inImplicitTransaction = false,
}) async {
  final pointer = await executor.query(
    'cloud_sync_state',
    columns: ['value'],
    where: 'key = ?',
    whereArgs: [activeShopStateKey],
    limit: 1,
  );
  final wanted = pointer.isEmpty ? null : pointer.single['value'] as String?;
  if (wanted != null && wanted.isNotEmpty && wanted != _legacyShopId) {
    final live = await executor.query(
      'shops',
      columns: ['id'],
      where: 'uuid = ? AND deleted_at IS NULL',
      whereArgs: [wanted],
      limit: 1,
    );
    if (live.isNotEmpty) return wanted;
  }
  // No pointer yet (or its shop is gone): the oldest business on the phone.
  final rows = await executor.query(
    'shops',
    columns: ['id', 'uuid'],
    where: 'deleted_at IS NULL',
    orderBy: 'id ASC',
    limit: 1,
  );
  if (rows.isNotEmpty) {
    final uuid = rows.first['uuid']?.toString();
    if (uuid != null && uuid.isNotEmpty && uuid != _legacyShopId) return uuid;
    if (rows.first['id'] != null) {
      return _migrateLegacyShopId(
        executor,
        rows.first['id'] as int,
        inImplicitTransaction: inImplicitTransaction,
      );
    }
  }
  return _createLocalShop(executor);
}

Future<void> _setActiveShopPointer(
  DatabaseExecutor executor,
  String shopId,
) async {
  await executor.insert('cloud_sync_state', {
    'key': activeShopStateKey,
    'value': shopId,
    'updated_at': _nowIso(),
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}

final _safeShopId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// ` AND <alias>.shop_id = '<active shop>'` for aggregate queries built as
/// SQL text. Shop ids are UUIDs; anything else is refused, never inlined.
Future<String> _shopScope(DatabaseExecutor executor, String alias) async {
  final shopId = await _activeShopId(executor);
  if (!_safeShopId.hasMatch(shopId)) {
    throw StateError('Unexpected shop id.');
  }
  final column = alias.isEmpty ? 'shop_id' : '$alias.shop_id';
  return " AND $column = '$shopId'";
}

Future<String> _createLocalShop(DatabaseExecutor executor) async {
  final now = _nowIso();
  final uuid = _newUuid();
  await executor.insert('shops', {
    'uuid': uuid,
    'name': 'My Shop',
    'created_at': now,
    'updated_at': now,
  });
  return uuid;
}

Future<String> _migrateLegacyShopId(
  DatabaseExecutor executor,
  int shopRowId, {
  bool inImplicitTransaction = false,
}) async {
  final uuid = _newUuid();
  // Rewriting shop_id across every table must be atomic — a crash mid-loop
  // would partition the user's data between the old and new shop_id. When we
  // hold a top-level Database handle, run inside a fresh transaction; when
  // we're already inside one (a Txn, or onCreate/onUpgrade's implicit
  // transaction on a Database handle), it is atomic by definition and opening
  // a nested transaction would throw.
  if (executor is Database && !inImplicitTransaction) {
    await executor.transaction((txn) async {
      await _replaceShopId(txn, _legacyShopId, uuid, shopRowId: shopRowId);
    });
  } else {
    await _replaceShopId(executor, _legacyShopId, uuid, shopRowId: shopRowId);
  }
  return uuid;
}

Future<void> _replaceShopId(
  DatabaseExecutor executor,
  String fromShopId,
  String toShopId, {
  int? shopRowId,
}) async {
  final now = _nowIso();
  for (final table in [
    'app_settings',
    'bill_settings',
    'categories',
    'units',
    'parties',
    'products',
    'invoice_series',
    'bills',
    'bill_items',
    'bill_payments',
    'stock_movements',
    'party_item_prices',
    'godowns',
  ]) {
    await executor.update(
      table,
      {'shop_id': toShopId, 'updated_at': now},
      where: 'shop_id = ?',
      whereArgs: [fromShopId],
    );
  }
  final existingTarget = await executor.query(
    'shops',
    columns: ['id'],
    where: 'uuid = ?',
    whereArgs: [toShopId],
    limit: 1,
  );
  if (existingTarget.isNotEmpty) {
    await executor.update(
      'shops',
      {'deleted_at': now, 'updated_at': now},
      where: 'uuid = ? AND id != ?',
      whereArgs: [fromShopId, existingTarget.single['id']],
    );
    return;
  }
  await executor.update(
    'shops',
    {'uuid': toShopId, 'updated_at': now},
    where: shopRowId == null ? 'uuid = ?' : 'id = ?',
    whereArgs: [shopRowId ?? fromShopId],
  );
}
