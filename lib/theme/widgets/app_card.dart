import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';

/// Crisp elevated-contrast card on the neutral canvas: radius 14, subtle 1 dp
/// hairline border, no heavy shadows.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? margin;

  /// Fills the card instead of [color] (e.g. the Home hero card).
  final Gradient? gradient;

  /// The hairline edge. Turn off for filled cards when desired.
  final bool showBorder;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.borderColor,
    this.borderRadius,
    this.margin,
    this.gradient,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppRadius.lgRadius;
    return Container(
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
              border: Border.all(
                color: borderColor ?? AppColors.cardBorderOf(context),
                width: 1,
              ),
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
  }
}
