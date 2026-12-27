import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../app_log.dart';
import 'ai_messages.dart';

/// Which item the merchant meant by a spoken name, on this phone, for one shop
/// at a time. A choice made once is not asked again.
typedef BillerChoice = ({String uuid, Set<String> units});

class BillerMemory {
  final Future<String> Function() shop;
  BillerMemory(this.shop);

  static const _most = 300;
  String? _shop;
  var _known = <String, BillerChoice>{};

  static String _key(String shop) => 'storely_biller_choices.$shop';

  /// Call before [recall].
  Future<void> load() async {
    try {
      final now = await shop();
      if (now == _shop) return;
      final prefs = await SharedPreferences.getInstance();
      final saved = jsonDecode(prefs.getString(_key(now)) ?? '{}') as Map;
      _known = {
        for (final MapEntry(:key, :value) in saved.entries)
          if (value case {'uuid': final String uuid, 'units': final List units})
            key as String: (uuid: uuid, units: {...units.whereType<String>()}),
      };
      _shop = now;
    } catch (error, stack) {
      // Only a shortcut: the merchant is asked again.
      AppLog.error('Read voice choices', error.runtimeType, stack);
      _known = {};
      _shop = null;
    }
  }

  /// The item chosen for [mention], and the units it was accepted for: "packet"
  /// for an item sold by the piece is asked once.
  BillerChoice? recall(String mention) => _known[itemName(mention)];

  Future<void> remember(String mention, String unit, String? uuid) async {
    final name = itemName(mention);
    if (name.isEmpty || uuid == null || uuid.isEmpty) return;
    await load();
    // The newest is last, so the oldest is dropped first.
    final before = _known.remove(name);
    _known[name] = (
      uuid: uuid,
      units: {if (before?.uuid == uuid) ...before!.units, unit},
    );
    while (_known.length > _most) {
      _known.remove(_known.keys.first);
    }
    await _save();
  }

  Future<void> forget(String mention) async {
    await load();
    if (_known.remove(itemName(mention)) != null) await _save();
  }

  Future<void> _save() async {
    if (_shop case final shop?) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key(shop),
        jsonEncode({
          for (final MapEntry(:key, :value) in _known.entries)
            key: {'uuid': value.uuid, 'units': value.units.toList()},
        }),
      );
    }
  }
}
