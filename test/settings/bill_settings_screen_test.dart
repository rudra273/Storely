import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/invoice/invoice_preview.dart';
import 'package:storely/invoice/invoice_theme_colors.dart';
import 'package:storely/invoice/templates/template_registry.dart';
import 'package:storely/models/bill_settings.dart';

import '../support/bill_settings_harness.dart';

void main() {
  final h = BillSettingsHarness('bill-settings-screen-test.db')..register();

  Finder key(String value) => find.byKey(ValueKey(value));

  testWidgets('gallery selection saves invoice and thermal templates', (
    tester,
  ) async {
    final page = InvoiceTemplates.pages.firstWhere(
      (t) => t.id != BillSettings.defaultInvoiceTemplate,
      orElse: () => InvoiceTemplates.defaultPage,
    );
    final thermal = InvoiceTemplates.thermals.firstWhere(
      (t) => t.id != BillSettings.defaultThermalTemplate,
      orElse: () => InvoiceTemplates.defaultThermal,
    );
    await h.open(tester);

    expect(
      key('bill-template-${BillSettings.defaultInvoiceTemplate}'),
      findsOneWidget,
    );
    await tester.tap(key('bill-template-${page.id}'));
    await tester.pump();

    // Thermal shows the receipt styles instead of the page designs.
    await tester.tap(key('bill-paper-thermal'));
    await tester.pump();
    expect(key('bill-template-${thermal.id}'), findsOneWidget);
    await tester.tap(key('bill-paper-58mm'));
    await tester.pump();
    await tester.tap(key('bill-template-${thermal.id}'));
    await tester.pump();

    await h.save(tester);
    final saved = (await tester.runAsync(h.db.getBillSettings))!;
    expect(saved.invoiceTemplate, page.id);
    expect(saved.thermalTemplate, thermal.id);
    expect(saved.paperSize, BillSettings.paper58mm);
    await h.close(tester);
  });

  testWidgets('theme colour chip saves theme_color; Default clears it', (
    tester,
  ) async {
    final coloured = InvoiceTemplates.pages.where((t) => t.usesThemeColor);
    final plain = InvoiceTemplates.pages.where((t) => !t.usesThemeColor);
    await h.open(tester);

    expect(coloured, isNotEmpty);
    expect(plain, isNotEmpty);
    // Templates that keep their own colours hide the chips.
    await tester.tap(key('bill-template-${plain.first.id}'));
    await tester.pump();
    expect(key('bill-theme-navy'), findsNothing);
    await tester.tap(key('bill-template-${coloured.first.id}'));
    await tester.pump();
    await h.tap(tester, key('bill-theme-navy'));
    await h.save(tester);
    var saved = (await tester.runAsync(h.db.getBillSettings))!;
    expect(saved.themeColor, InvoiceThemeColors.navy.hex);
    expect(saved.invoiceTemplate, coloured.first.id);

    await h.open(tester);
    await h.tap(tester, key('bill-theme-default'));
    await h.save(tester);
    saved = (await tester.runAsync(h.db.getBillSettings))!;
    expect(saved.themeColor, isNull);
    await h.close(tester);
  });

  testWidgets('copies save and copy labels can be turned off', (tester) async {
    await h.open(tester);
    await h.tap(tester, key('bill-print-copies-3'));
    await h.tap(
      tester,
      find.descendant(
        of: key('bill-print-copy-labels'),
        matching: find.byType(Switch),
      ),
    );
    await h.save(tester);
    final saved = (await tester.runAsync(h.db.getBillSettings))!;
    expect(saved.printCopies, 3);
    expect(saved.copyLabels, isFalse);
    await h.close(tester);
  });

  testWidgets('typed text reaches the preview settings before saving', (
    tester,
  ) async {
    await h.open(tester);
    final footer = key('bill-setting-footer');
    await h.reveal(tester, footer);
    await tester.enterText(footer, 'Visit again');
    await tester.pump(const Duration(milliseconds: 400));
    final preview = tester.widget<InvoicePreview>(find.byType(InvoicePreview));
    expect(preview.settings.footerText, 'Visit again');
    await h.close(tester);
  });

  testWidgets('leaving with unsaved changes asks first', (tester) async {
    await h.open(tester);
    // Nothing changed: back leaves straight away.
    await tester.pageBack();
    await h.settle(tester);
    expect(find.text('Discard changes?'), findsNothing);
    expect(key('bill-settings-save'), findsNothing);

    await tester.tap(find.text('open'));
    await h.settle(tester);
    await h.tap(tester, key('bill-print-copies-2'));
    await tester.pageBack();
    await tester.pump();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(key('bill-settings-keep-editing'));
    await h.settle(tester, rounds: 3);
    expect(key('bill-settings-save'), findsOneWidget);

    await tester.pageBack();
    await tester.pump();
    await tester.tap(key('bill-settings-discard'));
    await h.settle(tester);
    expect(key('bill-settings-save'), findsNothing);
    final saved = (await tester.runAsync(h.db.getBillSettings))!;
    expect(saved.printCopies, 1);
    await h.close(tester);
  });
}
