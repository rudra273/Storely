import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'invoice_template.dart';
import 'page_blocks.dart';
import 'page_kit.dart';
import 'page_table.dart';
import 'storely_mark.dart';

/// A light, contemporary invoice: a theme-colour header band with the logo
/// on the left, a large total card, and an open table with zebra rows.
class ModernTemplate extends PageTemplate {
  const ModernTemplate();

  @override
  String get id => 'modern';

  @override
  String get displayName => 'Modern';

  @override
  String get description => 'Colour header band, large total and light table';

  @override
  bool get usesThemeColor => true;

  @override
  pw.Page buildPage(InvoiceView view, PageSpec spec, InvoiceTheme theme) {
    final kit = PageKit(view, spec, PageTones.of(theme));
    final style = PageTableStyle(
      headerFill: kit.tones.tint,
      rowRules: false,
      zebra: kit.tones.wash,
      fontSize: 8,
      headerSize: 7.2,
      padX: 5,
      padY: 4.5,
      upperCaseHeader: true,
    );
    final gap = pw.SizedBox(height: kit.size(14));
    final table = view.taxTable;
    return pw.MultiPage(
      pageFormat: spec.format,
      margin: pageMargins(view, spec.margin),
      footer: pageFooter(view, spec),
      build: (_) => [
        kit.copyLabel(),
        _band(kit),
        kit.voidBanner(),
        pw.SizedBox(height: kit.size(12)),
        _summary(kit),
        gap,
        table != null
            ? pageTable(
                kit,
                columns: table.columns,
                rows: table.rows,
                rates: table.rates,
                style: style,
                maxA5Columns: 7,
                hide: const {InvoiceColumnKind.unit},
              )
            : pageTable(
                kit,
                columns: view.columns,
                rows: view.rows,
                style: style,
                maxA5Columns: 6,
              ),
        pw.SizedBox(height: kit.size(10)),
        _money(kit),
        if (view.hsnSummary != null) ...[
          gap,
          pageHsnTable(kit, view.hsnSummary!, style: style.copyWithFont(7.2)),
        ],
        gap,
        _closing(kit),
      ],
    );
  }

  pw.Widget _band(PageKit kit) {
    final view = kit.view;
    final seller = view.seller;
    final hasLogo = PageKit.image(view.logo) != null;
    return pw.Container(
      padding: pw.EdgeInsets.all(kit.size(12)),
      decoration: pw.BoxDecoration(
        color: kit.tones.tint,
        border: pw.Border(
          bottom: pw.BorderSide(color: kit.tones.accent, width: 2.5),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (hasLogo) ...[kit.logo(46), pw.SizedBox(width: kit.size(10))],
          pw.Expanded(
            child: seller == null
                ? pw.SizedBox()
                : pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (seller.name != null)
                        pw.Text(seller.name!, style: kit.text(14, bold: true)),
                      pw.SizedBox(height: kit.size(2)),
                      for (final line in seller.details)
                        pw.Text(line, style: kit.text(7.6)),
                    ],
                  ),
          ),
          pw.SizedBox(width: kit.size(10)),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              kit.title(points: 16, align: pw.CrossAxisAlignment.end),
              pw.SizedBox(height: kit.size(3)),
              pw.Text(view.number, style: kit.text(9, bold: true)),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _summary(PageKit kit) {
    final view = kit.view;
    final buyer = view.buyer;
    final grand = view.grandTotal;
    final details = view.meta
        .where((f) => f.kind != InvoiceFieldKind.number)
        .toList();
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          flex: 5,
          child: buyer == null
              ? pw.SizedBox()
              : kit.party(buyer, heading: 'Bill to'),
        ),
        pw.SizedBox(width: kit.size(12)),
        pw.Expanded(
          flex: 4,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (details.isNotEmpty) ...[
                kit.label('Details'),
                pw.SizedBox(height: kit.size(3)),
              ],
              for (final f in details)
                pw.Padding(
                  padding: pw.EdgeInsets.only(bottom: kit.size(1.5)),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.SizedBox(
                        width: kit.size(62),
                        child: pw.Text(
                          f.label,
                          style: kit.text(7.6, color: PageTones.muted),
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(kit.metaValue(f), style: kit.text(7.6)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (grand != null) ...[
          pw.SizedBox(width: kit.size(12)),
          pw.Container(
            width: kit.size(128),
            padding: pw.EdgeInsets.all(kit.size(10)),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                left: pw.BorderSide(color: kit.tones.accent, width: 3),
              ),
              color: PageTones.panel,
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                kit.label(
                  view.document.isCreditNote ? 'Credit total' : 'Total',
                ),
                pw.SizedBox(height: kit.size(4)),
                pw.Text(grand.text, style: kit.text(17, bold: true)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  pw.Widget _money(PageKit kit) {
    final view = kit.view;
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              kit.amountInWords(),
              if (view.amountInWords != null) pw.SizedBox(height: kit.size(8)),
              kit.paymentLines(),
            ],
          ),
        ),
        pw.SizedBox(width: kit.size(24)),
        kit.totals(width: 210),
      ],
    );
  }

  pw.Widget _closing(PageKit kit) {
    final view = kit.view;
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              kit.bank(),
              if (view.payment.bankDetails != null)
                pw.SizedBox(height: kit.size(8)),
              kit.remarks(),
            ],
          ),
        ),
        if (view.payment.upi != null) ...[
          pw.SizedBox(width: kit.size(12)),
          kit.upiQr(side: 68),
        ],
        pw.SizedBox(width: kit.size(16)),
        kit.signatory(width: 140),
      ],
    );
  }
}
