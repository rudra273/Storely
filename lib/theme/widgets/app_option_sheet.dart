import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';
import '../app_text.dart';

/// A row in an option sheet (design `.opt`): a 44 dp icon tile, a bold
/// title and a grey line under it; at least 64 dp tall.
class AppSheetOption extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const AppSheetOption({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    final end = trailing;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdRadius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 14),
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
                    ),
                    if (sub != null && sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: AppText.footnote.copyWith(
                          fontWeight: FontWeight.w500,
                          color: AppColors.tertiaryLabelOf(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (end != null) ...[const SizedBox(width: AppSpacing.sm), end],
            ],
          ),
        ),
      ),
    );
  }
}

/// 44 dp rounded icon tile for [AppSheetOption].
class AppOptionIcon extends StatelessWidget {
  final IconData icon;
  final Color? background;
  final Color? color;

  const AppOptionIcon(this.icon, {super.key, this.background, this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: background ?? AppColors.fillOf(context),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, size: 22, color: color ?? AppColors.labelOf(context)),
  );
}

/// Sheet frame from the design: 24 dp top corners, handle, a title, then
/// rows. Scrolls when the text is large and stays above the keyboard.
Future<T?> showAppOptionSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (sheetContext) => Padding(
    padding: EdgeInsets.only(
      bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
    ),
    child: SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  title,
                  style: AppText.title2.copyWith(
                    color: AppColors.labelOf(sheetContext),
                  ),
                ),
              ),
              builder(sheetContext),
            ],
          ),
        ),
      ),
    ),
  ),
);
