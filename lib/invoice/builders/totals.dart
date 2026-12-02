import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../invoice_format.dart';
import '../invoice_view.dart';

/// Total lines under the item table.
///
/// GST layout: item lines are already after discount and include tax, so the
/// totals read taxable + tax (+ round off) = grand total, matching the lines;
/// the discount is shown for information only. Non-GST layout: item lines are
/// before discount, so subtotal - discount = total.
List<InvoiceTotalLine> totalLines(
  Bill bill,
  BillSettings settings, {
  required bool billHasGst,
}) {
  final showGst = billHasGst && settings.showGstBreakdown;
  final discountLabel = documentDiscountLabel(bill);
  InvoiceTotalLine line(
    InvoiceTotalKind kind,
    String label,
    double amount, [
    InvoiceTotalStyle style = InvoiceTotalStyle.normal,
  ]) => InvoiceTotalLine(
    label,
    amount,
    InvoiceFormat.money(amount),
    style: style,
    kind: kind,
  );
  final grand = settings.showGrandTotal
      ? line(
          InvoiceTotalKind.grand,
          'Grand total',
          bill.totalAmount,
          InvoiceTotalStyle.grand,
        )
      : null;
  final roundOff = bill.roundOffAmount != 0
      ? line(InvoiceTotalKind.roundOff, 'Round off', bill.roundOffAmount)
      : null;

  if (!showGst) {
    return [
      if (settings.showSubtotal)
        line(InvoiceTotalKind.subtotal, 'Subtotal', bill.subtotalAmount),
      if (settings.showDiscount && bill.discountAmount > 0)
        line(InvoiceTotalKind.discount, discountLabel, -bill.discountAmount),
      ?roundOff,
      ?grand,
    ];
  }
  final gstTotal = bill.cgstAmount + bill.sgstAmount + bill.igstAmount;
  final split = settings.showCgstSgstIgst;
  return [
    if (settings.showDiscount && bill.discountAmount > 0)
      line(
        InvoiceTotalKind.discount,
        '$discountLabel on ${InvoiceFormat.money(bill.subtotalAmount)}',
        -bill.discountAmount,
        InvoiceTotalStyle.muted,
      ),
    if (settings.showTaxableAmount)
      line(InvoiceTotalKind.taxable, 'Taxable Amount', bill.taxableAmount),
    if (split && bill.cgstAmount > 0)
      line(InvoiceTotalKind.cgst, 'CGST', bill.cgstAmount),
    if (split && bill.sgstAmount > 0)
      line(InvoiceTotalKind.sgst, 'SGST', bill.sgstAmount),
    if (split && bill.igstAmount > 0)
      line(InvoiceTotalKind.igst, 'IGST', bill.igstAmount),
    if (bill.cessAmount > 0)
      line(InvoiceTotalKind.cess, 'Cess', bill.cessAmount),
    if (settings.showGstTotal && gstTotal > 0)
      line(InvoiceTotalKind.gstTotal, 'GST Total', gstTotal),
    ?roundOff,
    ?grand,
  ];
}

/// 'Discount (₹100.00 off)', 'Discount (5%)' or 'Discount'.
String documentDiscountLabel(Bill bill) {
  if (bill.discountMode == Bill.discountModeAmount && bill.discountValue > 0) {
    return 'Discount (${InvoiceFormat.money(bill.discountValue)} off)';
  }
  final pct = bill.discountValue > 0
      ? bill.discountValue
      : bill.discountPercent;
  if (pct > 0) {
    final isWhole = pct == pct.roundToDouble();
    return 'Discount (${pct.toStringAsFixed(isWhole ? 0 : 2)}%)';
  }
  return 'Discount';
}

/// What the customer saved against MRP on a sale, when anything.
double? mrpSaved(Bill bill, DocumentSpec document) {
  if (!document.showsMrpSaving) return null;
  final saved = bill.items.fold<double>(0, (sum, item) => sum + item.mrpSaving);
  return saved > 0.004 ? saved : null;
}

String? mrpSavingText(Bill bill, DocumentSpec document) {
  final saved = mrpSaved(bill, document);
  return saved == null
      ? null
      : 'You saved ${InvoiceFormat.money(saved)} on MRP';
}
