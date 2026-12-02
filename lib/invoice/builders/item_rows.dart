import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../../models/bill_totals.dart';
import '../invoice_format.dart';
import '../invoice_view.dart';

typedef _Cell = String Function(int index, BillItem item);

/// The visible item columns, from the show_* column switches and the data
/// (MRP and discount columns appear only when a line uses them).
List<InvoiceColumn> itemColumns(
  Bill bill,
  BillSettings settings, {
  required bool billHasGst,
}) => [for (final c in _columns(bill, settings, billHasGst)) c.$1];

/// One row of cell strings per bill line, matching [itemColumns].
List<List<String>> itemRows(
  Bill bill,
  BillSettings settings, {
  required bool billHasGst,
}) {
  final columns = _columns(bill, settings, billHasGst);
  return [
    for (final entry in bill.items.asMap().entries)
      [for (final c in columns) c.$2(entry.key + 1, entry.value)],
  ];
}

List<(InvoiceColumn, _Cell)> _columns(
  Bill bill,
  BillSettings settings,
  bool billHasGst,
) {
  final showGst = billHasGst && settings.showGstBreakdown;
  final showHsn =
      settings.showHsnColumn &&
      (billHasGst || bill.items.any((item) => item.hsnCodeSnapshot != null));
  final money = InvoiceFormat.money;
  return [
    if (settings.showItemSerialColumn)
      (const InvoiceColumn(InvoiceColumnKind.serial, '#'), (i, _) => '$i'),
    if (settings.showItemNameColumn)
      (
        const InvoiceColumn(InvoiceColumnKind.item, 'Item'),
        (_, item) => item.productName,
      ),
    if (showHsn)
      (
        const InvoiceColumn(InvoiceColumnKind.hsn, 'HSN'),
        (_, item) => item.hsnCodeSnapshot ?? '-',
      ),
    if (settings.showQuantityColumn)
      (
        const InvoiceColumn(InvoiceColumnKind.quantity, 'Qty'),
        (_, item) => item.quantityLabel,
      ),
    if (bill.items.any((item) => item.mrpSaving > 0))
      (
        const InvoiceColumn(InvoiceColumnKind.mrp, 'MRP'),
        (_, item) => item.mrpSnapshot == null ? '-' : money(item.mrpSnapshot!),
      ),
    if (settings.showRateColumn)
      (
        const InvoiceColumn(InvoiceColumnKind.rate, 'Rate'),
        // GST layout: the taxable rate after discount; else the selling price.
        (_, item) => money(
          showGst ? item.taxableValueSnapshot : item.sellingPriceSnapshot,
        ),
      ),
    if (settings.showDiscount &&
        bill.items.any((item) => item.discountAmount > 0.005))
      (
        const InvoiceColumn(InvoiceColumnKind.discount, 'Disc.'),
        (_, item) => _lineDiscountLabel(item),
      ),
    if (showGst && settings.showGstPercentColumn)
      (
        const InvoiceColumn(InvoiceColumnKind.gstPercent, 'GST %'),
        (_, item) => InvoiceFormat.taxRate(item.gstPercentSnapshot),
      ),
    if (showGst && settings.showGstAmountColumn)
      (
        const InvoiceColumn(InvoiceColumnKind.gstAmount, 'GST'),
        (_, item) => money(item.totalGst),
      ),
    if (settings.showAmountColumn)
      (
        const InvoiceColumn(InvoiceColumnKind.amount, 'Amount'),
        // GST layout: after discount incl. tax; else before bill discount.
        (_, item) => money(showGst ? item.lineAmount : item.subtotal),
      ),
  ];
}

String _lineDiscountLabel(BillItem item) {
  final money = InvoiceFormat.money;
  if (item.discountAmount <= 0.005) return '-';
  if (item.discountMode == Bill.discountModePercent && item.discountValue > 0) {
    final isWhole = item.discountValue == item.discountValue.roundToDouble();
    final pct = item.discountValue.toStringAsFixed(isWhole ? 0 : 2);
    return '${money(item.discountAmount)} ($pct%)';
  }
  return money(item.discountAmount);
}

/// HSN-wise tax summary (what GSTR-1 table 12 needs), one row per HSN and
/// tax rate, sorted by HSN.
InvoiceTable hsnSummary(Bill bill) {
  final money = InvoiceFormat.money;
  final groups = <String, _HsnRow>{};
  for (final item in bill.items) {
    final hsn = item.hsnCodeSnapshot ?? '-';
    final rate = item.gstPercentSnapshot ?? 0;
    final row = groups.putIfAbsent(
      '$hsn|$rate',
      () => _HsnRow(hsn: hsn, rate: rate),
    );
    row.taxable += item.totalTaxableValue;
    row.cess += item.totalCess;
    if (item.totalIgst > 0) {
      row.igst += item.totalIgst;
    } else {
      row.intraGst += item.totalGst;
    }
  }
  final rows = groups.values.toList()..sort((a, b) => a.hsn.compareTo(b.hsn));
  final hasIgst = rows.any((r) => r.igst > 0);
  final hasCess = rows.any((r) => r.cess > 0);
  return InvoiceTable(
    [
      'HSN/SAC',
      'Taxable',
      'Rate',
      if (hasIgst) 'IGST' else ...['CGST', 'SGST'],
      if (hasCess) 'Cess',
      'Total Tax',
    ],
    [
      for (final r in rows)
        [
          r.hsn,
          money(r.taxable),
          InvoiceFormat.taxRate(r.rate),
          if (hasIgst) money(r.igst) else ...[money(r.cgst), money(r.sgst)],
          if (hasCess) money(r.cess),
          money(r.cgst + r.sgst + r.igst + r.cess),
        ],
    ],
  );
}

class _HsnRow {
  final String hsn;
  final double rate;
  double taxable = 0;
  double intraGst = 0;
  double igst = 0;
  double cess = 0;

  _HsnRow({required this.hsn, required this.rate});

  // Split once per row (not per line) so CGST and SGST stay equal.
  double get cgst => roundMoney(intraGst / 2);
  double get sgst => roundMoney(intraGst - cgst);
}
