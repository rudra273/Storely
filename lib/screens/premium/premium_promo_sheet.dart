import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/premium_prices.dart';
import '../../l10n/l10n.dart';
import '../../services/cloud_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/money.dart';
import '../premium_request_screen.dart';

/// Why the Storely Premium pop-up opened; picks the chip, headline and the
/// order of the benefits (design "Storely Premium pop-up", 18 Dec 2026).
enum PremiumPromoContext {
  general,
  ai,
  items,
  bills,
  staff,

  /// A second phone was blocked. Ready, but nothing opens it yet.
  phone,
  held,
  businesses,

  /// Sharing a Premium business card design.
  cards;

  /// The context for an upgrade from the free plan's usage: records held on
  /// the phone first, then a full item or bill limit, else general.
  static PremiumPromoContext forCloud(CloudState state) {
    final plan = state.plan;
    if (state.heldProducts > 0 || state.heldBills > 0) return held;
    if (plan == null) return general;
    final items = plan.productLimit;
    if (items != null && plan.productsUsed >= items) {
      return PremiumPromoContext.items;
    }
    final bills = plan.billLimit;
    if (bills != null && plan.billsUsed >= bills) {
      return PremiumPromoContext.bills;
    }
    return general;
  }
}

/// Opens the Storely Premium pop-up. "Get Premium" closes it and opens
/// [onGetPremium], or the Premium request page by default. Returns true when
/// the person went on to Premium.
Future<bool> showPremiumPromo(
  BuildContext context, {
  PremiumPromoContext promo = PremiumPromoContext.general,
  Future<void> Function()? onGetPremium,
}) async {
  final media = MediaQuery.of(context);
  final go = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    constraints: BoxConstraints(maxHeight: media.size.height * 0.92 + 62),
    builder: (_) => PremiumPromoSheet(promo: promo),
  );
  if (go != true || !context.mounted) return false;
  if (onGetPremium != null) {
    await onGetPremium();
  } else {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const PremiumRequestScreen()),
    );
  }
  return true;
}

/// The pop-up's content. Public for tests; open it with [showPremiumPromo].
class PremiumPromoSheet extends StatefulWidget {
  final PremiumPromoContext promo;

  const PremiumPromoSheet({super.key, required this.promo});

  @override
  State<PremiumPromoSheet> createState() => _PremiumPromoSheetState();
}

enum _Benefit { cloud, staff, phones, web, businesses }

class _PremiumPromoSheetState extends State<PremiumPromoSheet> {
  PremiumPeriod _period = PremiumPeriod.monthly;

  static const _cream = Color(0xFFFFF6D6);
  static const _warm = Color(0xFFFFE27A);

  String? _chip(AppLocalizations l10n) {
    final plan = CloudService.instance.state.value.plan;
    return switch (widget.promo) {
      PremiumPromoContext.general => null,
      // No chip for AI: Storely AI launches later (no "coming soon").
      PremiumPromoContext.ai => null,
      PremiumPromoContext.items => l10n.promoChipItems(
        plan?.productsUsed ?? 100,
        plan?.productLimit ?? 100,
      ),
      PremiumPromoContext.bills => l10n.promoChipBills(
        plan?.billsUsed ?? 500,
        plan?.billLimit ?? 500,
      ),
      PremiumPromoContext.staff => l10n.promoChipStaff,
      PremiumPromoContext.phone => l10n.promoChipPhone,
      PremiumPromoContext.held => l10n.promoChipHeld,
      PremiumPromoContext.businesses => l10n.promoBusinesses,
      PremiumPromoContext.cards => l10n.promoChipCards,
    };
  }

