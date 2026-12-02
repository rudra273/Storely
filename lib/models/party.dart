import 'dart:convert';

/// Whether a party buys from the shop or sells to it.
class PartyType {
  static const customer = 'customer';
  static const supplier = 'supplier';

  static const values = [customer, supplier];

  static String clean(Object? value) =>
      value?.toString() == supplier ? supplier : customer;

  static String label(String type) =>
      type == supplier ? 'Supplier' : 'Customer';
}

/// A customer or supplier: who the shop sells to or buys from.
///
/// The opening balance is signed: positive means the party owes the shop
/// (To Collect), negative means the shop owes the party (To Pay).
class Party {
  static const walkInName = 'Walk-in Customer';

  final int? id;
  final String uuid;
  final String shopId;
  final String type;
  final String name;
  final String? phone;
  final String? email;
  final String? gstin;
  final String? gstLegalName;
  final String? gstTradeName;
  final String? gstRegistrationStatus;
  final String? gstTaxpayerType;
  final DateTime? gstVerifiedAt;
  final String? gstSource;
  final String? placeOfSupplyStateCode;
  final String? pan;
  final String? billingAddress;
  final String? shippingAddress;
  final double openingBalance;

  /// One of the shop's party categories ([PartySettings.categories]).
  final String? category;

  /// Values of the shop's custom fields, keyed by [PartyCustomField.id].
  final Map<String, String> customFields;
  final int? creditPeriodDays;
  final double? creditLimit;
  final String? notes;
  final String? deviceId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  Party({
    this.id,
    this.uuid = '',
    this.shopId = '',
    String type = PartyType.customer,
    required String name,
    String? phone,
    String? email,
    String? gstin,
    String? gstLegalName,
    String? gstTradeName,
    String? gstRegistrationStatus,
    String? gstTaxpayerType,
    this.gstVerifiedAt,
    String? gstSource,
    String? placeOfSupplyStateCode,
    String? pan,
    String? billingAddress,
    String? shippingAddress,
    this.openingBalance = 0,
    String? category,
    Map<String, String> customFields = const {},
    this.creditPeriodDays,
    this.creditLimit,
    String? notes,
    this.deviceId,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.deletedAt,
  }) : type = PartyType.clean(type),
       name = cleanText(name) ?? '',
       phone = cleanPhone(phone),
       email = cleanText(email),
       gstin = _cleanCode(gstin),
       gstLegalName = cleanText(gstLegalName),
       gstTradeName = cleanText(gstTradeName),
       gstRegistrationStatus = cleanText(gstRegistrationStatus),
       gstTaxpayerType = cleanText(gstTaxpayerType),
       gstSource = cleanText(gstSource),
       placeOfSupplyStateCode = _cleanStateCode(placeOfSupplyStateCode),
       pan = _cleanCode(pan),
       billingAddress = cleanText(billingAddress),
       shippingAddress = cleanText(shippingAddress),
       category = cleanText(category),
       customFields = _cleanFields(customFields),
       notes = cleanText(notes),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? createdAt ?? DateTime.now();

  bool get isSupplier => type == PartyType.supplier;
  bool get isCustomer => type == PartyType.customer;

