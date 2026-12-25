part of 'analytics_screen.dart';

/// The sales card, the main KPI cards and the smaller figures. Shows dashes
/// until [data] is there.
class _Overview extends StatelessWidget {
  final ReportRange range;
  final ReportOverview? data;
  final bool showCosts;
  final bool showPurchases;
  final ValueChanged<Widget> onOpen;

  const _Overview({
    required this.range,
    required this.data,
    required this.showCosts,
    required this.showPurchases,
    required this.onOpen,
  });

  static String _money(double? value) => value == null ? '–' : rupees(value);

  static String _count(int? value) => value == null ? '–' : '$value';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = data;
    final muted = AppColors.secondaryLabelOf(context);
    final danger = AppColors.dangerOf(context);
    final profit = d?.profit;
    final toPay = d?.toPay;

    final cards = [
      if (showCosts)
        _KpiCard(
          id: 'profit',
          label: l10n.reportsProfit,
          value: _money(profit?.netProfit),
          valueColor: (profit?.netProfit ?? 0) < 0 ? danger : null,
          percent: profit == null
              ? null
              : changePercent(profit.netProfit, d!.previousProfit!.netProfit),
          range: range,
          note: (profit?.salesWithoutCost ?? 0) > 0.005
              ? l10n.reportsProfitPartial
              : l10n.reportsAfterExpenses,
          onTap: () => onOpen(ProfitLossScreen(period: range.period)),
        ),
      _KpiCard(
        id: 'money-in',
        label: l10n.homeMoneyReceived,
        value: _money(d?.current.received),
        percent: d == null
            ? null
            : changePercent(d.current.received, d.previous.received),
        range: range,
        note: [
          for (final m in (d?.current.receivedByMethod ?? const {}).entries)
            '${paymentMethodLabel(m.key)} ${rupees(m.value, decimals: 0)}',
        ].join(' · '),
      ),
      _KpiCard(
        id: 'collect',
        label: l10n.reportsCollect,
        value: _money(d?.toCollect),
        range: range,
        note: d == null
            ? ''
            : d.overdue > 0.005
            ? l10n.reportsOverdue(rupees(d.overdue, decimals: 0))
            : l10n.reportsCustomerCount(d.customersToCollect),
        noteColor: (d?.overdue ?? 0) > 0.005 ? danger : null,
        onTap: () => onOpen(const ReceivablesScreen()),
      ),
      if (showPurchases)
        _KpiCard(
          id: 'pay',
          label: l10n.reportsPay,
          value: _money(toPay?.total),
          range: range,
          note: toPay == null
              ? ''
              : l10n.reportsSupplierCount(toPay.rows.length),
          onTap: () => onOpen(const SupplierDuesScreen()),
        ),
    ];

