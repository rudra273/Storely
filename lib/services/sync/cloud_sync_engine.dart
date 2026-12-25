import 'dart:convert';

import '../../db/database_helper.dart';
import '../../models/shop_job.dart';
import 'native_sale_sync_backend.dart';
import 'sync_backend.dart';
import 'purchase_sync_backend.dart';

/// How a device's existing local data is handled on its first sync.
enum FirstSyncMode { uploadExisting, startFresh }

/// Result of inspecting a reserved native sale against both the cloud server
/// and local post-issue edits.
class NativeSaleReconciliationReport {
  final PendingNativeSale sale;
  final String serverStatus;
  final bool operationCommitted;
  final Map<String, dynamic>? committedBill;
  final List<Map<String, dynamic>> stockShortages;
  final List<Map<String, dynamic>> termsMismatches;
  final List<Map<String, dynamic>> snapshotMismatches;
  final List<String> identityConflicts;
  final List<String> blockingReasons;
  final bool canReconcile;
  final NativeSaleLocalDiff localDiff;

  const NativeSaleReconciliationReport({
    required this.sale,
    required this.serverStatus,
    required this.operationCommitted,
    required this.committedBill,
    required this.stockShortages,
    required this.termsMismatches,
    required this.snapshotMismatches,
    required this.identityConflicts,
    required this.blockingReasons,
    required this.canReconcile,
    required this.localDiff,
  });

  bool get hasStockShortages => stockShortages.isNotEmpty;

  bool get hasSnapshotOrTermsMismatches =>
      termsMismatches.isNotEmpty || snapshotMismatches.isNotEmpty;
}

/// Outcome of a sync attempt.
///
/// [syncedAt] is non-null only when a real sync ran. [needsRegistration] means
/// the user belongs to no shop yet. [needsFirstSyncChoice] means this is the
/// first sync and the device has existing local data, so the user must choose
/// whether to upload it or start fresh. [conflicts] are rows that could not be
/// applied or uploaded; everything else synced.
///
/// [heldBack] counts items ('products') and bills kept on this device because
/// the shop's free plan is full; they upload after an upgrade.
class CloudSyncResult {
  final DateTime? syncedAt;
  final bool needsRegistration;
  final bool needsFirstSyncChoice;
  final List<SyncConflict> conflicts;
  final Map<String, int> heldBack;

  const CloudSyncResult.synced(
    DateTime this.syncedAt, {
    this.conflicts = const [],
    this.heldBack = const {},
  }) : needsRegistration = false,
       needsFirstSyncChoice = false;
  const CloudSyncResult.needsRegistration()
    : syncedAt = null,
      needsRegistration = true,
      needsFirstSyncChoice = false,
      conflicts = const [],
      heldBack = const {};
  const CloudSyncResult.needsFirstSyncChoice()
    : syncedAt = null,
      needsRegistration = false,
      needsFirstSyncChoice = true,
      conflicts = const [],
      heldBack = const {};
}

/// Two-way sync between the local database and the cloud.
///
/// Read shared changes in bounded, parent-first windows. A restore first
/// captures the server head, then reads the full image. Private tables and
/// older deployments use timestamp cursors with a best-effort overlap.
///
/// Upload dirty rows in bounded batches. Versioned edits report stale writes
/// without retrying them as unconditional writes. Legacy sync retains its
/// table-specific merge rules. The coordinator serializes these passes.
class CloudSyncEngine {
  final SyncBackend backend;
  final DatabaseHelper database;

  /// Locally-known admin status (e.g. right after registering a shop), which
  /// skips the is_shop_admin round-trip that can lag behind registration.
  final bool? knownIsAdmin;

  /// What a staff member may do, so their work uploads. Owners and admins
  /// upload everything.
  final Set<ShopJob> jobs;

  /// True when item costs on this phone may be blank because its user could
  /// not see them. A blank cost is then never uploaded.
  final bool mayMissCosts;

  /// Rows per pull page (smaller in tests to exercise paging).
  final int pageSize;
  final Future<void> Function(bool restoring)? prepareUserData;
  final Future<void> Function()? applyUserData;
  final bool Function()? isUserDataScopeCurrent;

  CloudSyncEngine({
    required this.backend,
    required this.database,
    this.knownIsAdmin,
    this.jobs = ShopJob.usual,
    this.mayMissCosts = false,
    this.pageSize = defaultPageSize,
    this.prepareUserData,
    this.applyUserData,
    this.isUserDataScopeCurrent,
  });

  static const nativeSaleConflictTable = 'native_sale_postings';
  static const nativeBillingCommandConflictTable = 'native_billing_commands';
  static const defaultPageSize = 500;
  static const pushChunkSize = 200;
  static const pullOverlap = Duration(minutes: 2);

  static const _adminManagedTables = {
    'shops',
    'app_settings',
    'bill_settings',
    'categories',
    'units',
    'suppliers',
    'products',
    'invoice_series',
    'expenses',
    'party_item_prices',
    'godowns',
  };

  /// The jobs that let a staff member upload a table of [_adminManagedTables].
  static const jobTables = {
    'categories': {ShopJob.items, ShopJob.purchases},
    'units': {ShopJob.items, ShopJob.purchases},
    'products': {ShopJob.items, ShopJob.purchases},
    'godowns': {ShopJob.items, ShopJob.purchases},
    'suppliers': {ShopJob.purchases},
    'expenses': {ShopJob.expenses},
  };

  static String feedKey(String shopId) => 'shared_feed_v1:$shopId';
  static const _guarded = {
    'products',
    'categories',
    'units',
    'suppliers',
    'customers',
  };
  bool _versioned = false;
  bool _discardLocal = false;
  bool _guard(String t) => _versioned && _guarded.contains(t);
  static const _privateTables = {'user_preferences', 'held_bills'};
  static const syncedTables = ['shops', ...storelyCloudTables];

