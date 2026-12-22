import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/features.dart';
import '../l10n/l10n.dart';
import '../screens/premium/premium_promo_sheet.dart';
import '../theme/app_theme.dart';
import '../utils/test_keys.dart';

/// How the "Start a bill" sheet opens the bill screen.
enum BillStartOption { scanBarcode, searchItems, voice }

/// "Speak a bill" in a build without Storely AI: opens the Premium pop-up.
const _speakABill = #speakABill;

/// Main bottom bar: Home · Items · New Bill · Parties · More.
///
/// Inactive tabs are ink-500 line icons; the active tab is an ink line icon
/// with a light fill on a neutral 40 dp squircle matching New Bill's height
/// and radius. New Bill is the lone yellow tactile button inside the bar
/// (tap: new bill; long press: "Start a bill" sheet).
class StorelyNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabTap;
  final VoidCallback onNewBill;
  final ValueChanged<BillStartOption> onStartBill;

  /// Shows a small ink dot on New Bill while a draft or held bill waits.
  final bool hasDraft;

  const StorelyNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabTap,
    required this.onNewBill,
    required this.onStartBill,
    this.hasDraft = false,
  });

  static const height = 72.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevatedOf(context),
        border: Border(top: BorderSide(color: AppColors.separatorOf(context))),
      ),
      child: SafeArea(
        top: false,
        // Labels grow at most 20 % so all five slots always fit.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
                0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _tab(
                    context,
                    TestKeys.navHome,
                    0,
                    _NavGlyph.home,
                    l10n.navHome,
                  ),
                  _tab(
                    context,
                    TestKeys.navProducts,
                    1,
                    _NavGlyph.items,
                    l10n.navProducts,
                  ),
                  Expanded(
                    flex: 115,
                    child: _NewBillButton(
                      label: l10n.newBill,
                      semanticsLabel: l10n.navNewBillHint,
                      draftLabel: hasDraft ? l10n.navDraftWaiting : null,
                      onTap: onNewBill,
                      onLongPress: () => _showStartSheet(context),
                    ),
                  ),
                  _tab(
                    context,
                    TestKeys.navParties,
                    2,
                    _NavGlyph.parties,
                    l10n.navParties,
                  ),
                  _tab(
                    context,
                    TestKeys.navStore,
                    3,
                    _NavGlyph.more,
                    l10n.more,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    String key,
    int index,
    _NavGlyph glyph,
    String label,
  ) {
    return Expanded(
      flex: 100,
      child: _NavTab(
        testKey: key,
        glyph: glyph,
        label: label,
        isActive: currentIndex == index,
        onTap: () => onTabTap(index),
      ),
    );
  }

  Future<void> _showStartSheet(BuildContext context) async {
    HapticFeedback.lightImpact();
    final option = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      // Grows with large text instead of being capped at 9/16 of the screen.
      isScrollControlled: true,
      builder: (sheetContext) => _StartBillSheet(),
    );
    if (option is BillStartOption) onStartBill(option);
    if (option == _speakABill && context.mounted) {
      await showPremiumPromo(context, promo: PremiumPromoContext.ai);
    }
  }
}

