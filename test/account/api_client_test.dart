import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/api/token_store.dart';

/// A scripted server: routes by "METHOD /path", records every request.
class Script {
  final calls = <String>[];
  final bodies = <String, Object?>{};
  final headers = <String, Map<String, String>>{};
  final handlers = <String, http.Response Function(http.Request)>{};

  http.Client get client => MockClient((request) async => respond(request));

  http.Response respond(http.Request request) {
    final key = '${request.method} ${request.url.path}';
    calls.add(key);
    headers[key] = request.headers;
    bodies[key] = request.body.isEmpty ? null : jsonDecode(request.body);
    final handler = handlers[key];
    if (handler == null) {
      return http.Response('{"error":{"code":"x","message":"no route"}}', 404);
    }
    return handler(request);
  }

  int count(String key) => calls.where((c) => c == key).length;
}

http.Response json(
  Object body, [
  int status = 200,
  Map<String, String>? headers,
]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json', ...?headers},
);

http.Response failure(int status, String code, String message) => json({
  'error': {'code': code, 'message': message},
}, status);

const meJson = {
  'id': 'u1',
  'email': 'a@b.com',
  'full_name': null,
  'email_verified': true,
};

ApiClient build(
  Script script,
  MemoryTokenStore tokens, {
  DateTime Function()? now,
}) => ApiClient(
  baseUrl: Uri.parse('https://api.test'),
  httpClient: script.client,
  tokens: tokens,
  now: now,
);

