import 'thermal_lines.dart';
import 'thermal_style.dart';

/// A detailed receipt: each item name (wrapping), then qty, rate,
/// discount, GST rate and amount; totals; and a tax summary by GST rate.
class AdvancedThermalTemplate extends LineThermalTemplate {
  const AdvancedThermalTemplate();

  @override
  String get id => 'advanced';

  @override
  String get displayName => 'Advanced';

  @override
  String get description =>
      'Qty, rate, discount, GST and amount per item, with a tax summary';

  @override
  List<ThermalLine> lines(ThermalKit kit) {
    final view = kit.view;
    final r = kit.r;
    final narrow = kit.narrow;
    ThermalRow numbers(
      String qty,
      String rate,
      String disc,
      String gst,
      String amount, {
      bool bold = false,
    }) => ThermalRow([
      ThermalCell(qty, narrow ? 5 : 8, align: ThermalAlign.right),
      ThermalCell(rate, narrow ? 8 : 11, align: ThermalAlign.right),
      ThermalCell(disc, narrow ? 6 : 9, align: ThermalAlign.right),
      ThermalCell(gst, narrow ? 5 : 7, align: ThermalAlign.right),
      ThermalCell(amount, 0, align: ThermalAlign.right),
    ], bold: bold);

    final summary = r.taxSummary;
    final igst = summary.any((t) => t.igst > 0);
    final cess = summary.fold<double>(0, (s, t) => s + t.cess);
    final taxCol = narrow ? 8 : 12;
    ThermalRow taxRow(
      String rate,
      String taxable,
      String a,
      String b, {
      bool bold = false,
    }) => ThermalRow([
      ThermalCell(rate, narrow ? 6 : 8),
      ThermalCell(taxable, 0, align: ThermalAlign.right),
      ThermalCell(a, taxCol, align: ThermalAlign.right),
      if (!igst) ThermalCell(b, taxCol, align: ThermalAlign.right),
    ], bold: bold);

    return [
      ...kit.header(),
      if (r.showNumber) ThermalText('Invoice No: ${view.rawNumber}'),
      if (view.document.againstNumber != null)
        ThermalText('Against: ${view.document.againstNumber}'),
      if (r.showDate) ThermalText('Date: ${view.dateText}'),
      if (r.hasGst) ThermalText(r.taxModeText),
      for (final line in r.customerLines) ThermalText(line),
      const ThermalRule(),
      const ThermalText('Item', bold: true),
      numbers('Qty', 'Rate', 'Disc', 'GST', 'Amount', bold: true),
      const ThermalRule(),
      for (final line in r.lines) ...[
        ThermalText(line.name, bold: true),
        numbers(
          line.quantity,
          ThermalKit.amount(line.price),
          line.discount == null ? '-' : ThermalKit.amount(line.discount!),
          line.taxRate,
          ThermalKit.amount(line.amount),
        ),
      ],
      const ThermalRule(),
      ThermalText('Items: ${r.itemCount}'),
      ...kit.beforeTotal(),
      kit.total(),
      if (summary.isNotEmpty) ...[
        const ThermalRule(),
        const ThermalText('Tax summary', bold: true),
        taxRow('Rate', 'Taxable', igst ? 'IGST' : 'CGST', 'SGST', bold: true),
        for (final t in summary)
          taxRow(
            t.rate,
            ThermalKit.amount(t.taxable),
            ThermalKit.amount(igst ? t.igst : t.cgst),
            ThermalKit.amount(t.sgst),
          ),
        if (cess > 0) kit.pair('Cess', ThermalKit.money(cess)),
        kit.pair('Total tax', ThermalKit.money(r.taxTotal), bold: true),
      ],
      ...kit.closing(),
    ];
  }
}
