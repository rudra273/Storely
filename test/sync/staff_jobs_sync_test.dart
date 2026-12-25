import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/shop_job.dart';
import 'package:storely/services/sync/cloud_sync_engine.dart';
import 'package:storely/services/sync_status.dart';

import '../support/fake_sync_backend.dart';
import '../support/test_database.dart';

/// An owner's phone (a) and a staff phone (b) whose jobs change.
void main() {
  final db = DatabaseHelper.instance;
  late FakeSyncBackend server;
  late String shop;

  setUpAll(initTestDatabase);

  Future<void> deleteDevices() async {
    await db.close();
    for (final name in ['a.db', 'b.db']) {
      final file = File(p.join(await getDatabasesPath(), name));
      if (file.existsSync()) await deleteDatabase(file.path);
    }
  }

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
    bool admin = false,
    Set<ShopJob> jobs = ShopJob.all,
    FirstSyncMode? mode,
  }) => CloudSyncEngine(
    backend: server,
    database: db,
    knownIsAdmin: admin,
    jobs: jobs,
    mayMissCosts: !admin,
  ).sync(firstSyncMode: mode);

  Future<bool> align(
    Set<ShopJob> jobs, {
    bool full = false,
  }) => db.alignMemberView(
    shop,
    full: full,
    cost: jobs.contains(ShopJob.purchases) || jobs.contains(ShopJob.reports),
    purchases: jobs.contains(ShopJob.purchases),
    expenses: jobs.contains(ShopJob.expenses) || jobs.contains(ShopJob.reports),
  );

  Future<Product> rice() async =>
      (await db.getAllProducts()).firstWhere((p) => p.name.startsWith('Rice'));

  Future<Map<String, Object?>> only(String table) async =>
      (await (await db.database).query(table)).single;

  Future<int> dirty() async {
    var count = 0;
    for (final table in [
      'products',
      'bills',
      'bill_items',
      'stock_movements',
      'expenses',
      'audit_log',
    ]) {
      count += (await (await db.database).query(
        table,
        where: 'sync_dirty <> 0',
      )).length;
    }
    return count;
  }

  setUp(() async {
    server = FakeSyncBackend();
    await deleteDevices();
    await on('a', () async {
      shop = server.memberShopId = await db.currentShopId();
      await db.insertProduct(
        Product(
          name: 'Rice',
          sellingPrice: 118,
          purchasePrice: 100,
          quantity: 10,
        ),
      );
      final item = await db.buildBillItemForProduct(await rice());
      await db.insertBill(
        Bill(
          customerName: 'Walk-in',
          subtotalAmount: item.subtotal,
          totalAmount: item.subtotal,
          itemCount: 1,
          isPaid: true,
        ),
        [item],
      );
      await db.saveExpense(
        Expense(category: 'rent', amount: 500, date: DateTime(2026, 12, 1)),
      );
      await sync(admin: true, mode: FirstSyncMode.uploadExisting);
    });
    await on('b', () async {
      await sync();
      expect((await rice()).purchasePrice, 100);
      expect((await only('expenses'))['amount'], 500);
    });
  });

  tearDown(() async {
    db.isJobAllowed = null;
    await deleteDevices();
    DatabaseHelper.databaseFileName = 'storely.db';
  });

  test(
    'losing cost and expenses clears them here and uploads nothing',
    () async {
      await on('b', () async {
        final uploads = server.uploads;
        expect(await align(ShopJob.usual), isFalse);
        expect((await rice()).purchasePrice, 0);
        expect((await rice()).sellingPrice, 118);
        final line = await only('bill_items');
        expect(line['cost_snapshot'], 0);
        expect(line['profit_snapshot'], 0);
        expect(line['purchase_price_snapshot'], 0);
        expect(await (await db.database).query('expenses'), isEmpty);
        expect(await dirty(), 0);
        await sync(jobs: ShopJob.usual);
        expect(server.uploads, uploads);
      });
      expect(server.rows('products').single['purchase_price'], 100);
      expect(server.rows('expenses').single['deleted_at'], isNull);
    },
  );

  test('work not uploaded yet is kept, and uploads without a cost', () async {
    await on('b', () async {
      await align({ShopJob.items});
      db.isJobAllowed = (job) => job == ShopJob.items;
      // The form may send any cost; it can never reach the item.
      await db.updateProduct(
        (await rice()).copyWith(name: 'Rice 1 kg', purchasePrice: 7),
      );
      expect((await rice()).purchasePrice, 0);
      expect(await dirty(), greaterThan(0));
      await align({ShopJob.items});
      expect((await rice()).name, 'Rice 1 kg');
      await sync(jobs: {ShopJob.items});
      expect(await dirty(), 0);
    });
    final saved = server.rows('products').single;
    expect(saved['name'], 'Rice 1 kg');
    expect(saved['purchase_price'], 100);
  });

  test('suppliers leave with the job and return with it', () async {
    await on('a', () async {
      await db.saveParty(
        Party(name: 'Gupta', phone: '9000000001', type: PartyType.supplier),
      );
      await db.saveParty(
        Party(name: 'Asha', phone: '9000000002', type: PartyType.customer),
      );
      await sync(admin: true);
    });
    Future<List<String>> names() async => [
      for (final row in await (await db.database).query(
        'parties',
        orderBy: 'name',
      ))
        row['name'] as String,
    ];
    await on('b', () async {
      await sync();
      expect(await names(), ['Asha', 'Gupta']);
      await align(ShopJob.usual);
      expect(await names(), ['Asha']);
      expect(await align(ShopJob.all), isTrue);
      await sync();
      expect(await names(), ['Asha', 'Gupta']);
    });
    expect(server.rows('suppliers').single['deleted_at'], isNull);
  });

  test('history details are for the owner, whatever the jobs', () async {
    await on('a', () async {
      await (await db.database).insert('audit_log', {
        'uuid': 'audit-1',
        'shop_id': shop,
        'entity_type': 'bill',
        'entity_uuid': 'x',
        'action': 'edited',
        'details': 'Total 5 to 6',
        'created_at': '2026-12-01T10:00:00',
        'updated_at': '2026-12-01T10:00:00',
        'sync_dirty': 1,
      });
      await sync(admin: true);
    });
    Future<Object?> details() async => (await (await db.database).query(
      'audit_log',
      where: "uuid = 'audit-1'",
    )).single['details'];
    await on('b', () async {
      await sync();
      await align(ShopJob.all);
      expect(await details(), isNull);
      // Made an admin: the details are read again.
      expect(await align(ShopJob.all, full: true), isTrue);
      await sync(admin: true);
      expect(await details(), 'Total 5 to 6');
    });
  });

  test('a new staff phone does not ask for jobs it never needed', () async {
    await deleteDatabase(p.join(await getDatabasesPath(), 'b.db'));
    await on('b', () async {
      db.isJobAllowed = ShopJob.usual.contains;
      await sync(jobs: ShopJob.usual);
      await SyncStatus.instance.refresh();
      expect(SyncStatus.instance.pending, isEmpty);
      final item = await db.buildBillItemForProduct(await rice());
      await db.insertBill(
        Bill(
          customerName: 'Asha',
          customerPhone: '9000000002',
          subtotalAmount: item.subtotal,
          totalAmount: item.subtotal,
          itemCount: 1,
          isPaid: true,
        ),
        [item],
      );
      await SyncStatus.instance.refresh();
      expect(SyncStatus.instance.pending['bills'], 1);
      expect(SyncStatus.instance.waitingForJob, isEmpty);
    });
  });

  test('waiting purchases name the job the owner must turn on', () async {
    await on('b', () async {
      final sql = await db.database;
      await sql.insert('purchase_documents', {
        'uuid': 'p1',
        'shop_id': shop,
        'payload': '{}',
        'origin': 'android',
        'sync_state': 'pending',
        'created_at': '2026-12-01T10:00:00',
        'purchase_date': '2026-12-01',
      });
      await sql.update('products', {'sync_dirty': 1});
      final status = SyncStatus.instance;
      addTearDown(status.refresh);
      await status.refresh();
      expect(status.waitingForJob, isEmpty);

      db.isJobAllowed = ShopJob.usual.contains;
      await status.refresh();
      expect(status.pending['purchase_documents'], 1);
      // Purchases also uploads the items, so only one job is asked for.
      expect(status.waitingForJob, {
        ShopJob.purchases: ['purchase_documents', 'products'],
      });

      db.isJobAllowed = (job) => job != ShopJob.purchases;
      await status.refresh();
      expect(status.waitingForJob, {
        ShopJob.purchases: ['purchase_documents'],
      });
    });
  });

  test('an unsent expense survives losing the job', () async {
    await on('b', () async {
      await db.saveExpense(
        Expense(category: 'tea', amount: 20, date: DateTime(2026, 12, 2)),
      );
      await align(ShopJob.usual);
      expect((await only('expenses'))['amount'], 20);
    });
  });

  test('regaining the jobs downloads everything again', () async {
    await on('b', () async {
      await align(ShopJob.usual);
      await sync(jobs: ShopJob.usual);
      expect(await align(ShopJob.all), isTrue);
      expect(await db.isMemberViewWaiting(shop), isTrue);
      await sync();
      await db.memberViewArrived(shop);
      expect(await db.isMemberViewWaiting(shop), isFalse);
      expect((await rice()).purchasePrice, 100);
      final line = await only('bill_items');
      expect(line['cost_snapshot'], 100);
      expect(line['profit_snapshot'], isNot(0));
      expect((await only('expenses'))['amount'], 500);
      expect(await dirty(), 0);
      expect(await align(ShopJob.all), isFalse);
    });
  });

  test('a staff member made admin gets everything back once', () async {
    await on('b', () async {
      await align(ShopJob.usual);
      expect(await align(ShopJob.all, full: true), isTrue);
      await sync(admin: true);
      await db.memberViewArrived(shop);
      expect((await rice()).purchasePrice, 100);
      expect(await align(ShopJob.all, full: true), isFalse);
      expect(await db.getCloudSyncState('member_view:$shop'), isNull);
    });
  });

  test("an owner's phone is never touched", () async {
    await on('a', () async {
      expect(await align(const {}, full: true), isFalse);
      expect((await rice()).purchasePrice, 100);
      expect((await only('expenses'))['amount'], 500);
      expect(await dirty(), 0);
    });
  });

  test('each job uploads its own records only', () async {
    await on('b', () async {
      await db.saveExpense(
        Expense(category: 'tea', amount: 20, date: DateTime(2026, 12, 2)),
      );
      await db.insertProduct(
        Product(name: 'Dal', sellingPrice: 90, quantity: 1),
      );
      await sync(jobs: {ShopJob.items});
      expect(server.rows('products'), hasLength(2));
      expect(server.rows('expenses'), hasLength(1));
      await sync(jobs: {ShopJob.expenses});
      expect(server.rows('expenses'), hasLength(2));
    });
  });
}
