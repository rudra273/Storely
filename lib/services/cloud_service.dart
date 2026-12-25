import 'sync_status.dart';
import 'sync/sync_coordinator.dart';
import 'sync/live_sync.dart';
import 'app_log.dart';
import 'app_status_service.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'auth/google_auth.dart';
import 'auth/installation_consent.dart';
import 'auth/mobile_access.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:http/http.dart' show ClientException;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../config/cloud_defaults.dart';
import '../db/account_partitions.dart';
import '../db/database_helper.dart';
import '../models/bill.dart';
import '../models/shop_job.dart';
import 'api/api_client.dart';
import 'api/http_client_factory.dart';
import 'api/token_store.dart';
import 'cloud/account_actions.dart';
import 'cloud/api_cloud_backend.dart';
import 'cloud/cloud_backend.dart';
import 'cloud/retired_cloud_settings.dart';
import 'app_lock_service.dart';
import 'app_settings_service.dart';
import 'backup_service.dart';
import 'portable_preferences_service.dart';
import 'reminder_service.dart';
import 'sync/cloud_sync_engine.dart';
import 'sync/native_sale_sync_backend.dart';
import 'sync/purchase_sync_backend.dart';
import 'sync/sync_backend.dart';

export 'cloud/cloud_backend.dart'
    show
        CloudEmailNotVerified,
        CloudGoogleLinkRequired,
        CloudMfaRequired,
        CloudUser,
        AccountPlan,
        BusinessInvite,
        CloudBusiness,
        ShopInvite,
        ShopMember,
        SignUpOutcome;
export 'sync/cloud_sync_engine.dart'
    show FirstSyncMode, CloudSyncResult, NativeSaleReconciliationReport;

/// Adding a business was refused: the account needs Premium
/// ([premiumRequired]) or already owns the most businesses Premium allows.
class AddBusinessRefused implements Exception {
  final bool premiumRequired;
  final String message;

  const AddBusinessRefused({
    required this.premiumRequired,
    required this.message,
  });

  @override
  String toString() => message;
}

/// One row of Store, Businesses: a business on this phone, in the account,
/// or both.
class BusinessEntry {
  final String shopId;
  final String name;

  /// The account's role in it ('owner', 'admin', 'staff'); null when the
  /// cloud could not be asked (offline) or it is on this phone only.
  final String? role;
  final bool? premium;
  final bool isOwner;

  /// On this phone, synced at least once: opens without internet.
  final bool onPhone;
  final bool active;

  const BusinessEntry({
    required this.shopId,
    required this.name,
    this.role,
    this.premium,
    this.isOwner = false,
    required this.onPhone,
    required this.active,
  });
}

/// What Store, Businesses shows.
class BusinessOverview {
  final List<BusinessEntry> businesses;
  final List<BusinessInvite> invites;

  /// Null when the account could not be read (offline, logged out).
  final AccountPlan? account;

  /// True when the cloud lists could not be loaded.
  final bool offline;

  const BusinessOverview({
    required this.businesses,
    this.invites = const [],
    this.account,
    this.offline = false,
  });
}

/// What logging in found: the account's businesses and open invitations, and
/// whether this phone already has business data of its own.
class SignInBusinesses {
  final List<CloudBusiness> businesses;
  final List<BusinessInvite> invites;
  final bool activeShopIsMember;
  final bool phoneHasData;

  const SignInBusinesses({
    required this.businesses,
    required this.invites,
    required this.activeShopIsMember,
    required this.phoneHasData,
  });

  /// Several businesses and none open here: the person picks one.
  bool get needsPicker =>
      !activeShopIsMember && !phoneHasData && businesses.length > 1;
}

/// Thrown when a draft handoff was already claimed or discarded on another device.
class DraftHandoffAlreadyClaimedException implements Exception {
  final String message;

  const DraftHandoffAlreadyClaimedException([
    this.message = 'This cart was already claimed on another device.',
  ]);

  @override
  String toString() => message;
}

/// A cross-device checkout draft handoff stored on the server.
class DraftHandoff {
  final String uuid;
  final String sourceDeviceLabel;
  final String label;
  final int itemCount;
  final List<Map<String, dynamic>> items;
  final Map<String, dynamic> metadata;
  final String status;
  final String? claimedByDevice;
  final DateTime? claimedAt;
  final DateTime? createdAt;

  const DraftHandoff({
    required this.uuid,
    required this.sourceDeviceLabel,
    this.label = '',
    required this.itemCount,
    this.items = const [],
    this.metadata = const {},
    this.status = 'available',
    this.claimedByDevice,
    this.claimedAt,
    this.createdAt,
  });

  factory DraftHandoff.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? [for (final item in rawItems) Map<String, dynamic>.from(item as Map)]
        : const <Map<String, dynamic>>[];
    final rawMetadata = json['metadata'];
    final parsedMetadata = rawMetadata is Map
        ? Map<String, dynamic>.from(rawMetadata)
        : const <String, dynamic>{};
    return DraftHandoff(
      uuid: json['uuid']?.toString() ?? '',
      sourceDeviceLabel:
          json['source_device_label']?.toString() ?? 'Another device',
      label: json['label']?.toString() ?? '',
      itemCount: (json['item_count'] as num?)?.toInt() ?? parsedItems.length,
      items: parsedItems,
      metadata: parsedMetadata,
      status: json['status']?.toString() ?? 'available',
      claimedByDevice: json['claimed_by_device']?.toString(),
      claimedAt: json['claimed_at'] is String
          ? DateTime.tryParse(json['claimed_at'] as String)
          : null,
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  /// Hydrates the handoff's JSON item payloads into [BillItem] instances,
  /// tolerating both mobile and web cart item shapes.
  List<BillItem> toBillItems() {
    final nowIso = DateTime.now().toIso8601String();
    double? asDouble(Object? v) =>
        v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);
    return [
      for (final raw in items)
        () {
          final map = Map<String, dynamic>.from(raw);
          map['product_name'] ??= map['productName'] ?? map['name'] ?? 'Item';
          map['product_uuid'] ??= map['productUuid'];
          map['selling_price_snapshot'] = asDouble(
            map['selling_price_snapshot'] ??
                map['sellingPriceSnapshot'] ??
                map['selling_price'] ??
                map['sellingPrice'] ??
                map['unit_price'] ??
                map['unitPrice'] ??
                map['price'] ??
                0.0,
          );
          map['gst_percent_snapshot'] = asDouble(
            map['gst_percent_snapshot'] ??
                map['gstPercentSnapshot'] ??
                map['gst_percent'] ??
                map['gstPercent'],
          );
          map['hsn_code_snapshot'] ??=
              map['hsnCodeSnapshot'] ?? map['hsn_code'] ?? map['hsnCode'];
          final cost = asDouble(
            map['cost_snapshot'] ?? map['costSnapshot'] ?? map['cost'],
          );
          if (cost != null) map['cost_snapshot'] = cost;
          final mrp = asDouble(
            map['mrp'] ?? map['mrp_price'] ?? map['mrpPrice'],
          );
          if (mrp != null) map['mrp'] = mrp;
          map['item_type_snapshot'] ??=
              map['itemTypeSnapshot'] ?? map['item_type'] ?? map['itemType'];
          map['tax_type_snapshot'] ??=
              map['taxTypeSnapshot'] ?? map['tax_type'] ?? map['taxType'];
          final cess = asDouble(
            map['cess_percent_snapshot'] ??
                map['cessPercentSnapshot'] ??
                map['cess_percent'] ??
                map['cessPercent'],
          );
          if (cess != null) map['cess_percent_snapshot'] = cess;
          map['quantity'] = asDouble(map['quantity'] ?? map['qty'] ?? 1) ?? 1.0;
          map['discount_mode'] ??= map['discountMode'];
          final discVal = asDouble(
            map['discount_value'] ?? map['discountValue'],
          );
          if (discVal != null) map['discount_value'] = discVal;
          map['tax_mode'] ??= map['taxMode'];
          map['created_at'] ??= nowIso;
          map.remove('id');
          map.remove('bill_id');
          map.remove('bill_uuid');
          return BillItem.fromMap(map)
            ..draftQuantityInput = map['draft_quantity_input'] is String
                ? map['draft_quantity_input'] as String
                : null;
        }(),
    ];
  }
}

/// Storely's API is the only supported cloud backend.
enum CloudBackendMode { storelyApi }

class CloudConfig {
  final String url;
  const CloudConfig.api(this.url);

  bool get isValid {
    final uri = Uri.tryParse(url);
    return uri != null && uri.host.isNotEmpty && uri.scheme == 'https';
  }
}

enum CloudSyncPhase { idle, syncing }

/// Where the signed-in user stands relative to a cloud shop.
///
/// [unknown] — not resolved yet (not signed in, or before first sync attempt).
/// [member] — belongs to a shop; normal sync applies.
/// [needsRegistration] — signed in but belongs to no shop and has no pending
/// invite. The UI should offer "Register your shop" (owner) instead of erroring.
enum CloudMembership { unknown, member, needsRegistration }

/// How to treat existing local data on the very first cloud sync.
///
/// [uploadExisting] — push all current local data up to the cloud.
/// [startFresh] — leave existing local data local-only; only data created/edited
/// after this point syncs.

class CloudState {
  final CloudConfig? config;
  final CloudBackendMode mode;
  final CloudUser? user;
  final CloudSyncPhase phase;
  final CloudMembership membership;

  /// True when the first sync found existing local data and is waiting for the
  /// user to choose upload-existing vs start-fresh.
  final bool firstSyncChoicePending;
  final DateTime? lastSyncedAt;
  final String? message;
  final String? error;

  /// The current user's role in the cloud shop: 'owner', 'admin', 'staff',
  /// or null when not logged in / not yet resolved.
  final String? shopRole;

  /// What the owner lets this staff member do, as the server last said; null
  /// when it did not say (an older server, or not known yet).
  final Set<ShopJob>? shopJobs;

  /// The shop's plan and cloud usage after the last sync (null until known).
  final CloudPlan? plan;

  /// Items and bills kept on this phone because the free plan is full.
  final int heldProducts;
  final int heldBills;

  /// Every queued row waiting on them (bill lines, payments, stock moves too).
  final int heldRecords;

  /// The shop open on this phone is registered under another account
  /// (`409 shop_taken`). Sync stops until the person chooses what to do.
  final bool shopOwnedElsewhere;

  /// Signed in, but the app could not yet check (no internet) whether the
  /// data on this phone belongs to this account. Nothing is shown until then.
  final bool accountCheckPending;

  /// The phone's old data never synced and its owner is unknown: ask the
  /// signed-in person (S6) whether it is theirs. Nothing opens until then.
  final LegacyShopSummary? legacyChoice;

  /// The open shop's name as stored on this phone, while
  /// [shopOwnedElsewhere] (R1). Never the owner: the server names none.
  final String? ownedElsewhereShopName;

  const CloudState({
    this.config,
    this.mode = CloudBackendMode.storelyApi,
    this.user,
    this.phase = CloudSyncPhase.idle,
    this.membership = CloudMembership.unknown,
    this.firstSyncChoicePending = false,
    this.lastSyncedAt,
    this.message,
    this.error,
    this.shopRole,
    this.shopJobs,
    this.plan,
    this.heldProducts = 0,
    this.heldBills = 0,
    this.heldRecords = 0,
    this.shopOwnedElsewhere = false,
    this.accountCheckPending = false,
    this.legacyChoice,
    this.ownedElsewhereShopName,
  });

  /// The app stays closed while the phone's data owner is being settled
  /// (S6 or S7).
  bool get holdsApp => accountCheckPending || legacyChoice != null;

  bool get isConfigured => config != null;

  /// True when some records are kept on this phone only (free plan full).
  bool get hasHeldBack => heldProducts > 0 || heldBills > 0;
  bool get isSignedIn => user != null;
  bool get isSyncing => phase == CloudSyncPhase.syncing;

  /// True when the user is logged in but not yet attached to any cloud shop —
  /// the app should prompt them to register a shop.
  bool get needsShopRegistration =>
      isSignedIn && membership == CloudMembership.needsRegistration;

  /// True when the signed-in user is an owner or admin of the cloud shop.
  /// Also true when cloud is not configured (local-only mode — no restrictions)
  /// and when the account belongs to no cloud shop: the only shop is the one
  /// on this phone, and it is theirs.
  bool get isAdmin =>
      !isConfigured ||
      !isSignedIn ||
      membership == CloudMembership.needsRegistration ||
      shopRole == 'owner' ||
      shopRole == 'admin';

  /// Whether this person may do [job]. Everything for whoever is [isAdmin].
  bool can(ShopJob job) => jobs.contains(job);

  Set<ShopJob> get jobs => isAdmin ? ShopJob.all : jobsFor(shopRole, shopJobs);

