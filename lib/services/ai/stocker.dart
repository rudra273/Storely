import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../models/product.dart';
import '../../utils/csv_importer.dart';
import 'ai_messages.dart';
import 'item_match.dart';

/// Storely Stocker (test/fixtures/ai/v3/README.md section 7): photos of a
/// supplier bill or of an item list, and the first rows of a file.
///
/// A model only copies what is printed. The owner checks it before it is saved.

Never badStockerReply() =>
    throw const FormatException('Unexpected Stocker reply');

/// A bill's own details, one of its lines, or one item of a list, as printed.
class PhotoFields {
  final Json _json;
  final Set<String> unclear;
  PhotoFields._(this._json, this.unclear);

  factory PhotoFields.read(Object? json, Map<String, RegExp?> fields) {
    if (json is! Map || json.length != fields.length + 1) badStockerReply();
    for (final MapEntry(key: name, value: pattern) in fields.entries) {
      final value = json[name];
      if (!json.containsKey(name) ||
          (value != null &&
              (value is! String ||
                  value.isEmpty ||
                  value.length > 200 ||
                  (pattern != null && !pattern.hasMatch(value))))) {
        badStockerReply();
      }
    }
    final unclear = json['unclear'];
    if (unclear is! List || !unclear.every(fields.containsKey)) {
      badStockerReply();
    }
    return PhotoFields._(Map<String, dynamic>.from(json), {
      for (final field in unclear) field as String,
    });
  }

  String? operator [](String field) => _json[field] as String?;
}

final stockerMoney = RegExp(r'^[0-9]{1,12}(\.[0-9]{1,2})?$');
final stockerSigned = RegExp(r'^-?[0-9]{1,12}(\.[0-9]{1,2})?$');
final stockerNumber = RegExp(r'^[0-9]{1,10}(\.[0-9]{1,4})?$');
final stockerPercent = RegExp(r'^[0-9]{1,3}(\.[0-9]{1,2})?$');
final stockerDay = RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$');
final stockerHsn = RegExp(r'^[0-9]{4,8}$');

Json stockerPhotos(
  String key, {
  required bool bill,
  required List<Uint8List> photos,
}) => {
  'v': 3,
  'request_key': key,
  'job': bill ? 'bill' : 'items',
  'photos': [for (final photo in photos) base64Encode(photo)],
};

/// The same photos give the same key, in any order.
String photosKey(List<Uint8List> photos) => sha256
    .convert(
      utf8.encode(
        ([for (final p in photos) '${sha256.convert(p)}']..sort()).join(),
      ),
    )
    .toString();

const listItemFields = [
  'name',
  'selling_price',
  'purchase_price',
  'mrp',
  'quantity',
  'unit',
  'gst_percent',
  'hsn_code',
  'barcode',
  'product_code',
];

/// What photos of an item list said.
class ItemListReading {
  /// Empty when it was not an item list.
  final List<PhotoFields> items;

  /// A supplier bill, which belongs in New purchase.
  final bool isBill;

  /// False: the list has one price and does not say which. It is then in
  /// `selling_price`.
  final bool priceLabelled;
  const ItemListReading._(
    this.items, {
    this.isBill = false,
    this.priceLabelled = true,
  });

  factory ItemListReading.fromJson(Json json) {
    switch (json) {
      case {
            'v': 3,
            'job': 'items',
            'status': 'read',
            'price_labelled': final bool labelled,
            'items': final List<dynamic> items,
            'reads_left': int(),
          }
          when items.isNotEmpty && items.length <= 200:
        return ItemListReading._([
          for (final item in items)
            PhotoFields.read(item, {
              for (final field in listItemFields)
                field: switch (field) {
                  'gst_percent' => stockerPercent,
                  'hsn_code' => stockerHsn,
                  'name' || 'unit' || 'barcode' || 'product_code' => null,
                  _ => stockerNumber,
                },
            }),
        ], priceLabelled: labelled);
      case {
        'v': 3,
        'job': 'items',
        'status': 'not_a_list' || 'is_a_bill',
        'reads_left': int(),
      }:
        return ItemListReading._(
          const [],
          isBill: json['status'] == 'is_a_bill',
        );
    }
    badStockerReply();
  }

