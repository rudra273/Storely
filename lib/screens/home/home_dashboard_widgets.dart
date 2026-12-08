part of '../home_screen.dart';

class _HomePeriodPicker extends StatelessWidget {
  final HomeDashboardPeriod selected;
  final ValueChanged<HomeDashboardPeriod> onSelected;

  const _HomePeriodPicker({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<HomeDashboardPeriod>(
        segments: [
          ButtonSegment(
            value: HomeDashboardPeriod.today,
            label: Text(l10n.today),
          ),
          ButtonSegment(
            value: HomeDashboardPeriod.week,
            label: Text(l10n.homeSevenDays),
          ),
          ButtonSegment(
            value: HomeDashboardPeriod.month,
            label: Text(l10n.homeMonth),
          ),
        ],
        showSelectedIcon: false,
        selected: {selected},
        onSelectionChanged: (selection) => onSelected(selection.single),
      ),
    );
  }
}

/// Text colours on the hero card: ink on the gold tile (light), white on
/// the graphite tile (dark), like the app icon's Default and Dark versions.
(Color, Color) _heroInk(BuildContext context) => AppColors.isDark(context)
    ? (AppColors.labelDark, AppColors.secondaryLabelDark)
    : (AppColors.onAccent, AppColors.onAccent.withValues(alpha: 0.8));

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
    final (foreground, muted) = _heroInk(context);
    final values = financials;
    return AppCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: AppColors.heroGradientOf(context),
      ),
      showBorder: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.booked,
                  style: AppText.subtitle.copyWith(color: muted),
                ),
              ),
              TextButton.icon(
                key: const ValueKey('home-bills'),
                onPressed: onBills,
                style: TextButton.styleFrom(foregroundColor: foreground),
                icon: const Icon(
                  Icons.receipt_long_outlined,
                  size: AppSpacing.lg,
                ),
                label: Text(l10n.homeAllBills),
              ),
            ],
          ),
          if (values == null)
            LinearProgressIndicator(
              color: foreground,
              backgroundColor: foreground.withValues(alpha: 0.2),
            )
          else ...[
            Text(
              rupees(values.booked),
              style: AppText.display.copyWith(
                color: foreground,
                fontFeatures: AppText.tabular,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _comparison(l10n, values),
              style: AppText.caption.copyWith(color: muted),
            ),
            Divider(
              height: AppSpacing.xxl,
              color: foreground.withValues(alpha: 0.2),
            ),
            _HeroAmount(label: l10n.collected, value: values.collected),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.lg,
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
                height: AppSpacing.xxl,
                color: foreground.withValues(alpha: 0.2),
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
    final (foreground, _) = _heroInk(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppText.subtitle.copyWith(color: foreground),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            rupees(value),
            textAlign: TextAlign.end,
            style: AppText.subtitle.copyWith(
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
        Text(label, style: AppText.caption.copyWith(color: muted)),
        Text(
          rupees(value),
          style: AppText.caption.copyWith(
            color: foreground,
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _HomeStatusTile(
            key: const ValueKey('home-outstanding'),
            label: l10n.homeCustomersOwe,
            value: rupees(outstanding),
            icon: Icons.receipt_long_outlined,
            onTap: onUnpaid,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _HomeStatusTile(
            key: const ValueKey('home-running-low'),
            label: l10n.homeRunningLow,
            value: '$runningLow',
            icon: Icons.inventory_2_outlined,
            onTap: onNeedsAttention,
          ),
        ),
      ],
    );
  }
}

class _HomeStatusTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _HomeStatusTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppIconTile(icon: icon),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.tertiaryLabelOf(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: AppText.title2.copyWith(fontFeatures: AppText.tabular),
          ),
          const SizedBox(height: AppSpacing.xs),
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
        Icons.account_balance_wallet_outlined,
        l10n.expenses,
        onExpenses,
      ),
      ('btn_quick_reports', Icons.bar_chart_rounded, l10n.reports, onReports),
      ('btn_quick_labels', Icons.grid_view_rounded, l10n.labels, onQrSheet),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.quickActions),
        const SizedBox(height: AppSpacing.md),
        Row(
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
        borderRadius: AppRadius.mdRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.xs,
            horizontal: AppSpacing.xs,
          ),
          child: Column(
            children: [
              AppIconTile(icon: icon),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                style: AppText.caption,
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
