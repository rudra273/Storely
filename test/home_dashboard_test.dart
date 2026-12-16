import 'dart:io' show pid;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/home_dashboard_period.dart';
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
      final first = await read();
      expect(first.booked, 300.0);
      expect(first.previousBooked, 200.0);
      expect(first.collected, 170.0);
      expect(first.cash, 40.0);
      expect(first.upi, 50.0);
      expect(first.card, 60.0);
      expect(first.other, 20.0);
      expect(first.grossProfit, 200.0);
      // Only the recent invoice counts; it still owes 300 - 150.
      expect(first.billCount, 1);
      expect(first.unpaid, 150.0);
      expect(first.salesByHour[0], 300.0);
      expect(first.salesByHour.skip(1).every((v) => v == 0), isTrue);
      expect(first.salesByDay, {'2026-11-13': 300.0});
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
          home: HomeScreen(onNavigate: (_) {}, onAddProduct: () {}),
        ),
      );
      await ready(tester, find.text('₹300'));
      expect(find.text('1 bill'), findsOneWidget);
      expect(find.text('Not yet paid  ₹300'), findsOneWidget);
      expect(find.text('Gross profit'), findsOneWidget);
      // Latest bills: newest first, customer first, no old summary tiles.
      expect(find.text('Latest bills'), findsOneWidget);
      expect(find.text('Asha'), findsOneWidget);
      expect(find.text('Old customer'), findsOneWidget);
      expect(find.text('Customers owe you'), findsNothing);
      expect(find.text('Needs Attention'), findsNothing);

      // Header sheets: ⋮ opens "Home"; the shop name opens "Your businesses".
      await tester.tap(find.byKey(const ValueKey('home-more-menu')));
      await tester.pumpAndSettle();
      expect(find.text('Backup & sync'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      await tester.tapAt(const Offset(450, 40));
      await tester.pumpAndSettle();
      expect(find.text('Backup & sync'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('home-shop-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Your businesses'), findsOneWidget);
      expect(find.text('Add a business'), findsOneWidget);
      await tester.tapAt(const Offset(450, 40));
      await tester.pumpAndSettle();
      expect(find.text('Your businesses'), findsNothing);

      // Storely AI banner: hides on ×, Undo brings it back; Assist is a
      // preview that only says it is coming soon.
      expect(find.text('Bill by voice'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('home-assist-bar')));
      await tester.pump();
      expect(find.text('Billing by voice is coming soon.'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('home-ai-banner-dismiss')),
      );
      await tester.tap(find.byKey(const ValueKey('home-ai-banner-dismiss')));
      await tester.pump();
      expect(find.text('Bill by voice'), findsNothing);
      expect(prefs.aiBannerHidden, isTrue);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(prefs.aiBannerHidden, isFalse);
      expect(find.text('Bill by voice'), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(HomeScreen)),
      ).removeCurrentSnackBar();
      await tester.pump();

      await tester.tap(find.text('7 days'));
      await ready(tester, find.text('150%'));
      expect(find.text('vs previous 7 days'), findsOneWidget);
      final storage = await tester.runAsync(SharedPreferences.getInstance);
      expect(storage?.getString('home_dashboard_period'), 'week');
      await tester.runAsync(prefs.load);
      expect(prefs.period, HomeDashboardPeriod.week);

      await tester.tap(find.byKey(const ValueKey('home-not-yet-paid')));
      await ready(tester, find.widgetWithText(InputChip, 'Unpaid Bills'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Old customer'), findsOneWidget);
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
