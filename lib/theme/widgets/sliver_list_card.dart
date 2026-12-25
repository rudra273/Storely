import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';

/// Rows in one bordered card, built only as they scroll into view. Like
/// `CompactListCard`, for lists that can grow. [itemBuilder] returns the row's
/// content; the card adds the touch area, the padding and the lines between.
class SliverListCard extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Null leaves the rows without a touch action.
  final void Function(int index)? onTap;

  const SliverListCard({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.onTap,
  });

  static const _corner = Radius.circular(AppRadius.lg);

  @override
  Widget build(BuildContext context) => DecoratedSliver(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: AppRadius.lgRadius,
      border: Border.all(color: AppColors.cardBorderOf(context)),
    ),
    sliver: SliverList.separated(
      itemCount: itemCount,
      separatorBuilder: (context, _) => Divider(
        height: 0.75,
        thickness: 0.75,
        color: AppColors.separatorOf(context),
      ),
      itemBuilder: (context, index) => Material(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.vertical(
          top: index == 0 ? _corner : Radius.zero,
          bottom: index == itemCount - 1 ? _corner : Radius.zero,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null ? null : () => onTap!(index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: itemBuilder(context, index),
            ),
          ),
        ),
      ),
    ),
  );
}