  (String, String) _headline(AppLocalizations l10n) {
    final plan = CloudService.instance.state.value.plan;
    return switch (widget.promo) {
      PremiumPromoContext.general ||
      PremiumPromoContext.businesses ||
      PremiumPromoContext.cards => (l10n.promoGeneral1, l10n.promoGeneral2),
      PremiumPromoContext.ai => (l10n.promoAi1, l10n.promoAi2),
      PremiumPromoContext.items => (l10n.promoItems1, l10n.promoItems2),
      PremiumPromoContext.bills => (
        l10n.promoBills1(plan?.billLimit ?? 500),
        l10n.promoBills2,
      ),
      PremiumPromoContext.staff => (l10n.promoStaff1, l10n.promoStaff2),
      PremiumPromoContext.phone => (l10n.promoPhone1, l10n.promoPhone2),
      PremiumPromoContext.held => (l10n.promoHeld1, l10n.promoHeld2),
    };
  }

  /// Five benefits, most relevant to the context first.
  List<_Benefit> get _benefits {
    const all = _Benefit.values;
    final first = switch (widget.promo) {
      PremiumPromoContext.staff => _Benefit.staff,
      PremiumPromoContext.phone => _Benefit.phones,
      PremiumPromoContext.businesses => _Benefit.businesses,
      _ => _Benefit.cloud,
    };
    return [first, ...all.where((b) => b != first)];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chip = _chip(l10n);
    final (line1, line2) = _headline(l10n);
    final headlineStyle = AppText.title1.copyWith(
      fontSize: 23,
      height: 1.15,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
    );
    // Compact: fits one 390 × 845 dp screen at 100 % text and scrolls only
    // when the text is large. × is the only close button.
    final sheet = Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        gradient: RadialGradient(
          center: Alignment(0, -0.32),
          radius: 1.2,
          colors: [_cream, _warm, AppColors.yellow500],
          stops: [0, 0.55, 1],
        ),
      ),
      child: SingleChildScrollView(
        key: const ValueKey('promo-scroll'),
        padding: EdgeInsets.fromLTRB(
          22,
          18,
          22,
          20 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          children: [
            if (chip != null) ...[
              _ContextChip(text: chip),
              const SizedBox(height: 10),
            ],
            Semantics(
              header: true,
              namesRoute: true,
              child: Column(
                children: [
                  Text(
                    line1,
                    textAlign: TextAlign.center,
                    style: headlineStyle.copyWith(color: AppColors.yellow800),
                  ),
                  Text(
                    line2,
                    textAlign: TextAlign.center,
                    style: headlineStyle.copyWith(color: AppColors.ink900),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _ArtAndCard(
              card: _PriceCard(period: _period, benefits: _benefits),
            ),
            const SizedBox(height: 12),
            _PeriodToggle(
              period: _period,
              onChanged: (period) => setState(() => _period = period),
            ),
            const SizedBox(height: 12),
            _GetPremiumButton(onPressed: () => Navigator.pop(context, true)),
          ],
        ),
      ),
    );
    return Column(
      key: const ValueKey('premium-promo'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The floating × above the sheet's top-right corner; the strip
        // around it closes the sheet like the scrim does.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.pop(context, false),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _CloseButton(onPressed: () => Navigator.pop(context)),
            ),
          ),
        ),
        Flexible(child: sheet),
      ],
    );
  }
}

class _CloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _CloseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: Colors.black38,
      child: IconButton(
        key: const ValueKey('promo-close'),
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        icon: const Icon(Icons.close_rounded, color: AppColors.ink900),
        onPressed: onPressed,
      ),
    );
  }
}

class _ContextChip extends StatelessWidget {
  final String text;

