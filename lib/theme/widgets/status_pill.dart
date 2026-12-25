import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_text.dart';

enum PillVariant { low, out, paid, unpaid, success, warning, info, neutral }

class StatusPill extends StatelessWidget {
  final String label;
  final PillVariant variant;

  const StatusPill({super.key, required this.label, required this.variant});

  factory StatusPill.low() =>
      const StatusPill(label: 'Low', variant: PillVariant.low);
  factory StatusPill.out() =>
      const StatusPill(label: 'Out', variant: PillVariant.out);
  factory StatusPill.paid() =>
      const StatusPill(label: 'Paid', variant: PillVariant.paid);
  factory StatusPill.unpaid() =>
      const StatusPill(label: 'Unpaid', variant: PillVariant.unpaid);
  factory StatusPill.partial() =>
      const StatusPill(label: 'Partial', variant: PillVariant.warning);

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _colorsFor(context);
    final icon = switch (variant) {
      PillVariant.low || PillVariant.warning => Icons.error_outline_rounded,
      PillVariant.out || PillVariant.unpaid => Icons.cancel_outlined,
      PillVariant.paid || PillVariant.success => Icons.check_circle_outline,
      _ => null,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 3),
          ],
          // Wraps in a narrow card instead of running past its edge.
          Flexible(
            child: Text(
              label,
              style: AppText.caption2.copyWith(
                color: fg,
                fontFeatures: AppText.tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Semantic text over a soft semantic wash (10 % light / 18 % dark).
  /// Status never relies on colour alone: every status includes a word and
  /// problem states also include an icon.
  (Color bg, Color fg) _colorsFor(BuildContext context) {
    final alpha = AppColors.isDark(context) ? 0.18 : 0.10;
    final fg = switch (variant) {
      PillVariant.out || PillVariant.unpaid => AppColors.dangerOf(context),
      PillVariant.paid || PillVariant.success => AppColors.successOf(context),
      PillVariant.low || PillVariant.warning => AppColors.warningOf(context),
      PillVariant.info => AppColors.onAccentSoftOf(context),
      PillVariant.neutral => AppColors.secondaryLabelOf(context),
    };
    final bg = switch (variant) {
      PillVariant.info => AppColors.accentSoftOf(context),
      PillVariant.neutral => AppColors.softFillOf(context),
      _ => fg.withValues(alpha: alpha),
    };
    return (bg, fg);
  }
}