class _NavTab extends StatelessWidget {
  final String testKey;
  final _NavGlyph glyph;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavTab({
    required this.testKey,
    required this.glyph,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? AppColors.labelOf(context)
        : AppColors.tertiaryLabelOf(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);

    // Elevated dark surface (#1B1E24) sits closer to fillDark (#22252C), so
    // step up to separatorDark (#2A2E36) in dark mode to match light contrast.
    final squircleColor = AppColors.isDark(context)
        ? AppColors.separatorOf(context)
        : AppColors.fillOf(context);

    return TestKeys.tag(
      testKey,
      Semantics(
        selected: isActive,
        child: InkResponse(
          onTap: onTap,
          containedInkWell: true,
          highlightShape: BoxShape.rectangle,
          borderRadius: AppRadius.lgRadius,
          child: SizedBox(
            height: 64,
            child: Column(
              children: [
                SizedBox(
                  width: 50,
                  height: 40,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: isActive ? 1 : 0),
                        duration: duration,
                        curve: Easing.emphasizedDecelerate,
                        builder: (context, t, _) {
                          final scale = 0.76 + 0.24 * t;
                          return Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.diagonal3Values(scale, scale, 1),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: squircleColor.withValues(
                                  alpha: t.clamp(0, 1).toDouble(),
                                ),
                                borderRadius: AppRadius.lgRadius,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          );
                        },
                      ),
                      CustomPaint(
                        size: const Size.square(24),
                        painter: _NavGlyphPainter(
                          glyph,
                          color: color,
                          active: isActive,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                _NavLabel(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      button: true,
    );
  }
}

/// One line that shrinks to fit rather than clip or overflow.
class _NavLabel extends StatelessWidget {
  final String text;
  final TextStyle style;

  const _NavLabel(this.text, {required this.style});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, maxLines: 1, softWrap: false, style: style),
        ),
      ),
    );
  }
}

class _NewBillButton extends StatefulWidget {
  final String label;
  final String semanticsLabel;
  final String? draftLabel;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _NewBillButton({
    required this.label,
    required this.semanticsLabel,
    required this.draftLabel,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  State<_NewBillButton> createState() => _NewBillButtonState();
}

class _NewBillButtonState extends State<_NewBillButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.onBrandGold;
    final draft = widget.draftLabel;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);

    return TestKeys.tag(
      TestKeys.navScan,
      Semantics(
        onLongPressHint: context.l10n.navStartABill,
        value: draft,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onLongPressEnd: (_) => _setPressed(false),
          child: ExcludeSemantics(
            child: SizedBox(
              height: 64,
              child: Column(
                children: [
                  AnimatedScale(
                    scale: _pressed ? 0.92 : 1,
                    duration: duration,
                    curve: Easing.emphasizedDecelerate,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 64,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.brandGold,
                            borderRadius: AppRadius.lgRadius,
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.brandGoldDeep,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: CustomPaint(
                            size: const Size.square(24),
                            painter: _ReceiptPlusPainter(ink),
                          ),
                        ),
                        if (draft != null)
                          Positioned(
                            top: -4,
                            right: -4,
                            child: Container(
                              width: 11,
                              height: 11,
                              decoration: BoxDecoration(
                                color: ink,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.surfaceElevatedOf(context),
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // 6 dp from the 40 dp button leaves 4 dp clear below the
                  // 2 dp bottom lip and keeps all five labels level.
                  const SizedBox(height: 6),
                  _NavLabel(
                    widget.label,
                    style: TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondaryLabelOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      label: widget.semanticsLabel,
      button: true,
    );
  }
}

/// 24 dp line icon: a receipt with a plus (1.75 stroke, round caps).
class _ReceiptPlusPainter extends CustomPainter {
  final Color color;

  const _ReceiptPlusPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final receipt = Path()
      ..moveTo(6, 2.5)
      ..lineTo(18, 2.5)
      ..lineTo(18, 21)
      ..lineTo(15, 19)
      ..lineTo(12, 21)
      ..lineTo(9, 19)
      ..lineTo(6, 21)
      ..close();
    canvas.drawPath(receipt, paint);
    canvas.drawLine(const Offset(12, 7.5), const Offset(12, 13.5), paint);
    canvas.drawLine(const Offset(9, 10.5), const Offset(15, 10.5), paint);
  }

  @override
  bool shouldRepaint(_ReceiptPlusPainter oldDelegate) =>
      oldDelegate.color != color;
}

enum _NavGlyph { home, items, parties, more }

/// 24 dp tab icons from the design prototype's paths, in the same line style
/// as the New Bill receipt (1.75 stroke, round caps). The active tab gets a
/// 2 dp stroke and a 14 % fill of the same ink.
class _NavGlyphPainter extends CustomPainter {
  final _NavGlyph glyph;
  final Color color;
  final bool active;

  const _NavGlyphPainter(
    this.glyph, {
    required this.color,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 2 : 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    const corner = Radius.circular(1);

    void draw(Path shape, {Path? lines}) {
      if (active) canvas.drawPath(shape, fill);
      canvas.drawPath(shape, stroke);
      if (lines != null) canvas.drawPath(lines, stroke);
    }

    switch (glyph) {
      case _NavGlyph.home:
        draw(
          Path()
            ..moveTo(3, 10.5)
            ..lineTo(12, 3)
            ..lineTo(21, 10.5)
            ..lineTo(21, 20)
            ..arcToPoint(const Offset(20, 21), radius: corner)
            ..lineTo(15, 21)
            ..lineTo(15, 15)
            ..lineTo(9, 15)
            ..lineTo(9, 21)
            ..lineTo(4, 21)
            ..arcToPoint(const Offset(3, 20), radius: corner)
            ..close(),
        );
      case _NavGlyph.items:
        draw(
          Path()
            ..moveTo(3, 7.5)
            ..lineTo(12, 3)
            ..lineTo(21, 7.5)
            ..lineTo(21, 16.5)
            ..lineTo(12, 21)
            ..lineTo(3, 16.5)
            ..close(),
          lines: Path()
            ..moveTo(3, 7.5)
            ..lineTo(12, 12)
            ..lineTo(21, 7.5)
            ..moveTo(12, 12)
            ..lineTo(12, 21),
        );
      case _NavGlyph.parties:
        draw(
          Path()
            ..addOval(Rect.fromCircle(center: const Offset(9, 7), radius: 4))
            ..moveTo(2, 21)
            ..lineTo(2, 20)
            ..arcToPoint(const Offset(14, 20), radius: const Radius.circular(6))
            ..lineTo(14, 21),
          lines: Path()
            ..moveTo(16, 3.5)
            ..arcToPoint(const Offset(16, 11), radius: const Radius.circular(4))
            ..moveTo(22, 21)
            ..lineTo(22, 20)
            ..arcToPoint(
              const Offset(18, 14.4),
              radius: const Radius.circular(6),
              clockwise: false,
            ),
        );
      case _NavGlyph.more:
        final squares = Path();
        for (final o in const [
          Offset(4, 4),
          Offset(14, 4),
          Offset(4, 14),
          Offset(14, 14),
        ]) {
          squares.addRRect(
            RRect.fromRectAndRadius(o & const Size(6, 6), corner),
          );
        }
        draw(squares);
    }
  }

  @override
  bool shouldRepaint(_NavGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.active != active;
}

class _StartBillSheet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final large = AppText.isLarge(context);
    Widget tile(IconData icon) => Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.iconSurfaceOf(context),
        borderRadius: AppRadius.mdRadius,
      ),
      child: Icon(icon, size: 22, color: AppColors.labelOf(context)),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.navStartABill,
                  style: AppText.title3.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
              ),
            ),
            CompactListRow(
              key: const ValueKey('start-bill-scan'),
              leading: tile(Icons.barcode_reader),
              title: l10n.scanBarcode,
              onTap: () => Navigator.pop(context, BillStartOption.scanBarcode),
            ),
            CompactListRow(
              key: const ValueKey('start-bill-search'),
              leading: tile(Icons.search_rounded),
              title: l10n.searchItemsBtn,
              onTap: () => Navigator.pop(context, BillStartOption.searchItems),
            ),
            CompactListRow(
              key: const ValueKey('start-bill-voice'),
              leading: const StorelyAiMark(size: 40),
              title: l10n.navSpeakABill,
              onTap: () => Navigator.pop(
                context,
                storelyAiEnabled ? BillStartOption.voice : _speakABill,
              ),
              // Very large text: the tag moves under the title so it fits.
              subtitle: large && !storelyAiEnabled ? l10n.navComingSoon : null,
              trailing: large || storelyAiEnabled
                  ? null
                  : StatusPill(
                      label: l10n.navComingSoon,
                      variant: PillVariant.info,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
