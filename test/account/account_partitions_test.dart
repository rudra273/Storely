import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/account_partitions.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/shop_job.dart';
import 'package:storely/services/app_status_service.dart';
import 'package:storely/services/cloud/cloud_backend.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/services/sync/sync_backend.dart';

import '../support/fake_sync_backend.dart';
import '../support/test_database.dart';

/// A server with accounts and their shops; nothing else is called here.
class _FakeBackend implements CloudBackend {
  CloudUser? user;
  bool offline = false;
  final shopsByUser = <String, List<String>>{};
  final _changes = StreamController<CloudUser?>.broadcast();
  final _sync = FakeSyncBackend();

  @override
  CloudUser? get currentUser => user;

  @override
  Stream<CloudUser?> get userChanges => _changes.stream;

  @override
  FakeSyncBackend get sync => _sync;

  @override
  Future<CloudUser> signIn(String email, String password) async =>
      user = CloudUser(id: password, email: email);

  @override
  Future<void> signOut() async => user = null;

  @override
  Future<List<CloudBusiness>> listBusinesses() async {
    if (offline) throw const SocketException('offline');
    return [
      for (final id in shopsByUser[user!.id] ?? const <String>[])
        CloudBusiness(shopId: id, name: 'Shop', role: 'owner', isOwner: true),
    ];
  }

  int registerCalls = 0;

  /// The role the server reports; an Exception makes the call fail.
  Object? role = 'owner';

  @override
  Future<String?> fetchRole(String shopId) async {
    final value = role;
    if (value is Exception) throw value;
    return value as String?;
  }

  @override
  Future<ShopAccess?> fetchAccess(String shopId) async =>
      switch (await fetchRole(shopId)) {
        final role? => ShopAccess(role),
        _ => null,
      };

  @override
  Future<void> registerShop(ShopRegistration shop) async {
    registerCalls++;
    throw ShopOwnedElsewhere(shop.shopId);
  }