  const _ContextChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('promo-chip'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 16,
            color: AppColors.yellow800,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: AppText.footnote.copyWith(
                color: AppColors.ink900,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The art (with the seal) overlapping the top of the white card by 22 dp.
class _ArtAndCard extends StatelessWidget {
  final Widget card;

  const _ArtAndCard({required this.card});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The art is decorative: on short screens (under 820 dp, such as a
        // 360 × 780 dp phone) it shrinks so the pop-up still fits.
        final short = MediaQuery.sizeOf(context).height < 820;
        final artWidth = math.min(short ? 180.0 : 220.0, constraints.maxWidth);
        final artHeight = artWidth * 200 / 330;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: EdgeInsets.only(top: artHeight - 16),
              child: card,
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ExcludeSemantics(
                child: SizedBox(
                  width: artWidth,
                  height: artHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: const _PromoArtPainter()),
                      ),
                      Positioned(
                        right: -14,
                        bottom: 8,
                        width: artWidth * 80 / 220,
                        height: artWidth * 80 / 220,
                        child: const _Seal(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PriceCard extends StatelessWidget {
  final PremiumPeriod period;
  final List<_Benefit> benefits;

  const _PriceCard({required this.period, required this.benefits});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    final price = Column(
      key: const ValueKey('promo-price'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          rupees(PremiumPrices.rupeesFor(period), decimals: 0),
          style: AppText.largeTitle.copyWith(
            fontSize: 34,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.5,
            color: AppColors.ink900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          period == PremiumPeriod.monthly
              ? l10n.promoPerMonth
              : l10n.promoPerYear,
          style: AppText.footnote.copyWith(
            color: AppColors.ink500,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, benefit) in benefits.indexed) ...[
          if (i > 0) const SizedBox(height: 6),
          _BenefitRow(benefit: benefit),
        ],
      ],
    );
    return Container(
      key: const ValueKey('promo-card'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.yellow800.withValues(alpha: 0.22),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 20, 14, 12),
            child: large
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      price,
                      const SizedBox(height: 12),
                      const Divider(
                        height: 2,
                        thickness: 2,
                        color: AppColors.yellow300,
                      ),
                      const SizedBox(height: 12),
                      list,
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.only(end: 14),
                          alignment: AlignmentDirectional.centerStart,
                          decoration: const BoxDecoration(
                            border: BorderDirectional(
                              end: BorderSide(
                                color: AppColors.yellow300,
                                width: 2,
                              ),
                            ),
                          ),
                          child: price,
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Center(child: list)),
                      ],
                    ),
                  ),
          ),
          const _AiBand(),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final _Benefit benefit;

  const _BenefitRow({required this.benefit});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (icon, text) = switch (benefit) {
      _Benefit.cloud => (Icons.cloud_done_rounded, l10n.promoBenCloud),
      _Benefit.staff => (Icons.group_rounded, l10n.promoBenStaff),
      _Benefit.phones => (Icons.smartphone_rounded, l10n.promoBenPhones),
      _Benefit.web => (Icons.language_rounded, l10n.promoWeb),
      _Benefit.businesses => (Icons.storefront_rounded, l10n.promoBusinesses),
    };
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.ink900,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 15, color: AppColors.yellow500),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppText.subheadline.copyWith(
              fontSize: 13.5,
              color: AppColors.ink900,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

/// The ink band: Storely AI only. Like the price row above it: the
/// wordmark, a yellow divider, then the three features as plain lines. At
/// large text the wordmark goes above the lines, with no divider.
class _AiBand extends StatelessWidget {
  const _AiBand();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    final lines = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, (icon, text)) in [
          (Icons.mic_none_rounded, l10n.promoAiVoice),
          (Icons.photo_camera_outlined, l10n.promoAiPhoto),
          (Icons.lightbulb_outline_rounded, l10n.promoAiAsk),
        ].indexed) ...[
          if (i > 0) const SizedBox(height: 4),
          Row(
            children: [
              Icon(icon, size: 15, color: AppColors.yellow500),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  text,
                  style: AppText.caption1.copyWith(
                    fontSize: 12.5,
                    height: 1.2,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
    const mark = StorelyAiWordmark(size: 20, onDark: true);
    return Container(
      key: const ValueKey('promo-ai-band'),
      color: AppColors.ink900,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: large
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [mark, const SizedBox(height: 8), lines],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    alignment: AlignmentDirectional.centerStart,
                    decoration: BoxDecoration(
                      border: BorderDirectional(
                        end: BorderSide(
                          color: AppColors.yellow500.withValues(alpha: 0.5),
                          width: 2,
                        ),
                      ),
                    ),
                    child: mark,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Center(child: lines)),
                ],
              ),
            ),
    );
  }
}

class _PeriodToggle extends StatelessWidget {
  final PremiumPeriod period;
  final ValueChanged<PremiumPeriod> onChanged;

