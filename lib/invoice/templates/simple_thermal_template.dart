import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../utils/money.dart';
import '../invoice_view.dart';
import 'invoice_template.dart';
import 'simple_thermal_escpos.dart';
import 'storely_mark.dart';

/// Storely's original receipt: shop header, item name then 'qty x rate' and
/// amount, tax lines, total, payment and UPI QR, notes and footer.
class SimpleThermalTemplate extends ThermalTemplate {
  const SimpleThermalTemplate();

  @override
  String get id => 'simple';

  @override
  String get displayName => 'Simple';

  @override
  String get description => 'Item, qty x rate and amount, with tax lines';

  @override
  List<int> buildEscPos(
    InvoiceView view,
    ThermalSpec spec,
    CapabilityProfile profile,
  ) => simpleEscPosReceipt(view, spec, profile);

  @override
  pw.Page buildPage(InvoiceView view, ThermalSpec spec) {
    final r = view.receipt;
    final small = spec.fontSize;
    pw.TextStyle style({bool bold = false, double? size}) => pw.TextStyle(
      fontSize: size ?? small,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    pw.Widget row(String l, String r, {bool bold = false}) => pw.Row(
      children: [
        pw.Expanded(
          child: pw.Text(l, style: style(bold: bold)),
        ),
        pw.Text(r, style: style(bold: bold)),
      ],
    );
    pw.Widget centered(String text, {bool bold = false, double? size}) =>
        pw.Text(
          text,
          textAlign: pw.TextAlign.center,
          style: style(bold: bold, size: size),
        );
    final discount = r.discount;
    final upi = r.upi;
    final qrSize = spec.widthMm * 0.55 * PdfPageFormat.mm;

    return pw.Page(
      pageFormat: spec.format,
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          if (view.copyLabel != null) ...[
            centered(view.copyLabel!, bold: true),
            pw.SizedBox(height: 2),
          ],
          centered(view.shopName, bold: true, size: small * 1.5),
          for (final line in r.shopLines) centered(line),
          pw.Divider(height: 6),
          centered(r.title, bold: true),
          if (r.isVoid)
            pw.Container(
              margin: const pw.EdgeInsets.symmetric(vertical: 2),
              padding: const pw.EdgeInsets.all(2),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.red800, width: 1),
              ),
              child: centered(view.voidLabel!, bold: true),
            ),
          pw.Text('No: ${view.rawNumber}', style: style()),
          if (view.document.againstNumber != null)
            pw.Text('Against: ${view.document.againstNumber}', style: style()),
          pw.Text(view.dateText, style: style()),
          if (r.hasGst) pw.Text(r.taxModeText, style: style()),
          pw.Text('Customer: ${r.customerName}', style: style()),
          pw.Divider(height: 6),
          for (final item in r.lines) ...[
            pw.Text(item.name, style: style(bold: true)),
            row(
              '  ${item.quantity} ${item.unit} x ${rupees(item.price)}',
              rupees(item.amount),
            ),
            if (item.discount != null)
              pw.Text(
                '  Disc: ${rupees(item.discount!)}',
                style: style(size: small * 0.9),
              ),
          ],
          pw.Divider(height: 6),
          for (final line in r.taxLines) row(line.label, rupees(line.amount)),
          if (discount != null)
            row(_discountLabel(discount), '-${rupees(discount.amount)}'),
          pw.SizedBox(height: 2),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  'TOTAL',
                  style: style(bold: true, size: small * 1.4),
                ),
              ),
              pw.Text(
                rupees(r.total),
                style: style(bold: true, size: small * 1.4),
              ),
            ],
          ),
          if (r.mrpSaved != null)
            centered('You saved ${rupees(r.mrpSaved!)} on MRP', bold: true),
          for (final line in r.paymentLines)
            row(line.label, rupees(line.amount), bold: line.bold),
          if (upi != null) ...[
            pw.SizedBox(height: 4),
            pw.Center(
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: upi.link,
                width: qrSize,
                height: qrSize,
              ),
            ),
            centered('Scan to pay ${rupees(upi.amount)}', bold: true),
          ],
          if (view.notes != null)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: pw.Text('Notes: ${view.notes}', style: style()),
            ),
          if (view.termsText != null)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: centered(view.termsText!, size: small * 0.9),
            ),
          if (view.footerText != null)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: centered(view.footerText!),
            ),
          if (view.storelyMark)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: storelyMark(spec.fontSize * 1.1, color: PdfColors.black),
            ),
        ],
      ),
    );
  }

  static String _discountLabel(ReceiptDiscount d) {
    if (d.amountOff != null) return 'Discount (${rupees(d.amountOff!)} off)';
    if (d.percent != null) {
      return 'Discount (${d.percent!.toStringAsFixed(0)}%)';
    }
    return 'Discount';
  }
}
