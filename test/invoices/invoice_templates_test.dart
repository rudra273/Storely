import 'dart:convert';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/invoice/invoice_preview.dart';
import 'package:storely/invoice/invoice_renderer.dart';
import 'package:storely/invoice/invoice_view.dart';
import 'package:storely/invoice/sample_invoice.dart';
import 'package:storely/invoice/templates/classic_template.dart';
import 'package:storely/invoice/templates/invoice_template.dart';
import 'package:storely/invoice/templates/simple_thermal_template.dart';
import 'package:storely/invoice/templates/template_registry.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/utils/bill_pdf_generator.dart';
import 'package:storely/utils/pdf_theme.dart';

import '../support/invoice_baseline_samples.dart';
import '../support/pdf_fingerprint.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cases = invoiceBaselineCases();

  group('registry', () {
    test('looks templates up by id', () {
      expect(InvoiceTemplates.page('classic'), isA<ClassicTemplate>());
      expect(InvoiceTemplates.thermal('simple'), isA<SimpleThermalTemplate>());
      expect(InvoiceTemplates.page('classic').displayName, 'Classic');
      expect(InvoiceTemplates.thermal('simple').displayName, 'Simple');
    });

    test('falls back to Classic / Simple for unknown ids', () {
      for (final id in [null, '', 'modern-v9', 'CLASSIC ']) {
        expect(InvoiceTemplates.page(id).id, 'classic');
        expect(InvoiceTemplates.thermal(id).id, 'simple');
      }
    });

    test('ids are unique', () {
      final pages = InvoiceTemplates.pages.map((t) => t.id).toList();
      final thermals = InvoiceTemplates.thermals.map((t) => t.id).toList();
      expect(pages.toSet().length, pages.length);
      expect(thermals.toSet().length, thermals.length);
    });
  });

  group('every template builds a PDF', () {
    for (final template in InvoiceTemplates.pages) {
      for (final paper in [InvoicePaper.a4, InvoicePaper.a5]) {
        test('${template.id} ${paper.setting}', () async {
          for (final c in cases) {
            final view = InvoiceView.build(
              bill: c.bill,
              shop: c.shop,
              settings: c.settings,
              paper: paper,
            );
            final bytes = await InvoiceRenderer.renderPage(view, template);
            expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-', reason: c.name);
          }
        });
      }
    }
    for (final template in InvoiceTemplates.thermals) {
      for (final paper in [InvoicePaper.mm58, InvoicePaper.mm80]) {
        test('${template.id} ${paper.setting}', () async {
          final profile = await CapabilityProfile.load();
          for (final c in cases) {
            final view = InvoiceView.build(
              bill: c.bill,
              shop: c.shop,
              settings: c.settings,
              paper: paper,
            );
            final bytes = await InvoiceRenderer.renderReceipt(
              view,
              paper.receiptPaper!,
              template: template,
            );
            expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-', reason: c.name);
            final escPos = template.buildEscPos(
              view,
              ThermalSpec.of(paper.receiptPaper!),
              profile,
            );
            expect(escPos, isNotEmpty, reason: c.name);
          }
        });
      }
    }
  });

  group('settings choose the design', () {
    final c = cases.first;
    Future<String> render(BillSettings settings, {String? paper}) async =>
        pdfFingerprint(
          await BillPdfGenerator.generate(
            bill: c.bill,
            shop: c.shop,
            settings: settings,
            paperSizeOverride: paper,
          ),
        );

    test(
      'an unknown template id prints exactly like Classic / Simple',
      () async {
        expect(
          await render(BillSettings(invoiceTemplate: 'retired-design')),
          await render(BillSettings()),
        );
        expect(
          await render(BillSettings(thermalTemplate: 'retired'), paper: '80mm'),
          await render(BillSettings(), paper: '80mm'),
        );
      },
    );

    test('a theme colour tints the Classic title', () async {
      expect(
        await render(BillSettings(themeColor: '#1F4E79')),
        isNot(await render(BillSettings())),
      );
    });
  });

  test('the preview renders the PDF in a background isolate', () async {
    final bytes = await InvoicePreview.renderInBackground(
      bill: SampleInvoice.bill(),
      shop: SampleInvoice.shop(),
      settings: BillSettings(),
      paper: InvoicePaper.a4,
      fonts: await storelyPdfFonts(),
    );
    final direct = await BillPdfGenerator.generate(
      bill: SampleInvoice.bill(),
      shop: SampleInvoice.shop(),
      settings: BillSettings(),
    );
    expect(pdfFingerprint(bytes), pdfFingerprint(direct));
  });

  testWidgets('preview says so when the platform cannot rasterise', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: InvoicePreview(settings: BillSettings())),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Preview unavailable').evaluate().isNotEmpty) break;
    }
    expect(find.text('Preview unavailable'), findsOneWidget);
  });
}
