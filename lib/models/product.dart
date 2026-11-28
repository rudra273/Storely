import 'dart:convert';
import 'dart:math' as math;

/// Stock quantities are doubles (kg, litre, ...). Summing decimal movements
/// drifts by tiny amounts (0.3 - 0.1 - 0.1 = 0.0999...), so stock checks
/// compare with this tolerance instead of exact `>`.
const double stockQuantityEpsilon = 1e-6;

/// True when [requested] is more than [available] beyond float drift.
bool exceedsStock(double requested, double available) =>
    requested > available + stockQuantityEpsilon;

/// What an item is: a stock-tracked [product] or a non-stock [service].
class ItemType {
  static const product = 'product';
  static const service = 'service';

  static String clean(Object? value) =>
      value?.toString() == service ? service : product;
}

/// GST taxability of an item. [none] (non-GST supply) and [exempt] always
/// compute zero GST and cess; the snapshot keeps them apart for GST returns.
class TaxType {
  static const taxable = 'taxable';
  static const exempt = 'exempt';
  static const none = 'none';

  static String clean(Object? value) {
    final text = value?.toString();
    return text == exempt || text == none ? text! : taxable;
  }

  static String? cleanOptional(Object? value) {
    final text = value?.toString();
    return text == taxable || text == exempt || text == none ? text : null;
  }
}

/// Whether an item's stored price already includes GST + cess. Values match
/// the bill tax modes (`Bill.taxModeInclusive` / `Bill.taxModeExclusive`), so a
/// sales mode can be copied onto a bill line as its per-line tax mode. Null
/// means "follow the bill's tax mode" (items saved before v32).
class PriceTaxMode {
  static const withTax = 'inclusive';
  static const withoutTax = 'exclusive';

  static String? cleanOptional(Object? value) {
    final text = value?.toString();
    return text == withTax || text == withoutTax ? text : null;
  }

  static String label(String? mode) =>
      mode == withoutTax ? 'Without Tax' : 'With Tax';
}

/// Standard GST slabs offered by the item GST selector.
const gstRatePresets = <double>[0, 5, 12, 18, 28];

/// Every GST rate the Storely API accepts. Less common slabs (0.25%, 3%, 40%)
/// are offered under "Other rate"; no other value can be saved.
const allowedGstRates = <double>[0, 0.25, 3, 5, 12, 18, 28, 40];

/// True when [rate] is a GST rate the API accepts.
bool isAllowedGstRate(double rate) =>
    allowedGstRates.any((allowed) => (allowed - rate).abs() < 1e-9);

/// Common compensation cess rates offered by the cess picker.
const cessRatePresets = <double>[1, 3, 5, 12, 15, 22];

