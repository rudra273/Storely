import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:storely/invoice/invoice_renderer.dart';
import 'package:storely/invoice/invoice_view.dart';
import 'package:storely/invoice/templates/invoice_template.dart';
import 'package:storely/invoice/templates/page_table.dart';
import 'package:storely/invoice/templates/template_registry.dart';
import 'package:storely/models/bill_settings.dart';

import '../support/invoice_baseline_samples.dart';
import '../support/invoice_template_samples.dart';
import '../support/pdf_fingerprint.dart';
import '../support/pdf_text.dart';

const _newTemplates = ['advanced_gst', 'tally', 'modern', 'simple', 'compact'];

InvoiceView _view(
  InvoiceBaselineCase c,
  InvoicePaper paper, {
  BillSettings? settings,
}) => InvoiceView.build(
  bill: c.bill,
  shop: c.shop,
  settings: settings ?? c.settings,
  paper: paper,
);

/// The template's PDF drawn with the built-in fonts, so its text is readable
/// (see [pdfText]); one page set per copy, as the renderer draws them.
Future<Uint8List> _plainPdf(String id, InvoiceView view) {
  final template = InvoiceTemplates.page(id);
  final spec = PageSpec.of(view.paper);
  final doc = pw.Document();
  for (final label in view.copies) {
    doc.addPage(
      template.buildPage(view.forCopy(label), spec, InvoiceTheme.of(view)),
    );
  }
  return doc.save();
}

