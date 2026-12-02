import 'thermal_lines.dart';
import 'thermal_style.dart';

/// A plain shop receipt: item, qty, rate and amount columns, the totals
/// and payment, without any tax breakdown.
class ClassicThermalTemplate extends LineThermalTemplate {
  const ClassicThermalTemplate();

  @override
  String get id => 'classic';

  @override
  String get displayName => 'Classic';

  @override
  String get description => 'Shop receipt with item, qty, rate; no tax lines';

  @override
  List<ThermalLine> lines(ThermalKit kit) {
    final view = kit.view;
    final r = kit.r;
    final qty = kit.narrow ? 4 : 6;
    final rate = kit.narrow ? 7 : 10;
    final amount = kit.narrow ? 8 : 12;
    ThermalRow item(
      String name,
      String q,
      String p,
      String a, {
      bool bold = false,
    }) => ThermalRow([
      ThermalCell(name, 0),
      ThermalCell(q, qty, align: ThermalAlign.right),
      ThermalCell(p, rate, align: ThermalAlign.right),
      ThermalCell(a, amount, align: ThermalAlign.right),
    ], bold: bold);
    return [
      ...kit.header(),
      if (r.showNumber) ThermalText('Bill No: ${view.rawNumber}'),
      if (view.document.againstNumber != null)
        ThermalText('Against: ${view.document.againstNumber}'),
      if (r.showDate) ThermalText('Date: ${view.dateText}'),
      for (final line in r.customerLines) ThermalText(line),
      const ThermalRule(),
      item('Item', 'Qty', 'Rate', 'Amount', bold: true),
      const ThermalRule(),
      for (final line in r.lines)
        item(
          line.name,
          line.quantity,
          ThermalKit.amount(line.price),
          ThermalKit.amount(line.amount),
        ),
      const ThermalRule(),
      ThermalText('Items: ${r.itemCount}'),
      ...kit.beforeTotal(),
      kit.total(),
      ...kit.closing(),
    ];
  }
}
