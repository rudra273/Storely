import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';
import '../app_text.dart';

/// One list row for the whole app (docs/ui-redesign-plan.md section 6.4):
/// optional icon tile, title, subtitle, trailing value. At least 48 dp tall.
class CompactListRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const CompactListRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceOf(context),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppText.headline.copyWith(
                          color: AppColors.labelOf(context),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppText.subheadline.copyWith(
                            color: AppColors.secondaryLabelOf(context),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.md),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Name used by the redesign plan; same widget as [CompactListRow].
typedef AppListRow = CompactListRow;

/// Groups rows in a white card with inset hairline separators. The
/// separator starts at the title, not under the icon (like iOS lists).
class CompactListCard extends StatelessWidget {
  final List<Widget> rows;
  final EdgeInsetsGeometry? margin;

  /// Where separators start, from the card's start edge. Defaults to the
  /// title column of a row with a 32 dp icon tile.
  final double separatorIndent;

  const CompactListCard({
    super.key,
    required this.rows,
    this.margin,
    this.separatorIndent = AppSpacing.lg + AppIconTile.size + AppSpacing.md,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: AppRadius.lgRadius,
      ),
      // The border is drawn over the rows so their fill cannot cover it at
      // the rounded corners.
      foregroundDecoration: BoxDecoration(
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1)
              Divider(
                height: 0.5,
                thickness: 0.5,
                indent: separatorIndent,
                color: AppColors.separatorOf(context),
              ),
          ],
        ],
      ),
    );
  }
}

/// An inset grouped list: optional header and footer around a
/// [CompactListCard] (docs/ui-redesign-plan.md section 6.4).
class AppListSection extends StatelessWidget {
  final String? header;
  final String? footer;
  final List<Widget> rows;
  final EdgeInsetsGeometry? margin;

  const AppListSection({
    super.key,
    this.header,
    this.footer,
    required this.rows,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppText.footnote.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.lg,
                end: AppSpacing.lg,
                bottom: AppSpacing.sm,
              ),
              child: Semantics(
                header: true,
                child: Text(header!, style: muted),
              ),
            ),
          CompactListCard(rows: rows),
          if (footer != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.lg,
                end: AppSpacing.lg,
                top: AppSpacing.sm,
              ),
              child: Text(footer!, style: muted),
            ),
        ],
      ),
    );
  }
}

/// The row icon: a 32 dp rounded tile. Cream with a terracotta glyph in light
/// mode, graphite with a yellow glyph in dark mode. [danger] and [success]
/// tint the tile with that status colour instead.
class AppIconTile extends StatelessWidget {
  static const double size = 32;

  final IconData icon;
  final bool danger;
  final bool success;

  const AppIconTile({
    super.key,
    required this.icon,
    this.danger = false,
    this.success = false,
  });

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context);
    final Color glyph;
    final Color tile;
    if (danger || success) {
      glyph = danger
          ? AppColors.dangerOf(context)
          : AppColors.successOf(context);
      tile = glyph.withValues(alpha: dark ? 0.2 : 0.12);
    } else {
      glyph = AppColors.tintOf(context);
      tile = dark ? AppColors.surfaceElevatedDark : AppColors.accentSoft;
    }
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tile,
          borderRadius: AppRadius.smRadius,
        ),
        child: Icon(icon, color: glyph, size: 20),
      ),
    );
  }
}

/// Legacy row icon. Now draws an [AppIconTile]; [color] only matters when it
/// is a status colour (error / success), which picks the status tile.
class LeadingIconChip extends StatelessWidget {
  final IconData icon;
  final Color? color;

  const LeadingIconChip({super.key, required this.icon, this.color});

  static const _dangerColors = [
    AppColors.error,
    AppColors.dangerLight,
    AppColors.dangerDark,
  ];
  static const _successColors = [
    AppColors.success,
    AppColors.successLight,
    AppColors.successDark,
  ];

  @override
  Widget build(BuildContext context) {
    return AppIconTile(
      icon: icon,
      danger: _dangerColors.contains(color),
      success: _successColors.contains(color),
    );
  }
}

/// Dot indicator used for low-stock status.
class StatusDot extends StatelessWidget {
  final Color color;

  const StatusDot({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
