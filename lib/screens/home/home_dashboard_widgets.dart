part of '../home_screen.dart';

/// Home's yellow summary card: the range switch, sales for the period, bill
/// count, change against the previous period and small sales bars; then a
/// white panel with money received, the Cash / UPI / Card split and what is
/// not yet paid. Yellow in both themes, with ink text.
class _SalesHero extends StatelessWidget {
  /// The selected range (moves at once when tapped).
  final HomeDashboardPeriod period;

  /// The range [financials] belong to. While a new range loads the card keeps
  /// showing the last numbers, so it never collapses or flashes.
  final HomeDashboardPeriod? dataPeriod;
  final HomeFinancials? financials;
  final ValueChanged<HomeDashboardPeriod> onPeriod;
  final VoidCallback onBills;
  final VoidCallback onUnpaid;

  const _SalesHero({
    required this.period,
    required this.dataPeriod,
    required this.financials,
    required this.onPeriod,
    required this.onBills,
    required this.onUnpaid,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final values = financials;
    final shownPeriod = dataPeriod ?? period;
    final title = Text(
      l10n.homeSales,
      style: AppText.label.copyWith(fontSize: 13, color: AppColors.onHero),
    );
    final range = _HeroRangeSwitch(selected: period, onSelected: onPeriod);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.heroStart,
        borderRadius: AppRadius.heroRadius,
      ),
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: AppText.isLarge(context)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: AppSpacing.sm),
                      title,
                      _HeroRangeSwitch(
                        selected: period,
                        onSelected: onPeriod,
                        expand: true,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: AppSpacing.sm),
                      range,
                    ],
                  ),
          ),
          if (values == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 18),
              child: LinearProgressIndicator(
                color: AppColors.onHero,
                backgroundColor: AppColors.onHero.withValues(alpha: 0.12),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: _HeroTop(
                period: shownPeriod,
                values: values,
                onBills: onBills,
              ),
            ),
            const SizedBox(height: 12),
            _HeroPanel(values: values, onUnpaid: onUnpaid),
          ],
        ],
      ),
    );
  }
}

/// Today / 7 days / Month: ink pill on a faint ink track, inside the card.
/// Each option keeps a 48 dp tall touch area around its 30 dp pill.
class _HeroRangeSwitch extends StatelessWidget {
  final HomeDashboardPeriod selected;
  final ValueChanged<HomeDashboardPeriod> onSelected;

  /// Fill the width with equal options (large text) instead of hugging them.
  final bool expand;

