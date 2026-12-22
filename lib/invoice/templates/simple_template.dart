import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'invoice_template.dart';
import 'page_blocks.dart';
import 'page_kit.dart';
import 'page_table.dart';
import 'storely_mark.dart';

/// A minimal invoice: no boxes or fills, thin rules and generous white
/// space. The theme colour draws the title and one rule under the header.
class SimpleTemplate extends PageTemplate {
  const SimpleTemplate();

  @override
  String get id => 'simple';

  @override
  String get displayName => 'Simple';

  @override
  String get description => 'Minimal layout with thin rules and white space';

  @override
  bool get usesThemeColor => true;

  @override
  pw.Page buildPage(InvoiceView view, PageSpec spec, InvoiceTheme theme) {
    final kit = PageKit(
      view,
      spec,
      PageTones.of(theme, fallback: PageTones.ink),
    );
    const style = PageTableStyle(
      fontSize: 8.2,
      headerSize: 7,
      padX: 4,
      padY: 5,
      upperCaseHeader: true,
    );
    final gap = pw.SizedBox(height: kit.size(18));
    final table = view.taxTable;
    return pw.MultiPage(
      pageFormat: spec.format,
      margin: pageMargins(view, spec.margin * 1.25),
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
        pw.SizedBox(height: kit.size(12)),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  kit.amountInWords(),
                  if (view.amountInWords != null)
                    pw.SizedBox(height: kit.size(10)),
                  kit.paymentLines(),
                ],
              ),
            ),
            pw.SizedBox(width: kit.size(30)),
            kit.totals(width: 200),
          ],
        ),
        if (view.hsnSummary != null) ...[
          gap,
          pageHsnTable(kit, view.hsnSummary!, style: style.copyWithFont(7.4)),
        ],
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
                    pw.SizedBox(height: kit.size(10)),
                  kit.remarks(),
                ],
              ),
            ),
            if (view.payment.upi != null) ...[
              pw.SizedBox(width: kit.size(12)),
              kit.upiQr(side: 64),
            ],
            pw.SizedBox(width: kit.size(18)),
            kit.signatory(width: 140),
          ],
        ),
      ],
    );
  }

  pw.Widget _header(PageKit kit) {
    final view = kit.view;
    final seller = view.seller;
    return pw.Container(
      padding: pw.EdgeInsets.only(bottom: kit.size(10)),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: kit.tones.accent, width: 1),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (view.showTitle) ...[
                  kit.title(points: 9.5, color: kit.tones.accentInk),
                  pw.SizedBox(height: kit.size(6)),
                ],
                if (seller?.name != null)
                  pw.Text(seller!.name!, style: kit.text(15, bold: true)),
                if (seller != null)
                  for (final line in seller.details)
                    pw.Padding(
                      padding: pw.EdgeInsets.only(top: kit.size(1.5)),
                      child: pw.Text(
                        line,
                        style: kit.text(7.8, color: PageTones.muted),
                      ),
                    ),
              ],
            ),
          ),
          kit.logo(52),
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
          child: buyer == null
              ? pw.SizedBox()
              : kit.party(buyer, heading: 'Bill to'),
        ),
        pw.SizedBox(width: kit.size(24)),
        pw.Expanded(child: kit.metaRows(labelWidth: 72)),
      ],
    );
  }
}
