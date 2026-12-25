import 'dart:async';
import 'dart:convert';

import '../../models/shop_job.dart';
import '../api/api_client.dart';
import '../api/purchase_api_sync_backend.dart';
import '../sync/sync_backend.dart';
import 'cloud_backend.dart';

/// [CloudBackend] for the Storely API.
class ApiCloudBackend implements CloudBackend {
  ApiCloudBackend(
    this.api, {
    this.deviceLabel = 'Storely app',
    Future<String> Function()? preferredShopId,
  }) : sync = PurchaseApiSyncBackend(api, preferredShopId: preferredShopId);

  final ApiClient api;
  final String deviceLabel;

  @override
  final SyncBackend sync;

  String? _mfaToken;

  static CloudUser? _asCloud(ApiUser? user) =>
      user == null ? null : CloudUser(id: user.id, email: user.email);

  @override
  CloudUser? get currentUser => _asCloud(api.user);

  @override
  Stream<CloudUser?> get userChanges => api.userChanges.map(_asCloud);

  @override
  bool get supportsEmailCodes => true;

  @override
  Future<CloudUser> signIn(String email, String password) async {
    try {
      final result = await api.login(email, password, deviceLabel: deviceLabel);
      if (result.needsMfa) {
        _mfaToken = result.mfaToken;
        throw const CloudMfaRequired();
      }
      _mfaToken = null;
      return _asCloud(result.user)!;
    } on ApiException catch (error) {
      if (error.code == 'email_not_verified') {
        throw CloudEmailNotVerified(email.trim());
      }
      rethrow;
    }
  }

  @override
  Future<CloudUser> signInWithGoogle(
    GoogleIdTokenSource idTokenFor, {
    String? emailCode,
  }) async {
    // A fresh nonce every attempt: the server uses each one up.
    final nonce = await api.googleNonce();
    final idToken = await idTokenFor(nonce);
    final LoginResult result;
    try {
      result = await api.googleLogin(
        idToken,
        nonce: nonce,
        emailCode: emailCode,
        deviceLabel: deviceLabel,
      );
    } on ApiException catch (error) {
      if (error.status == 409 && error.code == 'link_required') {
        final email = error.details['email'];
        throw CloudGoogleLinkRequired(
          email is String && email.isNotEmpty
              ? email
              : _emailClaim(idToken) ?? '',
        );
      }
      rethrow;
    }
    if (result.needsMfa) {
      _mfaToken = result.mfaToken;
      throw const CloudMfaRequired();
    }
    _mfaToken = null;
    return _asCloud(result.user)!;
  }

  @override
  Future<void> sendSignInCode(String email) => api.sendEmailCode(email);

