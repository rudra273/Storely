import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/services/home_search.dart';
import 'package:storely/theme/app_theme.dart';
import '../support/home_search_fixture.dart';
import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  test('literal fields, phone-shaped query, alias and shared cap', () {
    final phone = Party(name: 'Alice', phone: '+91 (555) 123-4567');
    expect(HomeSearchQuery('555 123').party(phone), isTrue);
    expect(HomeSearchQuery('Alice555').party(phone), isFalse);
    expect(HomeSearchQuery('GST 123').party(phone), isFalse);
    expect(HomeSearchQuery('+-()').party(phone), isFalse);
    expect(
      HomeSearchQuery(
        'BAR-a',
      ).product(Product(quantity: 0, name: 'Tea', barcode: 'bar-A')),
      isTrue,
    );
    expect(
      HomeSearchQuery(
        'tools',
      ).product(Product(quantity: 0, name: 'Tea', category: 'Tools')),
      isTrue,
    );
    final supplier = Product(
      quantity: 0,
      name: 'Tea',
      supplier: 'Secret Vendor',
    );
    expect(HomeSearchQuery('secret').product(supplier), isTrue);
    expect(
      HomeSearchQuery('secret').product(supplier, allowSupplier: false),
      isFalse,
    );
    final bill = Bill(
      billNumber: 'SHOP-LOCAL-local-123',
      totalAmount: 1,
      itemCount: 0,
    );
    expect(HomeSearchQuery('INV-123').bill(bill), isTrue);
    expect(HomeSearchQuery('SHOP-LOCAL-local-123').bill(bill), isTrue);
    expect(
      HomeSearchQuery('INV-123').bill(
        Bill(billNumber: 'XSHOP-LOCAL-local-123', totalAmount: 1, itemCount: 0),
      ),
      isFalse,
    );
    final cappedPhone = '1' * 60;
    final capped = HomeSearchQuery('$cappedPhone X');
    expect(capped.text, cappedPhone);
    expect(capped.phoneDigits, cappedPhone);
  });
  final db = DatabaseHelper.instance;
  setUpAll(initTestDatabase);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('home-search-test.db');
    db.isAdminMutationAllowed = () => true;
  });
  tearDown(() async {
    db.isAdminMutationAllowed = null;
    await disposeTestDatabase();
  });
  test(
    'search projection rejects deleted and foreign related names without changing legacy reads',
    () async {
      await seedHomeSearchFixture();
      final shop = await db.currentShopId();
      final sql = await db.database;
      await sql.update(
        'categories',
        {'deleted_at': DateTime.now().toIso8601String()},
        where: 'shop_id = ?',
        whereArgs: [shop],
      );
      await sql.update(
        'parties',
        {'shop_id': 'foreign-shop'},
        where: "shop_id = ? AND party_type = 'supplier'",
        whereArgs: [shop],
      );
      final search = await db.getProductsForHomeSearch(shop);
      expect(search.length, 6);
      expect(
        search.every((p) => p.category == null && p.supplier == null),
        isTrue,
      );
      final legacy = (await db.getAllProducts()).where((p) => p.shopId == shop);
      expect(
        legacy.every(
          (p) => p.category == 'Tools' && p.supplier == 'Secret Vendor',
        ),
        isTrue,
      );
      final scope = await db.captureCheckoutScope();
      expect(await isCurrentHomeSearchScope(scope), isTrue);
      expect(
        await isCurrentHomeSearchScope(
          CheckoutScope('other-shop', scope.owner, scope.deviceId),
        ),
        isFalse,
      );
      expect(
        await isCurrentHomeSearchScope(
          CheckoutScope(shop, 'other-owner', scope.deviceId),
        ),
        isFalse,
      );
    },
  );

  testWidgets('missing scoped targets do not reprice or open stale details', (
    tester,
  ) async {
    await tester.runAsync(seedHomeSearchFixture);
    final scope = (await tester.runAsync(db.captureCheckoutScope))!;
    await tester.runAsync(() async {
      final sql = await db.database;
      await sql.update(
        'products',
        {'selling_price': 999},
        where: 'uuid = ?',
        whereArgs: ['product-A'],
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProductsScreen(
          initialProductUuid: 'foreign-product',
          searchScope: scope,
        ),
      ),
    );
    await waitForWidget(
      tester,
      find.textContaining('This product is no longer available.'),
    );
    expect(find.text('Edit Product'), findsNothing);
    expect(find.text('Match Foreign Product'), findsNothing);
    expect(
      await tester.runAsync(() async {
        final sql = await db.database;
        return (await sql.query(
          'products',
          where: 'uuid = ?',
          whereArgs: ['product-A'],
        )).single['selling_price'];
      }),
      999,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