  /// The same list gives the same key, whatever the owner changes afterwards.
  String get key {
    final rows = [
      for (final item in items)
        jsonEncode([
          itemName(item['name'] ?? ''),
          for (final field in listItemFields.sublist(1, 5)) item[field],
        ]),
    ]..sort();
    return sha256.convert(utf8.encode(rows.join('\n'))).toString();
  }
}

/// Which item of the shop one row of a list is. Only the same name or code is
/// certain, and only when it was read clearly.
({Product? sure, List<Product> options}) matchListItem(
  PhotoFields row, {
  required List<Product> catalog,
  required ItemMatcher matcher,
}) {
  bool same(String field, String? own) =>
      row[field] != null &&
      own != null &&
      own.trim().toLowerCase() == row[field]!.trim().toLowerCase();
  final name = row['name'];
  final coded = [
    for (final p in catalog)
      if (same('barcode', p.barcode) || same('product_code', p.productCode)) p,
  ];
  final named = [
    if (name != null)
      for (final p in catalog)
        if (itemName(p.name) == itemName(name)) p,
  ];
  final found = {...coded, ...named};
  if (found.length == 1) {
    final clear = coded.isEmpty
        ? !row.unclear.contains('name')
        : !row.unclear.contains('barcode') &&
              !row.unclear.contains('product_code');
    return (sure: clear ? found.single : null, options: [found.single]);
  }
  if (found.isNotEmpty) return (sure: null, options: found.toList());
  return (
    sure: null,
    options: name == null
        ? const []
        : matcher
              .find(SpokenItem('list', name, 'catalog', 1), limit: 5)
              .options,
  );
}

/// The first rows of a file, as sent: at most 15 that are not empty, 40
/// columns and 80 characters in a cell.
class FileHead {
  final List<List<String>> rows;

  /// Where each of [rows] is in the file.
  final List<int> at;
  const FileHead._(this.rows, this.at);

  factory FileHead.of(ImportFile file) {
    final at = [
      for (var i = 0; i < file.rows.length; i++)
        if (!file.isBlank(i)) i,
    ].take(15).toList();
    var width = 0;
    for (final i in at) {
      for (var c = file.rows[i].length - 1; c >= width; c--) {
        if (file.cell(i, c).isNotEmpty) width = c + 1;
      }
    }
    return FileHead._([
      for (final i in at)
        [
          for (var c = 0; c < width.clamp(1, 40); c++)
            String.fromCharCodes(file.cell(i, c).runes.take(80)),
        ],
    ], at);
  }

  Json request(String key, {required bool purchase}) => {
    'v': 3,
    'request_key': key,
    'job': 'columns',
    'target': purchase ? 'purchase' : 'items',
    'rows': rows,
  };

  /// The columns Stocker chose, or null when it is not a list of items.
  ColumnChoice? choice(Json json) {
    switch (json) {
      case {
            'v': 3,
            'job': 'columns',
            'status': 'read',
            'header_row': final int? header,
            'columns': final Map<dynamic, dynamic> columns,
            'reads_left': int(),
          }
          when header == null || header >= 0 && header < rows.length:
        const names = [
          ...CsvImporter.requiredColumns,
          ...CsvImporter.optionalColumns,
        ];
        if (columns.length != names.length ||
            !names.every(columns.containsKey) ||
            !columns.values.every(
              (c) => c == null || c is int && c >= 0 && c < rows.first.length,
            )) {
          badStockerReply();
        }
        return ColumnChoice(header == null ? null : at[header], {
          for (final name in names) name: ?columns[name] as int?,
        });
      case {
        'v': 3,
        'job': 'columns',
        'status': 'not_a_list',
        'reads_left': int(),
      }:
        return null;
    }
    badStockerReply();
  }
}
