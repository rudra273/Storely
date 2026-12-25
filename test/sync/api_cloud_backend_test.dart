import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:storely/models/shop_job.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/api/token_store.dart';
import 'package:storely/services/cloud/api_cloud_backend.dart';
import 'package:storely/services/cloud/cloud_backend.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/services/sync/sync_backend.dart';

http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Response failure(int status, String code, String message) => json({
  'error': {'code': code, 'message': message},
}, status);

const tokens = {'access_token': 'a', 'refresh_token': 'r', 'expires_in': 900};
const me = {'id': 'u1', 'email': 'a@b.com', 'email_verified': true};

class Harness {
  final calls = <String>[];
  final bodies = <String, Object?>{};
  final routes = <String, http.Response Function(http.Request)>{};
  late final ApiCloudBackend backend;
  late final ApiClient api;

  Harness({MemoryTokenStore? store}) {
    api = ApiClient(
      baseUrl: Uri.parse('https://api.test'),
      httpClient: MockClient((request) async {
        final key = '${request.method} ${request.url.path}';
        calls.add(key);
        bodies[key] = request.body.isEmpty ? null : jsonDecode(request.body);
        final route = routes[key];
        return route == null
            ? failure(404, 'x', 'no route $key')
            : route(request);
      }),
      tokens: store ?? MemoryTokenStore(),
    );
    backend = ApiCloudBackend(api);
  }
}