  /// Free plan: rows the cloud refused this sync because the plan is full,
  /// and per table how many. Rows that refer to them wait too.
  final _held = <String>{};
  final _heldCounts = <String, int>{};
  final _heldProducts = <String>{};

  /// Columns through which a row depends on an item or bill.
  static const _heldLinkColumns = [
    'product_uuid',
    'bill_uuid',
    'source_document_uuid',
    'entity_uuid',
  ];

  bool _dependsOnHeld(Map<String, dynamic> row) =>
      _held.isNotEmpty &&
      _heldLinkColumns.any((column) => _held.contains(row[column]));

  static String _rowKey(Map<String, dynamic> row) =>
      (row['uuid'] ?? row['key'])?.toString() ?? '';

  void _hold(String table, String key) {
    if (_held.add(key)) _heldCounts[table] = (_heldCounts[table] ?? 0) + 1;
    if (table == 'products') _heldProducts.add(key);
  }

  /// Gives up on this phone's version of one row that keeps failing to
  /// sync: it is no longer uploaded, and its table is pulled again from the
  /// start so the cloud's version (if any) replaces it on the next sync.
  static Future<void> useCloudCopy(
    DatabaseHelper database,
    SyncConflict conflict,
  ) async {
    if (conflict.table == 'supplier_payment_queue') {
      throw StateError(
        'Review this payment in Suppliers. The saved request is preserved.',
      );
    }
    if (conflict.table == 'purchase_documents') {
      throw StateError(
        'Review this purchase in Purchase history. Stock and pending documents are preserved.',
      );
    }
    if (conflict.table == nativeSaleConflictTable) {
      throw StateError(
        'The original sale is reserved for atomic sync. Its local records are preserved.',
      );
    }
    if (conflict.table == nativeBillingCommandConflictTable) {
      throw StateError(
        'This billing follow-up is reserved for atomic sync. Its local records are preserved.',
      );
    }
    final shopId = await database.currentShopId();
    await database.markRowSynced(conflict.table, conflict.key);
    await database.clearCloudSyncState(pullCursorKey(shopId, conflict.table));
    await database.clearCloudSyncState(feedKey(shopId));
    final remaining = [
      for (final c in await database.getSyncConflicts(shopId: shopId))
        if (c.table != conflict.table || c.key != conflict.key) c,
    ];
    await database.saveSyncConflicts(remaining, shopId: shopId);
  }

  /// Forget the sync progress of [shopId] (default: the active business) so
  /// its next sync is a first sync again. Other businesses keep theirs.
  static Future<void> resetProgress(
    DatabaseHelper database, {
    String? shopId,
  }) async {
    shopId ??= await database.currentShopId();
    await database.clearCloudSyncState(lastSyncKey(shopId));
    await database.clearCloudSyncState(feedKey(shopId));
    await database.clearCloudSyncState(purchaseSequenceKey(shopId));
    await database.clearNativeSaleScope();
    await database.clearNativeBillingCommandsScope();
    for (final table in syncedTables) {
      await database.clearCloudSyncState(pullCursorKey(shopId, table));
    }
    await database.saveSyncConflicts(const [], shopId: shopId);
  }

