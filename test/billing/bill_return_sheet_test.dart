import 'dart:io' show pid;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/bills_screen.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(initTestDatabase);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db.isAdminMutationAllowed = null;
    await resetTestDatabase('bill-return-$pid.db');
  });
  tearDown(disposeTestDatabase);

  testWidgets('a bill shows its notes and a return can be refunded by UPI', (
    tester,
  ) async {
    late String number;
    await tester.runAsync(() async {
      final id = await db.insertProduct(
        Product(name: 'Soap', sellingPrice: 40, quantity: 5),
      );
      final soap = (await db.getProductById(id))!;
      final billId = await db.insertBill(
        Bill(
          customerName: 'Asha',
          totalAmount: 80,
          itemCount: 1,
          isPaid: true,
          paidAmount: 80,
          notes: 'Deliver after 6 pm',
        ),
        [
          BillItem(
            productId: id,
            productUuid: soap.uuid,
            productName: 'Soap',
            mrp: 40,
            quantity: 2,
          ),
        ],
      );
      number = (await db.getBillById(billId))!.billNumber;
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
    await waitForWidget(tester, find.text(number));
    await tapVisible(tester, find.text(number));
    await waitForWidget(tester, find.text('Deliver after 6 pm'));

    await tester.tap(find.byWidgetPredicate((w) => w is PopupMenuButton).last);
    await settleIo(tester);
    await tester.tap(find.text('Return').last);
    final method = find.byKey(const ValueKey('return-refund-method'));
    await waitForWidget(tester, method);
    await settleIo(tester); // the sheet slides in
    await tapVisible(tester, find.widgetWithIcon(IconButton, Icons.add).last);
    await tapVisible(tester, method);
    for (final label in ['UPI', 'Card', 'Online']) {
      expect(find.text(label), findsWidgets);
    }
    await tester.tap(find.text('UPI').last);
    await settleIo(tester);
    await tapVisible(tester, find.text('Issue Credit Note'));

    await waitForWidget(tester, find.textContaining('Credit note'));
    final refunds = (await tester.runAsync(
      () async =>
          (await db.database).query('bill_payments', where: 'amount < 0'),
    ))!;
    expect(refunds.single['payment_method'], 'upi');
    expect(refunds.single['amount'], -40);

    // The message has a Share button but still closes by itself.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    await settleIo(tester);
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