String _percentText(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

/// Short label for an item's tax setting, e.g. "GST 28% + Cess 12%".
String taxLabel(String taxType, double? gstPercent, double cessPercent) {
  switch (TaxType.clean(taxType)) {
    case TaxType.none:
      return 'None';
    case TaxType.exempt:
      return 'Tax Exempt';
  }
  final gst = 'GST ${_percentText(gstPercent ?? 0)}%';
  return cessPercent > 0 ? '$gst + Cess ${_percentText(cessPercent)}%' : gst;
}

/// EAN-13 check digit for a 12-digit [body].
int ean13CheckDigit(String body) {
  var sum = 0;
  for (var i = 0; i < body.length; i++) {
    final digit = body.codeUnitAt(i) - 48;
    sum += i.isEven ? digit : digit * 3;
  }
  return (10 - sum % 10) % 10;
}

class ProductSource {
  static const mobile = 'mobile';
  static const imported = 'imported';
}

class Product {
  static const presetUnits = [
    'pcs',
    'pkt',
    'kg',
    'g',
    'mtr',
    'sqft',
    'box',
    'dozen',
    'ltr',
    'ml',
  ];

  final int? id;
  final String uuid;
  final String shopId;
  final String? productCode;
  final String? barcode;
  final String name;
  final String? hsnCode;
  final String? hsnType;
  final String? hsnDescription;
  final int? categoryId;
  final String? category;
  final int? supplierId;
  final String? supplier;
  final double sellingPrice;
  final double purchasePrice;
  final double? gstPercent;
  final double? overheadCost;
  final double? profitMarginPercent;
  final bool directPriceToggle;
  final double? manualPrice;
  final double quantity;

  /// [ItemType.product] or [ItemType.service]. Services never track stock.
  final String itemType;

  /// [TaxType.taxable], [TaxType.exempt] or [TaxType.none].
  final String taxType;

  /// Compensation cess % charged on the taxable value (0 = none).
  final double cessPercent;

  /// [PriceTaxMode] of [sellingPrice]; null follows the bill's tax mode.
  final String? salesTaxMode;

  /// [PriceTaxMode] of [purchasePrice]; informational, null = unspecified.
  final String? purchaseTaxMode;

  /// Optional free-text description / notes for the item.
  final String? description;

  /// False for services and loose items: billing never checks or warns
  /// about their stock.
  final bool trackStock;

  /// Stock at or below this is "running low"; null uses the shop default.
  final double? reorderLevel;

  /// Maximum retail price printed on the pack (optional). Not the selling
  /// price: shops often sell below MRP. ([mrp] is a legacy alias for the
  /// selling price.)
  final double? printedMrp;

  /// Batch and expiry of the stock being added in this purchase. Not stored
  /// on the product: recorded on the purchase's stock movement.
  final String? purchaseBatchNo;
  final DateTime? purchaseExpiry;
  final int? unitId;
  final String? unit;
  final String source;
  final String? deviceId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  Product({
    this.id,
    String? uuid,
    this.shopId = '',
    String? itemCode,
    String? productCode,
    String? barcode,
    required this.name,
    String? hsnCode,
    String? hsnType,
    String? hsnDescription,
    this.categoryId,
    this.category,
    this.supplierId,
    this.supplier,
    double? mrp,
    double? sellingPrice,
    double? purchasePrice,
    this.gstPercent,
    this.overheadCost,
    this.profitMarginPercent,
    this.directPriceToggle = false,
    this.manualPrice,
    required num quantity,
    String itemType = ItemType.product,
    String taxType = TaxType.taxable,
    double cessPercent = 0,
    String? salesTaxMode,
    String? purchaseTaxMode,
    String? description,
    bool trackStock = true,
    this.reorderLevel,
    this.printedMrp,
    this.purchaseBatchNo,
    this.purchaseExpiry,
    this.unitId,
    this.unit,
    this.source = ProductSource.mobile,
    this.deviceId,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.deletedAt,
  }) : uuid = uuid ?? '',
       productCode = _cleanOptional(productCode ?? itemCode),
       barcode = _cleanOptional(barcode),
       hsnCode = _cleanHsnCode(hsnCode),
       hsnType = _cleanOptional(hsnType),
       hsnDescription = _cleanOptional(hsnDescription),
       sellingPrice = sellingPrice ?? mrp ?? 0,
       purchasePrice = purchasePrice ?? sellingPrice ?? mrp ?? 0,
       quantity = quantity.toDouble(),
       itemType = ItemType.clean(itemType),
       taxType = TaxType.clean(taxType),
       cessPercent = cessPercent.isFinite && cessPercent > 0 ? cessPercent : 0,
       salesTaxMode = PriceTaxMode.cleanOptional(salesTaxMode),
       purchaseTaxMode = PriceTaxMode.cleanOptional(purchaseTaxMode),
       description = _cleanOptional(description),
       trackStock = ItemType.clean(itemType) == ItemType.service
           ? false
           : trackStock,
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? createdAt ?? DateTime.now();

  String? get itemCode => productCode;

  bool get isService => itemType == ItemType.service;

  /// Goods use HSN codes; services use SAC codes.
  String get taxCodeLabel => isService ? 'SAC' : 'HSN';

  /// Tracked stock at or below this product's reorder level (or the shop
  /// default [shopThreshold] when it has none).
  bool isLowStock(num shopThreshold) {
    if (!trackStock) return false;
    final threshold = reorderLevel ?? shopThreshold.toDouble();
    if (!quantity.isFinite || !threshold.isFinite) return quantity <= threshold;
    // Warning classification only: a few binary rounding bits cover SQLite REAL
    // sums and near-zero cancellation, without stock movement's broad 1e-6.
    final magnitude = math.max(1.0, math.max(quantity.abs(), threshold.abs()));
    final roundoff = 2 * 2.220446049250313e-16 * magnitude;
    return quantity <= threshold + roundoff;
  }

  double get mrp => sellingPrice;
  bool get isImported => source == ProductSource.imported;
  String get sourceLabel => isImported ? 'Imported' : 'In-app';

  String get priceLabel {
    final amount = sellingPrice.toStringAsFixed(
      sellingPrice == sellingPrice.roundToDouble() ? 0 : 2,
    );
    return unit == null || unit!.trim().isEmpty
        ? '₹$amount'
        : '₹$amount / ${unit!.trim()}';
  }

  String get quantityLabel {
    final amount = quantity.toStringAsFixed(
      quantity == quantity.roundToDouble() ? 0 : 2,
    );
    return unit == null || unit!.trim().isEmpty
        ? amount
        : '$amount ${unit!.trim()}';
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'uuid': uuid,
    'shop_id': shopId,
    'product_code': productCode,
    'barcode': barcode,
    'name': name,
    'hsn_code': hsnCode,
    'hsn_type': hsnType,
    'hsn_description': hsnDescription,
    'category_id': categoryId,
    'supplier_id': supplierId,
    'selling_price': sellingPrice,
    'purchase_price': purchasePrice,
    'gst_percent': gstPercent,
    'overhead_cost': overheadCost,
    'profit_margin_percent': profitMarginPercent,
    'direct_price_toggle': directPriceToggle ? 1 : 0,
    'manual_price': manualPrice,
    'quantity_cache': quantity,
    'item_type': itemType,
    'tax_type': taxType,
    'cess_percent': cessPercent,
    'sales_tax_mode': salesTaxMode,
    'purchase_tax_mode': purchaseTaxMode,
    'description': description,
    'track_stock': trackStock ? 1 : 0,
    'reorder_level': reorderLevel,
    'mrp_price': printedMrp,
    'unit_id': unitId,
    'source': source,
    'device_id': deviceId,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
  };

  factory Product.fromMap(Map<String, dynamic> map) => Product(
    id: map['id'] as int?,
    uuid: map['uuid'] as String? ?? '',
    shopId: map['shop_id'] as String? ?? '',
    productCode: map['product_code'] as String? ?? map['item_code'] as String?,
    barcode: map['barcode'] as String?,
    name: map['name'] as String,
    hsnCode: map['hsn_code'] as String?,
    hsnType: map['hsn_type'] as String?,
    hsnDescription: map['hsn_description'] as String?,
    categoryId: map['category_id'] as int?,
    category: _cleanOptional(
      map['category_name'] as String? ?? map['category'] as String?,
    ),
    supplierId: map['supplier_id'] as int?,
    supplier: _cleanOptional(
      map['supplier_name'] as String? ?? map['supplier'] as String?,
    ),
    sellingPrice:
        (map['selling_price'] as num?)?.toDouble() ??
        (map['mrp'] as num?)?.toDouble() ??
        0,
    purchasePrice:
        (map['purchase_price'] as num?)?.toDouble() ??
        (map['selling_price'] as num?)?.toDouble() ??
        (map['mrp'] as num?)?.toDouble() ??
        0,
    gstPercent: (map['gst_percent'] as num?)?.toDouble(),
    overheadCost: (map['overhead_cost'] as num?)?.toDouble(),
    profitMarginPercent: (map['profit_margin_percent'] as num?)?.toDouble(),
    directPriceToggle: (map['direct_price_toggle'] as int? ?? 0) == 1,
    manualPrice: (map['manual_price'] as num?)?.toDouble(),
    quantity:
        (map['quantity_cache'] as num?)?.toDouble() ??
        (map['quantity'] as num?)?.toDouble() ??
        0,
    itemType: ItemType.clean(map['item_type']),
    taxType: TaxType.clean(map['tax_type']),
    cessPercent: (map['cess_percent'] as num?)?.toDouble() ?? 0,
    salesTaxMode: map['sales_tax_mode'] as String?,
    purchaseTaxMode: map['purchase_tax_mode'] as String?,
    description: map['description'] as String?,
    trackStock: (map['track_stock'] as num? ?? 1) != 0,
    reorderLevel: (map['reorder_level'] as num?)?.toDouble(),
    printedMrp: (map['mrp_price'] as num?)?.toDouble(),
    unitId: map['unit_id'] as int?,
    unit: _cleanOptional(map['unit_name'] as String? ?? map['unit'] as String?),
    source: map['source'] as String? ?? ProductSource.mobile,
    deviceId: map['device_id'] as String?,
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt:
        DateTime.tryParse(map['updated_at']?.toString() ?? '') ??
        DateTime.parse(map['created_at'] as String),
    deletedAt: map['deleted_at'] == null
        ? null
        : DateTime.tryParse(map['deleted_at'] as String),
  );

  /// This existing product restocked from an import file [row]. Only what
  /// the file provides is overwritten, so columns the file lacks (HSN, GST %,
  /// barcode, category, pricing rules...) are kept instead of wiped.
  Product withImportRow(Product row, {required bool applySupplier}) {
    final sellingPrice = row.manualPrice;
    return copyWith(
      purchasePrice: row.purchasePrice,
      productCode: row.productCode,
      barcode: row.barcode,
      category: row.category,
      unit: row.unit,
      hsnCode: row.hsnCode,
      gstPercent: row.gstPercent,
      reorderLevel: row.reorderLevel,
      printedMrp: row.printedMrp,
      supplier: applySupplier ? row.supplier : null,
      directPriceToggle: sellingPrice == null ? null : true,
      manualPrice: sellingPrice,
      sellingPrice: sellingPrice,
      source: ProductSource.imported,
    );
  }

  Product copyWith({
    int? id,
    String? uuid,
    String? shopId,
    bool clearItemCode = false,
    String? itemCode,
    String? productCode,
    bool clearBarcode = false,
    String? barcode,
    String? name,
    bool clearHsnCode = false,
    String? hsnCode,
    bool clearHsnType = false,
    String? hsnType,
    bool clearHsnDescription = false,
    String? hsnDescription,
    bool clearCategory = false,
    int? categoryId,
    String? category,
    bool clearSupplier = false,
    int? supplierId,
    String? supplier,
    double? mrp,
    double? sellingPrice,
    double? purchasePrice,
    bool clearGstPercent = false,
    double? gstPercent,
    bool clearOverheadCost = false,
    double? overheadCost,
    bool clearProfitMarginPercent = false,
    double? profitMarginPercent,
    bool? directPriceToggle,
    bool clearManualPrice = false,
    double? manualPrice,
    num? quantity,
    String? itemType,
    String? taxType,
    double? cessPercent,
    bool clearSalesTaxMode = false,
    String? salesTaxMode,
    bool clearPurchaseTaxMode = false,
    String? purchaseTaxMode,
    bool clearDescription = false,
    String? description,
    bool? trackStock,
    bool clearReorderLevel = false,
    double? reorderLevel,
    bool clearPrintedMrp = false,
    double? printedMrp,
    String? purchaseBatchNo,
    DateTime? purchaseExpiry,
    bool clearUnit = false,
    int? unitId,
    String? unit,
    String? source,
    String? deviceId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) => Product(
    id: id ?? this.id,
    uuid: uuid ?? this.uuid,
    shopId: shopId ?? this.shopId,
    productCode: clearItemCode
        ? null
        : productCode ?? itemCode ?? this.productCode,
    barcode: clearBarcode ? null : barcode ?? this.barcode,
    name: name ?? this.name,
    hsnCode: clearHsnCode ? null : hsnCode ?? this.hsnCode,
    hsnType: clearHsnType ? null : hsnType ?? this.hsnType,
    hsnDescription: clearHsnDescription
        ? null
        : hsnDescription ?? this.hsnDescription,
    categoryId: clearCategory ? null : categoryId ?? this.categoryId,
    category: clearCategory ? null : category ?? this.category,
    supplierId: clearSupplier ? null : supplierId ?? this.supplierId,
    supplier: clearSupplier ? null : supplier ?? this.supplier,
    sellingPrice: sellingPrice ?? mrp ?? this.sellingPrice,
    purchasePrice: purchasePrice ?? this.purchasePrice,
    gstPercent: clearGstPercent ? null : gstPercent ?? this.gstPercent,
    overheadCost: clearOverheadCost ? null : overheadCost ?? this.overheadCost,
    profitMarginPercent: clearProfitMarginPercent
        ? null
        : profitMarginPercent ?? this.profitMarginPercent,
    directPriceToggle: directPriceToggle ?? this.directPriceToggle,
    manualPrice: clearManualPrice ? null : manualPrice ?? this.manualPrice,
    quantity: quantity ?? this.quantity,
    itemType: itemType ?? this.itemType,
    taxType: taxType ?? this.taxType,
    cessPercent: cessPercent ?? this.cessPercent,
    salesTaxMode: clearSalesTaxMode ? null : salesTaxMode ?? this.salesTaxMode,
    purchaseTaxMode: clearPurchaseTaxMode
        ? null
        : purchaseTaxMode ?? this.purchaseTaxMode,
    description: clearDescription ? null : description ?? this.description,
    trackStock: trackStock ?? this.trackStock,
    reorderLevel: clearReorderLevel ? null : reorderLevel ?? this.reorderLevel,
    printedMrp: clearPrintedMrp ? null : printedMrp ?? this.printedMrp,
    purchaseBatchNo: purchaseBatchNo ?? this.purchaseBatchNo,
    purchaseExpiry: purchaseExpiry ?? this.purchaseExpiry,
    unitId: clearUnit ? null : unitId ?? this.unitId,
    unit: clearUnit ? null : unit ?? this.unit,
    source: source ?? this.source,
    deviceId: deviceId ?? this.deviceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: clearDeletedAt ? null : deletedAt ?? this.deletedAt,
  );

  String toQrData() {
    final map = <String, dynamic>{
      'uuid': uuid,
      'name': name,
      'mrp': sellingPrice,
      'qty': quantity,
    };
    if (id != null) map['id'] = id;
    final unitValue = unit?.trim();
    if (unitValue != null && unitValue.isNotEmpty) map['unit'] = unitValue;
    if (productCode != null) map['code'] = productCode;
    if (barcode != null) map['barcode'] = barcode;
    if (hsnCode != null) map['hsn'] = hsnCode;
    if (category != null) map['cat'] = category;
    return jsonEncode(map);
  }

  static String? _cleanOptional(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static String? _cleanHsnCode(String? value) {
    final digits = value?.replaceAll(RegExp(r'[^0-9]'), '');
    return digits == null || digits.isEmpty ? null : digits;
  }
}