  Future<CloudSyncResult> sync({FirstSyncMode? firstSyncMode}) async {
    _held.clear();
    _heldCounts.clear();
    _heldProducts.clear();
    var shopId = await database.currentShopId();
    final hadLocalData = await database.hasLocalBusinessDataForCloud();

    // Resolve which shop (if any) this user belongs to. Joining a shop the
    // user was invited to also happens here.
    final memberShopId = await backend.resolveMembershipShopId();
    if (memberShopId == null) {
      return const CloudSyncResult.needsRegistration();
    }
    if (memberShopId != shopId) {
      if (await database.hasLocalBusinessDataForCloud()) {
        throw StateError(
          'This user belongs to a different cloud shop, but this device '
          'already has local business data. Export or clear local data '
          'before joining that shop.',
        );
      }
      await database.adoptCloudShopId(memberShopId);
      shopId = memberShopId;
    }

    // Each device gets its own bill-number letter before it bills for the
    // shop, so phones billing offline never issue the same number. Register
    // on every sync (the server returns the same letter each time), so a
    // phone the server no longer knows registers again before it uploads
    // held carts, which must name a registered device.
    final originalCode = await backend.registerDevice(
      shopId,
      await database.localDeviceId(),
    );
    final restored = await database.getCloudSyncState('restored_numbering_id');
    final code = restored == null
        ? originalCode
        : await backend.registerDevice(shopId, restored);
    await database.setDeviceCode(shopId, code);

    final lastSync = await database.getCloudSyncState(lastSyncKey(shopId));
    final canPushAdminTables =
        knownIsAdmin ?? await backend.isShopAdmin(shopId);
    final firstSync = lastSync == null;

    // First sync on a device that already has local data: the user decides
    // whether to upload it or start fresh. Staff joining an existing shop
    // never upload catalog data, so they are not asked.
    if (firstSync &&
        firstSyncMode == null &&
        canPushAdminTables &&
        await database.hasLocalBusinessDataForCloud()) {
      return const CloudSyncResult.needsFirstSyncChoice();
    }

    await prepareUserData?.call(firstSync && !hadLocalData);
    if (firstSync &&
        firstSyncMode == FirstSyncMode.startFresh &&
        (await database.hasReservedNativeSales(shopId) ||
            await database.hasReservedNativeBillingCommands(shopId))) {
      throw StateError(
        'Retry the reserved sales and billing commands before starting fresh.',
      );
    }
    if (firstSync &&
        firstSyncMode == FirstSyncMode.startFresh &&
        await database.hasWaitingSupplierPayments(shopId)) {
      throw StateError(
        'Payments to suppliers are still waiting to upload. '
        'Choose "Upload existing data" so they are not lost.',
      );
    }
    final saleBackend = backend;
    final saleScope =
        (saleBackend is NativeSaleSyncBackend ||
            saleBackend is NativeBillingCommandSyncBackend)
        ? await database.captureCheckoutScope()
        : null;
    final conflicts = <SyncConflict>[];
    _versioned =
        backend is VersionedEditBackend && backend is ChangeFeedBackend;
    _discardLocal = firstSync && firstSyncMode == FirstSyncMode.startFresh;
    final usedFeed =
        saleBackend is ChangeFeedBackend &&
        await _pullShared(saleBackend as ChangeFeedBackend, shopId, conflicts);
    if (!usedFeed) _versioned = false;
    for (final table in syncedTables) {
      if (!usedFeed || _privateTables.contains(table)) {
        conflicts.addAll(await _pull(table, shopId));
      }
    }

    if (firstSync) {
      if (firstSyncMode == FirstSyncMode.startFresh) {
        await database.markAllCloudRowsClean();
        await database.keepPendingPurchasesLocal();
      }
    }

    for (final table in syncedTables) {
      if (_adminManagedTables.contains(table) &&
          !canPushAdminTables &&
          !(jobTables[table]?.any(jobs.contains) ?? false)) {
        continue;
      }
      if (table == 'audit_log' &&
          saleScope?.owner != null &&
          saleScope!.shopId == shopId) {
        if (saleBackend is NativeSaleSyncBackend) {
          conflicts.addAll(
            await _syncNativeSales(
              saleBackend as NativeSaleSyncBackend,
              saleScope,
            ),
          );
        }
        if (saleBackend is NativeBillingCommandSyncBackend) {
          conflicts.addAll(
            await _syncNativeBillingCommands(
              saleBackend as NativeBillingCommandSyncBackend,
              saleScope,
            ),
          );
        }
      }
      conflicts.addAll(await _push(table, shopId));
    }

    final purchaseBackend = backend;
    if ((canPushAdminTables || jobs.contains(ShopJob.purchases)) &&
        purchaseBackend is PurchaseSyncBackend) {
      conflicts.addAll(
        await _syncPurchaseDocuments(
          purchaseBackend as PurchaseSyncBackend,
          shopId,
        ),
      );
    }
    await applyUserData?.call();
    if (nativeSalePostingEnabled &&
        saleScope?.owner != null &&
        saleScope!.shopId == shopId) {
      if (saleBackend is NativeSaleSyncBackend) {
        final proof = saleBackend is SaleProofBackend
            ? await (saleBackend as SaleProofBackend).saleProof(saleScope)
            : await (saleBackend as NativeSaleSyncBackend).supportsNativeSale(
                saleScope,
              )
            ? SaleProof.full
            : null;
        await database.updateNativeSaleScope(
          saleScope,
          supported: proof != null,
          cashier: proof == SaleProof.cashier,
          isCurrent: _nativeSaleScopeCurrent,
        );
      }
      if (saleBackend is NativeBillingCommandSyncBackend) {
        final supported = await (saleBackend as NativeBillingCommandSyncBackend)
            .supportsNativeBillingCommands(saleScope);
        await database.updateNativeBillingCommandsScope(
          saleScope,
          supported: supported,
          isCurrent: _nativeSaleScopeCurrent,
        );
      }
    }
    final syncedAt = DateTime.now().toUtc();
    await database.setCloudSyncState(
      lastSyncKey(shopId),
      syncedAt.toIso8601String(),
    );
    await database.saveSyncConflicts(conflicts, shopId: shopId);
    return CloudSyncResult.synced(
      syncedAt,
      conflicts: conflicts,
      heldBack: Map.unmodifiable(_heldCounts),
    );
  }

  bool _nativeSaleScopeCurrent() => isUserDataScopeCurrent?.call() != false;

  Future<NativeSaleReconciliationReport> inspectReservedNativeSale(
    NativeSaleSyncBackend transport,
    CheckoutScope scope,
    String billUuid,
  ) async {
    if (!_nativeSaleScopeCurrent()) {
      throw StateError('Account changed during sale reconciliation.');
    }
    final sale = await database.pendingNativeSaleForBill(scope, billUuid);
    if (sale == null) {
      throw StateError('No reserved native sale found for this invoice.');
    }
    final request = Map<String, dynamic>.from(jsonDecode(sale.request) as Map);
    if (request['invoice_uuid'] != sale.billUuid ||
        request['device_id'] != scope.deviceId) {
      throw const FormatException('Saved sale identity or device differs.');
    }
    final localDiff = await database.inspectLocalNativeSaleEdits(scope, sale);
    if (!_nativeSaleScopeCurrent()) {
      throw StateError('Account changed during sale reconciliation.');
    }
    final raw = await transport.inspectNativeSaleReconciliation(
      scope,
      sale.attemptId,
      request,
    );
    if (!_nativeSaleScopeCurrent()) {
      throw StateError('Account changed during sale reconciliation.');
    }

    List<Map<String, dynamic>> mapList(Object? value) => value is List
        ? [for (final item in value) Map<String, dynamic>.from(item as Map)]
        : const [];
    List<String> stringList(Object? value) =>
        value is List ? [for (final item in value) item.toString()] : const [];

    return NativeSaleReconciliationReport(
      sale: sale,
      serverStatus: (raw['status'] ?? '').toString(),
      operationCommitted: raw['operation_committed'] == true,
      committedBill: raw['committed_bill'] is Map
          ? Map<String, dynamic>.from(raw['committed_bill'] as Map)
          : null,
      stockShortages: mapList(raw['stock_shortages']),
      termsMismatches: mapList(raw['terms_mismatches']),
      snapshotMismatches: mapList(raw['snapshot_mismatches']),
      identityConflicts: stringList(raw['identity_conflicts']),
      blockingReasons: stringList(raw['blocking_reasons']),
      canReconcile: raw['can_reconcile'] == true,
      localDiff: localDiff,
    );
  }

