import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/invoice_numbering.dart';
import 'package:storely/screens/store/bill_settings/simple_numbering.dart';

import '../support/bill_settings_harness.dart';

void main() {
  final h = BillSettingsHarness('bill-settings-numbering-test.db')..register();

  Finder key(String value) => find.byKey(ValueKey(value));
  String nextShown(WidgetTester tester) =>
      tester.widget<Text>(key('bill-numbering-next')).data!;
  String fy() => InvoiceNumbering.financialYear(DateTime.now());

  group('SimpleNumbering', () {
    test('maps prefix and yearly reset to the series pattern', () {
      expect(
        SimpleNumbering.prefixOf('INV/{FY}/{SEQ}', 'financial_year'),
        'INV',
      );
      expect(SimpleNumbering.prefixOf('{FY}/{SEQ}', 'never'), '');
      expect(SimpleNumbering.prefixOf('INV/{FY}/{SEQ}', 'daily'), isNull);
      expect(
        SimpleNumbering.prefixOf('INV-{YYYY}{MM}{DD}-{SEQ}', 'daily'),
        isNull,
      );
      expect(SimpleNumbering.template('SHOP'), 'SHOP/{FY}/{SEQ}');
      expect(SimpleNumbering.template(''), '{FY}/{SEQ}');
      expect(SimpleNumbering.isValidPrefix('A-1'), isTrue);
      expect(SimpleNumbering.isValidPrefix('A/1'), isFalse);
    });
  });

  testWidgets('simple card shows the next number and saves prefix + number', (
    tester,
  ) async {
    await h.open(tester);
    expect(nextShown(tester), 'INV/${fy()}/0001');
    expect(key('bill-numbering-pattern'), findsNothing); // under Advanced

    await h.reveal(tester, key('bill-numbering-prefix'));
    await tester.enterText(key('bill-numbering-prefix'), 'SHOP');
    await tester.enterText(key('settings-next-sequence'), '42');
    await tester.pump();
    expect(nextShown(tester), 'SHOP/${fy()}/0042');

    // GST's 16-character limit shows inline while typing.
    await tester.enterText(key('bill-numbering-prefix'), 'ABCDEFGHIJKL');
    await tester.pump();
    expect(find.textContaining('GST allows 16'), findsOneWidget);
    await tester.enterText(key('bill-numbering-prefix'), 'SHOP');
    await tester.pump();
    expect(find.textContaining('GST allows 16'), findsNothing);

    await h.tap(
      tester,
      find.descendant(
        of: key('bill-numbering-reset-yearly'),
        matching: find.byType(Switch),
      ),
    );
    await h.save(tester);
    final series = (await tester.runAsync(
      h.db.getDefaultInvoiceSeriesSettings,
    ))!;
    expect(series.formatTemplate, 'SHOP/{FY}/{SEQ}');
    expect(series.nextSequence, 42);
    expect(series.resetPeriod, 'never');
    expect(series.sequencePadding, InvoiceNumbering.defaultPadding);
    await h.close(tester);
  });

  testWidgets('Advanced keeps the pattern editor, digits and series name', (
    tester,
  ) async {
    await h.open(tester);
    await h.tap(tester, key('bill-numbering-advanced'));
    await h.settle(tester, rounds: 3);
    for (final field in [
      'bill-numbering-pattern',
      'bill-numbering-digits',
      'bill-numbering-series-name',
    ]) {
      await h.reveal(tester, key(field));
      expect(key(field), findsOneWidget);
    }
    await tester.enterText(key('bill-numbering-pattern'), 'B{YY}{MM}-{SEQ}');
    await tester.enterText(key('bill-numbering-digits'), '3');
    await tester.enterText(key('bill-numbering-series-name'), 'Counter');
    await tester.pump();

    // A custom pattern leaves the simple prefix field for Advanced.
    expect(key('bill-numbering-prefix'), findsNothing);
    expect(key('bill-numbering-use-simple'), findsOneWidget);
    final now = DateTime.now();
    final yy = now.year.toString().substring(2);
    final mm = now.month.toString().padLeft(2, '0');
    expect(nextShown(tester), 'B$yy$mm-001');

    await h.save(tester);
    final series = (await tester.runAsync(
      h.db.getDefaultInvoiceSeriesSettings,
    ))!;
    expect(series.formatTemplate, 'B{YY}{MM}-{SEQ}');
    expect(series.sequencePadding, 3);
    expect(series.name, 'Counter');
    await h.close(tester);
  });

  testWidgets('an invalid pattern blocks saving', (tester) async {
    await h.open(tester);
    await h.tap(tester, key('bill-numbering-advanced'));
    await h.settle(tester, rounds: 3);
    await h.reveal(tester, key('bill-numbering-pattern'));
    await tester.enterText(key('bill-numbering-pattern'), 'INV-{DD}');
    await tester.pump();
    await tester.tap(key('bill-settings-save'));
    await h.settle(tester, rounds: 3);
    expect(key('bill-settings-save'), findsOneWidget);
    expect(find.text('Pattern must include {SEQ}'), findsWidgets);
    final series = (await tester.runAsync(
      h.db.getDefaultInvoiceSeriesSettings,
    ))!;
    expect(series.formatTemplate, InvoiceNumbering.defaultTemplate);
    await h.close(tester);
  });
}
