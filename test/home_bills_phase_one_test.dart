import 'dart:io' show pid;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/screens/bills_screen.dart';
import 'package:storely/screens/home_screen.dart';
import 'package:storely/theme/app_theme.dart';

void main() {
  const billCount = 5000;
  const newest = 'INV-4999';
  final db = DatabaseHelper.instance;
  late String shopId;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await db.close();
    DatabaseHelper.databaseFileName = 'home-bills-phase-one-$pid.db';
    await deleteDatabase(await DatabaseHelper.databasePath());
    shopId = await db.currentShopId();
    final sql = await db.database;
    final batch = sql.batch();
    const oldDate = '2025-01-02T09:00:00.000';
    const newerDate = '2025-01-03T09:00:00.000';
    for (var i = 0; i < billCount; i++) {
      final unpaid = i % 2 == 0;
      final cancelled = i == 77;
      final total = i == 4 ? 500.0 : 100.0;
      batch.insert('bills', {
        'uuid': 'bill-$i',
        'shop_id': shopId,
        'bill_number': i == 0 ? 'SHOP-LOCAL-local-0000' : 'INV-$i',
        'customer_name': i == 0
            ? 'Old Customer%_ [Élodie]*'
            : 'Recent Customer',
        'total_amount': total,
        'item_count': i == billCount - 1 ? 1 : 0,
        'is_paid': unpaid ? 0 : 1,
        'paid_amount': unpaid ? 0 : total,
        'balance_due': unpaid ? total : 0,
        'payment_status': unpaid ? Bill.statusUnpaid : Bill.statusPaid,
        'created_at': i == 0 ? oldDate : newerDate,
        'updated_at': newerDate,
        if (cancelled) ...{
          'deleted_at': newerDate,
          'cancelled_at': newerDate,
          'lifecycle_status': Bill.lifecycleCancelled,
          'cancel_reason': 'Duplicate order',
        },
      });
    }
    for (final (id, qty, tracked, reorder, deleted) in [
      ('low', 1.0, true, null, false),
      ('custom', 10.0, true, 12.0, false),
      ('untracked', 0.0, false, null, false),
      ('deleted', 1.0, true, null, true),
    ]) {
      batch.insert('products', {
        'uuid': id,
        'shop_id': shopId,
        'name': id,
        'quantity_cache': qty,
        'track_stock': tracked ? 1 : 0,
        'reorder_level': reorder,
        'created_at': newerDate,
        'updated_at': newerDate,
        if (deleted) 'deleted_at': newerDate,
      });
    }
    batch.insert('bill_items', {
      'bill_id': billCount,
      'bill_uuid': 'bill-4999',
      'uuid': 'line-4999',
      'shop_id': shopId,
      'product_name': 'Seeded item',
      'quantity': 1,
      'selling_price_snapshot': 100,
      'subtotal': 100,
      'created_at': newerDate,
      'updated_at': newerDate,
    });
    batch.insert('bill_payments', {
      'uuid': 'payment-4999',
      'bill_uuid': 'bill-4999',
      'shop_id': shopId,
      'amount': 100,
      'payment_method': 'upi',
      'payment_reference': 'UPI-4999',
      'received_at': newerDate,
      'created_at': newerDate,
      'updated_at': newerDate,
    });
    await batch.commit(noResult: true);
  });

  tearDown(() async {
    await db.close();
    await deleteDatabase(await DatabaseHelper.databasePath());
    DatabaseHelper.databaseFileName = 'storely.db';
  });

  test(
    'Home returns bounded low-stock and unpaid lists with saved sort order',
    () async {
      expect(await db.getProductCount(shopId: shopId), 3);
      final low = await db.getLowStockProducts(
        shopId: shopId,
        threshold: 5,
        limit: 1,
      );
      expect(low.map((product) => product.name), ['low']);
      final allLow = await db.getLowStockProducts(
        shopId: shopId,
        threshold: 5,
        limit: 3,
      );
      expect(allLow.map((product) => product.name), ['low', 'custom']);

      final recent = await db.getUnpaidBills(shopId: shopId, limit: 3);
      expect(recent.map((bill) => bill.billNumber), [
        'INV-4998',
        'INV-4996',
        'INV-4994',
      ]);
      final old = await db.getUnpaidBills(
        shopId: shopId,
        limit: 2,
        oldestFirst: true,
      );
      expect(old.map((bill) => bill.billNumber), [
        'SHOP-LOCAL-local-0000',
        'INV-2',
      ]);
      final highest = await db.getUnpaidBills(
        shopId: shopId,
        limit: 1,
        highestBalanceFirst: true,
      );
      expect(highest.single.billNumber, 'INV-4');
    },
  );

  test(
    'Bills pages carry headers and search the entire active or cancelled tab',
    () async {
      final first = await db.getBillPage(shopId: shopId, limit: 50);
      expect(first.length, 50);
      expect(first.first.bill.billNumber, newest);
      expect(first.first.bill.items, isEmpty);
      expect(first.first.waitingToSync, isTrue);
      final next = await db.getBillPage(
        shopId: shopId,
        limit: 50,
        after: first.last.cursor,
      );
      expect(next.first.bill.billNumber, 'INV-4949');
      expect(
        first.map((entry) => entry.bill.id),
        isNot(contains(next.first.bill.id)),
      );
      for (final search in [
        'inv-0000',
        'customer%_',
        '[élodie]*',
        '02 Jan 2025',
        '2025-01-02',
      ]) {
        final old = await db.getBillPage(
          shopId: shopId,
          limit: 50,
          search: search,
        );
        expect(old.single.bill.billNumber, 'SHOP-LOCAL-local-0000');
      }
      final cancelled = await db.getBillPage(
        shopId: shopId,
        limit: 50,
        cancelled: true,
        search: 'duplicate order',
      );
      expect(cancelled.single.bill.billNumber, 'INV-77');
      final summary = await db.getBillListSummary(shopId);
      expect(summary, (
        active: billCount - 1,
        cancelled: 1,
        unpaid: billCount ~/ 2,
        balance: 250400.0,
      ));
      final customers = await db.getUnpaidCustomerTotals(
        shopId: shopId,
        limit: 1,
        offset: 0,
      );
      expect(customers.single, (
        customer: 'Recent Customer',
        balance: 250300.0,
      ));
      final details = await db.getActiveBillDetails(first.first.bill);
      expect(details?.bill.items.single.productName, 'Seeded item');
      expect(details?.payments.single.paymentReference, 'UPI-4999');
    },
  );

  Future<void> waitFor(WidgetTester tester, Finder target) async {
    for (var i = 0; i < 150 && target.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(target, findsWidgets);
  }

  testWidgets(
    'Bills loads lazily on scroll, opens details and finds an old invoice',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const BillsScreen(),
        ),
      );
      await waitFor(tester, find.text(newest));
      expect(find.text('INV-4949', skipOffstage: false), findsNothing);

      await tester.tap(find.text(newest));
      await waitFor(tester, find.text('Seeded item'));
      await tester.pumpAndSettle();
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Print'), findsOneWidget);
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel bill'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Cancel bill')).dy,
        greaterThan(tester.getTopLeft(find.text('History')).dy),
      );
      await tester.tap(find.text('Edit'));
      await waitFor(tester, find.text('Edit buyer details'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Updated Customer');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await waitFor(tester, find.text('Buyer details updated'));
      await tester.pumpAndSettle();
      final updatedHeader = find.descendant(
        of: find.byType(AppCard),
        matching: find.text('Updated Customer'),
      );
      await waitFor(tester, updatedHeader);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Leaving a changed bill reloads the whole list (`_openBillDetail` ->
      // `_loadBills`). Until that real DB read finishes the list is a skeleton,
      // and finishing later jumps the list back to the top. Wait it out before
      // scrolling, or the drags below scroll nothing.
      final reloading = find.byType(AppSkeletonList);
      expect(reloading, findsOneWidget);
      for (var i = 0; i < 150 && reloading.evaluate().isNotEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(reloading, findsNothing);
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.text(newest), findsOneWidget);

      final list = find.byType(CustomScrollView);
      final nextPageRow = find.textContaining(RegExp(r'^INV-49[0-4]\d$'));
      // A drag near the end starts `_loadMore`, which shows an indeterminate
      // CircularProgressIndicator until the real (sqflite ffi) query returns.
      // That query only completes inside `runAsync`, so `pumpAndSettle` would
      // spin on the never-ending animation. Pump real time until it is gone.
      // The spinner often sits just below the viewport (in the cache extent),
      // still animating, so the finder must include offstage widgets.
      final loadingMore = find.byType(
        CircularProgressIndicator,
        skipOffstage: false,
      );
      for (var i = 0; i < 25 && nextPageRow.evaluate().isEmpty; i++) {
        await tester.drag(list, const Offset(0, -440));
        await tester.pump();
        for (var n = 0; n < 150 && loadingMore.evaluate().isNotEmpty; n++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(loadingMore, findsNothing);
        await tester.pumpAndSettle();
      }
      expect(nextPageRow, findsWidgets);

      await tester.tap(find.byIcon(Icons.search));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'Old Customer%_');
      await waitFor(tester, find.text('INV-0000'));
      expect(find.text(newest), findsNothing);
    },
  );

  testWidgets('Home shows Retry after a failed read and recovers', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final sql = await db.database;
      await sql.update(
        'bills',
        {'created_at': 'invalid'},
        where: 'uuid = ?',
        whereArgs: ['bill-4998'],
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomeScreen(onNavigate: (_) {}, onAddProduct: () {}),
      ),
    );
    await waitFor(tester, find.text('Could not load Home'));
    await tester.runAsync(() async {
      final sql = await db.database;
      await sql.update(
        'bills',
        {'created_at': '2025-01-03T09:00:00.000'},
        where: 'uuid = ?',
        whereArgs: ['bill-4998'],
      );
    });
    await tester.tap(find.text('Retry'));
    await waitFor(tester, find.text('Booked'));
    expect(find.text('Could not load Home'), findsNothing);
  });
}
