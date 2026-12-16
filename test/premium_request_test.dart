import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/screens/premium_request_screen.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/api/api_sync_backend.dart';
import 'package:storely/services/api/token_store.dart';
import 'package:storely/services/cloud/premium_request_service.dart';
import 'package:storely/theme/app_theme.dart';

class DraftMemory implements PremiumDraftStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String v) async => value = v;
  @override
  Future<void> clear() async => value = null;
}

const userId = 'owner-1';
const shopId = 'active-shop-123';

String jwt(String subject) =>
    'header.${base64Url.encode(utf8.encode(jsonEncode({'sub': subject})))}.signature';

http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Response refusal(int status, String code) => json({
  'error': {'code': code, 'message': code},
}, status);

ApiClient client(http.Client transport) => ApiClient(
  baseUrl: Uri.parse('https://api.test'),
  httpClient: transport,
  tokens: MemoryTokenStore(),
);

/// An ApiClient signed in as [userId]; [handler] answers everything else.
Future<ApiClient> signedIn(
  Future<http.Response> Function(http.Request request) handler,
) async {
  final api = client(
    MockClient((request) async {
      if (request.url.path == '/v1/auth/login') {
        return json({
          'access_token': jwt(userId),
          'refresh_token': 'refresh',
          'expires_in': 900,
        });
      }
      if (request.url.path == '/v1/me' && request.method == 'GET') {
        return json({
          'id': userId,
          'email': 'owner@example.com',
          'full_name': 'Asha Owner',
        });
      }
      return handler(request);
    }),
  );
  await api.login('owner@example.com', 'test-password');
  return api;
}

Widget app(Widget home) => MaterialApp(
  theme: StorelyTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

Future<void> fillAndSend(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const ValueKey('premium-request-phone')),
    '+91 98765 43210',
  );
  final consent = find.byKey(const ValueKey('premium-request-consent'));
  await tester.ensureVisible(consent);
  await tester.tap(consent);
  await tester.pump();
  final send = find.byKey(const ValueKey('premium-request-send'));
  await tester.ensureVisible(send);
  await tester.tap(send);
  await tester.pumpAndSettle();
}

