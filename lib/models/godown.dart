/// A place where the shop keeps stock (shop floor, back store, warehouse…).
///
/// Every stock movement records the godown it happened in, so each item's
/// stock can be shown per godown. Exactly one godown is the default: it
/// receives sales, purchases and imports until those flows let you choose.
class Godown {
  final int? id;
  final String uuid;
  final String shopId;
  final String name;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Godown({
    this.id,
    required this.uuid,
    required this.shopId,
    required this.name,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Name given to the godown every shop starts with.
  static const defaultName = 'Main godown';

  factory Godown.fromMap(Map<String, Object?> map) => Godown(
    id: map['id'] as int?,
    uuid: map['uuid'] as String,
    shopId: map['shop_id'] as String,
    name: map['name'] as String,
    isDefault: (map['is_default'] as int? ?? 0) == 1,
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );
}

/// One godown's share of an item's stock.
class GodownStock {
  final Godown godown;
  final double quantity;

  const GodownStock({required this.godown, required this.quantity});
}
