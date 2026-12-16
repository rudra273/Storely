import 'package:flutter/foundation.dart';

/// Storely API configuration. There are no user-entered backend credentials.
class CloudDefaults {
  const CloudDefaults._();
  static const apiUrl = String.fromEnvironment('STORELY_API_URL');
  static bool get apiAvailable => isHttpsUrl(apiUrl);

  /// True for an absolute https address with a host: the only kind of API
  /// address the app ever talks to.
  static bool isHttpsUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  static const devCaBase64 = String.fromEnvironment('STORELY_DEV_CA_B64');

  // The server enforces subscriptions; accounts can submit/claim requests before
  // gaining business access. Without a bundled API, free offline use still works.
  static bool get isAvailable => apiAvailable;

  /// Fails fast when a release build was given a non-https API address.
  ///
  /// Such an address is never contacted (the client refuses it), but a release
  /// built with one is a build mistake that would silently turn sync off, so the
  /// app stops at start-up with an error instead. `scripts/build-release.sh`
  /// refuses to build it in the first place. Debug builds and builds with no
  /// address (offline only) are not affected.
  static void checkReleaseConfig({
    bool release = kReleaseMode,
    String url = apiUrl,
  }) {
    if (!release || url.isEmpty || isHttpsUrl(url)) return;
    throw StateError(
      'This release build has a non-https STORELY_API_URL. '
      'Rebuild it with scripts/build-release.sh.',
    );
  }
}