    final rows = [
      _FigureRow(
        id: 'low-stock',
        label: l10n.reportsLowStock,
        note: (d?.outOfStockCount ?? 0) > 0
            ? l10n.reportsSoldOut(d!.outOfStockCount)
            : null,
        value: _count(d?.lowStockCount),
        onTap: () => onOpen(const ProductsScreen(initialLowStockOnly: true)),
      ),
      if (showCosts) ...[
        _FigureRow(
          id: 'stock-value',
          label: l10n.reportsStock,
          value: _money(d?.stockValue),
          onTap: () => onOpen(const StockValueScreen()),
        ),
        if (showPurchases)
          _FigureRow(
            id: 'purchases',
            label: l10n.storePurchases,
            value: _money(d?.purchases),
            onTap: () => onOpen(const PurchaseRegisterScreen()),
          ),
        if ((d?.stockAdded ?? 0) > 0.005)
          _FigureRow(
            id: 'stock-added',
            label: l10n.reportsStockAdded,
            note: l10n.reportsNoBill,
            value: _money(d?.stockAdded),
            onTap: () => onOpen(const PurchaseRegisterScreen()),
          ),
        _FigureRow(
          id: 'expenses',
          label: l10n.expenses,
          value: _money(profit?.expenses),
          onTap: () => onOpen(const ExpensesScreen()),
        ),
      ],
      if ((d?.returnCount ?? 0) > 0)
        _FigureRow(
          id: 'returns',
          label: l10n.reportsReturns,
          note: l10n.reportsReturnCount(d!.returnCount),
          value: _money(d.returns),
        ),
      _FigureRow(
        id: 'average',
        label: l10n.reportsAverageBill,
        note: d == null ? null : l10n.homeBillCount(d.current.billCount),
        value: _money(d?.current.averageBill),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SalesCard(range: range, data: d),
        const SizedBox(height: AppSpacing.md),
        if (AppText.isLarge(context))
          for (final (i, card) in cards.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            card,
          ]
        else
          for (var i = 0; i < cards.length; i += 2) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[i]),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: i + 1 < cards.length
                        ? cards[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        const SizedBox(height: AppSpacing.md),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0) const Divider(height: 1),
                row,
              ],
            ],
          ),
        ),
        if (showPurchases && (toPay?.purchasesWithoutPayment ?? 0) > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.reportsPurchasesUnrecorded(toPay!.purchasesWithoutPayment),
            style: AppText.footnote.copyWith(color: muted),
          ),
        ],
      ],
    );
  }
}

/// "Up 12% vs yesterday" in words, with an arrow so colour is not the only
/// sign.
class _Change extends StatelessWidget {
  final double percent;
  final ReportRange range;
  final Color? color;

  const _Change({required this.percent, required this.range, this.color});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rounded = percent.round();
    final ink =
        color ??
        (rounded < 0
            ? AppColors.dangerOf(context)
            : AppColors.successOf(context));
    final against = switch (range.choice) {
      ReportRangeChoice.today => l10n.homeVsYesterday,
      ReportRangeChoice.month => l10n.homeVsLastMonth,
      _ => l10n.reportsVsBefore,
    };
    final style = AppText.footnote.copyWith(color: ink);
    return Semantics(
      label:
          '${rounded < 0 ? l10n.homeChangeDown(-rounded) : l10n.homeChangeUp(rounded)} $against',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(
                rounded < 0
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                size: MediaQuery.textScalerOf(context).scale(14),
                color: ink,
              ),
            ),
            TextSpan(
              text: ' ${rounded.abs()}% ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(
              text: against,
              style: color == null
                  ? TextStyle(color: AppColors.secondaryLabelOf(context))
                  : null,
            ),
          ],
        ),
        style: style,
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String id;
  final String label;
  final String value;
  final Color? valueColor;
  final double? percent;
  final ReportRange range;
  final String note;
  final Color? noteColor;
  final VoidCallback? onTap;

  const _KpiCard({
    required this.id,
    required this.label,
    required this.value,
    required this.range,
    this.valueColor,
    this.percent,
    this.note = '',
    this.noteColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    return AppCard(
      key: ValueKey('kpi-$id'),
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.footnote.copyWith(color: muted)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              key: ValueKey('kpi-$id-value'),
              style: AppText.title2.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w700,
                fontFeatures: AppText.tabular,
              ),
            ),
          ),
          if (percent != null) _Change(percent: percent!, range: range),
          if (note.isNotEmpty)
            Text(
              note,
              style: AppText.footnote.copyWith(color: noteColor ?? muted),
            ),
        ],
      ),
    );
  }
}

class _FigureRow extends StatelessWidget {
  final String id;
  final String label;
  final String? note;
  final String value;
  final VoidCallback? onTap;

