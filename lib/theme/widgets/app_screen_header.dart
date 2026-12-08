import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_colors.dart';
import '../app_spacing.dart';
import '../app_text.dart';

/// Unified compact screen header, usable as:
/// 1. A SliverPersistentHeader delegate (for scroll-collapsing headers)
/// 2. A plain AppBar-style widget for simple screens
///
/// All main screens (Home, Products, Bills, Store) use this.
class AppScreenHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final String? subtitle;
  final double topPadding;
  final List<Widget>? actions;

  /// When provided, replaces the title/subtitle area — e.g. an inline,
  /// borderless search field shown after tapping the header search icon.
  final Widget? titleOverride;

  const AppScreenHeaderDelegate({
    required this.title,
    this.subtitle,
    required this.topPadding,
    this.actions,
    this.titleOverride,
  });

  @override
  double get minExtent => topPadding + 52;

  /// Large title (28) with room for the shop name under it.
  @override
  double get maxExtent => topPadding + (subtitle != null ? 76 : 60);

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

    // Light header: dark status bar icons in light mode, light in dark mode.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.backgroundOf(context),
          border: Border(
            bottom: BorderSide(
              color: collapsed > 0.5 || overlapsContent
                  ? AppColors.separatorOf(context)
                  : Colors.transparent,
              width: 0.5,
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
            // Header extents are fixed, so its text grows at most 20 %
            // (like iOS navigation bars); content below scales fully.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: IconTheme.merge(
                data: IconThemeData(color: AppColors.labelOf(context)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child:
                          titleOverride ??
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTitle(
                                context,
                                fontSize: _lerp(28, 20, collapsed),
                              ),
                              if (subtitle != null && expanded > 0.05)
                                Opacity(
                                  opacity: expanded,
                                  child: Text(
                                    subtitle!,
                                    style: AppText.subheadline.copyWith(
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

  Widget _buildTitle(BuildContext context, {required double fontSize}) {
    final base = TextStyle(
      color: AppColors.labelOf(context),
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.2,
    );
    // Brand wordmark: "ly" in the logo's deep gold (decorative; the word is
    // still read as "Storely").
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
                    ? AppColors.accentDark
                    : AppColors.heroEnd,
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
      old.titleOverride != titleOverride;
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

/// A count shown next to a header's title (e.g. number of products).
class HeaderCount extends StatelessWidget {
  final int count;

  const HeaderCount(this.count, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.fillOf(context),
        borderRadius: BorderRadius.circular(12),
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
