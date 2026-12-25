import 'dart:async';
import 'dart:convert';
import 'dart:io' show WebSocket, CompressionOptions;

import 'package:http/http.dart' as http;

import 'http_client_factory.dart';
import 'token_store.dart';

/// The server refused a request. [message] is safe to show to the user.
class ApiException implements Exception {
  final int status;
  final String code;
  final String message;
  final Duration? retryAfter;

  /// Extra fields of the error body besides code and message (for example the
  /// `email` of a `link_required` answer).
  final Map<String, Object?> details;

  const ApiException(
    this.status,
    this.code,
    this.message, {
    this.retryAfter,
    this.details = const {},
  });

  bool get isUnauthorized => status == 401;

  /// The server is at capacity (`503 busy`, with Retry-After). Nothing was
  /// done; try again later. Never retried automatically in a loop.
  bool get isBusy => status == 503 && code == 'busy';

  /// Too many wrong email codes for this account today (`429 code_locked`).
  bool get isCodeLocked => status == 429 && code == 'code_locked';

  /// The request body was over the server's size limit (413).
  bool get isTooLarge => status == 413;

  @override
  String toString() => message;
}

class ApiUser {
  final String id;
  final String email;
  final String? fullName;
  final bool emailVerified;

  const ApiUser({
    required this.id,
    required this.email,
    this.fullName,
    this.emailVerified = true,
  });

  factory ApiUser.fromJson(Map<String, dynamic> json) => ApiUser(
    id: json['id'].toString(),
    email: json['email'].toString(),
    fullName: json['full_name']?.toString(),
    emailVerified: json['email_verified'] != false,
  );
}

/// Outcome of the password step of logging in: either a session, or the
/// server wants a second-factor code (use [mfaToken] with [ApiClient.completeMfa]).
class LoginResult {
  final ApiUser? user;
  final String? mfaToken;

  const LoginResult.signedIn(ApiUser this.user) : mfaToken = null;
  const LoginResult.needsMfa(String this.mfaToken) : user = null;

  bool get needsMfa => mfaToken != null;
}

/// Talks to the Storely API over HTTPS only.
///
/// - The access token lives in memory; the refresh token in [TokenStore].
/// - A request that finds the access token expired refreshes it once, however
///   many requests are waiting, then retries (so rotating refresh tokens are
///   never used twice by this device).
/// - If the server says the session is over, the stored token is wiped and
///   [userChanges] emits null. A network failure never signs anyone out.
class ApiClient {
  ApiClient({
    required Uri baseUrl,
    required http.Client httpClient,
    required TokenStore tokens,
    this.userAgent = 'StorelyApp',
    this.timeout = const Duration(seconds: 30),
    DateTime Function()? now,
    Future<String> Function()? deviceId,
    this.confirmReplacement,
    this.onVerified,
  }) : baseUrl = _requireHttps(baseUrl),
       _http = httpClient,
       _tokens = tokens,
       _now = now ?? DateTime.now,
       _deviceId = deviceId;

  final Future<bool> Function()? confirmReplacement;
  final Future<void> Function(Map<String, dynamic>)? onVerified;

  /// Billing origin for compatibility with older servers. Never an access grant.
  static const deviceHeader = 'x-storely-device';
  final Future<String> Function()? _deviceId;
  String? _cachedDeviceId;

  final Uri baseUrl;
  final String userAgent;
  final Duration timeout;
  final http.Client _http;
  final TokenStore _tokens;
  final DateTime Function() _now;

  final _userChanges = StreamController<ApiUser?>.broadcast();
  String? _accessToken;
  DateTime? _accessExpiresAt;
  Future<void>? _refreshing;
  ApiUser? _user;

  ApiUser? get user => _user;
  Stream<ApiUser?> get userChanges => _userChanges.stream;
  bool get hasSession => _user != null;