  Future<void> resolveReservedNativeSale(
    NativeSaleSyncBackend transport,
    CheckoutScope scope,
    NativeSaleReconciliationReport report, {
    bool allowStockShortage = false,
    bool acceptRecordedSnapshot = false,
    bool postOriginalBeforeLocalEdits = false,
    String? reason,
  }) async {
    if (!_nativeSaleScopeCurrent()) {
      throw StateError('Account changed during sale reconciliation.');
    }
    final sale = report.sale;
    final request = Map<String, dynamic>.from(jsonDecode(sale.request) as Map);
    if (request['invoice_uuid'] != sale.billUuid ||
        request['device_id'] != scope.deviceId) {
      throw const FormatException('Saved sale identity or device differs.');
    }

    if (report.serverStatus == 'already_committed') {
      final receipt = report.committedBill;
      if (receipt == null || !_matchesNativeSaleReceipt(request, receipt)) {
        throw const FormatException(
          'The server did not confirm the saved sale identities.',
        );
      }
      if (!_matchesNativeSaleSnapshot(request, receipt)) {
        throw const FormatException(
          'The server did not confirm the saved invoice item snapshots.',
        );
      }
      if (!_nativeSaleScopeCurrent()) {
        throw StateError('Account changed during sale reconciliation.');
      }
      await database.acknowledgeReconciledNativeSale(
        scope,
        sale,
        isCurrent: _nativeSaleScopeCurrent,
      );
    } else if (allowStockShortage || acceptRecordedSnapshot) {
      final trimmedReason = (reason ?? '').trim();
      if (trimmedReason.length < 3) {
        throw ArgumentError(
          'Enter a reconciliation reason (at least 3 characters).',
        );
      }
      if (report.localDiff.hasEdits && !postOriginalBeforeLocalEdits) {
        throw StateError(
          'Confirm posting the original invoice before syncing local edits.',
        );
      }
      if (!_nativeSaleScopeCurrent()) {
        throw StateError('Account changed during sale reconciliation.');
      }
      final receipt = await transport.reconcileNativeSale(
        scope,
        sale.attemptId,
        request,
        allowStockShortage: allowStockShortage,
        acceptRecordedSnapshot: acceptRecordedSnapshot,
        reason: trimmedReason,
      );
      if (!_nativeSaleScopeCurrent()) {
        throw StateError('Account changed during sale reconciliation.');
      }
      if (!_matchesNativeSaleReceipt(request, receipt)) {
        throw const FormatException(
          'The server did not confirm the saved sale identities.',
        );
      }
      if (!_matchesNativeSaleSnapshot(request, receipt)) {
        throw const FormatException(
          'The server did not confirm the saved invoice item snapshots.',
        );
      }
      await database.acknowledgeReconciledNativeSale(
        scope,
        sale,
        isCurrent: _nativeSaleScopeCurrent,
      );
    } else if (report.serverStatus == 'ready' &&
        (!report.localDiff.hasEdits || postOriginalBeforeLocalEdits)) {
      if (!_nativeSaleScopeCurrent()) {
        throw StateError('Account changed during sale reconciliation.');
      }
      final receipt = await transport.postNativeSale(
        scope,
        sale.attemptId,
        request,
      );
      if (!_nativeSaleScopeCurrent()) {
        throw StateError('Account changed during sale reconciliation.');
      }
      if (!_matchesNativeSaleReceipt(request, receipt)) {
        throw const FormatException(
          'The server did not confirm the saved sale identities.',
        );
      }
      if (!_matchesNativeSaleSnapshot(request, receipt)) {
        throw const FormatException(
          'The server did not confirm the saved invoice item snapshots.',
        );
      }
      await database.acknowledgeReconciledNativeSale(
        scope,
        sale,
        isCurrent: _nativeSaleScopeCurrent,
      );
    } else {
      throw StateError(
        'Select the required reconciliation options before continuing.',
      );
    }

    final remaining = [
      for (final c in await database.getSyncConflicts())
        if (c.table != nativeSaleConflictTable || c.key != sale.billUuid) c,
    ];
    await database.saveSyncConflicts(remaining);
  }

