import 'dart:convert';

import 'gst_states.dart';

/// How the shop is registered under GST. Decides the document type:
/// regular -> TAX INVOICE with GST; composition -> BILL OF SUPPLY, no tax;
/// unregistered -> plain BILL, no GST.
class GstScheme {
  static const regular = 'regular';
  static const composition = 'composition';
  static const unregistered = 'unregistered';
  static const values = [regular, composition, unregistered];

  /// Legend CGST Rule 49 requires on a composition dealer's bill of supply.
  static const compositionLegend =
      'Composition taxable person, not eligible to collect tax on supplies';

  static String clean(String? value, {bool fallbackRegistered = false}) {
    if (values.contains(value)) return value!;
    return fallbackRegistered ? regular : unregistered;
  }

  static String label(String scheme) => switch (scheme) {
    regular => 'GST registered (regular)',
    composition => 'GST composition scheme',
    _ => 'GST not registered',
  };
}

/// What kind of trade the store does; a store can be several at once.
class BusinessType {
  static const retailer = 'retailer';
  static const wholesaler = 'wholesaler';
  static const distributor = 'distributor';
  static const manufacturer = 'manufacturer';
  static const services = 'services';
  static const values = [
    retailer,
    wholesaler,
    distributor,
    manufacturer,
    services,
  ];

  /// Known types from a stored comma list, in canonical order.
  static List<String> parse(String? stored) {
    final picked = (stored ?? '').split(',').map((v) => v.trim()).toSet();
    return values.where(picked.contains).toList();
  }

  static String? encode(Iterable<String> types) {
    final picked = types.toSet();
    final list = values.where(picked.contains).toList();
    return list.isEmpty ? null : list.join(',');
  }
}

/// A free "name = value" line the owner adds, e.g. MSME number or website.
class ShopExtraDetail {
  final String name;
  final String value;

  const ShopExtraDetail(this.name, this.value);

  Map<String, String> toJson() => {'name': name, 'value': value};

  static List<ShopExtraDetail> decode(String? stored) {
    if (stored == null || stored.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(stored);
      if (list is! List) return const [];
      return [
        for (final item in list)
          if (item is Map &&
              (item['name'] ?? '').toString().trim().isNotEmpty &&
              (item['value'] ?? '').toString().trim().isNotEmpty)
            ShopExtraDetail(
              item['name'].toString().trim(),
              item['value'].toString().trim(),
            ),
      ];
    } on FormatException {
      return const [];
    }
  }

  static String? encode(List<ShopExtraDetail> details) {
    final kept = details
        .where((d) => d.name.trim().isNotEmpty && d.value.trim().isNotEmpty)
        .map((d) => ShopExtraDetail(d.name.trim(), d.value.trim()).toJson())
        .toList();
    return kept.isEmpty ? null : jsonEncode(kept);
  }

  @override
  bool operator ==(Object other) =>
      other is ShopExtraDetail && other.name == name && other.value == value;

  @override
  int get hashCode => Object.hash(name, value);
}

class ShopProfile {
  final int? id;
  final String uuid;
  final String name;
  final String? phone;
  final String? email;
  final String? gstin;

  /// Street / building line of the address.
  final String? address;
  final String? city;
  final String? stateCode;
  final String? pincode;
  final String? pan;
  final List<String> businessTypes;
  final String? industryType;
  final bool tdsEnabled;
  final bool tcsEnabled;
  final List<ShopExtraDetail> extraDetails;
  final String gstScheme;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  ShopProfile({
    this.id,
    String? uuid,
    required this.name,
    String? phone,
    String? email,
    String? gstin,
    String? address,
    String? city,
    String? stateCode,
    String? pincode,
    String? pan,
    List<String> businessTypes = const [],
    String? industryType,
    this.tdsEnabled = false,
    this.tcsEnabled = false,
    this.extraDetails = const [],
    bool gstRegistered = false,
    String? gstScheme,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.deletedAt,
  }) : uuid = uuid ?? '',
       gstScheme = GstScheme.clean(
         gstScheme,
         fallbackRegistered: gstRegistered,
       ),
       phone = _cleanOptional(phone),
       email = _cleanOptional(email),
       gstin = _cleanOptional(gstin),
       address = _cleanOptional(address),
       city = _cleanOptional(city),
       stateCode = _cleanStateCode(stateCode),
       pincode = _cleanDigits(pincode),
       pan = _cleanCode(pan),
       businessTypes = BusinessType.parse(businessTypes.join(',')),
       industryType = _cleanOptional(industryType),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? createdAt ?? DateTime.now();