void main() {
  test(
    'closed connections retry a read once and never replay a write',
    () async {
      final script = Script()
        ..handlers['POST /v1/auth/login'] = ((_) =>
            json({'access_token': 'acc', 'refresh_token': 'ref'}))
        ..handlers['GET /v1/me'] = ((_) => json(meJson));
      final api = build(script, MemoryTokenStore());
      addTearDown(api.dispose);
      await api.login('a@b.com', 'pw');
      script.handlers['GET /v1/shops'] = (req) {
        if (script.count('GET /v1/shops') == 1) {
          throw http.ClientException('connection closed', req.url);
        }
        expect(req.headers['authorization'], 'Bearer acc');
        return json({'ok': true});
      };
      expect((await api.getJson('/v1/shops'))['ok'], isTrue);
      expect(script.count('GET /v1/shops'), 2);
      for (final method in ['GET', 'POST']) {
        script.handlers['$method /broken'] = (_) =>
            throw http.ClientException('offline');
      }
      await expectLater(
        api.getJson('/broken'),
        throwsA(isA<http.ClientException>()),
      );
      await expectLater(
        api.postJson('/broken', {}),
        throwsA(isA<http.ClientException>()),
      );
      expect(script.count('GET /broken'), 2);
      expect(script.count('POST /broken'), 1);
    },
  );

  test('signed-in requests name this phone; sign-in requests do not', () async {
    final script = Script()
      ..handlers['POST /v1/auth/login'] = ((_) =>
          json({'access_token': 'acc', 'refresh_token': 'ref'}))
      ..handlers['GET /v1/me'] = ((_) => json(meJson))
      ..handlers['GET /v1/shops'] = ((_) => json({'value': []}));
    var lookups = 0;
    final api = ApiClient(
      baseUrl: Uri.parse('https://api.test'),
      httpClient: script.client,
      tokens: MemoryTokenStore(),
      deviceId: () async {
        lookups++;
        return 'install-1234';
      },
    );
    await api.login('a@b.com', 'pw');
    await api.getJson('/v1/shops');
    await api.getJson('/v1/shops');

    expect(
      script.headers['POST /v1/auth/login']![ApiClient.deviceHeader],
      isNull,
    );
    expect(
      script.headers['GET /v1/shops']![ApiClient.deviceHeader],
      'install-1234',
    );
    expect(lookups, 1); // read once, then reused
  });

  test('account-bound POST retries with the same key and encoded body', () async {
    String token(String subject) =>
        'header.${base64Url.encode(utf8.encode(jsonEncode({'sub': subject})))}.signature';
    final first = token('u1');
    final second = token('another-user');
    final requests = <(String?, String)>[];
    final script = Script()
      ..handlers['POST /v1/auth/login'] = ((_) =>
          json({'access_token': first, 'refresh_token': 'ref'}))
      ..handlers['GET /v1/me'] = ((_) => json(meJson))
      ..handlers['POST /v1/test-sale'] = ((request) {
        requests.add((request.headers['idempotency-key'], request.body));
        return requests.length.isOdd
            ? failure(401, 'invalid_token', 'Refresh needed')
            : json({'ok': true});
      })
      ..handlers['POST /v1/auth/refresh'] = ((_) =>
          json({'access_token': first, 'refresh_token': 'ref'}));
    final api = build(script, MemoryTokenStore());
    addTearDown(api.dispose);
    await api.login('a@b.com', 'pw');

    Future<Map<String, dynamic>> send() => api.postJson(
      '/v1/test-sale',
      {'invoice_uuid': 'original'},
      expectedUserId: 'u1',
      idempotencyKey: 'original-key',
    );

    expect(await send(), {'ok': true});
    expect(requests, hasLength(2));
    expect(requests.first, ('original-key', '{"invoice_uuid":"original"}'));
    expect(requests.last, requests.first);

    script.handlers['POST /v1/auth/refresh'] = ((_) =>
        json({'access_token': second, 'refresh_token': 'ref'}));
    await expectLater(send(), throwsStateError);
    expect(requests, hasLength(3));
  });

  test('refuses to talk over plain http', () {
    expect(
      () => ApiClient(
        baseUrl: Uri.parse('http://api.test'),
        httpClient: Script().client,
        tokens: MemoryTokenStore(),
      ),
      throwsArgumentError,
    );
  });

  test(
    'login keeps the refresh token in the store and the access token in memory',
    () async {
      final script = Script()
        ..handlers['POST /v1/auth/login'] = ((_) => json({
          'access_token': 'acc',
          'refresh_token': 'ref1',
          'expires_in': 900,
        }))
        ..handlers['GET /v1/me'] = ((_) => json(meJson));
      final tokens = MemoryTokenStore();
      final api = build(script, tokens);

      final result = await api.login(' a@b.com ', 'pw');

      expect(result.needsMfa, isFalse);
      expect(api.user?.email, 'a@b.com');
      expect(tokens.token, 'ref1');
      expect(
        script.bodies['POST /v1/auth/login'],
        containsPair('client', 'mobile'),
      );
      expect(
        script.bodies['POST /v1/auth/login'],
        containsPair('email', 'a@b.com'),
      ); // trimmed
      expect(script.headers['GET /v1/me']!['authorization'], 'Bearer acc');
      expect(script.headers['GET /v1/me']!['user-agent'], 'StorelyApp');
    },
  );

  test('a second factor is asked for, then completes the sign-in', () async {
    final script = Script()
      ..handlers['POST /v1/auth/login'] = ((_) =>
          json({'mfa_required': true, 'mfa_token': 'chal', 'expires_in': 300}))
      ..handlers['POST /v1/auth/mfa/verify'] = ((_) => json({
        'access_token': 'acc',
        'refresh_token': 'ref',
        'expires_in': 900,
      }))
      ..handlers['GET /v1/me'] = ((_) => json(meJson));
    final tokens = MemoryTokenStore();
    final api = build(script, tokens);

    final first = await api.login('a@b.com', 'pw');
    expect(first.needsMfa, isTrue);
    expect(api.user, isNull);
    expect(tokens.token, isNull); // nothing stored until the code is accepted

    final user = await api.completeMfa(first.mfaToken!, ' 123456 ');
    expect(user.email, 'a@b.com');
    expect(script.bodies['POST /v1/auth/mfa/verify'], {
      'mfa_token': 'chal',
      'code': '123456',
    });
    expect(tokens.token, 'ref');
  });

  test('errors carry the server message, code and wait time', () async {
    final script = Script()
      ..handlers['POST /v1/auth/login'] = ((_) => http.Response(
        jsonEncode({
          'error': {'code': 'rate_limited', 'message': 'Too many attempts.'},
        }),
        429,
        headers: {'retry-after': '30'},
      ));
    final api = build(script, MemoryTokenStore());

    await expectLater(
      api.login('a@b.com', 'pw'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.status, 'status', 429)
            .having((e) => e.code, 'code', 'rate_limited')
            .having((e) => e.message, 'message', 'Too many attempts.')
            .having(
              (e) => e.retryAfter,
              'retryAfter',
              const Duration(seconds: 30),
            ),
      ),
    );
  });

  test(
    'a non-JSON error page becomes a generic message, not a crash',
    () async {
      final script = Script()
        ..handlers['POST /v1/auth/login'] = ((_) =>
            http.Response('<html>502</html>', 502));
      final api = build(script, MemoryTokenStore());
      await expectLater(
        api.login('a@b.com', 'pw'),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 502)),
      );
    },
  );

  test(
    'an expired access token is refreshed once, even for concurrent requests',
    () async {
      var clock = DateTime.utc(2026, 1, 1);
      var refreshes = 0;
      final script = Script()
        ..handlers['POST /v1/auth/login'] = ((_) => json({
          'access_token': 'acc1',
          'refresh_token': 'ref1',
          'expires_in': 60,
        }))
        ..handlers['POST /v1/auth/refresh'] = ((_) {
          refreshes++;
          return json({
            'access_token': 'acc2',
            'refresh_token': 'ref2',
            'expires_in': 900,
          });
        })
        ..handlers['GET /v1/me'] = ((_) => json(meJson))
        ..handlers['GET /v1/ping'] = ((_) => json({'ok': true}));
      final tokens = MemoryTokenStore();
      final api = build(script, tokens, now: () => clock);
      await api.login('a@b.com', 'pw');

      clock = clock.add(const Duration(minutes: 5)); // acc1 is now stale
      await Future.wait([
        api.getJson('/v1/ping'),
        api.getJson('/v1/ping'),
        api.getJson('/v1/ping'),
      ]);

      expect(refreshes, 1);
      expect(tokens.token, 'ref2');
      expect(script.headers['GET /v1/ping']!['authorization'], 'Bearer acc2');
    },
  );

  test('a 401 triggers one refresh and one retry', () async {
    var pings = 0;
    final script = Script()
      ..handlers['POST /v1/auth/login'] = ((_) => json({
        'access_token': 'acc1',
        'refresh_token': 'ref1',
        'expires_in': 900,
      }))
      ..handlers['POST /v1/auth/refresh'] = ((_) => json({
        'access_token': 'acc2',
        'refresh_token': 'ref2',
        'expires_in': 900,
      }))
      ..handlers['GET /v1/me'] = ((_) => json(meJson))
      ..handlers['GET /v1/ping'] = ((request) {
        pings++;
        return request.headers['authorization'] == 'Bearer acc2'
            ? json({'ok': true})
            : failure(401, 'invalid_token', 'Sign in again.');
      });
    final api = build(script, MemoryTokenStore());
    await api.login('a@b.com', 'pw');

    expect(await api.getJson('/v1/ping'), {'ok': true});
    expect(pings, 2);
    expect(script.count('POST /v1/auth/refresh'), 1);
  });

  test(
    'when the server ends the session, the stored token is wiped and the user is signed out',
    () async {
      final script = Script()
        ..handlers['POST /v1/auth/login'] = ((_) => json({
          'access_token': 'acc1',
          'refresh_token': 'ref1',
          'expires_in': 900,
        }))
        ..handlers['GET /v1/me'] = ((_) => json(meJson))
        ..handlers['GET /v1/ping'] = ((_) =>
            failure(401, 'invalid_token', 'Sign in again.'))
        ..handlers['POST /v1/auth/refresh'] = ((_) =>
            failure(401, 'invalid_token', 'Sign in again.'));
      final tokens = MemoryTokenStore();
      final api = build(script, tokens);
      await api.login('a@b.com', 'pw');
      final events = <ApiUser?>[];
      api.userChanges.listen(events.add);

      await expectLater(api.getJson('/v1/ping'), throwsA(isA<ApiException>()));
      await Future<void>.delayed(Duration.zero);

      expect(tokens.token, isNull);
      expect(api.user, isNull);
      expect(events, [null]);
    },
  );

  test('a network failure while refreshing keeps the session', () async {
    var offline = false;
    final script = Script()
      ..handlers['POST /v1/auth/login'] = ((_) => json({
        'access_token': 'acc1',
        'refresh_token': 'ref1',
        'expires_in': 900,
      }))
      ..handlers['GET /v1/me'] = ((_) => json(meJson));
    final client = MockClient((request) async {
      if (offline) throw http.ClientException('no network');
      return script.respond(request);
    });
    final tokens = MemoryTokenStore();
    final api = ApiClient(
      baseUrl: Uri.parse('https://api.test'),
      httpClient: client,
      tokens: tokens,
      now: () => DateTime.utc(2030),
    );
    await api.login('a@b.com', 'pw');
    offline = true;

    await expectLater(
      api.getJson('/v1/ping'),
      throwsA(isA<http.ClientException>()),
    );
    expect(tokens.token, 'ref1'); // still signed in once the network is back
    expect(api.user, isNotNull);
  });

  test('a saved session is restored on the next launch', () async {
    final script = Script()
      ..handlers['POST /v1/auth/refresh'] = ((_) => json({
        'access_token': 'acc',
        'refresh_token': 'ref-new',
        'expires_in': 900,
      }))
      ..handlers['GET /v1/me'] = ((_) => json(meJson));
    final tokens = MemoryTokenStore()..token = 'ref-old';
    final api = build(script, tokens);

    final user = await api.restoreSession();

    expect(user?.email, 'a@b.com');
    expect(script.bodies['POST /v1/auth/refresh'], {
      'refresh_token': 'ref-old',
    });
    expect(tokens.token, 'ref-new'); // rotated
  });

  test(
    'with no saved session there is nothing to restore and no request is made',
    () async {
      final script = Script();
      final api = build(script, MemoryTokenStore());
      expect(await api.restoreSession(), isNull);
      expect(script.calls, isEmpty);
    },
  );

  test(
    'a revoked saved session restores to signed out and clears the token',
    () async {
      final script = Script()
        ..handlers['POST /v1/auth/refresh'] = ((_) =>
            failure(401, 'invalid_token', 'Sign in again.'));
      final tokens = MemoryTokenStore()..token = 'ref-old';
      final api = build(script, tokens);

      expect(await api.restoreSession(), isNull);
      expect(tokens.token, isNull);
    },
  );

  test('logging out works offline and always forgets the session', () async {
    final script = Script()
      ..handlers['POST /v1/auth/login'] = ((_) => json({
        'access_token': 'acc',
        'refresh_token': 'ref',
        'expires_in': 900,
      }))
      ..handlers['GET /v1/me'] = ((_) => json(meJson));
    final tokens = MemoryTokenStore();
    final api = ApiClient(
      baseUrl: Uri.parse('https://api.test'),
      httpClient: MockClient((request) async {
        if (request.url.path == '/v1/auth/logout') {
          throw http.ClientException('offline');
        }
        return script.respond(request);
      }),
      tokens: tokens,
    );
    await api.login('a@b.com', 'pw');

    await api.logout();

    expect(tokens.token, isNull);
    expect(api.user, isNull);
  });

  test('the password is only ever sent to the API, never kept', () async {
    final script = Script()
      ..handlers['POST /v1/auth/signup'] = ((_) =>
          json({'status': 'verification_sent'}, 202));
    final tokens = MemoryTokenStore();
    final api = build(script, tokens);

    await api.signUp('a@b.com', 'secret-pw', fullName: 'Asha');

    expect(script.bodies['POST /v1/auth/signup'], {
      'email': 'a@b.com',
      'password': 'secret-pw',
      'full_name': 'Asha',
    });
    expect(tokens.token, isNull);
  });

  group('security answers', () {
    test(
      'Google sign-in sends the nonce and, when linking, the code',
      () async {
        final script = Script()
          ..handlers['POST /v1/auth/google/nonce'] = ((_) =>
              json({'nonce': 'n-1234567890abcdef', 'expires_in': 600}))
          ..handlers['POST /v1/auth/google'] = ((_) => json({
            'access_token': 'a',
            'refresh_token': 'r',
            'expires_in': 900,
          }))
          ..handlers['GET /v1/me'] = ((_) => json(meJson));
        final api = build(script, MemoryTokenStore());

        final nonce = await api.googleNonce();
        expect(nonce, 'n-1234567890abcdef');
        await api.googleLogin('id-token', nonce: nonce, emailCode: ' 123456 ');

        expect(script.bodies['POST /v1/auth/google'], {
          'id_token': 'id-token',
          'nonce': 'n-1234567890abcdef',
          'email_code': '123456',
          'client': 'mobile',
          'device_label': 'Android',
        });
      },
    );

    test('no email_code is sent on a normal Google sign-in', () async {
      final script = Script()
        ..handlers['POST /v1/auth/google'] = ((_) => json({
          'access_token': 'a',
          'refresh_token': 'r',
          'expires_in': 900,
        }))
        ..handlers['GET /v1/me'] = ((_) => json(meJson));
      final api = build(script, MemoryTokenStore());
      await api.googleLogin('id-token', nonce: 'n');
      final body = script.bodies['POST /v1/auth/google'] as Map;
      expect(body.containsKey('email_code'), isFalse);
      expect(body['nonce'], 'n');
    });

    test('a missing nonce in the answer is an error, not an empty nonce', () {
      final script = Script()
        ..handlers['POST /v1/auth/google/nonce'] = ((_) => json({}));
      final api = build(script, MemoryTokenStore());
      expect(api.googleNonce(), throwsA(isA<ApiException>()));
    });

    test('busy, too large and code lockout are recognised', () async {
      Future<ApiException> refusal(http.Response response) async {
        final script = Script()
          ..handlers['POST /v1/auth/email-code'] = ((_) => response);
        final api = build(script, MemoryTokenStore());
        try {
          await api.sendEmailCode('a@b.com');
        } on ApiException catch (error) {
          expect(script.count('POST /v1/auth/email-code'), 1); // no retry
          return error;
        }
        fail('expected an ApiException');
      }

      final busy = await refusal(
        json({'detail': 'busy'}, 503, {'retry-after': '5'}),
      );
      expect(busy.isBusy, isTrue);
      expect(busy.retryAfter, const Duration(seconds: 5));

      final wrapped = await refusal(
        json(
          {
            'error': {'code': 'busy', 'message': 'Busy.'},
          },
          503,
          {'retry-after': '2'},
        ),
      );
      expect(wrapped.isBusy, isTrue);

      final locked = await refusal(
        json(
          {
            'error': {'code': 'code_locked', 'message': 'Locked.'},
          },
          429,
          {'retry-after': '3600'},
        ),
      );
      expect(locked.isCodeLocked, isTrue);
      expect(locked.retryAfter, const Duration(hours: 1));

      final large = await refusal(json({'detail': 'body_too_large'}, 413));
      expect(large.isTooLarge, isTrue);
      expect(large.code, 'body_too_large');
    });

    test('link_required carries the email in its details', () async {
      for (final body in [
        {'detail': 'link_required', 'email': 'a@shop.in'},
        {
          'error': {
            'code': 'link_required',
            'message': 'Confirm your email.',
            'email': 'a@shop.in',
          },
        },
      ]) {
        final script = Script()
          ..handlers['POST /v1/auth/google'] = ((_) => json(body, 409));
        final api = build(script, MemoryTokenStore());
        await expectLater(
          api.googleLogin('id-token', nonce: 'n'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.code, 'code', 'link_required')
                .having((e) => e.details['email'], 'email', 'a@shop.in'),
          ),
        );
      }
    });
  });
}
