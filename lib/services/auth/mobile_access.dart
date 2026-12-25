import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/shop_job.dart';
import '../api/api_client.dart';
import 'installation_consent.dart';

enum AccessCheck { open, checking, offline, denied }

/// A remembered owner can keep billing. Delegated access always needs
/// current membership and an active shop subscription.
class MobileAccess {
  static const _bridge = MethodChannel('storely/window');
  static const _storage = FlutterSecureStorage();
  static const _actorKey = 'mobile_actor_v2';
  final status = ValueNotifier(AccessCheck.open);
  final Map<String, String> _roles = {};
  String? _actor;
  String? _shop;
  int _generation = 0;
  bool _active = false;
  bool _removed = false;
  int _confirmed = -1;
  bool get justConfirmed => _confirmed == _generation;
  bool get active => _active;
  bool get owner => _active && owns(_shop);
  bool owns(String? shop) => _roles[shop] == 'owner';
  bool delegated(String shop) =>
      const {'staff', 'admin'}.contains(_roles[shop]);
  Set<String> get owned => _roles.keys.where(owns).toSet();
  Set<String> get delegatedShops => _roles.keys.where(delegated).toSet();
  bool selected(String shop) => _shop == shop;
  bool covers(String shop) =>
      active && _shop == shop && status.value == AccessCheck.open;

  void suspend() {
    _shop = null;
    ++_generation;
    status.value = AccessCheck.checking;
  }

  Future<void> verified(Map<String, dynamic> me) async {
    final id = me['id'] as String;
    await _storage.write(key: _actorKey, value: id);
  }

  Future<bool> matches(String actor) async =>
      await _storage.read(key: _actorKey) == actor;

  Future<void> load(String actor) async {
    if (_actor == actor) return;
    final generation = ++_generation;
    _actor = actor;
    _roles.clear();
    final raw = await _storage.read(key: 'shop_roles_v2_$actor');
    if (generation != _generation || raw == null) return;
    try {
      _roles.addAll(Map<String, String>.from(jsonDecode(raw) as Map));
    } on Object {
      _roles.clear();
    }
  }

  Future<void> remember(String actor, String shop, String role) async {
    if (_actor != actor || _roles[shop] == role) return;
    _roles[shop] = role;
    await _storage.write(
      key: 'shop_roles_v2_$actor',
      value: jsonEncode(_roles),
    );
  }

  void enter(String shop) {
    _removed = false;
    _active = true;
    _shop = shop;
    interrupt();
  }

  void interrupt() {
    ++_generation;
    if (_active && !owner) status.value = AccessCheck.offline;
    if (owner) status.value = AccessCheck.open;
  }

  /// Only a response for this exact session and shop can uncover the UI.
  Future<void> check(
    ApiClient api,
    String shop, {
    required void Function(String role, Set<ShopJob>? jobs) granted,
    required Future<void> Function() removed,
  }) async {
    final actor = api.user;
    if (actor == null || !_active || _shop != shop || actor.id != _actor) {
      return;
    }
    final generation = ++_generation;
    bool current() => generation == _generation && identical(api.user, actor);
    if (!owner && status.value == AccessCheck.offline) {
      status.value = AccessCheck.checking;
    }
    try {
      final result = await api
          .getJson('/v1/shops', expectedUserId: actor.id)
          .timeout(const Duration(seconds: 6));
      if (!current()) return;
      final rows = (result['value'] as List).cast<Map>();
      if (rows.any(
        (r) => r['shop_id'] is! String || (r['shop_id'] as String).isEmpty,
      )) {
        throw const FormatException('Invalid shop list.');
      }
      final row = rows.where((r) => r['shop_id'] == shop).firstOrNull;
      if (row == null) {
        if (owner) {
          return; // owner data remains local even when cloud sync stops
        }
        status.value = AccessCheck.denied;
        if (!_removed && delegated(shop)) {
          await removed();
          if (current()) _removed = true;
        }
        return;
      }
      _removed = false;
      final role = row['role'] as String;
      if (!const {'owner', 'admin', 'staff'}.contains(role) ||
          (role == 'owner') != (row['is_owner'] == true)) {
        status.value = AccessCheck.denied;
        return;
      }
      await remember(actor.id, shop, role);
      if (!current()) return;
      if (role != 'owner' && row['plan'] != 'premium') {
        status.value = AccessCheck.denied;
        return;
      }
      _confirmed = generation;
      granted(role, ShopJob.parse(row['permissions']));
      status.value = AccessCheck.open;
    } on Object {
      if (current() && !owner && status.value != AccessCheck.denied) {
        status.value = AccessCheck.offline;
      }
    }
  }

  void clear() {
    ++_generation;
    _roles.clear();
    _actor = null;
    _shop = null;
    _active = false;
    status.value = AccessCheck.open;
  }

  /// Ask only after interactive authentication. No installation ID is even
  /// requested from Android until this account has explicitly agreed.
  Future<void> reportAfterLogin(
    ApiClient api,
    Future<bool?> Function() ask,
  ) async {
    final actor = api.user;
    if (actor == null) return;
    try {
      final choice = InstallationConsent(actor.id);
      var enabled = await choice.read();
      if (!identical(actor, api.user)) return;
      if (enabled == null) {
        enabled = await ask();
        if (enabled == null || !identical(actor, api.user)) return;
        await choice.save(enabled);
      }
      if (enabled && identical(actor, api.user)) {
        unawaited(_report(api, actor, choice));
      }
    } on Object {
      // Unavailable preferences or an interrupted prompt leave reporting off.
    }
  }

  Future<void> _report(
    ApiClient api,
    ApiUser actor,
    InstallationConsent choice,
  ) async {
    try {
      final id = await _bridge.invokeMethod<String>('installationId');
      if (id == null ||
          await choice.read() != true ||
          !identical(actor, api.user)) {
        return;
      }
      await api.postJson('/v1/me/installation', {
        'installation_id': id,
        'app_version': api.userAgent.split('/').last,
      }, expectedUserId: actor.id);
    } on Object {
      // Reporting failures must not interrupt the authenticated session.
    }
  }
}