  const _FigureRow({
    required this.id,
    required this.label,
    required this.value,
    this.note,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey('figure-$id'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.body),
                    if (note != null)
                      Text(
                        note!,
                        style: AppText.footnote.copyWith(
                          color: AppColors.secondaryLabelOf(context),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    value,
                    key: ValueKey('figure-$id-value'),
                    style: AppText.subtitle.copyWith(
                      fontFeatures: AppText.tabular,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 24,
                child: onTap == null
                    ? null
                    : Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppColors.tertiaryLabelOf(context),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sales in the chosen period, how much of it is paid, and when it was sold.
class _SalesCard extends StatelessWidget {
  final ReportRange range;
  final ReportOverview? data;

  const _SalesCard({required this.range, required this.data});

  static const _ink = AppColors.ink900;

  /// A bar's own time: "6 PM", "24 Dec", "18 Dec – 24 Dec" or "Dec 2026".
  String _when(SalesBar bar, String locale) {
    final day = DateFormat('d MMM', locale);
    return switch (range.period.barUnit) {
      SalesBarUnit.hour => DateFormat('h a', locale).format(bar.start),
      SalesBarUnit.day => day.format(bar.start),
      SalesBarUnit.week =>
        '${day.format(bar.start)} – '
            '${day.format(DateTime(bar.end.year, bar.end.month, bar.end.day - 1))}',
      SalesBarUnit.month => DateFormat('MMM yyyy', locale).format(bar.start),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = data;
    final percent = d == null
        ? null
        : changePercent(d.current.sales, d.previous.sales);
    final small = AppText.footnote.copyWith(color: _ink);
    final bars = d?.bars ?? const <SalesBar>[];
    final best = bars.isEmpty
        ? null
        : bars.reduce((a, b) => b.sales > a.sales ? b : a);
    final hasSales = best != null && best.sales > 0;

    Widget part(String label, double? value, String key) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: small),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _Overview._money(value),
              key: ValueKey(key),
              style: AppText.headline.copyWith(
                color: _ink,
                fontFeatures: AppText.tabular,
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.yellow500,
        borderRadius: AppRadius.xlRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.reportsSales,
            style: AppText.callout.copyWith(
              color: _ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _Overview._money(d?.current.sales),
              key: const ValueKey('reports-sales'),
              style: AppText.display.copyWith(
                color: _ink,
                fontFeatures: AppText.tabular,
              ),
            ),
          ),
          if (percent != null)
            _Change(percent: percent, range: range, color: _ink),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              part(
                l10n.reportsReceived,
                d?.current.receivedOnSales,
                'reports-received',
              ),
              const SizedBox(width: AppSpacing.md),
              part(l10n.homeNotYetPaid, d?.current.stillToCome, 'reports-due'),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _SalesBars(bars: bars, best: hasSales ? best : null),
          const SizedBox(height: AppSpacing.xs),
          if (bars.isNotEmpty)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _when(bars.first, context.dateLocale),
                    style: small,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _when(bars.last, context.dateLocale),
                    textAlign: TextAlign.end,
                    style: small,
                  ),
                ),
              ],
            )
          else
            Text('', style: small),
          if (hasSales)
            Text(
              l10n.reportsMostSales(_when(best, context.dateLocale)),
              key: const ValueKey('reports-best'),
              style: small.copyWith(fontWeight: FontWeight.w600),
            ),
        ],
      ),
    );
  }
}

/// One bar per hour, day, week or month; the best one is dark.
class _SalesBars extends StatelessWidget {
  static const _height = 56.0;

  final List<SalesBar> bars;
  final SalesBar? best;

  const _SalesBars({required this.bars, required this.best});

  @override
  Widget build(BuildContext context) {
    final top = best?.sales ?? 0;
    final gap = bars.length > 14 ? 3.0 : 7.0;
    return ExcludeSemantics(
      child: SizedBox(
        height: _height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, bar) in bars.indexed) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(
                child: Container(
                  height: top <= 0 || bar.sales <= 0
                      ? 4
                      : (bar.sales / top * _height).clamp(4.0, _height),
                  decoration: BoxDecoration(
                    color: identical(bar, best)
                        ? AppColors.ink900
                        : AppColors.ink900.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(
                      bars.length > 14 ? 2 : 4,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
