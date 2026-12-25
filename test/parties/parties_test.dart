import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/party_settings.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/parties_screen.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

Future<void> _settle(WidgetTester tester) async {
  await settleIo(tester);
  await waitForIo(tester, () => !_loading(), reason: 'Parties still loading');
}

bool _loading() =>
    find.byType(AppSkeletonList).evaluate().isNotEmpty ||
    find.byType(CircularProgressIndicator).evaluate().isNotEmpty;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(initTestDatabase);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db.onDatabaseChanged = null;
    db.isAdminMutationAllowed = null;
    await resetTestDatabase('parties.db');
  });

  tearDown(disposeTestDatabase);

  Future<int> sell(String phone, double total, {bool paid = false}) =>
      db.insertBill(
        Bill(
          customerName: 'Asha',
          customerPhone: phone,
          totalAmount: total,
          itemCount: 1,
          isPaid: paid,
          paidAmount: paid ? total : 0,
        ),
        [BillItem(productName: 'Soap', mrp: total)],
      );

  group('party data', () {
    test('a party is saved once per type and name', () async {
      final asha = await db.saveParty(
        Party(name: 'Asha', phone: '98765 43210', openingBalance: 100),
      );
      expect(asha.uuid, isNotEmpty);
      expect(asha.phone, '919876543210');
      // A supplier may share a customer's name.
      await db.saveParty(Party(type: PartyType.supplier, name: 'Asha'));
      await expectLater(db.saveParty(Party(name: 'asha')), throwsArgumentError);
      expect(await db.getParties(type: PartyType.customer), hasLength(1));
      expect(await db.getParties(type: PartyType.supplier), hasLength(1));
    });

    test('a saved party keeps its type', () async {
      final asha = await db.saveParty(Party(name: 'Asha'));
      await expectLater(
        db.saveParty(asha.copyWith(type: PartyType.supplier)),
        throwsArgumentError,
      );
      await db.saveParty(asha.copyWith(name: 'Asha Devi'));
      final saved = (await db.getParties()).single;
      expect((saved.name, saved.type), ('Asha Devi', PartyType.customer));
    });

    test('a bill with a phone links to (or creates) its customer', () async {
      final asha = await db.saveParty(Party(name: 'Asha', phone: '9876543210'));
      await sell('+91 98765 43210', 200);
      await sell('9123456789', 50);

      final bills = await db.getAllBills();
      expect(bills.firstWhere((b) => b.totalAmount == 200).customerId, asha.id);
      final customers = await db.getParties(type: PartyType.customer);
      expect(customers.map((p) => p.phone), contains('919123456789'));
    });

    test('walk-in dues leave out saved customers and paid bills', () async {
      expect(await db.walkInDues(), 0);
      await sell('9876543210', 300); // saved as a customer
      await sell('', 200);
      await sell('', 50, paid: true);
      expect(await db.walkInDues(), 200);
    });

    test('balance is the opening balance plus unpaid bills', () async {
      final asha = await db.saveParty(
        Party(name: 'Asha', phone: '9876543210', openingBalance: 100),
      );
      final billId = await sell('9876543210', 300);
      await sell('9876543210', 80, paid: true);
      await db.recordBillPayment(billId, amount: 120);

      final summary = (await db.getPartySummary(asha.id!))!;
      expect(summary.balance, 280);
      expect(summary.toCollect, 280);
      expect(summary.totalBilled, 380);
      expect(summary.billCount, 2);

      final statement = await db.getPartyStatement(asha);
      expect(statement.first.title, 'Opening balance');
      expect(statement.last.balanceAfter, 280);
      expect(
        statement.map((e) => e.title),
        containsAll(['Sale', 'Payment received']),
      );
    });

    test('a supplier opening balance owed is To Pay', () async {
      final mill = await db.saveParty(
        Party(type: PartyType.supplier, name: 'Mill', openingBalance: -500),
      );
      final summary = (await db.getPartySummary(mill.id!))!;
      expect(summary.toPay, 500);
      expect(summary.toCollect, 0);
    });

    test('an item supplier is a supplier party', () async {
      await db.insertProduct(
        Product(name: 'Rice', sellingPrice: 60, quantity: 1, supplier: 'Mill'),
      );
      expect(await db.getSupplierNames(), ['Mill']);
    });

    test('a deleted party leaves the list but bills keep its name', () async {
      final asha = await db.saveParty(Party(name: 'Asha', phone: '9876543210'));
      await sell('9876543210', 100);
      await db.deleteParty(asha.id!);
      expect(await db.getParties(), isEmpty);
      expect((await db.getAllBills()).single.customerName, 'Asha');
    });

    test('customer parties sync as the cloud customers table', () async {
      await db.saveParty(Party(name: 'Asha', billingAddress: 'Main road'));
      await db.saveParty(Party(type: PartyType.supplier, name: 'Mill'));

      final customers = await db.cloudDirtyRows('customers');
      final suppliers = await db.cloudDirtyRows('suppliers');
      expect(customers.single['name'], 'Asha');
      expect(customers.single['address'], 'Main road');
      expect(customers.single.containsKey('party_type'), isFalse);
      expect(suppliers.single['name'], 'Mill');

      final shop = await db.currentShopId();
      await db.cloudImportRows('suppliers', [
        {
          'uuid': 'web-supplier',
          'shop_id': shop,
          'name': 'Web Mill',
          'address': 'Industrial area',
          'created_at': '2026-10-01T00:00:00.000Z',
          'updated_at': '2026-10-01T00:00:00.000Z',
        },
      ]);
      final pulled = (await db.getParties(
        type: PartyType.supplier,
      )).firstWhere((p) => p.uuid == 'web-supplier');
      expect(pulled.billingAddress, 'Industrial area');
    });
  });

  group('categories, custom fields and item prices', () {
    test('renaming a category moves its parties; deleting clears it', () async {
      await db.savePartySettings(
        const PartySettings(categories: ['Retail', 'Hotel']),
      );
      final asha = await db.saveParty(Party(name: 'Asha', category: 'Retail'));
      final ravi = await db.saveParty(Party(name: 'Ravi', category: 'Hotel'));

      await db.savePartySettings(
        const PartySettings(categories: ['Shops', 'Hotel']),
        renamedCategories: {'Retail': 'Shops'},
      );
      expect((await db.getParty(asha.id!))!.category, 'Shops');

      await db.savePartySettings(const PartySettings(categories: ['Shops']));
      expect((await db.getParty(ravi.id!))!.category, isNull);
      expect((await db.getParty(asha.id!))!.category, 'Shops');
      expect((await db.getPartySettings()).categories, ['Shops']);
    });

    test('custom field values are kept by field id', () async {
      const route = PartyCustomField(id: 'route', name: 'Route');
      await db.savePartySettings(const PartySettings(customFields: [route]));
      final asha = await db.saveParty(
        Party(name: 'Asha', customFields: {'route': ' North  lane ', 'x': ''}),
      );
      final stored = (await db.getParty(asha.id!))!;
      expect(stored.customFields, {'route': 'North lane'});
      expect((await db.getPartySettings()).customFields.single.name, 'Route');
    });

    test(
      'a customer item price replaces the selling price on a line',
      () async {
        final asha = await db.saveParty(Party(name: 'Asha'));
        final id = await db.insertProduct(
          Product(name: 'Rice', sellingPrice: 60, quantity: 5),
        );
        await db.setPartyItemPrice(asha.id!, id, 55);
        final prices = await db.getPartyItemPrices(asha.id!);
        expect(prices.single.price, 55);
        expect(prices.single.regularPrice, 60);

        final rice = (await db.getProductById(id))!;
        final line = await db.buildBillItemForProduct(
          rice,
          partyPrice: (await db.getPartyPriceMap(asha.id!))[id],
        );
        expect(line.sellingPriceSnapshot, 55);

        await db.setPartyItemPrice(asha.id!, id, null);
        expect(await db.getPartyItemPrices(asha.id!), isEmpty);
      },
    );
  });

  group('Parties screens', () {
    Future<void> pump(WidgetTester tester, Widget home) async {
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      );
      await _settle(tester);
    }

    testWidgets(
      'Customers and Suppliers tabs, summary, sort, chips and search',
      (tester) async {
        await tester.runAsync(() async {
          await db.saveParty(Party(name: 'Asha', openingBalance: 250));
          await db.saveParty(Party(name: 'Bharat', openingBalance: 900));
          await db.saveParty(Party(name: 'Ravi'));
          await db.saveParty(
            Party(type: PartyType.supplier, name: 'Mill', openingBalance: -400),
          );
        });
        await pump(tester, const PartiesScreen());

        // Customers tab first; Mill is a supplier.
        expect(find.text('Asha'), findsOneWidget);
        expect(find.text('Mill'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('parties-to-collect')),
            matching: find.text('₹1,150'),
          ),
          findsOneWidget,
        );
        expect(find.text('from 2 customers'), findsOneWidget);
        // Biggest amount owed first, settled last.
        final y = [
          'Bharat',
          'Asha',
          'Ravi',
        ].map((n) => tester.getTopLeft(find.text(n)).dy).toList();
        expect(y[0] < y[1] && y[1] < y[2], isTrue);
        expect(find.text('Settled'), findsWidgets);

        await _tap(
          tester,
          find.byKey(const ValueKey('parties-balance-settled')),
        );
        expect(find.text('Ravi'), findsOneWidget);
        expect(find.text('Asha'), findsNothing);
        await _tap(tester, find.byKey(const ValueKey('parties-balance-all')));

        await tester.enterText(
          find.byKey(const ValueKey('parties-search')),
          'zz',
        );
        await tester.pump();
        expect(find.text('No party matches “zz”.'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('parties-search')),
          '',
        );
        await tester.pump();

        await _tap(
          tester,
          find.byKey(const ValueKey('parties-filter-supplier')),
        );
        expect(find.text('Asha'), findsNothing);
        expect(find.text('Mill'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('parties-to-pay')),
            matching: find.text('₹400'),
          ),
          findsOneWidget,
        );
        expect(find.text('Add supplier'), findsOneWidget);
      },
    );

    testWidgets('an unpaid walk-in bill is money to collect', (tester) async {
      await tester.runAsync(() async {
        await db.saveParty(Party(name: 'Ravi'));
        await sell('', 200);
      });
      await pump(tester, const PartiesScreen());
      expect(find.text('All settled'), findsNothing);
      expect(find.text('Nobody owes you'), findsNothing);
      expect(find.text('₹200'), findsOneWidget);
      expect(find.text('₹200 on bills with no saved customer'), findsOneWidget);
    });

    testWidgets('creates a supplier with an opening balance to pay', (
      tester,
    ) async {
      await pump(tester, const PartiesScreen());
      // Let the add button finish its entrance before tapping it.
      await tester.pump(const Duration(milliseconds: 400));
      await _tap(tester, find.byKey(const ValueKey('parties-create')));
      await _tap(tester, find.text('Supplier'));
      await tester.enterText(
        find.byKey(const ValueKey('party-name')),
        'Fresh Farms',
      );
      await tester.enterText(
        find.byKey(const ValueKey('party-opening-balance')),
        '1200',
      );
      await _tap(tester, find.byKey(const ValueKey('party-save')));

      final saved = (await tester.runAsync(
        () => db.getParties(type: PartyType.supplier),
      ))!.single;
      expect(saved.name, 'Fresh Farms');
      expect(saved.openingBalance, -1200);
      expect(find.text('Fresh Farms'), findsOneWidget);
    });

    testWidgets('settings add a category used by the form and the filter', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await db.saveParty(Party(name: 'Asha'));
        await db.saveParty(Party(name: 'Ravi'));
      });
      await pump(tester, const PartiesScreen());
      await _tap(tester, find.byKey(const ValueKey('parties-settings')));
      await _tap(tester, find.byKey(const ValueKey('party-category-add')));
      await tester.enterText(
        find.byKey(const ValueKey('party-setting-name')),
        'Hotel',
      );
      await _tap(tester, find.byKey(const ValueKey('party-setting-save')));
      await _tap(tester, find.byKey(const ValueKey('party-field-add')));
      await tester.enterText(
        find.byKey(const ValueKey('party-setting-name')),
        'Route',
      );
      await _tap(tester, find.byKey(const ValueKey('party-setting-save')));
      final settings = (await tester.runAsync(db.getPartySettings))!;
      expect(settings.categories, ['Hotel']);
      final route = settings.customFields.single;

      // Back to the list; edit Asha and put her in Hotel.
      await tester.pageBack();
      await _settle(tester);
      final asha = (await tester.runAsync(
        db.getParties,
      ))!.firstWhere((p) => p.name == 'Asha');
      await _tap(tester, find.byKey(ValueKey('party-row-${asha.uuid}')));
      await _tap(tester, find.byKey(const ValueKey('party-edit')));
      await _tap(tester, find.byKey(const ValueKey('party-category')));
      await _tap(tester, find.text('Hotel').last);
      await tester.enterText(
        find.byKey(ValueKey('party-custom-${route.id}')),
        'North',
      );
      await _tap(tester, find.byKey(const ValueKey('party-save')));
      final saved = (await tester.runAsync(() => db.getParty(asha.id!)))!;
      expect(saved.category, 'Hotel');
      expect(saved.customFields[route.id], 'North');
      expect(find.text('Route: North'), findsOneWidget);

      await tester.pageBack();
      await _settle(tester);
      await _tap(tester, find.byKey(const ValueKey('parties-filter-category')));
      await _tap(tester, find.text('Hotel').last);
      expect(find.text('Asha'), findsOneWidget);
      expect(find.text('Ravi'), findsNothing);
    });

    testWidgets('a customer page sets an item price', (tester) async {
      final asha = (await tester.runAsync(() async {
        await db.saveItemSettings(
          (await db.getItemSettings()).copyWith(partyWisePrice: true),
        );
        await db.insertProduct(
          Product(name: 'Rice', sellingPrice: 60, quantity: 5),
        );
        return db.saveParty(Party(name: 'Asha'));
      }))!;
      await pump(tester, PartyDetailScreen(partyId: asha.id!));
      await _tap(tester, find.byKey(const ValueKey('party-item-prices')));
      await _tap(tester, find.byKey(const ValueKey('party-item-price-add')));
      await _tap(tester, find.text('Rice'));
      await tester.enterText(
        find.byKey(const ValueKey('party-item-price-value')),
        '52.5',
      );
      await _tap(tester, find.byKey(const ValueKey('party-item-price-save')));

      expect(find.text('₹52.50'), findsOneWidget);
      final prices = (await tester.runAsync(
        () => db.getPartyItemPrices(asha.id!),
      ))!;
      expect(prices.single.price, 52.5);
    });

    testWidgets('detail shows the balance and statement', (tester) async {
      final asha = await tester.runAsync(
        () => db.saveParty(
          Party(name: 'Asha', phone: '9876543210', openingBalance: 50),
        ),
      );
      await tester.runAsync(() => sell('9876543210', 150));
      await pump(tester, PartyDetailScreen(partyId: asha!.id!));

      expect(find.byKey(const ValueKey('party-detail-name')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('party-detail-balance')))
            .data,
        '₹200.00',
      );
      expect(find.text('Opening balance'), findsOneWidget);
      expect(find.text('Sale'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('party-record-payment')),
        findsOneWidget,
      );
    });
  });
}
