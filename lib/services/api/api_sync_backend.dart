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
        NativeSaleSyncBackend,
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
      final label =
          const {'free', 'expired', 'suspended', 'scheduled'}.contains(status)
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
    if (rows.isEmpty) return;
    final shopId = _shopIdOf(table, rows.first);
    final data = await api.postJson('/v1/shops/$shopId/sync/push', {
      'table': table,
      'rows': rows,
    });
    final rejected = data['rejected'];
    if (rejected is List && rejected.isNotEmpty) {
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
      );
    }
  }

  @override
  Future<String> registerDevice(String shopId, String deviceId) async {
    final data = await api.postJson('/v1/devices/register', {
      'shop_id': shopId,
      'device_id': deviceId,
    });
    return data['code']?.toString() ?? '';
  }

  @override
  Future<bool> supportsNativeSale(CheckoutScope scope) async {
    final owner = scope.owner;
    if (owner == null) return false;
    final capabilities = await ServerCapabilities.load(
      api,
      scope.shopId,
      deviceId: scope.deviceId,
      expectedOwner: owner,
    );
    return capabilities?.supportsNativeSaleSnapshotProof == true &&
        capabilities?.nativeSaleDeviceRegistered == true;
  }

  @override
  Future<Map<String, dynamic>> postNativeSale(
    CheckoutScope scope,
    String attemptId,
    Map<String, dynamic> request,
  ) async {
    final owner = scope.owner;
    if (owner == null) throw StateError('Sign in as the original sale owner.');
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
    if (owner == null) throw StateError('Sign in as the original sale owner.');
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
    if (owner == null) throw StateError('Sign in as the original sale owner.');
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
      throw StateError('Sign in as the original billing command owner.');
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
