import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/report_period.dart';
import 'package:storely/models/shop_job.dart';
import 'package:storely/screens/analytics_screen.dart';
import 'package:storely/screens/reports_screens.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(now.year, now.month, now.day - 1, 11);

  setUpAll(initTestDatabase);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('reports_screen.db');
  });
  tearDown(() async {
    db.isAdminMutationAllowed = null;
    await disposeTestDatabase();
  });

  Finder key(String value) => find.byKey(ValueKey(value));
  String text(WidgetTester tester, String k) =>
      tester.widget<Text>(key(k)).data!;

  /// Today: 540 paid with a cost of 400, 1,280 unpaid with no cost, 50 spent.
  /// Yesterday: 910 paid. A supplier is owed 500.
  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
    await db.saveParty(
      Party(
        name: 'Gupta Traders',
        type: PartyType.supplier,
        openingBalance: -500,
      ),
    );
    Future<void> bill(
      String name,
      double amount, {
      bool paid = true,
      double cost = 0,
      DateTime? at,
    }) => db.insertBill(
      Bill(
        customerName: name,
        totalAmount: amount,
        isPaid: paid,
        itemCount: 1,
        createdAt: at ?? today,
      ),
      [
        BillItem(
          productName: cost > 0 ? 'Rice' : 'Oil',
          sellingPriceSnapshot: amount,
          costSnapshot: cost,
        ),
      ],
    );
    await bill('Asha', 540, cost: 400);
    await bill('', 1280, paid: false);
    await bill('Asha', 910, at: yesterday);
    await db.saveExpense(Expense(date: today, amount: 50, category: 'Tea'));
  });

  Future<void> loaded(WidgetTester tester) => waitForIo(
    tester,
    () => find.text('–').evaluate().isEmpty,
    reason: 'Expected the figures to load',
  );

  Future<void> mount(
    WidgetTester tester,
    Widget screen, {
    Locale locale = const Locale('en'),
    double scale = 1,
    bool dark = false,
  }) async {
    // Tall, so the whole page is built.
    tester.view.physicalSize = Size(1080, scale > 1 ? 12000 : 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? StorelyTheme.dark() : StorelyTheme.light(),
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    );
    await settleIo(tester);
    await loaded(tester);
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  testWidgets('figures follow the chosen period', (tester) async {
    await seed(tester);
    await mount(tester, const AnalyticsScreen());
    expect(text(tester, 'reports-sales'), '₹1,820.00');
    expect(text(tester, 'reports-received'), '₹540.00');
    expect(text(tester, 'reports-due'), '₹1,280.00');
    // 1,820 against 910 yesterday.
    expect(find.textContaining('100%', findRichText: true), findsOneWidget);
    // 540 - 400 - 50; the item with no cost stays out, and the card says so.
    expect(text(tester, 'kpi-profit-value'), '₹90.00');
    expect(find.text('Leaves out items with no cost price'), findsOneWidget);
    expect(text(tester, 'kpi-money-in-value'), '₹540.00');
    expect(text(tester, 'kpi-collect-value'), '₹1,280.00');
    expect(text(tester, 'kpi-pay-value'), '₹500.00');
    expect(text(tester, 'figure-expenses-value'), '₹50.00');
    expect(text(tester, 'figure-average-value'), '₹910.00');

    await tester.tap(key('period-yesterday'));
    await settleIo(tester);
    await loaded(tester);
    expect(text(tester, 'reports-sales'), '₹910.00');
    expect(text(tester, 'reports-due'), '₹0.00');
    expect(text(tester, 'kpi-collect-value'), '₹1,280.00');
    await unmount(tester);
  });

  testWidgets('staff with Reports see profit but no supplier figures', (
    tester,
  ) async {
    await seed(tester);
    final cloud = CloudService.instance;
    final original = cloud.state.value;
    addTearDown(() {
      cloud.state.value = original;
      db.isJobAllowed = null;
    });
    cloud.state.value = const CloudState(
      config: CloudConfig.api('https://test.invalid'),
      user: CloudUser(id: 's', email: 's@test.invalid'),
      membership: CloudMembership.member,
      shopRole: 'staff',
      shopJobs: {ShopJob.reports},
    );
    db.isAdminMutationAllowed = () => false;
    db.isJobAllowed = (job) => cloud.state.value.can(job);
    await mount(tester, const AnalyticsScreen());
    expect(text(tester, 'reports-sales'), '₹1,820.00');
    expect(key('kpi-profit'), findsOneWidget);
    // Supplier bills reach a phone only with the Purchases job.
    for (final hidden in [
      'kpi-pay',
      'figure-purchases',
      'report-supplierDues',
      'report-purchases',
    ]) {
      expect(key(hidden), findsNothing, reason: hidden);
    }
    await unmount(tester);
  });

  testWidgets('a report opens on the period of the page', (tester) async {
    await seed(tester);
    await mount(tester, const AnalyticsScreen());
    await tester.tap(key('period-yesterday'));
    await settleIo(tester);
    await tester.tap(key('report-customerSales'));
    await tester.pump();
    await settleIo(tester);
    expect(find.byType(CustomerSalesScreen), findsOneWidget);
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Walk-in customer'), findsNothing);
    await tester.tap(key('period-today'));
    await settleIo(tester);
    expect(find.text('Walk-in customer'), findsOneWidget);
    expect(find.text('₹1,280.00 due'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Profit & loss opens on the period, then moves by month', (
    tester,
  ) async {
    await seed(tester);
    await mount(
      tester,
      ProfitLossScreen(period: ReportRange(ReportRangeChoice.today).period),
    );
    expect(find.text('+₹90.00'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await settleIo(tester);
    expect(find.text('+₹90.00'), findsNothing);
    await unmount(tester);
  });

  testWidgets('bill-wise profit and supplier dues', (tester) async {
    await seed(tester);
    final range = ReportRange(ReportRangeChoice.today);
    await mount(tester, BillProfitScreen(range: range));
    expect(find.text('Profit ₹140.00'), findsOneWidget);
    expect(find.text('No cost price'), findsOneWidget);
    await unmount(tester);

    await mount(tester, const SupplierDuesScreen());
    expect(find.text('Gupta Traders'), findsOneWidget);
    expect(find.text('₹500.00'), findsNWidgets(2));
    await unmount(tester);
  });

  test('the year starts on 1 April', () {
    ReportPeriod year(DateTime at) =>
        ReportRange(ReportRangeChoice.year, at).period;
    expect(year(DateTime(2027, 3, 31)).from, '2026-04-01');
    expect(year(DateTime(2027, 4, 1)).from, '2027-04-01');
  });

  final range = ReportRange(ReportRangeChoice.week);
  final screens = <String, Widget>{
    'Reports': const AnalyticsScreen(),
    'Item sales': ItemSalesScreen(range: range, showProfit: true),
    'Customer sales': CustomerSalesScreen(range: range),
    'Bill profit': BillProfitScreen(range: range),
    'Supplier dues': const SupplierDuesScreen(),
    'Day book': const DayBookScreen(),
  };
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final (locale, dark) in [
      (const Locale('hi'), true),
      (hinglishLocale, false),
    ]) {
      testWidgets('$name fits at 200% text ($locale)', (tester) async {
        await seed(tester);
        await mount(tester, screen, scale: 2, dark: dark, locale: locale);
        expect(tester.takeException(), isNull);
        await unmount(tester);
      });
    }
  }
}