void main() {
  group('signing in', () {
    test('a normal sign-in returns the person', () async {
      final h = Harness()
        ..routes['POST /v1/auth/login'] = ((_) => json(tokens))
        ..routes['GET /v1/me'] = ((_) => json(me));
      final user = await h.backend.signIn('a@b.com', 'pw');
      expect(user.email, 'a@b.com');
      expect(h.backend.currentUser?.id, 'u1');
    });

    test(
      'two-factor: the password step throws, the code step finishes',
      () async {
        final h = Harness()
          ..routes['POST /v1/auth/login'] = ((_) =>
              json({'mfa_required': true, 'mfa_token': 'chal'}))
          ..routes['POST /v1/auth/mfa/verify'] = ((_) => json(tokens))
          ..routes['GET /v1/me'] = ((_) => json(me));
        await expectLater(
          h.backend.signIn('a@b.com', 'pw'),
          throwsA(isA<CloudMfaRequired>()),
        );
        expect(h.backend.currentUser, isNull);

        final user = await h.backend.completeMfa('123456');
        expect(user.email, 'a@b.com');
        expect(h.bodies['POST /v1/auth/mfa/verify'], {
          'mfa_token': 'chal',
          'code': '123456',
        });
      },
    );

    test(
      'a code without a password step first is a clear error, not a request',
      () async {
        final h = Harness();
        await expectLater(h.backend.completeMfa('123456'), throwsStateError);
        expect(h.calls, isEmpty);
      },
    );

    test(
      'an unconfirmed address asks for the email code instead of failing',
      () async {
        final h = Harness()
          ..routes['POST /v1/auth/login'] = ((_) => failure(
            403,
            'email_not_verified',
            'Verify your email address first.',
          ));
        await expectLater(
          h.backend.signIn(' a@b.com ', 'pw'),
          throwsA(
            isA<CloudEmailNotVerified>().having(
              (e) => e.email,
              'email',
              'a@b.com',
            ),
          ),
        );
      },
    );

    test('wrong credentials surface the server message untouched', () async {
      final h = Harness()
        ..routes['POST /v1/auth/login'] = ((_) => failure(
          401,
          'invalid_credentials',
          'Email or password is incorrect.',
        ));
      await expectLater(
        h.backend.signIn('a@b.com', 'nope'),
        throwsA(
          predicate((e) => e.toString() == 'Email or password is incorrect.'),
        ),
      );
    });
  });

  group('account', () {
    test('sign-up asks for an emailed code and signs nobody in', () async {
      final h = Harness()
        ..routes['POST /v1/auth/signup'] = ((_) =>
            json({'status': 'verification_sent'}, 202));
      final result = await h.backend.signUp('a@b.com', 'a-long-passphrase-123');
      expect(result.outcome, SignUpOutcome.emailCodeSent);
      expect(result.user, isNull);
      expect(h.backend.supportsEmailCodes, isTrue);
    });

    test(
      'verify, resend, forgot and reset hit the right endpoints with the right bodies',
      () async {
        final h = Harness()
          ..routes['POST /v1/auth/verify-email'] = ((_) =>
              json({'status': 'verified'}))
          ..routes['POST /v1/auth/resend-verification'] = ((_) =>
              json({'status': 'verification_sent'}, 202))
          ..routes['POST /v1/auth/password/forgot'] = ((_) =>
              json({'status': 'reset_code_sent'}, 202))
          ..routes['POST /v1/auth/password/reset'] = ((_) =>
              json({'status': 'password_reset'}));
        await h.backend.verifyEmail('a@b.com', '123456');
        await h.backend.resendVerificationCode('a@b.com');
        await h.backend.forgotPassword('a@b.com');
        await h.backend.resetPassword(
          'a@b.com',
          '654321',
          'new-passphrase-456',
        );
        expect(h.bodies['POST /v1/auth/verify-email'], {
          'email': 'a@b.com',
          'code': '123456',
        });
        expect(h.bodies['POST /v1/auth/password/reset'], {
          'email': 'a@b.com',
          'code': '654321',
          'new_password': 'new-passphrase-456',
        });
      },
    );
  });

  group('shops and members', () {
    Harness signedIn() => Harness()
      ..routes['POST /v1/auth/login'] = ((_) => json(tokens))
      ..routes['GET /v1/me'] = ((_) => json(me));

    test('membership is "has any shop"', () async {
      final yes = signedIn()
        ..routes['GET /v1/shops'] = ((_) => json([
          {'shop_id': 's'},
        ]));
      await yes.backend.signIn('a@b.com', 'pw');
      expect(await yes.backend.hasShopMembership(), isTrue);
      final no = signedIn()..routes['GET /v1/shops'] = ((_) => json([]));
      await no.backend.signIn('a@b.com', 'pw');
      expect(await no.backend.hasShopMembership(), isFalse);
    });

    test('businesses, invitations and the account plan are read', () async {
      final h = signedIn()
        ..routes['GET /v1/shops'] = ((_) => json([
          {
            'shop_id': 's1',
            'name': 'Main',
            'role': 'owner',
            'plan': 'premium',
            'is_owner': true,
          },
          {'shop_id': 's2', 'name': 'Friend', 'role': 'staff'},
        ]))
        ..routes['GET /v1/invites/pending'] = ((_) => json([
          {'shop_id': 's3', 'shop_name': 'Uncle', 'role': 'admin'},
        ]))
        ..routes['POST /v1/invites/accept'] = ((_) =>
            json({'status': 'joined'}));
      await h.backend.signIn('a@b.com', 'pw');
      h.routes['GET /v1/me'] = (_) => json({
        ...me,
        'premium': {'plan': 'premium', 'effective_status': 'active'},
        'owned_businesses': 1,
        'business_limit': 5,
      });
      final businesses = await h.backend.listBusinesses();
      expect(businesses.map((b) => b.shopId), ['s1', 's2']);
      expect(businesses.first.premium, isTrue);
      expect(businesses.last.isOwner, isFalse);
      final invites = await h.backend.listMyInvites();
      expect(invites.single.shopName, 'Uncle');
      expect(await h.backend.acceptInvite('s3'), 'joined');
      expect(h.bodies['POST /v1/invites/accept'], {'shop_id': 's3'});
      final plan = await h.backend.fetchAccountPlan();
      expect(plan.premium, isTrue);
      expect(plan.canAddBusiness, isTrue);
    });

    test('a Google account deletes itself with a Google token', () async {
      final h = signedIn()
        ..routes['DELETE /v1/me'] = ((_) => http.Response('', 204));
      await h.backend.signIn('a@b.com', 'pw');
      h.routes['GET /v1/me'] = ((_) => json({...me, 'has_password': false}));
      expect(await h.backend.accountHasPassword(), isFalse);
      await h.backend.deleteAccount(
        googleIdToken: 'google-id-token',
        deleteOwnedShops: true,
      );
      expect(h.bodies['DELETE /v1/me'], {
        'google_id_token': 'google-id-token',
        'delete_owned_shops': true,
      });
    });

    test('checking invites reloads the profile, which accepts them', () async {
      var meCalls = 0;
      var joined = false;
      final h = signedIn()
        ..routes['GET /v1/me'] = ((_) {
          meCalls++;
          if (meCalls > 1) joined = true; // the server accepted an invite
          return json(me);
        })
        ..routes['GET /v1/shops'] = ((_) => json([
          if (joined) {'shop_id': 's'},
        ]));
      await h.backend.signIn('a@b.com', 'pw');
      expect(await h.backend.hasShopMembership(), isFalse);
      expect(meCalls, 1);
      expect(await h.backend.hasShopMembership(checkInvites: true), isTrue);
      expect(meCalls, 2);
    });

    test('registering a shop keeps the phone\'s own shop id', () async {
      final h = signedIn()
        ..routes['POST /v1/shops'] = ((_) =>
            json({'shop_id': 'phone-id', 'status': 'created'}, 201));
      await h.backend.signIn('a@b.com', 'pw');
      await h.backend.registerShop(
        const ShopRegistration(
          shopId: 'phone-id',
          name: 'Sharma Kirana',
          gstin: '27AAAAA0000A1Z5',
        ),
      );
      expect(h.bodies['POST /v1/shops'], containsPair('shop_id', 'phone-id'));
      expect(h.bodies['POST /v1/shops'], containsPair('name', 'Sharma Kirana'));
    });

    test('another account\'s shop id is final: ShopOwnedElsewhere', () async {
      final h = signedIn()
        ..routes['POST /v1/shops'] = ((_) =>
            failure(409, 'shop_taken', 'That shop id is already in use.'));
      await h.backend.signIn('a@b.com', 'pw');
      await expectLater(
        h.backend.registerShop(
          const ShopRegistration(shopId: 'their-id', name: 'Shop 1'),
        ),
        throwsA(
          isA<ShopOwnedElsewhere>().having(
            (e) => e.shopId,
            'shopId',
            'their-id',
          ),
        ),
      );
    });

    test('the role is null (not an error) when it cannot be read', () async {
      final h = signedIn()
        ..routes['GET /v1/shops/s1/role'] = ((_) =>
            failure(500, 'internal_error', 'x'));
      await h.backend.signIn('a@b.com', 'pw');
      expect(await h.backend.fetchRole('s1'), isNull);
      h.routes['GET /v1/shops/s1/role'] = ((_) => json({'role': 'admin'}));
      expect(await h.backend.fetchRole('s1'), 'admin');
    });

    test('members and invites are mapped for the existing screens', () async {
      final h = signedIn()
        ..routes['GET /v1/shops/s1/members'] = ((_) => json([
          {
            'user_id': 'u1',
            'email': 'owner@x.in',
            'full_name': null,
            'role': 'owner',
            'created_at': '2026-10-01T00:00:00Z',
          },
          {
            'user_id': 'u2',
            'email': 'staff@x.in',
            'full_name': 'Ravi',
            'role': 'staff',
            'created_at': '2026-10-02T00:00:00Z',
          },
        ]))
        ..routes['GET /v1/shops/s1/invites'] = ((_) => json([
          {
            'id': 'i1',
            'email': 'new@x.in',
            'role': 'staff',
            'created_at': '2026-10-03T00:00:00Z',
          },
        ]));
      await h.backend.signIn('a@b.com', 'pw');
      final members = await h.backend.listMembers('s1');
      expect(members.map((m) => (m.email, m.role, m.isOwner)), [
        ('owner@x.in', 'owner', true),
        ('staff@x.in', 'staff', false),
      ]);
      expect(members.first.joinedAt, DateTime.utc(2026, 10, 1));
      final invites = await h.backend.listPendingInvites('s1');
      expect(invites.single.id, 'i1');
      expect(invites.single.email, 'new@x.in');
    });

    test(
      'invite, change role, remove and revoke use the right methods and paths',
      () async {
        final h = signedIn()
          ..routes['POST /v1/shops/s1/invites'] = ((_) =>
              json({'id': 'i1'}, 201))
          ..routes['PATCH /v1/shops/s1/members/u2'] = ((_) =>
              json({'status': 'updated'}))
          ..routes['DELETE /v1/shops/s1/members/u2'] = ((_) =>
              http.Response('', 204))
          ..routes['DELETE /v1/shops/s1/invites/i1'] = ((_) =>
              http.Response('', 204));
        await h.backend.signIn('a@b.com', 'pw');
        await h.backend.inviteMember('s1', 'new@x.in', 'staff');
        await h.backend.changeMember('s1', 'u2', role: 'admin');
        await h.backend.removeMember('s1', 'u2');
        await h.backend.revokeInvite('s1', 'i1');
        expect(h.bodies['POST /v1/shops/s1/invites'], {
          'email': 'new@x.in',
          'role': 'staff',
        });
        expect(h.bodies['PATCH /v1/shops/s1/members/u2'], {'role': 'admin'});
        await h.backend.changeMember('s1', 'u2', jobs: {});
        expect(h.bodies['PATCH /v1/shops/s1/members/u2'], {
          'permissions': <String>[],
        });
        await h.backend.inviteMember(
          's1',
          'new@x.in',
          'staff',
          jobs: {ShopJob.reports, ShopJob.billing},
        );
        expect(h.bodies['POST /v1/shops/s1/invites'], {
          'email': 'new@x.in',
          'role': 'staff',
          'permissions': ['billing', 'reports'],
        });
        expect(h.calls.where((c) => c.startsWith('DELETE')), hasLength(2));
      },
    );

    test('a refused action (not allowed) shows the server\'s reason', () async {
      final h = signedIn()
        ..routes['POST /v1/shops/s1/invites'] = ((_) =>
            failure(403, 'forbidden', 'Only the owner can invite an admin.'));
      await h.backend.signIn('a@b.com', 'pw');
      await expectLater(
        h.backend.inviteMember('s1', 'x@y.in', 'admin'),
        throwsA(
          predicate(
            (e) => e.toString() == 'Only the owner can invite an admin.',
          ),
        ),
      );
    });
  });

  group('the cloud settings', () {
    test('the Storely API address must be https and needs no key', () {
      expect(const CloudConfig.api('https://api.example.com').isValid, isTrue);
      expect(const CloudConfig.api('http://api.example.com').isValid, isFalse);
      expect(const CloudConfig.api('https://').isValid, isFalse);
    });
  });

  test(
    'with no signal at launch the last known person stays signed in',
    () async {
      final store = MemoryTokenStore()..token = 'saved-refresh';
      final h = Harness(store: store);
      expect(await h.api.hasStoredSession(), isTrue);
      h.api.adoptUser(const ApiUser(id: 'u1', email: 'a@b.com'));
      expect(h.backend.currentUser?.email, 'a@b.com');
      expect(store.token, 'saved-refresh'); // nothing was thrown away
    },
  );

  group('Google sign-in', () {
    String jwt(Map<String, Object?> claims) =>
        'h.${base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=', '')}.s';

    Harness google({required List<http.Response> answers}) {
      var nonces = 0;
      final h = Harness()
        ..routes['POST /v1/auth/google/nonce'] = ((_) =>
            json({'nonce': 'nonce-${++nonces}-abcdefghij', 'expires_in': 600}))
        ..routes['GET /v1/me'] = ((_) => json(me))
        ..routes['POST /v1/auth/email-code'] = ((_) =>
            json({'status': 'code_sent'}, 202));
      h.routes['POST /v1/auth/google'] = (_) => answers.removeAt(0);
      return h;
    }

    test('fetches a nonce, gives it to Google and sends it back', () async {
      final h = google(answers: [json(tokens)]);
      final asked = <String>[];
      final user = await h.backend.signInWithGoogle((nonce) async {
        asked.add(nonce);
        return 'google-token';
      });

      expect(user.email, 'a@b.com');
      expect(asked, ['nonce-1-abcdefghij']);
      expect(
        h.calls.indexOf('POST /v1/auth/google/nonce'),
        lessThan(h.calls.indexOf('POST /v1/auth/google')),
      );
      final body = h.bodies['POST /v1/auth/google'] as Map;
      expect(body['id_token'], 'google-token');
      expect(body['nonce'], 'nonce-1-abcdefghij');
      expect(body.containsKey('email_code'), isFalse);
    });

    test(
      'link_required asks for the emailed code, then links with a fresh nonce',
      () async {
        final h = google(
          answers: [
            failure(409, 'link_required', 'Confirm your email.'),
            json(tokens),
          ],
        );
        final asked = <String>[];
        Future<String> token(String nonce) async {
          asked.add(nonce);
          return jwt({'email': 'from-token@shop.in'});
        }

        await expectLater(
          h.backend.signInWithGoogle(token),
          throwsA(
            isA<CloudGoogleLinkRequired>().having(
              (e) => e.email,
              'email (from the token when the answer has none)',
              'from-token@shop.in',
            ),
          ),
        );
        expect(h.backend.currentUser, isNull);

        await h.backend.sendSignInCode('from-token@shop.in');
        expect(h.bodies['POST /v1/auth/email-code'], {
          'email': 'from-token@shop.in',
        });

        final user = await h.backend.signInWithGoogle(
          token,
          emailCode: '654321',
        );
        expect(user.id, 'u1');
        expect(asked, ['nonce-1-abcdefghij', 'nonce-2-abcdefghij']);
        final body = h.bodies['POST /v1/auth/google'] as Map;
        expect(body['nonce'], 'nonce-2-abcdefghij');
        expect(body['email_code'], '654321');
      },
    );

    test('the email in the link_required answer wins over the token', () async {
      final h = google(
        answers: [
          json({
            'error': {
              'code': 'link_required',
              'message': 'Confirm your email.',
              'email': 'owner@shop.in',
            },
          }, 409),
        ],
      );
      await expectLater(
        h.backend.signInWithGoogle(
          (_) async => jwt({'email': 'other@shop.in'}),
        ),
        throwsA(
          isA<CloudGoogleLinkRequired>().having(
            (e) => e.email,
            'email',
            'owner@shop.in',
          ),
        ),
      );
    });

    test('a busy server is reported once, not retried', () async {
      final h = google(
        answers: [
          json({'detail': 'busy'}, 503),
        ],
      );
      await expectLater(
        h.backend.signInWithGoogle((_) async => 'google-token'),
        throwsA(isA<ApiException>().having((e) => e.isBusy, 'busy', isTrue)),
      );
      expect(h.calls.where((c) => c == 'POST /v1/auth/google'), hasLength(1));
    });
  });
}