  /// Changes when the person's role or jobs do.
  String get access => '$shopRole ${ShopJob.names(jobs).join(' ')}';

  /// Cost price and profit: whoever buys stock or reads the reports.
  bool get seesCost => can(ShopJob.purchases) || can(ShopJob.reports);

  /// True when the device is signed into a cloud shop and can use cross-device
  /// draft handoff. Local-only mode always returns false.
  bool get canUseDraftHandoff =>
      isConfigured && isSignedIn && membership == CloudMembership.member;

  /// True when the device is signed into a cloud shop and this person may
  /// invoke online purchase/supplier mutations.
  bool get isCloudLinkedBuyer =>
      isConfigured &&
      isSignedIn &&
      membership == CloudMembership.member &&
      can(ShopJob.purchases);

  CloudState copyWith({
    CloudConfig? config,
    bool clearConfig = false,
    CloudBackendMode? mode,
    CloudUser? user,
    bool clearUser = false,
    CloudSyncPhase? phase,
    CloudMembership? membership,
    bool? firstSyncChoicePending,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
    String? message,
    bool clearMessage = false,
    String? error,
    bool clearError = false,
    String? shopRole,
    bool clearShopRole = false,
    Set<ShopJob>? shopJobs,
    bool clearShopJobs = false,
    CloudPlan? plan,
    bool clearPlan = false,
    int? heldProducts,
    int? heldBills,
    int? heldRecords,
    bool? shopOwnedElsewhere,
    bool? accountCheckPending,
    LegacyShopSummary? legacyChoice,
    bool clearLegacyChoice = false,
    String? ownedElsewhereShopName,
  }) {
    return CloudState(
      config: clearConfig ? null : config ?? this.config,
      mode: mode ?? this.mode,
      user: clearUser ? null : user ?? this.user,
      phase: phase ?? this.phase,
      membership: membership ?? this.membership,
      firstSyncChoicePending:
          firstSyncChoicePending ?? this.firstSyncChoicePending,
      lastSyncedAt: clearLastSyncedAt
          ? null
          : lastSyncedAt ?? this.lastSyncedAt,
      message: clearMessage ? null : message ?? this.message,
      error: clearError ? null : error ?? this.error,
      shopRole: clearShopRole ? null : shopRole ?? this.shopRole,
      // Jobs belong to the role they came with.
      shopJobs:
          clearShopRole ||
              clearShopJobs ||
              (shopJobs == null &&
                  shopRole != null &&
                  shopRole != this.shopRole)
          ? null
          : shopJobs ?? this.shopJobs,
      plan: clearPlan ? null : plan ?? this.plan,
      heldProducts: heldProducts ?? this.heldProducts,
      heldBills: heldBills ?? this.heldBills,
      heldRecords: heldRecords ?? this.heldRecords,
      shopOwnedElsewhere: shopOwnedElsewhere ?? this.shopOwnedElsewhere,
      accountCheckPending: accountCheckPending ?? this.accountCheckPending,
      legacyChoice: clearLegacyChoice
          ? null
          : legacyChoice ?? this.legacyChoice,
      ownedElsewhereShopName: (shopOwnedElsewhere ?? this.shopOwnedElsewhere)
          ? ownedElsewhereShopName ?? this.ownedElsewhereShopName
          : null,
    );
  }
}

/// Records on this phone not in the cloud yet (see
/// [CloudService.localAccountDataSummary]).
class LocalAccountData {
  final String email;

  /// Businesses on this phone for this account, id → name.
  final Map<String, String> shopNames;

  /// Records not in the cloud yet, per business id.
  final Map<String, int> unsynced;

  /// Free plan, the open business: items and bills over the limit, which
  /// cannot reach the cloud without Premium.
  final int heldProducts;
  final int heldBills;
  final bool online;

  /// The sync just before this summary finished without an error.
  final bool synced;

  /// The open business's name, for the summary box.
  final String activeShopName;

  /// A backup file of this account's data was shared this session (S4
  /// unlocks "Remove anyway").
  final bool backupSavedThisSession;

  const LocalAccountData({
    required this.email,
    required this.shopNames,
    required this.unsynced,
    required this.heldProducts,
    required this.heldBills,
    required this.online,
    required this.synced,
    required this.activeShopName,
    required this.backupSavedThisSession,
  });

  int get unsyncedTotal => unsynced.values.fold(0, (a, b) => a + b);
  bool get hasHeldBack => heldProducts + heldBills > 0;
}

/// S6: the phone's never-synced shop, for "Use this phone's shop?".
class LegacyShopSummary {
  final String shopName;
  final int items;
  final int bills;

  const LegacyShopSummary({
    required this.shopName,
    required this.items,
    required this.bills,
  });
}

enum RemoveLocalDataResult {
  removed,
  signedOut,
  offline,
  syncFailed,
  unsynced,
  heldBack,
  lockRefused,

  /// [CloudService.removeLocalAccountData] with `allowHeldLoss` but no
  /// backup file saved this session (S4: back up first).
  backupNeeded,
}

class CloudService with WidgetsBindingObserver implements AccountActions {
  CloudService._();

  final mobileAccess = MobileAccess();
  Future<bool> Function()? confirmReplacement;
  bool sessionEnded = false;
  Timer? _staffCheck;

