import '../../l10n/app_localizations.dart';
import '../../services/api/api_client.dart';

/// A clear, translated sentence for API refusals people can act on: the server
/// is busy, too many wrong codes, too many attempts, too large, wrong code.
/// Returns null for anything else, so the caller can show its own message.
///
/// None of these is retried automatically: the person tries again when ready.
String? apiErrorText(AppLocalizations l10n, Object error) {
  if (error is! ApiException) return null;
  if (error.isBusy || error.status == 503) return l10n.apiErrorBusy;
  if (error.isCodeLocked) return l10n.apiErrorCodeLocked;
  if (error.isTooLarge) return l10n.apiErrorTooLarge;
  if (error.status == 429) return l10n.apiErrorRateLimited;
  if (error.code == 'invalid_code') return l10n.apiErrorInvalidCode;
  return null;
}
