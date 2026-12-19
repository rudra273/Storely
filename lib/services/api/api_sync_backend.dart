import '../../db/database_helper.dart';
import '../sync/native_sale_sync_backend.dart';
import '../sync/sync_backend.dart';
import 'api_client.dart';
import 'server_capabilities.dart';

/// [SyncBackend] for the Storely API. Same contract the sync engine had with
/// the sync engine: server-clock cursors, per-row rejections, idempotent uploads.
class ApiSyncBackend
    implements
        SyncBackend,
        ChangeFeedBackend,
        VersionedEditBackend,
        NativeSaleSyncBackend,
        SaleProofBackend,
        NativeBillingCommandSyncBackend {
  ApiSyncBackend(this.api, {this.preferredShopId});

  final Future<String> Function()? preferredShopId;

  final ApiClient api;

  @override
  Future<String?> resolveMembershipShopId() async {
    final shops = (await api.getJson('/v1/shops'))['value'];
    if (shops is! List || shops.isEmpty) return null;
    final ids = [for (final row in shops) (row as Map)['shop_id'].toString()];
    // The business open on this phone, when the account belongs to it.
    final preferred = await preferredShopId?.call();
    if (preferred != null && ids.contains(preferred)) {
      return _requireCloudAccess(preferred);
    }
    // A first sign-in with one business: that one.
    if (ids.length == 1) return _requireCloudAccess(ids.single);
    // Several: never pick one silently.
    throw ShopChoiceRequired(ids);
  }

  Future<String> _requireCloudAccess(String shopId) async {
    final entitlement = await api.getJson('/v1/shops/$shopId/entitlement');
    if (entitlement['cloud_sync'] != true) {
      final status = entitlement['effective_status'];
      if (status == 'suspended') {
        throw ApiException(
          403,
          'shop_suspended',
          'This shop is suspended, so cloud sync is paused. Your local records '
              'are kept. Contact the Storely team.',
        );
      }
      final label = const {'free', 'expired', 'scheduled'}.contains(status)
          ? status.toString()
          : 'unavailable';
      throw ApiException(
        403,
        'premium_required',
        'Cloud sync paused: subscription $label. Your local records are kept. '
            'Contact the Storely team for activation or renewal.',
      );
    }
    return shopId;
  }

  /// Throws when the role cannot be determined: guessing "not admin" would
  /// silently skip uploads.
  @override
  Future<bool> isShopAdmin(String shopId) async {
    try {
      final role = (await api.getJson('/v1/shops/$shopId/role'))['role'];
      return role == 'owner' || role == 'admin';
    } on ApiException catch (error) {
      if (error.status == 404) return false; // not a member of that shop
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>?> changes(
    String shopId,
    Map<String, dynamic> cursor,
  ) async {
    try {
      return await api.postJson(
        '/v1/shops/$shopId/sync/changes',
        cursor,
        expectedUserId: api.user?.id,
      );
    } on ApiException catch (e) {
      if ((e.status == 404 && e.code == 'http_404') ||
          (e.status == 405 && e.code == 'http_405')) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> pullPage(
    String table, {
    required String shopId,
    required DateTime afterTs,
    required String afterKey,
    required int limit,
  }) async {
    final data = await api.postJson('/v1/shops/$shopId/sync/pull', {
      'table': table,
      'after_ts': afterTs.toUtc().toIso8601String(),
      'after_key': afterKey,
      'limit': limit,
    });
    return [
      for (final row in data['rows'] as List)
        Map<String, dynamic>.from(row as Map),
    ];
  }

  @override
  Future<void> upsert(String table, List<Map<String, dynamic>> rows) async {
    if (rows.isNotEmpty) await _sendRows(table, rows, null);
  }

  @override
  Future<Map<String, String>> editRows(
    String table,
    List<Map<String, dynamic>> rows,
    Map<String, String?> versions,
  ) => _sendRows(table, rows, versions);

  Future<Map<String, String>> _sendRows(
    String table,
    List<Map<String, dynamic>> rows,
    Map<String, String?>? expected,
  ) async {
    final shopId = _shopIdOf(table, rows.first);
    final action = expected == null ? 'push' : 'edits';
    final data = await api.postJson(
      '/v1/shops/$shopId/sync/$action',
      {'table': table, 'rows': rows, 'expected_versions': ?expected},
      expectedUserId: expected == null ? null : api.user?.id,
    );
    final rejected = data['rejected'];
    final accepted = data['accepted'];
    final keys = rows
        .map((r) => r[table == 'app_settings' ? 'key' : 'uuid'])
        .toSet();
    if (rejected is! List ||
        accepted is! int ||
        accepted < 0 ||
        accepted + rejected.length != rows.length ||
        keys.length != rows.length ||
        rejected.any(
          (r) => r is! Map || r['key'] is! String || !keys.remove(r['key']),
        )) {
      throw const FormatException(
        'Incomplete or inconsistent sync acknowledgement',
      );
    }
    final versions = expected == null
        ? <String, String>{}
        : Map<String, String>.from(data['versions'] as Map);
    if (expected != null &&
        (versions.length != keys.length ||
            versions.entries.any(
              (e) =>
                  !keys.contains(e.key) || DateTime.tryParse(e.value) == null,
            ))) {
      throw const FormatException('Invalid edit receipts');
    }
    if (rejected.isNotEmpty) {
      // Rows the server accepted are kept; the refused ones are named, so the
      // engine needs no row-by-row retry.
      final rows = [
        for (final row in rejected.cast<Map>())
          RejectedRow(
            row['key'].toString(),
            row['message'].toString(),
            code: row['code']?.toString(),
          ),
      ];
      throw SyncRowRejected(
        rows.first.message,
        code: rows.every((row) => row.isFreeLimit)
            ? SyncRowRejected.freeLimitCode
            : null,
        rows: rows,
        versions: versions,
      );
    }
    return versions;
  }

  @override
  Future<String> registerDevice(String shopId, String deviceId) async {
    final data = await api.postJson('/v1/devices/register', {
      'shop_id': shopId,
      'device_id': deviceId,
    });
    final code = data['code'];
    if (code is! String || !RegExp(r'^[A-Z]{0,2}$').hasMatch(code)) {
      throw const FormatException('Invalid billing registration.');
    }
    return code;
  }

  @override
  Future<bool> supportsNativeSale(CheckoutScope scope) async =>
      await saleProof(scope) != null;

  @override
  Future<SaleProof?> saleProof(CheckoutScope scope) async {
    final owner = scope.owner;
    if (owner == null) return null;
    final capabilities = await ServerCapabilities.load(
      api,
      scope.shopId,
      deviceId: scope.deviceId,
      expectedOwner: owner,
    );
    if (capabilities == null || !capabilities.nativeSaleDeviceRegistered) {
      return null;
    }
    if (capabilities.supportsNativeSaleSnapshotProof) return SaleProof.full;
    return capabilities.supportsCashierProof ? SaleProof.cashier : null;
  }

  @override
  Future<Map<String, dynamic>> postNativeSale(
    CheckoutScope scope,
    String attemptId,
    Map<String, dynamic> request,
  ) async {
    final owner = scope.owner;
    if (owner == null) throw StateError('Log in as the original sale owner.');
    try {
      return await api.postJson(
        '/v1/shops/${scope.shopId}/bills/native',
        request,
        idempotencyKey: attemptId,
        expectedUserId: owner,
      );
    } on ApiException catch (error) {
      if (const {400, 403, 404, 405, 409, 422}.contains(error.status)) {
        throw SyncRowRejected(
          error.message,
          isConflict: error.status == 409,
          code: error.code,
        );
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> inspectNativeSaleReconciliation(
    CheckoutScope scope,
    String attemptId,
    Map<String, dynamic> request,
  ) async {
    final owner = scope.owner;
    if (owner == null) throw StateError('Log in as the original sale owner.');
    try {
      return await api.postJson(
        '/v1/shops/${scope.shopId}/bills/native/reconcile/inspect',
        {'attempt_id': attemptId, 'sale': request},
        expectedUserId: owner,
      );
    } on ApiException catch (error) {
      if (const {400, 403, 404, 405, 409, 422}.contains(error.status)) {
        throw SyncRowRejected(
          error.message,
          isConflict: error.status == 409,
          code: error.code,
        );
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> reconcileNativeSale(
    CheckoutScope scope,
    String attemptId,
    Map<String, dynamic> request, {
    required bool allowStockShortage,
    required bool acceptRecordedSnapshot,
    required String reason,
  }) async {
    final owner = scope.owner;
    if (owner == null) throw StateError('Log in as the original sale owner.');
    try {
      return await api.postJson(
        '/v1/shops/${scope.shopId}/bills/native/reconcile',
        {
          'sale': request,
          'allow_stock_shortage': allowStockShortage,
          'accept_recorded_snapshot': acceptRecordedSnapshot,
          'reason': reason,
        },
        idempotencyKey: attemptId,
        expectedUserId: owner,
      );
    } on ApiException catch (error) {
      if (const {400, 403, 404, 405, 409, 422}.contains(error.status)) {
        throw SyncRowRejected(
          error.message,
          isConflict: error.status == 409,
          code: error.code,
        );
      }
      rethrow;
    }
  }

  @override
  Future<bool> supportsNativeBillingCommands(CheckoutScope scope) async {
    final owner = scope.owner;
    if (owner == null) return false;
    final capabilities = await ServerCapabilities.load(
      api,
      scope.shopId,
      deviceId: scope.deviceId,
      expectedOwner: owner,
    );
    return capabilities?.supportsNativeBillingCommands == true &&
        capabilities?.nativeSaleDeviceRegistered == true;
  }

  Future<Map<String, dynamic>> _postNativeBillingCommand(
    CheckoutScope scope,
    String commandId,
    String path,
    Map<String, dynamic> request,
  ) async {
    final owner = scope.owner;
    if (owner == null) {
      throw StateError('Log in as the original billing command owner.');
    }
    try {
      return await api.postJson(
        path,
        request,
        idempotencyKey: commandId,
        expectedUserId: owner,
      );
    } on ApiException catch (error) {
      if (const {400, 403, 404, 405, 409, 422}.contains(error.status)) {
        throw SyncRowRejected(
          error.message,
          isConflict: error.status == 409,
          code: error.code,
        );
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> postNativePayment(
    CheckoutScope scope,
    String commandId,
    String billUuid,
    Map<String, dynamic> request,
  ) => _postNativeBillingCommand(
    scope,
    commandId,
    '/v1/shops/${scope.shopId}/bills/$billUuid/payments/native',
    request,
  );

  @override
  Future<Map<String, dynamic>> postNativeCancel(
    CheckoutScope scope,
    String commandId,
    String billUuid,
    Map<String, dynamic> request,
  ) => _postNativeBillingCommand(
    scope,
    commandId,
    '/v1/shops/${scope.shopId}/bills/$billUuid/cancel/native',
    request,
  );

  @override
  Future<Map<String, dynamic>> postNativeCreditNote(
    CheckoutScope scope,
    String commandId,
    String billUuid,
    Map<String, dynamic> request,
  ) => _postNativeBillingCommand(
    scope,
    commandId,
    '/v1/shops/${scope.shopId}/bills/$billUuid/credit-note/native',
    request,
  );

  static String _shopIdOf(String table, Map<String, dynamic> row) =>
      (table == 'shops' ? row['uuid'] : row['shop_id']).toString();
}
