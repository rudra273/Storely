import '../../l10n/app_localizations.dart';
import '../../services/api/api_client.dart';

/// A clear, translated sentence for API refusals people can act on: the server
/// is busy, too many wrong codes, too many attempts, too large, wrong code.
/// Returns null for anything else, so the caller can show its own message.
///
/// None of these is retried automatically: the person tries again when ready.
String? apiErrorText(AppLocalizations l10n, Object error) {
  if (error is! ApiException) return null;
  final base = switch (error) {
    ApiException(isBusy: true) || ApiException(status: 503) => l10n.apiErrorBusy,
    ApiException(isCodeLocked: true) => l10n.apiErrorCodeLocked,
    ApiException(isTooLarge: true) => l10n.apiErrorTooLarge,
    ApiException(code: 'mfa_locked') => l10n.apiErrorMfaLocked,
    ApiException(status: 429) => l10n.apiErrorRateLimited,
    ApiException(code: 'invalid_code') => l10n.apiErrorInvalidCode,
    ApiException(code: 'json_too_deep') => l10n.apiErrorJsonTooDeep,
    ApiException(code: 'billing_codes_exhausted') =>
      l10n.apiErrorBillingCodesExhausted,
    ApiException(code: 'validation_error') => l10n.apiErrorValidation,
    _ => null,
  };
  if (base == null) return null;
  final reqId = error.details['request_id']?.toString().trim();
  if (reqId != null && reqId.isNotEmpty) return '$base (Ref: $reqId)';
  return base;
}
