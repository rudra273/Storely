/// Shop-wide switches for how items are created and priced.
///
/// Party-wise price lets a customer have their own item prices. Wholesale
/// price and serial tracking are switches only for now; the features behind
/// them come later.
class ItemSettings {
  static const defaultSerialLabel = 'Serial no.';

  /// New items take their category's GST when one is picked.
  final bool categoryGst;
  final bool wholesalePrice;
  final bool partyWisePrice;
  final bool serialTracking;

  /// What the shop calls a unit's serial number, e.g. "IMEI".
  final String serialLabel;
  final bool serialOnInvoice;

  const ItemSettings({
    this.categoryGst = false,
    this.wholesalePrice = false,
    this.partyWisePrice = false,
    this.serialTracking = false,
    this.serialLabel = defaultSerialLabel,
    this.serialOnInvoice = false,
  });

  static const _categoryGstKey = 'item_category_gst';
  static const _wholesalePriceKey = 'item_wholesale_price';
  static const _partyWisePriceKey = 'item_party_wise_price';
  static const _serialTrackingKey = 'item_serial_tracking';
  static const _serialLabelKey = 'item_serial_label';
  static const _serialOnInvoiceKey = 'item_serial_on_invoice';

  static const storageKeys = [
    _categoryGstKey,
    _wholesalePriceKey,
    _partyWisePriceKey,
    _serialTrackingKey,
    _serialLabelKey,
    _serialOnInvoiceKey,
  ];

  factory ItemSettings.fromStoredValues(Map<String, String?> values) {
    final label = values[_serialLabelKey]?.trim();
    return ItemSettings(
      categoryGst: values[_categoryGstKey] == '1',
      wholesalePrice: values[_wholesalePriceKey] == '1',
      partyWisePrice: values[_partyWisePriceKey] == '1',
      serialTracking: values[_serialTrackingKey] == '1',
      serialLabel: label == null || label.isEmpty ? defaultSerialLabel : label,
      serialOnInvoice: values[_serialOnInvoiceKey] == '1',
    );
  }

  Map<String, String> toStoredValues() => {
    _categoryGstKey: _flag(categoryGst),
    _wholesalePriceKey: _flag(wholesalePrice),
    _partyWisePriceKey: _flag(partyWisePrice),
    _serialTrackingKey: _flag(serialTracking),
    _serialLabelKey: serialLabel,
    _serialOnInvoiceKey: _flag(serialOnInvoice),
  };

  ItemSettings copyWith({
    bool? categoryGst,
    bool? wholesalePrice,
    bool? partyWisePrice,
    bool? serialTracking,
    String? serialLabel,
    bool? serialOnInvoice,
  }) => ItemSettings(
    categoryGst: categoryGst ?? this.categoryGst,
    wholesalePrice: wholesalePrice ?? this.wholesalePrice,
    partyWisePrice: partyWisePrice ?? this.partyWisePrice,
    serialTracking: serialTracking ?? this.serialTracking,
    serialLabel: serialLabel ?? this.serialLabel,
    serialOnInvoice: serialOnInvoice ?? this.serialOnInvoice,
  );

  static String _flag(bool value) => value ? '1' : '0';
}
