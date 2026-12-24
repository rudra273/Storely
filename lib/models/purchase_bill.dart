import '../utils/decimal_text.dart';
import 'product.dart';
import 'purchase_document.dart';

final BigInt _tenThousand = BigInt.from(10000);

BigInt _divideRound(BigInt value, BigInt by) =>
    (value * BigInt.two + by) ~/ (by * BigInt.two);

BigInt _four(String? value) => value == null
    ? BigInt.zero
    : decimalScaledInteger(normalizePurchaseDecimal(value), scale: 4);

/// Paise in [value], which may be negative. Null and blank are zero.
BigInt purchasePaise(String? value) => value == null || value.trim().isEmpty
    ? BigInt.zero
    : decimalScaledInteger(value, scale: 2);

/// Like [purchasePaise], but null when [value] is not a number.
BigInt? purchasePaiseOrNull(String? value) {
  try {
    return purchasePaise(value);
  } on FormatException {
    return null;
  }
}

String? _text(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

/// What one bill line comes to, in paise, and the stock it brings.
class PurchaseLineAmounts {
  final String stockQuantity;
  final String freeStock;
  final String unitCost;
  final BigInt taxable;
  final BigInt tax;
  final BigInt cost;
  const PurchaseLineAmounts({
    required this.stockQuantity,
    required this.freeStock,
    required this.unitCost,
    required this.taxable,
    required this.tax,
    required this.cost,
  });
}

/// A line as the supplier printed it. Stock and cost are worked out from it.
class PurchaseLineBill {
  /// Paid and free quantities, in packs when [packSize] is set.
  final String? quantity;
  final String? freeQuantity;
  final String? packName;
  final String? packSize;
  final String? rate;
  final bool rateIncludesTax;
  final String? discount;

  /// Set when the discount was typed as a percentage. [discount] holds what it
  /// comes to in rupees. Kept in the draft only, so a new quantity can use it.
  final String? discountPercent;

  /// Blank when the line carries no GST.
  final String? gstPercent;
  final String? supplierItemName;
  final String? newSellingPrice;
  final String? newMrp;

  /// Fields that could not be read clearly and need the owner's eye.
  final List<String> unclear;

  const PurchaseLineBill({
    this.quantity,
    this.freeQuantity,
    this.packName,
    this.packSize,
    this.rate,
    this.rateIncludesTax = false,
    this.discount,
    this.discountPercent,
    this.gstPercent,
    this.supplierItemName,
    this.newSellingPrice,
    this.newMrp,
    this.unclear = const [],
  });

  bool get isPriced => quantity != null && rate != null;

  /// Free goods in the item's own unit, not in packs.
  String? get freeStock => freeQuantity == null
      ? null
      : decimalTextFromScaled(
          _four(freeQuantity) *
              (packSize == null ? _tenThousand : _four(packSize)) ~/
              _tenThousand,
          scale: 4,
        );

  PurchaseLineAmounts amounts({required bool costIncludesTax}) {
    final paid = _four(quantity);
    final pack = packSize == null ? _tenThousand : _four(packSize);
    final stock = (paid + _four(freeQuantity)) * pack;
    if (paid <= BigInt.zero || pack <= BigInt.zero) {
      throw const FormatException('Enter a quantity greater than zero.');
    }
    if (stock % _tenThousand != BigInt.zero) {
      throw const FormatException(
        'This pack size gives a quantity with too many decimal places.',
      );
    }
    final net =
        _divideRound(paid * _four(rate), BigInt.from(1000000)) -
        purchasePaise(discount);
    if (net < BigInt.zero) {
      throw const FormatException('The discount is more than the line amount.');
    }
    final gst = gstPercent == null
        ? BigInt.zero
        : decimalScaledInteger(gstPercent!, scale: 2);
    final taxable = rateIncludesTax
        ? _divideRound(net * _tenThousand, _tenThousand + gst)
        : net;
    final tax = rateIncludesTax
        ? net - taxable
        : _divideRound(net * gst, _tenThousand);
    final cost = costIncludesTax ? taxable + tax : taxable;
    final units = stock ~/ _tenThousand;
    // A plain rate is the cost exactly as typed, even below a paisa.
    final plain =
        units == paid &&
        purchasePaise(discount) == BigInt.zero &&
        (gst == BigInt.zero || rateIncludesTax == costIncludesTax);
    return PurchaseLineAmounts(
      stockQuantity: decimalTextFromScaled(units, scale: 4),
      freeStock: decimalTextFromScaled(
        _four(freeQuantity) * pack ~/ _tenThousand,
        scale: 4,
      ),
      unitCost: decimalTextFromScaled(
        plain ? _four(rate) : _divideRound(cost * BigInt.from(1000000), units),
        scale: 4,
      ),
      taxable: taxable,
      tax: tax,
      cost: cost,
    );
  }

  /// The same line for another quantity. A percentage discount follows it.
  PurchaseLineBill withQuantity(String quantity) => PurchaseLineBill.fromJson({
    ...toJson(),
    'quantity': quantity,
    if (discountPercent != null)
      'discount': lineDiscount(quantity, rate, discountPercent!),
  });

  /// [percent] of the line amount in rupees.
  static String lineDiscount(String? quantity, String? rate, String percent) =>
      percentAmount(
        _divideRound(_four(quantity) * _four(rate), BigInt.from(1000000)),
        percent,
      );

  PurchaseLineBill copyWith({List<String>? unclear}) => PurchaseLineBill(
    quantity: quantity,
    freeQuantity: freeQuantity,
    packName: packName,
    packSize: packSize,
    rate: rate,
    rateIncludesTax: rateIncludesTax,
    discount: discount,
    discountPercent: discountPercent,
    gstPercent: gstPercent,
    supplierItemName: supplierItemName,
    newSellingPrice: newSellingPrice,
    newMrp: newMrp,
    unclear: unclear ?? this.unclear,
  );

  Map<String, dynamic> toJson() => {
    if (quantity != null) 'quantity': quantity,
    if (freeQuantity != null) 'free_quantity': freeQuantity,
    if (packName != null) 'pack_name': packName,
    if (packSize != null) 'pack_size': packSize,
    if (rate != null) 'rate': rate,
    if (rateIncludesTax) 'rate_includes_tax': true,
    if (discount != null) 'discount': discount,
    if (discountPercent != null) 'discount_percent': discountPercent,
    if (gstPercent != null) 'gst_percent': gstPercent,
    if (supplierItemName != null) 'supplier_item_name': supplierItemName,
    if (newSellingPrice != null) 'new_selling_price': newSellingPrice,
    if (newMrp != null) 'new_mrp': newMrp,
    if (unclear.isNotEmpty) 'unclear': unclear,
  };

  factory PurchaseLineBill.fromJson(Map<String, dynamic> json) =>
      PurchaseLineBill(
        quantity: _text(json['quantity']),
        freeQuantity: _text(json['free_quantity']),
        packName: _text(json['pack_name']),
        packSize: _text(json['pack_size']),
        rate: _text(json['rate']),
        rateIncludesTax: json['rate_includes_tax'] == true,
        discount: _text(json['discount']),
        discountPercent: _text(json['discount_percent']),
        gstPercent: _text(json['gst_percent']),
        supplierItemName: _text(json['supplier_item_name']),
        newSellingPrice: _text(json['new_selling_price']),
        newMrp: _text(json['new_mrp']),
        unclear: [for (final f in json['unclear'] as List? ?? const []) '$f'],
      );

  /// The line fields the server keeps. Empty for a plain quantity and cost.
  Map<String, dynamic> documentFields({required bool costIncludesTax}) {
    final name = {
      if (supplierItemName != null) 'supplier_item_name': supplierItemName,
    };
    final plain =
        freeQuantity == null &&
        packSize == null &&
        discount == null &&
        gstPercent == null;
    if (!isPriced || plain) return name;
    final line = amounts(costIncludesTax: costIncludesTax);
    return {
      ...name,
      if (line.freeStock != '0') 'free_quantity': line.freeStock,
      if (packSize != null) 'pack_size': packSize,
      if (packSize != null && packName != null) 'pack_name': packName,
      'rate': rate,
      'rate_includes_tax': rateIncludesTax,
      if (discount != null) 'line_discount': discount,
      if (gstPercent != null) 'gst_percent': gstPercent,
      if (gstPercent != null) 'line_tax': purchaseCentsText(line.tax),
    };
  }
}

/// [rate] with GST added or taken out, to four places.
String convertRate(String rate, String gstPercent, {required bool addTax}) {
  final gst = _tenThousand + decimalScaledInteger(gstPercent, scale: 2);
  final value = _four(rate);
  return decimalTextFromScaled(
    addTax
        ? _divideRound(value * gst, _tenThousand)
        : _divideRound(value * _tenThousand, gst),
    scale: 4,
  );
}

/// [percent] of [paise], as rupees.
String percentAmount(BigInt paise, String percent) => purchaseCentsText(
  _divideRound(paise * decimalScaledInteger(percent, scale: 2), _tenThousand),
);

/// The rate of a pack of [size] units at [unitRate] each, to four places.
String packRate(String unitRate, String size) => decimalTextFromScaled(
  _divideRound(_four(unitRate) * _four(size), _tenThousand),
  scale: 4,
);

/// True when an item's saved cost already contains GST.
bool costIncludesTax(Product product) =>
    product.purchaseTaxMode == PriceTaxMode.withTax;

/// Everything on the bill apart from its items.
class PurchaseBillDetails {
  static const notRecorded = 'not_recorded';
  static const unpaid = 'unpaid';
  static const partial = 'partial';
  static const paid = 'paid';

  final String? invoiceNumber;
  final String? notes;

  /// GST on the whole bill. Null: add up the GST of the lines.
  final String? tax;
  final String? charges;
  final String? discount;

  /// Set when the discount was typed as a percentage. The draft works out
  /// [discount] from it, so it follows the items. See
  /// `PurchaseComposerDraft.withPercentDiscount`.
  final String? discountPercent;
  final String? roundOff;
  final String? printedTotal;
  final String payment;
  final String? paidNow;
  final String paymentMethod;
  final DateTime? dueDate;
  final List<String> fileKeys;
  final List<String> unclear;

  const PurchaseBillDetails({
    this.invoiceNumber,
    this.notes,
    this.tax,
    this.charges,
    this.discount,
    this.discountPercent,
    this.roundOff,
    this.printedTotal,
    this.payment = notRecorded,
    this.paidNow,
    this.paymentMethod = 'cash',
    this.dueDate,
    this.fileKeys = const [],
    this.unclear = const [],
  });

  bool get isEmpty => toJson().isEmpty;

  /// These details with some JSON [fields] replaced. A null clears the field.
  PurchaseBillDetails change(Map<String, dynamic> fields) =>
      PurchaseBillDetails.fromJson({...toJson(), ...fields});

  PurchaseBillDetails withFileKey(String? key) =>
      key == null || fileKeys.contains(key)
      ? this
      : PurchaseBillDetails.fromJson({
          ...toJson(),
          'file_keys': [...fileKeys, key],
        });

  Map<String, dynamic> toJson() => {
    if (invoiceNumber != null) 'invoice_number': invoiceNumber,
    if (notes != null) 'notes': notes,
    if (tax != null) 'tax': tax,
    if (charges != null) 'charges': charges,
    if (discount != null) 'discount': discount,
    if (discountPercent != null) 'discount_percent': discountPercent,
    if (roundOff != null) 'round_off': roundOff,
    if (printedTotal != null) 'printed_total': printedTotal,
    if (payment != notRecorded) 'payment': payment,
    if (paidNow != null) 'paid_now': paidNow,
    if (paymentMethod != 'cash') 'payment_method': paymentMethod,
    if (dueDate != null) 'due_date': dueDate!.toIso8601String(),
    if (fileKeys.isNotEmpty) 'file_keys': fileKeys,
    if (unclear.isNotEmpty) 'unclear': unclear,
  };

  factory PurchaseBillDetails.fromJson(Map<String, dynamic> json) =>
      PurchaseBillDetails(
        invoiceNumber: _text(json['invoice_number']),
        notes: _text(json['notes']),
        tax: _text(json['tax']),
        charges: _text(json['charges']),
        discount: _text(json['discount']),
        discountPercent: _text(json['discount_percent']),
        roundOff: _text(json['round_off']),
        printedTotal: _text(json['printed_total']),
        payment: _text(json['payment']) ?? notRecorded,
        paidNow: _text(json['paid_now']),
        paymentMethod: _text(json['payment_method']) ?? 'cash',
        dueDate: DateTime.tryParse(json['due_date']?.toString() ?? ''),
        fileKeys: [
          for (final key in json['file_keys'] as List? ?? const []) '$key',
        ],
        unclear: [for (final f in json['unclear'] as List? ?? const []) '$f'],
      );
}

/// What the whole bill comes to, in paise.
class PurchaseBillTotals {
  final BigInt subtotal;
  final BigInt lineTax;
  final BigInt tax;
  final BigInt charges;
  final BigInt discount;

  /// The bill's own round-off, plus paise lost when a line amount does not
  /// divide evenly into unit costs. The total therefore matches the bill.
  final BigInt roundOff;
  final BigInt total;
  final BigInt? printed;

  const PurchaseBillTotals({
    required this.subtotal,
    required this.lineTax,
    required this.tax,
    required this.charges,
    required this.discount,
    required this.roundOff,
    required this.total,
    required this.printed,
  });

  /// Printed total less this total. Null when no printed total was entered.
  BigInt? get difference => printed == null ? null : printed! - total;

  factory PurchaseBillTotals.of(
    Iterable<({Product product, double quantity, PurchaseLineBill? bill})>
    lines,
    PurchaseBillDetails details,
  ) {
    var subtotal = BigInt.zero;
    var lineTax = BigInt.zero;
    var lost = BigInt.zero;
    for (final line in lines) {
      final amount = purchaseLineCents(
        purchaseDecimal(line.quantity),
        purchaseDecimal(line.product.purchasePrice),
      );
      subtotal += amount;
      final bill = line.bill;
      if (bill == null || !bill.isPriced) continue;
      final includesTax = costIncludesTax(line.product);
      final amounts = bill.amounts(costIncludesTax: includesTax);
      lost += amounts.cost - amount;
      if (!includesTax) lineTax += amounts.tax;
    }
    final tax = details.tax == null ? lineTax : purchasePaise(details.tax);
    final charges = purchasePaise(details.charges);
    final discount = purchasePaise(details.discount);
    final roundOff = purchasePaise(details.roundOff) + lost;
    return PurchaseBillTotals(
      subtotal: subtotal,
      lineTax: lineTax,
      tax: tax,
      charges: charges,
      discount: discount,
      roundOff: roundOff,
      total: subtotal + tax + charges - discount + roundOff,
      printed: details.printedTotal == null
          ? null
          : purchasePaise(details.printedTotal),
    );
  }
}

/// Why this bill cannot be saved yet, or null when it can.
String? purchaseBillProblem(
  PurchaseBillDetails details,
  PurchaseBillTotals totals, {
  required String? supplier,
  required DateTime date,
}) {
  if (details.unclear.isNotEmpty) {
    return 'Check these bill details: ${purchaseFieldNames(details.unclear)}.';
  }
  if (totals.total < BigInt.zero) {
    return 'The discount is more than the bill amount.';
  }
  if (totals.roundOff.abs() > BigInt.from(10000)) {
    return 'The round-off is too large. Check the item rates.';
  }
  final difference = totals.difference;
  if (difference != null && difference != BigInt.zero) {
    return 'The bill says ${purchaseMoney(purchaseCentsText(totals.printed!))} '
        'but this comes to ${purchaseMoney(purchaseCentsText(totals.total))}. '
        'Check the items, GST, charges, discount and round-off.';
  }
  if (details.payment == PurchaseBillDetails.notRecorded) return null;
  if (supplier == null) return 'Choose a supplier to record payment.';
  if (details.payment == PurchaseBillDetails.partial) {
    final paid = purchasePaise(details.paidNow);
    if (paid <= BigInt.zero) return 'Enter the amount paid now.';
    if (paid >= totals.total) {
      return 'The amount paid covers the bill. Choose Paid in full.';
    }
  }
  final due = details.dueDate;
  if (due != null && due.isBefore(DateTime(date.year, date.month, date.day))) {
    return 'The due date is before the purchase date.';
  }
  return null;
}

/// Fields to check, in words. A field without a name is shown as it is.
String purchaseFieldNames(Iterable<String> fields) => [
  for (final field in fields)
    switch (field) {
      'invoice_number' => 'bill number',
      'date' => 'bill date',
      'tax' || 'gst_percent' => 'GST',
      'charges' => 'freight',
      'round_off' => 'round-off',
      'printed_total' => 'printed total',
      'free_quantity' => 'free quantity',
      'pack_size' => 'how many in one box or pack',
      'batch_no' => 'batch',
      'expiry_date' => 'expiry',
      _ => field,
    },
].join(', ');

typedef PurchasePack = ({String? name, String size});

/// Item matches and pack sizes learned from saved purchases.
class PurchaseMemory {
  final Map<String, String> items;
  final Map<String, PurchasePack> packs;
  const PurchaseMemory({this.items = const {}, this.packs = const {}});

  static String key(String supplier, String name) =>
      '${supplier.trim().toLowerCase()}\n${name.trim().toLowerCase()}';

  /// The UUID of the item [supplier] last sold under [name].
  String? itemFor(String? supplier, String name) =>
      supplier == null ? null : items[key(supplier, name)];
}
