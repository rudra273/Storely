import 'dart:math' as math;

/// The same amount in two units: grams in a kilo, pieces in a dozen.
const _sizes = {
  'g': (kind: 'weight', size: 1),
  'kg': (kind: 'weight', size: 1000),
  'pcs': (kind: 'count', size: 1),
  'dozen': (kind: 'count', size: 12),
};

/// [quantity] in the unit an item is sold in, and whether it is the same
/// amount. When it is not, the merchant has to choose the item first.
({double quantity, bool same}) amountIn(
  double quantity,
  String said,
  String soldIn,
) {
  final a = _unit(said), b = _unit(soldIn);
  if (said == 'catalog' || a == b) return (quantity: quantity, same: true);
  final from = _sizes[a], to = _sizes[b];
  // Whole thousandths, so nothing drifts.
  final total = (quantity * 1000).round() * (from?.size ?? 1);
  if (from != null && from.kind == to?.kind) {
    final amount = math.max(1, (2 * total + to!.size) ~/ (2 * to.size));
    if (amount >= 1000000000) return (quantity: quantity, same: false);
    return (quantity: amount / 1000, same: amount * to.size == total);
  }
  if (from?.kind == 'weight') {
    // A part of a kilo is never a part of a packet.
    final whole = total % 1000000 == 0;
    return (quantity: whole ? total / 1000000 : 1, same: false);
  }
  return (quantity: quantity, same: false);
}

String _unit(String raw) => switch (raw.trim().toLowerCase()) {
  'kg' || 'kgs' || 'kilo' || 'kilogram' || 'किलो' => 'kg',
  'g' || 'gm' || 'gram' || 'ग्राम' => 'g',
  'l' || 'ltr' || 'litre' || 'liter' || 'लीटर' => 'l',
  '' || 'pc' || 'pcs' || 'piece' || 'pieces' || 'unit' || 'nos' => 'pcs',
  'packs' ||
  'pack' ||
  'packet' ||
  'packets' ||
  'pkt' ||
  'pkts' ||
  'पैकेट' => 'pack',
  'dozen' || 'doz' || 'darjan' || 'दर्जन' => 'dozen',
  final value => value,
};

/// Two names of one unit, such as "Kgs" and "kg". No unit counts pieces.
bool sameUnitName(String? a, String? b) {
  final amount = amountIn(1, a ?? '', b ?? '');
  return amount.same && amount.quantity == 1;
}