  factory Party.fromMap(Map<String, dynamic> map) {
    DateTime? date(Object? value) =>
        value == null ? null : DateTime.tryParse(value.toString());
    final createdAt = date(map['created_at']) ?? DateTime.now();
    return Party(
      id: map['id'] as int?,
      uuid: map['uuid'] as String? ?? '',
      shopId: map['shop_id'] as String? ?? '',
      type: PartyType.clean(map['party_type']),
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      gstin: map['gstin'] as String?,
      gstLegalName: map['gst_legal_name'] as String?,
      gstTradeName: map['gst_trade_name'] as String?,
      gstRegistrationStatus: map['gst_registration_status'] as String?,
      gstTaxpayerType: map['gst_taxpayer_type'] as String?,
      gstVerifiedAt: date(map['gst_verified_at']),
      gstSource: map['gst_source'] as String?,
      placeOfSupplyStateCode: map['place_of_supply_state_code'] as String?,
      pan: map['pan'] as String?,
      billingAddress: map['billing_address'] as String?,
      shippingAddress: map['shipping_address'] as String?,
      openingBalance: (map['opening_balance'] as num?)?.toDouble() ?? 0,
      category: map['category'] as String?,
      customFields: _decodeFields(map['custom_fields']),
      creditPeriodDays: (map['credit_period_days'] as num?)?.toInt(),
      creditLimit: (map['credit_limit'] as num?)?.toDouble(),
      notes: map['notes'] as String?,
      deviceId: map['device_id'] as String?,
      createdAt: createdAt,
      updatedAt: date(map['updated_at']) ?? createdAt,
      deletedAt: date(map['deleted_at']),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'uuid': uuid,
    'shop_id': shopId,
    'party_type': type,
    'name': name,
    'phone': phone,
    'email': email,
    'gstin': gstin,
    'gst_legal_name': gstLegalName,
    'gst_trade_name': gstTradeName,
    'gst_registration_status': gstRegistrationStatus,
    'gst_taxpayer_type': gstTaxpayerType,
    'gst_verified_at': gstVerifiedAt?.toIso8601String(),
    'gst_source': gstSource,
    'place_of_supply_state_code': placeOfSupplyStateCode,
    'pan': pan,
    'billing_address': billingAddress,
    'shipping_address': shippingAddress,
    'opening_balance': openingBalance,
    'category': category,
    'custom_fields': customFields.isEmpty ? null : jsonEncode(customFields),
    'credit_period_days': creditPeriodDays,
    'credit_limit': creditLimit,
    'notes': notes,
    'device_id': deviceId,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
  };

  Party copyWith({
    int? id,
    String? uuid,
    String? shopId,
    String? type,
    String? name,
    String? phone,
    bool clearPhone = false,
    String? email,
    bool clearEmail = false,
    String? gstin,
    bool clearGstin = false,
    String? gstLegalName,
    String? gstTradeName,
    String? gstRegistrationStatus,
    String? gstTaxpayerType,
    DateTime? gstVerifiedAt,
    String? gstSource,
    bool clearGstDetails = false,
    String? placeOfSupplyStateCode,
    String? pan,
    bool clearPan = false,
    String? billingAddress,
    bool clearBillingAddress = false,
    String? shippingAddress,
    bool clearShippingAddress = false,
    double? openingBalance,
    String? category,
    bool clearCategory = false,
    Map<String, String>? customFields,
    int? creditPeriodDays,
    bool clearCreditPeriod = false,
    double? creditLimit,
    bool clearCreditLimit = false,
    String? notes,
    bool clearNotes = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) => Party(
    id: id ?? this.id,
    uuid: uuid ?? this.uuid,
    shopId: shopId ?? this.shopId,
    type: type ?? this.type,
    name: name ?? this.name,
    phone: clearPhone ? null : phone ?? this.phone,
    email: clearEmail ? null : email ?? this.email,
    gstin: clearGstin ? null : gstin ?? this.gstin,
    gstLegalName: clearGstDetails ? null : gstLegalName ?? this.gstLegalName,
    gstTradeName: clearGstDetails ? null : gstTradeName ?? this.gstTradeName,
    gstRegistrationStatus: clearGstDetails
        ? null
        : gstRegistrationStatus ?? this.gstRegistrationStatus,
    gstTaxpayerType: clearGstDetails
        ? null
        : gstTaxpayerType ?? this.gstTaxpayerType,
    gstVerifiedAt: clearGstDetails ? null : gstVerifiedAt ?? this.gstVerifiedAt,
    gstSource: clearGstDetails ? null : gstSource ?? this.gstSource,
    placeOfSupplyStateCode:
        placeOfSupplyStateCode ?? this.placeOfSupplyStateCode,
    pan: clearPan ? null : pan ?? this.pan,
    billingAddress: clearBillingAddress
        ? null
        : billingAddress ?? this.billingAddress,
    shippingAddress: clearShippingAddress
        ? null
        : shippingAddress ?? this.shippingAddress,
    openingBalance: openingBalance ?? this.openingBalance,
    category: clearCategory ? null : category ?? this.category,
    customFields: customFields ?? this.customFields,
    creditPeriodDays: clearCreditPeriod
        ? null
        : creditPeriodDays ?? this.creditPeriodDays,
    creditLimit: clearCreditLimit ? null : creditLimit ?? this.creditLimit,
    notes: clearNotes ? null : notes ?? this.notes,
    deviceId: deviceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt ?? this.deletedAt,
  );

  /// Trims and collapses whitespace; blank becomes null.
  static String? cleanText(String? value) {
    final trimmed = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  /// Digits only, with India's 91 in front of a 10-digit number, so the
  /// same phone always matches; blank becomes null.
  static String? cleanPhone(String? value) {
    final digits = value?.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits == null || digits.isEmpty || digits == '91') return null;
    return digits.length == 10 ? '91$digits' : digits;
  }

  static Map<String, String> _cleanFields(Map<String, String> fields) => {
    for (final entry in fields.entries) entry.key: ?cleanText(entry.value),
  };

  static Map<String, String> _decodeFields(Object? value) {
    if (value is! String || value.isEmpty) return const {};
    try {
      final decoded = jsonDecode(value);
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries)
          entry.key.toString(): entry.value.toString(),
      };
    } on FormatException {
      return const {};
    }
  }

  static String? _cleanCode(String? value) {
    final cleaned = value?.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    return cleaned == null || cleaned.isEmpty ? null : cleaned;
  }

  static String? _cleanStateCode(String? value) {
    final digits = value?.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits == null || digits.isEmpty) return null;
    return digits.padLeft(2, '0').substring(0, 2);
  }
}

/// A party with what it has bought or sold and what is still due.
///
/// [balance] is signed like [Party.openingBalance]: positive is To Collect,
/// negative is To Pay.
class PartySummary {
  final Party party;
  final double balance;
  final double totalBilled;
  final int billCount;
  final DateTime? lastActivityAt;

  const PartySummary({
    required this.party,
    required this.balance,
    this.totalBilled = 0,
    this.billCount = 0,
    this.lastActivityAt,
  });

  double get toCollect => balance > 0.005 ? balance : 0;
  double get toPay => balance < -0.005 ? -balance : 0;
}

/// One line of a party's statement (ledger), newest first.
class PartyStatementEntry {
  final DateTime date;
  final String title;
  final String? reference;

  /// Signed like a party balance: a sale raises it, a payment received
  /// lowers it; a purchase lowers it, a payment made raises it.
  final double amount;
  final double balanceAfter;

  const PartyStatementEntry({
    required this.date,
    required this.title,
    this.reference,
    required this.amount,
    required this.balanceAfter,
  });
}
