import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_theme.dart';

String _key(String actor) => 'storely_ai_notice.$actor';
String _stockerKey(String actor) => 'storely_ai_notice.stocker.$actor';
const _stockerVersion = 1;

/// What Storely AI sends and to whom. Shown before the first use by each
/// account on this phone, and again when the server's notice version changes.
/// Returns false when the user does not agree to continue.
Future<bool> confirmAiNotice(
  BuildContext context, {
  required String actor,
  required int version,
}) async {
  return _confirm(context, _key(actor), version, aiNoticeText(context.l10n));
}

List<String> aiNoticeText(AppLocalizations l) => [
  l.aiNoticeProviders,
  l.aiNoticeAnalyst,
  l.aiNoticeBiller,
  l.aiNoticeSpeech,
  l.aiNoticeControl,
];

List<String> stockerNoticeText(AppLocalizations l) => [
  l.aiNoticeStocker,
  l.aiNoticeStockerKept,
  l.aiNoticeStockerControl,
];

/// Photos and files can show another business's details, so Stocker is asked
/// about apart.
Future<bool> confirmStockerNotice(
  BuildContext context, {
  required String actor,
}) {
  final l = context.l10n;
  return _confirm(context, _stockerKey(actor), _stockerVersion, [
    l.aiNoticeProviders,
    ...stockerNoticeText(l),
  ]);
}

Future<bool> _confirm(
  BuildContext context,
  String key,
  int version,
  List<String> text,
) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getInt(key) == version) return true;
  if (!context.mounted) return false;
  final agreed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final l = context.l10n;
      return AlertDialog(
        key: const ValueKey('ai-notice'),
        scrollable: true,
        title: Text(l.aiNoticeTitle),
        content: AiNoticeText(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.aiNoticeLater),
          ),
          FilledButton(
            key: const ValueKey('ai-notice-agree'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.aiNoticeAgree),
          ),
        ],
      );
    },
  );
  if (agreed != true) return false;
  await prefs.setInt(key, version);
  return true;
}

/// Both providers are named for everyone, whichever one answers.
class AiNoticeText extends StatelessWidget {
  final List<String> text;
  const AiNoticeText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final text in text)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              text,
              style: AppText.body.copyWith(color: AppColors.labelOf(context)),
            ),
          ),
      ],
    );
  }
}
