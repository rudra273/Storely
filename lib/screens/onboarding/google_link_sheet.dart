import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../services/auth/google_auth.dart';
import '../../theme/app_theme.dart';
import '../shared/api_error_text.dart';

/// Asks for the code emailed to [email] before Google is linked to the
/// existing Storely account with that address (the server answered
/// `409 link_required`).
///
/// The code is sent when the sheet opens ([sendCode]). [submit] signs in with
/// Google again, with a fresh nonce and the code; the sheet closes with true
/// once it succeeds, and stays open on a wrong code so the person can retry.
/// Returns false (or null) if they cancel.
Future<bool> showGoogleLinkSheet(
  BuildContext context, {
  required String email,
  required Future<void> Function() sendCode,
  required Future<void> Function(String code) submit,
}) async {
  final linked = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    isDismissible: false,
    builder: (_) =>
        GoogleLinkSheet(email: email, sendCode: sendCode, submit: submit),
  );
  return linked ?? false;
}

class GoogleLinkSheet extends StatefulWidget {
  final String email;
  final Future<void> Function() sendCode;
  final Future<void> Function(String code) submit;

  const GoogleLinkSheet({
    super.key,
    required this.email,
    required this.sendCode,
    required this.submit,
  });

  @override
  State<GoogleLinkSheet> createState() => _GoogleLinkSheetState();
}

class _GoogleLinkSheetState extends State<GoogleLinkSheet> {
  final _codeCtrl = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _send();
    });
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  String _errorText(Object error) {
    final l10n = context.l10n;
    return apiErrorText(l10n, error) ?? l10n.loginFailed;
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await widget.sendCode();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _info = context.l10n.googleLinkCodeSent;
      });
    } catch (error) {
      debugPrint('Sending the link code failed: $error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _errorText(error);
      });
    }
  }

  Future<void> _confirm() async {
    if (_busy) return;
    final code = _codeCtrl.text.trim();
    if (code.length != 6) {
      setState(() {
        _error = context.l10n.googleLinkCodeHint;
        _info = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await widget.submit(code);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on GoogleAuthCancelled {
      if (mounted) setState(() => _busy = false);
    } catch (error) {
      debugPrint('Linking Google failed: $error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _errorText(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final buttonSize = const Size.fromHeight(AppSpacing.buttonHeight);
    return SafeArea(
      child: SingleChildScrollView(
        key: const ValueKey('google-link-sheet'),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          0,
          AppSpacing.xxl,
          AppSpacing.xxl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.googleLinkTitle,
              style: AppText.title2.copyWith(color: AppColors.labelOf(context)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.googleLinkBody(widget.email),
              style: AppText.body.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              key: const ValueKey('google-link-code'),
              controller: _codeCtrl,
              autofocus: true,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                labelText: l10n.googleLinkCodeLabel,
                prefixIcon: const Icon(Icons.pin_outlined),
                errorText: _error,
                errorMaxLines: 4,
                helperText: _info,
                helperMaxLines: 4,
              ),
              onSubmitted: (_) => _confirm(),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              key: const ValueKey('google-link-confirm'),
              onPressed: _busy ? null : _confirm,
              style: FilledButton.styleFrom(minimumSize: buttonSize),
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.googleLinkContinue, textAlign: TextAlign.center),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              key: const ValueKey('google-link-resend'),
              onPressed: _busy ? null : _send,
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSpacing.minTouch),
              ),
              child: Text(l10n.googleLinkResend),
            ),
            TextButton(
              key: const ValueKey('google-link-cancel'),
              onPressed: _busy ? null : () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSpacing.minTouch),
              ),
              child: Text(l10n.googleLinkCancel),
            ),
          ],
        ),
      ),
    );
  }
}
