import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'page_columns.dart';
import 'page_kit.dart';

export 'page_columns.dart';

pw.Alignment _align(InvoiceColumnKind kind) => switch (kind) {
  InvoiceColumnKind.serial => pw.Alignment.center,
  InvoiceColumnKind.hsn ||
  InvoiceColumnKind.unit ||
  InvoiceColumnKind.gstPercent => pw.Alignment.center,
  InvoiceColumnKind.item => pw.Alignment.centerLeft,
  _ => pw.Alignment.centerRight,
};

pw.TextAlign _textAlign(InvoiceColumnKind kind) => switch (_align(kind)) {
  pw.Alignment.centerLeft => pw.TextAlign.left,
  pw.Alignment.center => pw.TextAlign.center,
  _ => pw.TextAlign.right,
};

/// A table that breaks across pages and repeats its header row. Numbers
/// are right-aligned; [rates] put a small rate before a tax amount; a
/// [totals] row closes the table in bold. On A5 the lowest-priority columns
/// drop out (see [keptColumns]); a dropped Unit joins the quantity.
pw.Widget pageTable(
  PageKit kit, {
  required List<InvoiceColumn> columns,
  required List<List<String>> rows,
  required PageTableStyle style,
  List<List<String?>>? rates,
  List<String>? totals,
  List<PageTableTrailer> trailers = const [],
  int maxA5Columns = 8,
  List<InvoiceColumnKind> dropOrder = pageA5DropOrder,

  /// Relative widths, used only for tables without an item column.
  Map<InvoiceColumnKind, double> flex = pageColumnFlex,

  /// Kinds never shown on any paper (a hidden Unit joins the quantity).
  Set<InvoiceColumnKind> hide = const {},
}) {
  if (columns.isEmpty) return pw.SizedBox();
  final keep = keptColumns(
    columns,
    compact: kit.compact,
    maxColumns: maxA5Columns,
    dropOrder: dropOrder,
    hide: hide,
  );
  final qty = columns.indexWhere((c) => c.kind == InvoiceColumnKind.quantity);
  final unit = columns.indexWhere((c) => c.kind == InvoiceColumnKind.unit);
  final joinUnit = qty >= 0 && unit >= 0 && !keep.contains(unit);

  String cell(List<String> row, int i) {
    if (i == qty && joinUnit) return '${row[qty]} ${row[unit]}'.trim();
    return row[i];
  }

  final pad = pw.EdgeInsets.symmetric(
    horizontal: kit.size(style.padX),
    vertical: kit.size(style.padY),
  );
  pw.Widget box(
    String value,
    InvoiceColumnKind kind, {
    bool bold = false,
    bool header = false,
    String? rate,
  }) {
    final textStyle = header
        ? kit.text(style.headerSize, bold: true)
        : kit.text(style.fontSize, bold: bold);
    final shown = header && style.upperCaseHeader ? value.toUpperCase() : value;
    final main = pw.Text(shown, textAlign: _textAlign(kind), style: textStyle);
    return pw.Container(
      padding: pad,
      alignment: _align(kind),
      child: rate == null
          ? main
          : pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  rate,
                  style: kit.text(style.fontSize * 0.8, color: PageTones.muted),
                ),
                pw.SizedBox(width: kit.size(3)),
                main,
              ],
            ),
    );
  }

  final rule = pw.BorderSide(color: PageTones.hairline, width: 0.5);
  final strong = pw.BorderSide(color: style.gridColor, width: 0.6);
  final ruled = style.grid || style.columnRules;
  final labelAt = keep.indexWhere(
    (i) => columns[i].kind == InvoiceColumnKind.item,
  );
  final valueAt = keep.indexWhere(
    (i) => columns[i].kind == InvoiceColumnKind.amount,
  );
  pw.TableRow trailer(PageTableTrailer t, bool first) => pw.TableRow(
    decoration: first ? pw.BoxDecoration(border: pw.Border(top: strong)) : null,
    children: [
      for (var k = 0; k < keep.length; k++)
        k == (labelAt < 0 ? 0 : labelAt)
            ? pw.Container(
                padding: pad,
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  t.label,
                  textAlign: pw.TextAlign.right,
                  style: kit.text(style.fontSize, bold: t.bold),
                ),
              )
            : k == (valueAt < 0 ? keep.length - 1 : valueAt)
            ? box(t.value, InvoiceColumnKind.amount, bold: t.bold)
            : pw.SizedBox(),
    ],
  );
  final body = <pw.TableRow>[
    for (var r = 0; r < rows.length; r++)
      pw.TableRow(
        verticalAlignment: pw.TableCellVerticalAlignment.middle,
        decoration: pw.BoxDecoration(
          color: style.zebra != null && r.isOdd ? style.zebra : null,
          border: !ruled && style.rowRules ? pw.Border(bottom: rule) : null,
        ),
        children: [
          for (final i in keep)
            box(cell(rows[r], i), columns[i].kind, rate: rates?[r][i]),
        ],
      ),
  ];

  return pw.Table(
    border: style.grid
        ? pw.TableBorder.all(color: style.gridColor, width: 0.6)
        : style.columnRules
        ? pw.TableBorder(
            left: strong,
            right: strong,
            top: strong,
            bottom: strong,
            verticalInside: strong,
          )
        : null,
    // With an item column, every other column takes its content width (so
    // numbers and 'qty unit' never wrap) and the item name takes the rest.
    columnWidths: {
      for (var k = 0; k < keep.length; k++)
        k: labelAt < 0
            ? pw.FlexColumnWidth(flex[columns[keep[k]].kind] ?? 1)
            : k == labelAt
            ? const pw.FlexColumnWidth(1)
            : const pw.IntrinsicColumnWidth(),
    },
    children: [
      pw.TableRow(
        repeat: true,
        verticalAlignment: pw.TableCellVerticalAlignment.middle,
        decoration: pw.BoxDecoration(
          color: style.headerFill,
          border: style.grid
              ? null
              : style.columnRules
              ? pw.Border(bottom: strong)
              : const pw.Border(
                  top: pw.BorderSide(color: PageTones.rule, width: 0.8),
                  bottom: pw.BorderSide(color: PageTones.rule, width: 0.8),
                ),
        ),
        children: [
          for (final i in keep)
            box(columns[i].label, columns[i].kind, header: true),
        ],
      ),
      ...body,
      for (final (n, t) in trailers.indexed) trailer(t, n == 0 || t.bold),
      if (totals != null)
        pw.TableRow(
          verticalAlignment: pw.TableCellVerticalAlignment.middle,
          decoration: pw.BoxDecoration(
            color: style.headerFill,
            border: style.grid
                ? null
                : style.columnRules
                ? pw.Border(top: strong)
                : const pw.Border(
                    bottom: pw.BorderSide(color: PageTones.rule, width: 0.8),
                  ),
          ),
          children: [
            for (final i in keep) box(totals[i], columns[i].kind, bold: true),
          ],
        ),
    ],
  );
}

/// The HSN/SAC summary as a table, headed by [heading].
pw.Widget pageHsnTable(
  PageKit kit,
  InvoiceTable table, {
  required PageTableStyle style,
  String heading = 'HSN/SAC Summary',
}) {
  final columns = [
    for (final (i, header) in table.headers.indexed)
      InvoiceColumn(
        i == 0 ? InvoiceColumnKind.hsn : InvoiceColumnKind.amount,
        header,
      ),
  ];
  // A Container keeps the heading with the table across a page break.
  return pw.Container(
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        kit.label(heading),
        pw.SizedBox(height: kit.size(3)),
        pageTable(
          kit,
          columns: columns,
          rows: table.rows,
          style: style,
          maxA5Columns: 99,
          flex: const {},
        ),
      ],
    ),
  );
}
