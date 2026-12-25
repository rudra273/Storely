import '../l10n/app_localizations.dart';
import 'product.dart';
import 'purchase_bill.dart';
import 'purchase_document.dart';

/// A complete local snapshot; UUID, never a SQLite row ID, identifies a restock.
class PurchaseDraftLine {
  final Product product;
  final double quantityAdded;
  final Product? restockTarget;
  final String? importKey;
  final int? importRowNumber;
  final String? newProductKey;
  final bool duplicateApproved;
  final PurchaseLineBill? bill;
  const PurchaseDraftLine({
    required this.product,
    required this.quantityAdded,
    this.restockTarget,
    this.importKey,
    this.importRowNumber,
    this.newProductKey,
    this.duplicateApproved = false,
    this.bill,
  });
  PurchaseDraftLine withProduct(
    Product value, {
    double? quantityAdded,
    Product? restockTarget,
    PurchaseLineBill? bill,
  }) => PurchaseDraftLine(
    product: value,
    quantityAdded: quantityAdded ?? this.quantityAdded,
    restockTarget: restockTarget ?? this.restockTarget,
    importKey: importKey,
    importRowNumber: importRowNumber,
    newProductKey: newProductKey,
    duplicateApproved: duplicateApproved,
    bill: bill ?? this.bill,
  );
  String get name => product.name;
  bool get isRestock => restockTarget != null;

  static Map<String, dynamic> productJson(Product p) => {
    ...p.toMap(),
    'category': p.category,
    'supplier': p.supplier,
    'unit': p.unit,
    'purchase_batch_no': p.purchaseBatchNo,
    'purchase_expiry': p.purchaseExpiry?.toIso8601String(),
  };
  static Product productFromJson(Map<String, dynamic> p) =>
      Product.fromMap(p).copyWith(
        purchaseBatchNo: p['purchase_batch_no'] as String?,
        purchaseExpiry: DateTime.tryParse(
          p['purchase_expiry']?.toString() ?? '',
        ),
      );
  Map<String, dynamic> toJson() => {
    'product': productJson(product),
    'quantity_added': purchaseDecimal(quantityAdded),
    if (importKey != null) 'import_key': importKey,
    if (importRowNumber != null) 'import_row_number': importRowNumber,
    if (newProductKey != null) 'new_product_key': newProductKey,
    if (duplicateApproved) 'duplicate_approved': true,
    if (bill != null) 'bill': bill!.toJson(),
    'restock_target': restockTarget == null
        ? null
        : productJson(restockTarget!),
  };
  factory PurchaseDraftLine.fromJson(Map<String, dynamic> json) =>
      PurchaseDraftLine(
        product: productFromJson(
          Map<String, dynamic>.from(json['product'] as Map),
        ),
        quantityAdded: double.parse(json['quantity_added'] as String),
        importKey: json['import_key'] as String?,
        importRowNumber: json['import_row_number'] as int?,
        newProductKey: json['new_product_key'] as String?,
        duplicateApproved: json['duplicate_approved'] == true,
        bill: json['bill'] == null
            ? null
            : PurchaseLineBill.fromJson(
                Map<String, dynamic>.from(json['bill'] as Map),
              ),
        restockTarget: json['restock_target'] == null
            ? null
            : productFromJson(
                Map<String, dynamic>.from(json['restock_target'] as Map),
              ),
      );
}

/// The purchase line for [bill]: its stock and unit cost worked out. Throws a
/// [FormatException] that says what is wrong.
PurchaseDraftLine purchaseLineOf(
  Product product,
  PurchaseLineBill bill, {
  bool restock = true,
  String? batch,
  DateTime? expiry,
}) {
  final amounts = bill.amounts(costIncludesTax: costIncludesTax(product));
  final quantity = double.parse(
    normalizePurchaseDecimal(amounts.stockQuantity),
  );
  return PurchaseDraftLine(
    product: PurchaseDraftLine.productFromJson({
      ...PurchaseDraftLine.productJson(product),
      'purchase_price': double.parse(amounts.unitCost),
      'quantity_cache': quantity,
      'purchase_batch_no': batch,
      'purchase_expiry': expiry?.toIso8601String(),
    }),
    quantityAdded: quantity,
    restockTarget: restock ? product : null,
    bill: bill,
  );
}

String? _itemGst(Product product) =>
    product.taxType == TaxType.taxable && (product.gstPercent ?? 0) > 0
    ? purchaseDecimal(product.gstPercent!)
    : null;

/// [line] with its item's GST put on the bill, for a plain quantity and cost.
/// [rateIncludesTax] says whether that cost was typed with GST in it.
PurchaseDraftLine withItemGst(
  PurchaseDraftLine line, {
  required bool rateIncludesTax,
  String? gstPercent,
}) {
  final product = line.product;
  final gst = gstPercent ?? _itemGst(product);
  // A line without a quantity brings no stock, so it has nothing to tax.
  if (gst == null || line.quantityAdded <= 0) return line;
  final bill = PurchaseLineBill(
    quantity: purchaseDecimal(line.quantityAdded),
    rate: purchaseDecimal(product.purchasePrice),
    rateIncludesTax: rateIncludesTax,
    gstPercent: gst,
    supplierItemName: line.bill?.supplierItemName,
  );
  return _priced(line, bill);
}

PurchaseDraftLine _priced(PurchaseDraftLine line, PurchaseLineBill bill) {
  final amounts = bill.amounts(costIncludesTax: costIncludesTax(line.product));
  return line.withProduct(
    line.product.copyWith(purchasePrice: double.parse(amounts.unitCost)),
    bill: bill,
  );
}

