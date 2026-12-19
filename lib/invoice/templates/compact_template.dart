import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'invoice_template.dart';
import 'page_blocks.dart';
import 'page_kit.dart';
import 'page_table.dart';
import 'storely_mark.dart';

/// A dense layout for long item lists: small type, tight rows, the header
/// and parties on a few lines, so most bills fit on one page.
class CompactTemplate extends PageTemplate {
  const CompactTemplate();

  @override
  String get id => 'compact';

  @override
  String get displayName => 'Compact';

  @override
  String get description => 'Dense one-page layout for long item lists';

  @override
  bool get usesThemeColor => true;

  @override
  pw.Page buildPage(InvoiceView view, PageSpec spec, InvoiceTheme theme) {
    final kit = PageKit(
      view,
      spec,
      PageTones.of(theme),
      scale: spec.fontScale * 0.92,
    );
    final style = PageTableStyle(
      headerFill: kit.tones.tint,
      fontSize: 7.6,
      headerSize: 7,
      padX: 3,
      padY: 1.6,
    );
    final gap = pw.SizedBox(height: kit.size(7));
    final table = view.taxTable;
    return pw.MultiPage(
      pageFormat: spec.format,
      margin: pageMargins(view, spec.margin * 0.8),
      footer: pageFooter(view, spec),
      build: (_) => [
        kit.copyLabel(),
        _header(kit),
        kit.voidBanner(),
        gap,
        _parties(kit),
        gap,
        table != null
            ? pageTable(
                kit,
                columns: table.columns,
                rows: table.rows,
                style: style,
                totals: table.totals,
                maxA5Columns: 8,
                hide: const {InvoiceColumnKind.unit},
              )
            : pageTable(
                kit,
                columns: view.columns,
                rows: view.rows,
                style: style,
                maxA5Columns: 7,
                hide: const {InvoiceColumnKind.unit},
              ),
        gap,
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  kit.amountInWords(),
                  if (view.amountInWords != null)
                    pw.SizedBox(height: kit.size(5)),
                  kit.paymentLines(),
                  if (view.hsnSummary != null) ...[
                    pw.SizedBox(height: kit.size(6)),
                    pageHsnTable(
                      kit,
                      view.hsnSummary!,
                      style: style.copyWithFont(6.8),
                    ),
                  ],
                ],
              ),
            ),
            pw.SizedBox(width: kit.size(16)),
            kit.totals(
              width: 190,
              grandFill: kit.tones.tint,
              ruleAboveGrand: false,
            ),
          ],
        ),
        gap,
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  kit.bank(),
                  if (view.payment.bankDetails != null)
                    pw.SizedBox(height: kit.size(5)),
                  kit.remarks(),
                ],
              ),
            ),
            if (view.payment.upi != null) ...[
              pw.SizedBox(width: kit.size(10)),
              kit.upiQr(side: 56),
            ],
            pw.SizedBox(width: kit.size(12)),
            kit.signatory(width: 170),
          ],
        ),
      ],
    );
  }

  pw.Widget _header(PageKit kit) {
    final view = kit.view;
    final seller = view.seller;
    final hasLogo = PageKit.image(view.logo) != null;
    return pw.Container(
      padding: pw.EdgeInsets.only(bottom: kit.size(5)),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: kit.tones.accent, width: 1.5),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (hasLogo) ...[kit.logo(34), pw.SizedBox(width: kit.size(7))],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (seller?.name != null)
                  pw.Text(seller!.name!, style: kit.text(12, bold: true)),
                if (seller != null && seller.details.isNotEmpty)
                  pw.Text(
                    seller.details.join('  |  '),
                    style: kit.text(7.2, color: PageTones.muted),
                  ),
              ],
            ),
          ),
          pw.SizedBox(width: kit.size(8)),
          kit.title(points: 12, align: pw.CrossAxisAlignment.end),
        ],
      ),
    );
  }

  pw.Widget _parties(PageKit kit) {
    final view = kit.view;
    final buyer = view.buyer;
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          flex: 2,
          child: buyer == null
              ? pw.SizedBox()
              : pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    kit.label('Bill to'),
                    pw.SizedBox(height: kit.size(2)),
                    if (buyer.name != null)
                      pw.Text(buyer.name!, style: kit.text(8.6, bold: true)),
                    if (buyer.details.isNotEmpty)
                      pw.Text(
                        buyer.details.join('  |  '),
                        style: kit.text(7.4),
                      ),
                  ],
                ),
        ),
        pw.SizedBox(width: kit.size(14)),
        pw.Expanded(
          flex: 3,
          child: pw.Wrap(
            spacing: kit.size(14),
            runSpacing: kit.size(2),
            children: [
              for (final f in view.meta)
                pw.SizedBox(
                  width: kit.size(118),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        f.label,
                        style: kit.text(6.6, color: PageTones.muted),
                      ),
                      pw.Text(
                        kit.metaValue(f),
                        style: kit.text(
                          7.6,
                          bold: f.kind == InvoiceFieldKind.number,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
