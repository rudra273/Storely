import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/shop_job.dart';
import 'package:storely/screens/analytics_screen.dart';
import 'package:storely/screens/bills_screen.dart';
import 'package:storely/screens/expenses_screen.dart';
import 'package:storely/screens/home_screen.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/screens/purchase_history_screen.dart';
import 'package:storely/screens/reports_screens.dart';
import 'package:storely/screens/scan_screen.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  final cloud = CloudService.instance;

  CloudState staff([Set<ShopJob>? jobs]) => CloudState(
    config: const CloudConfig.api('https://test.invalid'),
    user: const CloudUser(id: 's', email: 's@test.invalid'),
    membership: CloudMembership.member,
    shopRole: 'staff',
    shopJobs: jobs,
  );

  group('jobs of a role', () {
    test('unknown names are skipped, a missing list is not an empty one', () {
      expect(ShopJob.parse(['billing', 'payroll', 3]), {ShopJob.billing});
      expect(ShopJob.parse(const []), isEmpty);
      expect(ShopJob.parse(null), isNull);
    });

    test('an older server means billing; managers have every job', () {
      expect(staff().jobs, {ShopJob.billing});
      expect(staff(const {}).jobs, isEmpty);
      expect(staff(const {}).copyWith(shopRole: 'admin').jobs, ShopJob.all);
      expect(const CloudState().jobs, ShopJob.all);
      expect(staff({ShopJob.reports}).seesCost, isTrue);
      expect(staff({ShopJob.items}).seesCost, isFalse);
    });

    test('jobs do not outlive the role they came with', () {
      final admin = staff({ShopJob.items}).copyWith(shopRole: 'admin');
      expect(admin.shopJobs, isNull);
      expect(admin.copyWith(shopRole: 'staff').jobs, {ShopJob.billing});
      expect(
        staff({ShopJob.items}).copyWith(clearShopRole: true).shopJobs,
        isNull,
      );
      expect(staff({ShopJob.items}).copyWith(message: 'x').jobs, {
        ShopJob.items,
      });
    });
  });

  group('on the phone', () {
    late CloudState original;
    setUpAll(initTestDatabase);
    setUp(() async {
      original = cloud.state.value;
      SharedPreferences.setMockInitialValues({});
      await resetTestDatabase('shop-jobs-test.db');
      await db.saveShopName('Sharma General Store');
      await db.insertProduct(
        Product(
          name: 'Rice',
          sellingPrice: 118,
          purchasePrice: 100,
          quantity: 10,
        ),
      );
    });
    tearDown(() async {
      cloud.state.value = original;
      db.isJobAllowed = null;
      db.assertAdminMutation = null;
      db.isAdminMutationAllowed = null;
      await disposeTestDatabase();
    });

    /// Signs in as staff with [jobs], guarding writes as the app does.
    void work(Set<ShopJob> jobs) {
      cloud.state.value = staff(jobs);
      db.isJobAllowed = (job) => cloud.state.value.can(job);
      db.isAdminMutationAllowed = () => cloud.state.value.isAdmin;
      db.assertAdminMutation = () async {
        if (!cloud.state.value.isAdmin) throw StateError('admins only');
      };
    }

    Future<Product> rice() async => (await db.getAllProducts()).first;

    Future<int> sell() async {
      final item = await db.buildBillItemForProduct(await rice());
      return db.insertBill(
        Bill(
          customerName: 'Walk-in',
          subtotalAmount: item.subtotal,
          totalAmount: item.subtotal,
          itemCount: 1,
          isPaid: true,
        ),
        [item],
      );
    }

    test('each write needs its own job', () async {
      final bill = await sell();
      final writes = <ShopJob, List<Future<Object?> Function()>>{
        ShopJob.billing: [sell],
        ShopJob.items: [
          () async => db.updateProduct((await rice()).copyWith(name: 'Rice 1')),
          () => db.addGodown('Back room'),
        ],
        ShopJob.purchases: [
          () => db.addSupplier('Mehta Traders'),
          () => db.supplierDues(),
          () => db.getPurchaseDocuments(),
        ],
        ShopJob.returns: [() => db.updateBillPaidStatus(bill, false)],
        ShopJob.expenses: [
          () => db.saveExpense(
            Expense(category: 'tea', amount: 20, date: DateTime(2026, 12, 2)),
          ),
        ],
      };
      for (final MapEntry(key: job, value: actions) in writes.entries) {
        for (final (i, action) in actions.indexed) {
          work({...ShopJob.all}..remove(job));
          await expectLater(action(), throwsStateError, reason: '$job $i');
          work({job});
          await action();
        }
      }
    });

    test('customers and settings stay with the owner and admins', () async {
      work(ShopJob.all);
      await expectLater(db.saveParty(Party(name: 'Asha')), throwsStateError);
      await expectLater(db.saveShopName('Mine'), throwsStateError);
      await db.saveParty(Party(name: 'Mehta', type: PartyType.supplier));
    });

    test(
      'an item list from staff without cost leaves the cost alone',
      () async {
        work({ShopJob.items});
        await db.mergeProducts([
          Product(
            name: 'Rice',
            sellingPrice: 120,
            purchasePrice: 5,
            quantity: 5,
          ),
        ]);
        expect((await rice()).sellingPrice, 120);
        expect((await rice()).purchasePrice, 100);
      },
    );

    Future<void> show(WidgetTester tester, Widget page) async {
      tester.view.physicalSize = const Size(390, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: page,
        ),
      );
      await settleIo(tester);
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await settleIo(tester);
    }

    testWidgets('a page without the job says to ask the owner', (tester) async {
      work(const {});
      for (final page in const <Widget>[
        ScanScreen(),
        AnalyticsScreen(),
        ExpensesScreen(),
        DayBookScreen(),
      ]) {
        await show(tester, page);
        expect(
          find.byKey(const ValueKey('ask-owner')),
          findsOneWidget,
          reason: '$page',
        );
        expect(tester.takeException(), isNull);
        await close(tester);
      }
      await show(tester, const BillsScreen());
      expect(find.byIcon(Icons.receipt_long_rounded), findsNothing);
      await close(tester);
      await show(tester, const PurchaseHistoryScreen());
      expect(find.byType(FloatingActionButton), findsNothing);
      await close(tester);
    });

    Finder id(String value) => find.bySemanticsIdentifier(value);

    testWidgets('Home shows the tiles of the jobs only', (tester) async {
      final handle = tester.ensureSemantics();
      Widget home() => HomeScreen(
        onNavigate: (_) {},
        onAddProduct: () {},
        onCreateBill: () {},
        onVoiceBill: () {},
      );
      work(ShopJob.usual);
      await show(tester, home());
      for (final tile in ['purchase', 'expenses', 'day_book', 'reports']) {
        expect(id('btn_quick_$tile'), findsNothing, reason: tile);
      }
      expect(id('btn_quick_invoices'), findsOneWidget);
      await close(tester);
      work({ShopJob.purchases, ShopJob.expenses});
      await show(tester, home());
      expect(id('btn_quick_purchase'), findsOneWidget);
      expect(id('btn_quick_expenses'), findsOneWidget);
      expect(id('btn_quick_reports'), findsNothing);
      await close(tester);
      handle.dispose();
    });

    testWidgets('the item form hides the cost from staff who may not see it', (
      tester,
    ) async {
      final product = (await tester.runAsync(rice))!;
      Widget form() => ItemFormScreen(
        product: product,
        units: const [],
        categories: const [],
        scanBarcode: (_) async => null,
      );
      work({ShopJob.items});
      await show(tester, form());
      expect(find.byKey(const ValueKey('quick-add-price')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-purchase-price')), findsNothing);
      await close(tester);
      work({ShopJob.items, ShopJob.purchases});
      await show(tester, form());
      expect(find.byKey(const ValueKey('item-purchase-price')), findsOneWidget);
      await close(tester);
    });
  });
}
