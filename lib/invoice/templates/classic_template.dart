import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'classic_sections.dart';
import 'classic_tables.dart';
import 'invoice_template.dart';
import 'storely_mark.dart';

/// Storely's original invoice: header with logo and title, seller and buyer
/// boxes, a details strip, a bordered item table, totals, HSN summary,
/// payment with UPI QR, notes and footer. Black and grey by design; a theme
/// colour only tints the title.
class ClassicTemplate extends PageTemplate {
  const ClassicTemplate();

  @override
  String get id => 'classic';

  @override
  String get displayName => 'Classic';

  @override
  String get description => 'Storely\'s original invoice with bordered boxes';

  @override
  bool get usesThemeColor => false;

  @override
  pw.Page buildPage(InvoiceView view, PageSpec spec, InvoiceTheme theme) {
    final compact = spec.compact;
    return pw.MultiPage(
      pageFormat: spec.format,
      margin: pageMargins(view, spec.margin),
      footer: pageFooter(view, spec),
      build: (context) => [
        if (view.copyLabel != null)
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Text(
                view.copyLabel!,
                style: pw.TextStyle(
                  fontSize: 7.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        classicHeader(view, theme),
        if (view.voidLabel != null) ...[
          pw.SizedBox(height: 8),
          classicVoidBanner(view.voidLabel!),
        ],
        if (view.showHeader) pw.SizedBox(height: 10),
        classicPartyBlock(view),
        pw.SizedBox(height: 10),
        classicMeta(view, compact: compact),
        pw.SizedBox(height: 16),
        classicItemsTable(view, compact: compact),
        pw.SizedBox(height: 14),
        classicTotals(view),
        if (view.amountInWords != null) ...[
          pw.SizedBox(height: 6),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              view.amountInWords!,
              textAlign: pw.TextAlign.right,
              style: const pw.TextStyle(
                fontSize: 8.5,
                color: PdfColors.grey800,
              ),
            ),
          ),
        ],
        if (view.hsnSummary != null) ...[
          pw.SizedBox(height: 12),
          classicHsnSummary(view.hsnSummary!, compact: compact),
        ],
        pw.SizedBox(height: 14),
        classicPayment(view),
        if (view.notes != null) ...[
          pw.SizedBox(height: 10),
          classicNotes(view.notes!),
        ],
        pw.SizedBox(height: 14),
        classicFooter(view),
      ],
    );
  }
}
