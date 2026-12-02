import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../../models/bill_totals.dart';
import '../invoice_format.dart';
import '../invoice_view.dart';

/// The full GST tax-invoice item table (Advanced GST): per line HSN, qty,
/// unit, pre-tax rate, discount, taxable value, CGST + SGST or IGST with
/// their rates, cess and the line amount, plus a column-totals row.
///
/// Null when the bill shows no GST (no tax on the bill, or the GST
/// breakdown switched off); templates then draw [InvoiceView.columns].
///
/// Rate is the pre-tax unit price before any discount, and Disc. is that
/// gross value minus the taxable value, so Rate x Qty - Disc. = Taxable on
/// every line whatever the tax mode or bill discount.
InvoiceTaxTable? taxTable(
  Bill bill,
  BillSettings settings, {
  required bool billHasGst,
}) {
  if (!billHasGst || !settings.showGstBreakdown) return null;
  final money = InvoiceFormat.money;
  final items = bill.items;
  final lines = [for (final item in items) _TaxLine(bill, item)];
  final hasIgst = lines.any((l) => l.item.totalIgst > 0);
  final hasIntra = lines.any(
    (l) => l.item.totalCgst > 0 || l.item.totalSgst > 0,
  );
  final hasCess = lines.any((l) => l.item.totalCess > 0);
  final showDiscount =
      settings.showDiscount && lines.any((l) => l.discount > 0.005);
  final showHsn = settings.showHsnColumn;
  final showRates = settings.showGstPercentColumn;
  final showTax = settings.showGstAmountColumn;

  final columns = <InvoiceColumn>[];
  final cells = <String Function(_TaxLine, int)>[];
  final rateCells = <String? Function(_TaxLine)>[];
  final totals = <String Function()>[];
  void add(
    InvoiceColumnKind kind,
    String label,
    String Function(_TaxLine line, int index) cell, {
    String? Function(_TaxLine line)? rate,
    String Function()? total,
  }) {
    columns.add(InvoiceColumn(kind, label));
    cells.add(cell);
    rateCells.add(rate ?? (_) => null);
    totals.add(total ?? () => '');
  }

  double sum(double Function(BillItem item) of) =>
      roundMoney(items.fold<double>(0, (total, item) => total + of(item)));

  if (settings.showItemSerialColumn) {
    add(InvoiceColumnKind.serial, '#', (_, i) => '${i + 1}');
  }
  if (settings.showItemNameColumn) {
    add(
      InvoiceColumnKind.item,
      'Item',
      (l, _) => l.item.productName,
      total: () => 'Total',
    );
  }
  if (showHsn) {
    add(
      InvoiceColumnKind.hsn,
      'HSN/SAC',
      (l, _) => l.item.hsnCodeSnapshot ?? '-',
    );
  }
  if (settings.showQuantityColumn) {
    add(
      InvoiceColumnKind.quantity,
      'Qty',
      (l, _) => InvoiceFormat.receiptQuantity(l.item.quantity),
    );
    add(InvoiceColumnKind.unit, 'Unit', (l, _) => l.item.unitLabel);
  }
  if (settings.showRateColumn) {
    add(InvoiceColumnKind.rate, 'Rate', (l, _) => money(l.rate));
  }
  if (showDiscount) {
    add(
      InvoiceColumnKind.discount,
      'Disc.',
      (l, _) => l.discount > 0.005 ? money(l.discount) : '-',
      total: () => money(lines.fold<double>(0, (t, l) => t + l.discount)),
    );
  }
  add(
    InvoiceColumnKind.taxable,
    'Taxable',
    (l, _) => money(l.item.totalTaxableValue),
    total: () => money(sum((i) => i.totalTaxableValue)),
  );
  String? half(_TaxLine l) => showRates && l.item.totalCgst > 0
      ? InvoiceFormat.taxRate(l.gst / 2)
      : null;
  if (showTax && hasIntra) {
    add(
      InvoiceColumnKind.cgst,
      'CGST',
      (l, _) => money(l.item.totalCgst),
      rate: half,
      total: () => money(sum((i) => i.totalCgst)),
    );
    add(
      InvoiceColumnKind.sgst,
      'SGST',
      (l, _) => money(l.item.totalSgst),
      rate: half,
      total: () => money(sum((i) => i.totalSgst)),
    );
  }
  if (showTax && hasIgst) {
    add(
      InvoiceColumnKind.igst,
      'IGST',
      (l, _) => money(l.item.totalIgst),
      rate: (l) => showRates && l.item.totalIgst > 0
          ? InvoiceFormat.taxRate(l.gst)
          : null,
      total: () => money(sum((i) => i.totalIgst)),
    );
  }
  if (hasCess) {
    add(
      InvoiceColumnKind.cess,
      'Cess',
      (l, _) => money(l.item.totalCess),
      rate: (l) => showRates && l.item.cessPercentSnapshot > 0
          ? InvoiceFormat.taxRate(l.item.cessPercentSnapshot)
          : null,
      total: () => money(sum((i) => i.totalCess)),
    );
  }
  if (settings.showAmountColumn) {
    add(
      InvoiceColumnKind.amount,
      'Amount',
      (l, _) => money(l.item.lineAmount),
      total: () => money(sum((i) => i.lineAmount)),
    );
  }

  return InvoiceTaxTable(
    columns: columns,
    rows: [
      for (var i = 0; i < lines.length; i++)
        [for (final cell in cells) cell(lines[i], i)],
    ],
    rates: [
      for (final line in lines) [for (final rate in rateCells) rate(line)],
    ],
    totals: [for (final total in totals) total()],
  );
}

/// One bill line's pre-tax rate and discount.
class _TaxLine {
  final BillItem item;
  final double gst;
  late final double rate;
  late final double discount;

  _TaxLine(Bill bill, this.item) : gst = item.gstPercentSnapshot ?? 0 {
    final mode = item.taxMode ?? bill.taxMode;
    final taxed = item.totalGst > 0 || item.totalCess > 0;
    final pct =
        (taxed ? gst : 0) + (item.totalCess > 0 ? item.cessPercentSnapshot : 0);
    final gross = mode == Bill.taxModeExclusive || pct <= 0
        ? item.subtotal
        : roundMoney(item.subtotal / (1 + pct / 100));
    rate = item.quantity == 0 ? 0 : gross / item.quantity;
    final off = roundMoney(gross - item.totalTaxableValue);
    discount = off > 0.005 ? off : 0;
  }
}