Future<String> _text(
  String id,
  InvoiceBaselineCase c, [
  InvoicePaper? paper,
]) async => pdfText(await _plainPdf(id, _view(c, paper ?? InvoicePaper.a4)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cases = templateCases();

  test('registry lists the six page templates with stable ids', () {
    expect(InvoiceTemplates.pages.map((t) => t.id), [
      'advanced_gst',
      'tally',
      'classic',
      'modern',
      'simple',
      'compact',
    ]);
    for (final t in InvoiceTemplates.pages) {
      expect(t.displayName, isNotEmpty);
      expect(t.description, isNotEmpty);
      expect(InvoiceTemplates.page(t.id), same(t));
    }
    expect(
      InvoiceTemplates.pages.where((t) => t.usesThemeColor).map((t) => t.id),
      ['advanced_gst', 'modern', 'simple', 'compact'],
    );
  });

  group('every template builds on A4 and A5 with the bundled fonts', () {
    for (final template in InvoiceTemplates.pages) {
      for (final paper in [InvoicePaper.a4, InvoicePaper.a5]) {
        test('${template.id} ${paper.setting}', () async {
          for (final c in cases.values) {
            final bytes = await InvoiceRenderer.renderPage(
              _view(c, paper),
              template,
            );
            expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-', reason: c.name);
          }
        });
      }
    }
  });

  group('key text', () {
    for (final id in _newTemplates) {
      test('$id: GST intra-state invoice', () async {
        final text = await _text(id, cases['gst_intra']!);
        for (final expected in [
          'TAX INVOICE',
          'Sharma Kirana Store',
          'INV/2627/0042',
          'Asha Patil',
          'Basmati Rice 5kg',
          'Detergent 2kg',
          'CGST',
          'SGST',
          'Rupees',
          'HSN/SAC',
          'Authorised Signatory',
          'Goods once sold will not be taken back.',
        ]) {
          expect(text, contains(expected), reason: '$id: $expected');
        }
      });

      test('$id: IGST B2B', () async {
        final text = await _text(id, cases['igst_b2b']!);
        expect(text, contains('IGST'));
        expect(text, contains('GSTIN: 29BBBBB1111B1Z5'));
        expect(text, isNot(contains('CGST')));
      });

      test('$id: non-GST, credit note, void', () async {
        final nonGst = await _text(id, cases['non_gst']!);
        expect(nonGst, contains('BILL'));
        expect(nonGst, isNot(contains('CGST')));
        expect(nonGst, isNot(contains('HSN/SAC Summary'.toUpperCase())));
        final credit = await _text(id, cases['credit_note']!);
        expect(credit, contains('CREDIT NOTE'));
        expect(credit, contains('INV/2627/0042'));
        expect(credit, contains('Adjusted'));
        expect(await _text(id, cases['void']!), contains('VOID'));
      });

      test('$id: hidden switches stay hidden', () async {
        final text = await _text(id, cases['hidden']!);
        expect(text, isNot(contains('TAX INVOICE')));
        expect(text, isNot(contains('sharma@example.com')));
        expect(text, isNot(contains('Rupees')));
        expect(text, isNot(contains('9123456780')));
      });

      test('$id: 40 items break across pages', () async {
        final c = cases['items_40']!;
        final bytes = await _plainPdf(id, _view(c, InvoicePaper.a5));
        final text = pdfText(bytes);
        expect(pdfPageCount(bytes), greaterThan(1));
        for (final n in [1, 20, 40]) {
          expect(text, contains('#$n'));
        }
      });
    }
  });

  test('the item header repeats on every page of a long table', () async {
    final bytes = await _plainPdf(
      'advanced_gst',
      _view(cases['items_40']!, InvoicePaper.a5),
    );
    final pages = pdfPageCount(bytes);
    expect(pages, greaterThan(1));
    expect(
      'Taxable'.allMatches(pdfText(bytes)).length,
      greaterThanOrEqualTo(pages),
    );
  });

  group('A5 drops lower-priority columns', () {
    test('keptColumns drops in priority order', () {
      const columns = [
        InvoiceColumn(InvoiceColumnKind.serial, '#'),
        InvoiceColumn(InvoiceColumnKind.item, 'Item'),
        InvoiceColumn(InvoiceColumnKind.hsn, 'HSN'),
        InvoiceColumn(InvoiceColumnKind.quantity, 'Qty'),
        InvoiceColumn(InvoiceColumnKind.unit, 'Unit'),
        InvoiceColumn(InvoiceColumnKind.rate, 'Rate'),
        InvoiceColumn(InvoiceColumnKind.discount, 'Disc.'),
        InvoiceColumn(InvoiceColumnKind.amount, 'Amount'),
      ];
      expect(keptColumns(columns, compact: false, maxColumns: 5).length, 8);
      final kept = keptColumns(columns, compact: true, maxColumns: 5);
      expect(
        [for (final i in kept) columns[i].kind],
        [
          InvoiceColumnKind.serial,
          InvoiceColumnKind.item,
          InvoiceColumnKind.hsn,
          InvoiceColumnKind.quantity,
          InvoiceColumnKind.amount,
        ],
      );
    });

    test(
      'Advanced GST on A5 hides Disc. and joins the unit to the qty',
      () async {
        final c = cases['gst_intra']!;
        final a4 = await _text('advanced_gst', c);
        final a5 = await _text('advanced_gst', c, InvoicePaper.a5);
        expect(a4, contains('Disc.'));
        expect(a4, contains('Unit'));
        expect(a5, isNot(contains('Disc.')));
        expect(a5, isNot(contains('Unit')));
        expect(a5, contains('1 bag'));
      },
    );
  });

  group('theme colour', () {
    for (final template in InvoiceTemplates.pages) {
      test('${template.id} changes with the colour', () async {
        final c = cases['gst_intra']!;
        Future<String> render(String? color) async => pdfFingerprint(
          await InvoiceRenderer.renderPage(
            _view(
              c,
              InvoicePaper.a4,
              settings: c.settings.copyWith(themeColor: color),
            ),
            template,
          ),
        );
        expect(await render('#1F3A5F'), isNot(await render(null)));
      });
    }
  });

  group('copies', () {
    final c = cases['gst_intra']!;
    for (final id in [..._newTemplates, 'classic']) {
      test('$id: three labelled copies, in order', () async {
        final single = await _plainPdf(id, _view(c, InvoicePaper.a4));
        final view = _view(
          c,
          InvoicePaper.a4,
          settings: c.settings.copyWith(printCopies: 3, copyLabels: true),
        );
        final bytes = await _plainPdf(id, view);
        expect(pdfPageCount(bytes), 3 * pdfPageCount(single));
        final text = pdfText(bytes);
        final first = text.indexOf('ORIGINAL FOR RECIPIENT');
        final second = text.indexOf('DUPLICATE FOR TRANSPORTER');
        final third = text.indexOf('TRIPLICATE FOR SUPPLIER');
        expect(first, isNonNegative);
        expect(second, greaterThan(first));
        expect(third, greaterThan(second));
        expect(pdfText(single), isNot(contains('ORIGINAL')));
      });
    }

    test('the renderer draws every copy; unlabelled copies repeat', () async {
      final once = await InvoiceRenderer.renderPage(
        _view(c, InvoicePaper.a5),
        InvoiceTemplates.page('advanced_gst'),
      );
      final twice = await InvoiceRenderer.renderPage(
        _view(
          c,
          InvoicePaper.a5,
          settings: c.settings.copyWith(printCopies: 2),
        ),
        InvoiceTemplates.page('advanced_gst'),
      );
      expect(pdfPageCount(twice), 2 * pdfPageCount(once));
    });
  });
}
