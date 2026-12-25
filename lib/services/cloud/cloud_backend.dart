import '../../models/shop_job.dart';
import '../../models/shop_profile.dart';
import '../sync/sync_backend.dart';

/// The signed-in person, whatever service they signed in to.
class CloudUser {
  final String id;
  final String email;

  const CloudUser({required this.id, required this.email});
}

/// A member of a cloud shop.
class ShopMember {
  final String userId;
  final String role;
  final String? email;

  /// The name on their account; null until they have one.
  final String? name;
  final Set<ShopJob> jobs;
  final DateTime? joinedAt;

  const ShopMember({
    required this.userId,
    required this.role,
    this.email,
    this.name,
    this.jobs = ShopJob.usual,
    this.joinedAt,
  });

  bool get isOwner => role == 'owner';

  /// Their name, or the email address when there is none.
  String get displayName {
    final own = name?.trim() ?? '';
    return own.isNotEmpty ? own : email ?? userId;
  }

  /// Storely API shape: the email is a plain field.
  factory ShopMember.fromApi(Map<String, dynamic> map) => ShopMember(
    userId: map['user_id']?.toString() ?? '',
    role: map['role']?.toString() ?? 'staff',
    email: map['email']?.toString(),
    name: map['full_name']?.toString(),
    jobs: jobsFor(map['role']?.toString(), ShopJob.parse(map['permissions'])),
    joinedAt: DateTime.tryParse(map['created_at']?.toString() ?? ''),
  );
}

/// The caller's own place in a shop. [jobs] is null when the server is older
/// than staff jobs.
class ShopAccess {
  final String role;
  final Set<ShopJob>? jobs;

  const ShopAccess(this.role, [this.jobs]);
}

/// A pending invite to a cloud shop.
class ShopInvite {
  final String id;
  final String email;
  final String role;
  final Set<ShopJob> jobs;
  final DateTime? createdAt;

  const ShopInvite({
    required this.id,
    required this.email,
    required this.role,
    this.jobs = ShopJob.usual,
    this.createdAt,
  });

  factory ShopInvite.fromMap(Map<String, dynamic> map) {
    return ShopInvite(
      id: map['id']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      role: map['role']?.toString() ?? 'staff',
      jobs: jobsFor(map['role']?.toString(), ShopJob.parse(map['permissions'])),
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? ''),
    );
  }
}

/// What registering a shop in the cloud sends.
class ShopRegistration {
  final String shopId;
  final String name;
  final String? phone;
  final String? email;
  final String? gstin;
  final String? address;

  /// The rest of the store profile, so the first upload keeps it: the
  /// server's registration row is newer than this device's own row.
  final ShopProfile? profile;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ShopRegistration({
    required this.shopId,
    required this.name,
    this.phone,
    this.email,
    this.gstin,
    this.address,
    this.profile,
    this.createdAt,
    this.updatedAt,
  });
}

/// What happened when someone created an account.
enum SignUpOutcome {
  /// Signed in straight away.
  signedIn,

  /// The service emailed a 6-digit code to type into the app (Storely API).
  emailCodeSent,
}

/// The result of creating an account. [user] is set when the service already
/// knows who they are.
class SignUpResult {
  final SignUpOutcome outcome;
  final CloudUser? user;

  const SignUpResult(this.outcome, [this.user]);
}

/// The password was right, but a second-factor code is needed to finish.
class CloudMfaRequired implements Exception {
  const CloudMfaRequired();

  @override
  String toString() => 'Enter the code from your authenticator app.';
}

/// The address has not been confirmed yet; a code is needed first.
class CloudEmailNotVerified implements Exception {
  final String email;

  const CloudEmailNotVerified(this.email);

  @override
  String toString() => 'Confirm your email address first.';
}

/// Google sign-in found an existing Storely account with this [email], and
/// Google does not vouch for the address (not Gmail, not a Workspace domain).
/// Email a code to [email] (`sendSignInCode`), then sign in with Google again
/// passing that code as `emailCode` to link Google to the account.
class CloudGoogleLinkRequired implements Exception {
  final String email;

  const CloudGoogleLinkRequired(this.email);

  @override
  String toString() => 'Confirm $email with the code we email you.';
}