  const _PeriodToggle({required this.period, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget option(PremiumPeriod value, String label, {Widget? tag}) {
      final on = value == period;
      return Expanded(
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          checked: on,
          button: true,
          // 48 dp hit area around a 34 dp pill in the 40 dp track.
          child: GestureDetector(
            key: ValueKey('promo-period-${value.name}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: on ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: on
                        ? [
                            BoxShadow(
                              color: AppColors.yellow800.withValues(
                                alpha: 0.18,
                              ),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 2,
                      children: [
                        Text(
                          label,
                          style: AppText.subheadline.copyWith(
                            fontWeight: FontWeight.w700,
                            color: on ? AppColors.ink900 : AppColors.yellow800,
                          ),
                        ),
                        ?tag,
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

    return Semantics(
      label: l10n.promoPeriod,
      container: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Stack(
          children: [
            // The 40 dp track; grows with large text.
            Positioned.fill(
              top: 4,
              bottom: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                option(PremiumPeriod.monthly, l10n.promoMonthly),
                option(
                  PremiumPeriod.yearly,
                  l10n.promoYearly,
                  tag: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      l10n.promoSave(PremiumPrices.yearlySavingPercent),
                      style: AppText.caption1.copyWith(
                        color: AppColors.successLight,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GetPremiumButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _GetPremiumButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink900.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: FilledButton.icon(
        key: const ValueKey('promo-get-premium'),
        autofocus: true,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.ink900,
          foregroundColor: Colors.white,
          minimumSize: const Size(220, 54),
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),
          shape: const StadiumBorder(),
          textStyle: AppText.title3.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        onPressed: onPressed,
        icon: const Icon(
          Icons.workspace_premium_rounded,
          size: 22,
          color: AppColors.yellow500,
        ),
        label: Text(context.l10n.promoGet, textAlign: TextAlign.center),
      ),
    );
  }
}

/// The round ink seal, "STORELY PREMIUM · NO LIMITS ·" around "∞ CLOUD". It
/// pops in with a small turn, skipped under reduced motion.
class _Seal extends StatelessWidget {
  const _Seal();

  @override
  Widget build(BuildContext context) {
    final paint = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink900.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const CustomPaint(painter: _SealPainter()),
    );
    if (MediaQuery.disableAnimationsOf(context)) return paint;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.rotate(
        angle: (1 - t) * -0.35,
        child: Transform.scale(scale: 0.6 + 0.4 * t, child: child),
      ),
      child: paint,
    );
  }
}

class _SealPainter extends CustomPainter {
  const _SealPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120;
    canvas
      ..save()
      ..scale(s);
    const c = Offset(60, 60);
    canvas
      ..drawCircle(c, 56, Paint()..color = AppColors.ink900)
      ..drawCircle(c, 35, Paint()..color = Colors.white);

    // Ring text, letters spread evenly round the circle from the left.
    const ring = 'STORELY PREMIUM · NO LIMITS · ';
    const style = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      color: AppColors.yellow500,
    );
    final glyphs = [
      for (final ch in ring.characters)
        TextPainter(
          text: TextSpan(text: ch, style: style),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    const r = 43.0;
    final total = glyphs.fold<double>(0, (sum, g) => sum + g.width);
    final gap = (2 * math.pi * r - total) / glyphs.length;
    var along = 0.0;
    for (final g in glyphs) {
      final angle = math.pi + (along + g.width / 2) / r;
      canvas
        ..save()
        ..translate(c.dx + r * math.cos(angle), c.dy + r * math.sin(angle))
        ..rotate(angle + math.pi / 2);
      g.paint(canvas, Offset(-g.width / 2, -g.height / 2));
      canvas.restore();
      along += g.width + gap;
    }

    void centred(String text, double size, double y) {
      final p = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: AppColors.ink900,
            height: 1,
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset(60 - p.width / 2, y - p.height / 2));
    }

    centred('∞', 30, 50);
    centred('CLOUD', 9.5, 73);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SealPainter old) => false;
}

/// Flat art from the prototype (viewBox 330 × 200): a monitor on a stand, a
/// phone with a bill, a green tick and the Storely AI mark.
class _PromoArtPainter extends CustomPainter {
  const _PromoArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 330);
    final ink = Paint()..color = AppColors.ink900;
    final white = Paint()..color = Colors.white;
    Paint fill(Color color) => Paint()..color = color;
    void rrect(double x, double y, double w, double h, double r, Paint p) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          p,
        );
    final stroke = Paint()
      ..color = AppColors.ink900
      ..style = PaintingStyle.stroke;

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(160, 190), width: 280, height: 20),
      fill(AppColors.yellow800.withValues(alpha: 0.14)),
    );
    // Monitor.
    rrect(22, 30, 190, 122, 10, white);
    rrect(22, 30, 190, 122, 10, stroke..strokeWidth = 6);
    rrect(34, 42, 166, 98, 6, fill(AppColors.yellow50));
    rrect(44, 52, 70, 10, 5, ink);
    rrect(44, 70, 146, 8, 4, fill(AppColors.yellow300));
    rrect(44, 84, 120, 8, 4, fill(const Color(0xFFFFE7A3)));
    rrect(44, 98, 134, 8, 4, fill(const Color(0xFFFFE7A3)));
    rrect(140, 114, 50, 16, 8, fill(AppColors.yellow500));
    // Stand.
    canvas.drawPath(
      Path()
        ..moveTo(104, 152)
        ..lineTo(130, 152)
        ..lineTo(134, 176)
        ..lineTo(100, 176)
        ..close(),
      ink,
    );
    rrect(78, 174, 78, 9, 4.5, ink);
    // Phone with a bill.
    rrect(186, 58, 78, 134, 14, ink);
    rrect(192, 68, 66, 112, 8, white);
    rrect(200, 78, 40, 7, 3.5, ink);
    rrect(200, 93, 50, 6, 3, fill(AppColors.yellow300));
    rrect(200, 105, 44, 6, 3, fill(const Color(0xFFFFE7A3)));
    rrect(200, 117, 50, 6, 3, fill(const Color(0xFFFFE7A3)));
    rrect(200, 152, 50, 18, 9, fill(AppColors.yellow500));
    canvas.drawLine(
      const Offset(216, 161),
      const Offset(234, 161),
      Paint()
        ..color = AppColors.ink900
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    // Green tick.
    canvas
      ..drawCircle(const Offset(58, 22), 14, white)
      ..drawCircle(const Offset(58, 22), 14, stroke..strokeWidth = 3)
      ..drawPath(
        Path()
          ..moveTo(52, 22)
          ..lineTo(56, 26)
          ..lineTo(64, 18),
        Paint()
          ..color = AppColors.successLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    // Storely AI mark, outlined.
    canvas
      ..save()
      ..translate(246, 0);
    rrect(0, 0, 48, 48, 15, fill(AppColors.yellow500));
    rrect(0, 0, 48, 48, 15, stroke..strokeWidth = 3);
    canvas.scale(48 / 56);
    const StorelyAiMarkPainter(tile: false).paint(canvas, const Size(56, 56));
    canvas
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_PromoArtPainter old) => false;
}
