import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/api/token_store.dart';
import 'package:storely/services/auth/mobile_access.dart';

import 'api_client_test.dart' show Script, json, meJson;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Shop access', () {
    late Script script;
    late ApiClient api;
    late MobileAccess access;
    var removed = 0;
    Future<void> check() => access.check(
      api,
      'store',
      granted: (_, _) {},
      removed: () async {
        removed++;
      },
    );
    void membership(String role, {String plan = 'premium'}) {
      script.handlers['GET /v1/shops'] = (_) => json([
        {
          'shop_id': 'store',
          'role': role,
          'is_owner': role == 'owner',
          'plan': plan,
        },
      ]);
    }

    setUp(() async {
      FlutterSecureStorage.setMockInitialValues({});
      removed = 0;
      script = Script();
      final token =
          'header.${base64Url.encode(utf8.encode(jsonEncode({'sub': 'u1'})))}.signature';
      script.handlers['POST /v1/auth/google'] = (_) =>
          json({'access_token': token, 'refresh_token': 'ref'});
      script.handlers['GET /v1/me'] = (_) => json(meJson);
      api = ApiClient(
        baseUrl: Uri.parse('https://api.test'),
        httpClient: script.client,
        tokens: MemoryTokenStore(),
      );
      await api.googleLogin('google', nonce: 'n');
      access = MobileAccess();
      await access.load('u1');
      access.enter('store');
    });
    tearDown(() => api.dispose());
    for (final plan in ['free', 'premium']) {
      test(
        '$plan ownership survives offline restart only for the same person and shop',
        () async {
          membership('owner', plan: plan);
          await check();
          access = MobileAccess();
          await access.load('u1');
          access.enter('store');
          expect(access.status.value, AccessCheck.open);
          script.handlers['GET /v1/shops'] = (_) => json({}, 503);
          await check();
          expect(access.status.value, AccessCheck.open);
          access.enter('other');
          expect(access.status.value, AccessCheck.offline);
          await access.load('u2');
          access.enter('store');
          expect(access.status.value, AccessCheck.offline);
        },
      );
    }
    for (final role in ['admin', 'staff']) {
      test('$role needs a current server decision and shop Premium', () async {
        membership(role);
        await check();
        expect(access.status.value, AccessCheck.open);
        access.interrupt();
        expect(access.status.value, AccessCheck.offline);
        await check();
        script.handlers['GET /v1/shops'] = (_) => json({}, 503);
        await check();
        expect(access.status.value, AccessCheck.offline);
        membership(role, plan: 'free');
        await check();
        expect(access.status.value, AccessCheck.denied);
        expect(removed, 0);
        script.handlers['GET /v1/shops'] = (_) => json([]);
        await check();
        expect(access.status.value, AccessCheck.denied);
        expect(removed, 1);
      });
    }
    test('late response after a disconnect cannot unlock data', () async {
      membership('staff');
      final request = check();
      access.interrupt();
      await request;
      expect(access.status.value, AccessCheck.offline);
    });
  });

  test(
    'resume verifies without joining invitations and revocation clears access',
    () async {
      final tokens = MemoryTokenStore();
      final script = Script();
      final token =
          'header.${base64Url.encode(utf8.encode(jsonEncode({'sub': 'u1'})))}.signature';
      script.handlers['POST /v1/auth/google'] = (_) =>
          json({'access_token': token, 'refresh_token': 'ref'});
      script.handlers['GET /v1/me'] = (_) => json(meJson);
      const check = 'GET /v1/me/mobile-access';
      script.handlers[check] = (_) => json({
        'id': 'u1',
        'premium': {'plan': 'free'},
      });
      var checks = 0;
      final api = ApiClient(
        baseUrl: Uri.parse('https://api.test'),
        httpClient: script.client,
        tokens: tokens,
        onVerified: (me) async {
          checks++;
        },
      );
      addTearDown(api.dispose);
      await api.googleLogin('google', nonce: 'n');
      await api.verifyMobileSession();
      expect(checks, 2);
      expect(script.count('GET /v1/me'), 1);
      expect(script.count(check), 1);
      script.handlers[check] = (_) => json({}, 401);
      script.handlers['POST /v1/auth/refresh'] = (_) => json({}, 401);
      await expectLater(
        api.verifyMobileSession(),
        throwsA(isA<ApiException>()),
      );
      expect(api.user, isNull);
      expect(tokens.token, isNull);
      expect(checks, 2);
      expect(script.count('POST /v1/auth/replace-mobile'), 0);
    },
  );

  for (final confirm in [false, true]) {
    test(
      'Google session replacement requires explicit choice ($confirm)',
      () async {
        final tokens = MemoryTokenStore();
        final script = Script();
        script.handlers['POST /v1/auth/google'] = (_) => json({
          'error': {
            'code': 'mobile_session_active',
            'replacement_token': 'proof',
          },
        }, 409);
        script.handlers['POST /v1/auth/replace-mobile'] = (_) =>
            json({'access_token': 'acc', 'refresh_token': 'ref'});
        script.handlers['GET /v1/me'] = (_) => json(meJson);
        final api = ApiClient(
          baseUrl: Uri.parse('https://api.test'),
          httpClient: script.client,
          tokens: tokens,
          confirmReplacement: () async => confirm,
        );
        addTearDown(api.dispose);
        final result = api.googleLogin('google', nonce: 'n');
        if (confirm) {
          expect((await result).user!.id, 'u1');
          expect(script.bodies['POST /v1/auth/replace-mobile'], {
            'replacement_token': 'proof',
          });
          expect(tokens.token, 'ref');
        } else {
          await expectLater(
            result,
            throwsA(
              isA<ApiException>().having(
                (e) => e.code,
                'code',
                'replacement_cancelled',
              ),
            ),
          );
          expect(script.count('POST /v1/auth/replace-mobile'), 0);
          expect(tokens.token, isNull);
        }
      },
    );
  }
}
