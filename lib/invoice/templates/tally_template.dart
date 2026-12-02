import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'invoice_template.dart';
import 'page_boxes.dart';
import 'page_blocks.dart';
import 'page_kit.dart';
import 'page_table.dart';

/// A ruled grid like a Tally-printed invoice: every block in bordered
/// cells, item rows without rules between them, taxes added under the
/// taxable amounts, "E. & O.E.", HSN summary, declaration and
/// "for SHOP / Authorised Signatory". Black and grey; the theme colour only
/// tints the title.
class TallyTemplate extends PageTemplate {
  const TallyTemplate();

  @override
  String get id => 'tally';

  @override
  String get displayName => 'Tally style';

  @override
  String get description =>
      'Ruled grid like a Tally invoice, with declaration and HSN summary';

  @override
  bool get usesThemeColor => false;

  static String _declaration(InvoiceView view) =>
      'We declare that this '
      '${view.document.isCreditNote ? 'credit note' : 'invoice'} shows the '
      'actual price of the goods described and that all particulars are '
      'true and correct.';

  @override
  pw.Page buildPage(InvoiceView view, PageSpec spec, InvoiceTheme theme) {
    final kit = PageKit(
      view,
      spec,
      PageTones.of(theme, fallback: PageTones.ink),
    );
    final style = PageTableStyle(
      columnRules: true,
      gridColor: PageTones.faint,
      fontSize: 7.8,
      headerSize: 7.4,
      padX: 3.5,
      padY: 2.6,
    );
    return pw.MultiPage(
      pageFormat: spec.format,
      margin: pw.EdgeInsets.all(spec.margin),
      build: (_) => [
        kit.copyLabel(),
        if (view.showTitle)
          pw.Padding(
            padding: pw.EdgeInsets.only(bottom: kit.size(5)),
            child: pw.Center(
              child: kit.title(points: 13, align: pw.CrossAxisAlignment.center),
            ),
          ),
        _header(kit),
        _parties(kit),
        if (view.isVoid) kit.voidBanner(),
        _items(kit, style),
        _words(kit),
        if (view.hsnSummary != null) ...[
          pw.SizedBox(height: kit.size(6)),
          pageHsnTable(
            kit,
            view.hsnSummary!,
            style: PageTableStyle(
              grid: true,
              gridColor: PageTones.faint,
              fontSize: 7.4,
              headerSize: 7,
              padX: 3,
              padY: 2.4,
            ),
          ),
        ],
        pw.SizedBox(height: kit.size(6)),
        _closing(kit),
        pw.SizedBox(height: kit.size(4)),
        pw.Center(
          child: pw.Text(
            view.footerText ?? 'This is a computer generated invoice',
            style: kit.text(7, color: PageTones.muted),
          ),
        ),
      ],
    );
  }