  /// Charges GST on its bills (regular scheme only).
  bool get gstRegistered => gstScheme == GstScheme.regular;

  /// Has a GSTIN (regular or composition).
  bool get hasGstRegistration => gstScheme != GstScheme.unregistered;

  /// Street, city, state and pincode on one line, for bills and PDFs.
  String? get fullAddress {
    final state = stateCode == null ? null : gstStateNames[stateCode];
    final cityPin = [city, pincode].whereType<String>().join(' - ');
    final parts = [
      address,
      if (cityPin.isNotEmpty) cityPin,
      state,
    ].whereType<String>().where((p) => p.isNotEmpty).toList();
    return parts.isEmpty ? null : parts.join(', ');
  }

  ShopProfile copyWith({String? name, String? gstScheme}) => ShopProfile(
    id: id,
    uuid: uuid,
    name: name ?? this.name,
    phone: phone,
    email: email,
    gstin: gstin,
    address: address,
    city: city,
    stateCode: stateCode,
    pincode: pincode,
    pan: pan,
    businessTypes: businessTypes,
    industryType: industryType,
    tdsEnabled: tdsEnabled,
    tcsEnabled: tcsEnabled,
    extraDetails: extraDetails,
    gstScheme: gstScheme ?? this.gstScheme,
    createdAt: createdAt,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
  );

  factory ShopProfile.fromMap(Map<String, dynamic> map, {String? gstScheme}) {
    return ShopProfile(
      id: map['id'] as int?,
      uuid: map['uuid'] as String? ?? '',
      name: map['name'] as String,
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      gstin: map['gstin'] as String?,
      address: map['address'] as String?,
      city: map['city'] as String?,
      stateCode: map['state_code'] as String?,
      pincode: map['pincode'] as String?,
      pan: map['pan'] as String?,
      businessTypes: BusinessType.parse(map['business_types'] as String?),
      industryType: map['industry_type'] as String?,
      tdsEnabled: (map['tds_enabled'] as num? ?? 0) != 0,
      tcsEnabled: (map['tcs_enabled'] as num? ?? 0) != 0,
      extraDetails: ShopExtraDetail.decode(map['extra_details'] as String?),
      gstScheme: gstScheme,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt:
          DateTime.tryParse(map['updated_at']?.toString() ?? '') ??
          DateTime.parse(map['created_at'] as String),
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.tryParse(map['deleted_at'] as String),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'uuid': uuid,
    'name': name,
    'phone': phone,
    'email': email,
    'gstin': gstin,
    'address': address,
    'city': city,
    'state_code': stateCode,
    'pincode': pincode,
    'pan': pan,
    'business_types': BusinessType.encode(businessTypes),
    'industry_type': industryType,
    'tds_enabled': tdsEnabled ? 1 : 0,
    'tcs_enabled': tcsEnabled ? 1 : 0,
    'extra_details': ShopExtraDetail.encode(extraDetails),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
  };

  static String? _cleanCode(String? value) {
    final cleaned = value?.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    return cleaned == null || cleaned.isEmpty ? null : cleaned;
  }

  static String? _cleanDigits(String? value) {
    final digits = value?.replaceAll(RegExp(r'[^0-9]'), '');
    return digits == null || digits.isEmpty ? null : digits;
  }

  static String? _cleanStateCode(String? value) {
    final code = gstStateCode(_cleanDigits(value)?.padLeft(2, '0'));
    return code != null && gstStateNames.containsKey(code) ? code : null;
  }

  static String? _cleanOptional(String? value) {
    final trimmed = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
