import 'dart:math' as math;

import '../../models/product.dart';
import '../../models/purchase_bill.dart';
import '../../models/purchase_composer_draft.dart';
import '../../models/purchase_document.dart';
import 'ai_messages.dart';
import 'item_match.dart';
import 'stocker.dart';

/// Supplier bills read by Storely Stocker, put on a purchase.
///
/// A model only copies what is printed. Everything here is worked out on the
/// phone: which numbers agree with each other, and which the owner must check.

final _billFields = <String, RegExp?>{
  'supplier_name': null,
  'supplier_gstin': null,
  'bill_number': null,
  'bill_date': stockerDay,
  'tax': stockerMoney,
  'charges': stockerMoney,
  'discount': stockerMoney,
  'round_off': stockerSigned,
  'printed_total': stockerMoney,
};
final _lineFields = <String, RegExp?>{
  'name': null,
  'quantity': stockerNumber,
  'free_quantity': stockerNumber,
  'unit': null,
  'pack_size': stockerNumber,
  'rate': stockerNumber,
  'discount': stockerMoney,
  'discount_percent': stockerPercent,
  'gst_percent': stockerPercent,
  'hsn_code': stockerHsn,
  'mrp': stockerNumber,
  'batch_no': null,
  'expiry_date': stockerDay,
  'amount': stockerMoney,
};

/// What one set of photos said. [bill] is null when it was not a bill.
class BillPhotoReading {
  final PhotoFields? bill;
  final List<PhotoFields> lines;
  const BillPhotoReading._(this.bill, this.lines);

  factory BillPhotoReading.fromJson(Json json) {
    switch (json) {
      case {
            'v': 3,
            'job': 'bill',
            'status': 'read',
            'bill': final Object bill,
            'lines': final List<dynamic> lines,
            'reads_left': int(),
          }
          when lines.isNotEmpty && lines.length <= 200:
        return BillPhotoReading._(PhotoFields.read(bill, _billFields), [
          for (final line in lines) PhotoFields.read(line, _lineFields),
        ]);
      case {'v': 3, 'job': 'bill', 'status': 'not_a_bill', 'reads_left': int()}:
        return const BillPhotoReading._(null, []);
    }
    badStockerReply();
  }
}

/// Which item of the shop a printed name may be.
class PhotoItemMatch {
  /// Certain: the same name or code, or this supplier's name for it.
  final Product? sure;
  final List<Product> options;
  const PhotoItemMatch(this.sure, this.options);
}

PhotoItemMatch matchPhotoItem(
  String? name, {
  required List<Product> catalog,
  required ItemMatcher matcher,
  required String? supplier,
  required PurchaseMemory memory,
}) {
  if (name == null) return const PhotoItemMatch(null, []);
  final known = memory.itemFor(supplier, name);
  final key = itemName(name);
  final code = name.trim().toLowerCase();
  final exact = [
    for (final p in catalog)
      if (itemName(p.name) == key ||
          [p.barcode, p.productCode].any((c) => c?.toLowerCase() == code))
        p,
  ];
  final sure =
      catalog.where((p) => known != null && p.uuid == known).firstOrNull ??
      (exact.length == 1 ? exact.single : null);
  if (sure != null) return PhotoItemMatch(sure, [sure]);
  return PhotoItemMatch(
    null,
    matcher.find(SpokenItem('photo', name, 'catalog', 1), limit: 5).options,
  );
}

/// How the unit printed on a line counts the item's own unit.
///
/// `size` is null with `ask` when the owner has to say how many are in one.
({String? size, bool ask}) photoPack(
  PhotoFields line,
  String unit, {
  PurchasePack? last,
}) {
  final printed = line['unit'];
  final size = line['pack_size'];
  final doubt = line.unclear.contains('unit');
  if (printed == null && size == null) return (size: null, ask: doubt);
  if (printed != null) {
    final amount = amountIn(1, printed, unit);
    if (amount.same && !doubt) {
      return (
        size: amount.quantity == 1 ? null : aiQuantity(amount.quantity),
        ask: false,
      );
    }
  }
  // The same pack as last time needs no question.
  final remembered =
      last != null &&
          printed != null &&
          last.name?.toLowerCase() == printed.toLowerCase()
      ? last.size
      : null;
  final sure =
      !doubt && remembered != null && (size == null || size == remembered);
  return (size: size ?? remembered, ask: !sure);
}

/// One printed line with the item the owner agreed it is.
class PhotoChoice {
  final PhotoFields line;
  final Product product;
  final bool restock;
  final String? packSize;

  /// Rows that make the same new item share this.
  final String? newProductKey;
  const PhotoChoice({
    required this.line,
    required this.product,
    required this.restock,
    this.packSize,
    this.newProductKey,
  });
}

/// What goes on the purchase. The fields to check are inside each part.
typedef PhotoPurchase = ({
  List<PurchaseDraftLine> lines,
  PurchaseBillDetails details,
  DateTime? date,
});

