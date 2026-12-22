import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'invoice_template.dart';
import 'page_boxes.dart';
import 'page_blocks.dart';
import 'page_kit.dart';
import 'page_table.dart';
import 'storely_mark.dart';

/// A full GST tax invoice: boxed header with logo and seller, invoice
/// details, buyer and ship-to blocks, the tax table (HSN, qty, unit, rate,
/// discount, taxable value, CGST/SGST or IGST with rates, cess), totals,
/// HSN summary, amount in words, bank + UPI, terms and the signatory. The
/// theme colour tints the title band and table headers.
class AdvancedGstTemplate extends PageTemplate {
  const AdvancedGstTemplate();

  @override
  String get id => 'advanced_gst';

  @override
  String get displayName => 'Advanced GST';

  @override
  String get description =>
      'Full GST tax invoice with HSN, CGST/SGST/IGST and HSN summary';

  @override
  bool get usesThemeColor => true;

  @override
  pw.Page buildPage(InvoiceView view, PageSpec spec, InvoiceTheme theme) {
    final kit = PageKit(view, spec, PageTones.of(theme));
    final tableStyle = PageTableStyle(
      headerFill: kit.tones.tint,
      grid: true,
      fontSize: spec.compact ? 7.4 : 7.6,
      headerSize: 7,
      padX: 3,
      padY: 3.2,
    );
    final gap = pw.SizedBox(height: kit.size(8));
    return pw.MultiPage(
      pageFormat: spec.format,
      margin: pageMargins(view, spec.margin),
      footer: pageFooter(view, spec),
      build: (_) => [
        kit.copyLabel(),
        _titleBand(kit),
        _sellerRow(kit),
        _partiesRow(kit),
        kit.voidBanner(),
        gap,
        _items(kit, tableStyle),
        gap,
        _totalsRow(kit),
        if (view.hsnSummary != null) ...[
          gap,
          pageHsnTable(kit, view.hsnSummary!, style: tableStyle),
        ],
        gap,
        _closingRow(kit),
        if (view.footerText != null) ...[
          pw.SizedBox(height: kit.size(8)),
          pw.Center(
            child: pw.Text(view.footerText!, style: kit.text(8.5, bold: true)),
          ),
        ],
      ],
    );
  }

  pw.Widget _titleBand(PageKit kit) {
    final view = kit.view;
    return pw.Container(
      padding: pw.EdgeInsets.symmetric(
        horizontal: kit.size(8),
        vertical: kit.size(5),
      ),
      decoration: pw.BoxDecoration(
        color: kit.tones.tint,
        border: pw.Border.all(color: PageTones.rule, width: 0.6),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Expanded(
            child: view.showTitle
                ? kit.title(points: 13, color: PageTones.ink)
                : pw.SizedBox(),
          ),
        ],
      ),
    );
  }

  pw.Widget _sellerRow(PageKit kit) {
    final view = kit.view;
    final seller = view.seller;
    final hasLogo = PageKit.image(view.logo) != null;
    final sellerCell = pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (hasLogo) ...[kit.logo(50), pw.SizedBox(width: kit.size(8))],
        pw.Expanded(
          child: seller == null
              ? pw.SizedBox()
              : pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (seller.name != null)
                      pw.Text(seller.name!, style: kit.text(12.5, bold: true)),
                    for (final line in seller.details)
                      pw.Padding(
                        padding: pw.EdgeInsets.only(top: kit.size(1.2)),
                        child: pw.Text(line, style: kit.text(7.8)),
                      ),
                  ],
                ),
        ),
      ],
    );
    if (view.meta.isEmpty) return boxRow(kit, [sellerCell]);
    return boxRow(
      kit,
      [sellerCell, kit.metaRows(labelWidth: 62)],
      flex: const [1.35, 1],
    );
  }

  pw.Widget _partiesRow(PageKit kit) {
    final buyer = kit.view.buyer;
    final consignee = kit.view.consignee;
    if (buyer == null && consignee == null) return pw.SizedBox();
    return boxRow(kit, [
      if (buyer != null) kit.party(buyer, heading: 'Bill to'),
      if (consignee != null) kit.party(consignee, heading: 'Ship to'),
    ]);
  }

  pw.Widget _items(PageKit kit, PageTableStyle style) {
    final view = kit.view;
    final table = view.taxTable;
    if (table != null) {
      return pageTable(
        kit,
        columns: table.columns,
        rows: table.rows,
        rates: table.rates,
        totals: table.totals,
        style: style,
        maxA5Columns: 9,
      );
    }
    return pageTable(
      kit,
      columns: view.columns,
      rows: view.rows,
      style: style,
      maxA5Columns: 7,
    );
  }

  pw.Widget _totalsRow(PageKit kit) {
    final view = kit.view;
    final left = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        kit.amountInWords(),
        if (view.amountInWords != null && view.payment.lines.isNotEmpty)
          pw.SizedBox(height: kit.size(8)),
        kit.paymentLines(),
      ],
    );
    return boxRow(kit, [
      left,
      kit.totals(width: 400, grandFill: kit.tones.tint, ruleAboveGrand: false),
    ], top: true);
  }

  pw.Widget _closingRow(PageKit kit) {
    final view = kit.view;
    final hasBank =
        view.payment.bankDetails != null && view.document.showsBalance;
    final info = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (hasBank) ...[kit.bank(), pw.SizedBox(height: kit.size(6))],
        if (view.notes != null) ...[
          kit.label('Notes'),
          pw.SizedBox(height: kit.size(2)),
          pw.Text(view.notes!, style: kit.text(7.8)),
          pw.SizedBox(height: kit.size(6)),
        ],
        if (view.termsText != null) ...[
          kit.label('Terms & conditions'),
          pw.SizedBox(height: kit.size(2)),
          pw.Text(
            view.termsText!,
            style: kit.text(7.2, color: PageTones.muted),
          ),
        ],
      ],
    );
    final hasQr = view.payment.upi != null;
    return boxRow(
      kit,
      [
        info,
        if (hasQr) pw.Center(child: kit.upiQr(side: 66)),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [kit.signatory(width: 160)],
        ),
      ],
      flex: hasQr ? const [1.6, 0.8, 1] : const [1.6, 1],
      top: true,
    );
  }
}