  void openWorkspace() {
    final shop = _stateShopId;
    if (shop == null || accountApi == null || state.value.holdsApp) return;
    mobileAccess.enter(shop);
    if (mobileAccess.owner && state.value.shopRole != 'owner') {
      state.value = state.value.copyWith(shopRole: 'owner');
    }
    if (!mobileAccess.owner) {
      unawaited(ReminderService.instance.cancelAll());
    } else {
      unawaited(ReminderService.instance.refresh());
    }
    _staffCheck?.cancel();
    _staffCheck = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_foreground && mobileAccess.active && !mobileAccess.owner) {
        unawaited(verifyAccess());
      }
    });
    unawaited(verifyAccess());
  }

  Future<void> verifyAccess({bool cover = false}) async {
    final api = accountApi;
    final shop = _stateShopId;
    final actor = api?.user;
    if (api == null || actor == null || shop == null || !mobileAccess.active) {
      return;
    }
    if (cover) mobileAccess.interrupt();
    final wasBlocked = mobileAccess.status.value != AccessCheck.open;
    await mobileAccess.check(
      api,
      shop,
      granted: (role, jobs) {
        if (_stateShopId != shop || actor.id != _partitionUser) return;
        final before = state.value;
        state.value = before.copyWith(
          membership: CloudMembership.member,
          shopRole: role,
          shopJobs: jobs,
          clearShopJobs: jobs == null,
        );
        // Other records to see, or fewer: the next sync sorts them out.
        if (before.shopRole != null &&
            !setEquals(before.jobs, state.value.jobs)) {
          unawaited(syncNow(reason: 'Staff jobs changed'));
        }
      },
      removed: () async {
        _live.stop();
        await _inPartitionQueue(() async {
          await _quietSync();
          if (_stateShopId != shop ||
              !identical(api.user, actor) ||
              mobileAccess.status.value != AccessCheck.denied ||
              _switching) {
            return;
          }
          await ReminderService.instance.cancelAll();
          await _clearSharedTempFiles();
          if (_stateShopId == shop &&
              identical(api.user, actor) &&
              !_switching &&
              mobileAccess.status.value == AccessCheck.denied) {
            await DatabaseHelper.instance.discardStaffCache(shop);
            shopGeneration.value++;
          }
        });
      },
    );
    if (wasBlocked &&
        _syncInFlight == null &&
        mobileAccess.covers(shop) &&
        identical(actor, api.user)) {
      unawaited(syncNow(reason: 'Access verified'));
    }
  }

  Future<void> _authorizeCheckout(String shop) async {
    final actor = accountApi?.user;
    if (actor == null ||
        actor.id != _partitionUser ||
        shop != _stateShopId ||
        _switching) {
      throw StateError('Open the business again before billing.');
    }
    if (!mobileAccess.owns(shop)) await verifyAccess();
    if ((!mobileAccess.owns(shop) && !mobileAccess.justConfirmed) ||
        !mobileAccess.covers(shop) ||
        !identical(accountApi?.user, actor) ||
        _switching ||
        shop != _stateShopId) {
      throw StateError('Connect and check access before billing.');
    }
  }

  Future<void> returnToOwnedBusiness() async {
    final shops = await DatabaseHelper.instance.localShops();
    final mine = shops.where((s) => mobileAccess.owns(s.id)).firstOrNull;
    try {
      if (mine != null) {
        await switchBusiness(mine.id);
      } else if (mobileAccess.owned.isNotEmpty) {
        await switchBusiness(mobileAccess.owned.first);
      }
    } on Object catch (error, stack) {
      AppLog.error('Open owned business', error, stack);
      if (mobileAccess.active) openWorkspace();
    }
  }

  Future<void> _rememberBusinesses(List<CloudBusiness> shops) async {
    final actor = accountApi?.user;
    if (actor == null) return;
    for (final b in shops) {
      if (b.isOwner == (b.role == 'owner')) {
        await mobileAccess.remember(actor.id, b.shopId, b.role);
      }
    }
  }

  static final instance = CloudService._();

  static const _urlKey = 'storely_cloud_url';
  static const _anonKeyKey = 'storely_cloud_anon_key';
  static const _modeKey = 'storely_cloud_backend_mode';
  static const _apiUserKey = 'storely_api_last_user';
  static const _accountNameKey = 'storely_account_name';
  static const _accessKey = 'storely_last_shop_access';

  final state = ValueNotifier<CloudState>(const CloudState());

  /// Goes up each time the phone switches business; the app root is keyed
  /// on it, so every screen and cached state reloads for the new business.
  final shopGeneration = ValueNotifier<int>(0);

  /// The business [state]'s role and plan belong to.
  String? _stateShopId;
  bool _switching = false;
  bool _downloadingBusiness = false;
  Map<String, dynamic>? _accessCache;
  final _connectivity = Connectivity();
  CloudBackend? _backend;
  StreamSubscription<CloudUser?>? _userSubscription;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _autoSyncTimer;
  Timer? _debounceTimer;
  final _coordinator = SyncCoordinator();
  final _live = LiveSync();
  bool _foreground = true;
  Future<void>? get _syncInFlight => _coordinator.running;
  bool _rememberingAccess = false;

  /// True when sign-up is confirmed with a code typed into the app and passwords
  /// can be reset from the app (the Storely API), not by emailed link.
  bool get supportsEmailCodes => _backend?.supportsEmailCodes ?? false;

  /// The signed-in account's Storely API client (null when logged out). For
  /// account requests outside sync, such as Premium requests.
  ApiClient? get accountApi {
    final backend = _backend;
    if (backend is! ApiCloudBackend || backend.currentUser == null) return null;
    return backend.api;
  }

  Future<void> initialize() async {
    if (AccountPartitions.enabled) {
      DatabaseHelper.instance.authorizeCheckout = _authorizeCheckout;
    }
    BackupService.allowedShops = () {
      if (!mobileAccess.owner ||
          accountApi?.user?.id != _partitionUser ||
          _switching ||
          !mobileAccess.owns(_stateShopId)) {
        throw const BackupException('Only a business owner can make a backup.');
      }
      return mobileAccess.owned;
    };
    PortablePreferencesService.install(
      authUser: () => _backend?.currentUser?.id,
    );
    await PortablePreferencesService.ready();
    bool canManage() =>
        state.value.isAdmin &&
        (!mobileAccess.active || mobileAccess.status.value == AccessCheck.open);
    DatabaseHelper.instance.assertAdminMutation = () async {
      if (!canManage()) {
        throw StateError(
          'Only a shop owner/admin can change catalog or store settings.',
        );
      }
    };
    DatabaseHelper.instance.isAdminMutationAllowed = canManage;
    DatabaseHelper.instance.isJobAllowed = (job) =>
        state.value.can(job) &&
        // Billing keeps its own check ([_authorizeCheckout]).
        (job == ShopJob.billing ||
            !mobileAccess.active ||
            mobileAccess.status.value == AccessCheck.open) &&
        // Buying works out the new cost from the old one.
        (job != ShopJob.purchases || !_viewWaiting);
    DatabaseHelper.instance.isPremiumShop = () => state.value.plan?.premium;
    DatabaseHelper.instance.auditActor = () => state.value.user?.email;
    if (!_rememberingAccess) {
      _rememberingAccess = true;
      state.addListener(_rememberAccess);
    }
    final prefs = await SharedPreferences.getInstance();
    await retireLegacyCloudSettings(prefs);
    final mode = _readMode(prefs);
    _stateShopId = await DatabaseHelper.instance.currentShopId();
    _viewWaiting = await DatabaseHelper.instance.isMemberViewWaiting(
      _stateShopId!,
    );
    final lastSync = await DatabaseHelper.instance.getCloudSyncState(
      lastSyncKey(_stateShopId!),
    );
    final config = _resolveConfig(prefs, mode);
    state.value = state.value.copyWith(
      config: config,
      mode: mode,
      lastSyncedAt: lastSync == null ? null : DateTime.tryParse(lastSync),
      clearError: true,
    );
    if (config != null) {
      await _startBackend(config, mode);
    } else {
      await _updatePreferenceAuth(null);
    }
    _connectivitySubscription ??= _connectivity.onConnectivityChanged.listen((
      results,
    ) {
      if (results.contains(ConnectivityResult.none)) {
        mobileAccess.interrupt();
      } else {
        if (state.value.accountCheckPending) {
          unawaited(retryAccountCheck());
        } else {
          unawaited(verifyAccess());
          syncNow(reason: 'Back online');
        }
      }
    });

    WidgetsBinding.instance.addObserver(this);
    _autoSyncTimer ??= Timer.periodic(const Duration(minutes: 3), (_) {
      if (state.value.isConfigured && state.value.isSignedIn) {
        unawaited(verifyAccess());
        syncNow(reason: 'Auto sync');
      }
    });

    DatabaseHelper.instance.onDatabaseChanged = () {
      BackupService.invalidateShare();
      if (!state.value.isConfigured || !state.value.isSignedIn) return;
      SyncStatus.instance.refresh();
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(seconds: 2), () {
        syncNow(reason: 'Local data changed');
      });
    };
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _live.stop();
      mobileAccess.interrupt();
    }
    if (state == AppLifecycleState.resumed) {
      if (this.state.value.isConfigured && this.state.value.isSignedIn) {
        unawaited(verifyAccess(cover: true));
        syncNow(reason: 'App resumed');
      }
    }
  }

  /// Enable Storely API access explicitly. Local-only use never enables it.
  Future<void> useStorelyCloud() async {
    if (!CloudDefaults.isAvailable) {
      throw StateError(
        'Cloud activation is not available in this build. Your data stays on this device.',
      );
    }
    final config = CloudConfig.api(
      CloudDefaults.apiUrl.replaceFirst(RegExp(r'/+$'), ''),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, CloudBackendMode.storelyApi.name);
    await prefs.remove(_urlKey);
    await prefs.remove(_anonKeyKey);
    await _startBackend(config, CloudBackendMode.storelyApi, reset: true);
    state.value = state.value.copyWith(
      config: config,
      mode: CloudBackendMode.storelyApi,
      user: _backend?.currentUser,
      message: 'Storely Cloud enabled',
      clearError: true,
    );
  }

  CloudBackendMode _readMode(SharedPreferences prefs) =>
      CloudBackendMode.storelyApi;

  CloudConfig? _resolveConfig(SharedPreferences prefs, CloudBackendMode mode) {
    // Only an explicitly saved API mode can reconnect. Legacy preferences never
    // migrate into an account or upload local records automatically.
    if (prefs.getString(_modeKey) != CloudBackendMode.storelyApi.name ||
        !CloudDefaults.isAvailable) {
      return null;
    }
    return CloudConfig.api(
      CloudDefaults.apiUrl.replaceFirst(RegExp(r'/+$'), ''),
    );
  }

  Future<void> clearConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_urlKey);
    await prefs.remove(_anonKeyKey);
    await prefs.remove(_modeKey);
    await prefs.remove(_apiUserKey);
    // Reset the first-sync watermark so reconnecting cloud is a true fresh
    // start: the upload-vs-fresh choice will be offered again, instead of the
    // device assuming everything was already synced.
    await CloudSyncEngine.resetProgress(DatabaseHelper.instance);
    final backend = _backend;
    if (backend is ApiCloudBackend) {
      // Turning cloud off should also end this phone's session on the server.
      try {
        await backend.signOut();
      } on Object {
        // Offline: the token is wiped locally either way.
      }
    }
    await _stopBackend();
    await _updatePreferenceAuth(null);
    state.value = const CloudState(message: 'Cloud sync disabled');
  }

  @override
  Future<void> signIn(
    String email,
    String password, {
    bool syncAfterAuth = true,
  }) async {
    final user = await _requireBackend().signIn(email, password);
    await _signedIn(user, 'Logged in', syncAfterAuth);
  }

  /// Shows Google's account picker and signs in to Storely with that account.
  ///
  /// Turns on the Storely API first if this phone never used it. Each attempt
  /// uses a fresh single-use nonce from the server. Throws
  /// [GoogleAuthCancelled] if the person backs out, [CloudMfaRequired] when
  /// the account has two-factor on (finish with [completeMfa]), and
  /// [CloudGoogleLinkRequired] when the email already has an account: send a
  /// code with [sendGoogleLinkCode], then call this again with [emailCode].
  Future<void> signInWithGoogle({
    bool syncAfterAuth = true,
    String? emailCode,
  }) async {
    if (!state.value.isConfigured) await useStorelyCloud();
    final user = await _requireBackend().signInWithGoogle(
      (nonce) => GoogleAuth.idToken(nonce: nonce),
      emailCode: emailCode,
    );
    await _signedIn(user, 'Logged in', syncAfterAuth);
  }

  /// Emails the code that links Google to an existing account (see
  /// [CloudGoogleLinkRequired]).
  Future<void> sendGoogleLinkCode(String email) =>
      _requireBackend().sendSignInCode(email);

  /// Second step of logging in, after [CloudMfaRequired].
  @override
  Future<void> completeMfa(String code, {bool syncAfterAuth = true}) async {
    final user = await _requireBackend().completeMfa(code);
    await _signedIn(user, 'Logged in', syncAfterAuth);
  }

  Future<SignUpOutcome> signUp(
    String email,
    String password, {
    bool syncAfterAuth = true,
  }) async {
    final result = await _requireBackend().signUp(email, password);
    if (result.outcome == SignUpOutcome.signedIn) {
      await _updatePreferenceAuth(result.user?.id);
    }
    state.value = state.value.copyWith(
      user: result.user,
      message: switch (result.outcome) {
        SignUpOutcome.signedIn => 'Account created',
        SignUpOutcome.emailCodeSent =>
          'Account created. Enter the code we emailed you.',
      },
      clearError: true,
    );
    if (syncAfterAuth && result.outcome == SignUpOutcome.signedIn) {
      unawaited(syncNow(reason: 'Signed up'));
    }
    return result.outcome;
  }

  /// Confirms a new account with the 6-digit code that was emailed.
  @override
  Future<void> verifyEmail(String email, String code) =>
      _requireBackend().verifyEmail(email, code);

  @override
  Future<void> resendVerificationCode(String email) =>
      _requireBackend().resendVerificationCode(email);

  /// Emails a code for resetting the password.
  @override
  Future<void> forgotPassword(String email) =>
      _requireBackend().forgotPassword(email);

  @override
  Future<void> resetPassword(String email, String code, String newPassword) =>
      _requireBackend().resetPassword(email, code, newPassword);

  Future<void> _updatePreferenceAuth(String? userId) async {
    try {
      await PortablePreferencesService.onAuthChanged(userId);
    } catch (error, stack) {
      AppLog.error('Restore private preferences', error, stack);
      await PortablePreferencesService.clearVisibleProjection(
        expectedUser: userId,
      );
    }
  }

  Future<void> _signedIn(
    CloudUser user,
    String message,
    bool syncAfterAuth,
  ) async {
    await _enterPartitionFor(user);
    await _updatePreferenceAuth(user.id);
    state.value = state.value.copyWith(
      user: user,
      message: message,
      clearError: true,
    );
    if (syncAfterAuth) unawaited(syncNow(reason: message));
  }

  Future<bool> currentUserHasShopMembership({bool checkInvites = false}) async {
    final backend = _requireBackend();
    if (backend.currentUser == null) return false;
    final member = await backend.hasShopMembership(checkInvites: checkInvites);
    if (!member && backend.currentUser != null) {
      final db = DatabaseHelper.instance;
      final id = await db.currentShopId();
      if (mobileAccess.delegated(id) ||
          await db.getCloudSyncState(lastSyncKey(id)) != null) {
        return false;
      }
      // Confirmed by the server: no cloud shop yet, so the shop on this phone
      // is theirs to set up (see [CloudState.isAdmin]).
      if (await db.getCloudSyncState('device_code:$id') == null &&
          (await db.localShops()).any((s) => s.id == id && s.ready) &&
          await db.getCloudSyncState('restored_numbering_id') == null &&
          !await db.hasLocalBusinessDataForCloud()) {
        await mobileAccess.remember(backend.currentUser!.id, id, 'owner');
      }
      state.value = state.value.copyWith(
        membership: CloudMembership.needsRegistration,
        clearShopRole: true,
      );
    }
    return member;
  }

  /// Keeps the last membership and role the server confirmed, per business,
  /// so a signed-in person keeps their rights after a restart (or a switch of
  /// business) with no internet.
  void _rememberAccess() {
    final current = state.value;
    final userId = current.user?.id;
    final shopId = _stateShopId;
    if (userId == null ||
        shopId == null ||
        current.membership == CloudMembership.unknown) {
      return;
    }
    final cache = _accessCache;
    final shops = cache != null && cache['user'] == userId
        ? Map<String, dynamic>.from(cache['shops'] as Map? ?? const {})
        : <String, dynamic>{};
    final entry = {
      'membership': current.membership.name,
      'role': current.shopRole,
      if (current.shopJobs case final jobs?) 'jobs': ShopJob.names(jobs),
    };
    final previous = shops[shopId];
    if (previous is Map &&
        previous['membership'] == entry['membership'] &&
        previous['role'] == entry['role'] &&
        listEquals(previous['jobs'] as List?, entry['jobs'] as List?)) {
      return;
    }
    shops[shopId] = entry;
    final value = {'user': userId, 'shops': shops};
    _accessCache = value;
    unawaited(
      SharedPreferences.getInstance().then(
        (prefs) => prefs.setString(_accessKey, jsonEncode(value)),
      ),
    );
  }

  /// Restores [_rememberAccess] for the same person and the active business;
  /// sync later corrects it.
  Future<void> _restoreAccess(String? userId) async {
    if (userId == null || state.value.membership != CloudMembership.unknown) {
      return;
    }
    final shopId =
        _stateShopId ?? await DatabaseHelper.instance.currentShopId();
    final raw = (await SharedPreferences.getInstance()).getString(_accessKey);
    if (raw == null) return;
    try {
      final saved = jsonDecode(raw) as Map<String, dynamic>;
      if (saved['user'] != userId) return;
      _accessCache = saved;
      final entry = (saved['shops'] as Map?)?[shopId];
      if (entry is! Map) return;
      final membership = CloudMembership.values
          .asNameMap()[entry['membership']];
      if (membership == null || membership == CloudMembership.unknown) return;
      if (state.value.user?.id != userId ||
          state.value.membership != CloudMembership.unknown ||
          _stateShopId != shopId) {
        return;
      }
      state.value = state.value.copyWith(
        membership: membership,
        shopRole: entry['role'] as String?,
        shopJobs: ShopJob.parse(entry['jobs']),
      );
    } on Object {
      /* A damaged cache is ignored; the next sync sets the real access. */
    }
  }

  /// Register the local shop in the cloud and make the signed-in user its
  /// owner (atomic on the server), then run a full sync.
  ///
  /// Used by the "Register your shop" flow when a signed-in owner belongs to no
  /// cloud shop yet.
  Future<void> registerShop() async {
    final backend = _requireBackend();
    if (backend.currentUser == null) {
      throw StateError('Log in before registering a shop.');
    }
    await _registerLocalShop(backend);
    state.value = state.value.copyWith(
      membership: CloudMembership.member,
      shopRole: 'owner',
      message: 'Shop registered',
      clearError: true,
    );
    await syncNow(reason: 'Shop registered');
  }

  /// Registers this phone's shop in the cloud with the signed-in user as owner.
  Future<void> _registerLocalShop(CloudBackend backend) async {
    final profile = await DatabaseHelper.instance.getShopProfile();
    final shopId = await DatabaseHelper.instance.currentShopId();
    final actor = backend.currentUser?.id;
    if (mobileAccess.delegated(shopId)) {
      throw StateError('This business belongs to another owner.');
    }
    await backend.registerShop(
      ShopRegistration(
        shopId: shopId,
        name: profile?.name ?? 'My Shop',
        phone: profile?.phone,
        email: profile?.email,
        gstin: profile?.gstin,
        address: profile?.address,
        profile: profile,
        createdAt: profile?.createdAt,
        updatedAt: profile?.updatedAt,
      ),
    );
    // An idempotent registration may also mean already_member.
    if (actor != null && await backend.fetchRole(shopId) == 'owner') {
      await mobileAccess.remember(actor, shopId, 'owner');
    }
  }

  /// Lets an existing owner/admin member re-offer the first-sync data choice.
  ///
  /// Resets the local sync baseline so the next sync is treated as a first sync.
  /// Use this when a device already belongs to a cloud shop but local data was
  /// never uploaded (e.g. an earlier sync finalized without pushing). Re-running
  /// sync will surface the "upload existing vs start fresh" prompt again.
  Future<void> resyncExistingData() async {
    await CloudSyncEngine.resetProgress(DatabaseHelper.instance);
    state.value = state.value.copyWith(
      clearLastSyncedAt: true,
      message: 'Checking existing data…',
      clearError: true,
    );
    await syncNow(reason: 'Re-checking existing data');
  }

  /// Resolve the first-sync data choice: upload existing local data, or start
  /// fresh (existing data stays local-only). Runs the sync with that decision.
  Future<void> chooseFirstSync(FirstSyncMode mode) async {
    state.value = state.value.copyWith(firstSyncChoicePending: false);
    await syncNow(
      reason: mode == FirstSyncMode.uploadExisting
          ? 'Uploading existing data'
          : 'Starting fresh',
      firstSyncMode: mode,
    );
  }

  // ── Accounts on this phone (one database each) ─────────────────────────
  //
  // Every account that signs in here gets its own local database file, so
  // one account never sees another's shops (docs/mobile-access-architecture.md).
  // While nobody is signed in an empty "lobby" file is open.

  /// The account whose database is open; sync runs only for that account.
  String? _partitionUser;
  Future<void> _partitionQueue = Future<void>.value();

  Future<T> _inPartitionQueue<T>(Future<T> Function() action) {
    final next = _partitionQueue.then((_) => action());
    _partitionQueue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// Opens [user]'s own database, binding or setting aside the phone's
  /// pre-partition database the first time. With no internet, when the old
  /// database's owner cannot be checked, [CloudState.accountCheckPending] is
  /// set and nothing opens until [retryAccountCheck].
  Future<void> _enterPartitionFor(CloudUser user) {
    if (!AccountPartitions.enabled) return Future<void>.value();
    return _inPartitionQueue(() async {
      await mobileAccess.load(user.id);
      final own = AccountPartitions.fileFor(user.id);
      if (_partitionUser == user.id && DatabaseHelper.databaseFileName == own) {
        return;
      }
      await _quietSync();
      final ready = await _resolvePartition(user, own);
      if (!ready) {
        _partitionUser = null;
        final ask = _legacyQuestion;
        state.value = state.value.copyWith(
          accountCheckPending: ask == null,
          legacyChoice: ask,
          clearLegacyChoice: ask == null,
          clearShopRole: true,
          clearPlan: true,
        );
        return;
      }
      final registry = await AccountPartitions.load();
      registry.accounts[user.id] = PartitionAccount(
        file: own,
        email: user.email,
      );
      registry.active = user.id;
      await AccountPartitions.save(registry);
      if (DatabaseHelper.databaseFileName != own) {
        await DatabaseHelper.instance.reopenAs(own);
      }
      await _partitionOpened(user.id);
      state.value = state.value.copyWith(
        accountCheckPending: false,
        clearLegacyChoice: true,
      );
      AppLog.info('Account data opened on this phone');
    });
  }

  /// S6: the person said whether the phone's never-synced shop is theirs.
  /// [useForMyAccount] true binds it to them (it uploads on the next sync);
  /// false sets it aside, hidden, and opens a new empty shop.
  Future<void> resolveLegacyChoice({required bool useForMyAccount}) async {
    _legacyAnswer = useForMyAccount;
    await retryAccountCheck();
  }

  /// Retries the ownership check after [CloudState.accountCheckPending].
  Future<void> retryAccountCheck() async {
    final user = _backend?.currentUser;
    if (user == null) return;
    await _enterPartitionFor(user);
    if (!state.value.holdsApp) {
      unawaited(syncNow(reason: 'Logged in'));
    }
  }

  Future<void> restoreAccountBackup(List<int> bytes) async {
    if (AccountPartitions.enabled && !mobileAccess.owner) {
      throw const BackupException(
        'Only a business owner can restore a backup.',
      );
    }
    final user = _backend?.currentUser?.id;
    await _inPartitionQueue(() async {
      if (_switching) throw StateError('A business switch is in progress.');
      _switching = true;
      try {
        await _quietSync();
        if (AccountPartitions.enabled &&
            (user == null ||
                user != _partitionUser ||
                user != _backend?.currentUser?.id ||
                DatabaseHelper.databaseFileName !=
                    AccountPartitions.fileFor(user))) {
          throw const BackupException('Log in to the original account first.');
        }
        if (AccountPartitions.enabled &&
            (!mobileAccess.owner ||
                !mobileAccess.covers(
                  await DatabaseHelper.instance.currentShopId(),
                ))) {
          throw const BackupException(
            'Open your own business before restoring.',
          );
        }
        await BackupService.restore(
          bytes,
          owners: AccountPartitions.enabled ? mobileAccess.owned : null,
        );
        _resetShopState(await DatabaseHelper.instance.currentShopId());
        await _restoreAccess(user);
        final backend = _backend;
        if (backend is ApiCloudBackend) backend.api.forgetDeviceId();
      } finally {
        _switching = false;
      }
    });
    openWorkspace();
    unawaited(syncNow(reason: 'Restored account backup'));
  }

  /// Stops sync work before the database file changes.
  Future<void> _quietSync() async {
    _live.stop();
    _debounceTimer?.cancel();
    final inFlight = _syncInFlight;
    if (inFlight != null) {
      try {
        await inFlight;
      } on Object {
        /* The sync reported its own failure. */
      }
    }
  }

  /// Makes [own] ready for [user]: already there, the phone's old database
  /// when it is theirs, an orphan database they are a member of, or a new
  /// empty file. False when the old database's owner cannot be checked yet.
  Future<bool> _resolvePartition(CloudUser user, String own) async {
    final registry = await AccountPartitions.load();
    if (await AccountPartitions.exists(own)) {
      return true;
    }
    List<String>? cloudShops;
    final owned = <String>{};
    try {
      final businesses = await _requireBackend().listBusinesses();
      cloudShops = [for (final business in businesses) business.shopId];
      owned.addAll(businesses.where((b) => b.isOwner).map((b) => b.shopId));
    } on Object {
      cloudShops = null; // Offline: decided from what this phone remembers.
    }
    const legacy = AccountPartitions.legacyFile;
    if (await AccountPartitions.exists(legacy)) {
      final theirs = await _legacyBelongsTo(user, cloudShops, owned);
      if (theirs == null) return false;
      if (theirs) {
        await DatabaseHelper.instance.reopenAs(
          own,
          whileClosed: () => AccountPartitions.rename(legacy, own),
        );
        await DatabaseHelper.instance.clearOwnedElsewhereMarks();
        AppLog.info('Phone data bound to the signed-in account');
        return true;
      }
      // Another account's shop: kept, hidden, until its owner signs in.
      final database = DatabaseHelper.instance;
      final shopIds = {
        for (final shop in await database.localShops()) shop.id,
        ...await database.syncedShopIds(),
      }.toList();
      final orphan =
          'storely-orphan-${DateTime.now().millisecondsSinceEpoch}.db';
      await database.reopenAs(
        own,
        whileClosed: () => AccountPartitions.rename(legacy, orphan),
      );
      registry.orphans.add(OrphanPartition(file: orphan, shopIds: shopIds));
      await AccountPartitions.save(registry);
      AppLog.info('Phone data belongs to another account; set aside');
    }
    if (cloudShops != null && !await AccountPartitions.exists(own)) {
      for (final orphan in List.of(registry.orphans)) {
        if (orphan.shopIds.isEmpty ||
            !orphan.shopIds.every(cloudShops.contains)) {
          continue;
        }
        if (!await AccountPartitions.exists(orphan.file)) continue;
        final pinned = await AccountPartitions.recordedOwner(orphan.file);
        if (pinned == null
            ? !orphan.shopIds.every(owned.contains)
            : pinned != user.id) {
          continue;
        }
        await DatabaseHelper.instance.reopenAs(
          own,
          whileClosed: () => AccountPartitions.rename(orphan.file, own),
        );
        await DatabaseHelper.instance.clearOwnedElsewhereMarks();
        registry.orphans.removeWhere((o) => o.file == orphan.file);
        await AccountPartitions.save(registry);
        AppLog.info('Set-aside shop data claimed by its owner');
        return true;
      }
    }
    return true;
  }

  /// Whether the phone's pre-partition database belongs to [user]. Null when
  /// that cannot be known yet (offline, and nothing remembered).
  Future<bool?> _legacyBelongsTo(
    CloudUser user,
    List<String>? cloudShops,
    Set<String> owned,
  ) async {
    final database = DatabaseHelper.instance;
    if (DatabaseHelper.databaseFileName != AccountPartitions.legacyFile) {
      await database.reopenAs(AccountPartitions.legacyFile);
    }
    final owner = await database.getCloudSyncState('preference_owner');
    if (owner != null && owner.isNotEmpty && owner != user.id) return false;
    final active = await database.currentShopId();
    final synced = await database.syncedShopIds();
    final hasData = await database.hasLocalBusinessDataForCloud();
    final raw = (await SharedPreferences.getInstance()).getString(_accessKey);
    Map<String, dynamic>? remembered;
    try {
      remembered = raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
    } on Object {
      remembered = null;
    }
    if (cloudShops != null) {
      if (owner == null && synced.isNotEmpty && !synced.every(owned.contains)) {
        return false;
      }
      if (owner == null &&
          cloudShops.contains(active) &&
          !owned.contains(active)) {
        return false;
      }
      if (synced.every(cloudShops.contains) &&
          (cloudShops.contains(active) || synced.isNotEmpty)) {
        return true;
      }
      // Synced before, but not to this account: someone else's shop.
      if (synced.isNotEmpty) return false;
      if (!hasData) return true;
      return _askAboutLegacy(user, remembered?['user']);
    }
    final entry = (remembered?['shops'] as Map?)?[active];
    if (remembered?['user'] == user.id &&
        entry is Map &&
        entry['membership'] == CloudMembership.member.name) {
      return true;
    }
    if (synced.isEmpty && !hasData) return true;
    if (synced.isEmpty) return _askAboutLegacy(user, remembered?['user']);
    return null;
  }

  /// The question S6 asks, when [_legacyBelongsTo] needs the person.
  LegacyShopSummary? _legacyQuestion;

  /// The person's answer to S6, used once.
  bool? _legacyAnswer;

  /// Never-synced data: the last account known on this phone keeps it
  /// silently; otherwise the person answers S6 (null until they have).
  Future<bool?> _askAboutLegacy(CloudUser user, Object? lastUser) async {
    _legacyQuestion = null;
    if (lastUser == user.id) return true;
    final answer = _legacyAnswer;
    if (answer != null) {
      _legacyAnswer = null;
      return answer;
    }
    final counts = await DatabaseHelper.instance.activeShopCounts();
    _legacyQuestion = LegacyShopSummary(
      shopName: await _openShopName(),
      items: counts.products,
      bills: counts.bills,
    );
    return null;
  }

  /// The open shop's name as stored on this phone.
  Future<String> _openShopName() async {
    final database = DatabaseHelper.instance;
    final active = await database.currentShopId();
    for (final shop in await database.localShops()) {
      if (shop.id == active) return shop.name;
    }
    return 'My Shop';
  }

  /// After a database file opened for [userId]: forget everything about the
  /// previous one and reload.
  Future<void> _partitionOpened(String? userId) async {
    _partitionUser = userId;
    BackupService.invalidateShare();
    if (userId != null &&
        DatabaseHelper.databaseFileName == AccountPartitions.fileFor(userId)) {
      // Even before first sync, exports must be scoped to the signed-in account.
      await DatabaseHelper.instance.setCloudSyncState(
        'account_file',
        DatabaseHelper.databaseFileName,
      );
    }
    final backend = _backend;
    if (backend is ApiCloudBackend) backend.api.forgetDeviceId();
    final shopId = await DatabaseHelper.instance.currentShopId();
    _resetShopState(shopId);
    state.value = state.value.copyWith(
      membership: CloudMembership.unknown,
      clearMessage: true,
    );
    await _restoreAccess(userId);
    await _afterShopChanged();
    if (userId == null) {
      await ReminderService.instance.cancelAll();
    } else {
      unawaited(ReminderService.instance.refresh());
    }
  }

  Future<void> _discardInactiveStaffCache() async {
    final db = DatabaseHelper.instance;
    for (final id in mobileAccess.delegatedShops) {
      try {
        if (await db.hasLocalShop(id)) await db.discardStaffCache(id);
      } on Object catch (error, stack) {
        AppLog.error('Remove staff cache', error, stack);
      }
    }
  }

  /// Closes the signed-out account's database: the empty lobby opens, and
  /// scheduled reminders and shared temporary files go.
  Future<void> _leavePartition() {
    if (!AccountPartitions.enabled) return Future<void>.value();
    return _inPartitionQueue(() async {
      if (_partitionUser == null &&
          DatabaseHelper.databaseFileName == AccountPartitions.lobbyFile) {
        return;
      }
      await _quietSync();
      if (_partitionUser != null) {
        await _discardInactiveStaffCache();
      }
      final registry = await AccountPartitions.load();
      registry.active = null;
      await AccountPartitions.save(registry);
      await DatabaseHelper.instance.reopenAs(AccountPartitions.lobbyFile);
      await _partitionOpened(null);
      state.value = state.value.copyWith(accountCheckPending: false);
      await _clearSharedTempFiles();
    });
  }

  /// Bill PDFs, images and exports shared from the app.
  Future<void> _clearSharedTempFiles() async {
    try {
      final dir = await getTemporaryDirectory();
      await for (final entry in dir.list()) {
        if (entry is File) await entry.delete();
      }
    } on Object catch (error, stack) {
      AppLog.error('Clear shared files', error, stack);
    }
  }

  /// What would be left behind by signing out, switching account or removing
  /// this account's data: records not in the cloud yet, per business. Syncs
  /// first when online, so the numbers are current.
  Future<LocalAccountData> localAccountDataSummary({
    bool syncFirst = true,
  }) async {
    final online = await _online();
    final signedIn = _backend?.currentUser != null;
    if (syncFirst && online && signedIn) {
      await syncNow(reason: 'Checking unsynced records');
    }
    final database = DatabaseHelper.instance;
    final names = {
      for (final shop in await database.localShops())
        if (!mobileAccess.active ||
            mobileAccess.owns(shop.id) ||
            shop.id == _stateShopId)
          shop.id: shop.name,
    };
    final current = state.value;
    return LocalAccountData(
      email: current.user?.email ?? '',
      shopNames: names,
      unsynced: await database.unsyncedCountsByShop(),
      heldProducts: current.heldProducts,
      heldBills: current.heldBills,
      online: online,
      synced: !current.isSyncing && current.error == null,
      activeShopName: await _openShopName(),
      backupSavedThisSession: BackupService.savedThisSession,
    );
  }

  /// Asks for the phone's lock when App Lock is on. True when it is off.
  Future<bool> _confirmDeviceLock(String reason) async {
    if (!AppSettingsService.instance.appLockEnabled) return true;
    final result = await AppLockService.instance.authenticate(reason: reason);
    return result.success;
  }

  /// Deletes this account's data from this phone, then signs out. The cloud
  /// copy stays. Refused unless online and every record reached the cloud;
  /// [allowHeldLoss] lets free-plan held-back records go (the caller has
  /// saved a backup file or the person confirmed). Asks for the phone's lock
  /// when App Lock is on.
  Future<RemoveLocalDataResult> removeLocalAccountData({
    bool allowHeldLoss = false,
  }) async {
    final user = _backend?.currentUser;
    if (user == null) return RemoveLocalDataResult.signedOut;
    if (!await _online()) return RemoveLocalDataResult.offline;
    final summary = await localAccountDataSummary();
    if (!summary.synced) return RemoveLocalDataResult.syncFailed;
    if (summary.unsyncedTotal > state.value.heldRecords ||
        summary.unsynced.keys.any((shop) => shop != _stateShopId)) {
      return RemoveLocalDataResult.unsynced;
    }
    if (summary.unsyncedTotal > 0 && !(allowHeldLoss && summary.hasHeldBack)) {
      return summary.hasHeldBack
          ? RemoveLocalDataResult.heldBack
          : RemoveLocalDataResult.unsynced;
    }
    if (summary.unsyncedTotal > 0 && !summary.backupSavedThisSession) {
      return RemoveLocalDataResult.backupNeeded;
    }
    if (!await _confirmDeviceLock('Remove this account\'s data')) {
      return RemoveLocalDataResult.lockRefused;
    }
    await signOut();
    final file = AccountPartitions.fileFor(user.id);
    await _inPartitionQueue(() async {
      if (DatabaseHelper.databaseFileName == file) {
        await DatabaseHelper.instance.reopenAs(AccountPartitions.lobbyFile);
      }
      await InstallationConsent(user.id).clear();
      await BackupService.removeAccountRecovery(file);
      await AccountPartitions.deleteFile(file);
      final registry = await AccountPartitions.load();
      registry.accounts.remove(user.id);
      if (registry.active == user.id) registry.active = null;
      await AccountPartitions.save(registry);
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_accessKey);
      if (raw != null && raw.contains('"user":"${user.id}"')) {
        await prefs.remove(_accessKey);
        _accessCache = null;
      }
    });
    AppLog.info('Account data removed from this phone');
    return RemoveLocalDataResult.removed;
  }

  /// After [CloudState.shopOwnedElsewhere]: sets this data aside for its
  /// owner (hidden; it opens when they sign in here) and starts this account
  /// on a new, empty shop.
  Future<void> startNewShopForThisAccount() async {
    final user = _backend?.currentUser;
    if (user == null) throw StateError('Log in first.');
    if (!AccountPartitions.enabled) {
      throw StateError('Not available in this build.');
    }
    await _inPartitionQueue(() async {
      await _quietSync();
      final database = DatabaseHelper.instance;
      final shopIds = {
        for (final shop in await database.localShops()) shop.id,
        ...await database.syncedShopIds(),
      }.toList();
      final own = AccountPartitions.fileFor(user.id);
      final orphan =
          'storely-orphan-${DateTime.now().millisecondsSinceEpoch}.db';
      await database.reopenAs(
        own,
        whileClosed: () => AccountPartitions.rename(own, orphan),
      );
      final registry = await AccountPartitions.load();
      registry.orphans.add(OrphanPartition(file: orphan, shopIds: shopIds));
      await AccountPartitions.save(registry);
      await _partitionOpened(user.id);
    });
    await syncNow(reason: 'New shop');
  }

  /// Masked emails of accounts whose data is saved on this phone, for the
  /// login screen ("Data for a•••@gmail.com is saved on this phone").
  Future<List<String>> savedAccountsHint() async {
    final registry = await AccountPartitions.load();
    return [
      for (final account in registry.accounts.values)
        if (account.email.isNotEmpty)
          AccountPartitions.maskEmail(account.email),
    ];
  }

  // ── Businesses (Premium: several per account) ─────────────────────────

  Future<bool> _online() async => !(await _connectivity.checkConnectivity())
      .contains(ConnectivityResult.none);

  /// Store, Businesses: this phone's businesses plus, when online, every
  /// business of the account, open invitations and the account's plan.
  Future<BusinessOverview> loadBusinesses() async {
    final database = DatabaseHelper.instance;
    final active = await database.currentShopId();
    final local = await database.localShops();
    final backend = _backend;
    List<CloudBusiness>? cloud;
    var invites = const <BusinessInvite>[];
    AccountPlan? account;
    var offline = false;
    if (backend != null && backend.currentUser != null) {
      try {
        cloud = await backend.listBusinesses();
        invites = [
          for (final invite in await backend.listMyInvites())
            if (!cloud.any((b) => b.shopId == invite.shopId)) invite,
        ];
        // Read from the business list, not GET /v1/me: loading the profile
        // makes the server accept pending invitations, and joining must stay
        // the person's choice. A business's plan is its owner's account plan.
        account = AccountPlan.fromBusinesses(cloud);
      } on Object catch (error, stack) {
        AppLog.error('Load businesses', error, stack);
        offline = true;
      }
    }
    final localById = {for (final shop in local) shop.id: shop};
    final entries = <BusinessEntry>[];
    for (final business in cloud ?? const <CloudBusiness>[]) {
      final here = localById.remove(business.shopId);
      entries.add(
        BusinessEntry(
          shopId: business.shopId,
          name: business.name.trim().isEmpty
              ? here?.name ?? 'My Shop'
              : business.name.trim(),
          role: business.role,
          premium: business.premium,
          isOwner: business.isOwner,
          onPhone: here != null && (here.ready || here.id == active),
          active: business.shopId == active,
        ),
      );
    }
    // On this phone but not (or not yet known to be) in the account.
    for (final shop in localById.values) {
      if (cloud != null && shop.id != active) continue;
      if (mobileAccess.active && !mobileAccess.owns(shop.id)) continue;
      entries.add(
        BusinessEntry(
          shopId: shop.id,
          name: shop.name,
          role: shop.id == active ? state.value.shopRole : null,
          isOwner: shop.id == active && state.value.shopRole == 'owner',
          onPhone: true,
          active: shop.id == active,
        ),
      );
    }
    entries.sort((a, b) => a.active == b.active ? 0 : (a.active ? -1 : 1));
    return BusinessOverview(
      businesses: entries,
      invites: invites,
      account: account,
      offline: offline,
    );
  }

  /// Opens [shopId]. The current business syncs first when online (never
  /// blocking offline billing). A business not on this phone yet downloads
  /// now, which needs internet; if that fails the phone stays on the current
  /// business. Then the app root rebuilds so everything reloads.
  Future<void> switchBusiness(
    String shopId, {
    String? name,
    String? role,
    void Function(String step)? onProgress,
  }) async {
    final database = DatabaseHelper.instance;
    final previous = await database.currentShopId();
    if (previous == shopId) return;
    Set<ShopJob>? jobs;
    final actor = accountApi?.user;
    if (actor != null && !mobileAccess.owns(shopId)) {
      final shops = await _requireBackend().listBusinesses();
      if (!identical(actor, accountApi?.user)) {
        throw StateError('The account changed.');
      }
      await _rememberBusinesses(shops);
      final target = shops.where((s) => s.shopId == shopId).firstOrNull;
      if (target == null || (!target.isOwner && target.premium != true)) {
        throw StateError('This business is unavailable.');
      }
      role = target.role;
      jobs = target.jobs;
    } else if (actor != null) {
      role = 'owner';
    }
    final signedIn = _backend?.currentUser != null;
    final online = await _online();
    final local = {for (final s in await database.localShops()) s.id: s};
    final here = local[shopId];
    final needsDownload = here == null || !here.ready;
    if (needsDownload && (!signedIn || !online)) {
      throw StateError(
        'Connect to the internet to open this business on this phone '
        'for the first time.',
      );
    }
    if (_switching) throw StateError('A business switch is already running.');
    // Upload the current business first, so nothing waits behind the switch.
    if (signedIn && online && mobileAccess.status.value == AccessCheck.open) {
      onProgress?.call('Syncing the current business…');
      await syncNow(reason: 'Before switching business');
    }
    final inFlight = _syncInFlight;
    if (inFlight != null) await inFlight;
    _live.stop();
    _switching = true;
    try {
      if (here == null) {
        await database.addLocalShop(
          shopId: shopId,
          name: name ?? 'My Shop',
          fromCloud: true,
        );
      }
      if (actor != null && !identical(actor, accountApi?.user)) {
        throw StateError('The account changed.');
      }
      if (mobileAccess.active) mobileAccess.suspend();
      await database.switchShop(shopId);
      _resetShopState(shopId, role: role, jobs: jobs);
    } catch (_) {
      if (mobileAccess.active) openWorkspace();
      rethrow;
    } finally {
      _switching = false;
    }
    if (needsDownload) {
      onProgress?.call('Downloading ${name ?? 'the business'}…');
      _downloadingBusiness = true;
      try {
        await syncNow(reason: 'Downloading business');
      } finally {
        _downloadingBusiness = false;
      }
      if (await database.getCloudSyncState(lastSyncKey(shopId)) == null) {
        final reason = state.value.error ?? 'Could not download the business.';
        _live.stop();
        _switching = true;
        try {
          await database.switchShop(previous);
          _resetShopState(previous);
        } finally {
          _switching = false;
        }
        await _afterShopChanged();
        throw StateError(reason);
      }
    }
    await _afterShopChanged();
    if (!needsDownload && signedIn) {
      unawaited(syncNow(reason: 'Switched business'));
    }
  }

  /// Clears what [state] knew about the previous business.
  void _resetShopState(String shopId, {String? role, Set<ShopJob>? jobs}) {
    _stateShopId = shopId;
    final signedIn = state.value.isSignedIn;
    state.value = state.value.copyWith(
      membership: signedIn ? CloudMembership.member : CloudMembership.unknown,
      shopRole: role,
      clearShopRole: role == null,
      shopJobs: jobs,
      clearShopJobs: jobs == null,
      clearPlan: true,
      firstSyncChoicePending: false,
      clearLastSyncedAt: true,
      heldProducts: 0,
      heldBills: 0,
      heldRecords: 0,
      shopOwnedElsewhere: false,
      clearError: true,
    );
  }

  /// Reloads everything that belongs to the active business, then bumps
  /// [shopGeneration] so the screens rebuild from scratch.
  Future<void> _afterShopChanged() async {
    final database = DatabaseHelper.instance;
    final shopId = await database.currentShopId();
    _stateShopId = shopId;
    _viewWaiting = await database.isMemberViewWaiting(shopId);
    final lastSync = await database.getCloudSyncState(lastSyncKey(shopId));
    state.value = state.value.copyWith(
      lastSyncedAt: lastSync == null ? null : DateTime.tryParse(lastSync),
      clearLastSyncedAt: lastSync == null,
    );
    if (state.value.shopRole == null && state.value.isSignedIn) {
      // Offline: the role last confirmed for this business, if any.
      final cached = (_accessCache?['shops'] as Map?)?[shopId];
      if (cached is Map && cached['role'] is String) {
        state.value = state.value.copyWith(
          shopRole: cached['role'] as String,
          shopJobs: ShopJob.parse(cached['jobs']),
        );
      }
    }
    // Display preferences are kept per business and person.
    await _updatePreferenceAuth(_backend?.currentUser?.id);
    await SyncStatus.instance.refresh();
    shopGeneration.value++;
    if (mobileAccess.active && _partitionUser != null) openWorkspace();
  }

  /// Creates another business in the account (Premium owners, up to the
  /// account's limit) and opens it. Throws [AddBusinessRefused] when the
  /// account may not add one.
  Future<String> addBusiness(
    String name, {
    void Function(String step)? onProgress,
  }) async {
    final backend = _requireBackend();
    if (backend.currentUser == null) {
      throw StateError('Log in to add a business.');
    }
    if (!await _online()) {
      throw StateError('Connect to the internet to add a business.');
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Enter the business name.');
    final shopId = const Uuid().v4();
    onProgress?.call('Creating the business…');
    try {
      await backend.registerShop(
        ShopRegistration(shopId: shopId, name: trimmed),
      );
    } on ApiException catch (error) {
      if (error.code == 'premium_required') {
        throw AddBusinessRefused(
          premiumRequired: true,
          message: error.message.isEmpty
              ? 'Another business needs Premium.'
              : error.message,
        );
      }
      if (error.code == 'business_limit') {
        throw AddBusinessRefused(
          premiumRequired: false,
          message: error.message.isEmpty
              ? 'You already have the most businesses Premium allows.'
              : error.message,
        );
      }
      rethrow;
    }
    final actor = backend.currentUser?.id;
    if (actor != null) await mobileAccess.remember(actor, shopId, 'owner');
    await DatabaseHelper.instance.addLocalShop(shopId: shopId, name: trimmed);
    // Made on this phone, so it opens without a download; its first sync
    // uploads it.
    await _switchToNewBusiness(shopId, onProgress: onProgress);
    return shopId;
  }

  Future<void> _switchToNewBusiness(
    String shopId, {
    void Function(String step)? onProgress,
  }) async {
    if (await _online()) {
      onProgress?.call('Syncing the current business…');
      await syncNow(reason: 'Before switching business');
    }
    final inFlight = _syncInFlight;
    if (inFlight != null) await inFlight;
    _live.stop();
    _switching = true;
    try {
      await DatabaseHelper.instance.switchShop(shopId);
      _resetShopState(shopId, role: 'owner');
    } finally {
      _switching = false;
    }
    await _afterShopChanged();
    unawaited(syncNow(reason: 'Business created'));
  }

  /// Accepts the invitation to [invite]'s business and opens it.
  Future<void> joinBusiness(
    BusinessInvite invite, {
    void Function(String step)? onProgress,
  }) async {
    final backend = _requireBackend();
    if (backend.currentUser == null) {
      throw StateError('Log in to join a business.');
    }
    onProgress?.call('Joining…');
    final status = await backend.acceptInvite(invite.shopId);
    if (status != 'joined' && status != 'already_member') {
      throw StateError('The invitation could not be accepted.');
    }
    await switchBusiness(
      invite.shopId,
      name: invite.shopName,
      role: invite.role,
      onProgress: onProgress,
    );
  }

  /// Right after login: the account's businesses and invitations, so the
  /// sign-in screen can ask which business to open instead of guessing.
  Future<SignInBusinesses> businessesForSignIn() async {
    final backend = _requireBackend();
    final database = DatabaseHelper.instance;
    final businesses = await backend.listBusinesses();
    await _rememberBusinesses(businesses);
    final invites = businesses.isEmpty
        ? await backend.listMyInvites()
        : const <BusinessInvite>[];
    final active = await database.currentShopId();
    return SignInBusinesses(
      businesses: businesses,
      invites: invites,
      activeShopIsMember: businesses.any((b) => b.shopId == active),
      phoneHasData: await database.hasLocalBusinessDataForCloud(),
    );
  }

  /// Opens the business picked at sign-in. An empty phone takes it over
  /// (its default shop becomes that business); otherwise it is added beside
  /// the phone's own data. Then it syncs down.
  Future<void> openBusinessAtSignIn(CloudBusiness business) async {
    final database = DatabaseHelper.instance;
    final inFlight = _syncInFlight;
    if (inFlight != null) await inFlight;
    if (await database.currentShopId() == business.shopId) {
      await syncNow(reason: 'Logged in');
      return;
    }
    if (await database.hasLocalBusinessDataForCloud()) {
      await switchBusiness(
        business.shopId,
        name: business.name,
        role: business.role,
      );
      return;
    }
    _live.stop();
    _switching = true;
    try {
      await database.adoptCloudShopId(business.shopId);
      _resetShopState(business.shopId, role: business.role);
    } finally {
      _switching = false;
    }
    await _afterShopChanged();
    await syncNow(reason: 'Logged in');
    final error = state.value.error;
    if (error != null) throw StateError(error);
  }

  /// Accepts [invite] at login, for a person who belongs to no business
  /// yet (the first-login join flow), and syncs it down.
  Future<void> joinAtSignIn(BusinessInvite invite) async {
    final backend = _requireBackend();
    final status = await backend.acceptInvite(invite.shopId);
    if (status != 'joined' && status != 'already_member') {
      throw StateError('The invitation could not be accepted.');
    }
    await openBusinessAtSignIn(
      CloudBusiness(
        shopId: invite.shopId,
        name: invite.shopName ?? '',
        role: invite.role,
        isOwner: false,
      ),
    );
  }

  // ── Member management (owner/admin only; enforced by the server) ───────

  /// Invite a person to the current shop by email. They sign up themselves and
  /// are linked on their first sync. Owner/admin only.
  Future<void> inviteMember(
    String email,
    String role, {
    Set<ShopJob>? jobs,
  }) async {
    final backend = _requireBackend();
    if (backend.currentUser == null) throw StateError('Log in first.');
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
      throw ArgumentError('Enter a valid email address.');
    }
    await backend.inviteMember(
      await DatabaseHelper.instance.currentShopId(),
      normalizedEmail,
      role,
      jobs: jobs,
    );
  }

  /// The current shop's members (owner/admin only).
  Future<List<ShopMember>> listMembers() async => _requireBackend().listMembers(
    await DatabaseHelper.instance.currentShopId(),
  );

  /// Pending (not yet accepted) invites for the current shop.
  Future<List<ShopInvite>> listPendingInvites() async => _requireBackend()
      .listPendingInvites(await DatabaseHelper.instance.currentShopId());

  /// Change a member's role, jobs or both. Cannot target owners. Owner only.
  Future<void> changeMember(
    String userId, {
    String? role,
    Set<ShopJob>? jobs,
  }) async => _requireBackend().changeMember(
    await DatabaseHelper.instance.currentShopId(),
    userId,
    role: role,
    jobs: jobs,
  );

  /// Remove a member from the shop. Cannot remove owners.
  Future<void> removeMember(String userId) async => _requireBackend()
      .removeMember(await DatabaseHelper.instance.currentShopId(), userId);

  /// Revoke a pending invite.
  Future<void> revokeInvite(String inviteId) async => _requireBackend()
      .revokeInvite(await DatabaseHelper.instance.currentShopId(), inviteId);

  // ── Cross-device single-consumer draft handoff (E03.3C / O16) ────────

  String get draftHandoffDeviceLabel {
    final backend = _backend;
    if (backend is ApiCloudBackend && backend.deviceLabel.trim().isNotEmpty) {
      return backend.deviceLabel.trim();
    }
    return 'Storely mobile';
  }

  @visibleForTesting
  Future<void> settleSyncForTesting() => _quietSync();

  /// What a restart without internet does for the signed-in person.
  @visibleForTesting
  Future<void> restoreAccessForTesting() =>
      _restoreAccess(state.value.user?.id);

  @visibleForTesting
  void setBackendForTesting(CloudBackend? backend) {
    _backend = backend;
  }

  ApiCloudBackend _requireApiBackendForHandoff() {
    final backend = _requireBackend();
    if (backend is! ApiCloudBackend) {
      throw StateError('Cross-device handoff requires Storely Cloud.');
    }
    if (backend.currentUser == null) {
      throw StateError('Log in to a cloud shop first.');
    }
    return backend;
  }

  static String _clampHandoffText(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength);
  }

  Future<DraftHandoff> publishDraftHandoff({
    required List<Map<String, dynamic>> items,
    String label = '',
    Map<String, dynamic> metadata = const {},
    String? sourceDeviceLabel,
    String? shopId,
  }) async {
    final backend = _requireApiBackendForHandoff();
    final userId = backend.currentUser!.id;
    final resolvedShopId =
        shopId ?? await DatabaseHelper.instance.currentShopId();
    final rawDevice = (sourceDeviceLabel ?? draftHandoffDeviceLabel).trim();
    final device = _clampHandoffText(
      rawDevice.isEmpty ? 'Storely mobile' : rawDevice,
      80,
    );
    final data = await backend.api
        .postJson('/v1/shops/$resolvedShopId/draft-handoffs', {
          'source_device_label': device,
          'label': _clampHandoffText(label, 120),
          'items': items,
          'metadata': metadata,
        });
    if (backend.currentUser?.id != userId) {
      throw StateError('The account changed. Sign in and try again.');
    }
    return DraftHandoff.fromJson(data);
  }

  Future<List<DraftHandoff>> listDraftHandoffs({String? shopId}) async {
    final backend = _requireApiBackendForHandoff();
    final userId = backend.currentUser!.id;
    final resolvedShopId =
        shopId ?? await DatabaseHelper.instance.currentShopId();
    final data = await backend.api.getJson(
      '/v1/shops/$resolvedShopId/draft-handoffs',
    );
    if (backend.currentUser?.id != userId) {
      throw StateError('The account changed. Sign in and try again.');
    }
    final rawList = (data['items'] ?? data['value']) as List? ?? const [];
    return [
      for (final row in rawList)
        DraftHandoff.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }

  Future<DraftHandoff> claimDraftHandoff(
    String handoffId, {
    String? deviceLabel,
    String? shopId,
  }) async {
    final backend = _requireApiBackendForHandoff();
    final userId = backend.currentUser!.id;
    final resolvedShopId =
        shopId ?? await DatabaseHelper.instance.currentShopId();
    final rawDevice = (deviceLabel ?? draftHandoffDeviceLabel).trim();
    final device = _clampHandoffText(
      rawDevice.isEmpty ? 'Storely mobile' : rawDevice,
      80,
    );
    try {
      final data = await backend.api.postJson(
        '/v1/shops/$resolvedShopId/draft-handoffs/$handoffId/claim',
        {'device_label': device},
      );
      if (backend.currentUser?.id != userId) {
        throw StateError('The account changed. Sign in and try again.');
      }
      return DraftHandoff.fromJson(data);
    } on ApiException catch (error) {
      if (error.status == 409 && error.code == 'draft_already_claimed') {
        throw const DraftHandoffAlreadyClaimedException();
      }
      rethrow;
    }
  }

  Future<void> discardDraftHandoff(String handoffId, {String? shopId}) async {
    final backend = _requireApiBackendForHandoff();
    final userId = backend.currentUser!.id;
    final resolvedShopId =
        shopId ?? await DatabaseHelper.instance.currentShopId();
    try {
      await backend.api.deleteJson(
        '/v1/shops/$resolvedShopId/draft-handoffs/$handoffId',
      );
      if (backend.currentUser?.id != userId) {
        throw StateError('The account changed. Sign in and try again.');
      }
    } on ApiException catch (error) {
      if (error.status == 409 && error.code == 'draft_already_claimed') {
        throw const DraftHandoffAlreadyClaimedException();
      }
      rethrow;
    }
  }

  /// Ends this phone's session: revoked on the server, the refresh token
  /// deleted from Keystore, Google's account choice forgotten. This account's
  /// data stays on the phone, closed, and opens again when it signs in.
  /// Scheduled reminders and shared temporary files are removed.
  ///
  /// [confirmLock]: ask for the phone's lock first when App Lock is on (the
  /// sign-out sheet passes it while records are waiting to sync). Returns
  /// false when that was refused; nothing is logged out then.
  bool _loggingOut = false;

  Future<bool> signOut({bool confirmLock = false}) async {
    if (confirmLock && !await _confirmDeviceLock('Log out')) return false;
    _live.stop();
    final backend = _backend;
    if (backend != null) {
      _loggingOut = true;
      try {
        await backend.signOut();
        sessionEnded = false;
      } finally {
        _loggingOut = false;
      }
    }
    await GoogleAuth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_apiUserKey);
    await _updatePreferenceAuth(null);
    state.value = state.value.copyWith(
      clearUser: true,
      clearShopRole: true,
      clearPlan: true,
      membership: CloudMembership.unknown,
      firstSyncChoicePending: false,
      heldProducts: 0,
      heldBills: 0,
      heldRecords: 0,
      shopOwnedElsewhere: false,
      accountCheckPending: false,
      clearLegacyChoice: true,
      message: 'Logged out',
      clearError: true,
    );
    await _leavePartition();
    if (backend is ApiCloudBackend && backend.currentUser == null) {
      mobileAccess.clear();
    }
    await SyncStatus.instance.refresh();
    return true;
  }

  /// Permanently deletes the signed-in account on the server, with the cloud
  /// copy of shops only this person is in, then signs this phone out. Data on
  /// this phone stays. The person proves it is them again: with Google for
  /// Google accounts, otherwise with [askPassword]. [askCode] is used when the
  /// account has two-factor on. Returns false if they cancelled a prompt.
  Future<bool> deleteAccount({
    required Future<String?> Function() askPassword,
    required Future<String?> Function() askCode,
  }) async {
    final backend = _requireBackend();
    final deletingUser = backend.currentUser?.id;
    String? password;
    String? googleIdToken;
    if (await backend.accountHasPassword()) {
      password = await askPassword();
      if (password == null) return false;
    } else {
      try {
        googleIdToken = await GoogleAuth.idToken();
      } on GoogleAuthCancelled {
        return false;
      }
    }
    String? code;
    while (true) {
      try {
        await backend.deleteAccount(
          password: password,
          googleIdToken: googleIdToken,
          code: code,
          deleteOwnedShops: true,
        );
        break;
      } on ApiException catch (error) {
        if (error.code != 'invalid_mfa_code' || code != null) rethrow;
        code = await askCode();
        if (code == null) return false;
      }
    }
    await signOut();
    if (deletingUser != null) await InstallationConsent(deletingUser).clear();
    return true;
  }

  Future<void> syncNow({String? reason, FirstSyncMode? firstSyncMode}) {
    final current = _backend;
    final user = current?.currentUser?.id;
    return _coordinator.request(() async {
      if (current != _backend || current?.currentUser?.id != user) return;
      try {
        await _sync(reason: reason, firstSyncMode: firstSyncMode);
      } finally {
        await SyncStatus.instance.refresh();
      }
    }, explicit: firstSyncMode != null);
  }

  PurchaseOperationsBackend _requirePurchaseOperationsBackend() {
    final backend = _requireBackend();
    if (backend.currentUser == null) {
      throw StateError('Log in to manage cloud purchases.');
    }
    final syncBackend = backend.sync;
    if (syncBackend is! PurchaseOperationsBackend) {
      throw StateError(
        'This cloud backend does not support online purchase actions.',
      );
    }
    return syncBackend as PurchaseOperationsBackend;
  }

  Future<Map<String, dynamic>> reversePurchase(
    String receiptUuid, {
    required String reason,
  }) async {
    final ops = _requirePurchaseOperationsBackend();
    final shopId = await DatabaseHelper.instance.currentShopId();
    final response = await ops.reversePurchase(
      shopId,
      receiptUuid,
      reason: reason,
    );
    if (response['uuid'] is String && response['items'] is List) {
      await DatabaseHelper.instance.importPurchaseDocument(
        response,
        shopId: shopId,
      );
    }
    await syncNow(reason: 'Purchase reversed');
    return response;
  }

  Future<Map<String, dynamic>> recordPurchasePaymentTerms(
    String receiptUuid,
    Map<String, Object?> payload,
  ) async {
    final ops = _requirePurchaseOperationsBackend();
    final shopId = await DatabaseHelper.instance.currentShopId();
    final response = await ops.recordPaymentTerms(shopId, receiptUuid, payload);
    if (response['uuid'] is String && response['items'] is List) {
      await DatabaseHelper.instance.importPurchaseDocument(
        response,
        shopId: shopId,
      );
    }
    await syncNow(reason: 'Payment terms recorded');
    return response;
  }

  Future<Map<String, dynamic>> previewPurchaseTerms(
    Map<String, Object?> payload,
  ) async {
    final ops = _requirePurchaseOperationsBackend();
    final shopId = await DatabaseHelper.instance.currentShopId();
    return ops.previewPurchaseTerms(shopId, payload);
  }

  Future<Map<String, dynamic>> previewPurchaseReturn(
    String receiptUuid,
    Map<String, Object?> payload,
  ) async {
    final ops = _requirePurchaseOperationsBackend();
    final shopId = await DatabaseHelper.instance.currentShopId();
    return ops.previewPurchaseReturn(shopId, receiptUuid, payload);
  }

  Future<Map<String, dynamic>> createPurchaseReturn(
    String receiptUuid,
    Map<String, Object?> payload,
  ) async {
    final ops = _requirePurchaseOperationsBackend();
    final shopId = await DatabaseHelper.instance.currentShopId();
    final response = await ops.createPurchaseReturn(
      shopId,
      receiptUuid,
      payload,
    );
    await syncNow(reason: 'Purchase return recorded');
    return response;
  }

  Future<Map<String, dynamic>> reverseSupplierPayment(
    String supplierUuid,
    String paymentUuid, {
    required String reason,
  }) async {
    final ops = _requirePurchaseOperationsBackend();
    final shopId = await DatabaseHelper.instance.currentShopId();
    final response = await ops.reverseSupplierPayment(
      shopId,
      supplierUuid,
      paymentUuid,
      reason: reason,
    );
    await syncNow(reason: 'Supplier payment reversed');
    return response;
  }

  Future<Map<String, dynamic>> fetchSupplierStatement(
    String supplierUuid,
  ) async {
    final ops = _requirePurchaseOperationsBackend();
    final shopId = await DatabaseHelper.instance.currentShopId();
    return ops.fetchSupplierStatement(shopId, supplierUuid);
  }

  Future<NativeSaleReconciliationReport> inspectReservedNativeSale(
    String billUuid,
  ) async {
    final backend = _requireBackend();
    final user = backend.currentUser;
    if (user == null) {
      throw StateError('Log in to review this reserved sale.');
    }
    final syncBackend = backend.sync;
    if (syncBackend is! NativeSaleSyncBackend) {
      throw StateError(
        'This backend does not support native sale reconciliation.',
      );
    }
    final scope = await DatabaseHelper.instance.captureCheckoutScope();
    if (scope.owner != user.id) {
      throw StateError(
        'Log in as the original sale owner to reconcile this invoice.',
      );
    }
    final engine = CloudSyncEngine(
      backend: syncBackend,
      database: DatabaseHelper.instance,
      isUserDataScopeCurrent: () =>
          _backend == backend && backend.currentUser?.id == user.id,
    );
    return engine.inspectReservedNativeSale(
      syncBackend as NativeSaleSyncBackend,
      scope,
      billUuid,
    );
  }

  Future<void> resolveReservedNativeSale(
    NativeSaleReconciliationReport report, {
    bool allowStockShortage = false,
    bool acceptRecordedSnapshot = false,
    bool postOriginalBeforeLocalEdits = false,
    String? reason,
  }) async {
    if (_syncInFlight != null) {
      await _syncInFlight;
    }
    final backend = _requireBackend();
    final user = backend.currentUser;
    if (user == null) {
      throw StateError('Log in to reconcile this reserved sale.');
    }
    final syncBackend = backend.sync;
    if (syncBackend is! NativeSaleSyncBackend) {
      throw StateError(
        'This backend does not support native sale reconciliation.',
      );
    }
    final scope = await DatabaseHelper.instance.captureCheckoutScope();
    if (scope.owner != user.id) {
      throw StateError(
        'Log in as the original sale owner to reconcile this invoice.',
      );
    }
    final engine = CloudSyncEngine(
      backend: syncBackend,
      database: DatabaseHelper.instance,
      isUserDataScopeCurrent: () =>
          _backend == backend && backend.currentUser?.id == user.id,
    );
    await engine.resolveReservedNativeSale(
      syncBackend as NativeSaleSyncBackend,
      scope,
      report,
      allowStockShortage: allowStockShortage,
      acceptRecordedSnapshot: acceptRecordedSnapshot,
      postOriginalBeforeLocalEdits: postOriginalBeforeLocalEdits,
      reason: reason,
    );
    await SyncStatus.instance.refresh();
    await syncNow(reason: 'Reconciled reserved sale');
  }

  Future<void> _sync({String? reason, FirstSyncMode? firstSyncMode}) async {
    final backend = _backend;
    if (backend == null || backend.currentUser == null || _switching) {
      return;
    }
    // This version must be updated first. Records wait on the phone.
    if (AppStatusService.instance.pausesSync) return;
    final preferenceUser = backend.currentUser!.id;
    if (mobileAccess.active &&
        mobileAccess.status.value != AccessCheck.open &&
        !_downloadingBusiness) {
      return;
    }
    // Never sync another account's local data (see [_enterPartitionFor]).
    if (AccountPartitions.enabled && _partitionUser != preferenceUser) return;
    if (await DatabaseHelper.instance.getCloudSyncState(
          ownedElsewhereKey(await DatabaseHelper.instance.currentShopId()),
        ) !=
        null) {
      state.value = state.value.copyWith(
        phase: CloudSyncPhase.idle,
        shopOwnedElsewhere: true,
        ownedElsewhereShopName: await _openShopName(),
        clearShopRole: true,
        clearPlan: true,
        clearError: true,
      );
      return;
    }
    final connected = await _connectivity.checkConnectivity();
    if (connected.contains(ConnectivityResult.none)) return;

    state.value = state.value.copyWith(
      phase: CloudSyncPhase.syncing,
      message: reason ?? 'Syncing',
      clearError: true,
    );
    try {
      // When we already know the user's role locally (e.g. right after they
      // registered their own shop), pass it through so the engine doesn't depend
      // on a racy is_shop_admin round-trip to decide the first-sync upload.
      final knownRole = state.value.shopRole;
      final knownIsAdmin = knownRole == null
          ? null
          : (knownRole == 'owner' || knownRole == 'admin');
      CloudSyncEngine engine({bool? isAdmin}) => CloudSyncEngine(
        backend: backend.sync,
        database: DatabaseHelper.instance,
        knownIsAdmin: isAdmin ?? knownIsAdmin,
        jobs: state.value.jobs,
        mayMissCosts: _viewWaiting || !state.value.isAdmin,
        prepareUserData: (restoring) async {
          if (backend.currentUser?.id != preferenceUser) {
            throw StateError('Account changed during preference sync.');
          }
          await PortablePreferencesService.prepare(
            preferenceUser,
            restoring: restoring,
          );
        },
        isUserDataScopeCurrent: () =>
            _backend == backend && backend.currentUser?.id == preferenceUser,
        applyUserData: () async {
          if (backend.currentUser?.id == preferenceUser) {
            await PortablePreferencesService.apply();
          }
        },
      );
      await _alignMemberView();
      var result = await engine().sync(firstSyncMode: firstSyncMode);

      if (result.needsRegistration) {
        // The account has no cloud shop yet: this phone's shop becomes it, on
        // the free plan. Nothing in the cloud to merge, so its data uploads.
        // Throws [ShopOwnedElsewhere] when the id is another account's.
        await _registerLocalShop(backend);
        state.value = state.value.copyWith(
          membership: CloudMembership.member,
          shopRole: 'owner',
        );
        result = await engine(
          isAdmin: true,
        ).sync(firstSyncMode: firstSyncMode ?? FirstSyncMode.uploadExisting);
      }

      if (result.needsRegistration) {
        state.value = state.value.copyWith(
          phase: CloudSyncPhase.idle,
          membership: CloudMembership.needsRegistration,
          clearShopRole: true,
          message: 'Register your shop to start syncing',
          clearError: true,
        );
        return;
      }

      if (result.needsFirstSyncChoice) {
        // Membership is established; we just need the user's data choice.
        state.value = state.value.copyWith(
          phase: CloudSyncPhase.idle,
          membership: CloudMembership.member,
          firstSyncChoicePending: true,
          message: 'Choose how to sync your existing data',
          clearError: true,
        );
        return;
      }

      // Fetch the user's role and plan after sync completes.
      final shopId = await DatabaseHelper.instance.currentShopId();
      _stateShopId = shopId;
      final access = await backend.fetchAccess(shopId);
      final role = access?.role;
      final plan = await backend.fetchPlan(shopId);
      if (role != null && backend.currentUser?.id == preferenceUser) {
        await mobileAccess.remember(preferenceUser, shopId, role);
      }
      if (mobileAccess.active &&
          !_downloadingBusiness &&
          _partitionUser == preferenceUser &&
          !mobileAccess.selected(shopId)) {
        openWorkspace();
      }
      final feedKey = CloudSyncEngine.feedKey(shopId);
      if (backend is ApiCloudBackend &&
          plan?.premium == true &&
          await DatabaseHelper.instance.getCloudSyncState(feedKey) != null &&
          _foreground &&
          !_switching &&
          _backend == backend &&
          backend.currentUser?.id == preferenceUser) {
        _live.watch(
          backend.api,
          shopId,
          preferenceUser,
          (generation, revision) async {
            final raw = await DatabaseHelper.instance.getCloudSyncState(
              feedKey,
            );
            if (raw == null ||
                !_foreground ||
                _switching ||
                _stateShopId != shopId ||
                _backend != backend ||
                backend.currentUser?.id != preferenceUser) {
              return;
            }
            final cursor = jsonDecode(raw) as Map;
            if (cursor['generation'] != generation ||
                cursor['after'] != revision) {
              await syncNow(reason: 'Cloud data changed');
            }
          },
          onDisconnected: () {
            if (_foreground && _stateShopId == shopId && !mobileAccess.owner) {
              unawaited(verifyAccess(cover: true));
            }
          },
        );
      } else {
        _live.stop();
      }
      final heldProducts = result.heldBack['products'] ?? 0;
      final heldBills = result.heldBack['bills'] ?? 0;
      final heldRecords = result.heldBack.values.fold(0, (a, b) => a + b);

      state.value = state.value.copyWith(
        phase: CloudSyncPhase.idle,
        membership: CloudMembership.member,
        firstSyncChoicePending: false,
        lastSyncedAt: result.syncedAt,
        shopRole: role,
        shopJobs: access?.jobs,
        clearShopJobs: access != null && access.jobs == null,
        plan: plan,
        heldProducts: heldProducts,
        heldBills: heldBills,
        heldRecords: heldRecords,
        message: result.conflicts.isNotEmpty
            ? 'Synced. ${result.conflicts.length} change(s) could not sync'
            : heldProducts + heldBills > 0
            ? 'Synced. Free plan full: some records are on this phone only'
            : 'Cloud sync complete',
        clearError: true,
      );
      await _memberViewArrived();
      if (await _alignMemberView()) {
        // Jobs were added while this ran: read again with the new view.
        unawaited(syncNow(reason: 'Staff jobs changed'));
      }
    } catch (error, stack) {
      if (error is ShopOwnedElsewhere) {
        // Final, not a fault: remembered for this shop, so the timers, resume
        // and local edits stop asking the server again.
        await DatabaseHelper.instance.setCloudSyncState(
          ownedElsewhereKey(error.shopId),
          DateTime.now().toUtc().toIso8601String(),
        );
        state.value = state.value.copyWith(
          phase: CloudSyncPhase.idle,
          shopOwnedElsewhere: true,
          ownedElsewhereShopName: await _openShopName(),
          clearShopRole: true,
          clearPlan: true,
          message: error.toString(),
          clearError: true,
        );
        return;
      }
      if (error is ShopChoiceRequired) {
        // Several businesses and none open here: the person picks one in
        // Store, Businesses (or the sign-in picker). Nothing is guessed.
        state.value = state.value.copyWith(
          phase: CloudSyncPhase.idle,
          message: error.toString(),
          clearError: true,
        );
        return;
      }
      // Cover delegated work on loss of connectivity or permission. The
      // next live access check can reopen it. Owners keep local access.
      if (mobileAccess.active &&
          !mobileAccess.owner &&
          (error is ApiException &&
                  (error.status == 403 || error.status == 404) ||
              _canUseOffline(error))) {
        mobileAccess.interrupt();
      }
      if (error is ApiException &&
          (error.code == 'premium_required' ||
              error.code == 'shop_suspended')) {
        final access = await backend.fetchAccess(
          await DatabaseHelper.instance.currentShopId(),
        );
        if (access != null) {
          state.value = state.value.copyWith(
            membership: CloudMembership.member,
            shopRole: access.role,
            shopJobs: access.jobs,
            clearShopJobs: access.jobs == null,
          );
        }
      }
      AppLog.error('Sync', error, stack);
      state.value = state.value.copyWith(
        phase: CloudSyncPhase.idle,
        error: error.toString(),
      );
    }
  }

  /// Keeps only the costs, purchases and expenses this person's jobs show.
  /// Runs with sync, never beside it. True when records must be read again.
  Future<bool> _alignMemberView() async {
    final db = DatabaseHelper.instance;
    final shop = await db.currentShopId();
    final now = state.value;
    // Nothing is touched until this server has said which jobs apply.
    if (now.membership != CloudMembership.member ||
        now.shopRole == null ||
        now.shopJobs == null && !now.isAdmin) {
      return false;
    }
    final gained = await db.alignMemberView(
      shop,
      full: now.isAdmin,
      cost: now.seesCost,
      purchases: now.can(ShopJob.purchases),
      expenses: now.can(ShopJob.expenses) || now.can(ShopJob.reports),
    );
    _viewWaiting = await db.isMemberViewWaiting(shop);
    return gained;
  }

  /// See [StaffCache.isMemberViewWaiting].
  bool _viewWaiting = false;

  Future<void> _memberViewArrived() async {
    final db = DatabaseHelper.instance;
    await db.memberViewArrived(await db.currentShopId());
    _viewWaiting = false;
  }

  CloudBackend _requireBackend() {
    final backend = _backend;
    if (backend == null) {
      throw StateError('Cloud sync is not configured');
    }
    return backend;
  }

  Future<void> _stopBackend() async {
    _live.stop();
    await _userSubscription?.cancel();
    _userSubscription = null;
    final backend = _backend;
    _backend = null;
    if (backend != null) await backend.dispose();
  }

  Future<CloudBackend> _createBackend(
    CloudConfig config,
    CloudBackendMode mode,
  ) async {
    var agent = 'StorelyApp';
    try {
      final info = await PackageInfo.fromPlatform();
      agent = 'StorelyApp/${info.version}+${info.buildNumber}';
    } on Object {
      // A missing version only costs a less specific label in the sign-in alert.
    }
    return ApiCloudBackend(
      ApiClient(
        baseUrl: Uri.parse(config.url),
        httpClient: createApiHttpClient(),
        tokens: SecureTokenStore(),
        userAgent: agent,
        deviceId: DatabaseHelper.instance.localDeviceId,
        confirmReplacement: () async =>
            await confirmReplacement?.call() ?? false,
        onVerified: mobileAccess.verified,
      ),
      preferredShopId: DatabaseHelper.instance.currentShopId,
    );
  }

  Future<void> _startBackend(
    CloudConfig config,
    CloudBackendMode mode, {
    bool reset = false,
  }) async {
    if (_backend != null && reset) await _stopBackend();
    _backend ??= await _createBackend(config, mode);
    final backend = _backend!;
    if (backend is ApiCloudBackend) await _restoreApiSession(backend);
    final restored = backend.currentUser;
    if (restored != null) {
      await _enterPartitionFor(restored);
    } else if (AccountPartitions.enabled &&
        DatabaseHelper.databaseFileName != AccountPartitions.legacyFile) {
      await _leavePartition();
    }
    await _updatePreferenceAuth(backend.currentUser?.id);
    state.value = state.value.copyWith(
      user: backend.currentUser,
      clearUser: backend.currentUser == null,
    );
    await _restoreAccess(backend.currentUser?.id);

    _userSubscription ??= backend.userChanges.listen((user) async {
      if (user == null) {
        _live.stop();
        if (backend is ApiCloudBackend) {
          _staffCheck?.cancel();
          mobileAccess.suspend();
          sessionEnded = !_loggingOut;
        }
      } else {
        sessionEnded = false;
      }
      if (user != null) await _enterPartitionFor(user);
      await _updatePreferenceAuth(user?.id);
      if (_backend != backend || backend.currentUser?.id != user?.id) return;
      state.value = user == null
          ? state.value.copyWith(clearUser: true)
          : state.value.copyWith(user: user);
      if (backend is ApiCloudBackend) unawaited(_rememberApiUser(user));
      if (user == null) {
        await _leavePartition();
        if (backend.currentUser == null) mobileAccess.clear();
      } else {
        syncNow(reason: 'Auth restored');
      }
    });
    if (restored != null) {
      await _rememberApiUser(restored);
      openWorkspace();
    }
  }

  static bool _canUseOffline(Object error) =>
      error is IOException ||
      error is TimeoutException ||
      error is ClientException ||
      (error is ApiException && (error.status >= 500 || error.status == 429));

  /// Picks up the session a previous launch left behind. With no network the
  /// last known person is shown as logged in (their token is exchanged on the
  /// first request that has signal); if the server says the session is over,
  /// they are logged out.
  Future<void> _restoreApiSession(ApiCloudBackend backend) async {
    final api = backend.api;
    if (api.user != null || !await api.hasStoredSession()) return;
    final previous = await _readApiUser();
    if (previous != null &&
        await mobileAccess.matches(previous.id) &&
        (await AccountPartitions.load()).active == previous.id) {
      api.adoptUser(previous);
      return;
    }
    try {
      final user = await api.restoreSession();
      if (user == null) {
        sessionEnded = true;
        mobileAccess.clear();
        await _rememberApiUser(null);
      }
    } on Object catch (error) {
      if (!_canUseOffline(error)) rethrow;
      final cached = await _readApiUser();
      if (cached != null &&
          await api.hasStoredSession() &&
          (await AccountPartitions.load()).active == cached.id) {
        if (await mobileAccess.matches(cached.id)) api.adoptUser(cached);
      }
    }
  }

  /// The signed-in person's own name, or null when they have not given one.
  /// Kept apart from [ApiClient.user]: a running sync checks that object's
  /// identity, so renaming must not replace it.
  final accountName = ValueNotifier<String?>(null);
  int _nameEdits = 0;

  Future<void> _setAccountName(String userId, String? name) async {
    final clean = name?.trim() ?? '';
    accountName.value = clean.isEmpty ? null : clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _accountNameKey,
      jsonEncode({'id': userId, 'name': clean}),
    );
  }

  /// Reads the name from the server (best effort: offline keeps the last one).
  Future<void> refreshAccountName() async {
    final api = accountApi;
    final id = api?.user?.id;
    if (api == null || id == null) return;
    final edits = _nameEdits;
    try {
      final me = await api.getJson('/v1/me', expectedUserId: id);
      if (edits != _nameEdits || accountApi?.user?.id != id) return;
      await _setAccountName(id, me['full_name']?.toString());
    } on Object catch (error, stack) {
      AppLog.error('Load account name', error, stack);
    }
  }

  /// Saves the person's own name on their account; blank removes it.
  Future<void> saveAccountName(String name) async {
    final api = accountApi;
    final id = api?.user?.id;
    if (api == null || id == null) throw StateError('Log in first.');
    _nameEdits++;
    final clean = name.trim();
    final me = await api.patchJson('/v1/me', {
      'full_name': clean.isEmpty ? null : clean,
    });
    _nameEdits++;
    if (accountApi?.user?.id != id) return;
    await _setAccountName(id, me['full_name']?.toString());
  }

  Future<void> _restoreAccountName(CloudUser? user) async {
    final prefs = await SharedPreferences.getInstance();
    if (user == null) {
      accountName.value = null;
      await prefs.remove(_accountNameKey);
      return;
    }
    final fresh = accountApi?.user?.fullName;
    if (fresh != null) return _setAccountName(user.id, fresh);
    try {
      final saved = jsonDecode(prefs.getString(_accountNameKey) ?? '{}') as Map;
      final name = saved['id'] == user.id ? saved['name'] : null;
      accountName.value = name is String && name.isNotEmpty ? name : null;
    } on Object {
      accountName.value = null;
    }
  }

  Future<void> _rememberApiUser(CloudUser? user) async {
    await _restoreAccountName(user);
    final prefs = await SharedPreferences.getInstance();
    if (user == null) {
      await prefs.remove(_apiUserKey);
    } else {
      await prefs.setString(
        _apiUserKey,
        jsonEncode({'id': user.id, 'email': user.email}),
      );
    }
  }

  Future<ApiUser?> _readApiUser() async {
    final raw = (await SharedPreferences.getInstance()).getString(_apiUserKey);
    if (raw == null) return null;
    try {
      return ApiUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }
}