  Future<List<SyncConflict>> _syncNativeSales(
    NativeSaleSyncBackend transport,
    CheckoutScope scope,
  ) async {
    final conflicts = <SyncConflict>[];
    final waiting = _heldProducts.isEmpty
        ? const <String>{}
        : await database.billUuidsUsingProducts(_heldProducts);
    var blocked = false;
    for (final sale in await database.pendingNativeSales(scope)) {
      if (blocked || waiting.contains(sale.billUuid)) {
        blocked = true;
        _hold('bills', sale.billUuid);
        continue;
      }
      String? problem;
      try {
        final unchanged = await database.checkNativeSale(
          scope,
          sale,
          isCurrent: _nativeSaleScopeCurrent,
        );
        if (!unchanged) {
          problem =
              'The invoice changed on this device and needs reconciliation.';
        } else {
          final request = jsonDecode(sale.request) as Map<String, dynamic>;
          if (request['invoice_uuid'] != sale.billUuid ||
              request['device_id'] != scope.deviceId) {
            throw const FormatException(
              'Saved sale identity or device differs.',
            );
          }
          final receipt = await transport.postNativeSale(
            scope,
            sale.attemptId,
            request,
          );
          if (!_matchesNativeSaleReceipt(request, receipt)) {
            throw const FormatException(
              'The server did not confirm the saved sale identities.',
            );
          }
          if (!_matchesNativeSaleSnapshot(request, receipt)) {
            throw const FormatException(
              'The server did not confirm the saved invoice item snapshots.',
            );
          }
          if (!await database.checkNativeSale(
            scope,
            sale,
            isCurrent: _nativeSaleScopeCurrent,
            acknowledged: true,
          )) {
            problem =
                'The server accepted the sale and local changes need reconciliation.';
          }
        }
      } on SyncRowRejected catch (error) {
        if (error.isFreeLimit) {
          blocked = true;
          _hold('bills', sale.billUuid);
          continue;
        }
        problem = error.message;
      } on FormatException catch (error) {
        problem = error.message;
      }
      if (problem != null) {
        conflicts.add(
          SyncConflict(
            table: nativeSaleConflictTable,
            key: sale.billUuid,
            message: problem,
          ),
        );
        // Keep checkout order when an earlier sale could have changed stock
        // available to a later sale on this device.
        break;
      }
    }
    return conflicts;
  }

  Future<List<SyncConflict>> _syncNativeBillingCommands(
    NativeBillingCommandSyncBackend transport,
    CheckoutScope scope,
  ) async {
    final conflicts = <SyncConflict>[];
    for (final cmd in await database.pendingNativeBillingCommands(scope)) {
      if (_held.contains(cmd.billUuid)) {
        if (cmd.commandType == 'credit_note') _hold('bills', cmd.targetUuid);
        continue;
      }
      String? problem;
      try {
        final request = cmd.decodedRequest;
        if (request['device_id'] != scope.deviceId) {
          throw const FormatException('Saved billing command device differs.');
        }
        final Map<String, dynamic> receipt;
        switch (cmd.commandType) {
          case 'payment':
            receipt = await transport.postNativePayment(
              scope,
              cmd.commandId,
              cmd.billUuid,
              request,
            );
            if (!_matchesNativePaymentReceipt(cmd, receipt)) {
              throw const FormatException(
                'The server did not confirm the saved payment identity.',
              );
            }
          case 'cancel':
            receipt = await transport.postNativeCancel(
              scope,
              cmd.commandId,
              cmd.billUuid,
              request,
            );
            if (!_matchesNativeCancelReceipt(cmd, receipt)) {
              throw const FormatException(
                'The server did not confirm the bill cancellation.',
              );
            }
          case 'credit_note':
            receipt = await transport.postNativeCreditNote(
              scope,
              cmd.commandId,
              cmd.billUuid,
              request,
            );
            if (!_matchesNativeCreditNoteReceipt(cmd, request, receipt)) {
              throw const FormatException(
                'The server did not confirm the saved credit note identities.',
              );
            }
          default:
            throw FormatException(
              'Unsupported billing command type: ${cmd.commandType}',
            );
        }
        await database.acknowledgeNativeBillingCommand(
          scope,
          cmd,
          isCurrent: _nativeSaleScopeCurrent,
        );
      } on SyncRowRejected catch (error) {
        if (error.isFreeLimit && cmd.commandType == 'credit_note') {
          _hold('bills', cmd.targetUuid);
          continue;
        }
        problem = error.message;
      } on FormatException catch (error) {
        problem = error.message;
      }
      if (problem != null) {
        await database.recordNativeBillingCommandError(cmd.commandId, problem);
        conflicts.add(
          SyncConflict(
            table: nativeBillingCommandConflictTable,
            key: cmd.commandId,
            message: problem,
          ),
        );
        // Keep creation order so later follow-up commands on the same bill or
        // stock do not overtake an earlier rejected command.
        break;
      }
    }
    return conflicts;
  }

  static bool _matchesNativePaymentReceipt(
    PendingNativeBillingCommand cmd,
    Map<String, dynamic> receipt,
  ) {
    final bill = receipt['bill'];
    final payments = receipt['payments'];
    if (bill is! Map || bill['uuid'] != cmd.billUuid) return false;
    if (payments is! List) return false;
    return payments.any((p) => p is Map && p['uuid'] == cmd.targetUuid);
  }

  static bool _matchesNativeCancelReceipt(
    PendingNativeBillingCommand cmd,
    Map<String, dynamic> receipt,
  ) {
    final bill = receipt['bill'];
    return bill is Map &&
        bill['uuid'] == cmd.billUuid &&
        bill['cancelled'] == true;
  }

  static bool _matchesNativeCreditNoteReceipt(
    PendingNativeBillingCommand cmd,
    Map<String, dynamic> request,
    Map<String, dynamic> receipt,
  ) {
    final bill = receipt['bill'];
    final items = receipt['items'];
    if (bill is! Map ||
        bill['uuid'] != cmd.targetUuid ||
        bill['bill_number'] != request['credit_note_number']) {
      return false;
    }
    if (items is! List) return false;
    final returnedIds = items
        .map((item) => item is Map ? item['uuid'] : null)
        .toSet();
    final expectedIds = (request['lines'] as List)
        .map((line) => (line as Map)['line_uuid'])
        .toList();
    return expectedIds.isNotEmpty && returnedIds.containsAll(expectedIds);
  }

