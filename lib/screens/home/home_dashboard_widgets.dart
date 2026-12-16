part of '../home_screen.dart';

/// Sleek inset segmented control for Home period selection (Today / 7 days / Month).
class _HomePeriodPicker extends StatelessWidget {
  final HomeDashboardPeriod selected;
  final ValueChanged<HomeDashboardPeriod> onSelected;

  const _HomePeriodPicker({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dark = AppColors.isDark(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    final options = <(HomeDashboardPeriod, String)>[
      (HomeDashboardPeriod.today, l10n.today),
      (HomeDashboardPeriod.week, l10n.homeSevenDays),
      (HomeDashboardPeriod.month, l10n.homeMonth),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.fillOf(context),
        borderRadius: AppRadius.mdRadius,
      ),
      child: Row(
        children: [
          for (final (period, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: selected == period,
                child: GestureDetector(
                  onTap: () => onSelected(period),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: duration,
                    constraints: const BoxConstraints(minHeight: 38),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected == period
                          ? AppColors.surfaceOf(context)
                          : Colors.transparent,
                      borderRadius: AppRadius.smRadius,
                      border: selected == period && dark
                          ? Border.all(color: AppColors.cardBorderDark)
                          : null,
                      boxShadow: selected == period && !dark
                          ? AppShadows.subtle
                          : null,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.subheadline.copyWith(
                        fontWeight: selected == period
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: selected == period
                            ? AppColors.labelOf(context)
                            : AppColors.secondaryLabelOf(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Text colours on the deep-slate hero card: crisp white + soft slate-white.
(Color, Color) _heroInk(BuildContext context) =>
    (Colors.white, Colors.white.withValues(alpha: 0.72));

class _SalesHero extends StatelessWidget {
  final HomeDashboardPeriod period;
  final HomeFinancials? financials;
  final VoidCallback onBills;

  const _SalesHero({
    required this.period,
    required this.financials,
    required this.onBills,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dark = AppColors.isDark(context);
    final (foreground, muted) = _heroInk(context);
    final values = financials;
    return AppCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: AppColors.heroGradientOf(context),
      ),
      showBorder: dark,
      borderColor: const Color(0xFF2D3646),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.booked,
                  style: AppText.subheadline.copyWith(
                    color: muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Material(
                color: Colors.white.withValues(alpha: 0.10),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.pillRadius,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                ),
                child: InkWell(
                  key: const ValueKey('home-bills'),
                  onTap: onBills,
                  borderRadius: AppRadius.pillRadius,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.receipt_long_outlined,
                          size: 14,
                          color: AppColors.brandGold,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l10n.homeAllBills,
                          style: AppText.footnote.copyWith(
                            color: foreground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 15,
                          color: muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (values == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: LinearProgressIndicator(
                color: AppColors.brandGold,
                backgroundColor: foreground.withValues(alpha: 0.15),
              ),
            )
          else ...[
            Text(
              rupees(values.booked),
              style: AppText.display.copyWith(
                color: foreground,
                fontFeatures: AppText.tabular,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _comparison(l10n, values),
              style: AppText.footnote.copyWith(color: muted),
            ),
            Divider(
              height: 24,
              thickness: 0.75,
              color: foreground.withValues(alpha: 0.12),
            ),
            _HeroAmount(label: l10n.collected, value: values.collected),
            const SizedBox(height: 10),
            Wrap(
              spacing: AppSpacing.xl,
              runSpacing: AppSpacing.sm,
              children: [
                _CollectionAmount(label: l10n.cash, value: values.cash),
                _CollectionAmount(label: l10n.paymentUpi, value: values.upi),
                _CollectionAmount(label: l10n.cardPayment, value: values.card),
                if (values.other.abs() > 0.005)
                  _CollectionAmount(
                    label: l10n.homeOtherPayments,
                    value: values.other,
                  ),
              ],
            ),
            if (values.grossProfit case final profit?) ...[
              Divider(
                height: 24,
                thickness: 0.75,
                color: foreground.withValues(alpha: 0.12),
              ),
              _HeroAmount(label: l10n.homeGrossProfit, value: profit),
            ],
          ],
        ],
      ),
    );
  }

  String _comparison(AppLocalizations l10n, HomeFinancials values) {
    final delta = values.booked - values.previousBooked;
    final amount = delta.abs() <= 0.005 ? rupees(0) : signedRupees(delta);
    return switch (period) {
      HomeDashboardPeriod.today => l10n.homeChangeFromYesterday(amount),
      HomeDashboardPeriod.week => l10n.homeChangeFromPreviousWeek(amount),
      HomeDashboardPeriod.month => l10n.homeChangeFromPreviousMonth(amount),
    };
  }
}

class _HeroAmount extends StatelessWidget {
  final String label;
  final double value;

  const _HeroAmount({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final (foreground, muted) = _heroInk(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppText.subheadline.copyWith(
              color: muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            rupees(value),
            textAlign: TextAlign.end,
            style: AppText.headline.copyWith(
              color: foreground,
              fontFeatures: AppText.tabular,
            ),
          ),
        ),
      ],
    );
  }
}

class _CollectionAmount extends StatelessWidget {
  final String label;
  final double value;

  const _CollectionAmount({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final (foreground, muted) = _heroInk(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.footnote.copyWith(color: muted)),
        const SizedBox(height: 2),
        Text(
          rupees(value),
          style: AppText.subheadline.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
            fontFeatures: AppText.tabular,
          ),
        ),
      ],
    );
  }
}

class _HomeStatusTiles extends StatelessWidget {
  final int runningLow;
  final double outstanding;
  final VoidCallback onNeedsAttention;
  final VoidCallback onUnpaid;

  const _HomeStatusTiles({
    required this.runningLow,
    required this.outstanding,
    required this.onNeedsAttention,
    required this.onUnpaid,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _HomeStatusTile(
              key: const ValueKey('home-outstanding'),
              label: l10n.homeCustomersOwe,
              value: rupees(outstanding),
              icon: Icons.account_balance_wallet_outlined,
              hasAlert: outstanding > 0.005,
              isDanger: true,
              onTap: onUnpaid,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _HomeStatusTile(
              key: const ValueKey('home-running-low'),
              label: l10n.homeRunningLow,
              value: '$runningLow',
              icon: Icons.inventory_2_outlined,
              hasAlert: runningLow > 0,
              isWarning: true,
              onTap: onNeedsAttention,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeStatusTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool hasAlert;
  final bool isDanger;
  final bool isWarning;
  final VoidCallback onTap;

  const _HomeStatusTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.hasAlert = false,
    this.isDanger = false,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppIconTile(
                icon: icon,
                danger: hasAlert && isDanger,
                warning: hasAlert && isWarning,
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.tertiaryLabelOf(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            style: AppText.title2.copyWith(
              color: AppColors.labelOf(context),
              fontFeatures: AppText.tabular,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppText.subheadline.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  final VoidCallback? onAddProduct;
  final VoidCallback onQrSheet;
  final VoidCallback onReports;
  final VoidCallback onExpenses;

  const _QuickActionsSection({
    required this.onAddProduct,
    required this.onQrSheet,
    required this.onReports,
    required this.onExpenses,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final actions = [
      if (onAddProduct case final add?)
        (TestKeys.homeAddProductBtn, Icons.add_rounded, l10n.addProduct, add),
      (
        'btn_quick_expenses',
        Icons.payments_outlined,
        l10n.expenses,
        onExpenses,
      ),
      ('btn_quick_reports', Icons.bar_chart_rounded, l10n.reports, onReports),
      ('btn_quick_labels', Icons.qr_code_2_rounded, l10n.labels, onQrSheet),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.quickActions),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (id, icon, label, onTap) in actions)
                Expanded(
                  child: _QuickActionTile(
                    id: id,
                    icon: icon,
                    label: label,
                    onTap: onTap,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final String id;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.id,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TestKeys.tag(
      id,
      InkWell(
        onTap: onTap,
        borderRadius: AppRadius.smRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.xs,
            horizontal: AppSpacing.xs,
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.iconSurfaceOf(context),
                  borderRadius: AppRadius.mdRadius,
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: AppColors.iconGlyphOf(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: AppText.footnote.copyWith(
                  color: AppColors.labelOf(context),
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
      button: true,
    );
  }
}
