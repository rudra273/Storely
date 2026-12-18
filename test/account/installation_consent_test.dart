import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/api/token_store.dart';
import 'package:storely/services/auth/installation_consent.dart';
import 'package:storely/services/auth/mobile_access.dart';

import 'api_client_test.dart' show Script, json, meJson;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('storely/window');
  const endpoint = 'POST /v1/me/installation';
  const installationId = '82694e14-e0aa-43cd-843f-67eca4a961af';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late ApiClient api;
  late Script script;
  late MobileAccess access;
  late int idRequests;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    idRequests = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'installationId');
      idRequests++;
      return installationId;
    });
    access = MobileAccess();
    script = Script();
    final token =
        'header.${base64Url.encode(utf8.encode(jsonEncode({'sub': 'u1'})))}.signature';
    script.handlers['POST /v1/auth/google'] = (_) =>
        json({'access_token': token, 'refresh_token': 'ref'});
    script.handlers['GET /v1/me'] = (_) => json(meJson);
    script.handlers[endpoint] = (_) => json({});
    api = ApiClient(
      baseUrl: Uri.parse('https://api.test'),
      httpClient: script.client,
      tokens: MemoryTokenStore(),
      userAgent: 'StorelyApp/2.0+12',
    );
    await api.googleLogin('google', nonce: 'n');
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    api.dispose();
  });

  test(
    'authentication and dismissal collect no ID and send no report',
    () async {
      expect(idRequests, 0);
      await access.reportAfterLogin(api, () async => null);
      expect(await InstallationConsent('u1').read(), isNull);
      expect(idRequests, 0);
      expect(script.count(endpoint), 0);
      expect(api.user?.id, 'u1');
    },
  );

  test('declining is remembered for only this account', () async {
    await InstallationConsent('u2').save(true);
    var prompts = 0;
    for (var attempt = 0; attempt < 2; attempt++) {
      await access.reportAfterLogin(api, () async {
        prompts++;
        return false;
      });
    }
    expect(prompts, 1);
    expect(await InstallationConsent('u1').read(), isFalse);
    expect(await InstallationConsent('u2').read(), isTrue);
    expect(idRequests, 0);
    expect(script.count(endpoint), 0);
    expect(api.user?.id, 'u1');
  });

  test(
    'approval reports only after the decision and withdrawal stops future reports',
    () async {
      final sent = Completer<void>();
      script.handlers[endpoint] = (_) {
        sent.complete();
        return json({});
      };
      await access.reportAfterLogin(api, () async {
        expect(idRequests, 0);
        expect(script.count(endpoint), 0);
        return true;
      });
      await sent.future.timeout(const Duration(seconds: 2));
      expect(script.bodies[endpoint], {
        'installation_id': installationId,
        'app_version': '2.0+12',
      });
      expect(await InstallationConsent('u1').read(), isTrue);
      await InstallationConsent('u1').save(false);
      await access.reportAfterLogin(api, () async => true);
      expect(script.count(endpoint), 1);
      expect(idRequests, 1);
    },
  );

  test('changing the account while deciding discards the response', () async {
    await access.reportAfterLogin(api, () async {
      api.adoptUser(const ApiUser(id: 'u2', email: 'other@example.test'));
      return true;
    });
    expect(await InstallationConsent('u1').read(), isNull);
    expect(await InstallationConsent('u2').read(), isNull);
    expect(idRequests, 0);
    expect(script.count(endpoint), 0);
  });
}
