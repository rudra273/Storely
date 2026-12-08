import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';
import '../app_text.dart';

/// Unified screen header usable as a pinned SliverPersistentHeader delegate.
/// Matches [AppBarTheme] across all tabs: crisp white/charcoal surface, hairline
/// bottom divider, and consistent title typography.
class AppScreenHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final String? subtitle;
  final double topPadding;
  final List<Widget>? actions;

  /// When provided, replaces the title/subtitle area — e.g. an inline,
  /// borderless search field shown after tapping the header search icon.
  final Widget? titleOverride;

  /// Shown before the title, e.g. Home's round shop avatar. Part of the
  /// [onTitleTap] button when that is set.
  final Widget? leading;

  /// When set, the leading widget and title become one button that calls
  /// this — e.g. Home's business name opening the store profile.
  final VoidCallback? onTitleTap;

  /// Screen-reader hint for [onTitleTap], e.g. "Edit store profile".
  final String? titleTapHint;

  const AppScreenHeaderDelegate({
    required this.title,
    this.subtitle,
    required this.topPadding,
    this.actions,
    this.titleOverride,
    this.leading,
    this.onTitleTap,
    this.titleTapHint,
  });

  @override
  double get minExtent => topPadding + 56;

  @override
  double get maxExtent => topPadding + (subtitle != null ? 64 : 56);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = maxExtent - minExtent;
    final collapsed = range == 0 ? 1.0 : (shrinkOffset / range).clamp(0.0, 1.0);
    final expanded = 1.0 - collapsed;
    final dark = AppColors.isDark(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          border: Border(
            bottom: BorderSide(
              color: AppColors.separatorOf(context),
              width: 0.75,
            ),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.lg,
              end: AppSpacing.xs,
            ),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: IconTheme.merge(
                data: IconThemeData(
                  color: AppColors.labelOf(context),
                  size: 22,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child:
                          titleOverride ??
                          _tappable(
                            context,
                            _withLeading(
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildTitle(
                                    context,
                                    fontSize: _lerp(22, 20, collapsed),
                                  ),
                                  if (subtitle != null && expanded > 0.1)
                                    Opacity(
                                      opacity: expanded,
                                      child: Text(
                                        subtitle!,
                                        style: AppText.footnote.copyWith(
                                          color: AppColors.secondaryLabelOf(
                                            context,
                                          ),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                    ),
                    ...?actions,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// Puts [leading] (if any) before the title column.
  Widget _withLeading(Widget titleColumn) {
    final lead = leading;
    if (lead == null) return titleColumn;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        lead,
        const SizedBox(width: AppSpacing.md),
        Flexible(child: titleColumn),
      ],
    );
  }

  /// Wraps the title area in a 48 dp button when [onTitleTap] is set.
  Widget _tappable(BuildContext context, Widget child) {
    final onTap = onTitleTap;
    if (onTap == null) return child;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        button: true,
        hint: titleTapHint,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.smRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTitle(BuildContext context, {required double fontSize}) {
    final base = TextStyle(
      color: AppColors.labelOf(context),
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.35,
      height: 1.18,
    );
    // Brand wordmark: "ly" in the logo gold.
    if (title == 'Storely') {
      return Text.rich(
        TextSpan(
          style: base,
          children: [
            const TextSpan(text: 'Store'),
            TextSpan(
              text: 'ly',
              style: TextStyle(
                color: AppColors.isDark(context)
                    ? AppColors.brandGoldDark
                    : AppColors.brandGoldDeep,
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    return Text(
      title,
      style: base,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  @override
  bool shouldRebuild(covariant AppScreenHeaderDelegate old) =>
      old.title != title ||
      old.subtitle != subtitle ||
      old.topPadding != topPadding ||
      old.actions != actions ||
      old.titleOverride != titleOverride ||
      old.leading != leading ||
      old.onTitleTap != onTitleTap ||
      old.titleTapHint != titleTapHint;
}

/// Simple app bar for secondary/modal screens (not collapsing).
PreferredSizeWidget navyAppBar({
  required String title,
  List<Widget>? actions,
  bool showBack = true,
}) {
  return AppBar(
    title: Text(title),
    elevation: 0,
    scrolledUnderElevation: 0,
    automaticallyImplyLeading: showBack,
    actions: actions,
  );
}

/// Compact count badge next to a tab title (e.g. Items 14, Parties 2).
class HeaderCount extends StatelessWidget {
  final int count;

  const HeaderCount(this.count, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.softFillOf(context),
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: AppColors.cardBorderOf(context), width: 0.75),
      ),
      child: Text(
        '$count',
        semanticsLabel: '$count items',
        style: AppText.footnote.copyWith(
          color: AppColors.secondaryLabelOf(context),
          fontWeight: FontWeight.w600,
          fontFeatures: AppText.tabular,
        ),
      ),
    );
  }
}
