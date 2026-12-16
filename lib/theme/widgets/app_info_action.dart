import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../app_colors.dart';
import '../app_spacing.dart';

class AppInfoSection {
  final String title;
  final List<String> points;

  const AppInfoSection({required this.title, required this.points});
}

class AppInfoAction extends StatelessWidget {
  final String title;
  final String? intro;
  final List<AppInfoSection> sections;
  final Color? iconColor;

  const AppInfoAction({
    super.key,
    required this.title,
    required this.sections,
    this.intro,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip:
          Localizations.of<AppLocalizations>(
            context,
            AppLocalizations,
          )?.helpTooltip ??
          lookupAppLocalizations(const Locale('en')).helpTooltip,
      icon: Icon(Icons.info_outline_rounded, color: iconColor),
      onPressed: () => showAppInfoDialog(
        context,
        title: title,
        intro: intro,
        sections: sections,
      ),
    );
  }
}

Future<void> showAppInfoDialog(
  BuildContext context, {
  required String title,
  String? intro,
  required List<AppInfoSection> sections,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(
        Icons.info_outline_rounded,
        color: AppColors.tintOf(ctx),
        size: 32,
      ),
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (intro != null && intro.trim().isNotEmpty) ...[
              Text(
                intro,
                style: TextStyle(
                  color: AppColors.secondaryLabelOf(ctx),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            ...sections.map(_InfoSectionView.new),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(
            Localizations.of<AppLocalizations>(
                  ctx,
                  AppLocalizations,
                )?.helpGotIt ??
                lookupAppLocalizations(const Locale('en')).helpGotIt,
          ),
        ),
      ],
    ),
  );
}

class _InfoSectionView extends StatelessWidget {
  final AppInfoSection section;

  const _InfoSectionView(this.section);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.title,
            style: TextStyle(
              color: AppColors.labelOf(context),
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ...section.points.map(
            (point) => Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsetsDirectional.only(top: 7, end: 10),
                    decoration: BoxDecoration(
                      color: AppColors.tintOf(context),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      point,
                      style: TextStyle(
                        color: AppColors.secondaryLabelOf(context),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
