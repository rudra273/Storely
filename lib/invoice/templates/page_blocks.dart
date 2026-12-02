import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'page_kit.dart';

/// Totals, payment, remarks and signatory blocks shared by the newer page
/// templates.
extension PageBlocks on PageKit {
  /// Totals as label / amount rows; the grand total bold and larger.
  pw.Widget totals({
    double width = 230,
    bool ruleAboveGrand = true,
    PdfColor? grandFill,
  }) {
    final rows = <pw.Widget>[];
    for (final line in view.totals) {
      final grand = line.style == InvoiceTotalStyle.grand;
      final muted = line.style == InvoiceTotalStyle.muted;
      final style = grand
          ? text(10.5, bold: true)
          : text(8.2, color: muted ? PageTones.muted : PageTones.ink);
      final row = pw.Row(
        children: [
          pw.Expanded(child: pw.Text(line.label, style: style)),
          pw.Text(line.text, style: style),
        ],
      );
      rows.add(
        grand
            ? pw.Container(
                margin: pw.EdgeInsets.only(top: size(3)),
                padding: pw.EdgeInsets.symmetric(
                  vertical: size(4),
                  horizontal: grandFill == null ? 0 : size(6),
                ),
                decoration: pw.BoxDecoration(
                  color: grandFill,
                  border: ruleAboveGrand
                      ? const pw.Border(
                          top: pw.BorderSide(color: PageTones.rule, width: 0.8),
                        )
                      : null,
                ),
                child: row,
              )
            : pw.Padding(
                padding: pw.EdgeInsets.symmetric(vertical: size(1.5)),
                child: row,
              ),
      );
    }
    if (view.mrpSavingText != null) {
      rows.add(
        pw.Padding(
          padding: pw.EdgeInsets.only(top: size(3)),
          child: pw.Text(view.mrpSavingText!, style: text(7.8, bold: true)),
        ),
      );
    }
    if (rows.isEmpty) return pw.SizedBox();
    return pw.SizedBox(
      width: size(width),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }

  pw.Widget amountInWords() {
    final words = view.amountInWords;
    if (words == null) return pw.SizedBox();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        label('Amount in words'),
        pw.SizedBox(height: size(2)),
        pw.Text(words, style: text(8, bold: true)),
      ],
    );
  }

  /// Paid / balance due (or how a credit note was settled).
  pw.Widget paymentLines() {
    final lines = view.payment.lines;
    if (lines.isEmpty) return pw.SizedBox();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          pw.Padding(
            padding: pw.EdgeInsets.symmetric(vertical: size(1)),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: size(64),
                  child: pw.Text(
                    line.label,
                    style: text(8, color: PageTones.muted),
                  ),
                ),
                pw.Expanded(
                  child: pw.Text(line.value, style: text(8, bold: line.bold)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  pw.Widget bank() {
    final bank = view.payment.bankDetails;
    if (bank == null || !view.document.showsBalance) return pw.SizedBox();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        label('Bank details'),
        pw.SizedBox(height: size(2)),
        pw.Text(bank, style: text(7.8)),
      ],
    );
  }

  /// UPI QR with its caption, or nothing.
  pw.Widget upiQr({double side = 72}) {
    final upi = view.payment.upi;
    if (upi == null) return pw.SizedBox();
    return pw.Column(
      children: [
        pw.BarcodeWidget(
          barcode: pw.Barcode.qrCode(),
          data: upi.link,
          width: size(side),
          height: size(side),
        ),
        pw.SizedBox(height: size(3)),
        pw.Text(upi.caption, style: text(7.2, bold: true)),
        pw.Text(upi.upiId, style: text(6.5, color: PageTones.muted)),
      ],
    );
  }

  /// Notes, terms and footer text, stacked.
  pw.Widget remarks() {
    final notes = view.notes;
    final terms = view.termsText;
    final footer = view.footerText;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (notes != null) ...[
          label('Notes'),
          pw.SizedBox(height: size(2)),
          pw.Text(notes, style: text(7.8)),
          pw.SizedBox(height: size(6)),
        ],
        if (terms != null) ...[
          label('Terms & conditions'),
          pw.SizedBox(height: size(2)),
          pw.Text(terms, style: text(7.2, color: PageTones.muted)),
          pw.SizedBox(height: size(6)),
        ],
        if (footer != null) pw.Text(footer, style: text(8.5, bold: true)),
      ],
    );
  }

  bool get hasRemarks =>
      view.notes != null || view.termsText != null || view.footerText != null;

  /// 'for SHOP NAME', signature (or space to sign), 'Authorised Signatory'.
  pw.Widget signatory({double width = 150}) {
    final signature = PageKit.image(view.signature);
    return pw.SizedBox(
      width: size(width),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            'for ${view.shopName}',
            textAlign: pw.TextAlign.right,
            style: text(8, bold: true),
          ),
          pw.SizedBox(
            height: size(40),
            child: signature == null
                ? null
                : pw.Image(signature, fit: pw.BoxFit.contain),
          ),
          pw.Text(
            'Authorised Signatory',
            style: text(7.5, color: PageTones.muted),
          ),
        ],
      ),
    );
  }
}
