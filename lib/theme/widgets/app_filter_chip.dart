import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../app_text.dart';

/// Filter chip (design `.chip`): 36 dp visual inside a 48 dp touch area,
/// white with a hairline at rest, ink with white text when on. Quick filters
/// show a check; [onClear] swaps the caret for a × with its own 48 dp area;
/// [badge] shows a yellow count circle.
class AppFilterChip extends StatelessWidget {
  final String label;
  final int? count;
  final int? badge;
  final bool selected;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final String? clearTooltip;

  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.badge,
    this.icon,
    this.trailingIcon,
    this.onClear,
    this.clearTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? AppColors.onAccentOf(context)
        : AppColors.labelOf(context);
    final countColor = fg.withValues(alpha: selected ? 0.8 : 0.6);
    final leadIcon =
        icon ??
        (selected && onClear == null && badge == null
            ? Icons.check_rounded
            : null);
    final clear = onClear;
    final main = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leadIcon != null) ...[
          Icon(leadIcon, size: 16, color: fg),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.subheadline.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 6),
          Text(
            '$count',
            style: AppText.subheadline.copyWith(
              color: countColor,
              fontWeight: FontWeight.w500,
              fontFeatures: AppText.tabular,
            ),
          ),
        ],
        if (badge != null) ...[
          const SizedBox(width: 6),
          Container(
            constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.yellow500,
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            child: Text(
              '$badge',
              style: AppText.caption.copyWith(
                color: AppColors.ink900,
                fontWeight: FontWeight.w700,
                fontFeatures: AppText.tabular,
              ),
            ),
          ),
        ],
        if (trailingIcon != null && clear == null) ...[
          const SizedBox(width: 4),
          Icon(trailingIcon, size: 18, color: fg),
        ],
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      child: CustomPaint(
        painter: _ChipBoxPainter(
          fill: selected
              ? AppColors.accentOf(context)
              : AppColors.surfaceOf(context),
          border: selected
              ? AppColors.accentOf(context)
              : AppColors.cardBorderOf(context),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      14,
                      12,
                      clear == null ? 14 : 2,
                      12,
                    ),
                    child: Center(widthFactor: 1, child: main),
                  ),
                ),
              ),
            ),
            if (clear != null)
              Tooltip(
                message: clearTooltip ?? '',
                child: InkResponse(
                  onTap: clear,
                  radius: 20,
                  child: SizedBox(
                    width: 36,
                    height: 48,
                    child: Icon(Icons.close_rounded, size: 16, color: fg),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Paints the chip's 36 dp box centred in its 48 dp touch area.
class _ChipBoxPainter extends CustomPainter {
  final Color fill;
  final Color border;

  const _ChipBoxPainter({required this.fill, required this.border});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 6.5, size.width - 1, size.height - 13),
      const Radius.circular(10),
    );
    canvas.drawRRect(rect, Paint()..color = fill);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ChipBoxPainter old) =>
      old.fill != fill || old.border != border;
}

/// 1 × 20 dp line between the quick filters and the sheet openers.
class AppChipDivider extends StatelessWidget {
  const AppChipDivider({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 20,
    margin: const EdgeInsets.symmetric(horizontal: 4),
    color: AppColors.cardBorderOf(context),
  );
}
