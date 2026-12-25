import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../config/support_config.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';

class AboutAppScreen extends StatefulWidget {
  const AboutAppScreen({super.key});

  @override
  State<AboutAppScreen> createState() => _AboutAppScreenState();
}

class _AboutAppScreenState extends State<AboutAppScreen> {
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(l10n.storeAbout)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                Text(
                  'Storely',
                  style: AppText.title1.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.aboutTagline,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FutureBuilder<PackageInfo>(
                  future: _packageInfo,
                  builder: (context, snapshot) => StatusPill(
                    label: l10n.aboutVersion(snapshot.data?.version ?? ''),
                    variant: PillVariant.neutral,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.aboutGoodToKnow, style: AppText.headline),
                for (final (icon, text) in [
                  (Icons.wifi_off_rounded, l10n.aboutOffline),
                  (Icons.cloud_done_outlined, l10n.aboutBackup),
                  (Icons.lock_outline_rounded, l10n.aboutData),
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 22, color: AppColors.labelOf(context)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: Text(text, style: AppText.body)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.mail_outline_rounded),
              title: Text(l10n.storeHelpSupport),
              subtitle: const Text(SupportConfig.email),
            ),
          ),
        ],
      ),
    );
  }
}
