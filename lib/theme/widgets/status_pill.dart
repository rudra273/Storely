import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_radius.dart';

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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.smRadius),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
    );
  }

  (Color bg, Color fg) _colorsFor(BuildContext context) {
    // Brand "info" and "neutral" foregrounds (charcoal / muted grey) are
    // nearly invisible on the dark surface, so resolve them per-theme.
    final infoFg = AppColors.brandOf(context);
    final neutralFg = AppColors.inkMutedOf(context);
    final warningFg = AppColors.isDark(context)
        ? AppColors.mutedGold
        : AppColors.warningInk;
    return switch (variant) {
      PillVariant.out => (
        AppColors.error.withValues(alpha: 0.1),
        AppColors.error,
      ),
      PillVariant.low => (AppColors.amber.withValues(alpha: 0.12), warningFg),
      PillVariant.paid => (
        AppColors.success.withValues(alpha: 0.1),
        AppColors.success,
      ),
      PillVariant.unpaid => (
        AppColors.error.withValues(alpha: 0.1),
        AppColors.error,
      ),
      PillVariant.success => (
        AppColors.success.withValues(alpha: 0.1),
        AppColors.success,
      ),
      PillVariant.warning => (
        AppColors.amber.withValues(alpha: 0.12),
        warningFg,
      ),
      PillVariant.info => (infoFg.withValues(alpha: 0.1), infoFg),
      PillVariant.neutral => (neutralFg.withValues(alpha: 0.14), neutralFg),
    };
  }
}
