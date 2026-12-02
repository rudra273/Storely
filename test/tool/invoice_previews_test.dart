// Renders every invoice template and receipt style to PNG for a visual
// check. Inert in a normal `flutter test` run; to render:
//   STORELY_INVOICE_PREVIEWS=/path/to/dir STORELY_PDF2PNG=/path/to/pdf2png \
//     flutter test test/tool/invoice_previews_test.dart
// STORELY_PDF2PNG is any command taking `<in.pdf> <out-prefix>` that writes
// `<out-prefix>.png` (or `-p1.png`, `-p2.png`... per page); without it only
// the PDFs are written.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:storely/invoice/invoice_renderer.dart';
import 'package:storely/invoice/invoice_view.dart';
import 'package:storely/invoice/sample_invoice.dart';
import 'package:storely/invoice/templates/template_registry.dart';

import '../support/invoice_baseline_samples.dart';
import '../support/invoice_template_samples.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = Platform.environment['STORELY_INVOICE_PREVIEWS'];
  final pdf2png = Platform.environment['STORELY_PDF2PNG'];

  test(
    'render invoice previews',
    () async {
      final dir = Directory(out!)..createSync(recursive: true);
      final cases = templateCases();
      final samples = <String, InvoiceBaselineCase>{
        'gst': InvoiceBaselineCase(
          'gst',
          SampleInvoice.bill(),
          SampleInvoice.shop(),
          cases['gst_intra']!.settings,
        ),
        'nongst': cases['non_gst']!,
        'igst': cases['igst_b2b']!,
        'items40': cases['items_40']!,
        'hindi': cases['hindi']!,
        'credit': cases['credit_note']!,
        'void': cases['void']!,
      };
      Future<void> write(String name, Future<List<int>> bytes) async {
        final file = File('${dir.path}/$name.pdf');
        await file.writeAsBytes(await bytes);
        if (pdf2png != null) {
          final result = await Process.run(pdf2png, [
            file.path,
            '${dir.path}/$name',
          ]);
          if (result.exitCode != 0) fail('$name: ${result.stderr}');
        }
      }

      InvoiceView view(
        InvoiceBaselineCase c,
        InvoicePaper paper,
        String? color,
      ) => InvoiceView.build(
        bill: c.bill,
        shop: c.shop,
        settings: c.settings.copyWith(themeColor: color),
        paper: paper,
      );

      for (final template in InvoiceTemplates.pages) {
        for (final paper in [InvoicePaper.a4, InvoicePaper.a5]) {
          for (final sample in samples.entries) {
            final colors = sample.key == 'gst'
                ? {'plain': null, 'amber': '#F5A623', 'navy': '#1F3A5F'}
                : {'plain': null};
            for (final color in colors.entries) {
              await write(
                '${template.id}_${paper.setting}_${sample.key}_${color.key}',
                InvoiceRenderer.renderPage(
                  view(sample.value, paper, color.value),
                  template,
                ),
              );
            }
          }
        }
      }
      for (final template in InvoiceTemplates.thermals) {
        for (final paper in [InvoicePaper.mm58, InvoicePaper.mm80]) {
          for (final sample in ['gst', 'nongst', 'igst']) {
            await write(
              'thermal_${template.id}_${paper.setting}_$sample',
              InvoiceRenderer.renderReceipt(
                view(samples[sample]!, paper, null),
                paper.receiptPaper!,
                template: template,
              ),
            );
          }
        }
      }
      final copies = samples['gst']!;
      await write(
        'copies_advanced_gst_a5',
        InvoiceRenderer.renderPage(
          InvoiceView.build(
            bill: copies.bill,
            shop: copies.shop,
            settings: copies.settings.copyWith(
              printCopies: 3,
              copyLabels: true,
            ),
            paper: InvoicePaper.a5,
          ),
          InvoiceTemplates.page('advanced_gst'),
        ),
      );
    },
    skip: out == null ? 'set STORELY_INVOICE_PREVIEWS to render' : false,
  );
}
