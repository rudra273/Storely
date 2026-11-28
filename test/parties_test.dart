import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/parties_screen.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var n = 0; n < 8; n++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db.onDatabaseChanged = null;
    db.isAdminMutationAllowed = null;
    await db.close();
    DatabaseHelper.databaseFileName = 'parties.db';
    await deleteDatabase(await DatabaseHelper.databasePath());
  });

  tearDown(() async {
    await db.close();
    await deleteDatabase(await DatabaseHelper.databasePath());
    DatabaseHelper.databaseFileName = 'storely.db';
  });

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

    test('a bill with a phone links to (or creates) its customer', () async {
      final asha = await db.saveParty(Party(name: 'Asha', phone: '9876543210'));
      await sell('+91 98765 43210', 200);
      await sell('9123456789', 50);

      final bills = await db.getAllBills();
      expect(bills.firstWhere((b) => b.totalAmount == 200).customerId, asha.id);
      final customers = await db.getParties(type: PartyType.customer);
      expect(customers.map((p) => p.phone), contains('919123456789'));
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
      'lists parties with To Collect and To Pay and filters by type',
      (tester) async {
        await tester.runAsync(() async {
          await db.saveParty(Party(name: 'Asha', openingBalance: 250));
          await db.saveParty(
            Party(type: PartyType.supplier, name: 'Mill', openingBalance: -400),
          );
        });
        await pump(tester, const PartiesScreen());

        expect(find.text('Asha'), findsOneWidget);
        expect(find.text('Mill'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('parties-to-collect')),
            matching: find.text('₹250.00'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('parties-to-pay')),
            matching: find.text('₹400.00'),
          ),
          findsOneWidget,
        );

        await _tap(
          tester,
          find.byKey(const ValueKey('parties-filter-supplier')),
        );
        expect(find.text('Asha'), findsNothing);
        expect(find.text('Mill'), findsOneWidget);
      },
    );

    testWidgets('creates a supplier with an opening balance to pay', (
      tester,
    ) async {
      await pump(tester, const PartiesScreen());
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
