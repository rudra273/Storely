import 'package:pdf/pdf.dart';

import '../invoice_view.dart';
import 'page_kit.dart';

/// How a page template draws its tables.
class PageTableStyle {
  /// Fill behind the header row (text stays dark).
  final PdfColor? headerFill;

  /// Full grid (Advanced GST), else horizontal rules only.
  final bool grid;

  /// Outer box and column rules only, no rules between body rows (Tally).
  final bool columnRules;
  final PdfColor gridColor;

  /// Rule under every body row (when not a grid).
  final bool rowRules;

  /// Fill on every other body row.
  final PdfColor? zebra;
  final double fontSize;
  final double headerSize;
  final double padX;
  final double padY;
  final bool upperCaseHeader;

  const PageTableStyle({
    this.headerFill,
    this.grid = false,
    this.columnRules = false,
    this.gridColor = PageTones.rule,
    this.rowRules = true,
    this.zebra,
    this.fontSize = 8,
    this.headerSize = 7.2,
    this.padX = 4,
    this.padY = 4,
    this.upperCaseHeader = false,
  });

  /// The same style at [size] type with slightly tighter rows.
  PageTableStyle copyWithFont(double size) => PageTableStyle(
    headerFill: headerFill,
    grid: grid,
    columnRules: columnRules,
    gridColor: gridColor,
    rowRules: rowRules,
    zebra: zebra,
    fontSize: size,
    headerSize: size * 0.95,
    padX: padX,
    padY: padY * 0.8,
    upperCaseHeader: upperCaseHeader,
  );
}

/// A label / amount row under the items (Tally's tax lines and total):
/// the label sits right-aligned in the item column, the value in Amount.
class PageTableTrailer {
  final String label;
  final String value;
  final bool bold;

  const PageTableTrailer(this.label, this.value, {this.bold = false});
}

/// Relative widths of item-table columns (unknown kinds get 1).
const pageColumnFlex = <InvoiceColumnKind, double>{
  InvoiceColumnKind.serial: 0.32,
  InvoiceColumnKind.item: 2.8,
  InvoiceColumnKind.hsn: 0.85,
  InvoiceColumnKind.quantity: 0.6,
  InvoiceColumnKind.unit: 0.55,
  InvoiceColumnKind.mrp: 0.85,
  InvoiceColumnKind.rate: 0.9,
  InvoiceColumnKind.discount: 0.9,
  InvoiceColumnKind.gstPercent: 0.55,
  InvoiceColumnKind.gstAmount: 0.85,
  InvoiceColumnKind.taxable: 0.95,
  InvoiceColumnKind.cgst: 1.05,
  InvoiceColumnKind.sgst: 1.05,
  InvoiceColumnKind.igst: 1.1,
  InvoiceColumnKind.cess: 1.0,
  InvoiceColumnKind.amount: 1.0,
};

/// Lower-priority columns, dropped first on A5.
const pageA5DropOrder = [
  InvoiceColumnKind.unit,
  InvoiceColumnKind.mrp,
  InvoiceColumnKind.discount,
  InvoiceColumnKind.rate,
  InvoiceColumnKind.gstPercent,
  InvoiceColumnKind.hsn,
];

/// The column indexes kept on this paper: on A5, columns in [dropOrder]
/// are removed until at most [maxColumns] remain. [hide] kinds never show.
List<int> keptColumns(
  List<InvoiceColumn> columns, {
  required bool compact,
  required int maxColumns,
  List<InvoiceColumnKind> dropOrder = pageA5DropOrder,
  Set<InvoiceColumnKind> hide = const {},
}) {
  final keep = [
    for (var i = 0; i < columns.length; i++)
      if (!hide.contains(columns[i].kind)) i,
  ];
  if (!compact) return keep;
  for (final kind in dropOrder) {
    if (keep.length <= maxColumns) break;
    keep.removeWhere((i) => columns[i].kind == kind);
  }
  return keep;
}
