import 'package:pdf/widgets.dart' as pw;

import 'page_kit.dart';

/// One row of bordered cells. Stacked rows share borders: only the first
/// ([top]) draws its top edge, so the stack reads as one ruled grid.
pw.Widget boxRow(
  PageKit kit,
  List<pw.Widget> cells, {
  List<double>? flex,
  bool top = false,
  double pad = 6,

  /// Per-cell padding (0 for a cell holding its own ruled grid).
  List<double>? pads,
}) {
  final side = pw.BorderSide(color: PageTones.rule, width: 0.6);
  return pw.Table(
    border: pw.TableBorder(
      left: side,
      right: side,
      bottom: side,
      top: top ? side : pw.BorderSide.none,
      verticalInside: side,
    ),
    columnWidths: {
      for (var i = 0; i < cells.length; i++)
        i: pw.FlexColumnWidth(flex == null ? 1 : flex[i]),
    },
    children: [
      pw.TableRow(
        children: [
          for (final (i, cell) in cells.indexed)
            pw.Padding(
              padding: pw.EdgeInsets.all(kit.size(pads?[i] ?? pad)),
              child: cell,
            ),
        ],
      ),
    ],
  );
}

/// Label / value cells in a ruled grid, [perRow] to a row, drawn without
/// an outer border so it sits flush inside a [boxRow] cell (padding 0).
pw.Widget fieldGrid(
  PageKit kit,
  List<(String, String)> fields, {
  int perRow = 2,
}) {
  if (fields.isEmpty) return pw.SizedBox();
  final side = pw.BorderSide(color: PageTones.rule, width: 0.6);
  final rows = <List<(String, String)>>[];
  for (var i = 0; i < fields.length; i += perRow) {
    rows.add(fields.sublist(i, (i + perRow).clamp(0, fields.length)));
  }
  return pw.Table(
    border: pw.TableBorder(horizontalInside: side, verticalInside: side),
    children: [
      for (final row in rows)
        pw.TableRow(
          children: [
            for (var c = 0; c < perRow; c++)
              pw.Padding(
                padding: pw.EdgeInsets.symmetric(
                  horizontal: kit.size(5),
                  vertical: kit.size(3.5),
                ),
                child: c < row.length
                    ? pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            row[c].$1,
                            style: kit.text(6.8, color: PageTones.muted),
                          ),
                          pw.SizedBox(height: kit.size(1)),
                          pw.Text(row[c].$2, style: kit.text(7.8, bold: true)),
                        ],
                      )
                    : pw.SizedBox(),
              ),
          ],
        ),
    ],
  );
}
