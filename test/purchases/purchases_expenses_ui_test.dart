import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/party.dart';
import 'package:storely/screens/expenses_screen.dart';
import 'package:storely/screens/parties_screen.dart';
import 'package:storely/screens/purchase_history_screen.dart';
import 'package:storely/screens/supplier_payments_screen.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  Finder key(String value) => find.byKey(ValueKey(value));

  setUpAll(() async {
    initTestDatabase();
    // The test font is much wider than the phone's.
    final flutter = Platform.resolvedExecutable.split('/bin/cache/').first;
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final bytes = File(
        '$flutter/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf',
      ).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });
  setUp(() => resetTestDatabase('purchases_expenses_ui.db'));
  tearDown(disposeTestDatabase);

  Future<void> mount(
    WidgetTester tester,
    Widget screen, {
    Locale locale = const Locale('en'),
    double text = 1,
    bool dark = false,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? StorelyTheme.dark() : StorelyTheme.light(),
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: screen,
      ),
    );
    await settleIo(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  Future<void> spend(WidgetTester tester) => tester.runAsync(() async {
    for (final (amount, category) in [
      (8000.0, 'Rent'),
      (6000.0, 'Salary'),
      (2450.5, 'Electricity'),
      (120.0, 'Tea & snacks'),
      (80.0, 'Tea & snacks'),
    ]) {
      await db.saveExpense(
        Expense(date: DateTime.now(), amount: amount, category: category),
      );
    }
  });

  String day(int add) {
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day + add,
    ).toIso8601String().substring(0, 10);
  }

  Future<void> bill(
    Party supplier, {
    required String uuid,
    required String owed,
    String? due,
  }) async => db.importPurchaseDocument({
    'uuid': uuid,
    'purchase_date': day(0),
    'supplier_uuid': supplier.uuid,
    'supplier_name': supplier.name,
    'invoice_number': uuid,
    'created_at': '${day(0)}T09:00:00.000Z',
    'updated_at': '${day(0)}T09:00:00.000Z',
    'subtotal': '1000.00',
    'total': '1000.00',
    'balance_due': owed,
    'paid_amount': '0.00',
    'payment_status': owed == '1000.00' ? 'unpaid' : 'partial',
    'due_date': due,
    'items': [
      {
        'uuid': 'i-$uuid',
        'movement_uuid': 'm-$uuid',
        'product_uuid': 'p-$uuid',
        'product_name': 'Rice',
        'quantity': '10',
        'unit_name': 'kg',
        'unit_cost': '100',
        'amount': '1000.00',
      },
    ],
    'payments': <Object>[],
    'returns': <Object>[],
  }, shopId: await db.currentShopId());

  /// Gupta is late, Maa Tarini is due later, and Patra has only an old balance.
  Future<void> owe(WidgetTester tester) => tester.runAsync(() async {
    for (final (name, opening) in [
      ('Gupta Traders', 0.0),
      ('Maa Tarini Mills', 0.0),
      ('Patra Foods', -50.0),
    ]) {
      await db.saveParty(
        Party(name: name, type: PartyType.supplier, openingBalance: opening),
      );
    }
    final parties = {
      for (final p in await db.getParties(type: PartyType.supplier)) p.name: p,
    };
    await bill(
      parties['Gupta Traders']!,
      uuid: 'B-218',
      owed: '1000.00',
      due: day(-4),
    );
    await bill(
      parties['Maa Tarini Mills']!,
      uuid: 'B-77',
      owed: '300.00',
      due: day(6),
    );
    await db.queueSupplierPayment(
      parties['Gupta Traders']!.uuid,
      '400',
      'cash',
      day(0),
    );
  });

  testWidgets('A category tile adds up its expenses and lists only them', (
    tester,
  ) async {
    await spend(tester);
    await mount(tester, const ExpensesScreen());
    expect(find.text('₹16,650.50'), findsOneWidget);
    // The tile, and the row in the list below the fold.
    final rents = find.text('Rent', skipOffstage: false);
    final tea = key('expense-tile-Tea & snacks');
    expect(find.descendant(of: tea, matching: find.text('₹200')), findsOne);
    expect(rents, findsNWidgets(2));
    await tester.tap(tea);
    await tester.pumpAndSettle();
    expect(rents, findsOneWidget);
    expect(find.text('₹120'), findsOneWidget);
    expect(find.text('₹80'), findsOneWidget);
    await tester.tap(find.text('Show all'));
    await tester.pumpAndSettle();
    expect(rents, findsNWidgets(2));
    await close(tester);
  });

  testWidgets('An expense is added with a note, then deleted from its sheet', (
    tester,
  ) async {
    await mount(tester, const ExpensesScreen());
    await tester.tap(key('add-expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save expense'));
    await tester.pump();
    expect(find.text('Enter an amount'), findsOneWidget);
    await tester.enterText(key('expense-amount'), '1500');
    await tester.tap(key('expense-category-Transport'));
    await tester.tap(find.text('UPI'));
    await tester.tap(key('expense-add-note'));
    await tester.pumpAndSettle();
    await tester.enterText(key('expense-note'), 'Mandi trip');
    await tester.ensureVisible(find.text('Save expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save expense'));
    await settleIo(tester);
    await tester.pumpAndSettle();
    expect(find.text('Today · UPI · Mandi trip'), findsOneWidget);
    // Nothing on the row deletes it.
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);

    await tester.tap(find.text('Today · UPI · Mandi trip'));
    await tester.pumpAndSettle();
    expect(key('expense-note'), findsOneWidget);
    await tester.tap(key('delete-expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settleIo(tester);
    await tester.pumpAndSettle();
    expect(find.text('No expenses this month'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Suppliers to pay leave out payments still waiting to sync', (
    tester,
  ) async {
    await owe(tester);
    await mount(
      tester,
      const PurchaseHistoryScreen(isCloudLinkedOverride: true),
    );
    // 600 after the queued 400, then 300 and the opening 50.
    expect(tester.widget<Text>(key('suppliers-to-pay')).data, '₹950.00');
    expect(find.text('₹600.00'), findsOneWidget);
    expect(find.text('4 days late'), findsOneWidget);
    expect(find.text('No due date'), findsOneWidget);
    expect(find.text('Pay'), findsNWidgets(2));
    await tester.tap(find.text('Pay').first);
    await tester.pump();
    await settleIo(tester);
    expect(find.byType(SupplierPaymentsScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('A supplier with only an old balance opens their own page', (
    tester,
  ) async {
    await owe(tester);
    await mount(tester, const PurchaseHistoryScreen());
    await tester.ensureVisible(find.text('View'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View'));
    await tester.pump();
    await settleIo(tester);
    expect(find.byType(PartyDetailScreen), findsOneWidget);
    await close(tester);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('Both screens fit at 200% text in $locale', (tester) async {
      await spend(tester);
      await owe(tester);
      for (final screen in const [ExpensesScreen(), PurchaseHistoryScreen()]) {
        await mount(tester, screen, locale: locale, text: 2, dark: true);
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await close(tester);
      }
      await mount(tester, const ExpensesScreen(), locale: locale, text: 2);
      await tester.tap(key('add-expense'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }
}
