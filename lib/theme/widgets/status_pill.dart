import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_radius.dart';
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.smRadius),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 3),
          ],
          Text(label, style: AppText.caption2.copyWith(color: fg)),
        ],
      ),
    );
  }

  /// Status colour as text, the same colour at 12 % (light) / 20 % (dark)
  /// behind it. Status never relies on colour alone: there is always a word
  /// and, for problems, an icon.
  (Color bg, Color fg) _colorsFor(BuildContext context) {
    final alpha = AppColors.isDark(context) ? 0.2 : 0.12;
    final fg = switch (variant) {
      PillVariant.out || PillVariant.unpaid => AppColors.dangerOf(context),
      PillVariant.paid || PillVariant.success => AppColors.successOf(context),
      PillVariant.low || PillVariant.warning => AppColors.warningOf(context),
      PillVariant.info => AppColors.tintOf(context),
      PillVariant.neutral => AppColors.secondaryLabelOf(context),
    };
    final bg = switch (variant) {
      PillVariant.info => AppColors.accentSoftOf(context),
      PillVariant.neutral => AppColors.fillOf(context),
      _ => fg.withValues(alpha: alpha),
    };
    return (bg, fg);
  }
}
