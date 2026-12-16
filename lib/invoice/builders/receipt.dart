import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../../models/bill_totals.dart';
import '../../models/shop_profile.dart';
import '../../utils/upi.dart';
import '../invoice_format.dart';
import '../invoice_view.dart';
import 'parties.dart';
import 'totals.dart';

/// Resolves the thermal receipt facts for [bill] (already printed positive).
ReceiptView receiptView(
  Bill bill,
  ShopProfile? shop,
  BillSettings settings,
  DocumentSpec document,
) {
  final hasGst =
      bill.cgstAmount + bill.sgstAmount + bill.igstAmount + bill.cessAmount >
      0.005;
  final live = !bill.isCancelled;
  final upiId = settings.upiId.trim();
  final showQr =
      live &&
      document.showsBalance &&
      settings.showUpiQr &&
      bill.balanceDue > 0.005 &&
      Upi.isValidId(upiId);
  final hasDiscount = bill.discountAmount > 0.005;

  return ReceiptView(
    hasGst: hasGst,
    title: document.isCreditNote
        ? document.title
        : settings.documentTitle(
            billHasGst: hasGst,
            gstScheme: shop?.gstScheme ?? GstScheme.unregistered,
          ),
    shopLines: [
      for (final line in [
        shop?.fullAddress,
        if ((shop?.phone ?? '').isNotEmpty) 'Ph: ${shop!.phone}',
        if ((shop?.gstin ?? '').isNotEmpty) 'GSTIN: ${shop!.gstin}',
      ])
        if (line != null && line.trim().isNotEmpty) line,
    ],
    customerName: bill.customerName,
    taxModeText: taxModeText(bill),
    voidReason: bill.isCancelled ? (bill.cancelReason ?? '').trim() : null,
    lines: [
      for (final item in bill.items)
        ReceiptLine(
          name: item.productName,
          quantity: InvoiceFormat.receiptQuantity(item.quantity),
          unit: item.unitLabel,
          price: item.sellingPriceSnapshot,
          amount: hasGst ? item.lineAmount : item.subtotal,
          discount: settings.showDiscount && item.discountAmount > 0.005
              ? item.discountAmount
              : null,
          taxRate: hasGst && item.totalGst > 0
              ? InvoiceFormat.taxRate(item.gstPercentSnapshot)
              : '-',
        ),
    ],
    taxLines: hasGst
        ? [
            ReceiptAmount('Taxable', bill.taxableAmount),
            if (bill.cgstAmount > 0) ReceiptAmount('CGST', bill.cgstAmount),
            if (bill.sgstAmount > 0) ReceiptAmount('SGST', bill.sgstAmount),
            if (bill.igstAmount > 0) ReceiptAmount('IGST', bill.igstAmount),
            if (bill.cessAmount > 0) ReceiptAmount('Cess', bill.cessAmount),
          ]
        : [ReceiptAmount('Subtotal', bill.subtotalAmount)],
    discount: hasDiscount
        ? ReceiptDiscount(
            amount: bill.discountAmount,
            amountOff:
                bill.discountMode == Bill.discountModeAmount &&
                    bill.discountValue > 0
                ? bill.discountValue
                : null,
            percent: bill.discountPercent > 0 ? bill.discountPercent : null,
          )
        : null,
    roundOff: bill.roundOffAmount.abs() > 0.004 ? bill.roundOffAmount : null,
    total: bill.totalAmount,
    mrpSaved: mrpSaved(bill, document),
    paymentLines: !document.showsBalance
        ? [
            ReceiptAmount(
              bill.paymentMethod == 'credit_note' ? 'Adjusted' : 'Refunded',
              bill.paidAmount,
            ),
          ]
        : [
            if (live && settings.showPaymentDetails) ...[
              ReceiptAmount('Paid', bill.paidAmount),
              if (bill.balanceDue > 0.005)
                ReceiptAmount('Balance due', bill.balanceDue, bold: true),
            ],
          ],
    upi: showQr
        ? ReceiptUpi(
            upiId: upiId,
            amount: bill.balanceDue,
            link: Upi.paymentLink(
              upiId: upiId,
              payeeName: shop?.name ?? '',
              amount: bill.balanceDue,
              note: 'Bill ${bill.billNumber}',
              reference: bill.billNumber,
            ),
          )
        : null,
    itemCount: bill.items.length,
    showShopName: settings.showShopName,
    visibleShopLines: [
      if (settings.showShopAddress) ?InvoiceFormat.cleanText(shop?.fullAddress),
      if (settings.showShopPhone && (shop?.phone ?? '').trim().isNotEmpty)
        'Ph: ${shop!.phone!.trim()}',
      if (settings.showShopGstin &&
          InvoiceFormat.cleanGstin(shop?.gstin) != null)
        'GSTIN: ${InvoiceFormat.cleanGstin(shop?.gstin)}',
    ],
    customerLines: _customerLines(bill, settings),
    showNumber: settings.showInvoiceNumber,
    showDate: settings.showInvoiceDate,
    showTaxBreakdown: hasGst && settings.showGstBreakdown,
    subtotal: settings.showSubtotal ? bill.subtotalAmount : null,
    totalDiscount: settings.showDiscount && hasDiscount
        ? bill.discountAmount
        : null,
    taxAdded: _taxAdded(bill),
    taxTotal: roundMoney(
      bill.cgstAmount + bill.sgstAmount + bill.igstAmount + bill.cessAmount,
    ),
    taxSummary: hasGst && settings.showGstBreakdown
        ? _taxSummary(bill)
        : const [],
  );
}

List<String> _customerLines(Bill bill, BillSettings settings) {
  final name = InvoiceFormat.cleanText(bill.customerName);
  final phone = InvoiceFormat.cleanText(bill.customerPhone);
  final gstin = InvoiceFormat.cleanGstin(bill.customerGstin);
  return [
    if (settings.showCustomerName && name != null) 'Customer: $name',
    if (settings.showCustomerPhone && phone != null) 'Ph: $phone',
    if (settings.showCustomerGstin && gstin != null) 'GSTIN: $gstin',
  ];
}

/// Tax charged on top of tax-exclusive prices: what the total holds beyond
/// subtotal - discount + round off.
double? _taxAdded(Bill bill) {
  final added = roundMoney(
    bill.totalAmount -
        bill.roundOffAmount -
        (bill.subtotalAmount - bill.discountAmount),
  );
  return added.abs() > 0.005 ? added : null;
}

/// Tax grouped by GST rate, lowest rate first.
List<ReceiptTaxRow> _taxSummary(Bill bill) {
  final groups = <double, List<BillItem>>{};
  for (final item in bill.items) {
    if (item.totalGst <= 0 && item.totalCess <= 0) continue;
    groups.putIfAbsent(item.gstPercentSnapshot ?? 0, () => []).add(item);
  }
  final rates = groups.keys.toList()..sort();
  double sum(List<BillItem> items, double Function(BillItem) of) =>
      roundMoney(items.fold<double>(0, (t, i) => t + of(i)));
  return [
    for (final rate in rates)
      ReceiptTaxRow(
        rate: InvoiceFormat.taxRate(rate),
        taxable: sum(groups[rate]!, (i) => i.totalTaxableValue),
        cgst: sum(groups[rate]!, (i) => i.totalCgst),
        sgst: sum(groups[rate]!, (i) => i.totalSgst),
        igst: sum(groups[rate]!, (i) => i.totalIgst),
        cess: sum(groups[rate]!, (i) => i.totalCess),
      ),
  ];
}
