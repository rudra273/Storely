import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../api/api_client.dart';
import '../cloud_service.dart';

/// Where the id of a Premium request that may not have reached the server is
/// kept, so a retry after a lost response sends the same request again.
abstract class PremiumDraftStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

class PrefsPremiumDraftStore implements PremiumDraftStore {
  static const _key = 'storely_premium_request_draft';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String value) async =>
      (await SharedPreferences.getInstance()).setString(_key, value);

  @override
  Future<void> clear() async =>
      (await SharedPreferences.getInstance()).remove(_key);
}

/// One Premium request of the signed-in account (GET /v1/me/premium-requests).
class PremiumRequest {
  final String id;

  /// pending, contacted, approved, rejected or activated.
  final String status;
  final String? shopName;
  final DateTime? createdAt;

  const PremiumRequest({
    required this.id,
    required this.status,
    this.shopName,
    this.createdAt,
  });

  factory PremiumRequest.fromJson(Map<String, dynamic> json) => PremiumRequest(
    id: json['id'].toString(),
    status: json['status']?.toString() ?? 'pending',
    shopName: json['shop_name']?.toString(),
    createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
  );

  /// Approval grants Premium to the account straight away.
  bool get premiumOn => status == 'approved' || status == 'activated';

  /// Still with the Storely team.
  bool get open => status == 'pending' || status == 'contacted';
}

enum PremiumRefusal {
  /// Only the business owner can request Premium (403 not_shop_owner).
  notOwner,

  /// The account already has Premium (409 already_premium).
  alreadyPremium,
}

class PremiumRequestRefused implements Exception {
  final PremiumRefusal reason;
  const PremiumRequestRefused(this.reason);

  @override
  String toString() => reason.name;
}

/// Premium requests of the signed-in account. Premium is on the owner's
/// account and covers all their businesses; a request names the open one.
class PremiumRequestService {
  PremiumRequestService({required this.api, required this.store});

  static PremiumRequestService? _instance;
  static PremiumRequestService get instance =>
      _instance ??= PremiumRequestService(
        api: () => CloudService.instance.accountApi,
        store: PrefsPremiumDraftStore(),
      );

  /// The signed-in account's API client, or null when signed out.
  final ApiClient? Function() api;
  final PremiumDraftStore store;

  static const _path = '/v1/me/premium-requests';

  bool get isSignedIn => api()?.user != null;

  ApiClient _signedIn() {
    final client = api();
    if (client?.user == null) {
      throw StateError('Sign in to request Premium.');
    }
    return client!;
  }

  /// Sends a request for [shopId]. The request id is saved before the first
  /// call, so a retry for the same account and business is the same request.
  Future<PremiumRequest> submit({
    required String shopId,
    required String shopName,
    required String contactName,
    required String phone,
  }) async {
    final client = _signedIn();
    final userId = client.user!.id;
    final id = await _draftId(userId: userId, shopId: shopId);
    final Map<String, dynamic> response;
    try {
      response = await client.postJson(_path, {
        'id': id,
        'request_kind': 'existing_android',
        'shop_id': shopId,
        'shop_name': shopName.trim(),
        'contact_name': contactName.trim(),
        'phone': phone.trim(),
        'contact_consent': true,
      }, expectedUserId: userId);
    } on ApiException catch (error) {
      final refusal = switch ((error.status, error.code)) {
        (403, 'not_shop_owner') => PremiumRefusal.notOwner,
        (409, 'already_premium') => PremiumRefusal.alreadyPremium,
        _ => null,
      };
      if (refusal == null) rethrow;
      await store.clear(); // a retry would be refused the same way
      throw PremiumRequestRefused(refusal);
    }
    await store.clear();
    return PremiumRequest.fromJson({'id': id, ...response});
  }

  Future<String> _draftId({
    required String userId,
    required String shopId,
  }) async {
    final raw = await store.read();
    if (raw != null) {
      try {
        final draft = jsonDecode(raw);
        if (draft is Map &&
            draft['user_id'] == userId &&
            draft['shop_id'] == shopId &&
            draft['id'] is String) {
          return draft['id'] as String;
        }
      } on FormatException {
        // A damaged draft is replaced below.
      }
    }
    final id = const Uuid().v4();
    await store.write(
      jsonEncode({'id': id, 'user_id': userId, 'shop_id': shopId}),
    );
    return id;
  }

  /// The account's latest request, or null when it has none.
  Future<PremiumRequest?> latest() async {
    final client = _signedIn();
    final data = await client.getJson(_path, expectedUserId: client.user!.id);
    final rows = data['value'] ?? data['items'];
    if (rows is! List || rows.isEmpty) return null;
    final requests = [
      for (final row in rows)
        if (row is Map) PremiumRequest.fromJson(Map<String, dynamic>.from(row)),
    ];
    if (requests.isEmpty) return null;
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    requests.sort(
      (a, b) => (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch),
    );
    return requests.first;
  }
}
