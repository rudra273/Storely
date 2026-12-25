import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:storely/config/cloud_defaults.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/api/token_store.dart';

/// Everything the app sends travels encrypted: these guard the settings that
/// make that true in a release build.
void main() {
  group('the API address', () {
    test('a release build with a non-https address stops at start-up', () {
      for (final url in [
        'http://api.storely.in',
        'ws://api.storely.in',
        'https://',
        'api.storely.in',
      ]) {
        expect(
          () => CloudDefaults.checkReleaseConfig(release: true, url: url),
          throwsStateError,
          reason: url,
        );
      }
    });

    test('https, or no address at all (offline only), is fine', () {
      CloudDefaults.checkReleaseConfig(
        release: true,
        url: 'https://api.storely.in',
      );
      CloudDefaults.checkReleaseConfig(release: true, url: '');
      // Debug builds may point anywhere; the client still refuses http.
      CloudDefaults.checkReleaseConfig(release: false, url: 'http://10.0.2.2');
    });

    test('the client refuses anything but https', () {
      for (final url in ['http://api.test', 'ws://api.test', 'https://']) {
        expect(
          () => ApiClient(
            baseUrl: Uri.parse(url),
            httpClient: MockClient((_) async => http.Response('', 200)),
            tokens: MemoryTokenStore(),
          ),
          throwsArgumentError,
          reason: url,
        );
      }
      expect(CloudDefaults.isHttpsUrl('http://api.test'), isFalse);
      expect(CloudDefaults.isHttpsUrl('https://api.test'), isTrue);
    });
  });

  group('Android network settings', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final config = File(
      'android/app/src/main/res/xml/network_security_config.xml',
    ).readAsStringSync();

    test('cleartext is off and only system certificates are trusted', () {
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(
        manifest,
        contains(
          'android:networkSecurityConfig="@xml/network_security_config"',
        ),
      );
      expect(config, contains('cleartextTrafficPermitted="false"'));
      expect(config, isNot(contains('cleartextTrafficPermitted="true"')));
      expect(config, isNot(contains('src="user"')));
      expect(config, isNot(contains('<debug-overrides')));
      expect(config, isNot(contains('<domain-config')));
    });

    test('no build type ships its own network security config', () {
      final overrides = Directory('android/app/src')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('network_security_config.xml'))
          .map((f) => f.path)
          .toList();
      expect(overrides, [
        'android/app/src/main/res/xml/network_security_config.xml',
      ]);
      for (final type in ['debug', 'profile']) {
        final file = File('android/app/src/$type/AndroidManifest.xml');
        if (!file.existsSync()) continue;
        final text = file.readAsStringSync();
        expect(text, isNot(contains('usesCleartextTraffic="true"')));
        expect(text, isNot(contains('networkSecurityConfig')));
      }
    });
  });

  test('app code has no plain http:// addresses', () {
    // The name every SVG drawing must carry. Nothing is fetched from it.
    const svgName = 'xmlns="http://www.w3.org/2000/svg"';
    final offenders = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].replaceAll(svgName, '').contains('http://')) {
          offenders.add('${file.path}:${i + 1}');
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