/// One way to read the bill: rates with or without GST, and GST from the lines
/// or from the foot of the bill.
class _Reading {
  final List<PurchaseDraftLine> lines;
  final PurchaseBillDetails details;
  final PurchaseBillTotals totals;
  _Reading(this.lines, this.details)
    : totals = PurchaseBillTotals.of([
        for (final l in lines)
          if (l.quantityAdded > 0)
            (product: l.product, quantity: l.quantityAdded, bill: l.bill),
      ], details);
}

final _cent = BigInt.one;
BigInt _paise(double value) => BigInt.from(value.round());

/// Fills a purchase from a bill. A number that does not agree with the others
/// on the bill is kept, but marked for the owner to check. Nothing is guessed.
PhotoPurchase purchaseFromPhoto(
  PhotoFields bill,
  List<PhotoChoice> choices, {
  bool supplierSettled = true,
}) {
  final tax = bill['tax'];
  final hasGst = choices.any((c) => _gst(c.line) != null);
  _Reading read({required bool withGst, required bool billTax}) => _Reading(
    [for (final c in choices) _line(c, withGst: withGst)],
    PurchaseBillDetails(
      invoiceNumber: bill['bill_number'],
      tax: billTax ? tax : null,
      charges: _some(bill['charges']),
      discount: _some(bill['discount']),
      roundOff: _some(bill['round_off']),
      printedTotal: bill['printed_total'],
    ),
  );
  final ways = [
    read(withGst: false, billTax: false),
    if (tax != null) read(withGst: false, billTax: true),
    if (hasGst) read(withGst: true, billTax: false),
  ];
  // GST is rounded on each line, so a paisa or two may be lost on each.
  final small = BigInt.from(2 * choices.length + 2);
  BigInt? off(_Reading way) => way.totals.difference?.abs();
  final whole = purchasePaise(bill['printed_total']) % BigInt.from(100);
  final allowed = bill['round_off'] == null && whole == BigInt.zero
      ? BigInt.from(math.max(50, small.toInt()))
      : small;
  // A line with no amount leaves the total short, so it proves nothing.
  final complete = choices.isNotEmpty && ways.first.lines.every(_counted);
  var matched = complete
      ? ways.where((w) => off(w) == BigInt.zero).firstOrNull ??
            ways
                .where((w) => (off(w) ?? allowed + _cent) <= allowed)
                .firstOrNull
      : null;

  final marks = <String>{};
  var askGst = false;
  var chosen = matched;
  if (chosen == null) {
    // Without a total, the GST at the foot can still say how rates are printed.
    final printed = purchasePaiseOrNull(tax);
    bool near(_Reading way) =>
        printed != null && (_lineTax(way) - printed).abs() <= small;
    chosen = [ways.first, ways.last].where(near).firstOrNull;
    if (chosen == null) {
      // GST must not be added again to costs that already have it.
      chosen =
          tax == null ||
              hasGst && choices.any((c) => costIncludesTax(c.product))
          ? ways.first
          : ways[1];
      askGst = hasGst;
    }
  } else if (off(chosen)! > BigInt.zero) {
    final roundOff =
        purchasePaise(chosen.details.roundOff) + chosen.totals.difference!;
    chosen = _Reading(
      chosen.lines,
      chosen.details.change({'round_off': purchaseCentsText(roundOff)}),
    );
  }
  // The foot of the bill agrees with the total but not with the lines.
  if (matched != null &&
      chosen.details.tax != null &&
      hasGst &&
      bill['discount'] == null &&
      bill['charges'] == null &&
      (_lineTax(chosen) - purchasePaise(tax)).abs() > small) {
    askGst = true;
  }

  final lines = [
    for (final (i, line) in chosen.lines.indexed)
      _marked(choices[i], line, totalMatches: matched != null, askGst: askGst),
  ];
  const names = {
    'supplier_name': 'supplier',
    'bill_number': 'invoice_number',
    'bill_date': 'date',
    'tax': 'tax',
    'charges': 'charges',
    'discount': 'discount',
    'round_off': 'round_off',
    'printed_total': 'printed_total',
  };
  for (final field in bill.unclear) {
    if (names[field] case final name?) marks.add(name);
  }
  supplierSettled ? marks.remove('supplier') : marks.add('supplier');
  if (bill['printed_total'] == null) marks.add('printed_total');
  var date = DateTime.tryParse(bill['bill_date'] ?? '');
  if (date != null && date.year < 2020) {
    date = null;
    marks.add('date');
  }
  return (
    lines: lines,
    details: chosen.details.change({'unclear': marks.toList()}),
    date: date,
  );
}

bool _counted(PurchaseDraftLine line) => line.quantityAdded > 0;

String? _some(String? money) =>
    money == null || purchasePaise(money) == BigInt.zero ? null : money;

String? _gst(PhotoFields line) => switch (line['gst_percent']) {
  final rate? when double.parse(rate) > 0 => rate,
  _ => null,
};

BigInt _lineTax(_Reading way) => way.lines
    .where(_counted)
    .fold(
      BigInt.zero,
      (sum, l) =>
          sum +
          l.bill!.amounts(costIncludesTax: costIncludesTax(l.product)).tax,
    );