/// The bill of a new item after its form was edited. The form knows only a
/// quantity, a cost and the item's GST, so whatever else the bill says (free
/// goods, boxes, discount) stays until the quantity or cost is changed.
/// [typedWithGst] says whether this shop types costs with GST in them.
PurchaseDraftLine afterItemForm(
  PurchaseDraftLine before,
  PurchaseDraftLine edited, {
  required bool typedWithGst,
}) {
  final old = before.bill;
  final gst = _itemGst(edited.product);
  final gstChanged = gst != _itemGst(before.product);
  final sameCost = edited.product.purchasePrice == before.product.purchasePrice;
  if (old != null && old.isPriced && sameCost && edited.quantityAdded > 0) {
    final bill = gstChanged
        ? PurchaseLineBill.fromJson({...old.toJson(), 'gst_percent': gst})
        : old;
    if (edited.quantityAdded == before.quantityAdded) {
      return _priced(edited, bill);
    }
    if (old.freeQuantity == null &&
        old.packSize == null &&
        old.discount == null) {
      return _priced(
        edited,
        bill.withQuantity(purchaseDecimal(edited.quantityAdded)),
      );
    }
  }
  return withItemGst(
    edited.withProduct(
      edited.product,
      bill: PurchaseLineBill(supplierItemName: old?.supplierItemName),
    ),
    // An untouched cost is the item's own; a retyped one is as the shop types.
    rateIncludesTax: sameCost ? costIncludesTax(edited.product) : typedWithGst,
    gstPercent: gstChanged ? null : old?.gstPercent,
  );
}

class PurchaseComposerDraft {
  final String uuid;
  final String shopId;
  final int revision;
  final DateTime date;
  final String? supplier;
  final List<PurchaseDraftLine> lines;
  final List<Product> importedRows;
  final PurchaseBillDetails details;
  final DateTime? savedAt;
  const PurchaseComposerDraft({
    required this.uuid,
    required this.shopId,
    required this.revision,
    required this.date,
    this.supplier,
    this.lines = const [],
    this.importedRows = const [],
    this.details = const PurchaseBillDetails(),
    this.savedAt,
  });

  bool get isEmpty =>
      lines.isEmpty &&
      importedRows.isEmpty &&
      supplier == null &&
      details.isEmpty;

  /// Counts the lines that bring stock, as the saved purchase does.
  PurchaseBillTotals get totals => PurchaseBillTotals.of([
    for (final line in lines)
      if ((line.restockTarget ?? line.product).trackStock &&
          line.quantityAdded > 0)
        (product: line.product, quantity: line.quantityAdded, bill: line.bill),
  ], details);

  /// This draft with a percentage discount worked out again for its items.
  PurchaseComposerDraft withPercentDiscount() {
    final percent = details.discountPercent;
    if (percent == null) return this;
    final now = totals;
    return copyWith(
      details: details.change({
        'discount': percentAmount(now.subtotal + now.tax, percent),
      }),
    );
  }

  /// Why this purchase cannot be saved yet, in English, or null when it can.
  String? get problem => problemIn(null);

  String? problemIn(AppLocalizations? l10n) {
    for (final line in lines) {
      final unclear = line.bill?.unclear ?? const [];
      if (unclear.isNotEmpty) {
        final names = purchaseFieldNames(unclear, l10n);
        return l10n?.pbCheckLine(line.name, names) ??
            'Check ${line.name}: $names.';
      }
    }
    return purchaseBillProblem(
      details,
      totals,
      supplier: supplier,
      date: date,
      l10n: l10n,
    );
  }

  PurchaseComposerDraft copyWith({
    int? revision,
    DateTime? date,
    String? supplier,
    bool clearSupplier = false,
    List<PurchaseDraftLine>? lines,
    List<Product>? importedRows,
    PurchaseBillDetails? details,
  }) => PurchaseComposerDraft(
    uuid: uuid,
    shopId: shopId,
    revision: revision ?? this.revision,
    date: date ?? this.date,
    supplier: clearSupplier ? null : supplier ?? this.supplier,
    lines: lines ?? this.lines,
    importedRows: importedRows ?? this.importedRows,
    details: details ?? this.details,
    savedAt: savedAt,
  );
  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'supplier': supplier,
    'lines': [for (final line in lines) line.toJson()],
    'imported_rows': [
      for (final row in importedRows) PurchaseDraftLine.productJson(row),
    ],
    if (!details.isEmpty) 'details': details.toJson(),
  };
  factory PurchaseComposerDraft.fromRow(
    Map<String, dynamic> row,
    Map<String, dynamic> payload,
  ) => PurchaseComposerDraft(
    uuid: row['uuid'] as String,
    shopId: row['shop_id'] as String,
    revision: row['revision'] as int,
    date: DateTime.parse(payload['date'] as String),
    supplier: payload['supplier'] as String?,
    lines: [
      for (final line in payload['lines'] as List)
        PurchaseDraftLine.fromJson(Map<String, dynamic>.from(line as Map)),
    ],
    importedRows: [
      for (final p in payload['imported_rows'] as List)
        PurchaseDraftLine.productFromJson(Map<String, dynamic>.from(p as Map)),
    ],
    details: payload['details'] == null
        ? const PurchaseBillDetails()
        : PurchaseBillDetails.fromJson(
            Map<String, dynamic>.from(payload['details'] as Map),
          ),
    savedAt: DateTime.tryParse(row['updated_at']?.toString() ?? ''),
  );
}
