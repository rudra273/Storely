import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_spacing.dart';
import '../app_text.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Optional overflow (3-dot) menu shown to the right of the action label,
  /// e.g. for per-section display settings.
  final VoidCallback? onMenu;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    final linkColor = AppColors.secondaryLabelOf(context);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppText.headline.copyWith(
                color: AppColors.labelOf(context),
              ),
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: linkColor,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _plainLabel(actionLabel!),
                  style: AppText.subheadline.copyWith(
                    color: linkColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.tertiaryLabelOf(context),
                ),
              ],
            ),
          ),
        if (onMenu != null)
          IconButton(
            onPressed: onMenu,
            tooltip: MaterialLocalizations.of(context).showMenuTooltip,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.more_horiz_rounded,
              size: 20,
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
      ],
    );
  }

  /// Older labels carry their own arrow ("View All →"); the chevron replaces it.
  static String _plainLabel(String label) =>
      label.replaceAll(RegExp(r'\s*[→›>]\s*$'), '');
}