/// The line as printed. A rate for one piece beside a quantity in boxes is
/// taken as such only when that is what the printed amount comes to.
PurchaseDraftLine _line(PhotoChoice c, {required bool withGst}) {
  final l = c.line;
  final size = c.packSize;
  final gst = _gst(l);
  PurchaseLineBill bill(String? rate) => PurchaseLineBill(
    quantity: l['quantity'],
    freeQuantity: switch (l['free_quantity']) {
      final free? when double.parse(free) > 0 => free,
      _ => null,
    },
    packName: size == null ? null : l['unit'],
    packSize: size,
    rate: rate,
    rateIncludesTax: withGst && gst != null,
    discount:
        _some(l['discount']) ??
        (l['discount_percent'] == null ||
                double.parse(l['discount_percent']!) == 0 ||
                l['quantity'] == null ||
                rate == null
            ? null
            : PurchaseLineBill.lineDiscount(
                l['quantity'],
                rate,
                l['discount_percent']!,
              )),
    discountPercent:
        _some(l['discount']) != null ||
            l['discount_percent'] == null ||
            double.parse(l['discount_percent']!) == 0
        ? null
        : l['discount_percent'],
    gstPercent: gst,
    supplierItemName: l['name'],
  );
  var printed = bill(l['rate']);
  final each = l['pack_size'];
  if (each != null && l['rate'] != null && !_agrees(l, printed)) {
    try {
      final perPack = bill(packRate(l['rate']!, each));
      if (_agrees(l, perPack)) printed = perPack;
    } on FormatException {
      // Not a rate for one piece either.
    }
  }
  final expiry = DateTime.tryParse(l['expiry_date'] ?? '');
  if (printed.isPriced) {
    try {
      final line = purchaseLineOf(
        c.product,
        printed,
        restock: c.restock,
        batch: l['batch_no'],
        expiry: expiry,
      );
      return PurchaseDraftLine(
        product: line.product,
        quantityAdded: line.quantityAdded,
        restockTarget: line.restockTarget,
        newProductKey: c.newProductKey,
        bill: printed,
      );
    } on FormatException {
      // Falls through: the numbers cannot belong together.
    }
  }
  return PurchaseDraftLine(
    product: PurchaseDraftLine.productFromJson({
      ...PurchaseDraftLine.productJson(c.product),
      'quantity_cache': 0,
      'purchase_batch_no': l['batch_no'],
      'purchase_expiry': expiry?.toIso8601String(),
    }),
    quantityAdded: 0,
    restockTarget: c.restock ? c.product : null,
    newProductKey: c.newProductKey,
    bill: PurchaseLineBill.fromJson({
      ...printed.toJson(),
      if (printed.isPriced) 'quantity': null,
    }),
  );
}

/// The printed amount is quantity × rate less discount, with or without GST.
bool _agrees(PhotoFields line, PurchaseLineBill bill) {
  final amount = purchasePaiseOrNull(line['amount']);
  if (amount == null || line['amount'] == null || !bill.isPriced) return false;
  try {
    final sum = bill.amounts(costIncludesTax: false);
    // Printed rates are rounded, which many pieces add up. It never hides a
    // whole piece.
    final allowed = math.min(
      1 + double.parse(bill.quantity!) * .5,
      double.parse(bill.rate!) * 40,
    );
    return [
      sum.taxable,
      sum.taxable + sum.tax,
    ].any((value) => (value - amount).abs() <= _paise(allowed));
  } on FormatException {
    return false;
  }
}

PurchaseDraftLine _marked(
  PhotoChoice c,
  PurchaseDraftLine line, {
  required bool totalMatches,
  required bool askGst,
}) {
  final l = c.line, bill = line.bill!;
  final marks = <String>{
    for (final field in l.unclear)
      // These change neither stock nor money, or were settled with the item.
      if (!const {'name', 'hsn_code', 'mrp', 'amount', 'unit'}.contains(field))
        if (field != 'pack_size' || c.packSize == null)
          field == 'discount_percent' ? 'discount' : field,
  };
  if (l['quantity'] == null) marks.add('quantity');
  if (l['rate'] == null) marks.add('rate');
  if (line.quantityAdded == 0) {
    if (l['quantity'] != null && l['rate'] != null) {
      marks.addAll(['quantity', 'rate']);
    }
  } else if (l['amount'] == null || l.unclear.contains('amount')) {
    if (!totalMatches) marks.addAll(['quantity', 'rate']);
  } else if (!_agrees(l, bill)) {
    marks.addAll(['quantity', 'rate']);
    if (bill.discount != null) marks.add('discount');
  }
  // It does not say whether 5 free are boxes or pieces.
  if (bill.packSize != null && bill.freeQuantity != null) {
    marks.add('free_quantity');
  }
  if (askGst && bill.gstPercent != null) marks.add('gst_percent');
  // A cost far from the last one usually means boxes were read as pieces.
  final last = c.product.purchasePrice, now = line.product.purchasePrice;
  if (c.restock &&
      line.quantityAdded > 0 &&
      last > 0 &&
      (now > last * 2.5 || now * 2.5 < last)) {
    marks.add('pack_size');
  }
  return line.withProduct(
    line.product,
    bill: bill.copyWith(unclear: marks.toList()),
  );
}
