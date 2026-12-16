import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/invoice_numbering.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/product_purchase.dart';
import 'package:storely/models/shop_profile.dart';
import 'package:storely/services/sync/cloud_sync_engine.dart';

import 'support/fake_sync_backend.dart';
import 'package:storely/services/sync/sync_backend.dart';

class _Feed extends FakeSyncBackend implements ChangeFeedBackend {
  final requests = <Map<String, dynamic>>[];
  late Map<String, dynamic> Function(Map<String, dynamic>) reply;
  @override
  Future<Map<String, dynamic>> changes(
    String shopId,
    Map<String, dynamic> cursor,
  ) async {
    requests.add(cursor);
    return reply(cursor);
  }
}

/// Multi-device sync scenarios. Each "device" is its own SQLite file; the
/// server is [FakeSyncBackend], which applies the same rules as the SQL
/// migration.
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
    for (final name in ['a.db', 'b.db', 'storely.db']) {
      final file = File(p.join(dir, name));
      if (file.existsSync()) await deleteDatabase(file.path);
    }
  }

  setUp(() async {
    server = FakeSyncBackend();
    await deleteDevices();
  });

  tearDown(() async {
    await deleteDevices();
    DatabaseHelper.databaseFileName = 'storely.db';
  });

  /// Runs [body] with device [name]'s database open.
  Future<T> on<T>(String name, Future<T> Function() body) async {
    await db.close();
    DatabaseHelper.databaseFileName = '$name.db';
    try {
      return await body();
    } finally {
      await db.close();
    }
  }

  Future<CloudSyncResult> sync({
    bool admin = true,
    FirstSyncMode? mode,
    int pageSize = CloudSyncEngine.defaultPageSize,
  }) => CloudSyncEngine(
    backend: server,
    database: db,
    knownIsAdmin: admin,
    pageSize: pageSize,
  ).sync(firstSyncMode: mode);

  Future<int> addProduct(String name, {double qty = 10}) => db.insertProduct(
    Product(name: name, sellingPrice: 118, purchasePrice: 100, quantity: qty),
  );

  Future<Product> productNamed(String name) async =>
      (await db.getAllProducts()).firstWhere((p) => p.name == name);

  Future<int> sell(
    String productName, {
    double qty = 1,
    bool paid = true,
  }) async {
    final item = await db.buildBillItemForProduct(
      await productNamed(productName),
    );
    item.quantity = qty;
    return db.insertBill(
      Bill(
        customerName: 'Walk-in',
        subtotalAmount: item.subtotal,
        totalAmount: item.subtotal,
        itemCount: qty.round(),
        isPaid: paid,
      ),
      [item],
    );
  }

  /// Device A owns the shop and uploads its data; device B joins as staff.
  Future<void> setUpShop({void Function()? beforeJoin}) async {
    await on('a', () async {
      server.memberShopId = await db.currentShopId();
      await addProduct('Rice');
      expect((await sync()).needsFirstSyncChoice, isTrue);
      await sync(mode: FirstSyncMode.uploadExisting);
    });
    beforeJoin?.call();
    await on('b', () => sync(admin: false));
  }

  group('free plan', () {
    test(
      'items past the limit stay on the phone, with the bills that sell them',
      () async {
        await on('a', () async {
          server.memberShopId = await db.currentShopId();
          server.productLimit = 2;
          await addProduct('Rice');
          await addProduct('Dal');
          await addProduct('Sugar');
          await sell('Rice');
          await sell('Sugar');
          final result = await sync(mode: FirstSyncMode.uploadExisting);

          expect(result.conflicts, isEmpty);
          expect(result.heldBack['products'], 1);
          expect(result.heldBack['bills'], 1);
          final sugar = await productNamed('Sugar');
          expect(server.row('products', sugar.uuid), isNull);
          expect(server.rows('products'), hasLength(2));
          // The Rice bill synced in full; the Sugar bill waits with Sugar.
          expect(server.rows('bills'), hasLength(1));
          expect(server.rows('bill_items'), hasLength(1));
          expect(
            server.rows('stock_movements').map((r) => r['product_uuid']),
            isNot(contains(sugar.uuid)),
          );
          // Held rows stay queued, ready for an upgrade.
          expect((await db.cloudDirtyRows('products')).map((r) => r['uuid']), [
            sugar.uuid,
          ]);

          // Upgrading lifts the limit: everything held uploads.
          server.productLimit = null;
          final upgraded = await sync();
          expect(upgraded.heldBack, isEmpty);
          expect(server.rows('products'), hasLength(3));
          expect(server.rows('bills'), hasLength(2));
          expect(server.rows('bill_items'), hasLength(2));
          expect(await db.pendingSyncCounts(), isEmpty);
        });
      },
    );

    test('bills past the limit wait with their lines and payments', () async {
      await on('a', () async {
        server.memberShopId = await db.currentShopId();
        server.billLimit = 1;
        await addProduct('Rice');
        await sell('Rice');
        await sell('Rice');
        final result = await sync(mode: FirstSyncMode.uploadExisting);

        expect(result.conflicts, isEmpty);
        expect(result.heldBack['bills'], 1);
        expect(server.rows('bills'), hasLength(1));
        final synced = server.rows('bills').single['uuid'];
        for (final table in ['bill_items', 'bill_payments']) {
          expect(server.rows(table).map((r) => r['bill_uuid']).toSet(), {
            synced,
          }, reason: table);
        }
        // Edits to records already in the cloud keep syncing.
        final rice = await productNamed('Rice');
        await db.updateProduct(rice.copyWith(name: 'Basmati'));
        final again = await sync();
        expect(again.heldBack['bills'], 1);
        expect(server.row('products', rice.uuid)!['name'], 'Basmati');
      });
    });
  });

  test('pending counts show what is waiting and clear after sync', () async {
    await setUpShop();
    await on('b', () async {
      expect(await db.pendingSyncCounts(), isEmpty);
      final billId = await sell('Rice');
      final pending = await db.pendingSyncCounts();
      expect(pending['bills'], 1);
      expect(pending['bill_items'], 1);
      final bill = await db.getBillById(billId);
      expect(await db.unsyncedBillUuids(), {bill!.uuid});
      await sync(admin: false);
      expect(await db.pendingSyncCounts(), isEmpty);
      expect(await db.unsyncedBillUuids(), isEmpty);
    });
  });

  test(
    'use cloud copy drops a rejected edit and restores the cloud row',
    () async {
      await setUpShop();
      await on('a', () async {
        final rice = await productNamed('Rice');
        await db.updateProduct(rice.copyWith(name: 'Rice (bad edit)'));
        server.rejectKeys.add(rice.uuid);
        final result = await sync();
        final conflict = result.conflicts.single;
        expect(conflict.key, rice.uuid);
        await db.saveSyncConflicts(result.conflicts);

        await CloudSyncEngine.useCloudCopy(db, conflict);
        server.rejectKeys.clear();
        final after = await sync();
        expect(after.conflicts, isEmpty);
        expect(await db.getSyncConflicts(), isEmpty);
        expect(await db.cloudDirtyRows('products'), isEmpty);
        expect((await db.getAllProducts()).single.name, 'Rice');
      });
    },
  );

  test('expenses sync to other phones, deletions too', () async {
    await setUpShop();
    await on('a', () async {
      await db.saveExpense(
        Expense(date: DateTime(2026, 10, 23), amount: 1500, category: 'Rent'),
      );
      await sync();
    });
    await on('b', () async {
      await sync(admin: false);
      final expenses = await db.getExpenses();
      expect(expenses.single.amount, 1500);
      expect(expenses.single.category, 'Rent');
    });
    await on('a', () async {
      await db.deleteExpense((await db.getExpenses()).single.id!);
      await sync();
    });
    await on('b', () async {
      await sync(admin: false);
      expect(await db.getExpenses(), isEmpty);
    });
  });

  test('a joining device receives the shop catalog and stock', () async {
    await on('a', () async {
      server.memberShopId = await db.currentShopId();
      await addProduct('Rice');
      await sell('Rice', qty: 3);
      await sync(mode: FirstSyncMode.uploadExisting);
    });
    await on('b', () async {
      await sync(admin: false);
      expect(await db.currentShopId(), server.memberShopId);
      expect((await productNamed('Rice')).quantity, 7);
      expect(await db.getAllBills(), hasLength(1));
    });
  });

  test(
    'a bill uploaded late by an offline phone still reaches others',
    () async {
      await setUpShop();
      await on('b', () => sell('Rice')); // B offline
      await on('a', () => sync()); // A syncs: nothing yet
      await on('b', () => sync(admin: false)); // B comes online
      await on('a', () async {
        await sync();
        expect(await db.getAllBills(), hasLength(1));
        expect((await productNamed('Rice')).quantity, 9);
      });
    },
  );

  test(
    "a sale on one phone does not revert another phone's product edit",
    () async {
      await setUpShop();
      await on('a', () async {
        final rice = await productNamed('Rice');
        await db.updateProduct(rice.copyWith(name: 'Basmati Rice'));
        await sync();
      });
      await on('b', () async {
        await sell('Rice'); // sold under the old name, before pulling
        await sync(admin: false);
        expect((await db.getAllProducts()).single.name, 'Basmati Rice');
      });
      final serverProduct = server.rows('products').single;
      expect(serverProduct['name'], 'Basmati Rice');
      await on('a', () async {
        await sync();
        final product = (await db.getAllProducts()).single;
        expect(product.name, 'Basmati Rice');
        expect(product.quantity, 9);
      });
    },
  );

  test('a cancelled bill stays cancelled on every device', () async {
    late String billUuid;
    await on('a', () async {
      server.memberShopId = await db.currentShopId();
      await addProduct('Rice');
      await sell('Rice', paid: false);
      billUuid = (await db.getAllBills()).single.uuid;
      await sync(mode: FirstSyncMode.uploadExisting);
    });
    await on('b', () => sync(admin: false));

    await on('a', () async {
      final bill = (await db.getAllBills()).single;
      await db.cancelBill(bill.id!, reason: 'Wrong item'); // not synced yet
    });
    await on('b', () async {
      final bill = (await db.getAllBills()).single;
      await db.recordBillPayment(bill.id!, amount: 10); // B collects
      await sync(admin: false);
    });
    await on('a', () => sync());
    await on('b', () async {
      await sync(admin: false);
      expect(await db.getAllBills(), isEmpty);
      expect((await productNamed('Rice')).quantity, 10);
    });
    await on('a', () async {
      await sync();
      expect(await db.getAllBills(), isEmpty);
      expect((await productNamed('Rice')).quantity, 10);
    });
    expect(server.row('bills', billUuid)!['deleted_at'], isNotNull);
  });

  test('two phones cancelling the same bill restore stock once', () async {
    await on('a', () async {
      server.memberShopId = await db.currentShopId();
      await addProduct('Rice');
      await sell('Rice', qty: 2);
      await sync(mode: FirstSyncMode.uploadExisting);
    });
    await on('b', () => sync()); // second admin device
    for (final device in ['a', 'b']) {
      await on(device, () async {
        final bill = (await db.getAllBills()).single;
        await db.cancelBill(bill.id!, reason: 'Duplicate');
      });
    }
    for (final device in ['a', 'b', 'a']) {
      await on(device, () => sync());
    }
    for (final device in ['a', 'b']) {
      await on(device, () async {
        expect((await productNamed('Rice')).quantity, 10, reason: device);
      });
    }
    final voids = server
        .rows('stock_movements')
        .where((m) => m['movement_type'] == StockMovementType.voidSale);
    expect(voids, hasLength(1));
  });

  test('a phone the server forgot registers again on the next sync', () async {
    await setUpShop();
    await on('a', () async {
      final shopId = await db.currentShopId();
      final deviceId = await db.localDeviceId();
      expect(server.devicesOf(shopId), contains(deviceId));

      server.forgetDevices(shopId);
      expect((await sync()).conflicts, isEmpty);
      expect(server.devicesOf(shopId), [deviceId]);
    });
  });

  test('two phones billing offline get distinct bill numbers', () async {
    await setUpShop();
    await on('a', () => sell('Rice'));
    await on('b', () => sell('Rice'));
    for (final device in ['a', 'b', 'a']) {
      await on(device, () async {
        final result = await sync(admin: device == 'a');
        expect(result.conflicts, isEmpty, reason: device);
      });
    }
    await on('a', () async {
      final numbers = (await db.getAllBills()).map((b) => b.billNumber).toSet();
      final fy = InvoiceNumbering.financialYear(DateTime.now());
      expect(numbers, {'INV/$fy/0001', 'INV/$fy/B0001'});
      expect((await productNamed('Rice')).quantity, 8);
    });
  });

  test('a second admin phone joining does not overwrite the shop', () async {
    await on('a', () async {
      server.memberShopId = await db.currentShopId();
      await db.saveShopProfile(
        ShopProfile(
          name: 'Sharma Kirana',
          gstin: '27AAAAA0000A1Z5',
          gstScheme: GstScheme.regular,
        ),
      );
      await addProduct('Rice');
      await sync(mode: FirstSyncMode.uploadExisting);
    });
    final unitsBefore = server.rows('units').length;

    await on('b', () async {
      await sync(); // joins as admin
      final profile = await db.getShopProfile();
      expect(profile!.name, 'Sharma Kirana');
      expect(profile.gstScheme, GstScheme.regular);
      await sell('Rice');
      expect((await sync()).conflicts, isEmpty);
    });

    final shop = server.rows('shops').single;
    expect(shop['name'], 'Sharma Kirana');
    expect(shop['gstin'], '27AAAAA0000A1Z5');
    expect(server.rows('units'), hasLength(unitsBefore));
    expect(server.rows('invoice_series'), hasLength(1));
    expect(server.rows('bill_settings').length, lessThanOrEqualTo(1));
    final fy = InvoiceNumbering.financialYear(DateTime.now());
    expect(server.rows('bills').single['bill_number'], 'INV/$fy/B0001');
  });

  test(
    'acknowledged rows disappearing between dirty pages never skip records',
    () async {
      await on('a', () async {
        for (var i = 0; i < 7; i++) {
          await addProduct('Paged $i');
        }
        final sql = await db.database;
        await sql.update('products', {'updated_at': '2026-01-01T00:00:00Z'});
        final ids = <String>{};
        await for (final page in db.cloudDirtyPages('products', limit: 2)) {
          expect(page.length, lessThanOrEqualTo(2));
          for (final r in page) {
            expect(r.containsKey('_page_id'), isFalse);
            expect(ids.add(r['uuid'] as String), isTrue);
          }
          await db.markCloudRowsClean('products', page);
        }
        expect(ids, hasLength(7));
      });
    },
  );

  test(
    'ordered window survives a failed page and restarts from the preceding boundary',
    () async {
      final feed = _Feed();
      server = feed;
      await on('a', () async {
        final shop = feed.memberShopId = await db.currentShopId();
        final marker = CloudSyncEngine.feedKey(shop);
        Map<String, dynamic> window(
          int high, {
          bool restore = false,
          bool more = false,
          List entries = const [],
        }) => {
          'generation': 'epoch',
          'through': high,
          'entries': entries,
          'more': more,
          'restore': restore,
        };
        feed.reply = (c) => window(5, restore: true);
        await addProduct('Rice');
        await sync(mode: FirstSyncMode.uploadExisting);
        final product = feed.rows('products').single;
        final entry = {
          'table': 'products',
          'revision': 6,
          'row': {
            ...product,
            'name': 'Brown rice',
            'updated_at': '2030-01-01T00:00:00Z',
          },
        };
        final before = await db.getCloudSyncState(marker);
        expect(before, contains('"after":5'));
        feed.reply = (c) => window(7, more: true, entries: [entry]);
        await expectLater(sync(), throwsFormatException);
        expect(await db.getCloudSyncState(marker), before);
        expect(feed.requests.last['through'], 7);
        expect(feed.requests.last['position'], 6);
        feed.reply = (c) => window(7, entries: [entry]);
        await sync();
        expect(feed.requests.last['after'], 5);
        expect(await db.getCloudSyncState(marker), contains('"after":7'));
        expect((await productNamed('Brown rice')).uuid, product['uuid']);
        feed.reply = (c) => window(
          8,
          entries: [
            {
              ...entry,
              'revision': 8,
              'row': {...product, 'shop_id': 'elsewhere'},
            },
          ],
        );
        await expectLater(sync(), throwsFormatException);
        expect(await db.getCloudSyncState(marker), contains('"after":7'));
      });
    },
  );

  test(
    'a dirty product keeps its base version and in-flight edits survive acknowledgement',
    () async {
      await on('a', () async {
        final shop = server.memberShopId = await db.currentShopId();
        await addProduct('Original');
        await sync(mode: FirstSyncMode.uploadExisting);
        final original = server.rows('products').single;
        final key = original['uuid'] as String;
        await db.cloudImportRows('products', [original], versioned: true);
        await db.updateProduct(
          (await productNamed('Original')).copyWith(name: 'My change'),
        );
        final sent = await db.cloudDirtyRows('products');
        final base = await db.editVersions(shop, 'products', sent);
        expect(base[key], original['server_updated_at']);
        await db.cloudImportRows('products', [
          {
            ...original,
            'server_updated_at': '2030-01-01T00:00:00Z',
            'updated_at': '2030-01-01T00:00:00Z',
            'name': 'Their change',
          },
        ], versioned: true);
        expect(await db.editVersions(shop, 'products', sent), base);
        await db.updateProduct(
          (await productNamed('My change')).copyWith(name: 'Edited in flight'),
        );
        const stamp = '2030-01-02T00:00:00Z';
        await db.markCloudRowsClean('products', sent, versions: {key: stamp});
        final remaining = await db.cloudDirtyRows('products');
        expect(remaining.single['name'], 'Edited in flight');
        expect(await db.editVersions(shop, 'products', remaining), {
          key: stamp,
        });
      });
    },
  );

  test(
    'a missing parent holds the download cursor until replay succeeds',
    () async {
      await on('a', () async {
        final shop = server.memberShopId = await db.currentShopId();
        await addProduct('Rice');
        await sell('Rice');
        await sync(mode: FirstSyncMode.uploadExisting);
        final item = server.rows('bill_items').single;
        final parent = item['bill_uuid'];
        item['bill_uuid'] = 'missing';
        final result = await sync();
        expect(result.conflicts.map((c) => c.table), contains('bill_items'));
        expect(
          await db.getCloudSyncState(pullCursorKey(shop, 'bill_items')),
          isNull,
        );
        item['bill_uuid'] = parent;
        expect((await sync()).conflicts, isEmpty);
        expect(
          await db.getCloudSyncState(pullCursorKey(shop, 'bill_items')),
          isNotNull,
        );
      });
    },
  );

  test('pulls page through large tables', () async {
    await on('a', () async {
      server.memberShopId = await db.currentShopId();
      for (var i = 0; i < 20; i++) {
        await addProduct('Item $i');
      }
      await sync(mode: FirstSyncMode.uploadExisting);
    });
    await on('b', () async {
      await sync(admin: false, pageSize: 7);
      expect(await db.getAllProducts(), hasLength(20));
    });
  });

  test(
    'one rejected row does not block the others and retries later',
    () async {
      late String badUuid;
      await on('a', () async {
        server.memberShopId = await db.currentShopId();
        await sync(mode: FirstSyncMode.uploadExisting);
        for (final name in ['Tea', 'Sugar', 'Salt']) {
          await addProduct(name);
        }
        badUuid = (await productNamed('Sugar')).uuid;
        server.rejectKeys.add(badUuid);

        final result = await sync();
        expect(result.conflicts.map((c) => c.key), [badUuid]);
        expect(server.rows('products'), hasLength(2));
        expect(await db.cloudDirtyRows('products'), hasLength(1));

        server.rejectKeys.clear();
        final retry = await sync();
        expect(retry.conflicts, isEmpty);
        expect(server.rows('products'), hasLength(3));
      });
    },
  );

  test(
    'a failed role check stops the sync instead of skipping uploads',
    () async {
      await on('a', () async {
        server.memberShopId = await db.currentShopId();
        server.adminCheckError = Exception('network down');
        await expectLater(
          CloudSyncEngine(backend: server, database: db).sync(),
          throwsException,
        );
        expect(
          await db.getCloudSyncState(lastSyncKey(await db.currentShopId())),
          isNull,
        );
      });
    },
  );

  test('only changed rows are uploaded on later syncs', () async {
    await setUpShop();
    await on('a', () async {
      await sync();
      final before = server.uploads;
      await sync();
      expect(server.uploads, before);
      await sell('Rice');
      await sync();
      // bill + bill item + stock movement + payment; neither the product
      // nor the (per-device) bill-number counter is re-uploaded by a sale.
      expect(server.uploads - before, 4);
    });
  });

  test('customer item prices sync by UUID, removals too', () async {
    await setUpShop();
    late String priceUuid;
    await on('a', () async {
      final asha = await db.saveParty(Party(name: 'Asha'));
      final rice = await productNamed('Rice');
      await db.setPartyItemPrice(asha.id!, rice.id!, 99.5);
      await sync();
      final uploaded = server.rows('party_item_prices').single;
      priceUuid = uploaded['uuid'] as String;
      expect(uploaded['party_uuid'], asha.uuid);
      expect(uploaded['product_uuid'], rice.uuid);
      expect(uploaded['price'], 99.5);
      expect(uploaded.containsKey('party_id'), isFalse);
      expect(uploaded.containsKey('product_id'), isFalse);
      expect(uploaded.containsKey('sync_dirty'), isFalse);
    });
    await on('b', () async {
      await sync(admin: false);
      final asha = (await db.getParties(
        type: PartyType.customer,
      )).firstWhere((p) => p.name == 'Asha');
      final rice = await productNamed('Rice');
      expect(await db.getPartyPriceMap(asha.id!), {rice.id!: 99.5});
      expect((await db.getPartyItemPrices(asha.id!)).single.price, 99.5);
      expect(await db.cloudDirtyRows('party_item_prices'), isEmpty);
    });
    await on('a', () async {
      final asha = (await db.getParties(
        type: PartyType.customer,
      )).firstWhere((p) => p.name == 'Asha');
      await db.setPartyItemPrice(
        asha.id!,
        (await productNamed('Rice')).id!,
        null,
      );
      await sync();
      expect(
        server.row('party_item_prices', priceUuid)!['deleted_at'],
        isNotNull,
      );
    });
    await on('b', () async {
      await sync(admin: false);
      final asha = (await db.getParties(
        type: PartyType.customer,
      )).firstWhere((p) => p.name == 'Asha');
      expect(await db.getPartyPriceMap(asha.id!), isEmpty);
      expect(await db.getPartyItemPrices(asha.id!), isEmpty);
    });
  });

  test("godowns sync and a joining phone's stock lands in them", () async {
    await setUpShop();
    late String mainUuid;
    await on('a', () async {
      await db.addGodown('Back store');
      await sync();
      final godowns = await db.getGodowns();
      mainUuid = godowns.firstWhere((g) => g.isDefault).uuid;
      expect(server.rows('godowns').map((r) => r['name']).toSet(), {
        'Main godown',
        'Back store',
      });
    });
    await on('b', () async {
      await sync(admin: false);
      final godowns = await db.getGodowns();
      expect(godowns.map((g) => g.name).toSet(), {'Main godown', 'Back store'});
      expect(godowns.firstWhere((g) => g.isDefault).uuid, mainUuid);
      final rice = await productNamed('Rice');
      final stock = await db.getGodownStock(rice.id!);
      expect(stock.firstWhere((s) => s.godown.uuid == mainUuid).quantity, 10);
    });
  });
}
