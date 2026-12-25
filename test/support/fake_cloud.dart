import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/api/token_store.dart';
import 'package:storely/services/cloud/api_cloud_backend.dart';
import 'package:storely/services/cloud_service.dart';

http.Response jsonReply(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Response failureReply(int status, String code, String message) =>
    jsonReply({
      'error': {'code': code, 'message': message},
    }, status);

const cloudTokens = {
  'access_token': 'tok-1',
  'refresh_token': 'ref-1',
  'expires_in': 900,
};

/// What `GET …/ai/access` answers (contract v2).
Map<String, Object?> aiAccessReply({
  bool analyst = true,
  bool biller = true,
  int questions = 12,
  int? chats,
  String? reason,
}) => {
  'v': 2,
  'analyst': {
    'available': analyst,
    'questions_left': questions,
    'chats_left': chats,
  },
  'biller': {'available': biller, 'seconds_left': 240},
  'resets_at': '2030-01-01T00:00:00Z',
  'reason': reason,
  'providers': ['google'],
  'notice_version': 1,
};

const cloudUser = {
  'id': 'u1',
  'email': 'owner@shop.test',
  'email_verified': true,
};

/// A signed-in shop with a scripted Storely API.
class FakeCloud {
  final calls = <String>[];
  final bodies = <String, Object?>{};
  final routes = <String, FutureOr<http.Response> Function(http.Request)>{};
  late final ApiClient api;
  late final ApiCloudBackend backend;

  FakeCloud({
    String deviceLabel = 'Counter Phone',
    String userAgent = 'StorelyApp',
  }) {
    routes['POST /v1/auth/login'] = (_) => jsonReply(cloudTokens);
    routes['GET /v1/me'] = (_) => jsonReply(cloudUser);
    api = ApiClient(
      baseUrl: Uri.parse('https://api.test'),
      httpClient: MockClient((request) async {
        final key = '${request.method} ${request.url.path}';
        calls.add(key);
        bodies[key] = request.body.isEmpty ? null : jsonDecode(request.body);
        final handler = routes[key];
        if (handler == null) {
          return failureReply(404, 'not_found', 'no route $key');
        }
        return handler(request);
      }),
      tokens: MemoryTokenStore(),
      userAgent: userAgent,
    );
    backend = ApiCloudBackend(api, deviceLabel: deviceLabel);
  }

  Future<void> signIn() async {
    final user = await backend.signIn('owner@shop.test', 'pw');
    CloudService.instance.setBackendForTesting(backend);
    CloudService.instance.state.value = CloudState(
      config: const CloudConfig.api('https://api.test'),
      user: user,
      membership: CloudMembership.member,
      shopRole: 'owner',
    );
  }

  void dispose() {
    api.dispose();
  }
}
