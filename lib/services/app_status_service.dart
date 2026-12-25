import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/cloud_defaults.dart';
import 'api/http_client_factory.dart';

/// What the update message asks of this version of the app.
enum AppUpdate {
  none,

  /// A newer version is out. The person may update later.
  ask,

  /// This version may not sync until it is updated. Billing keeps working.
  must,
}

/// What ROSMOX last published for the app: update message, notice, maintenance.
@immutable
class AppStatus {
  final String? latestVersion;
  final String? minVersion;
  final String mode;
  final String messageEn;
  final String messageHi;
  final String noticeEn;
  final String noticeHi;
  final bool maintenance;

  const AppStatus({
    this.latestVersion,
    this.minVersion,
    this.mode = 'none',
    this.messageEn = '',
    this.messageHi = '',
    this.noticeEn = '',
    this.noticeHi = '',
    this.maintenance = false,
  });

  factory AppStatus.fromJson(Map<String, dynamic> json) {
    String words(String key) => switch (json[key]) {
      final String value => value.trim(),
      _ => '',
    };
    String? version(String key) => words(key).isEmpty ? null : words(key);
    return AppStatus(
      latestVersion: version('latest_version'),
      minVersion: version('min_version'),
      mode: words('mode'),
      messageEn: words('message_en'),
      messageHi: words('message_hi'),
      noticeEn: words('notice_en'),
      noticeHi: words('notice_hi'),
      maintenance: json['maintenance'] == true,
    );
  }

  /// What this asks of an app at [version].
  AppUpdate updateFor(String? version) {
    if (version == null) return AppUpdate.none;
    bool below(String? wanted) =>
        wanted != null && compareVersions(version, wanted) < 0;
    return switch (mode) {
      'ask' when below(latestVersion) => AppUpdate.ask,
      'must' when below(minVersion) => AppUpdate.must,
      _ => AppUpdate.none,
    };
  }

  /// Hindi when the app is in Hindi and there is a Hindi text, else English.
  String message({required bool hindi}) =>
      hindi && messageHi.isNotEmpty ? messageHi : messageEn;
  String notice({required bool hindi}) =>
      hindi && noticeHi.isNotEmpty ? noticeHi : noticeEn;
}

/// Compares versions such as 1.2.0 and 1.10. The build number is ignored, and
/// text that is not a version never counts as older.
int compareVersions(String a, String b) {
  List<int>? parts(String version) {
    final numbers = version
        .split('+')
        .first
        .split('-')
        .first
        .split('.')
        .map(int.tryParse)
        .toList();
    return numbers.contains(null) ? null : numbers.cast<int>();
  }

  final left = parts(a);
  final right = parts(b);
  if (left == null || right == null) return 0;
  for (var i = 0; i < left.length || i < right.length; i++) {
    final gap =
        (i < left.length ? left[i] : 0) - (i < right.length ? right[i] : 0);
    if (gap != 0) return gap;
  }
  return 0;
}

/// Reads the public app status and remembers it for days without internet.
///
/// A failure changes nothing: the shop keeps working with what was last known.
class AppStatusService extends ChangeNotifier {
  AppStatusService({
    http.Client Function()? client,
    String? apiUrl,
    Future<String> Function()? version,
    DateTime Function()? now,
  }) : _client = client ?? createApiHttpClient,
       _apiUrl = apiUrl ?? CloudDefaults.apiUrl,
       _readVersion =
           version ?? (() async => (await PackageInfo.fromPlatform()).version),
       _now = now ?? DateTime.now;

  static AppStatusService instance = AppStatusService();

  static const _statusKey = 'app_status';
  static const _noticeKey = 'app_status_closed_notice';
  static const _askedKey = 'app_status_asked';
  static const _checkEvery = Duration(minutes: 15);
  static const _askAgain = Duration(days: 1);

  final http.Client Function() _client;
  final String _apiUrl;
  final Future<String> Function() _readVersion;
  final DateTime Function() _now;

  AppStatus status = const AppStatus();
  String? _version;
  String? _closedNotice;
  String? _asked;
  DateTime? _checkedAt;
  bool _checking = false;

  AppUpdate get update => status.updateFor(_version);

  /// Syncing waits for an update. Billing on this phone never does.
  bool get pausesSync => update == AppUpdate.must;

  /// The notice to show on Home, or empty when there is none or it was closed.
  String openNotice({required bool hindi}) =>
      status.noticeEn == _closedNotice ? '' : status.notice(hindi: hindi);

  /// Reads what was last known. Called once at start.
  Future<void> load() async {
    try {
      _version = await _readVersion();
      final prefs = await SharedPreferences.getInstance();
      _closedNotice = prefs.getString(_noticeKey);
      _asked = prefs.getString(_askedKey);
      final saved = prefs.getString(_statusKey);
      if (saved != null) {
        status = AppStatus.fromJson(jsonDecode(saved) as Map<String, dynamic>);
      }
    } catch (error) {
      debugPrint('App status could not be read: $error');
    }
  }

  /// Asks the server, at most every 15 minutes.
  Future<void> refresh() async {
    final last = _checkedAt;
    if (_checking ||
        !CloudDefaults.isHttpsUrl(_apiUrl) ||
        (last != null && _now().difference(last) < _checkEvery)) {
      return;
    }
    _checking = true;
    final client = _client();
    try {
      final base = Uri.parse(_apiUrl);
      final response = await client
          .get(
            base.replace(
              path: '${base.path.replaceAll(RegExp(r'/+$'), '')}/v1/app/status',
            ),
          )
          .timeout(const Duration(seconds: 10));
      // An older server does not have this address yet.
      if (response.statusCode != 200) return;
      final body = utf8.decode(response.bodyBytes);
      status = AppStatus.fromJson(jsonDecode(body) as Map<String, dynamic>);
      _checkedAt = _now();
      notifyListeners();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_statusKey, body);
    } catch (error) {
      debugPrint('App status could not be checked: $error');
    } finally {
      client.close();
      _checking = false;
    }
  }

  Future<void> closeNotice() async {
    _closedNotice = status.noticeEn;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_noticeKey, status.noticeEn);
  }

  /// True when the update message should open now: once a day for each version
  /// that can wait, and on every start for one that cannot.
  bool get shouldAsk {
    if (update != AppUpdate.ask) return update == AppUpdate.must;
    final asked = _asked?.split('|');
    if (asked == null || asked.length != 2) return true;
    final at = DateTime.tryParse(asked[1]);
    return asked[0] != status.latestVersion ||
        at == null ||
        _now().difference(at).abs() >= _askAgain;
  }

  Future<void> markAsked() async {
    _asked = '${status.latestVersion}|${_now().toIso8601String()}';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_askedKey, _asked!);
  }
}