void main() {
  test('request is an authenticated POST /v1/me/premium-requests for the '
      'active shop, and a retry after a lost response reuses the id', () async {
    final store = DraftMemory();
    final bodies = <Map<String, dynamic>>[];
    final api = await signedIn((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/v1/me/premium-requests');
      expect(request.headers['authorization'], 'Bearer ${jwt(userId)}');
      expect(store.value, isNotNull); // id saved before the call
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      bodies.add(body);
      if (bodies.length == 1) throw http.ClientException('No connection');
      return json({'id': body['id'], 'status': 'pending'}, 201);
    });
    var service = PremiumRequestService(api: () => api, store: store);
    await expectLater(
      service.submit(
        shopId: shopId,
        shopName: 'Ganesh Store',
        contactName: 'Asha',
        phone: '+919876543210',
      ),
      throwsA(isA<http.ClientException>()),
    );
    service = PremiumRequestService(api: () => api, store: store); // restart
    final sent = await service.submit(
      shopId: shopId,
      shopName: 'Ganesh Store',
      contactName: 'Asha',
      phone: '+919876543210',
    );
    expect(bodies, hasLength(2));
    expect(bodies[1]['id'], bodies[0]['id']);
    expect(bodies[0], {
      'id': bodies[0]['id'],
      'request_kind': 'existing_android',
      'shop_id': shopId,
      'shop_name': 'Ganesh Store',
      'contact_name': 'Asha',
      'phone': '+919876543210',
      'contact_consent': true,
    });
    expect(sent.status, 'pending');
    expect(store.value, isNull); // delivered: the next request is a new one
    api.dispose();
  });

  test('a saved id belongs to its account and shop only', () async {
    final store = DraftMemory()
      ..value = jsonEncode({
        'id': 'old-id',
        'user_id': 'someone-else',
        'shop_id': shopId,
      });
    final ids = <Object?>[];
    final api = await signedIn((request) async {
      ids.add((jsonDecode(request.body) as Map)['id']);
      return json({'status': 'pending'}, 201);
    });
    await PremiumRequestService(api: () => api, store: store).submit(
      shopId: shopId,
      shopName: 'Shop',
      contactName: 'Asha',
      phone: '+919876543210',
    );
    expect(ids.single, isNot('old-id'));
    api.dispose();
  });

  test('signed out: no request is sent', () async {
    final service = PremiumRequestService(
      api: () => null,
      store: DraftMemory(),
    );
    expect(service.isSignedIn, isFalse);
    await expectLater(
      service.submit(
        shopId: shopId,
        shopName: 'Shop',
        contactName: 'Asha',
        phone: '+919876543210',
      ),
      throwsStateError,
    );
    await expectLater(service.latest(), throwsStateError);
  });

  test('refusals: 403 not_shop_owner and 409 already_premium', () async {
    for (final (status, code, reason) in [
      (403, 'not_shop_owner', PremiumRefusal.notOwner),
      (409, 'already_premium', PremiumRefusal.alreadyPremium),
    ]) {
      final store = DraftMemory();
      final api = await signedIn((_) async => refusal(status, code));
      await expectLater(
        PremiumRequestService(api: () => api, store: store).submit(
          shopId: shopId,
          shopName: 'Shop',
          contactName: 'Asha',
          phone: '+919876543210',
        ),
        throwsA(
          isA<PremiumRequestRefused>().having(
            (e) => e.reason,
            'reason',
            reason,
          ),
        ),
      );
      api.dispose();
    }
  });

  test('status is the newest of GET /v1/me/premium-requests', () async {
    final api = await signedIn((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/v1/me/premium-requests');
      expect(request.headers['authorization'], isNotNull);
      return json([
        {
          'id': 'older',
          'status': 'rejected',
          'created_at': '2026-12-01T10:00:00Z',
        },
        {
          'id': 'newer',
          'status': 'contacted',
          'shop_name': 'Ganesh Store',
          'local_shop_id': shopId,
          'created_at': '2026-12-10T10:00:00Z',
        },
      ]);
    });
    final latest = await PremiumRequestService(
      api: () => api,
      store: DraftMemory(),
    ).latest();
    expect(latest!.id, 'newer');
    expect(latest.status, 'contacted');
    expect(latest.shopName, 'Ganesh Store');
    api.dispose();
  });

  test(
    'sync selects this local shop when the account owns multiple shops',
    () async {
      final transport = MockClient((request) async {
        if (request.url.path.endsWith('/login')) {
          return http.Response(
            jsonEncode({
              'access_token': 'a',
              'refresh_token': 'r',
              'expires_in': 900,
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/entitlement')) {
          return http.Response('{"cloud_sync":true}', 200);
        }
        if (request.url.path.endsWith('/me')) {
          return http.Response('{"id":"u","email":"owner@example.com"}', 200);
        }
        return http.Response(
          '[{"shop_id":"older-shop"},{"shop_id":"this-local-shop"}]',
          200,
        );
      });
      final authed = client(transport);
      await authed.login('owner@example.com', 'test-password');
      final backend = ApiSyncBackend(
        authed,
        preferredShopId: () async => 'this-local-shop',
      );
      expect(await backend.resolveMembershipShopId(), 'this-local-shop');
      authed.dispose();
    },
  );

  group('screen', () {
    testWidgets('form for the open business; no shop code; sends request', (
      tester,
    ) async {
      final bodies = <Map>[];
      late ApiClient api;
      await tester.runAsync(() async {
        api = await signedIn((request) async {
          if (request.method == 'GET') return json(<Object>[]);
          final body = jsonDecode(request.body) as Map;
          bodies.add(body);
          return json({'id': body['id'], 'status': 'pending'}, 201);
        });
      });
      final service = PremiumRequestService(
        api: () => api,
        store: DraftMemory(),
      );
      await tester.pumpWidget(
        app(
          PremiumRequestScreen(
            requests: service,
            shopId: shopId,
            shopName: 'Ganesh Store',
            onPremiumOn: () async {},
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      // No shop code or web-claim leftovers.
      expect(find.textContaining(shopId), findsNothing);
      expect(find.textContaining('Shop code'), findsNothing);
      expect(find.text('Copy shop code'), findsNothing);
      expect(find.text('Find my web request'), findsNothing);
      // Prefilled from the store profile and the account.
      expect(find.text('Ganesh Store'), findsOneWidget);
      expect(find.text('Asha Owner'), findsOneWidget);
      await tester.runAsync(() => fillAndSend(tester));
      await tester.pumpAndSettle();
      expect(bodies.single['shop_id'], shopId);
      expect(bodies.single['phone'], '+919876543210');
      expect(bodies.single['contact_name'], 'Asha Owner');
      expect(
        find.byKey(const ValueKey('premium-request-status')),
        findsOneWidget,
      );
      expect(find.text('Pending'), findsOneWidget);
      expect(find.byKey(const ValueKey('premium-request-send')), findsNothing);
      api.dispose();
    });

    testWidgets('403 not_shop_owner shows the owner-only message', (
      tester,
    ) async {
      late ApiClient api;
      await tester.runAsync(() async {
        api = await signedIn(
          (request) async => request.method == 'GET'
              ? json(<Object>[])
              : refusal(403, 'not_shop_owner'),
        );
      });
      await tester.pumpWidget(
        app(
          PremiumRequestScreen(
            requests: PremiumRequestService(
              api: () => api,
              store: DraftMemory(),
            ),
            shopId: shopId,
            shopName: 'Ganesh Store',
            onPremiumOn: () async {},
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      await tester.runAsync(() => fillAndSend(tester));
      await tester.pumpAndSettle();
      expect(
        find.text('Only the business owner can request Premium.'),
        findsOneWidget,
      );
      api.dispose();
    });

    testWidgets('409 already_premium shows Premium is on and refreshes the '
        'plan', (tester) async {
      var refreshed = 0;
      late ApiClient api;
      await tester.runAsync(() async {
        api = await signedIn(
          (request) async => request.method == 'GET'
              ? json(<Object>[])
              : refusal(409, 'already_premium'),
        );
      });
      await tester.pumpWidget(
        app(
          PremiumRequestScreen(
            requests: PremiumRequestService(
              api: () => api,
              store: DraftMemory(),
            ),
            shopId: shopId,
            shopName: 'Ganesh Store',
            onPremiumOn: () async => refreshed++,
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      await tester.runAsync(() => fillAndSend(tester));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('premium-request-on')), findsOneWidget);
      expect(
        find.text('Premium is already on for your account.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('premium-request-send')), findsNothing);
      expect(refreshed, 1);
      api.dispose();
    });

    testWidgets('status card refreshes; approval turns Premium on', (
      tester,
    ) async {
      var status = 'pending';
      var refreshed = 0;
      late ApiClient api;
      await tester.runAsync(() async {
        api = await signedIn(
          (request) async => json([
            {
              'id': 'req-1',
              'status': status,
              'shop_name': 'Ganesh Store',
              'created_at': '2026-12-10T10:00:00Z',
            },
          ]),
        );
      });
      await tester.pumpWidget(
        app(
          PremiumRequestScreen(
            requests: PremiumRequestService(
              api: () => api,
              store: DraftMemory(),
            ),
            shopId: shopId,
            shopName: 'Ganesh Store',
            onPremiumOn: () async => refreshed++,
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text('Pending'), findsOneWidget);
      expect(find.byKey(const ValueKey('premium-request-send')), findsNothing);
      expect(refreshed, 0);
      status = 'approved';
      await tester.runAsync(() async {
        await tester.tap(find.text('Refresh status'));
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('premium-request-on')), findsOneWidget);
      expect(refreshed, 1);
      api.dispose();
    });

    testWidgets('a declined request can be sent again', (tester) async {
      late ApiClient api;
      await tester.runAsync(() async {
        api = await signedIn(
          (request) async => json([
            {'id': 'req-1', 'status': 'rejected'},
          ]),
        );
      });
      await tester.pumpWidget(
        app(
          PremiumRequestScreen(
            requests: PremiumRequestService(
              api: () => api,
              store: DraftMemory(),
            ),
            shopId: shopId,
            shopName: 'Ganesh Store',
            onPremiumOn: () async {},
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text('Declined'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('premium-request-send'), skipOffstage: false),
        findsOneWidget,
      );
      api.dispose();
    });
  });
}