  pw.Widget _header(PageKit kit) {
    final view = kit.view;
    final seller = view.seller;
    final hasLogo = PageKit.image(view.logo) != null;
    final sellerCell = pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (hasLogo) ...[kit.logo(42), pw.SizedBox(width: kit.size(6))],
        pw.Expanded(
          child: seller == null
              ? pw.SizedBox()
              : pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (seller.name != null)
                      pw.Text(seller.name!, style: kit.text(10.5, bold: true)),
                    for (final line in seller.details)
                      pw.Text(line, style: kit.text(7.6)),
                  ],
                ),
        ),
      ],
    );
    final fields = [for (final f in view.meta) (f.label, kit.metaValue(f))];
    return boxRow(
      kit,
      [sellerCell, fieldGrid(kit, fields)],
      flex: const [1.15, 1],
      pads: const [5, 0],
      top: true,
    );
  }

  pw.Widget _parties(PageKit kit) {
    final buyer = kit.view.buyer;
    final consignee = kit.view.consignee;
    if (buyer == null && consignee == null) return pw.SizedBox();
    return boxRow(kit, pad: 5, [
      if (consignee != null)
        kit.party(consignee, heading: 'Consignee (Ship to)', nameSize: 8.6),
      if (buyer != null)
        kit.party(buyer, heading: 'Buyer (Bill to)', nameSize: 8.6),
    ]);
  }

  static const _taxKinds = {
    InvoiceColumnKind.cgst,
    InvoiceColumnKind.sgst,
    InvoiceColumnKind.igst,
    InvoiceColumnKind.cess,
    InvoiceColumnKind.amount,
  };

  static const _labels = {
    InvoiceColumnKind.serial: 'Sl',
    InvoiceColumnKind.item: 'Description of Goods',
    InvoiceColumnKind.quantity: 'Quantity',
    InvoiceColumnKind.unit: 'per',
    InvoiceColumnKind.taxable: 'Amount',
  };

  pw.Widget _items(PageKit kit, PageTableStyle style) {
    final view = kit.view;
    final table = view.taxTable;
    // GST: taxable amounts per line, taxes added below. Else the standard
    // columns, with discount and round off below.
    final keep = <int>[
      if (table != null)
        for (final (i, c) in table.columns.indexed)
          if (!_taxKinds.contains(c.kind)) i,
    ];
    final columns = table == null
        ? view.columns
        : [for (final i in keep) table.columns[i]];
    final rows = table == null
        ? view.rows
        : [
            for (final row in table.rows) [for (final i in keep) row[i]],
          ];
    final hasSplit = view.totals.any(
      (t) =>
          t.kind == InvoiceTotalKind.cgst ||
          t.kind == InvoiceTotalKind.sgst ||
          t.kind == InvoiceTotalKind.igst,
    );
    final added = table == null
        ? {InvoiceTotalKind.discount, InvoiceTotalKind.roundOff}
        : {
            InvoiceTotalKind.cgst,
            InvoiceTotalKind.sgst,
            InvoiceTotalKind.igst,
            InvoiceTotalKind.cess,
            InvoiceTotalKind.roundOff,
            if (!hasSplit) InvoiceTotalKind.gstTotal,
          };
    final grand = view.grandTotal;
    return pageTable(
      kit,
      columns: [
        for (final c in columns)
          InvoiceColumn(
            c.kind,
            kit.compact && c.kind == InvoiceColumnKind.quantity
                ? 'Qty'
                : _labels[c.kind] ?? c.label,
          ),
      ],
      rows: rows,
      style: style,
      maxA5Columns: 7,
      trailers: [
        for (final t in view.totals)
          if (added.contains(t.kind)) PageTableTrailer(t.label, t.text),
        if (grand != null) PageTableTrailer('Total', grand.text, bold: true),
      ],
    );
  }

  pw.Widget _words(PageKit kit) {
    final view = kit.view;
    return boxRow(
      kit,
      pad: 5,
      [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (view.amountInWords != null) ...[
              pw.Text(
                'Amount Chargeable (in words)',
                style: kit.text(6.8, color: PageTones.muted),
              ),
              pw.Text(view.amountInWords!, style: kit.text(8, bold: true)),
            ],
            if (view.payment.lines.isNotEmpty) ...[
              pw.SizedBox(height: kit.size(4)),
              kit.paymentLines(),
            ],
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('E. & O.E.', style: kit.text(7, color: PageTones.muted)),
          ],
        ),
      ],
      flex: const [4, 1],
    );
  }

  pw.Widget _closing(PageKit kit) {
    final view = kit.view;
    final left = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (view.payment.bankDetails != null && view.document.showsBalance)
          pw.Padding(
            padding: pw.EdgeInsets.only(bottom: kit.size(5)),
            child: kit.bank(),
          ),
        if (view.notes != null)
          pw.Padding(
            padding: pw.EdgeInsets.only(bottom: kit.size(5)),
            child: pw.Text('Notes: ${view.notes}', style: kit.text(7.6)),
          ),
        pw.Text('Declaration', style: kit.text(7, bold: true)),
        pw.Text(_declaration(view), style: kit.text(7)),
        if (view.termsText != null) ...[
          pw.SizedBox(height: kit.size(3)),
          pw.Text(view.termsText!, style: kit.text(7)),
        ],
      ],
    );
    return boxRow(
      kit,
      pad: 5,
      top: true,
      [
        left,
        if (view.payment.upi != null) pw.Center(child: kit.upiQr(side: 60)),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [kit.signatory(width: 150)],
        ),
      ],
      flex: view.payment.upi != null ? const [1.7, 0.8, 1] : const [1.7, 1],
    );
  }
}
