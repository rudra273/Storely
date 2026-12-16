import 'package:flutter_test/flutter_test.dart';
import 'package:storely/invoice/builders/copies.dart';
import 'package:storely/invoice/invoice_theme_colors.dart';
import 'package:storely/invoice/invoice_view.dart';
import 'package:storely/models/bill_settings.dart';

import '../support/invoice_baseline_samples.dart';
import '../support/invoice_template_samples.dart';

double _money(String text) =>
    double.parse(text.replaceAll(RegExp(r'[₹,\s]'), ''));

InvoiceView _view(InvoiceBaselineCase c, {BillSettings? settings}) =>
    InvoiceView.build(
      bill: c.bill,
      shop: c.shop,
      settings: settings ?? c.settings,
    );

void main() {
  final cases = templateCases();

  group('tax table', () {
    test(
      'intra-state: CGST + SGST with rates, and rate x qty - disc = taxable',
      () {
        final view = _view(cases['gst_intra']!);
        final table = view.taxTable!;
        final kinds = table.columns.map((c) => c.kind).toList();
        expect(
          kinds,
          containsAll([
            InvoiceColumnKind.hsn,
            InvoiceColumnKind.quantity,
            InvoiceColumnKind.unit,
            InvoiceColumnKind.rate,
            InvoiceColumnKind.discount,
            InvoiceColumnKind.taxable,
            InvoiceColumnKind.cgst,
            InvoiceColumnKind.sgst,
            InvoiceColumnKind.amount,
          ]),
        );
        expect(kinds, isNot(contains(InvoiceColumnKind.igst)));
        int at(InvoiceColumnKind k) => kinds.indexOf(k);
        for (final (i, row) in table.rows.indexed) {
          final qty = double.parse(row[at(InvoiceColumnKind.quantity)]);
          final rate = _money(row[at(InvoiceColumnKind.rate)]);
          final discText = row[at(InvoiceColumnKind.discount)];
          final disc = discText == '-' ? 0.0 : _money(discText);
          final taxable = _money(row[at(InvoiceColumnKind.taxable)]);
          expect(
            qty * rate - disc,
            closeTo(taxable, 0.01 * qty),
            reason: 'row $i',
          );
          final cgst = _money(row[at(InvoiceColumnKind.cgst)]);
          final sgst = _money(row[at(InvoiceColumnKind.sgst)]);
          expect(
            taxable + cgst + sgst,
            closeTo(_money(row[at(InvoiceColumnKind.amount)]), 0.011),
          );
        }
        // Basmati 5%: CGST and SGST are 2.50% each.
        expect(table.rates.first[at(InvoiceColumnKind.cgst)], '2.50%');
        expect(table.rates.first[at(InvoiceColumnKind.taxable)], isNull);
        expect(table.totals[at(InvoiceColumnKind.item)], 'Total');
        final taxableSum = table.rows.fold<double>(
          0,
          (s, r) => s + _money(r[at(InvoiceColumnKind.taxable)]),
        );
        expect(
          _money(table.totals[at(InvoiceColumnKind.taxable)]),
          closeTo(taxableSum, 0.001),
        );
      },
    );

    test('inter-state: IGST only', () {
      final kinds = _view(
        cases['igst_b2b']!,
      ).taxTable!.columns.map((c) => c.kind);
      expect(kinds, contains(InvoiceColumnKind.igst));
      expect(kinds, isNot(contains(InvoiceColumnKind.cgst)));
    });

    test('cess gets its own column with its rate', () {
      final table = _view(cases['cess']!).taxTable!;
      final i = table.columns.indexWhere(
        (c) => c.kind == InvoiceColumnKind.cess,
      );
      expect(i, isNonNegative);
      expect(table.rows.single[i], '₹24.00');
      expect(table.rates.single[i], '12%');
      // Tax-exclusive: rate is the price itself.
      final rate = table.columns.indexWhere(
        (c) => c.kind == InvoiceColumnKind.rate,
      );
      expect(table.rows.single[rate], '₹100.00');
    });

    test('absent without GST or with the breakdown off', () {
      expect(_view(cases['non_gst']!).taxTable, isNull);
      expect(
        _view(
          cases['gst_intra']!,
          settings: BillSettings(showGstBreakdown: false),
        ).taxTable,
        isNull,
      );
    });

    test('follows the column switches', () {
      final table = _view(
        cases['gst_intra']!,
        settings: BillSettings(
          showHsnColumn: false,
          showGstPercentColumn: false,
          showGstAmountColumn: false,
          showItemSerialColumn: false,
          showDiscount: false,
        ),
      ).taxTable!;
      final kinds = table.columns.map((c) => c.kind);
      for (final hidden in [
        InvoiceColumnKind.hsn,
        InvoiceColumnKind.cgst,
        InvoiceColumnKind.sgst,
        InvoiceColumnKind.serial,
        InvoiceColumnKind.discount,
      ]) {
        expect(kinds, isNot(contains(hidden)));
      }
      expect(table.rates.expand((r) => r).whereType<String>(), isEmpty);
    });
  });

  group('parties', () {
    test('B2B bills get a ship-to block; counter sales do not', () {
      final consignee = _view(cases['igst_b2b']!).consignee!;
      expect(consignee.heading, 'Ship To / Consignee');
      expect(consignee.lines.any((l) => l.startsWith('GSTIN: ')), isTrue);
      expect(_view(cases['gst_intra']!).consignee, isNull);
    });

    test('name line is known only when shown', () {
      final view = _view(cases['gst_intra']!);
      expect(view.seller!.name, 'Sharma Kirana Store');
      expect(view.seller!.details, isNot(contains('Sharma Kirana Store')));
      final hidden = _view(
        cases['gst_intra']!,
        settings: BillSettings(showShopName: false),
      );
      expect(hidden.seller!.name, isNull);
      expect(hidden.seller!.details, hidden.seller!.lines);
    });
  });

  group('copies', () {
    test('one unlabelled copy by default', () {
      expect(_view(cases['gst_intra']!).copies, [null]);
    });

    test('labels in GST order, as many as asked', () {
      final settings = BillSettings(printCopies: 3, copyLabels: true);
      expect(invoiceCopies(settings), invoiceCopyLabels);
      expect(
        invoiceCopies(settings, copies: 2),
        invoiceCopyLabels.sublist(0, 2),
      );
      expect(invoiceCopies(BillSettings(printCopies: 2, copyLabels: false)), [
        null,
        null,
      ]);
      // One copy is never labelled, so a single invoice looks as before.
      expect(invoiceCopies(BillSettings(printCopies: 1)), [null]);
      expect(invoiceCopies(settings, copies: 9).length, 3);
    });

    test('forCopy only changes the label', () {
      final view = _view(cases['gst_intra']!);
      final copy = view.forCopy('DUPLICATE FOR TRANSPORTER');
      expect(copy.copyLabel, 'DUPLICATE FOR TRANSPORTER');
      expect(copy.rows, view.rows);
      expect(copy.totals, view.totals);
      expect(copy.taxTable, view.taxTable);
      expect(copy.receipt, view.receipt);
    });
  });

  test('total lines carry their kind', () {
    final kinds = _view(cases['gst_intra']!).totals.map((t) => t.kind).toList();
    expect(
      kinds,
      containsAll([
        InvoiceTotalKind.discount,
        InvoiceTotalKind.taxable,
        InvoiceTotalKind.cgst,
        InvoiceTotalKind.sgst,
        InvoiceTotalKind.gstTotal,
        InvoiceTotalKind.grand,
      ]),
    );
    expect(_view(cases['gst_intra']!).grandTotal!.text, '₹1,197.00');
  });

  group('receipt facts for the newer styles', () {
    test('subtotal - discount + tax added + round off = total', () {
      for (final c in cases.values) {
        final r = _view(c, settings: BillSettings()).receipt;
        expect(
          (r.subtotal ?? 0) -
              (r.totalDiscount ?? 0) +
              (r.taxAdded ?? 0) +
              (r.roundOff ?? 0),
          closeTo(r.total, 0.005),
          reason: c.name,
        );
      }
      expect(_view(cases['cess']!).receipt.taxAdded, 80);
      expect(_view(cases['gst_intra']!).receipt.taxAdded, isNull);
    });

    test('tax summary groups by GST rate', () {
      final summary = _view(cases['gst_intra']!).receipt.taxSummary;
      expect(summary.map((t) => t.rate), ['5%', '18%']);
      expect(summary.last.cgst, 22.5);
      expect(_view(cases['non_gst']!).receipt.taxSummary, isEmpty);
    });

    test('shop and customer lines follow the switches', () {
      final shown = _view(cases['gst_intra']!).receipt;
      expect(shown.visibleShopLines, contains('GSTIN: 27AAAAA0000A1Z5'));
      expect(shown.customerLines, ['Customer: Asha Patil', 'Ph: 9123456780']);
      final hidden = _view(
        cases['gst_intra']!,
        settings: BillSettings(
          showShopGstin: false,
          showShopAddress: false,
          showCustomerPhone: false,
          showSubtotal: false,
          showDiscount: false,
        ),
      ).receipt;
      expect(hidden.visibleShopLines, ['Ph: 9876543210']);
      expect(hidden.customerLines, ['Customer: Asha Patil']);
      expect(hidden.subtotal, isNull);
      expect(hidden.totalDiscount, isNull);
    });
  });

  test('theme colour presets', () {
    final presets = InvoiceThemeColors.presets;
    expect(presets.length, 8);
    expect(presets.map((p) => p.id).toSet().length, 8);
    expect(presets.first.hex, '#F5A623');
    for (final p in presets) {
      expect(BillSettings.cleanThemeColor(p.hex), p.hex);
      expect(InvoiceThemeColors.byHex(p.hex.toLowerCase()), p);
    }
    expect(InvoiceThemeColors.byHex('#123456'), isNull);
  });
}
