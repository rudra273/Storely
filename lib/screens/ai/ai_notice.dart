import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_theme.dart';

String _key(String actor) => 'storely_ai_notice.$actor';

/// What Storely AI sends and to whom. Shown before the first use by each
/// account on this phone, and again when the server's notice version changes.
/// Returns false when the user does not agree to continue.
Future<bool> confirmAiNotice(
  BuildContext context, {
  required String actor,
  required int version,
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getInt(_key(actor)) == version) return true;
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
        content: const AiNoticeText(),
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
  await prefs.setInt(_key(actor), version);
  return true;
}

/// Both providers are named for everyone, whichever one answers.
class AiNoticeText extends StatelessWidget {
  const AiNoticeText({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final text in [
          l.aiNoticeProviders,
          l.aiNoticeAnalyst,
          l.aiNoticeBiller,
          l.aiNoticeSpeech,
          l.aiNoticeControl,
        ])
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
