import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';

// Classic template: item table, totals, HSN summary and payment block.

pw.TableColumnWidth _width(InvoiceColumnKind kind, bool compact) =>
    switch (kind) {
      InvoiceColumnKind.serial => const pw.FixedColumnWidth(24),
      InvoiceColumnKind.item => pw.FlexColumnWidth(compact ? 2.0 : 2.6),
      InvoiceColumnKind.hsn => const pw.FlexColumnWidth(0.8),
      InvoiceColumnKind.quantity => const pw.FlexColumnWidth(0.75),
      InvoiceColumnKind.mrp => const pw.FlexColumnWidth(0.85),
      InvoiceColumnKind.rate => const pw.FlexColumnWidth(0.9),
      InvoiceColumnKind.discount => const pw.FlexColumnWidth(0.95),
      InvoiceColumnKind.gstPercent => const pw.FlexColumnWidth(0.65),
      InvoiceColumnKind.gstAmount => const pw.FlexColumnWidth(0.85),
      InvoiceColumnKind.amount => pw.FlexColumnWidth(compact ? 1.2 : 0.95),
      // Tax-invoice table columns; Classic draws the standard columns only.
      _ => const pw.FlexColumnWidth(0.9),
    };

pw.Alignment _alignment(InvoiceColumnKind kind) => switch (kind) {
  InvoiceColumnKind.serial => pw.Alignment.center,
  InvoiceColumnKind.item => pw.Alignment.centerLeft,
  _ => pw.Alignment.centerRight,
};

pw.Widget classicItemsTable(InvoiceView view, {required bool compact}) {
  final columns = view.columns;
  if (columns.isEmpty) return pw.SizedBox();
  return pw.TableHelper.fromTextArray(
    headers: [for (final column in columns) column.label],
    data: view.rows,
    border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
    headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
    headerStyle: pw.TextStyle(
      fontWeight: pw.FontWeight.bold,
      fontSize: compact ? 7 : 9,
    ),
    cellStyle: pw.TextStyle(fontSize: compact ? 7 : 8.5),
    cellAlignment: pw.Alignment.centerLeft,
    headerAlignment: pw.Alignment.centerLeft,
    cellAlignments: {
      for (final entry in columns.asMap().entries)
        entry.key: _alignment(entry.value.kind),
    },
    columnWidths: {
      for (final entry in columns.asMap().entries)
        entry.key: _width(entry.value.kind, compact),
    },
    cellPadding: compact
        ? const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4)
        : const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
  );
}

pw.Widget classicTotals(InvoiceView view) {
  final rows = <pw.Widget>[
    for (final line in view.totals) ...[
      if (line.style == InvoiceTotalStyle.grand) pw.Divider(),
      _totalRow(line),
    ],
    if (view.mrpSavingText != null)
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 4),
        child: pw.Text(
          view.mrpSavingText!,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
      ),
  ];
  if (rows.isEmpty) return pw.SizedBox();
  return pw.Align(
    alignment: pw.Alignment.centerRight,
    child: pw.SizedBox(width: 260, child: pw.Column(children: rows)),
  );
}

pw.Widget _totalRow(InvoiceTotalLine line) {
  final bold = line.style == InvoiceTotalStyle.grand;
  final style = pw.TextStyle(
    fontSize: bold ? 12 : 9,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    color: line.style == InvoiceTotalStyle.muted ? PdfColors.grey700 : null,
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      children: [
        pw.Expanded(child: pw.Text(line.label, style: style)),
        pw.Text(line.text, style: style),
      ],
    ),
  );
}

pw.Widget classicHsnSummary(InvoiceTable table, {required bool compact}) {
  // A Container (not a spanning Column) moves the heading and table to the
  // next page together instead of leaving the heading behind.
  return pw.Container(
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'HSN/SAC Summary',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
        ),
        pw.SizedBox(height: 4),
        pw.TableHelper.fromTextArray(
          headers: table.headers,
          data: table.rows,
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
          headerStyle: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: compact ? 7 : 8,
          ),
          cellStyle: pw.TextStyle(fontSize: compact ? 7 : 8),
          cellAlignment: pw.Alignment.centerRight,
          cellAlignments: {0: pw.Alignment.centerLeft},
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 3,
          ),
        ),
      ],
    ),
  );
}

pw.Widget classicPayment(InvoiceView view) {
  final payment = view.payment;
  if (!view.document.showsBalance) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [for (final line in payment.lines) _kv(line)],
    );
  }
  if (payment.isEmpty) return pw.SizedBox();
  final bank = payment.bankDetails;
  final upi = payment.upi;
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            for (final line in payment.lines) _kv(line),
            if (bank != null) ...[
              pw.SizedBox(height: 6),
              pw.Text(
                'Bank details',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 8.5,
                ),
              ),
              pw.Text(bank, style: const pw.TextStyle(fontSize: 8)),
            ],
          ],
        ),
      ),
      if (upi != null)
        pw.Column(
          children: [
            pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: upi.link,
              width: 84,
              height: 84,
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              upi.caption,
              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(upi.upiId, style: const pw.TextStyle(fontSize: 7)),
          ],
        ),
    ],
  );
}

pw.Widget _kv(InvoiceKeyValue line) {
  final style = pw.TextStyle(
    fontSize: 9,
    fontWeight: line.bold ? pw.FontWeight.bold : pw.FontWeight.normal,
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1),
    child: pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.SizedBox(width: 70, child: pw.Text(line.label, style: style)),
        pw.Text(line.value, style: style),
      ],
    ),
  );
}
