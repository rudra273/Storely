import 'dart:io' show pid;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_filters.dart';
import 'package:storely/screens/bills_screen.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  late String shop;

  setUpAll(initTestDatabase);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('bills-filters-$pid.db');
    shop = await db.currentShopId();
  });

  tearDown(disposeTestDatabase);

  void addBill(
    Batch batch,
    String number,
    DateTime date, {
    String customer = 'Match Customer',
    double total = 100,
    double paid = 100,
    String method = 'cash',
    bool cancelled = false,
    String? tenant,
  }) {
    final time = date.toIso8601String();
    batch.insert('bills', {
      'uuid': number,
      'bill_number': number,
      'shop_id': tenant ?? shop,
      'customer_name': customer,
      'total_amount': total,
      'item_count': 0,
      'is_paid': paid >= total ? 1 : 0,
      'paid_amount': paid,
      'balance_due': total - paid,
      'payment_status': paid >= total
          ? Bill.statusPaid
          : paid == 0
          ? Bill.statusUnpaid
          : Bill.statusPartial,
      'payment_method': method,
      'created_at': time,
      'updated_at': time,
      if (cancelled) ...{
        'lifecycle_status': Bill.lifecycleCancelled,
        'cancelled_at': time,
        'deleted_at': time,
      },
    });
  }

  test(
    'search, status, tender and date scopes agree with whole-day totals on later pages',
    () async {
      final sql = await db.database;
      final batch = sql.batch();
      final day = DateTime(2026, 12, 3, 10);
      const range = (start: '2026-12-03', end: '2026-12-04');
      for (var i = 0; i < 54; i++) {
        addBill(batch, 'LEGACY-$i', day);
      }
      addBill(batch, 'MIXED', day, method: 'card');
      for (final (method, amount) in [
        ('cash', 25),
        ('upi', 25),
        ('card', 50),
      ]) {
        batch.insert('bill_payments', {
          'uuid': 'mixed-$method',
          'shop_id': shop,
          'bill_uuid': 'MIXED',
          'amount': amount,
          'payment_method': method,
          'received_at': day.toIso8601String(),
          'created_at': day.toIso8601String(),
          'updated_at': day.toIso8601String(),
        });
      }
      addBill(batch, 'PARTIAL', day, paid: 40, method: 'card');
      addBill(batch, 'UNPAID', day, paid: 0);
      addBill(batch, 'CANCELLED', day, cancelled: true);
      addBill(batch, 'OTHER-CUSTOMER', day, customer: 'Other Customer');
      addBill(batch, 'YESTERDAY', DateTime(2026, 12, 2, 23, 59));
      addBill(batch, 'TOMORROW', DateTime(2026, 12, 4));
      addBill(batch, 'FOREIGN', day, tenant: 'another-shop');
      await batch.commit(noResult: true);

      Future<List<BillPageEntry>> page({
        BillPageCursor? after,
        BillStatusFilter? status,
        BillMethodFilter? method,
        bool cancelled = false,
      }) => db.getBillPage(
        shopId: shop,
        limit: 50,
        dateRange: range,
        search: 'match customer',
        status: status,
        method: method,
        cancelled: cancelled,
        after: after,
      );
      final first = await page(
        status: BillStatusFilter.paid,
        method: BillMethodFilter.cash,
      );
      final second = await page(
        status: BillStatusFilter.paid,
        method: BillMethodFilter.cash,
        after: first.last.cursor,
      );
      expect(first.length, 50);
      expect(second.length, 5);
      expect(first.first.bill.billNumber, 'MIXED');
      expect(
        [
          ...first,
          ...second,
        ].every((entry) => entry.dayTotal == (count: 55, total: 5500.0)),
        isTrue,
      );
      expect(
        (await page(method: BillMethodFilter.upi)).single.bill.billNumber,
        'MIXED',
      );
      expect(
        (await page(
          method: BillMethodFilter.card,
        )).map((entry) => entry.bill.billNumber),
        ['PARTIAL', 'MIXED'],
      );
      expect(
        (await page(
          method: BillMethodFilter.credit,
        )).map((entry) => entry.bill.billNumber),
        ['UNPAID', 'PARTIAL'],
      );
      expect(
        (await page(status: BillStatusFilter.unpaid)).single.bill.billNumber,
        'UNPAID',
      );
      expect(
        (await page(status: BillStatusFilter.partial)).single.bill.billNumber,
        'PARTIAL',
      );
      final cancelled = await page(
        cancelled: true,
        method: BillMethodFilter.cash,
      );
      expect(cancelled.single.bill.billNumber, 'CANCELLED');
      expect(cancelled.single.dayTotal, isNull);
    },
  );

  testWidgets('Bills applies and removes filters, including a custom day', (
    tester,
  ) async {
    final date = DateTime.now();
    final today = DateTime(date.year, date.month, date.day, 15, 26);
    final yesterday = DateTime(date.year, date.month, date.day - 1, 15, 26);
    await tester.runAsync(() async {
      final sql = await db.database;
      final batch = sql.batch();
      addBill(batch, 'INV-TODAY', today, customer: 'Walk-in Customer');
      addBill(batch, 'INV-CANCELLED', today, cancelled: true);
      addBill(
        batch,
        'INV-YESTERDAY',
        yesterday,
        total: 315,
        paid: 315,
        method: 'upi',
      );
      await batch.commit(noResult: true);
    });

    tester.view.physicalSize = const Size(390, 880);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const BillsScreen(),
      ),
    );
    await waitForWidget(tester, find.text('Today · 1 bill · ₹100.00'));
    expect(find.text('Walk-in Customer'), findsNothing);
    final localizations = MaterialLocalizations.of(
      tester.element(find.byType(BillsScreen)),
    );
    final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(today));
    expect(
      tester.getCenter(find.text('INV-TODAY')).dy,
      closeTo(tester.getCenter(find.text(time).first).dy, 1),
    );

    await tester.tap(find.byKey(const ValueKey('bills-filter-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Custom'));
    await tester.pumpAndSettle();
    final picker = find.byType(DateRangePickerDialog);
    await tester.tap(find.byTooltip(localizations.inputDateModeButtonLabel));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: picker,
      matching: find.byType(TextField),
    );
    final day = localizations.formatCompactDate(yesterday);
    await tester.enterText(fields.first, day);
    await tester.enterText(fields.last, day);
    await tester.tap(
      find.descendant(
        of: picker,
        matching: find.text(localizations.okButtonLabel),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Paid'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'UPI'));
    await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
    await waitForWidget(tester, find.widgetWithText(InputChip, 'UPI'));
    await waitForWidget(tester, find.text('Yesterday · 1 bill · ₹315.00'));
    await tester.pumpAndSettle();

    expect(find.text('INV-TODAY'), findsNothing);
    expect(find.byType(InputChip), findsNWidgets(3));
    tester.widget<InputChip>(find.byType(InputChip).first).onDeleted!();
    await waitForWidget(tester, find.widgetWithText(InputChip, 'UPI'));
    tester
        .widget<InputChip>(find.widgetWithText(InputChip, 'UPI'))
        .onDeleted!();
    await waitForWidget(tester, find.text('INV-TODAY'));
    expect(find.byType(InputChip), findsOneWidget);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Invoice design & number'), findsOneWidget);
    expect(find.text('Bills Help'), findsOneWidget);
  });

  testWidgets(
    'Invoices & Bills header and Unpaid/Cancelled/Filter pills work cleanly',
    (tester) async {
      final today = DateTime.now();
      await tester.runAsync(() async {
        final sql = await db.database;
        final batch = sql.batch();
        addBill(batch, 'INV-PAID', today, total: 200, paid: 200);
        addBill(batch, 'INV-UNPAID', today, total: 150, paid: 0);
        addBill(batch, 'INV-VOID', today, total: 90, cancelled: true);
        await batch.commit(noResult: true);
      });

      tester.view.physicalSize = const Size(390, 880);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const BillsScreen(),
        ),
      );
      await waitForWidget(tester, find.text('INV-PAID'));
      expect(find.text('Invoices & Bills'), findsOneWidget);
      expect(find.text('Unpaid bills summary'), findsNothing);
      expect(find.text('Due by customer'), findsNothing);
      expect(find.textContaining('Active ('), findsNothing);
      expect(find.text('INV-UNPAID'), findsOneWidget);
      expect(find.text('INV-VOID'), findsNothing);

      final pill = find.byKey(const ValueKey('bills-filter-unpaid'));
      final cancelledPill = find.byKey(
        const ValueKey('bills-filter-cancelled'),
      );
      final filterPill = find.byKey(const ValueKey('bills-filter-button'));
      final searchField = find.byKey(const ValueKey('bills-search'));
      expect(pill, findsOneWidget);
      expect(cancelledPill, findsOneWidget);
      expect(filterPill, findsOneWidget);
      expect(searchField, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.search),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.tune_rounded),
        ),
        findsNothing,
      );
      expect(tester.widget<AppFilterChip>(pill).selected, isFalse);
      expect(tester.widget<AppFilterChip>(pill).count, 1);
      expect(tester.widget<AppFilterChip>(cancelledPill).selected, isFalse);
      expect(tester.widget<AppFilterChip>(cancelledPill).count, 1);
      expect(tester.widget<AppFilterChip>(filterPill).selected, isFalse);

      // Toggle Unpaid on.
      await tester.tap(pill);
      await tester.pump();
      await waitForIo(
        tester,
        () => find.byType(AppSkeletonList).evaluate().isEmpty,
        reason: 'Expected unpaid filter reload to finish',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<AppFilterChip>(pill).selected, isTrue);
      expect(tester.widget<AppFilterChip>(cancelledPill).selected, isFalse);
      expect(tester.widget<AppFilterChip>(filterPill).selected, isFalse);
      expect(find.text('INV-UNPAID'), findsOneWidget);
      expect(find.text('INV-PAID'), findsNothing);
      expect(find.widgetWithText(InputChip, 'Unpaid Bills'), findsNothing);

      // Tapping Cancelled switches cleanly and turns Unpaid off.
      await tester.ensureVisible(cancelledPill);
      await tester.tap(cancelledPill);
      await tester.pump();
      await waitForWidget(tester, find.text('INV-VOID'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppFilterChip>(cancelledPill).selected, isTrue);
      expect(tester.widget<AppFilterChip>(pill).selected, isFalse);
      expect(tester.widget<AppFilterChip>(filterPill).selected, isFalse);
      expect(find.text('INV-UNPAID'), findsNothing);
      expect(find.text('INV-PAID'), findsNothing);

      // Tapping Unpaid from Cancelled switches back to Unpaid.
      await tester.tap(pill);
      await tester.pump();
      await waitForWidget(tester, find.text('INV-UNPAID'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppFilterChip>(pill).selected, isTrue);
      expect(tester.widget<AppFilterChip>(cancelledPill).selected, isFalse);
      expect(find.text('INV-VOID'), findsNothing);

      // Tapping Unpaid again returns to all active bills.
      await tester.tap(pill);
      await tester.pump();
      await waitForWidget(tester, find.text('INV-PAID'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppFilterChip>(pill).selected, isFalse);
      expect(tester.widget<AppFilterChip>(cancelledPill).selected, isFalse);
      expect(find.text('INV-UNPAID'), findsOneWidget);
      expect(find.text('INV-VOID'), findsNothing);
    },
  );
}
