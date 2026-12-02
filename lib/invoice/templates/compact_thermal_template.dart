import 'thermal_lines.dart';
import 'thermal_style.dart';

/// The shortest receipt: one row per item (item, qty, amount), then
/// subtotal, discount and the total.
class CompactThermalTemplate extends LineThermalTemplate {
  const CompactThermalTemplate();

  @override
  String get id => 'compact';

  @override
  String get displayName => 'Compact';

  @override
  String get description => 'Item, qty and amount on one line; fewest lines';

  @override
  List<ThermalLine> lines(ThermalKit kit) {
    final view = kit.view;
    final r = kit.r;
    final qty = kit.narrow ? 5 : 7;
    final amount = kit.narrow ? 10 : 12;
    ThermalRow item(String name, String q, String a, {bool bold = false}) =>
        ThermalRow([
          ThermalCell(name, 0),
          ThermalCell(q, qty, align: ThermalAlign.right),
          ThermalCell(a, amount, align: ThermalAlign.right),
        ], bold: bold);
    final number = r.showNumber ? 'No: ${view.rawNumber}' : '';
    final date = r.showDate ? view.dateTextShort : '';
    return [
      ...kit.header(),
      if (number.isNotEmpty || date.isNotEmpty)
        ThermalRow([
          ThermalCell(number, 0),
          ThermalCell(
            date,
            date.length + 1,
            align: ThermalAlign.right,
            fit: true,
          ),
        ]),
      if (view.document.againstNumber != null)
        ThermalText('Against: ${view.document.againstNumber}'),
      for (final line in r.customerLines) ThermalText(line),
      const ThermalRule(),
      item('Item', 'Qty', 'Amount', bold: true),
      for (final line in r.lines)
        item(line.name, line.quantity, ThermalKit.amount(line.amount)),
      const ThermalRule(),
      ...kit.beforeTotal(),
      kit.total(),
      if (r.showTaxBreakdown && r.taxAdded == null && r.taxTotal > 0)
        ThermalText(
          'Incl. GST ${ThermalKit.money(r.taxTotal)}',
          align: ThermalAlign.right,
        ),
      ...kit.closing(),
    ];
  }
}
