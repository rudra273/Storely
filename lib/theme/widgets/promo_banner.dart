import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;

import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';
import '../app_text.dart';

/// The 3D pictures for [PromoBanner] (sources: UI/image-style).
enum PromoPicture { photo, ask, premium, staff }

/// A tappable banner: small label, title, action and a 3D picture. Light in
/// both themes. Violet is only for Storely AI; everything else is yellow.
class PromoBanner extends StatelessWidget {
  final PromoPicture picture;
  final bool ai;

  /// A small mark before [label].
  final Widget? mark;
  final String label;
  final String title;
  final String action;
  final VoidCallback onTap;

  /// Leaves room at the right for the close button of [PromoBanners].
  final bool closable;

  const PromoBanner({
    super.key,
    required this.picture,
    this.ai = false,
    this.mark,
    required this.label,
    required this.title,
    required this.action,
    required this.onTap,
    this.closable = false,
  });

  static const minHeight = 136.0;
  static const _pictureSize = 116.0;

  @override
  Widget build(BuildContext context) {
    final accent = ai ? AppColors.aiViolet : AppColors.yellow800;
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: AppRadius.xlRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: ai
                ? const [AppColors.aiGradientStart, AppColors.aiGradientEnd]
                : const [AppColors.yellow50, AppColors.yellow100],
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.xlRadius,
          child: Semantics(
            button: true,
            label: '$label. $title. $action',
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: minHeight),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(18, 16, closable ? 28 : 18, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (mark case final mark?) ...[
                                  mark,
                                  const SizedBox(width: 6),
                                ],
                                Flexible(
                                  child: Text(
                                    label,
                                    style: AppText.label.copyWith(
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              title,
                              style: AppText.title2.copyWith(
                                color: AppColors.ink900,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    action,
                                    style: AppText.callout.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 18,
                                  color: accent,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Large text needs the whole width.
                      if (!AppText.isLarge(context)) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Image.asset(
                          'assets/pictures/banners/${picture.name}.webp',
                          width: _pictureSize,
                          height: _pictureSize,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                          excludeFromSemantics: true,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One or more [PromoBanner]s in one place, with an optional close button
/// that hides them all. Several swipe sideways, with dots below; they never move by
/// themselves. All are as tall as the tallest, at any text size.
class PromoBanners extends StatefulWidget {
  final List<Widget> banners;

  /// Null: no close button, the banners always show.
  final VoidCallback? onDismiss;
  final String? dismissTooltip;
  final Key? dismissKey;

  const PromoBanners({
    super.key,
    required this.banners,
    this.onDismiss,
    this.dismissTooltip,
    this.dismissKey,
  });

  @override
  State<PromoBanners> createState() => _PromoBannersState();
}

class _PromoBannersState extends State<PromoBanners> {
  final _scroll = ScrollController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    final position = _scroll.position;
    if (position.viewportDimension <= 0) return;
    final page = (position.pixels / position.viewportDimension).round().clamp(
      0,
      widget.banners.length - 1,
    );
    if (page != _page) setState(() => _page = page);
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    final close = widget.onDismiss == null
        ? const SizedBox.shrink()
        : Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              key: widget.dismissKey,
              onPressed: widget.onDismiss,
              tooltip: widget.dismissTooltip,
              icon: const Icon(
                Icons.close_rounded,
                size: 20,
                color: AppColors.ink700,
              ),
            ),
          );
    if (banners.length == 1) return Stack(children: [banners.single, close]);

    // A page is the card plus a gap, so cards do not touch while swiping.
    const gap = AppSpacing.md;
    final page = _page.clamp(0, banners.length - 1);
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Stack(
              children: [
                OverflowBox(
                  minWidth: width + gap,
                  maxWidth: width + gap,
                  fit: OverflowBoxFit.deferToChild,
                  child: SingleChildScrollView(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    physics: const PageScrollPhysics(),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final banner in banners)
                            SizedBox(
                              width: width + gap,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: gap / 2,
                                ),
                                child: banner,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                close,
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < banners.length; i++)
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == page ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == page
                      ? AppColors.labelOf(context)
                      : AppColors.separatorOf(context),
                  borderRadius: AppRadius.pillRadius,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