/// Gets a Google ID token carrying [nonce] (shows Google's account picker).
typedef GoogleIdTokenSource = Future<String> Function(String nonce);

/// The shop's plan as the server reports it. On the free plan the cloud keeps
/// the first [productLimit] items and [billLimit] bills (deleted ones count)
/// per shop. Premium has no limits.
class CloudPlan {
  final bool premium;
  final int? productLimit;
  final int? billLimit;
  final int productsUsed;
  final int billsUsed;

  const CloudPlan({
    required this.premium,
    this.productLimit,
    this.billLimit,
    this.productsUsed = 0,
    this.billsUsed = 0,
  });

  /// Reads the server's entitlement response.
  factory CloudPlan.fromEntitlement(Map<String, dynamic> json) {
    final limits = json['limits'];
    final usage = json['usage'];
    int? read(Object? map, String key) =>
        map is Map ? (map[key] as num?)?.toInt() : null;
    return CloudPlan(
      premium: json['premium'] == true,
      productLimit: read(limits, 'products'),
      billLimit: read(limits, 'bills'),
      productsUsed: read(usage, 'products') ?? 0,
      billsUsed: read(usage, 'bills') ?? 0,
    );
  }

  bool get isFree => !premium;
}

/// A business (shop) the signed-in account belongs to (GET /v1/shops).
class CloudBusiness {
  final String shopId;
  final String name;

  /// 'owner', 'admin' or 'staff'.
  final String role;

  /// What a staff member may do there; null when the server did not say.
  final Set<ShopJob>? jobs;

  /// True when the business is on Premium now (its owner's account plan);
  /// null when the server did not say.
  final bool? premium;
  final bool isOwner;

  const CloudBusiness({
    required this.shopId,
    required this.name,
    required this.role,
    this.jobs,
    this.premium,
    required this.isOwner,
  });

  factory CloudBusiness.fromApi(Map<String, dynamic> map) {
    final role = map['role']?.toString() ?? 'staff';
    final plan = map['plan']?.toString();
    return CloudBusiness(
      shopId: map['shop_id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      role: role,
      jobs: ShopJob.parse(map['permissions']),
      premium: plan == null ? null : plan == 'premium',
      isOwner: map['is_owner'] is bool
          ? map['is_owner'] as bool
          : role == 'owner',
    );
  }
}

/// An invitation to join someone else's business (GET /v1/invites/pending).
class BusinessInvite {
  final String shopId;

  /// The business's name, when the server sends it.
  final String? shopName;
  final String role;

  const BusinessInvite({
    required this.shopId,
    this.shopName,
    required this.role,
  });

  factory BusinessInvite.fromApi(Map<String, dynamic> map) {
    final name = (map['shop_name'] ?? map['name'])?.toString().trim();
    return BusinessInvite(
      shopId: map['shop_id']?.toString() ?? '',
      shopName: name == null || name.isEmpty ? null : name,
      role: map['role']?.toString() ?? 'staff',
    );
  }
}

/// The signed-in account's plan (GET /v1/me). Premium belongs to the account
/// and covers every business it owns, up to [businessLimit] of them.
class AccountPlan {
  final bool premium;
  final int ownedBusinesses;
  final int businessLimit;

  const AccountPlan({
    required this.premium,
    required this.ownedBusinesses,
    required this.businessLimit,
  });

  static const defaultBusinessLimit = 5;

  factory AccountPlan.fromMe(Map<String, dynamic> me) {
    final raw = me['premium'];
    final bool premium;
    if (raw is bool) {
      premium = raw;
    } else if (raw is Map) {
      final status = raw['effective_status']?.toString();
      premium =
          raw['plan'] == 'premium' && (status == null || status == 'active');
    } else {
      premium = false;
    }
    return AccountPlan(
      premium: premium,
      ownedBusinesses: (me['owned_businesses'] as num?)?.toInt() ?? 0,
      businessLimit:
          (me['business_limit'] as num?)?.toInt() ?? defaultBusinessLimit,
    );
  }