  static Uri _requireHttps(Uri url) {
    if (url.scheme != 'https' || url.host.isEmpty) {
      throw ArgumentError.value(
        url.toString(),
        'baseUrl',
        'The Storely API must be reached over https',
      );
    }
    return url;
  }

  /// Picks up a session saved by an earlier launch. Returns the user, or null
  /// when there is none (or the server ended it). A network failure keeps the
  /// stored token and rethrows, so the next attempt can still succeed.
  Future<ApiUser?> restoreSession() async {
    if (await _tokens.readRefreshToken() == null) return null;
    try {
      await _refreshOnce();
      await _loadUser();
    } on ApiException catch (error) {
      if (error.isUnauthorized) return null;
      rethrow;
    }
    return _user;
  }

  /// True when an earlier launch left a refresh token behind.
  Future<bool> hasStoredSession() async =>
      await _tokens.readRefreshToken() != null;

  /// Starts out signed in as [user] without asking the server. Used at launch
  /// with no network: the stored refresh token is exchanged on the first request
  /// that needs it, so the person is not shown a sign-in screen in a shop with
  /// no signal.
  void adoptUser(ApiUser user) {
    _user = user;
    _userChanges.add(user);
  }

  // ── sign-in and account ──

  Future<Map<String, dynamic>> _loginRequest(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      return await postJson(path, body, auth: false);
    } on ApiException catch (error) {
      final token = error.details['replacement_token'];
      if (error.status != 409 ||
          error.code != 'mobile_session_active' ||
          token is! String ||
          token.isEmpty ||
          confirmReplacement == null) {
        rethrow;
      }
      if (!await confirmReplacement!()) {
        throw const ApiException(
          409,
          'replacement_cancelled',
          'Sign-in cancelled.',
        );
      }
      return postJson('/v1/auth/replace-mobile', {
        'replacement_token': token,
      }, auth: false);
    }
  }

  Future<LoginResult> login(
    String email,
    String password, {
    String deviceLabel = 'Android',
  }) async {
    final data = await _loginRequest('/v1/auth/login', {
      'email': email.trim(),
      'password': password,
      'client': 'mobile',
      'device_label': deviceLabel,
    });
    if (data['mfa_required'] == true) {
      return LoginResult.needsMfa(data['mfa_token'].toString());
    }
    return LoginResult.signedIn(await _acceptSession(data));
  }

  /// A single-use value (10 minutes) to bind the next Google sign-in to this
  /// request: pass it to Google, then back to [googleLogin], so an ID token
  /// taken from somewhere else cannot be replayed.
  Future<String> googleNonce() async {
    final data = await postJson('/v1/auth/google/nonce', null, auth: false);
    final nonce = data['nonce'];
    if (nonce is! String || nonce.isEmpty) {
      throw const ApiException(
        502,
        'invalid_nonce',
        'The server did not return a login nonce.',
      );
    }
    return nonce;
  }

  /// Sign in (or sign up) with a Google ID token. Same answer as [login].
  ///
  /// [nonce] is the value from [googleNonce] that Google put in the token.
  /// [emailCode] is the code emailed to the address after a `409
  /// link_required` answer: it proves the existing Storely account with that
  /// email is theirs before Google is linked to it.
  Future<LoginResult> googleLogin(
    String idToken, {
    required String nonce,
    String? emailCode,
    String deviceLabel = 'Android',
  }) async {
    final data = await _loginRequest('/v1/auth/google', {
      'id_token': idToken,
      'nonce': nonce,
      'email_code': ?emailCode?.trim(),
      'client': 'mobile',
      'device_label': deviceLabel,
    });
    if (data['mfa_required'] == true) {
      return LoginResult.needsMfa(data['mfa_token'].toString());
    }
    return LoginResult.signedIn(await _acceptSession(data));
  }

  Future<ApiUser> completeMfa(String mfaToken, String code) async {
    final data = await _loginRequest('/v1/auth/mfa/verify', {
      'mfa_token': mfaToken,
      'code': code.trim(),
    });
    return _acceptSession(data);
  }

  Future<void> signUp(String email, String password, {String? fullName}) =>
      postJson('/v1/auth/signup', {
        'email': email.trim(),
        'password': password,
        'full_name': ?fullName,
      }, auth: false);

  Future<void> verifyEmail(String email, String code) => postJson(
    '/v1/auth/verify-email',
    {'email': email.trim(), 'code': code.trim()},
    auth: false,
  );

  Future<void> resendVerification(String email) => postJson(
    '/v1/auth/resend-verification',
    {'email': email.trim()},
    auth: false,
  );

  /// Emails a 6-digit sign-in code (used to confirm an address before Google
  /// is linked to an existing account).
  Future<void> sendEmailCode(String email) =>
      postJson('/v1/auth/email-code', {'email': email.trim()}, auth: false);

  Future<void> forgotPassword(String email) => postJson(
    '/v1/auth/password/forgot',
    {'email': email.trim()},
    auth: false,
  );

  Future<void> resetPassword(String email, String code, String newPassword) =>
      postJson('/v1/auth/password/reset', {
        'email': email.trim(),
        'code': code.trim(),
        'new_password': newPassword,
      }, auth: false);

  /// Ends this device's session on the server (best effort) and forgets it.
  Future<void> logout() async {
    try {
      final refresh = await _tokens.readRefreshToken();
      await postJson('/v1/auth/logout', {
        'refresh_token': ?refresh,
      }, auth: _accessToken != null);
    } on Object {
      // Offline or already ended: logging out locally still has to work.
    } finally {
      await _forgetSession();
    }
  }

  Future<ApiUser> _acceptSession(Map<String, dynamic> data) async {
    _setAccess(
      data['access_token'] as String,
      (data['expires_in'] as num?)?.toInt(),
    );
    final refresh = data['refresh_token'] as String?;
    try {
      await _tokens.clear();
      if (refresh != null) await _tokens.writeRefreshToken(refresh);
      await _loadUser();
      return _user!;
    } on Object {
      // A partial login must never unlock a different cached identity.
      await _forgetSession();
      rethrow;
    }
  }

  Future<void> _loadUser() async {
    final me = await getJson('/v1/me');
    await onVerified?.call(me);
    _user = ApiUser.fromJson(me);
    _userChanges.add(_user);
  }

  Future<void> verifyMobileSession() async {
    final actor = _user;
    if (actor == null) return;
    final me = await getJson('/v1/me/mobile-access', expectedUserId: actor.id);
    if (!identical(actor, _user)) return;
    if (me['id'] != actor.id) {
      await _forgetSession();
      throw StateError('Session account mismatch.');
    }
    await onVerified?.call(me);
  }

  void _setAccess(String token, int? expiresInSeconds) {
    _accessToken = token;
    _accessExpiresAt = expiresInSeconds == null
        ? null
        : _now().add(Duration(seconds: expiresInSeconds));
  }

  /// False for accounts that only log in with Google (no password).
  Future<bool> accountHasPassword() async =>
      (await getJson('/v1/me'))['has_password'] != false;

  /// Deletes the account on the server. Proof is the [password] or a fresh
  /// [googleIdToken]; [code] is the second-factor code when two-factor is on.
  Future<void> deleteAccount({
    String? password,
    String? googleIdToken,
    String? code,
    required bool deleteOwnedShops,
  }) async {
    await deleteJson('/v1/me', {
      'password': ?password,
      'google_id_token': ?googleIdToken,
      'code': ?code,
      'delete_owned_shops': deleteOwnedShops,
    });
  }

  /// The device id belongs to the open local database: forget the cached one
  /// when that changes (another account's data on this phone).
  void forgetDeviceId() => _cachedDeviceId = null;

  Future<void> _forgetSession() async {
    _cachedDeviceId = null;
    _accessToken = null;
    _accessExpiresAt = null;
    await _tokens.clear();
    if (_user != null) {
      _user = null;
      _userChanges.add(null);
    }
  }

  // ── token refresh ──

  bool get _accessIsStale {
    final expires = _accessExpiresAt;
    return _accessToken == null ||
        (expires != null &&
            _now().isAfter(expires.subtract(const Duration(seconds: 30))));
  }

  Future<void> _refreshOnce() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<void> _doRefresh() async {
    final refresh = await _tokens.readRefreshToken();
    if (refresh == null) {
      throw const ApiException(401, 'invalid_token', 'Log in again.');
    }
    try {
      final data = await _request('POST', '/v1/auth/refresh', {
        'refresh_token': refresh,
      }, auth: false);
      _setAccess(
        data['access_token'] as String,
        (data['expires_in'] as num?)?.toInt(),
      );
      final next = data['refresh_token'] as String?;
      if (next != null) await _tokens.writeRefreshToken(next);
    } on ApiException catch (error) {
      if (error.isUnauthorized) await _forgetSession();
      rethrow;
    }
  }

  /// Credentials travel in the TLS upgrade headers, never in a URL.
  Future<WebSocket> openChangeSocket(String shopId, String actor) async {
    if (_user?.id != actor) throw StateError('Session changed');
    if (_accessIsStale) await _refreshOnce();
    final device = _deviceId;
    if (device != null) _cachedDeviceId ??= await device();
    if (_user?.id != actor || !_tokenBelongsTo(actor)) {
      throw StateError('Session changed');
    }
    final transport = createApiTransport()..connectionTimeout = timeout;
    final url = baseUrl
        .replace(
          scheme: 'wss',
          pathSegments: ['v1', 'shops', shopId, 'sync', 'events'],
          query: '',
          fragment: '',
        )
        .removeFragment();
    try {
      final socket = await WebSocket.connect(
        url.toString(),
        customClient: transport,
        headers: {
          'authorization': 'Bearer $_accessToken',
          deviceHeader: ?_cachedDeviceId,
        },
        compression: CompressionOptions.compressionOff,
      ).timeout(timeout);
      socket.pingInterval = const Duration(seconds: 30);
      return socket;
    } finally {
      transport.close(force: true);
    }
  }

  // ── requests ──

  Future<Map<String, dynamic>> getJson(String path, {String? expectedUserId}) =>
      _authed('GET', path, null, expectedUserId: expectedUserId);

  Future<Map<String, dynamic>> postJson(
    String path,
    Object? body, {
    bool auth = true,
    String? idempotencyKey,
    String? expectedUserId,
    Duration? timeout,
  }) => auth
      ? _authed(
          'POST',
          path,
          body,
          idempotencyKey: idempotencyKey,
          expectedUserId: expectedUserId,
          timeout: timeout,
        )
      : _request('POST', path, body, idempotencyKey: idempotencyKey);

  Future<Map<String, dynamic>> patchJson(String path, Object? body) =>
      _authed('PATCH', path, body);

  Future<Map<String, dynamic>> putJson(String path, Object? body) =>
      _authed('PUT', path, body);

  Future<Map<String, dynamic>> deleteJson(String path, [Object? body]) =>
      _authed('DELETE', path, body);

  Future<Map<String, dynamic>> _authed(
    String method,
    String path,
    Object? body, {
    String? idempotencyKey,
    String? expectedUserId,
    Duration? timeout,
  }) async {
    void checkActor() {
      if (expectedUserId != null && _user?.id != expectedUserId) {
        throw StateError(
          'The account changed before the request could finish.',
        );
      }
    }

    Future<Map<String, dynamic>> send() async {
      checkActor();
      final result = await _request(
        method,
        path,
        body,
        auth: true,
        idempotencyKey: idempotencyKey,
        expectedUserId: expectedUserId,
        timeout: timeout,
      );
      checkActor();
      return result;
    }

    checkActor();
    if (_accessIsStale) await _refreshOnce();
    try {
      return await send();
    } on ApiException catch (error) {
      if (!error.isUnauthorized) rethrow;
    }
    // The server rejected the token (e.g. clock drift): refresh once and retry.
    checkActor();
    await _refreshOnce();
    final retriedToken = _accessToken;
    try {
      return await send();
    } on ApiException catch (error) {
      if (error.isUnauthorized && retriedToken == _accessToken) {
        await _forgetSession();
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path,
    Object? body, {
    bool auth = false,
    String? idempotencyKey,
    String? expectedUserId,
    Duration? timeout,
  }) async {
    final wait = timeout ?? this.timeout;
    if (expectedUserId != null && !_tokenBelongsTo(expectedUserId)) {
      throw StateError(
        'The access token does not match the requested account.',
      );
    }
    final request = http.Request(method, baseUrl.resolve(path))
      ..headers['content-type'] = 'application/json'
      ..headers['accept'] = 'application/json'
      ..headers['user-agent'] = userAgent;
    if (auth && _accessToken != null) {
      request.headers['authorization'] = 'Bearer $_accessToken';
      final deviceId = _deviceId;
      if (deviceId != null) {
        request.headers[deviceHeader] = _cachedDeviceId ??= await deviceId();
      }
    }
    if (idempotencyKey != null) {
      request.headers['idempotency-key'] = idempotencyKey;
    }
    if (body != null) request.body = jsonEncode(body);

    // A pooled connection can close between checkout and response headers.
    // Retry a read once with the same credentials. Never replay mutations here.
    http.StreamedResponse streamed;
    try {
      streamed = await _http.send(request).timeout(wait);
    } on http.ClientException {
      if (method != 'GET' ||
          body != null ||
          !auth ||
          _accessToken == null ||
          request.headers['authorization'] != 'Bearer $_accessToken' ||
          _userChanges.isClosed) {
        rethrow;
      }
      final retry = http.Request(method, request.url)
        ..headers.addAll(request.headers);
      streamed = await _http.send(retry).timeout(wait);
    }
    final response = await http.Response.fromStream(streamed).timeout(wait);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.bodyBytes.isEmpty) return const {};
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : {'value': decoded};
    }
    throw _errorFrom(response);
  }

  // Check the Storely token's subject before sending account-bound data.
  // The API independently verifies the signature and current membership.
  bool _tokenBelongsTo(String userId) {
    final parts = _accessToken?.split('.');
    if (parts == null || parts.length != 3) return false;
    try {
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return claims is Map && claims['sub'] == userId;
    } on FormatException {
      return false;
    }
  }

  ApiException _errorFrom(http.Response response) {
    var code = 'http_${response.statusCode}';
    var message = 'The server could not complete the request.';
    final details = <String, Object?>{};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) {
        final error = decoded['error'];
        if (error is Map) {
          code = error['code']?.toString() ?? code;
          message = error['message']?.toString() ?? message;
          for (final entry in error.entries) {
            if (entry.key != 'code' && entry.key != 'message') {
              details[entry.key.toString()] = entry.value;
            }
          }
        } else if (decoded['detail'] is String) {
          // The short form `{"detail": "busy", ...}`.
          code = decoded['detail'] as String;
        }
        for (final entry in decoded.entries) {
          if (entry.key != 'error' && entry.key != 'detail') {
            details.putIfAbsent(entry.key.toString(), () => entry.value);
          }
        }
      }
    } on FormatException {
      // Not JSON (e.g. a proxy error page): keep the generic message.
    }
    final headerRequestId = response.headers['x-request-id']?.trim();
    if (headerRequestId != null && headerRequestId.isNotEmpty) {
      details.putIfAbsent('request_id', () => headerRequestId);
    }
    final wait = int.tryParse(response.headers['retry-after']?.trim() ?? '');
    return ApiException(
      response.statusCode,
      code,
      message,
      retryAfter: wait == null || wait < 0 ? null : Duration(seconds: wait),
      details: Map.unmodifiable(details),
    );
  }

  void dispose() {
    _http.close();
    _userChanges.close();
  }
}
