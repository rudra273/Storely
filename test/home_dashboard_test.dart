import 'dart:io' show pid;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/home_dashboard_period.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/home_screen.dart';
import 'package:storely/services/home_section_prefs.dart';
import 'package:storely/theme/app_theme.dart';

void main() {
  final db = DatabaseHelper.instance;
  final prefs = HomeSectionPrefs.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await prefs.load();
    await db.close();
    DatabaseHelper.databaseFileName = 'home-dashboard-$pid.db';
    await deleteDatabase(await DatabaseHelper.databasePath());
  });

  tearDown(() async {
    await db.close();
    await deleteDatabase(await DatabaseHelper.databasePath());
    DatabaseHelper.databaseFileName = 'storely.db';
    SharedPreferences.setMockInitialValues({});
    await prefs.load();
  });

  Future<int> invoice(
    String customer,
    DateTime date, {
    required double total,
    double cost = 100,
    String shopId = '',
  }) => db.insertBill(
    Bill(
      customerName: customer,
      shopId: shopId,
      createdAt: date,
      totalAmount: total,
      isPaid: false,
      itemCount: 1,
    ),
    [
      BillItem(
        productName: 'Sample item',
        sellingPriceSnapshot: total,
        costSnapshot: cost,
      ),
    ],
  );

  test(
    'dashboard periods use local calendar boundaries and comparable days',
    () {
      final date = DateTime(2028, 3, 31, 14);
      final today = HomeDashboardPeriod.today.ranges(date);
      expect(today.current, (start: '2028-03-31', end: '2028-04-01'));
      expect(today.previous, (start: '2028-03-30', end: '2028-03-31'));
      final week = HomeDashboardPeriod.week.ranges(DateTime(2026, 12, 3));
      expect(week.current, (start: '2026-11-27', end: '2026-12-04'));
      expect(week.previous, (start: '2026-11-20', end: '2026-11-27'));
      final month = HomeDashboardPeriod.month.ranges(date);
      expect(month.current, (start: '2028-03-01', end: '2028-04-01'));
      expect(month.previous, (start: '2028-02-01', end: '2028-03-01'));
      expect(HomeDashboardPeriod.month.ranges(DateTime(2026, 1, 3)).previous, (
        start: '2025-12-01',
        end: '2025-12-04',
      ));
    },
  );

  test(
    'Home aggregates invoice dates, payment dates and complete costs independently',
    () async {
      final date = DateTime(2026, 11, 13);
      final shopId = await db.currentShopId();
      final recent = await invoice('Recent', date, total: 300);
      final prior = await invoice('Prior', DateTime(2026, 11, 12), total: 200);
      final cancelled = await invoice('Cancelled', date, total: 900);
      await db.cancelBill(cancelled, reason: 'Test invoice');
      await invoice('Future', DateTime(2026, 11, 14), total: 800);
      await invoice('Foreign', date, total: 400, shopId: 'foreign-shop');

      for (final (id, method, amount) in [
        (recent, 'cash', 40.0),
        (recent, 'upi', 50.0),
        (recent, 'card', 60.0),
        (prior, 'bank', 20.0),
      ]) {
        await db.recordBillPayment(
          id,
          amount: amount,
          paymentMethod: method,
          receivedAt: date,
        );
      }

      final dates = HomeDashboardPeriod.today.ranges(date);
      Future<HomeFinancials> read({bool includeProfit = true}) =>
          db.getHomeFinancials(
            shopId: shopId,
            current: dates.current,
            previous: dates.previous,
            includeProfit: includeProfit,
          );
      expect(await read(), (
        booked: 300.0,
        previousBooked: 200.0,
        collected: 170.0,
        cash: 40.0,
        upi: 50.0,
        card: 60.0,
        other: 20.0,
        grossProfit: 200.0,
      ));
      expect((await read(includeProfit: false)).grossProfit, isNull);
      await invoice('Unknown cost', date, total: 90, cost: 0);
      final revised = await read();
      expect(revised.booked, 390);
      expect(revised.grossProfit, isNull);
    },
  );

  Future<void> ready(WidgetTester tester, Finder target) async {
    for (var i = 0; i < 150 && target.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(target, findsWidgets);
  }

  testWidgets(
    'Home persists the period and opens the relevant lists and share chooser',
    (tester) async {
      final today = DateTime.now();
      await tester.runAsync(() async {
        await invoice('Asha', today, total: 300);
        await invoice(
          'Old customer',
          DateTime(today.year, today.month, today.day - 9),
          total: 120,
        );
        await db.insertProduct(
          Product(name: 'Low item', quantity: 1, sellingPrice: 20),
        );
        await db.insertProduct(
          Product(name: 'Stocked item', quantity: 20, sellingPrice: 30),
        );
      });
      tester.view.physicalSize = const Size(900, 1550);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HomeScreen(
            onNavigate: (_) {},
            onScan: () {},
            onAddProduct: () {},
          ),
        ),
      );
      await ready(tester, find.text('+₹300.00 vs yesterday'));
      expect(find.text('₹420.00'), findsOneWidget);
      expect(find.text('Gross profit'), findsOneWidget);

      await tester.tap(find.text('7 days'));
      await ready(tester, find.text('+₹180.00 vs previous 7 days'));
      final storage = await tester.runAsync(SharedPreferences.getInstance);
      expect(storage?.getString('home_dashboard_period'), 'week');
      await tester.runAsync(prefs.load);
      expect(prefs.period, HomeDashboardPeriod.week);
      expect(find.text('₹420.00'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home-outstanding')));
      await ready(tester, find.widgetWithText(InputChip, 'Unpaid Bills'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Old customer'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home-running-low')));
      await ready(tester, find.text('Low item'));
      await tester.pumpAndSettle();
      expect(find.text('Needs Attention'), findsOneWidget);
      expect(find.text('Stocked item'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      final customer = find.text('Asha');
      await ready(tester, customer);
      await tester.ensureVisible(customer);
      await tester.tap(customer);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share bill'));
      await ready(tester, find.byKey(const ValueKey('bill-share-print')));
      expect(find.text('A4'), findsOneWidget);
      expect(find.text('A5'), findsOneWidget);
      expect(find.text('80 mm'), findsOneWidget);
      expect(find.text('58 mm'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    },
  );
}
