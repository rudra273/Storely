import 'package:shared_preferences/shared_preferences.dart';

import '../../db/account_partitions.dart';

/// This choice stays on this installation, outside portable shop data.
/// Bump the version if the purpose or information collected changes.
class InstallationConsent {
  InstallationConsent(String userId)
    : _key = 'installation_analytics_v1:${AccountPartitions.fileFor(userId)}';

  final String _key;

  Future<bool?> read() async =>
      (await SharedPreferences.getInstance()).getBool(_key);

  Future<void> save(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool(_key, enabled)) {
      await prefs.reload();
      throw StateError('Could not save analytics preference.');
    }
  }

  Future<void> clear() async {
    await (await SharedPreferences.getInstance()).remove(_key);
  }
}
