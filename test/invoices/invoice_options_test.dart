import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/invoice_options.dart';
import 'package:storely/screens/billing/invoice_options_sheet.dart';
import 'package:storely/screens/scan_screen.dart';
import 'package:storely/utils/test_keys.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  final saved = BillSettings(footerText: 'Saved footer');
  Finder key(String value) => find.byKey(ValueKey(value));

  setUpAll(initTestDatabase);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('invoice-options-test.db');
    await db.saveBillSettings(saved);
  });
  tearDown(disposeTestDatabase);

  test('options apply on top of the saved settings only', () {
    final options = InvoiceOptions.from(
      saved,
    ).copyWith(paperSize: BillSettings.paperA5, copies: 2);
    final applied = options.applyTo(saved);
    expect(applied.paperSize, BillSettings.paperA5);
    expect(applied.printCopies, 2);
    expect(applied.footerText, 'Saved footer');
    expect(saved.paperSize, BillSettings.paperA4);
    expect(saved.printCopies, 1);
    expect(options.copyWith(copies: 9).copies, BillSettings.maxPrintCopies);
  });

  testWidgets('sheet returns one-off options; Use saved returns none', (
    tester,
  ) async {
    InvoiceOptionsResult? result;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                result = await showInvoiceOptionsSheet(context, saved: saved),
            child: const Text('options'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('options'));
    await tester.pumpAndSettle();
    await tester.tap(key('invoice-options-paper-${BillSettings.paperA5}'));
    await tester.tap(key('invoice-options-copies-2'));
    await tester.pump();
    await tester.tap(key('invoice-options-apply'));
    await tester.pumpAndSettle();
    expect(result!.options!.paperSize, BillSettings.paperA5);
    expect(result!.options!.copies, 2);

    await tester.tap(find.text('options'));
    await tester.pumpAndSettle();
    await tester.tap(key('invoice-options-use-saved'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.options, isNull);
  });

  testWidgets('checkout Invoice options override leaves saved settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ScanScreen(
          initialMode: BillingEntryMode.manual,
          duplicateFromBill: Bill(
            uuid: 'original',
            totalAmount: 100,
            itemCount: 1,
            paidAmount: 100,
            items: [
              BillItem(
                productName: 'Item',
                quantity: 1,
                sellingPriceSnapshot: 100,
              ),
            ],
          ),
        ),
      ),
    );
    await settleIo(tester);
    await tester.tap(find.bySemanticsIdentifier(TestKeys.scanBillBtn));
    await settleIo(tester);

    final button = key('checkout-invoice-options');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settleIo(tester);
    await tester.tap(key('invoice-options-paper-${BillSettings.paperA5}'));
    await tester.tap(key('invoice-options-copies-3'));
    await tester.pump();
    await tester.tap(key('invoice-options-apply'));
    await settleIo(tester);

    expect(
      find.descendant(of: button, matching: find.textContaining('A5')),
      findsOneWidget,
    );
    expect(find.textContaining('3 copies'), findsOneWidget);
    final stored = (await tester.runAsync(db.getBillSettings))!;
    expect(stored.paperSize, BillSettings.paperA4);
    expect(stored.printCopies, 1);
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  });
}
