import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'invoice_template.dart';

// Classic template: header, party boxes, details strip, notes and footer.

pw.MemoryImage? classicImage(Uint8List? bytes) {
  if (bytes == null) return null;
  try {
    return pw.MemoryImage(bytes);
  } catch (_) {
    return null;
  }
}

pw.Widget classicHeader(InvoiceView view, InvoiceTheme theme) {
  if (!view.showHeader) return pw.SizedBox();
  final logo = classicImage(view.logo);
  final legend = view.document.legend;
  return pw.Container(
    padding: const pw.EdgeInsets.only(bottom: 10),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey500)),
    ),
    child: pw.Row(
      children: [
        pw.SizedBox(
          width: 64,
          child: logo == null
              ? pw.SizedBox()
              : pw.SizedBox(
                  width: 48,
                  height: 48,
                  child: pw.Image(logo, fit: pw.BoxFit.contain),
                ),
        ),
        pw.Expanded(
          child: view.showTitle
              ? pw.Column(
                  children: [
                    pw.Text(
                      view.document.title,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: theme.accent,
                      ),
                    ),
                    if (legend != null) ...[
                      pw.SizedBox(height: 3),
                      pw.Text(
                        legend,
                        textAlign: pw.TextAlign.center,
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                    ],
                  ],
                )
              : pw.SizedBox(),
        ),
        pw.SizedBox(width: 64),
      ],
    ),
  );
}

pw.Widget classicVoidBanner(String label) {
  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.red800, width: 1.5),
      borderRadius: pw.BorderRadius.circular(3),
    ),
    child: pw.Text(
      label,
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.red800,
      ),
    ),
  );
}

pw.Widget classicPartyBlock(InvoiceView view) {
  final seller = view.seller;
  final buyer = view.buyer;
  if (seller == null && buyer == null) return pw.SizedBox();
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      if (seller != null) pw.Expanded(child: _infoBox(seller)),
      if (seller != null && buyer != null) pw.SizedBox(width: 10),
      if (buyer != null) pw.Expanded(child: _infoBox(buyer)),
    ],
  );
}

pw.Widget _infoBox(InvoiceParty party) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          party.heading,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
        ),
        pw.SizedBox(height: 5),
        ...party.lines.map(
          (line) => pw.Text(line, style: const pw.TextStyle(fontSize: 9)),
        ),
      ],
    ),
  );
}

pw.Widget classicMeta(InvoiceView view, {required bool compact}) {
  if (view.meta.isEmpty) return pw.SizedBox();
  return pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: pw.BoxDecoration(
      color: PdfColors.grey100,
      border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Row(
      children: [
        for (final field in view.meta)
          _metaCell(
            field.label,
            compact && field.kind == InvoiceFieldKind.date
                ? view.dateTextShort
                : field.value,
          ),
      ],
    ),
  );
}

pw.Widget _metaCell(String label, String value) {
  return pw.Expanded(
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label.toUpperCase(),
          style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
      ],
    ),
  );
}

pw.Widget classicNotes(String notes) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        'Notes',
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5),
      ),
      pw.SizedBox(height: 2),
      pw.Text(notes, style: const pw.TextStyle(fontSize: 8.5)),
    ],
  );
}

pw.Widget classicFooter(InvoiceView view) {
  final signature = classicImage(view.signature);
  final footerText = view.footerText;
  final terms = view.termsText;
  if (footerText == null && signature == null && terms == null) {
    return pw.SizedBox();
  }
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Divider(color: PdfColors.grey400),
      if (terms != null) ...[
        pw.SizedBox(height: 6),
        pw.Text(
          'Terms & Conditions',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5),
        ),
        pw.SizedBox(height: 2),
        pw.Text(terms, style: const pw.TextStyle(fontSize: 8)),
      ],
      if (footerText != null) ...[
        pw.SizedBox(height: 8),
        pw.Text(
          footerText,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
        ),
      ],
      if (signature != null) ...[
        pw.SizedBox(height: 18),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Column(
            children: [
              pw.SizedBox(
                width: 120,
                height: 48,
                child: pw.Image(signature, fit: pw.BoxFit.contain),
              ),
              pw.Container(width: 120, height: 0.5, color: PdfColors.grey600),
              pw.SizedBox(height: 4),
              pw.Text(
                'Authorised signature',
                style: const pw.TextStyle(fontSize: 8),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}
