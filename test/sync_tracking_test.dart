import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';

void main() {
  late DatabaseHelper db;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = DatabaseHelper.instance;
    await db.close();
    await _deleteStorelyDb();
  });

  tearDown(() async {
    await db.close();
    await _deleteStorelyDb();
  });

  Future<int> dirty(String table, {String where = '1 = 1'}) async {
    final raw = await db.database;
    final rows = await raw.rawQuery(
      'SELECT COUNT(*) AS n FROM $table WHERE sync_dirty = 1 AND $where',
    );
    return rows.single['n'] as int;
  }

  Future<void> markAllClean() async {
    final raw = await db.database;
    for (final table in [
      'products',
      'parties',
      'bills',
      'bill_items',
      'bill_payments',
      'stock_movements',
    ]) {
      await raw.update(table, {'sync_dirty': 0});
    }
  }

  Future<int> sell(int productId, {String? phone, bool paid = true}) async {
    final product = await db.getProductById(productId);
    final item = await db.buildBillItemForProduct(product!);
    return db.insertBill(
      Bill(
        customerName: 'Asha',
        customerPhone: phone,
        subtotalAmount: item.subtotal,
        totalAmount: item.subtotal,
        itemCount: 1,
        isPaid: paid,
      ),
      [item],
    );
  }

  test('local inserts and real edits are queued for upload', () async {
    final id = await db.insertProduct(
      Product(name: 'Soap', sellingPrice: 23.6, purchasePrice: 20, quantity: 5),
    );
    expect(await dirty('products'), 1);

    await markAllClean();
    final product = await db.getProductById(id);
    await db.updateProduct(product!.copyWith(name: 'Bath Soap'));
    expect(await dirty('products'), 1);
  });

  test('a sale does not re-queue the product (stock cache only)', () async {
    final id = await db.insertProduct(
      Product(name: 'Soap', sellingPrice: 23.6, purchasePrice: 20, quantity: 5),
    );
    await markAllClean();

    await sell(id);

    expect(await dirty('products'), 0);
    expect(await dirty('bills'), 1);
    expect(await dirty('stock_movements'), 1);
    expect((await db.getProductById(id))!.quantity, 4);
  });

  test('recording a payment queues the payment, not the bill', () async {
    final id = await db.insertProduct(
      Product(name: 'Soap', sellingPrice: 23.6, purchasePrice: 20, quantity: 5),
    );
    final billId = await sell(id, paid: false);
    await markAllClean();

    await db.recordBillPayment(billId, amount: 1);

    expect(await dirty('bill_payments'), 1);
    expect(await dirty('bills'), 0);
  });

  test('loading parties does not re-stamp parties or bills', () async {
    final id = await db.insertProduct(
      Product(name: 'Soap', sellingPrice: 23.6, purchasePrice: 20, quantity: 5),
    );
    await sell(id, phone: '9876543210');
    await db.getPartySummaries();
    await markAllClean();
    final raw = await db.database;
    final before = await raw.query('parties', columns: ['updated_at']);

    await db.getPartySummaries();
    await db.getPartySummaries();

    expect(await dirty('parties'), 0);
    expect(await dirty('bills'), 0);
    final after = await raw.query('parties', columns: ['updated_at']);
    expect(after, before);
  });

  for (final cloudNewer in [true, false]) {
    test(
      'same-name customer merge exports valid bill references (cloud newer: $cloudNewer)',
      () async {
        final productId = await db.insertProduct(
          Product(name: 'Rice', mrp: 105, purchasePrice: 60, quantity: 10),
        );
        await sell(productId, phone: '9876543210', paid: false);
        final raw = await db.database;
        final localCustomer = (await raw.query('parties')).single;
        await raw.update('parties', {'updated_at': '2026-10-20T00:00:00.000Z'});
        final shop = await db.currentShopId();
        final conflicts = await db.cloudImportRows('customers', [
          {
            'uuid': 'web-customer',
            'shop_id': shop,
            'name': 'asha',
            'email': 'asha@example.com',
            'created_at': '2026-10-19T00:00:00.000Z',
            'updated_at': cloudNewer
                ? '2026-10-21T00:00:00.000Z'
                : '2026-10-19T00:00:00.000Z',
          },
        ]);
        expect(conflicts, isEmpty);
        final customer = (await raw.query('parties')).single;
        expect(customer['uuid'], 'web-customer');
        expect(customer['id'], localCustomer['id']);
        expect(customer['email'], cloudNewer ? 'asha@example.com' : isNull);
        final outgoing = (await db.cloudDirtyRows('bills')).single;
        expect(outgoing['customer_uuid'], 'web-customer');
        if (!cloudNewer) {
          expect(await dirty('parties'), 1);
        }
      },
    );
  }

  test(
    'a pulled customer with the same phone stays a separate customer',
    () async {
      final productId = await db.insertProduct(
        Product(name: 'Rice', mrp: 105, purchasePrice: 60, quantity: 10),
      );
      await sell(productId, phone: '9876543210', paid: false);
      final raw = await db.database;
      final localCustomer = (await raw.query('parties')).single;
      final conflicts = await db.cloudImportRows('customers', [
        {
          'uuid': 'web-customer',
          'shop_id': await db.currentShopId(),
          'name': 'Ravi',
          'phone': '9876543210',
          'created_at': '2026-10-19T00:00:00.000Z',
          'updated_at': '2026-10-21T00:00:00.000Z',
        },
      ]);
      expect(conflicts, isEmpty);
      final parties = await raw.query('parties', orderBy: 'id');
      expect(parties, hasLength(2));
      expect(parties.first['uuid'], localCustomer['uuid']);
      expect(parties.first['name'], 'Asha');
      expect(parties.last['uuid'], 'web-customer');
      expect(parties.last['phone'], '9876543210');
    },
  );

  test('a removed customer price is a synced soft delete', () async {
    final asha = await db.saveParty(Party(name: 'Asha'));
    final id = await db.insertProduct(
      Product(name: 'Rice', sellingPrice: 60, quantity: 5),
    );
    await db.setPartyItemPrice(asha.id!, id, 55);
    await markAllClean();
    final raw = await db.database;
    await raw.update('party_item_prices', {'sync_dirty': 0});

    await db.setPartyItemPrice(asha.id!, id, null);
    final rows = await raw.query('party_item_prices');
    expect(rows.single['deleted_at'], isNotNull);
    final outgoing = (await db.cloudDirtyRows('party_item_prices')).single;
    expect(outgoing['deleted_at'], isNotNull);
    expect(outgoing['party_uuid'], asha.uuid);
    expect(await db.getPartyPriceMap(asha.id!), isEmpty);

    // Pricing it again starts a new live row; the old one stays deleted.
    await db.setPartyItemPrice(asha.id!, id, 50);
    expect(await raw.query('party_item_prices'), hasLength(2));
    expect(await db.getPartyPriceMap(asha.id!), {id: 50});
  });

  test(
    'a cloud price for an item already priced here adopts the cloud row',
    () async {
      final asha = await db.saveParty(Party(name: 'Asha'));
      final id = await db.insertProduct(
        Product(name: 'Rice', sellingPrice: 60, quantity: 5),
      );
      await db.setPartyItemPrice(asha.id!, id, 55);
      final raw = await db.database;
      await raw.update('party_item_prices', {
        'updated_at': '2026-10-20T00:00:00.000Z',
      });
      final product = (await db.getProductById(id))!;
      final conflicts = await db.cloudImportRows('party_item_prices', [
        {
          'uuid': 'cloud-price',
          'shop_id': await db.currentShopId(),
          'party_uuid': asha.uuid,
          'product_uuid': product.uuid,
          'price': 52,
          'device_id': null,
          'created_at': '2026-10-21T00:00:00.000Z',
          'updated_at': '2026-10-21T00:00:00.000Z',
          'deleted_at': null,
        },
      ]);
      expect(conflicts, isEmpty);
      final row = (await raw.query('party_item_prices')).single;
      expect(row['uuid'], 'cloud-price');
      expect(row['price'], 52);
      expect(await db.getPartyPriceMap(asha.id!), {id: 52});
    },
  );

  test(
    "a cloud godown with this phone's godown name adopts its identity",
    () async {
      final id = await db.insertProduct(
        Product(name: 'Rice', sellingPrice: 60, quantity: 5),
      );
      final localMain = (await db.getGodowns()).single;
      final conflicts = await db.cloudImportRows('godowns', [
        {
          'uuid': 'cloud-main',
          'shop_id': await db.currentShopId(),
          'name': localMain.name,
          'is_default': 1,
          'created_at': '2026-10-01T00:00:00.000Z',
          'updated_at': '2026-10-01T00:00:00.000Z',
          'deleted_at': null,
        },
      ]);
      expect(conflicts, isEmpty);
      final godown = (await db.getGodowns()).single;
      expect(godown.uuid, 'cloud-main');
      expect((await db.getGodownStock(id)).single.quantity, 5);
      final movement = (await db.cloudDirtyRows('stock_movements')).single;
      expect(movement['godown_uuid'], 'cloud-main');
    },
  );

  test('godowns and customer prices are synced tables', () {
    expect(storelyCloudTables, containsAll(['godowns', 'party_item_prices']));
    final prices = storelyCloudTables.indexOf('party_item_prices');
    expect(prices, greaterThan(storelyCloudTables.indexOf('customers')));
    expect(prices, greaterThan(storelyCloudTables.indexOf('products')));
    expect(
      storelyCloudTables.indexOf('godowns'),
      lessThan(storelyCloudTables.indexOf('stock_movements')),
    );
  });

  test('rows imported from the cloud arrive clean', () async {
    final shopId = await db.currentShopId();
    await db.cloudImportRows('categories', [
      {
        'uuid': 'cat-1',
        'shop_id': shopId,
        'name': 'Snacks',
        'created_at': '2026-10-01T00:00:00.000Z',
        'updated_at': '2026-10-01T00:00:00.000Z',
      },
    ]);
    expect(await dirty('categories', where: "uuid = 'cat-1'"), 0);

    // Updating it from the cloud again also stays clean.
    await db.cloudImportRows('categories', [
      {
        'uuid': 'cat-1',
        'shop_id': shopId,
        'name': 'Snacks & Namkeen',
        'created_at': '2026-10-01T00:00:00.000Z',
        'updated_at': '2026-10-02T00:00:00.000Z',
      },
    ]);
    expect(await dirty('categories', where: "uuid = 'cat-1'"), 0);
    final exported = await db.cloudExportRows('categories');
    expect(exported.any((row) => row.containsKey('sync_dirty')), isFalse);
  });
}

Future<void> _deleteStorelyDb() async {
  final dbPath = await getDatabasesPath();
  await deleteDatabase(p.join(dbPath, 'storely.db'));
}