  static bool _matchesNativeSaleReceipt(
    Map<String, dynamic> request,
    Map<String, dynamic> receipt,
  ) {
    bool sameIds(Object? rows, Iterable<Object?> expected) {
      if (rows is! List || rows.length != expected.length) return false;
      final ids = rows.map((row) => row is Map ? row['uuid'] : null).toSet();
      return ids.length == rows.length && ids.containsAll(expected);
    }

    final invoice = receipt['bill'];
    return invoice is Map &&
        invoice['uuid'] == request['invoice_uuid'] &&
        invoice['bill_number'] == request['invoice_number'] &&
        sameIds(
          receipt['items'],
          (request['lines'] as List).map((line) => (line as Map)['line_uuid']),
        ) &&
        sameIds(receipt['payments'], [?request['payment_uuid']]);
  }

  static bool _matchesNativeSaleSnapshot(
    Map<String, dynamic> request,
    Map<String, dynamic> receipt,
  ) {
    final lines = (request['lines'] as List).cast<Map>();
    // An earlier app can have reserved a command before snapshot proof existed.
    if (lines.every((line) => line['snapshot'] == null)) return true;
    final proof = receipt['native_sale_snapshot_verified'];
    if (proof is! int || proof != 1) return false;
    final items = {
      for (final item in (receipt['items'] as List).cast<Map>())
        item['uuid']: item,
    };
    return lines.every((line) {
      final snapshot = line['snapshot'];
      final item = items[line['line_uuid']]!;
      return snapshot is Map &&
          item.containsKey('hsn_code') &&
          item['hsn_code'] == snapshot['hsn_code_snapshot'] &&
          item.containsKey('unit') &&
          item['unit'] == snapshot['unit_name'];
    });
  }

  Future<List<SyncConflict>> _syncPurchaseDocuments(
    PurchaseSyncBackend transport,
    String shopId,
  ) async {
    final conflicts = <SyncConflict>[];
    for (final receipt in await database.pendingPurchaseDocuments()) {
      if (_heldProducts.isNotEmpty &&
          ((receipt.toJson()['items'] as List?) ?? const []).any(
            (line) =>
                line is Map && _heldProducts.contains(line['product_uuid']),
          )) {
        // Free plan: it buys a held-back item, so it waits with that item.
        continue;
      }
      if (!await database.purchaseStockUploaded(receipt)) {
        const message =
            'Purchase stock is still waiting to upload. The document is kept pending.';
        conflicts.add(
          SyncConflict(
            table: 'purchase_documents',
            key: receipt.uuid,
            message: message,
          ),
        );
        continue;
      }
      try {
        final cloud = await transport.publishNativePurchase(
          shopId,
          receipt.toJson(),
        );
        final conflict = await database.importPurchaseDocument(
          cloud,
          shopId: shopId,
        );
        if (conflict != null) conflicts.add(conflict);
      } on SyncRowRejected catch (error) {
        await database.setPurchaseSyncError(receipt.uuid, error.message);
        conflicts.add(
          SyncConflict(
            table: 'purchase_documents',
            key: receipt.uuid,
            message: error.message,
          ),
        );
      }
    }
    if (transport is SupplierPaymentSyncBackend) {
      final payments = transport as SupplierPaymentSyncBackend;
      for (final payment in await database.pendingSupplierPayments(
        shopId: shopId,
      )) {
        final key = payment['request_key'] as String;
        final previouslyUnknown = payment['command_state'] == 'unknown';
        if (!await database.beginSupplierPaymentAttempt(key, shopId: shopId)) {
          continue;
        }
        try {
          final supplierId = payment['supplier_uuid'] as String;
          final payload = Map<String, dynamic>.from(
            jsonDecode(payment['payload'] as String) as Map,
          );
          if (payment['shop_id'] != shopId ||
              supplierId.trim().isEmpty ||
              payload['request_key'] != key) {
            throw const FormatException(
              'Saved payment identity does not match its queue record',
            );
          }
          String? recoveredUuid;
          if (previouslyUnknown &&
              payload['purchase_uuid'] != null &&
              transport is! SupplierPaymentRecoveryBackend) {
            throw StateError(
              'This server cannot verify the selected purchase for this saved payment.',
            );
          }
          if (previouslyUnknown &&
              transport is SupplierPaymentRecoveryBackend) {
            final recovery = await (transport as SupplierPaymentRecoveryBackend)
                .recoverSupplierPayment(shopId, supplierId, payload);
            if (recovery.status == SupplierPaymentRecoveryStatus.unsupported &&
                payload['purchase_uuid'] != null) {
              throw StateError(
                'This server cannot verify the selected purchase for this saved payment.',
              );
            }
            if (recovery.status == SupplierPaymentRecoveryStatus.committed) {
              recoveredUuid = recovery.uuid;
              if (recoveredUuid == null ||
                  recoveredUuid.trim().isEmpty ||
                  recoveredUuid != recoveredUuid.trim()) {
                throw const FormatException(
                  'Missing recovered payment identity',
                );
              }
            }
          }
          final result = recoveredUuid == null
              ? await payments.publishSupplierPayment(
                  shopId,
                  supplierId,
                  payload,
                )
              : {'uuid': recoveredUuid};
          await database.setSupplierPaymentSync(
            key,
            shopId: shopId,
            cloudUuid: result['uuid'] as String,
          );
        } on SyncRowRejected catch (error) {
          // A retry denied after a lost response cannot prove that the first
          // attempt did not commit. Keep the reservation and original identity.
          if (previouslyUnknown) {
            await database.markSupplierPaymentUncertain(key, shopId: shopId);
          } else {
            await database.setSupplierPaymentSync(
              key,
              shopId: shopId,
              error: error.message,
              isConflict: error.isConflict,
            );
          }
          conflicts.add(
            SyncConflict(
              table: 'supplier_payment_queue',
              key: key,
              message: error.message,
            ),
          );
        } catch (_) {
          await database.markSupplierPaymentUncertain(key, shopId: shopId);
          rethrow;
        }
      }
    }
    var sequence =
        int.tryParse(
          await database.getCloudSyncState(purchaseSequenceKey(shopId)) ?? '',
        ) ??
        0;
    final limit = pageSize > 100 ? 100 : pageSize;
    while (true) {
      final page = await transport.pullPurchaseDocuments(
        shopId,
        afterSequence: sequence,
        limit: limit,
      );
      if (page.isEmpty) break;
      for (final row in page) {
        final next = (row['change_sequence'] as num).toInt();
        if (next <= sequence) {
          throw StateError('Purchase feed did not advance.');
        }
        final conflict = await database.importPurchaseDocument(
          row,
          shopId: shopId,
        );
        if (conflict != null) {
          conflicts.add(conflict);
          return conflicts; // Retry this page after the local receipt is reconciled.
        }
        sequence = next;
      }
      await database.setCloudSyncState(
        purchaseSequenceKey(shopId),
        '$sequence',
      );
      if (page.length < limit) break;
    }
    return conflicts;
  }

