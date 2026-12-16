import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/cloud/cloud_backend.dart';
import 'package:storely/services/sync/cloud_sync_engine.dart';

import 'support/fake_sync_backend.dart';

/// Several businesses on one phone: one SQLite file, data scoped by shop_id,
/// an active-shop pointer and sync progress kept per business.
void main() {
  final db = DatabaseHelper.instance;
  late FakeSyncBackend server;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<void> deleteDevices() async {
    await db.close();
    final dir = await getDatabasesPath();
    for (final name in ['mb-a.db', 'mb-b.db', 'mb-c.db']) {
      final file = File(p.join(dir, name));
      if (file.existsSync()) await deleteDatabase(file.path);
    }
  }

  setUp(() async {
    server = FakeSyncBackend();
    await deleteDevices();
    DatabaseHelper.databaseFileName = 'mb-a.db';
  });

  tearDown(() async {
    await deleteDevices();
    DatabaseHelper.databaseFileName = 'storely.db';
  });

  Future<T> on<T>(String name, Future<T> Function() body) async {
    await db.close();
    DatabaseHelper.databaseFileName = 'mb-$name.db';
    try {
      return await body();
    } finally {
      await db.close();
    }
  }

  Future<CloudSyncResult> sync({FirstSyncMode? mode}) => CloudSyncEngine(
    backend: server,
    database: db,
    knownIsAdmin: true,
  ).sync(firstSyncMode: mode);

  Future<void> addProduct(String name) => db.insertProduct(
    Product(name: name, sellingPrice: 100, purchasePrice: 80, quantity: 10),
  );

  Future<String> sell(String productName) async {
    final product = (await db.getAllProducts()).firstWhere(
      (p) => p.name == productName,
    );
    final item = await db.buildBillItemForProduct(product);
    final id = await db.insertBill(
      Bill(
        customerName: 'Walk-in',
        subtotalAmount: item.subtotal,
        totalAmount: item.subtotal,
        itemCount: 1,
        isPaid: true,
      ),
      [item],
    );
    return (await db.getAllBills()).firstWhere((b) => b.id == id).billNumber;
  }

  List<String> names(List<Product> products) =>
      products.map((p) => p.name).toList()..sort();

  test('switching businesses keeps products, bills, numbering and settings '
      'apart', () async {
    final first = await db.currentShopId();
    await db.saveShopName('First Shop');
    await addProduct('Rice');
    await db.addCategoryOption('Grocery');
    await db.addUnitOption('Crate');
    await db.saveLowStockThreshold(7);
    final firstBill = await sell('Rice');

    const second = '7d4f3f1a-0c3b-4f62-9b39-2f6a4c3e5b10';
    await db.addLocalShop(shopId: second, name: 'Second Shop');
    // Adding a business does not open it.
    expect(await db.currentShopId(), first);

    await db.switchShop(second);
    expect(await db.currentShopId(), second);
    expect((await db.getShopProfile())?.name, 'Second Shop');
    expect(await db.getAllProducts(), isEmpty);
    expect(await db.getAllBills(), isEmpty);
    expect(await db.getCategories(), isEmpty);
    expect(await db.getUnits(), isNot(contains('Crate')));
    expect(await db.getLowStockThreshold(), isNot(7));
    expect(await db.getBillCount(), 0);
    expect(await db.kpiTotalRevenue(), 0);
    expect(await db.isNameUnique('Rice'), isTrue);

    // The same names are free in the second business.
    await addProduct('Rice');
    await addProduct('Dal');
    await db.addCategoryOption('Grocery');
    final secondBill = await sell('Dal');
    // Each business numbers its own bills from the start.
    expect(secondBill, firstBill);
    expect(names(await db.getAllProducts()), ['Dal', 'Rice']);
    expect(await db.getBillCount(), 1);

    await db.switchShop(first);
    expect((await db.getShopProfile())?.name, 'First Shop');
    expect(names(await db.getAllProducts()), ['Rice']);
    expect(await db.getCategories(), ['Grocery']);
    expect(await db.getUnits(), contains('Crate'));
    expect(await db.getLowStockThreshold(), 7);
    expect(await db.getBillCount(), 1);
    expect(await db.kpiTotalRevenue(), closeTo(100, 0.01));
    // Numbering carries on where this business left off.
    expect(await db.previewNextBillNumber(), isNot(firstBill));
    expect(await db.unsyncedBillUuids(), hasLength(1));

    final shops = await db.localShops();
    expect(shops.map((s) => s.id), [first, second]);
    expect(shops.every((s) => s.ready), isTrue);
  });

  test('the active business survives reopening the database', () async {
    final first = await db.currentShopId();
    const second = '0b6f0d43-5b7a-4d0c-8a59-0d9a1d3f8c21';
    await db.addLocalShop(shopId: second, name: 'Second');
    await db.switchShop(second);
    await db.close();
    expect(await db.currentShopId(), second);
    await db.switchShop(first);
    await db.close();
    expect(await db.currentShopId(), first);
  });

  test('a business not on this phone cannot be opened', () async {
    expect(() => db.switchShop('not-here'), throwsStateError);
  });

  test('sync keeps cursors, last sync and conflicts per business', () async {
    // Phone B made the second business and uploaded it.
    final secondId = await on('b', () async {
      final id = await db.currentShopId();
      server.memberShopId = id;
      await db.saveShopName('Second Shop');
      await addProduct('Dal');
      await sync(mode: FirstSyncMode.uploadExisting);
      return id;
    });

    await on('a', () async {
      final firstId = await db.currentShopId();
      server.memberShopId = firstId;
      await addProduct('Rice');
      await sync(mode: FirstSyncMode.uploadExisting);
      await sync(); // pulls back what it uploaded, so the cursor moves
      expect(await db.getCloudSyncState(lastSyncKey(firstId)), isNotNull);
      expect(
        await db.getCloudSyncState(pullCursorKey(firstId, 'products')),
        isNotNull,
      );

      // Open the second business on this phone: it downloads.
      await db.addLocalShop(
        shopId: secondId,
        name: 'Second Shop',
        fromCloud: true,
      );
      expect(
        (await db.localShops()).firstWhere((s) => s.id == secondId).ready,
        isFalse,
      );
      await db.switchShop(secondId);
      server.memberShopId = secondId;
      final result = await sync();
      expect(result.syncedAt, isNotNull);
      expect(names(await db.getAllProducts()), ['Dal']);
      expect((await db.getShopProfile())?.name, 'Second Shop');
      expect(await db.getCloudSyncState(lastSyncKey(secondId)), isNotNull);
      expect(
        await db.getCloudSyncState(pullCursorKey(secondId, 'products')),
        isNotNull,
      );
      expect(
        (await db.localShops()).firstWhere((s) => s.id == secondId).ready,
        isTrue,
      );

      // Edits in each business upload to that business only.
      await addProduct('Sugar');
      await sync();
      await db.switchShop(firstId);
      server.memberShopId = firstId;
      await addProduct('Salt');
      await sync();
      expect(names(await db.getAllProducts()), ['Rice', 'Salt']);
      final byShop = <String, List<String>>{};
      for (final row in server.rows('products')) {
        byShop
            .putIfAbsent(row['shop_id'] as String, () => [])
            .add(row['name'] as String);
      }
      expect(byShop[firstId]!..sort(), ['Rice', 'Salt']);
      expect(byShop[secondId]!..sort(), ['Dal', 'Sugar']);

      // Conflicts and reset are per business.
      await db.saveSyncConflicts(const [
        SyncConflict(table: 'products', key: 'x', message: 'refused'),
      ], shopId: secondId);
      expect(await db.getSyncConflicts(), isEmpty);
      expect(await db.getSyncConflicts(shopId: secondId), hasLength(1));
      await CloudSyncEngine.resetProgress(db, shopId: secondId);
      expect(await db.getCloudSyncState(lastSyncKey(secondId)), isNull);
      expect(
        await db.getCloudSyncState(pullCursorKey(secondId, 'products')),
        isNull,
      );
      expect(await db.getSyncConflicts(shopId: secondId), isEmpty);
      expect(await db.getCloudSyncState(lastSyncKey(firstId)), isNotNull);
      expect(
        await db.getCloudSyncState(pullCursorKey(firstId, 'products')),
        isNotNull,
      );
    });
  });

  test('a phone with business data never adopts a different cloud business '
      'silently', () async {
    server.memberShopId = 'someone-elses-shop';
    await addProduct('Rice');
    await expectLater(sync(), throwsStateError);
  });

  test(
    'an empty phone adopts the account\'s only business and opens it',
    () async {
      final cloudId = await on('b', () async {
        final id = await db.currentShopId();
        server.memberShopId = id;
        await addProduct('Dal');
        await sync(mode: FirstSyncMode.uploadExisting);
        return id;
      });
      await on('c', () async {
        server.memberShopId = cloudId;
        await sync();
        expect(await db.currentShopId(), cloudId);
        expect(names(await db.getAllProducts()), ['Dal']);
        expect(await db.localShops(), hasLength(1));
      });
    },
  );

  group('AccountPlan', () {
    test('reads the account fields of GET /v1/me', () {
      final premium = AccountPlan.fromMe({
        'premium': {'plan': 'premium', 'effective_status': 'active'},
        'owned_businesses': 2,
        'business_limit': 5,
      });
      expect(premium.premium, isTrue);
      expect(premium.canAddBusiness, isTrue);

      final full = AccountPlan.fromMe({
        'premium': {'plan': 'premium', 'effective_status': 'active'},
        'owned_businesses': 5,
        'business_limit': 5,
      });
      expect(full.canAddBusiness, isFalse);
      expect(full.atLimit, isTrue);

      final expired = AccountPlan.fromMe({
        'premium': {'plan': 'premium', 'effective_status': 'expired'},
        'owned_businesses': 2,
      });
      expect(expired.premium, isFalse);
      expect(expired.canAddBusiness, isFalse);

      final free = AccountPlan.fromMe({'owned_businesses': 1});
      expect(free.canAddBusiness, isFalse);
      expect(free.businessLimit, AccountPlan.defaultBusinessLimit);

      // The first business is always allowed.
      expect(
        AccountPlan.fromMe({'owned_businesses': 0}).canAddBusiness,
        isTrue,
      );
    });

    test('is read from the owned businesses without GET /v1/me', () {
      const premiumOwned = CloudBusiness(
        shopId: 'a',
        name: 'A',
        role: 'owner',
        premium: true,
        isOwner: true,
      );
      const staffElsewhere = CloudBusiness(
        shopId: 'b',
        name: 'B',
        role: 'staff',
        premium: true,
        isOwner: false,
      );
      final plan = AccountPlan.fromBusinesses([premiumOwned, staffElsewhere]);
      expect(plan.premium, isTrue);
      expect(plan.ownedBusinesses, 1);
      expect(plan.canAddBusiness, isTrue);
      // Someone else's Premium is not this account's.
      expect(AccountPlan.fromBusinesses([staffElsewhere]).premium, isFalse);
      expect(
        AccountPlan.fromBusinesses([staffElsewhere]).canAddBusiness,
        isTrue,
      );
    });

    test('reads GET /v1/shops rows', () {
      final business = CloudBusiness.fromApi({
        'shop_id': 's1',
        'name': 'Main',
        'role': 'admin',
        'plan': 'premium',
        'is_owner': false,
      });
      expect(business.premium, isTrue);
      expect(business.isOwner, isFalse);
      expect(
        CloudBusiness.fromApi({'shop_id': 's2', 'role': 'owner'}).isOwner,
        isTrue,
      );
    });
  });
}
