abstract class SyncBackend {
  /// The shop to sync: the active business when the signed-in user belongs
  /// to it, else their only business. Null when they belong to none yet.
  /// Throws [ShopChoiceRequired] when they belong to several and none is
  /// the active one: the person picks, the app never guesses. Pending
  /// invites are not accepted here (see "Join a business").
  Future<String?> resolveMembershipShopId();

  /// Throws when the role cannot be determined: guessing "not admin" would
  /// silently skip uploads.
  Future<bool> isShopAdmin(String shopId);

  /// One page of rows of [table] changed after (afterTs, afterKey) by the
  /// server clock, oldest first. Each row includes `server_updated_at`.
  Future<List<Map<String, dynamic>>> pullPage(
    String table, {
    required String shopId,
    required DateTime afterTs,
    required String afterKey,
    required int limit,
  });

  /// Inserts or updates rows. Throws [SyncRowRejected] when the server
  /// refuses them (constraint, permission); other errors (network) propagate.
  Future<void> upsert(String table, List<Map<String, dynamic>> rows);

  /// Short per-install code used in bill numbers ('' for the shop's first
  /// device, then 'B', 'C', ...). Registers [deviceId] on first call.
  Future<String> registerDevice(String shopId, String deviceId);
}

/// The account belongs to several businesses and this phone's active one is
/// not among them, so the person must pick which to open.
class ShopChoiceRequired implements Exception {
  final List<String> shopIds;

  const ShopChoiceRequired(this.shopIds);

  @override
  String toString() => 'Choose which business to open in More → Store Profile.';
}

/// The shop on this phone is registered in the cloud under another account
/// (`409 shop_taken`), so it can never sync as the signed-in one. Final: the
/// app stops retrying and lets the person choose what to do.
class ShopOwnedElsewhere implements Exception {
  final String shopId;

  const ShopOwnedElsewhere(this.shopId);

  @override
  String toString() =>
      'This shop belongs to another Storely account, so it cannot sync here.';
}

/// The server refused a write. The rows stay queued and are reported as a
/// sync conflict; they do not block other rows.
///
/// When the server names the refused rows, [rows] lists them and every other
/// row of the upload was accepted. Rows refused with [freeLimitCode] are kept
/// on this device until the shop upgrades; they are not conflicts.
class SyncRowRejected implements Exception {
  static const freeLimitCode = 'free_limit_reached';

  final String message;

  final bool isConflict;

  final String? code;

  final List<RejectedRow>? rows;
  final Map<String, String>? versions;

  const SyncRowRejected(
    this.message, {
    this.isConflict = false,
    this.code,
    this.rows,
    this.versions,
  });

  bool get isFreeLimit => code == freeLimitCode;

  @override
  String toString() => message;
}

/// One row the server refused, by its key.
class RejectedRow {
  final String key;
  final String message;
  final String? code;

  const RejectedRow(this.key, this.message, {this.code});

  bool get isFreeLimit => code == SyncRowRejected.freeLimitCode;
}

/// Optional protocol for shared shop data. A null first page indicates an
/// older API. Private carts and preferences keep their own account scope.
abstract interface class ChangeFeedBackend {
  Future<Map<String, dynamic>?> changes(
    String shopId,
    Map<String, dynamic> cursor,
  );
}

abstract interface class VersionedEditBackend {
  Future<Map<String, String>> editRows(
    String table,
    List<Map<String, dynamic>> rows,
    Map<String, String?> versions,
  );
}
