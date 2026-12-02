/// The facts a thermal receipt prints. A receipt has its own rules today
/// (GST shown from the bill totals only, every total line always printed,
/// a shorter header), so they are resolved here once for both the receipt
/// PDF and the ESC/POS text mode.
class ReceiptView {
  /// The bill totals carry GST (CGST + SGST + IGST + cess > 0.005).
  final bool hasGst;
  final String title;

  /// Address, 'Ph: ...' and 'GSTIN: ...' under the shop name, as stored.
  final List<String> shopLines;

  /// Customer name as stored (may be blank).
  final String customerName;

  /// 'Prices incl. GST' / 'Prices excl. GST'.
  final String taxModeText;

  /// Cancel reason of a void bill, trimmed ('' when none given).
  final String? voidReason;

  final List<ReceiptLine> lines;

  /// Taxable + CGST/SGST/IGST/Cess for a GST bill, else Subtotal.
  final List<ReceiptAmount> taxLines;
  final ReceiptDiscount? discount;
  final double? roundOff;
  final double total;
  final double? mrpSaved;

  /// Paid / Balance due, or Refunded / Adjusted for a credit note.
  final List<ReceiptAmount> paymentLines;
  final ReceiptUpi? upi;
  final int itemCount;

  // The facts below are what the newer receipt styles (compact, advanced,
  // classic) print; they follow the Bill Settings show/hide switches. The
  // Simple style keeps its original output and does not read them.

  /// Shop name is shown (bill_settings.show_shop_name).
  final bool showShopName;

  /// Address, 'Ph: ...' and 'GSTIN: ...', each only when its switch is on.
  final List<String> visibleShopLines;

  /// Customer name, phone and GSTIN lines, each only when its switch is on
  /// and it has a value ('Customer: ...', 'Ph: ...', 'GSTIN: ...').
  final List<String> customerLines;
  final bool showNumber;
  final bool showDate;

  /// The bill has GST and the GST breakdown is switched on.
  final bool showTaxBreakdown;

  /// Bill subtotal before any discount; null when Subtotal is hidden.
  final double? subtotal;

  /// Line + bill discounts together; null when none or discounts hidden.
  final double? totalDiscount;

  /// Tax added on top of the prices (tax-exclusive lines), so that
  /// subtotal - discount + taxAdded + round off = total; null when none.
  final double? taxAdded;

  /// GST + cess on the whole bill.
  final double taxTotal;

  /// Tax by GST rate (advanced style), when [showTaxBreakdown].
  final List<ReceiptTaxRow> taxSummary;

  const ReceiptView({
    required this.hasGst,
    required this.title,
    required this.shopLines,
    required this.customerName,
    required this.taxModeText,
    required this.voidReason,
    required this.lines,
    required this.taxLines,
    required this.discount,
    required this.roundOff,
    required this.total,
    required this.mrpSaved,
    required this.paymentLines,
    required this.upi,
    required this.itemCount,
    this.showShopName = true,
    this.visibleShopLines = const [],
    this.customerLines = const [],
    this.showNumber = true,
    this.showDate = true,
    this.showTaxBreakdown = false,
    this.subtotal,
    this.totalDiscount,
    this.taxAdded,
    this.taxTotal = 0,
    this.taxSummary = const [],
  });

  bool get isVoid => voidReason != null;
}

/// One bill line: name, then 'qty unit x price' and the line amount.
class ReceiptLine {
  final String name;
  final String quantity;
  final String unit;
  final double price;
  final double amount;

  /// Line discount, when discounts are shown and the line has one.
  final double? discount;

  /// GST rate ('18%'), or '-' for an untaxed line / a non-GST bill.
  final String taxRate;

  const ReceiptLine({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.price,
    required this.amount,
    this.discount,
    this.taxRate = '-',
  });
}

/// Tax at one GST rate: taxable value and CGST + SGST or IGST, plus cess.
class ReceiptTaxRow {
  final String rate;
  final double taxable;
  final double cgst;
  final double sgst;
  final double igst;
  final double cess;

  const ReceiptTaxRow({
    required this.rate,
    required this.taxable,
    this.cgst = 0,
    this.sgst = 0,
    this.igst = 0,
    this.cess = 0,
  });
}

class ReceiptAmount {
  final String label;
  final double amount;
  final bool bold;

  const ReceiptAmount(this.label, this.amount, {this.bold = false});
}

/// The bill discount: a fixed amount off, a percentage, or neither known.
class ReceiptDiscount {
  final double amount;
  final double? amountOff;
  final double? percent;

  const ReceiptDiscount({required this.amount, this.amountOff, this.percent});
}

class ReceiptUpi {
  final String upiId;
  final String link;
  final double amount;

  const ReceiptUpi({
    required this.upiId,
    required this.link,
    required this.amount,
  });
}