  @override
  Future<void> dispose() async => _changes.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

var network = 'none';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // No network for the sync engine: these tests are about local files.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'),
        (call) async => call.method == 'check' ? <String>[network] : null,
      );
  final db = DatabaseHelper.instance;
  final cloud = CloudService.instance;
  late _FakeBackend server;

  setUpAll(initTestDatabase);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    server = _FakeBackend();
    cloud.setBackendForTesting(server);
    cloud.state.value = const CloudState(
      config: CloudConfig.api('https://api.test'),
    );
    AccountPartitions.enabled = true;
    await db.close();
    final dir = Directory(await getDatabasesPath());
    if (dir.existsSync()) {
      for (final file in dir.listSync()) {
        if (file is File) file.deleteSync();
      }
    }
    DatabaseHelper.databaseFileName = AccountPartitions.lobbyFile;
  });

  tearDown(() async {
    network = 'none';
    await cloud.settleSyncForTesting();
    AccountPartitions.enabled = false;
    cloud.setBackendForTesting(null);
    cloud.state.value = const CloudState();
    await db.close();
    DatabaseHelper.databaseFileName = 'storely.db';
  });

  Future<void> signIn(String userId, {String? email}) =>
      cloud.signIn(email ?? '$userId@test.in', userId, syncAfterAuth: false);

  Future<List<String>> productNames() async => [
    for (final product in await db.getAllProducts()) product.name,
  ];

  Future<void> addProduct(String name) => db.insertProduct(
    Product(name: name, sellingPrice: 100, purchasePrice: 80, quantity: 1),
  );

  /// A phone from before partitions: one storely.db with [owner]'s shop.
  Future<String> legacyPhone({required bool synced}) async {
    await db.reopenAs(AccountPartitions.legacyFile);
    await addProduct('Old phone item');
    final shopId = await db.currentShopId();
    if (synced) {
      await db.setCloudSyncState(
        lastSyncKey(shopId),
        DateTime.utc(2026, 12, 1).toIso8601String(),
      );
    }
    return shopId;
  }

  test('each account sees only its own data, and gets it back', () async {
    await signIn('user-a');
    expect(
      DatabaseHelper.databaseFileName,
      AccountPartitions.fileFor('user-a'),
    );
    await addProduct('A item');
    expect(
      await db.getCloudSyncState('account_file'),
      AccountPartitions.fileFor('user-a'),
    );

    await cloud.signOut();
    expect(DatabaseHelper.databaseFileName, AccountPartitions.lobbyFile);
    expect(await productNames(), isEmpty);

    await signIn('user-b');
    expect(await productNames(), isEmpty);
    await addProduct('B item');

    await cloud.signOut();
    await signIn('user-a');
    expect(await productNames(), ['A item']);
  });

  test('file names never contain the email or the account id', () {
    final name = AccountPartitions.fileFor('user-a');
    expect(name, isNot(contains('user-a')));
    expect(name, startsWith('storely-'));
    expect(AccountPartitions.maskEmail('asha@gmail.com'), 'a•••@gmail.com');
  });

  test('the old database is bound to its owner', () async {
    final shopId = await legacyPhone(synced: true);
    server.shopsByUser['user-a'] = [shopId];
    await signIn('user-a');
    expect(
      DatabaseHelper.databaseFileName,
      AccountPartitions.fileFor('user-a'),
    );
    expect(await productNames(), ['Old phone item']);
    expect(await AccountPartitions.exists(AccountPartitions.legacyFile), false);
  });

  test('another account\'s old shop is set aside, then claimed by its owner '
      '(the 17 Dec shop_taken phone)', () async {
    final shopId = await legacyPhone(synced: true);
    server.shopsByUser['user-a'] = [shopId];

    // B (free, no shops) signs in on A's phone.
    await signIn('user-b');
    expect(await productNames(), isEmpty);
    expect(await db.currentShopId(), isNot(shopId));
    final registry = await AccountPartitions.load();
    expect(registry.orphans.single.shopIds, contains(shopId));

    // A signs in again: everything is back.
    await cloud.signOut();
    await signIn('user-a');
    expect(await productNames(), ['Old phone item']);
    expect(await db.currentShopId(), shopId);
    expect((await AccountPartitions.load()).orphans, isEmpty);
  });

  test(
    'a shared shop cannot transfer a pinned account file to another user',
    () async {
      final shopId = await legacyPhone(synced: true);
      await db.setCloudSyncState('preference_owner', 'user-a');
      for (final id in ['user-b', 'user-c', 'user-a']) {
        server.shopsByUser[id] = [shopId];
        await signIn(id);
        expect(
          await productNames(),
          id == 'user-a' ? ['Old phone item'] : isEmpty,
        );
        await cloud.signOut();
      }
    },
  );

  test('offline, an unknown owner holds the app until checked', () async {
    await legacyPhone(synced: true);
    server.offline = true;
    await signIn('user-b');
    expect(cloud.state.value.accountCheckPending, isTrue);

    server.offline = false;
    await cloud.retryAccountCheck();
    expect(cloud.state.value.accountCheckPending, isFalse);
    expect(await productNames(), isEmpty);
  });

  test('the jobs of a staff member are remembered while offline', () async {
    await signIn('user-a');
    final config = cloud.state.value.config;
    await cloud.initialize(); // starts remembering, and installs the guards
    addTearDown(() {
      db.assertAdminMutation = null;
      db.isAdminMutationAllowed = null;
      db.isJobAllowed = null;
      db.isPremiumShop = null;
      db.auditActor = null;
    });
    cloud.state.value = cloud.state.value.copyWith(config: config);
    const access = CloudState(
      membership: CloudMembership.member,
      shopRole: 'staff',
      shopJobs: {ShopJob.items, ShopJob.returns},
    );
    // A remembered role from before jobs existed means billing only.
    for (final (jobs, restored) in [
      (access.shopJobs, access.shopJobs),
      (<ShopJob>{}, <ShopJob>{}),
      (null, {ShopJob.billing}),
    ]) {
      cloud.state.value = cloud.state.value.copyWith(
        membership: CloudMembership.member,
        shopRole: 'staff',
        shopJobs: jobs,
        clearShopJobs: jobs == null,
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      cloud.state.value = cloud.state.value.copyWith(
        membership: CloudMembership.unknown,
        clearShopRole: true,
      );
      await cloud.restoreAccessForTesting();
      expect(cloud.state.value.shopRole, 'staff');
      expect(cloud.state.value.jobs, restored);
    }
  });

  test('never-synced phone data: the person is asked (S6)', () async {
    await legacyPhone(synced: false);
    await signIn('user-a');
    final question = cloud.state.value.legacyChoice;
    expect(question, isNotNull);
    expect(question!.items, 1);
    expect(question.bills, 0);
    expect(cloud.state.value.holdsApp, isTrue);

    await cloud.resolveLegacyChoice(useForMyAccount: true);
    expect(cloud.state.value.holdsApp, isFalse);
    expect(await productNames(), ['Old phone item']);
  });

  test('S6 "Start fresh" sets the old shop aside', () async {
    await legacyPhone(synced: false);
    await signIn('user-a');
    await cloud.resolveLegacyChoice(useForMyAccount: false);
    expect(cloud.state.value.holdsApp, isFalse);
    expect(await productNames(), isEmpty);
    expect((await AccountPartitions.load()).orphans, hasLength(1));
  });

  test('unsynced records are counted per business', () async {
    await signIn('user-a');
    await addProduct('A item');
    final shopId = await db.currentShopId();
    final counts = await db.unsyncedCountsByShop();
    expect(counts[shopId], greaterThan(0));
  });

  test('start a new shop sets the foreign one aside', () async {
    await signIn('user-a');
    await addProduct('Foreign item');
    final foreign = await db.currentShopId();
    await cloud.startNewShopForThisAccount();
    expect(await productNames(), isEmpty);
    expect(await db.currentShopId(), isNot(foreign));
    expect(
      (await AccountPartitions.load()).orphans.single.shopIds,
      contains(foreign),
    );
  });

  test('shop_taken stops sync for good instead of looping', () async {
    await signIn('user-b');
    network = 'wifi';
    await cloud.syncNow(reason: 'test');
    expect(cloud.state.value.shopOwnedElsewhere, isTrue);
    expect(cloud.state.value.ownedElsewhereShopName, isNotEmpty);
    expect(cloud.state.value.error, isNull);
    expect(server.registerCalls, 1);

    // Auto sync, resume and edits ask again: the server is not called.
    await cloud.syncNow(reason: 'Auto sync');
    await cloud.syncNow(reason: 'App resumed');
    expect(server.registerCalls, 1);
    expect(cloud.state.value.shopOwnedElsewhere, isTrue);
  });

  test('a required update pauses sync, not the shop', () async {
    await signIn('user-b');
    network = 'wifi';
    final before = AppStatusService.instance;
    addTearDown(() => AppStatusService.instance = before);
    final app = AppStatusService(version: () async => '1.1.0');
    await app.load();
    app.status = const AppStatus(mode: 'must', minVersion: '1.2.0');
    AppStatusService.instance = app;

    await addProduct('Made while waiting');
    await cloud.syncNow(reason: 'test');
    expect(server.registerCalls, 0);
    expect(cloud.state.value.error, isNull);
    expect(await productNames(), contains('Made while waiting'));

    app.status = const AppStatus();
    await cloud.syncNow(reason: 'test');
    expect(server.registerCalls, 1);
  });

  test('signOut with confirmLock signs out when App Lock is off', () async {
    await signIn('user-a');
    expect(await cloud.signOut(confirmLock: true), isTrue);
    expect(cloud.state.value.isSignedIn, isFalse);
    expect(DatabaseHelper.databaseFileName, AccountPartitions.lobbyFile);
  });

  test('switching accounts retains the original billing IDs', () async {
    await signIn('user-a');
    final a = await db.localDeviceId();
    await cloud.signOut();
    await signIn('user-b');
    expect(await db.localDeviceId(), isNot(a));
    await cloud.signOut();
    await signIn('user-a');
    expect(await db.localDeviceId(), a);
  });
}