  const _HeroRangeSwitch({
    required this.selected,
    required this.onSelected,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    final options = <(HomeDashboardPeriod, String)>[
      (HomeDashboardPeriod.today, l10n.today),
      (HomeDashboardPeriod.week, l10n.homeWeek),
      (HomeDashboardPeriod.month, l10n.homeMonth),
    ];
    return Stack(
      children: [
        Positioned.fill(
          top: 6,
          bottom: 6,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.onHero.withValues(alpha: 0.08),
              borderRadius: AppRadius.mdRadius,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            children: [
              for (final (value, label) in options)
                _expandIf(
                  Semantics(
                    button: true,
                    selected: selected == value,
                    child: GestureDetector(
                      onTap: () => onSelected(value),
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        height: AppSpacing.minTouch,
                        child: Center(
                          child: AnimatedContainer(
                            duration: duration,
                            // No alignment: the pill hugs its label instead
                            // of filling the 48 dp touch area.
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: selected == value
                                  ? AppColors.onHero
                                  : Colors.transparent,
                              borderRadius: AppRadius.smRadius,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                maxLines: 1,
                                style: AppText.label.copyWith(
                                  color: selected == value
                                      ? AppColors.brandGold
                                      : AppColors.onHero.withValues(alpha: 0.7),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _expandIf(Widget child) => expand ? Expanded(child: child) : child;
}

class _HeroTop extends StatelessWidget {
  final HomeDashboardPeriod period;
  final HomeFinancials values;
  final VoidCallback onBills;

  const _HeroTop({
    required this.period,
    required this.values,
    required this.onBills,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const ink = AppColors.onHero;
    final previous = values.previousBooked;
    final percent = previous > 0.005
        ? ((values.booked - previous) / previous * 100).round()
        : null;
    final comparison = switch (period) {
      HomeDashboardPeriod.today => l10n.homeVsYesterday,
      HomeDashboardPeriod.week => l10n.homeVsPrevious7Days,
      HomeDashboardPeriod.month => l10n.homeVsLastMonth,
    };
    final bars = _heroBars(period, values, DateTime.now());

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Counts up from zero when the range changes (as in the design);
        // a refresh within the same range moves from the old total.
        TweenAnimationBuilder<double>(
          key: ValueKey(('hero-amount', period)),
          tween: Tween(begin: 0, end: values.booked),
          duration: _heroMotion(context, 550),
          curve: Curves.easeOutCubic,
          builder: (context, amount, _) => Text(
            rupees(amount.roundToDouble(), decimals: 0),
            semanticsLabel: rupees(values.booked, decimals: 0),
            style: AppText.display.copyWith(
              fontSize: 34,
              height: 40 / 34,
              letterSpacing: -0.6,
              color: ink,
              fontFeatures: AppText.tabular,
            ),
          ),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            InkWell(
              key: const ValueKey('home-bills'),
              onTap: onBills,
              borderRadius: AppRadius.smRadius,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouch,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        l10n.homeBillCount(values.billCount),
                        style: AppText.callout.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ink,
                    ),
                  ],
                ),
              ),
            ),
            if (percent != null)
              Semantics(
                label:
                    '${percent >= 0 ? l10n.homeChangeUp(percent.abs()) : l10n.homeChangeDown(percent.abs())} $comparison',
                child: ExcludeSemantics(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ink.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              percent >= 0
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              size: 14,
                              color: ink,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${percent.abs()}%',
                              style: AppText.label.copyWith(
                                color: ink,
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppText.tabular,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        comparison,
                        style: AppText.footnote.copyWith(
                          color: AppColors.onHeroMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
    Widget chart(double height) => _HeroBars(
      key: ValueKey(('hero-bars', period)),
      values: bars.values,
      now: bars.now,
      height: height,
    );

    // Compact hero: the bars sit beside the amount (40 %, at most 150 dp,
    // 52 dp tall, level with the bottom of the text). At large text they
    // drop under it, full width and 36 dp tall.
    if (AppText.isLarge(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [text, const SizedBox(height: 4), chart(36)],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: text),
          const SizedBox(width: 12),
          Padding(
            // Level with the text, not the 48 dp touch area under it.
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(
              width: math.min(constraints.maxWidth * 0.4, 150),
              child: chart(52),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sales bars for the period: hours of today (8 am to 8 pm, wider when
/// there were sales outside that), the last 7 days, or the month's days so
/// far. [now] is the bar for the current hour or day.
({List<double> values, int now}) _heroBars(
  HomeDashboardPeriod period,
  HomeFinancials values,
  DateTime now,
) {
  String key(DateTime d) => d.toIso8601String().substring(0, 10);
  final today = DateTime(now.year, now.month, now.day);
  switch (period) {
    case HomeDashboardPeriod.today:
      final hours = values.salesByHour;
      var first = 8;
      var last = 20;
      for (var h = 0; h < 24; h++) {
        if (hours[h] <= 0.005) continue;
        if (h < first) first = h;
        if (h > last) last = h;
      }
      if (now.hour < first) first = now.hour;
      if (now.hour > last) last = now.hour;
      return (values: hours.sublist(first, last + 1), now: now.hour - first);
    case HomeDashboardPeriod.week:
      return (
        values: [
          for (var i = 6; i >= 0; i--)
            values.salesByDay[key(
                  DateTime(today.year, today.month, today.day - i),
                )] ??
                0,
        ],
        now: 6,
      );
    case HomeDashboardPeriod.month:
      return (
        values: [
          for (var d = 1; d <= today.day; d++)
            values.salesByDay[key(DateTime(today.year, today.month, d))] ?? 0,
        ],
        now: today.day - 1,
      );
  }
}

/// Animation length, or none when the phone asks for reduced motion.
Duration _heroMotion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// The design's standard easing, cubic-bezier(.2, 0, 0, 1).
const _heroEase = Cubic(0.2, 0, 0, 1);

/// Sales bars. Keyed by range: on a new range each bar grows up from the
/// bottom (0.5 s, 25 ms after the bar before it), as in the design.
class _HeroBars extends StatelessWidget {
  final List<double> values;
  final int now;
  final double height;

  const _HeroBars({
    super.key,
    required this.values,
    required this.now,
    this.height = 44,
  });

  static const _grow = 500;
  static const _stagger = 25;

  @override
  Widget build(BuildContext context) {
    final top = values.fold<double>(0, (a, b) => b > a ? b : a);
    final total = _grow + _stagger * (values.length - 1);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: _heroMotion(context, total),
        builder: (context, t, _) => SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < values.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: FractionallySizedBox(
                    heightFactor:
                        (top <= 0 ? 0.07 : (values[i] / top).clamp(0.07, 1.0)) *
                        _heroEase.transform(
                          ((t * total - i * _stagger) / _grow).clamp(0.0, 1.0),
                        ),
                    alignment: Alignment.bottomCenter,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: i == now
                            ? AppColors.onHero
                            : AppColors.onHero.withValues(alpha: 0.16),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
                          bottom: Radius.circular(1),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// White panel inside the yellow card.
class _HeroPanel extends StatelessWidget {
  final HomeFinancials values;
  final VoidCallback onUnpaid;

  const _HeroPanel({required this.values, required this.onUnpaid});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = AppText.label.copyWith(
      fontSize: 13,
      color: AppColors.secondaryLabelOf(context),
    );
    final parts = <(String, double, Color)>[
      (l10n.cash, values.cash, AppColors.labelOf(context)),
      (l10n.paymentUpi, values.upi, AppColors.yellow500),
      (l10n.cardPayment, values.card, AppColors.ink300Of(context)),
      if (values.other.abs() > 0.005)
        (l10n.homeOtherPayments, values.other, AppColors.ink500),
    ];
    final received = parts.fold<double>(0, (a, p) => a + p.$2);
    // Only the methods that took money get a piece of the colour bar.
    final shown = [
      for (final p in parts)
        if (p.$2 > 0.005) p,
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: AppRadius.heroInsetRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Text(l10n.homeMoneyReceived, style: label),
              Text(
                rupees(values.collected, decimals: 0),
                style: AppText.title3.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.successOf(context),
                  fontFeatures: AppText.tabular,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 10,
                child: received <= 0.005
                    ? ColoredBox(color: AppColors.fillOf(context))
                    : Row(
                        // Stretch so each coloured piece gets the 10 dp height.
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (i, part) in shown.indexed) ...[
                            if (i > 0) const SizedBox(width: 2),
                            Expanded(
                              flex: (part.$2 / received * 1000).round().clamp(
                                1,
                                1000,
                              ),
                              child: ColoredBox(color: part.$3),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              for (final (name, amount, color) in parts)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$name ${rupees(amount, decimals: 0)}',
                      style: AppText.footnote.copyWith(
                        fontWeight: FontWeight.w500,
                        color: AppColors.secondaryLabelOf(context),
                        fontFeatures: AppText.tabular,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (values.grossProfit case final profit?) ...[
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text(l10n.homeGrossProfit, style: label),
                Text(
                  rupees(profit, decimals: 0),
                  style: AppText.headline.copyWith(
                    color: AppColors.labelOf(context),
                    fontFeatures: AppText.tabular,
                  ),
                ),
              ],
            ),
          ],
          if (values.unpaid > 0.005) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: AppColors.separatorOf(context)),
            InkWell(
              key: const ValueKey('home-not-yet-paid'),
              onTap: onUnpaid,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouch,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: '${l10n.homeNotYetPaid}  ',
                          children: [
                            TextSpan(
                              text: rupees(values.unpaid, decimals: 0),
                              style: TextStyle(
                                color: AppColors.dangerOf(context),
                                fontFeatures: AppText.tabular,
                              ),
                            ),
                          ],
                        ),
                        style: AppText.label.copyWith(
                          fontSize: 13,
                          color: AppColors.labelOf(context),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.tertiaryLabelOf(context),
                    ),
                  ],
                ),
              ),
            ),
          ] else
            const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

/// Latest bills on Home: the five newest (cancelled ones left out), customer
/// first, then number, time and how it was paid; amount and status on the
/// right. Tap opens the bill's quick sheet.
class _LatestBillsSection extends StatelessWidget {
  final List<Bill> bills;
  final ValueChanged<Bill> onTap;

  const _LatestBillsSection({required this.bills, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (bills.isEmpty) {
      return _EmptyState(
        icon: Icons.receipt_long_outlined,
        message: context.l10n.homeNoBillsYet,
      );
    }
    return CompactListCard(
      rows: [
        for (final bill in bills)
          CompactListRow(
            key: ValueKey('home-latest-bill-${bill.uuid}'),
            onTap: () => onTap(bill),
            leading: _BillAvatar(bill: bill),
            title: _isWalkInName(bill.customerName)
                ? context.l10n.homeWalkInCustomer
                : bill.customerName.trim(),
            subtitle: _billMeta(context, bill),
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rupees(bill.totalAmount, decimals: 0),
                  style: AppText.headline.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelOf(context),
                    fontFeatures: AppText.tabular,
                  ),
                ),
                const SizedBox(height: 3),
                _billStatusPill(context, bill),
              ],
            ),
          ),
      ],
    );
  }
}

bool _isWalkInName(String name) => switch (name.trim().toLowerCase()) {
  '' || 'walk-in' || 'walk-in customer' => true,
  _ => false,
};

/// "#0249 · 10:42 AM · UPI" (time for today, date for older bills; the
/// method only once money came in).
String _billMeta(BuildContext context, Bill bill) {
  final now = DateTime.now();
  final at = bill.createdAt;
  final when = at.year == now.year && at.month == now.month && at.day == now.day
      ? MaterialLocalizations.of(
          context,
        ).formatTimeOfDay(TimeOfDay.fromDateTime(at))
      : DateFormat('d MMM', context.dateLocale).format(at);
  final l10n = context.l10n;
  final method = bill.paidAmount.abs() > 0.005
      ? switch (bill.paymentMethod) {
          'cash' => l10n.cash,
          'upi' => l10n.paymentUpi,
          'card' => l10n.cardPayment,
          _ => null,
        }
      : null;
  // Short number like the design's "#0249": the last part of INV/2627/0249.
  final number = '#${_cleanBillNumber(bill).split('/').last}';
  return [number, when, ?method].join(' · ');
}

Widget _billStatusPill(BuildContext context, Bill bill) {
  final l10n = context.l10n;
  if (bill.isCreditNote) {
    return StatusPill(label: l10n.creditNote, variant: PillVariant.warning);
  }
  return switch (bill.paymentStatus) {
    Bill.statusPaid => StatusPill(label: l10n.paid, variant: PillVariant.paid),
    Bill.statusPartial => StatusPill(
      label: l10n.partial,
      variant: PillVariant.warning,
    ),
    _ => StatusPill(label: l10n.unpaid, variant: PillVariant.unpaid),
  };
}

/// Round 40 dp avatar: the customer's initials on a warm tint, or a bag on
/// the soft fill for walk-in bills.
class _BillAvatar extends StatelessWidget {
  final Bill bill;

  const _BillAvatar({required this.bill});

  @override
  Widget build(BuildContext context) {
    final name = bill.customerName.trim();
    final walkIn = _isWalkInName(name);
    final initials = name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first.toUpperCase())
        .join();
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: walkIn
              ? AppColors.fillOf(context)
              : AppColors.avatarTintOf(context, name),
        ),
        child: walkIn
            ? Icon(
                Icons.shopping_bag_outlined,
                size: 20,
                color: AppColors.iconGlyphOf(context),
              )
            : Text(
                initials,
                textScaler: TextScaler.noScaling,
                style: AppText.callout.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.isDark(context)
                      ? AppColors.labelOf(context)
                      : AppColors.ink900,
                ),
              ),
      ),
    );
  }
}

typedef _QuickAction = ({
  String id,
  AppPictures picture,
  String label,
  VoidCallback onTap,
});

/// Quick actions: a grid, three per row (two at large text), and Add item as
/// a full-width row. Staff have no Purchases, so Add item joins their grid.
class _QuickActionsSection extends StatelessWidget {
  final VoidCallback onInvoices;
  final VoidCallback? onAddProduct;

  /// Null for staff, who do not see purchase costs.
  final VoidCallback? onPurchase;

  /// Null when the person's jobs leave them out.
  final VoidCallback? onExpenses;
  final VoidCallback? onDayBook;
  final VoidCallback? onReports;
  final VoidCallback onQrSheet;

  const _QuickActionsSection({
    required this.onInvoices,
    required this.onAddProduct,
    required this.onPurchase,
    required this.onExpenses,
    required this.onDayBook,
    required this.onReports,
    required this.onQrSheet,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final add = onAddProduct;
    final purchase = onPurchase;
    final actions = <_QuickAction>[
      (
        id: 'btn_quick_invoices',
        picture: AppPictures.bills,
        label: l10n.homeQaRecordPayment,
        onTap: onInvoices,
      ),
      if (purchase != null)
        (
          id: 'btn_quick_purchase',
          picture: AppPictures.purchases,
          label: l10n.storePurchases,
          onTap: purchase,
        )
      else if (add != null)
        (
          id: TestKeys.homeAddProductBtn,
          picture: AppPictures.addItem,
          label: l10n.homeQaAddItem,
          onTap: add,
        ),
      if (onExpenses case final open?)
        (
          id: 'btn_quick_expenses',
          picture: AppPictures.expenses,
          label: l10n.expenses,
          onTap: open,
        ),
      if (onDayBook case final open?)
        (
          id: 'btn_quick_day_book',
          picture: AppPictures.dayBook,
          label: l10n.homeQaDayBook,
          onTap: open,
        ),
      if (onReports case final open?)
        (
          id: 'btn_quick_reports',
          picture: AppPictures.reports,
          label: l10n.reports,
          onTap: open,
        ),
      (
        id: 'btn_quick_labels',
        picture: AppPictures.labels,
        label: l10n.homeQaBarcodeLabels,
        onTap: onQrSheet,
      ),
    ];
    final addRow = add != null && purchase != null
        ? _AddItemRow(onTap: add)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _QuickActionGrid(actions: actions),
        if (addRow != null) ...[const SizedBox(height: AppSpacing.md), addRow],
      ],
    );
  }
}

class _QuickActionGrid extends StatelessWidget {
  final List<_QuickAction> actions;

  const _QuickActionGrid({required this.actions});

  @override
  Widget build(BuildContext context) {
    final perRow = AppText.isLarge(context) ? 2 : 3;
    return Column(
      children: [
        for (var i = 0; i < actions.length; i += perRow) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + perRow; j++) ...[
                  if (j > i) const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: j < actions.length
                        ? _QuickActionTile(action: actions[j])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A button: 3D picture over its label on a plain tile, without a border.
class _QuickActionTile extends StatelessWidget {
  final _QuickAction action;

  const _QuickActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    return TestKeys.tag(
      action.id,
      Material(
        color: AppColors.surfaceOf(context),
        borderRadius: AppRadius.heroInsetRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: action.onTap,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: 10,
              ),
              child: Column(
                children: [
                  AppPicture(action.picture, size: 44),
                  const SizedBox(height: 6),
                  Text(
                    action.label,
                    style: AppText.label.copyWith(
                      height: 1.25,
                      color: AppColors.labelOf(context),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      label: action.label,
      button: true,
    );
  }
}

/// Add item as a full-width yellow row.
class _AddItemRow extends StatelessWidget {
  final VoidCallback onTap;

  const _AddItemRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TestKeys.tag(
      TestKeys.homeAddProductBtn,
      Material(
        color: AppColors.accentSoftOf(context),
        borderRadius: AppRadius.heroInsetRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const AppPicture(AppPictures.addItem, size: 44),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.homeQaAddItem,
                          style: AppText.headline.copyWith(
                            color: AppColors.labelOf(context),
                          ),
                        ),
                        Text(
                          l10n.homeQaAddItemHint,
                          style: AppText.footnote.copyWith(
                            color: AppColors.secondaryLabelOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.yellow500,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 24,
                      color: AppColors.ink900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      label: l10n.homeQaAddItem,
      button: true,
    );
  }
}
