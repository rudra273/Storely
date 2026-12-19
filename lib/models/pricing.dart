import 'product.dart';
import 'shop_profile.dart';

const billEntryGstRates = <double>[0, 0.25, 3, 5, 12, 18, 28, 40];

/// Shop-wide tax facts that shape every price.
class GlobalPricingSettings {
  final bool gstRegistered;
  final bool showPurchasePriceGlobally;
  final double defaultGstPercent;

  const GlobalPricingSettings({
    this.gstRegistered = false,
    this.showPurchasePriceGlobally = false,
    this.defaultGstPercent = 18,
  });

  factory GlobalPricingSettings.fromStoredValues(Map<String, String?> values) {
    final scheme = GstScheme.clean(
      values['gst_scheme'],
      fallbackRegistered: values['gst_registered'] == '1',
    );
    final rate = double.tryParse(values['default_gst_percent'] ?? '');
    return GlobalPricingSettings(
      gstRegistered: scheme == GstScheme.regular,
      showPurchasePriceGlobally: values['show_purchase_price_globally'] == '1',
      defaultGstPercent: rate != null && billEntryGstRates.contains(rate)
          ? rate
          : 18,
    );
  }

  GlobalPricingSettings copyWith({
    bool? gstRegistered,
    bool? showPurchasePriceGlobally,
    double? defaultGstPercent,
  }) => GlobalPricingSettings(
    gstRegistered: gstRegistered ?? this.gstRegistered,
    showPurchasePriceGlobally:
        showPurchasePriceGlobally ?? this.showPurchasePriceGlobally,
    defaultGstPercent: defaultGstPercent ?? this.defaultGstPercent,
  );
}

/// A category's defaults for new items: GST, cess and HSN.
class CategoryPricingSettings {
  final int? id;
  final String name;
  final double? gstPercent;
  final String? hsnCode;
  final String? hsnType;
  final String? hsnDescription;

  /// Default [TaxType] for new items in this category (null = no default).
  final String? taxType;

  /// Default cess % for new items in this category (null = no default).
  final double? cessPercent;

  const CategoryPricingSettings({
    this.id,
    required this.name,
    this.taxType,
    this.cessPercent,
    this.gstPercent,
    this.hsnCode,
    this.hsnType,
    this.hsnDescription,
  });

  factory CategoryPricingSettings.fromMap(Map<String, dynamic> map) {
    return CategoryPricingSettings(
      id: map['id'] as int?,
      name: map['name'] as String,
      gstPercent: _optionalDouble(map['gst_percent']),
      hsnCode: _cleanHsnCode(map['hsn_code']?.toString()),
      hsnType: _cleanOptional(map['hsn_type']?.toString()),
      hsnDescription: _cleanOptional(map['hsn_description']?.toString()),
      taxType: TaxType.cleanOptional(map['tax_type']),
      cessPercent: _optionalDouble(map['cess_percent']),
    );
  }

  /// True when the category carries any default tax setting for new items.
  bool get hasTaxDefault =>
      taxType != null || gstPercent != null || cessPercent != null;

  Map<String, dynamic> toPricingMap() => {
    'gst_percent': gstPercent,
    'hsn_code': hsnCode,
    'hsn_type': hsnType,
    'hsn_description': hsnDescription,
    'tax_type': taxType,
    'cess_percent': cessPercent,
  };

  CategoryPricingSettings copyWith({
    String? name,
    double? gstPercent,
    bool clearGstPercent = false,
    String? hsnCode,
    bool clearHsnCode = false,
    String? hsnType,
    bool clearHsnType = false,
    String? hsnDescription,
    bool clearHsnDescription = false,
    String? taxType,
    bool clearTaxType = false,
    double? cessPercent,
    bool clearCessPercent = false,
  }) {
    return CategoryPricingSettings(
      id: id,
      name: name ?? this.name,
      taxType: clearTaxType ? null : taxType ?? this.taxType,
      cessPercent: clearCessPercent ? null : cessPercent ?? this.cessPercent,
      gstPercent: clearGstPercent ? null : gstPercent ?? this.gstPercent,
      hsnCode: clearHsnCode ? null : hsnCode ?? this.hsnCode,
      hsnType: clearHsnType ? null : hsnType ?? this.hsnType,
      hsnDescription: clearHsnDescription
          ? null
          : hsnDescription ?? this.hsnDescription,
    );
  }
}

/// How an item's selling price splits into cost, GST and profit.
class PriceBreakdown {
  final int? productId;
  final String productName;
  final String? unit;
  final double purchasePrice;
  final double gstPercent;
  final bool gstRegistered;

  /// What one unit costs the shop: the pre-tax purchase price, plus the
  /// purchase GST when the shop cannot claim it back (not registered).
  final double totalCost;
  final double inputTaxAmount;
  final double outputGstAmount;
  final double preGstSellingPrice;
  final double sellingPrice;
  final double profitAmount;

  const PriceBreakdown({
    this.productId,
    required this.productName,
    this.unit,
    required this.purchasePrice,
    required this.gstPercent,
    required this.gstRegistered,
    required this.totalCost,
    required this.inputTaxAmount,
    required this.outputGstAmount,
    required this.preGstSellingPrice,
    required this.sellingPrice,
    required this.profitAmount,
  });
}

class PricingCalculator {
  const PricingCalculator._();

  /// Splits [product]'s own selling price; the price is never derived.
  static PriceBreakdown resolveProductPrice(
    Product product,
    GlobalPricingSettings global,
  ) {
    // Exempt and non-GST items never carry GST, whatever the rate field says.
    final gstPercent = product.taxType == TaxType.taxable
        ? product.gstPercent ?? 0.0
        : 0.0;
    final gstRate = gstPercent / 100;
    final gstRegistered = global.gstRegistered;

    final purchaseBase = product.purchaseTaxMode == PriceTaxMode.withTax
        ? product.purchasePrice / (1 + gstRate)
        : product.purchasePrice;
    final purchaseGst = gstRegistered ? 0.0 : purchaseBase * gstRate;
    final totalCost = purchaseBase + purchaseGst;

    final sellingPrice = product.sellingPrice;
    // A price includes GST unless the item says "Without Tax".
    final includesTax = product.salesTaxMode != PriceTaxMode.withoutTax;
    final preGstSellingPrice = gstRegistered && includesTax
        ? sellingPrice / (1 + gstRate)
        : sellingPrice;
    final outputGstAmount = !gstRegistered
        ? 0.0
        : includesTax
        ? sellingPrice - preGstSellingPrice
        : preGstSellingPrice * gstRate;
    return PriceBreakdown(
      productId: product.id,
      productName: product.name,
      unit: product.unit,
      purchasePrice: product.purchasePrice,
      gstPercent: gstPercent,
      gstRegistered: gstRegistered,
      totalCost: totalCost,
      inputTaxAmount: purchaseGst,
      outputGstAmount: outputGstAmount,
      preGstSellingPrice: preGstSellingPrice,
      sellingPrice: sellingPrice,
      profitAmount: preGstSellingPrice - totalCost,
    );
  }
}

double? _optionalDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

String? _cleanOptional(String? value) {
  final trimmed = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

String? _cleanHsnCode(String? value) {
  final digits = value?.replaceAll(RegExp(r'[^0-9]'), '');
  return digits == null || digits.isEmpty ? null : digits;
}
