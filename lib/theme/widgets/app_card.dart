import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';

/// A white card with a hairline border, radius 16, no shadow.
/// Use [onTap] to make it interactive (adds ripple).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? margin;

  /// Fills the card instead of [color] (the Home hero card).
  final Gradient? gradient;

  /// The hairline edge. Turn off for filled cards (hero, accent tiles).
  final bool showBorder;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.borderRadius,
    this.margin,
    this.gradient,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppRadius.lgRadius;
    final box = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: gradient == null ? color ?? AppColors.surfaceOf(context) : null,
        gradient: gradient,
        borderRadius: radius,
      ),
      // Drawn over the content so a filled child cannot cover the corners.
      foregroundDecoration: showBorder
          ? BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: AppColors.cardBorderOf(context)),
            )
          : null,
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Padding(
                  padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
                  child: child,
                ),
              ),
            )
          : Padding(
              padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
              child: child,
            ),
    );
    return box;
  }
}
