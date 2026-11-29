import 'dart:convert';

/// A shop-defined extra field on every party, e.g. "Route" or "Aadhaar".
///
/// The [id] never changes, so renaming a field keeps the values saved
/// against it.
class PartyCustomField {
  final String id;
  final String name;

  const PartyCustomField({required this.id, required this.name});

  Map<String, String> toJson() => {'id': id, 'name': name};
}

/// Shop-wide party lists: the categories a party can be put in and the
/// custom fields shown on the party form.
class PartySettings {
  static const maxCustomFields = 5;

  final List<String> categories;
  final List<PartyCustomField> customFields;

  const PartySettings({
    this.categories = const [],
    this.customFields = const [],
  });

  static const _categoriesKey = 'party_categories';
  static const _customFieldsKey = 'party_custom_fields';

  static const storageKeys = [_categoriesKey, _customFieldsKey];

  factory PartySettings.fromStoredValues(Map<String, String?> values) {
    final categories = _decodeList(values[_categoriesKey])
        .map((value) => value.toString().trim())
        .where((name) => name.isNotEmpty)
        .toList();
    final fields = <PartyCustomField>[];
    for (final value in _decodeList(values[_customFieldsKey])) {
      if (value is! Map) continue;
      final id = value['id']?.toString() ?? '';
      final name = value['name']?.toString().trim() ?? '';
      if (id.isNotEmpty && name.isNotEmpty) {
        fields.add(PartyCustomField(id: id, name: name));
      }
    }
    return PartySettings(categories: categories, customFields: fields);
  }

  Map<String, String> toStoredValues() => {
    _categoriesKey: jsonEncode(categories),
    _customFieldsKey: jsonEncode([for (final f in customFields) f.toJson()]),
  };

  PartySettings copyWith({
    List<String>? categories,
    List<PartyCustomField>? customFields,
  }) => PartySettings(
    categories: categories ?? this.categories,
    customFields: customFields ?? this.customFields,
  );

  static List<Object?> _decodeList(String? value) {
    if (value == null || value.isEmpty) return const [];
    try {
      final decoded = jsonDecode(value);
      return decoded is List ? decoded : const [];
    } on FormatException {
      return const [];
    }
  }
}

/// A customer's own selling price for one item.
class PartyItemPrice {
  final int productId;
  final String productName;
  final double price;

  /// The item's normal selling price, for comparison.
  final double regularPrice;

  const PartyItemPrice({
    required this.productId,
    required this.productName,
    required this.price,
    required this.regularPrice,
  });
}
