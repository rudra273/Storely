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

  static Future<void>? _initialized;

  static Future<void> _init() =>
      _initialized ??= GoogleSignIn.instance.initialize(
        serverClientId: serverClientId,
      );

  /// Shows Google's account picker and returns the signed ID token.
  static Future<String> idToken() async {
    if (!isConfigured) {
      throw const GoogleAuthUnavailable(
        'STORELY_GOOGLE_SERVER_CLIENT_ID is not set in this build.',
      );
    }
    try {
      await _init();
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
      await _init();
      await GoogleSignIn.instance.signOut();
    } on Object catch (error) {
      debugPrint('Google sign-out failed: $error');
    }
  }
}
