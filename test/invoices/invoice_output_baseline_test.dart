// Proves the Classic page invoice (A4/A5), the Simple thermal receipt PDF
// (80/58 mm) and the ESC/POS text receipt print exactly what they printed
// before the invoice-template refactor.
//
// The baseline in test/fixtures/invoice_output_baseline.json was recorded
// from the pre-refactor generator. Regenerate it only for an intended
// output change:
//   STORELY_WRITE_INVOICE_BASELINE=1 flutter test test/invoices/invoice_output_baseline_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/services/thermal/receipt_builder.dart';
import 'package:storely/utils/bill_pdf_generator.dart';

import '../support/invoice_baseline_samples.dart';
import '../support/pdf_fingerprint.dart';

const _fixture = 'test/fixtures/invoice_output_baseline.json';
const _papers = ['a4', 'a5', '80mm', '58mm'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('invoice output matches the recorded baseline', () async {
    final profile = await CapabilityProfile.load();
    final actual = <String, String>{};
    for (final c in invoiceBaselineCases()) {
      for (final paper in _papers) {
        final bytes = await BillPdfGenerator.generate(
          bill: c.bill,
          shop: c.shop,
          // Newer than the baseline; see storely_mark_test.dart.
          settings: c.settings.copyWith(showStorelyMark: false),
          paperSizeOverride: paper,
        );
        actual['${c.name}/$paper'] = pdfFingerprint(bytes);
      }
      for (final paper in ReceiptPaper.values) {
        final bytes = ReceiptBuilder.build(
          bill: c.bill,
          shop: c.shop,
          // Newer than the baseline; see storely_mark_test.dart.
          settings: c.settings.copyWith(showStorelyMark: false),
          paper: paper,
          profile: profile,
        );
        actual['${c.name}/escpos_${paper.name}'] = bytesFingerprint(bytes);
      }
    }

    final file = File(_fixture);
    if (Platform.environment['STORELY_WRITE_INVOICE_BASELINE'] == '1') {
      file.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(actual)}\n',
      );
    }
    final expected = Map<String, String>.from(
      jsonDecode(file.readAsStringSync()) as Map,
    );
    final changed = [
      for (final key in {...expected.keys, ...actual.keys})
        if (expected[key] != actual[key]) key,
    ];
    expect(changed, isEmpty, reason: 'Invoice output changed for: $changed');
  });

  test('fingerprint is stable across two renders', () async {
    final c = invoiceBaselineCases().first;
    Future<String> render() async => pdfFingerprint(
      await BillPdfGenerator.generate(
        bill: c.bill,
        shop: c.shop,
        settings: c.settings,
      ),
    );
    expect(await render(), await render());
  });
}
