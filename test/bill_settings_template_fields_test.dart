import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/bill_settings.dart';

void main() {
  test('defaults: Classic, Simple, no colour, one copy, labels on', () {
    final s = BillSettings();
    expect(s.invoiceTemplate, 'classic');
    expect(s.thermalTemplate, 'simple');
    expect(s.themeColor, isNull);
    expect(s.themeColorValue, isNull);
    expect(s.printCopies, 1);
    expect(s.copyLabels, isTrue);
    expect(BillSettings.fromMap({}).copyLabels, isTrue);
    final fromEmpty = BillSettings.fromMap({});
    expect(fromEmpty.invoiceTemplate, 'classic');
    expect(fromEmpty.thermalTemplate, 'simple');
    expect(fromEmpty.printCopies, 1);
  });

  test('toMap / fromMap round trip', () {
    final s = BillSettings(
      invoiceTemplate: 'tally',
      thermalTemplate: 'advanced',
      themeColor: '#0f766e',
      printCopies: 3,
      copyLabels: true,
    );
    final map = s.toMap();
    expect(map['invoice_template'], 'tally');
    expect(map['thermal_template'], 'advanced');
    expect(map['theme_color'], '#0F766E');
    expect(map['print_copies'], 3);
    expect(map['copy_labels'], 1);
    final back = BillSettings.fromMap(map);
    expect(back.invoiceTemplate, 'tally');
    expect(back.thermalTemplate, 'advanced');
    expect(back.themeColor, '#0F766E');
    expect(back.themeColorValue, 0x0F766E);
    expect(back.printCopies, 3);
    expect(back.copyLabels, isTrue);
  });

  test('bad values are cleaned', () {
    final s = BillSettings.fromMap({
      'invoice_template': '  Modern ',
      'thermal_template': 'drop table;',
      'theme_color': 'red',
      'print_copies': 9,
      'copy_labels': '1',
    });
    expect(s.invoiceTemplate, 'modern');
    expect(s.thermalTemplate, 'simple');
    expect(s.themeColor, isNull);
    expect(s.printCopies, 3);
    expect(s.copyLabels, isTrue);
    expect(BillSettings(printCopies: 0).printCopies, 1);
    expect(BillSettings.cleanThemeColor('#12345'), isNull);
    expect(BillSettings.cleanThemeColor('abcdef'), '#ABCDEF');
  });

  test('copyWith changes and clears the new fields', () {
    final s = BillSettings(themeColor: '#123456');
    final changed = s.copyWith(
      invoiceTemplate: 'compact',
      printCopies: 2,
      copyLabels: true,
    );
    expect(changed.invoiceTemplate, 'compact');
    expect(changed.themeColor, '#123456');
    expect(changed.printCopies, 2);
    expect(changed.copyLabels, isTrue);
    expect(s.copyWith(clearThemeColor: true).themeColor, isNull);
    expect(s.copyWith(themeColor: '#654321').themeColor, '#654321');
  });
}
