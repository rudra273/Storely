import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// The person closed Google's account picker.
class GoogleAuthCancelled implements Exception {
  const GoogleAuthCancelled();
}

/// Google sign-in could not run (not set up in this build, no Google Play
/// services, wrong OAuth setup). [message] is for logs and support.
class GoogleAuthUnavailable implements Exception {
  final String message;
  const GoogleAuthUnavailable(this.message);

  @override
  String toString() => 'GoogleAuthUnavailable: $message';
}

/// Gets a Google ID token for the Storely API.
///
/// The token is requested for the Web OAuth client id ([serverClientId]); the
/// API accepts only tokens issued for that id. The Android OAuth clients (one
/// per signing key) only need to exist in Google Cloud; they are not passed here.
class GoogleAuth {
  const GoogleAuth._();

  static const serverClientId = String.fromEnvironment(
    'STORELY_GOOGLE_SERVER_CLIENT_ID',
  );

  static bool get isConfigured => serverClientId.isNotEmpty;

  static Future<void> _ready = Future.value();
  static bool _initialized = false;

  /// Sets the nonce for the next request. Google sign-in takes the nonce only
  /// in `initialize`, so it is called again before each sign-in. On Android
  /// (the only platform Storely ships) `initialize` just stores the client id
  /// and nonce for the next credential request, so calling it again is safe.
  /// Calls are chained so two sign-ins never interleave their settings.
  static Future<void> _init({String? nonce}) {
    final next = _ready.catchError((Object _) {}).then((_) async {
      await GoogleSignIn.instance.initialize(
        serverClientId: serverClientId,
        nonce: nonce,
      );
      _initialized = true;
    });
    _ready = next;
    return next;
  }

  /// Shows Google's account picker and returns the signed ID token.
  ///
  /// [nonce] (from the Storely API) is put in the token by Google, so the API
  /// can tell this token was made for this sign-in and refuse a replayed one.
  static Future<String> idToken({String? nonce}) async {
    if (!isConfigured) {
      throw const GoogleAuthUnavailable(
        'STORELY_GOOGLE_SERVER_CLIENT_ID is not set in this build.',
      );
    }
    try {
      await _init(nonce: nonce);
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null || token.isEmpty) {
        throw const GoogleAuthUnavailable('Google returned no ID token.');
      }
      return token;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        throw const GoogleAuthCancelled();
      }
      throw GoogleAuthUnavailable('${error.code.name}: ${error.description}');
    }
  }

  /// Forget the chosen Google account, so the next sign-in shows the picker.
  static Future<void> signOut() async {
    if (!isConfigured) return;
    try {
      if (!_initialized) await _init();
      await GoogleSignIn.instance.signOut();
    } on Object catch (error) {
      debugPrint('Google sign-out failed: $error');
    }
  }
}