  /// The `email` claim of a Google ID token, used only to say where the code
  /// goes when the server's answer leaves it out. Not trusted for anything: the
  /// server checks the token and the code.
  static String? _emailClaim(String idToken) {
    final parts = idToken.split('.');
    if (parts.length != 3) return null;
    try {
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      final email = claims is Map ? claims['email'] : null;
      return email is String ? email : null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<CloudUser> completeMfa(String code) async {
    final token = _mfaToken;
    if (token == null) {
      throw StateError('Log in with your password first.');
    }
    final user = await api.completeMfa(token, code);
    _mfaToken = null;
    return _asCloud(user)!;
  }

  @override
  Future<SignUpResult> signUp(String email, String password) async {
    await api.signUp(email, password);
    return const SignUpResult(SignUpOutcome.emailCodeSent);
  }

  @override
  Future<void> verifyEmail(String email, String code) =>
      api.verifyEmail(email, code);

  @override
  Future<void> resendVerificationCode(String email) =>
      api.resendVerification(email);

  @override
  Future<void> forgotPassword(String email) => api.forgotPassword(email);

  @override
  Future<void> resetPassword(String email, String code, String newPassword) =>
      api.resetPassword(email, code, newPassword);

  @override
  Future<void> signOut() => api.logout();

  @override
  Future<bool> accountHasPassword() => api.accountHasPassword();

  @override
  Future<void> deleteAccount({
    String? password,
    String? googleIdToken,
    String? code,
    required bool deleteOwnedShops,
  }) => api.deleteAccount(
    password: password,
    googleIdToken: googleIdToken,
    code: code,
    deleteOwnedShops: deleteOwnedShops,
  );

  @override
  Future<bool> hasShopMembership({bool checkInvites = false}) async {
    // Loading the profile makes the server accept pending invites.
    if (checkInvites) await api.getJson('/v1/me');
    final shops = (await api.getJson('/v1/shops'))['value'];
    return shops is List && shops.isNotEmpty;
  }

  @override
  Future<void> registerShop(ShopRegistration shop) async {
    try {
      await api.postJson('/v1/shops', shopRegistrationJson(shop));
    } on ApiException catch (error) {
      if (error.code == 'shop_taken') throw ShopOwnedElsewhere(shop.shopId);
      rethrow;
    }
  }

  @override
  Future<List<CloudBusiness>> listBusinesses() async {
    final rows = (await api.getJson('/v1/shops'))['value'];
    return [
      if (rows is List)
        for (final row in rows)
          CloudBusiness.fromApi(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<List<BusinessInvite>> listMyInvites() async {
    final rows = (await api.getJson('/v1/invites/pending'))['value'];
    return [
      if (rows is List)
        for (final row in rows)
          BusinessInvite.fromApi(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<String> acceptInvite(String shopId) async {
    final result = await api.postJson('/v1/invites/accept', {
      'shop_id': shopId,
    });
    return result['status']?.toString() ?? '';
  }

  @override
  Future<AccountPlan> fetchAccountPlan() async =>
      AccountPlan.fromMe(await api.getJson('/v1/me'));

  @override
  Future<CloudPlan?> fetchPlan(String shopId) async {
    try {
      return CloudPlan.fromEntitlement(
        await api.getJson('/v1/shops/$shopId/entitlement'),
      );
    } on Object {
      return null; // plan details are shown, never needed for sync to work
    }
  }

  @override
  Future<String?> fetchRole(String shopId) async {
    try {
      return (await fetchAccess(shopId))?.role;
    } on Object {
      return null; // the role is a convenience; sync must not fail over it
    }
  }

  @override
  Future<ShopAccess?> fetchAccess(String shopId) async {
    try {
      final data = await api.getJson('/v1/shops/$shopId/role');
      final role = data['role']?.toString();
      return role == null
          ? null
          : ShopAccess(role, ShopJob.parse(data['permissions']));
    } on Object {
      return null; // as [fetchRole]
    }
  }

  @override
  Future<void> inviteMember(
    String shopId,
    String email,
    String role, {
    Set<ShopJob>? jobs,
  }) async {
    await api.postJson('/v1/shops/$shopId/invites', {
      'email': email,
      'role': role,
      if (role == 'staff' && jobs != null) 'permissions': ShopJob.names(jobs),
    });
  }

  @override
  Future<List<ShopMember>> listMembers(String shopId) async {
    final rows = (await api.getJson('/v1/shops/$shopId/members'))['value'];
    return [
      for (final row in rows as List)
        ShopMember.fromApi(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<List<ShopInvite>> listPendingInvites(String shopId) async {
    final rows = (await api.getJson('/v1/shops/$shopId/invites'))['value'];
    return [
      for (final row in rows as List)
        ShopInvite.fromMap(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<void> changeMember(
    String shopId,
    String userId, {
    String? role,
    Set<ShopJob>? jobs,
  }) async {
    await api.patchJson('/v1/shops/$shopId/members/$userId', {
      'role': ?role,
      if (jobs != null) 'permissions': ShopJob.names(jobs),
    });
  }

  @override
  Future<void> removeMember(String shopId, String userId) async {
    await api.deleteJson('/v1/shops/$shopId/members/$userId');
  }

  @override
  Future<void> revokeInvite(String shopId, String inviteId) async {
    await api.deleteJson('/v1/shops/$shopId/invites/$inviteId');
  }

  @override
  Future<void> dispose() async => api.dispose();
}

/// The body of POST /v1/shops for [shop].
Map<String, Object?> shopRegistrationJson(ShopRegistration shop) => {
  'name': shop.name,
  'shop_id': shop.shopId,
  'phone': shop.phone,
  'email': shop.email,
  'gstin': shop.gstin,
  'address': shop.address,
  if (shop.profile case final p?) ...{
    'city': p.city,
    'state_code': p.stateCode,
    'pincode': p.pincode,
    'pan': p.pan,
    'business_types': p.businessTypes,
    'industry_type': p.industryType,
    'tds_enabled': p.tdsEnabled,
    'tcs_enabled': p.tcsEnabled,
    'extra_details': [for (final d in p.extraDetails) d.toJson()],
  },
};