  /// The plan as seen through the account's own businesses (GET /v1/shops):
  /// each one's `plan` is its owner's account plan, so an owned business
  /// shows this account's Premium.
  factory AccountPlan.fromBusinesses(List<CloudBusiness> businesses) {
    final owned = [
      for (final business in businesses)
        if (business.isOwner) business,
    ];
    return AccountPlan(
      premium: owned.any((business) => business.premium == true),
      ownedBusinesses: owned.length,
      businessLimit: defaultBusinessLimit,
    );
  }

  /// An account with no business may always create its first one; another
  /// one needs Premium and room under the limit.
  bool get canAddBusiness =>
      ownedBusinesses == 0 || (premium && ownedBusinesses < businessLimit);

  bool get atLimit => premium && ownedBusinesses >= businessLimit;
}

/// A cloud provider, as the rest of the app sees it. [CloudService] holds exactly
/// one of these, so screens never learn the transport details.
abstract class CloudBackend {
  CloudUser? get currentUser;
  Stream<CloudUser?> get userChanges;

  /// What the sync engine talks to.
  SyncBackend get sync;

  /// True when sign-up is confirmed with a code typed into the app, and passwords
  /// can be reset from the app (the Storely API).
  bool get supportsEmailCodes;

  Future<CloudUser> signIn(String email, String password);

  /// Sign in with Google: gets a fresh single-use nonce from the server, asks
  /// [idTokenFor] for a Google ID token carrying it, and sends both. Throws
  /// [CloudMfaRequired] like [signIn], and [CloudGoogleLinkRequired] when the
  /// email already has an account that must be confirmed with [emailCode].
  Future<CloudUser> signInWithGoogle(
    GoogleIdTokenSource idTokenFor, {
    String? emailCode,
  });

  /// Emails a 6-digit sign-in code to [email] (see [CloudGoogleLinkRequired]).
  Future<void> sendSignInCode(String email);
  Future<SignUpResult> signUp(String email, String password);
  Future<void> signOut();

  /// False for accounts that only sign in with Google (no password).
  Future<bool> accountHasPassword();

  /// Deletes the signed-in account (see [ApiClient.deleteAccount]).
  Future<void> deleteAccount({
    String? password,
    String? googleIdToken,
    String? code,
    required bool deleteOwnedShops,
  });

  /// Second step of signing in when [CloudMfaRequired] was thrown.
  Future<CloudUser> completeMfa(String code);
  Future<void> verifyEmail(String email, String code);
  Future<void> resendVerificationCode(String email);
  Future<void> forgotPassword(String email);
  Future<void> resetPassword(String email, String code, String newPassword);

  /// True when the account belongs to any cloud shop. With [checkInvites]
  /// the server first accepts invites sent since sign-in.
  Future<bool> hasShopMembership({bool checkInvites = false});
  Future<void> registerShop(ShopRegistration shop);

  /// Every business the account belongs to, oldest membership first.
  Future<List<CloudBusiness>> listBusinesses();

  /// Invitations to the account's email that are not accepted yet.
  Future<List<BusinessInvite>> listMyInvites();

  /// Accepts the invitation to [shopId]; returns the server's status
  /// ('joined' or 'already_member').
  Future<String> acceptInvite(String shopId);

  /// The account's Premium and how many businesses it owns (GET /v1/me).
  /// Note: the server accepts pending invitations when the profile loads, so
  /// screens that list invitations use [AccountPlan.fromBusinesses] instead.
  Future<AccountPlan> fetchAccountPlan();
  Future<String?> fetchRole(String shopId);

  /// The caller's role and jobs in the shop; null when it cannot be read.
  Future<ShopAccess?> fetchAccess(String shopId);

  /// The shop's plan and cloud usage; null when it cannot be read right now.
  Future<CloudPlan?> fetchPlan(String shopId);

  Future<void> inviteMember(
    String shopId,
    String email,
    String role, {
    Set<ShopJob>? jobs,
  });
  Future<List<ShopMember>> listMembers(String shopId);
  Future<List<ShopInvite>> listPendingInvites(String shopId);

  /// Changes a member's role, jobs or both.
  Future<void> changeMember(
    String shopId,
    String userId, {
    String? role,
    Set<ShopJob>? jobs,
  });
  Future<void> removeMember(String shopId, String userId);
  Future<void> revokeInvite(String shopId, String inviteId);

  Future<void> dispose();
}