  void _assertPreferenceTransport() {
    if (isUserDataScopeCurrent?.call() == false) {
      throw StateError('Account changed during preference sync.');
    }
  }

  /// The high-water mark is fixed for this run. A page may be replayed
  /// after a crash. Never acknowledge a window with a failed or reserved row.
  Future<bool> _pullShared(
    ChangeFeedBackend feed,
    String shopId,
    List<SyncConflict> conflicts,
  ) async {
    final key = feedKey(shopId);
    final saved = await database.getCloudSyncState(key);
    final cursor = saved == null ? null : jsonDecode(saved) as Map;
    final generation = cursor?['generation'] as String?;
    final after = cursor?['after'] as int? ?? 0;
    final limit = pageSize.clamp(1, 500);
    int? through;
    String? table;
    int? position;
    var blocked = false;
    while (true) {
      _assertPreferenceTransport();
      final data = await feed.changes(shopId, {
        'generation': ?generation,
        'after': after,
        'limit': limit,
        'through': ?through,
        'table': ?table,
        'position': ?position,
      });
      _assertPreferenceTransport();
      if (data == null && through == null) {
        // Legacy cursors may predate a long period on the ordered feed.
        if (saved != null) {
          for (final t in syncedTables.where(
            (t) => !_privateTables.contains(t),
          )) {
            await database.clearCloudSyncState(pullCursorKey(shopId, t));
          }
          await database.clearCloudSyncState(key);
        }
        return false;
      }
      if (data == null) throw StateError('Change feed unavailable during sync');
      final epoch = data['generation'] as String;
      final high = data['through'] as int;
      final more = data['more'] as bool;
      final entries = data['entries'] as List;
      final restore = data['restore'] as bool;
      if (epoch.isEmpty ||
          high < 0 ||
          entries.length > limit ||
          (through != null && high != through) ||
          (more && entries.isEmpty) ||
          (!restore && (epoch != generation || high < after))) {
        throw const FormatException('Invalid sync window');
      }
      if (restore) {
        if (through != null || entries.isNotEmpty || more) {
          throw StateError('Sync window expired');
        }
        // Capture the boundary BEFORE reading the initial image. Edits that
        // commit while the tables are read remain in the next window.
        for (final t in syncedTables.where(
          (t) => !_privateTables.contains(t),
        )) {
          conflicts.addAll(
            await _pull(
              t,
              shopId,
              full: true,
              onReserved: () => blocked = true,
            ),
          );
        }
      } else {
        final grouped = <String, List<Map<String, dynamic>>>{};
        for (final entry in entries) {
          final t = entry['table'] as String;
          final revision = entry['revision'] as int;
          if (!syncedTables.contains(t) ||
              _privateTables.contains(t) ||
              syncedTables.indexOf(t) < syncedTables.indexOf(table ?? '') ||
              revision <= (t == table ? position! : after) ||
              revision > high) {
            throw const FormatException('Change feed did not advance');
          }
          table = t;
          position = revision;
          final row = entry['row'];
          if (row == null) continue; // No longer visible under RLS.
          if (row[t == 'shops' ? 'uuid' : 'shop_id'] != shopId ||
              row[t == 'app_settings' ? 'key' : 'uuid'] is! String) {
            throw const FormatException('Invalid change identity');
          }
          (grouped[t] ??= []).add(Map<String, dynamic>.from(row as Map));
        }
        for (final group in grouped.entries) {
          conflicts.addAll(
            await database.cloudImportRows(
              group.key,
              group.value,
              versioned: _guard(group.key),
              discardLocal: _discardLocal,
              onReservedSale: () => blocked = true,
            ),
          );
        }
      }
      through = high;
      if (more) continue;
      _assertPreferenceTransport();
      if (await database.currentShopId() != shopId) {
        throw StateError('Shop changed during sync');
      }
      if (!blocked &&
          conflicts.isEmpty &&
          (epoch != generation || high != after)) {
        await database.setCloudSyncState(
          key,
          jsonEncode({'generation': epoch, 'after': high}),
        );
      }
      return true;
    }
  }

