import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/product.dart';

import '../support/test_database.dart';

/// What voice added to a bill is saved with it, on this phone only.
void main() {
  final db = DatabaseHelper.instance;
  late CheckoutScope scope;
  const voice = {
    'version': 1,
    'next': 2,
    'items': [
      {'ref': 'v1', 'status': 'needs_choice', 'mention': 'milk'},
    ],
  };
  List<BillItem> lines(String name) => [
    BillItem(productName: name, quantity: 1, sellingPriceSnapshot: 40),
  ];

  setUpAll(initTestDatabase);
  setUp(() async {
    await resetTestDatabase('biller-drafts.db');
    scope = await db.captureCheckoutScope();
  });
  tearDown(disposeTestDatabase);

  Future<CheckoutCart?> save(
    List<BillItem> items, {
    Map<String, dynamic>? biller = voice,
  }) async => db.saveCartDraft(
    items,
    expectedScope: scope,
    expectedCart: await db.loadCheckoutCart(scope),
    biller: biller,
  );

  test('a version 31 database gains the table and keeps its bills', () async {
    await db.insertProduct(
      Product(name: 'Soap', sellingPrice: 40, quantity: 5),
    );
    await db.saveCartDraft(lines('Soap'), expectedScope: scope);
    final raw = await db.database;
    await raw.execute('DROP TABLE biller_drafts');
    await raw.execute('PRAGMA user_version = 31');
    await db.close();

    final upgraded = await db.database;
    expect(
      (await upgraded.rawQuery("PRAGMA user_version")).single.values.single,
      33,
    );
    expect((await db.getAllProducts()).single.name, 'Soap');
    final cart = await db.loadCheckoutCart(scope);
    expect(cart!.cart.items.single.productName, 'Soap');
    expect(await db.loadBillerDraft(scope), isNull);
    await save(cart.cart.items);
    await db.close();
    expect(await db.loadBillerDraft(scope), voice);
  });

  test('unclear items are kept before the bill has any line', () async {
    expect(await save(const []), isNull);
    await db.close();
    expect(await db.loadBillerDraft(scope), voice);
    // A save that does not mention voice leaves it alone.
    await save(lines('Soap'), biller: null);
    expect(await db.loadBillerDraft(scope), voice);
    // Emptying the bill forgets it.
    await save(const [], biller: null);
    expect(await db.loadBillerDraft(scope), isNull);
  });

  test('lines and voice items are written together or not at all', () async {
    final first = (await save(lines('Soap'), biller: const {}))!;
    await save(lines('Milk'), biller: const {});
    await expectLater(
      db.saveCartDraft(
        lines('Rice'),
        expectedScope: scope,
        expectedCart: first,
        biller: voice,
      ),
      throwsStateError,
    );
    expect(await db.loadBillerDraft(scope), isNull);
  });

  test('voice items follow the bill when it is held and resumed', () async {
    final cart = (await save(lines('Soap')))!;
    final held = await db.parkCheckoutCart(cart, 'Table 1');
    expect(await db.loadBillerDraft(scope), isNull);

    const other = {'version': 1, 'next': 5};
    final active = (await save(lines('Milk'), biller: other))!;
    await db.resumeCheckoutCart(scope, held.cart.id, active: active);
    expect(await db.loadBillerDraft(scope), voice);

    // The bill it replaced is held with its own voice items.
    final parked = (await db.getHeldBills()).single;
    final current = await db.loadCheckoutCart(scope);
    await db.resumeCheckoutCart(scope, parked.id, active: current);
    expect(await db.loadBillerDraft(scope), other);

    await db.deleteHeldBill((await db.getHeldBills()).single.id);
    final raw = await db.database;
    expect(await raw.query('biller_drafts'), hasLength(1));
  });

  test('signing in keeps the voice items of the open bill', () async {
    await save(lines('Soap'));
    await db.bindCloudUserData('user-1', bindPreferences: false);
    await expectLater(db.loadBillerDraft(scope), throwsStateError);
    scope = await db.captureCheckoutScope();
    expect(scope.owner, 'user-1');
    expect(await db.loadBillerDraft(scope), voice);
  });
}
