import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';

/// Bundled with the app so it can be read before signing in or going online.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final sections = [
      (strings.termsAccessTitle, strings.termsAccess),
      (strings.termsPlanTitle, strings.termsPlan),
      (strings.termsOfflineTitle, strings.termsOffline),
      (strings.termsRecordsTitle, strings.termsRecords),
      (strings.termsAiTitle, strings.termsAi),
      (strings.termsPrivacyTitle, strings.termsPrivacy),
      (strings.termsHelpTitle, strings.termsHelp),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(strings.termsTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppCard(
            child: SelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.termsIntro,
                    style: AppText.body.copyWith(height: 1.5),
                  ),
                  for (final (title, body) in sections) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(title, style: AppText.headline),
                    const SizedBox(height: AppSpacing.xs),
                    Text(body, style: AppText.body.copyWith(height: 1.5)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
