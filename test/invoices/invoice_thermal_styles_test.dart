import 'dart:convert';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:storely/invoice/invoice_renderer.dart';
import 'package:storely/invoice/invoice_view.dart';
import 'package:storely/invoice/templates/invoice_template.dart';
import 'package:storely/invoice/templates/template_registry.dart';
import 'package:storely/invoice/templates/thermal_lines.dart';
import 'package:storely/invoice/templates/thermal_render.dart';
import 'package:storely/invoice/templates/thermal_style.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/services/thermal/receipt_builder.dart';

import '../support/invoice_baseline_samples.dart';
import '../support/invoice_template_samples.dart';
import '../support/pdf_text.dart';

const _lineStyles = ['compact', 'advanced', 'classic'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cases = templateCases();
  late CapabilityProfile profile;
  setUpAll(() async => profile = await CapabilityProfile.load());

  InvoiceView view(
    InvoiceBaselineCase c,
    ReceiptPaper paper, {
    BillSettings? settings,
  }) => InvoiceView.build(
    bill: c.bill,
    shop: c.shop,
    settings: settings ?? c.settings,
    paper: InvoicePaper.fromReceipt(paper),
  );

  String escPosText(String id, InvoiceView v, ReceiptPaper paper) =>
      latin1.decode(
        InvoiceTemplates.thermal(
          id,
        ).buildEscPos(v, ThermalSpec.of(paper), profile),
      );

  test('registry lists the four thermal styles with stable ids', () {
    expect(InvoiceTemplates.thermals.map((t) => t.id), [
      'compact',
      'advanced',
      'simple',
      'classic',
    ]);
    for (final t in InvoiceTemplates.thermals) {
      expect(t.description, isNotEmpty);
      expect(t.usesThemeColor, isFalse);
    }
  });

  group('every style builds PDF and ESC/POS on 58 and 80 mm', () {
    for (final template in InvoiceTemplates.thermals) {
      for (final paper in ReceiptPaper.values) {
        test('${template.id} ${paper.name}', () async {
          for (final c in cases.values) {
            final v = view(c, paper);
            final pdf = await InvoiceRenderer.renderReceipt(
              v,
              paper,
              template: template,
            );
            expect(ascii.decode(pdf.sublist(0, 5)), '%PDF-', reason: c.name);
            expect(
              template.buildEscPos(v, ThermalSpec.of(paper), profile),
              isNotEmpty,
              reason: c.name,
            );
          }
        });
      }
    }
  });

  group('text mode content per style', () {
    final c = cases['gst_intra']!;
    test('compact: item, qty, amount; no rate or tax summary', () {
      final text = escPosText(
        'compact',
        view(c, ReceiptPaper.mm80),
        ReceiptPaper.mm80,
      );
      for (final s in [
        'Item',
        'Qty',
        'Amount',
        'Basmati Rice 5kg',
        'Subtotal',
        'Discount',
        'TOTAL',
        'Rs.1197.00',
        'Incl. GST',
      ]) {
        expect(text, contains(s), reason: s);
      }
      expect(text, isNot(contains('Rate')));
      expect(text, isNot(contains('Tax summary')));
    });

    test('advanced: qty, rate, disc, GST, amount and a tax summary', () {
      final text = escPosText(
        'advanced',
        view(c, ReceiptPaper.mm58),
        ReceiptPaper.mm58,
      );
      for (final s in [
        'Rate',
        'Disc',
        'GST',
        'Amount',
        'Tax summary',
        'CGST',
        'SGST',
        '5%',
        '18%',
        'Subtotal',
        'Discount',
        'TOTAL',
      ]) {
        expect(text, contains(s), reason: s);
      }
      final igst = escPosText(
        'advanced',
        view(cases['igst_b2b']!, ReceiptPaper.mm80),
        ReceiptPaper.mm80,
      );
      expect(igst, contains('IGST'));
      expect(igst, isNot(contains('CGST')));
    });

    test('classic: rate column, no tax breakdown', () {
      final text = escPosText(
        'classic',
        view(c, ReceiptPaper.mm80),
        ReceiptPaper.mm80,
      );
      for (final s in [
        'Item',
        'Qty',
        'Rate',
        'Amount',
        'Subtotal',
        'Discount',
        'TOTAL',
        'Bill No: INV/2627/0042',
      ]) {
        expect(text, contains(s), reason: s);
      }
      expect(text, isNot(contains('CGST')));
      expect(text, isNot(contains('Tax summary')));
    });

    test('tax-exclusive bills add the GST line so totals add up', () {
      final text = escPosText(
        'compact',
        view(cases['cess']!, ReceiptPaper.mm80),
        ReceiptPaper.mm80,
      );
      expect(text, contains('Rs.80.00'));
      expect(text, contains('Rs.280.00'));
    });
  });

  test('the newer styles follow the show/hide switches', () {
    final c = cases['gst_intra']!;
    final hidden = BillSettings(
      showShopName: false,
      showShopGstin: false,
      showCustomerPhone: false,
      showInvoiceNumber: false,
      showSubtotal: false,
      showDiscount: false,
      showInvoiceTitle: false,
      showFooterText: false,
      showGstBreakdown: false,
    );
    for (final id in _lineStyles) {
      final text = escPosText(
        id,
        view(c, ReceiptPaper.mm80, settings: hidden),
        ReceiptPaper.mm80,
      );
      for (final s in [
        'Sharma Kirana Store',
        '27AAAAA0000A1Z5',
        '9123456780',
        'INV/2627/0042',
        'Subtotal',
        'Discount',
        'TAX INVOICE',
        'Tax summary',
      ]) {
        expect(text, isNot(contains(s)), reason: '$id: $s');
      }
      expect(text, contains('TOTAL'));
    }
  });

  test('the logo prints as a raster image when enabled', () {
    final c = cases['gst_intra']!; // has a logo
    final off = c.settings.copyWith(showShopLogo: false);
    const raster = [0x1D, 0x76, 0x30]; // GS v 0
    bool hasRaster(List<int> b) {
      for (var i = 0; i + 2 < b.length; i++) {
        if (b[i] == raster[0] &&
            b[i + 1] == raster[1] &&
            b[i + 2] == raster[2]) {
          return true;
        }
      }
      return false;
    }

    for (final id in _lineStyles) {
      for (final paper in ReceiptPaper.values) {
        final spec = ThermalSpec.of(paper);
        final t = InvoiceTemplates.thermal(id);
        expect(
          hasRaster(t.buildEscPos(view(c, paper), spec, profile)),
          isTrue,
          reason: id,
        );
        expect(
          hasRaster(
            t.buildEscPos(view(c, paper, settings: off), spec, profile),
          ),
          isFalse,
          reason: id,
        );
      }
    }
  });

  test('the receipt PDF and text mode print the same lines', () async {
    for (final id in _lineStyles) {
      final template = InvoiceTemplates.thermal(id) as LineThermalTemplate;
      for (final paper in ReceiptPaper.values) {
        final v = view(cases['gst_intra']!, paper);
        final lines = template.lines(ThermalKit(v, paper));
        final escPos = escPosText(id, v, paper);
        final doc = pw.Document()
          ..addPage(template.buildPage(v, ThermalSpec.of(paper)));
        final pdf = pdfText(await doc.save()).replaceAll(' ', '');
        for (final line in lines) {
          final words = switch (line) {
            ThermalText(:final text) => [text],
            ThermalRow(:final cells) => [for (final c in cells) c.text],
            _ => <String>[],
          };
          for (final word in words.where((w) => w.isNotEmpty)) {
            expect(
              escPos,
              contains(thermalLatin(word).split(' ').first),
              reason: '$id ${paper.name}: $word',
            );
            // The built-in PDF font drops ₹; compare the rest.
            final plain = word.replaceAll('₹', '').replaceAll(' ', '');
            if (plain.isNotEmpty) {
              expect(
                pdf,
                contains(plain),
                reason: '$id ${paper.name} pdf: $word',
              );
            }
          }
        }
      }
    }
  });

  test('long names wrap in text mode within the line width', () {
    final rows = thermalRowText(const [
      ThermalCell('Basmati Rice Premium Long Grain Extra Aged 5kg', 0),
      ThermalCell('2', 5, align: ThermalAlign.right),
      ThermalCell('236.00', 9, align: ThermalAlign.right),
    ], 32);
    expect(rows.length, greaterThan(1));
    for (final row in rows) {
      expect(row.length, lessThanOrEqualTo(32));
    }
    expect(rows.first, endsWith('236.00'));
  });

  group('copies', () {
    final c = cases['gst_intra']!;
    final labelled = c.settings.copyWith(printCopies: 2, copyLabels: true);
    int cuts(List<int> b) {
      var n = 0;
      for (var i = 0; i + 1 < b.length; i++) {
        if (b[i] == 0x1D && b[i + 1] == 0x56) n++;
      }
      return n;
    }

    for (final id in ['compact', 'advanced', 'simple', 'classic']) {
      test('$id: one labelled receipt per copy', () {
        final bytes = ReceiptBuilder.build(
          bill: c.bill,
          shop: c.shop,
          settings: labelled.copyWith(thermalTemplate: id),
          paper: ReceiptPaper.mm58,
          profile: profile,
        );
        final text = latin1.decode(bytes);
        expect(cuts(bytes), 2);
        expect(text.indexOf('ORIGINAL FOR RECIPIENT'), isNonNegative);
        expect(
          text.indexOf('DUPLICATE FOR TRANSPORTER'),
          greaterThan(text.indexOf('ORIGINAL FOR RECIPIENT')),
        );
      });
    }

    test('receipt PDF has one page per copy', () async {
      final pdf = await InvoiceRenderer.renderReceipt(
        view(c, ReceiptPaper.mm80, settings: labelled),
        ReceiptPaper.mm80,
      );
      expect(pdfPageCount(pdf), 2);
    });
  });

  test('Hindi receipts go to image mode and render', () async {
    final c = cases['hindi']!;
    expect(ReceiptBuilder.needsImageMode(c.bill, c.shop, c.settings), isTrue);
    for (final id in _lineStyles) {
      final pdf = await InvoiceRenderer.renderReceipt(
        view(c, ReceiptPaper.mm58),
        ReceiptPaper.mm58,
        template: InvoiceTemplates.thermal(id),
      );
      expect(ascii.decode(pdf.sublist(0, 5)), '%PDF-');
    }
  });
}
