import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';
import '../app_text.dart';

/// Standard list row for Storely: optional leading icon/dot, crisp 15 sp title,
/// muted 13 sp subtitle, and trailing widget. Minimum 48 dp touch target.
class CompactListRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const CompactListRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.subtitleColor,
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
              vertical: 11,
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
                            color:
                                subtitleColor ??
                                AppColors.secondaryLabelOf(context),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.sm),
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

/// Alias matching the design system naming.
typedef AppListRow = CompactListRow;

/// Groups rows inside a crisp card with hairline inset separators.
class CompactListCard extends StatelessWidget {
  final List<Widget> rows;
  final EdgeInsetsGeometry? margin;

  /// Where separators start, from the card's start edge. Defaults to the
  /// title column of a row with an [AppIconTile]; pass a custom indent for
  /// rows with a [StatusDot] or no leading widget.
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
                height: 0.75,
                thickness: 0.75,
                indent: separatorIndent,
                color: AppColors.separatorOf(context),
              ),
          ],
        ],
      ),
    );
  }
}

/// An inset grouped list: optional header and footer around a [CompactListCard].
class AppListSection extends StatelessWidget {
  final String? header;
  final String? footer;
  final List<Widget> rows;
  final EdgeInsetsGeometry? margin;
  final double? separatorIndent;

  const AppListSection({
    super.key,
    this.header,
    this.footer,
    required this.rows,
    this.margin,
    this.separatorIndent,
  });

  @override
  Widget build(BuildContext context) {
    final headerStyle = AppText.label.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    final footerStyle = AppText.footnote.copyWith(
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
                start: AppSpacing.xs,
                end: AppSpacing.xs,
                bottom: AppSpacing.sm,
              ),
              child: Semantics(
                header: true,
                child: Text(header!, style: headerStyle),
              ),
            ),
          CompactListCard(
            rows: rows,
            separatorIndent:
                separatorIndent ??
                (AppSpacing.lg + AppIconTile.size + AppSpacing.md),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.xs,
                end: AppSpacing.xs,
                top: AppSpacing.sm,
              ),
              child: Text(footer!, style: footerStyle),
            ),
        ],
      ),
    );
  }
}

/// Row icon well: crisp neutral slate surface + neutral glyph by default,
/// reserving semantic or brand tints strictly for status or brand highlights.
class AppIconTile extends StatelessWidget {
  static const double size = 34;

  final IconData icon;
  final bool danger;
  final bool success;
  final bool warning;
  final bool brand;

  const AppIconTile({
    super.key,
    required this.icon,
    this.danger = false,
    this.success = false,
    this.warning = false,
    this.brand = false,
  });

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context);
    final Color glyph;
    final Color tile;
    if (danger || success || warning) {
      glyph = danger
          ? AppColors.dangerOf(context)
          : warning
          ? AppColors.warningOf(context)
          : AppColors.successOf(context);
      tile = glyph.withValues(alpha: dark ? 0.18 : 0.10);
    } else if (brand) {
      glyph = AppColors.onBrandGoldSoftOf(context);
      tile = AppColors.brandGoldSoftOf(context);
    } else {
      glyph = AppColors.iconGlyphOf(context);
      tile = AppColors.iconSurfaceOf(context);
    }
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tile,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, color: glyph, size: 18),
      ),
    );
  }
}

/// Legacy row icon wrapper mapped onto [AppIconTile].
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
  static const _warningColors = [
    AppColors.warning,
    AppColors.warningLight,
    AppColors.warningDark,
  ];

  @override
  Widget build(BuildContext context) {
    return AppIconTile(
      icon: icon,
      danger: _dangerColors.contains(color),
      success: _successColors.contains(color),
      warning: _warningColors.contains(color),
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
