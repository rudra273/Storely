import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../../models/checkout_settlement.dart';
import '../../models/shop_profile.dart';
import '../../utils/upi.dart';
import '../invoice_format.dart';
import '../invoice_view.dart';

/// Paid / balance due, bank details and a UPI QR for the balance due; for a
/// credit note, how it was settled (refunded or adjusted against the invoice).
InvoicePayment paymentBlock(
  Bill bill,
  ShopProfile? shop,
  BillSettings settings,
  DocumentSpec document,
  String number,
) {
  final money = InvoiceFormat.money;
  if (!document.showsBalance) return _settlement(bill);
  final live = !bill.isCancelled;
  final balance = live ? bill.balanceDue : 0.0;
  final upiId = settings.upiId.trim();
  final showQr =
      live && settings.showUpiQr && balance > 0.005 && Upi.isValidId(upiId);
  final bank = settings.bankDetails.trim();
  return InvoicePayment(
    lines: [
      if (live && settings.showPaymentDetails) ...[
        InvoiceKeyValue(
          'Paid',
          bill.paidAmount > 0.005
              ? '${money(bill.paidAmount)} (${paymentMethodLabel(bill.paymentMethod)})'
              : money(0),
        ),
        InvoiceKeyValue('Balance due', money(balance), bold: balance > 0.005),
      ],
    ],
    bankDetails: bank.isEmpty ? null : bank,
    upi: showQr
        ? InvoiceUpi(
            upiId: upiId,
            link: Upi.paymentLink(
              upiId: upiId,
              payeeName: shop?.name ?? '',
              amount: balance,
              note: 'Bill $number',
              reference: bill.billNumber,
            ),
            amount: balance,
            caption: 'Scan to pay ${money(balance)}',
          )
        : null,
  );
}

InvoicePayment _settlement(Bill bill) {
  final money = InvoiceFormat.money;
  final adjusted = bill.paymentMethod == 'credit_note';
  final settled = bill.paidAmount > 0.005;
  final String value;
  if (!settled) {
    value = money(0);
  } else if (adjusted) {
    value =
        '${money(bill.paidAmount)} against '
        '${bill.originalBillNumber ?? 'the invoice'}';
  } else {
    value =
        '${money(bill.paidAmount)} (${paymentMethodLabel(bill.paymentMethod)})';
  }
  return InvoicePayment(
    lines: [
      InvoiceKeyValue(adjusted ? 'Adjusted' : 'Refunded', value),
      if ((bill.cancelReason ?? '').isNotEmpty)
        InvoiceKeyValue('Reason', bill.cancelReason!),
    ],
  );
}