  Future<List<SyncConflict>> _pull(
    String table,
    String shopId, {
    bool full = false,
    void Function()? onReserved,
  }) async {
    final conflicts = <SyncConflict>[];
    if (table == 'user_preferences') _assertPreferenceTransport();
    final preferenceScope = table == 'user_preferences'
        ? await database.ensurePortablePreferenceCursorScope(shopId)
        : null;
    final stored = full
        ? null
        : DateTime.tryParse(
            await database.getCloudSyncState(pullCursorKey(shopId, table)) ??
                '',
          );
    var afterTs = stored == null
        ? DateTime.utc(1970)
        : stored.subtract(pullOverlap);
    var afterKey = '';
    DateTime? newest = stored;
    var skippedReservedSale = false;
    final keyColumn = table == 'app_settings' ? 'key' : 'uuid';

    while (true) {
      if (preferenceScope != null) _assertPreferenceTransport();
      final page = await backend.pullPage(
        table,
        shopId: shopId,
        afterTs: afterTs,
        afterKey: afterKey,
        limit: pageSize,
      );
      if (preferenceScope != null) _assertPreferenceTransport();
      if (page.isEmpty) break;
      if (preferenceScope != null) {
        await database.assertPortablePreferenceCursorScope(preferenceScope);
      }
      conflicts.addAll(
        await database.cloudImportRows(
          table,
          page,
          versioned: _guard(table),
          discardLocal: _discardLocal,
          onReservedSale: () {
            skippedReservedSale = true;
            onReserved?.call();
          },
        ),
      );
      final last = page.last;
      afterTs = DateTime.parse(last['server_updated_at'].toString());
      afterKey = last[keyColumn]?.toString() ?? '';
      if (newest == null || afterTs.isAfter(newest)) newest = afterTs;
      if (page.length < pageSize) break;
    }

    // Keep the last cursor until reserved rows can be applied after replay.
    if (newest != null &&
        newest != stored &&
        conflicts.isEmpty &&
        !skippedReservedSale) {
      if (preferenceScope != null) {
        await database.assertPortablePreferenceCursorScope(preferenceScope);
      }
      if (preferenceScope != null) {
        await database.savePortablePreferenceCursor(
          preferenceScope,
          newest.toUtc().toIso8601String(),
          isTransportCurrent: isUserDataScopeCurrent,
        );
      } else {
        await database.setCloudSyncState(
          pullCursorKey(shopId, table),
          newest.toUtc().toIso8601String(),
        );
      }
    }
    return conflicts;
  }

  /// An item edited on a phone that did not hold its cost carries a blank one.
  /// Left out, the server keeps the cost it has.
  static Map<String, dynamic> _withoutBlankCost(Map<String, dynamic> row) =>
      (row['purchase_price'] as num? ?? 0) != 0
      ? row
      : {
          for (final MapEntry(:key, :value) in row.entries)
            if (key != 'purchase_price' &&
                (value != null ||
                    !const {
                      'purchase_tax_mode',
                      'supplier_uuid',
                    }.contains(key)))
              key: value,
        };

  Future<List<SyncConflict>> _push(String table, String shopId) async {
    if (table == 'user_preferences') _assertPreferenceTransport();
    final conflicts = <SyncConflict>[];
    final waiting = table == 'bills' && _heldProducts.isNotEmpty
        ? await database.billUuidsUsingProducts(_heldProducts)
        : const <String>{};
    await for (final page in database.cloudDirtyPages(
      table,
      limit: pushChunkSize,
      expectedShop: shopId,
    )) {
      var rows = page;
      if (waiting.isNotEmpty) {
        for (final row in rows) {
          final key = row['uuid']?.toString();
          if (key != null && waiting.contains(key)) _hold(table, key);
        }
      }
      if (_held.isNotEmpty) {
        final sending = <Map<String, dynamic>>[];
        for (final row in rows) {
          if (_held.contains(row['uuid'])) continue;
          if (_dependsOnHeld(row)) {
            _heldCounts[table] = (_heldCounts[table] ?? 0) + 1;
          } else {
            sending.add(row);
          }
        }
        rows = sending;
      }
      if (rows.isEmpty) continue;
      if (table == 'products' && mayMissCosts) {
        rows = [for (final row in rows) _withoutBlankCost(row)];
      }
      if (table == 'user_preferences') _assertPreferenceTransport();
      final chunk = rows;
      try {
        if (_guard(table)) {
          final bases = await database.editVersions(shopId, table, chunk);
          _assertPreferenceTransport();
          final versions = await (backend as VersionedEditBackend).editRows(
            table,
            chunk,
            bases,
          );
          await database.markCloudRowsClean(table, chunk, versions: versions);
        } else {
          await backend.upsert(table, chunk);
          await database.markCloudRowsClean(table, chunk);
        }
      } on SyncRowRejected catch (refusal) {
        final named = refusal.rows;
        if (named != null) {
          // The server named the refused rows and kept all the others.
          final refused = {for (final row in named) row.key: row};
          await database.markCloudRowsClean(table, [
            for (final row in chunk)
              if (!refused.containsKey(_rowKey(row))) row,
          ], versions: refusal.versions);
          for (final row in named) {
            if (row.isFreeLimit) {
              _hold(table, row.key);
            } else {
              conflicts.add(
                SyncConflict(table: table, key: row.key, message: row.message),
              );
            }
          }
          continue;
        }
        if (_guard(table)) rethrow;
        // Find the bad rows; upload the rest.
        for (final row in chunk) {
          try {
            await backend.upsert(table, [row]);
            await database.markCloudRowsClean(table, [row]);
          } on SyncRowRejected catch (error) {
            if (error.isFreeLimit) {
              _hold(table, _rowKey(row));
              continue;
            }
            conflicts.add(
              SyncConflict(
                table: table,
                key: _rowKey(row),
                message: error.message,
              ),
            );
          }
        }
      }
    }
    return conflicts;
  }
}
