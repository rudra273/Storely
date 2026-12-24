part of 'analytics_screen.dart';

typedef _Overview = ({
  double sales,
  double received,
  double toCollect,
  List<double> week,
});

/// Top of Reports: sales in the chosen period, money received, money still to
/// collect and the last seven days.
class _SalesOverview extends StatefulWidget {
  final String? from, to;

  const _SalesOverview({super.key, required this.from, required this.to});

  @override
  State<_SalesOverview> createState() => _SalesOverviewState();
}

class _SalesOverviewState extends State<_SalesOverview> {
  late Future<_Overview> _future = _load();

  Future<_Overview> _load() async {
    final db = DatabaseHelper.instance;
    final (sales, received, unpaid, days) = await (
      db.kpiTotalRevenue(from: widget.from, to: widget.to),
      db.kpiCollected(from: widget.from, to: widget.to),
      db.kpiUnpaidBillsValue(),
      db.kpiDailyRevenueTrend(from: _AnalyticsScreenState._dayOffset(6)),
    ).wait;
    final byDay = {
      for (final row in days)
        row['day'] as String: (row['revenue'] as num).toDouble(),
    };
    return (
      sales: sales,
      received: received,
      toCollect: unpaid['total'] as double,
      week: [
        for (var i = 6; i >= 0; i--)
          byDay[_AnalyticsScreenState._dayOffset(i)] ?? 0,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder<_Overview>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppErrorState(
            error: snapshot.error,
            onRetry: () => setState(() => _future = _load()),
          );
        }
        final data = snapshot.data;
        String money(double? value) => value == null ? '–' : rupees(value);
        const ink = AppColors.ink900;
        Widget part(String label, double? value, String key) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.footnote.copyWith(color: ink)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  money(value),
                  key: ValueKey(key),
                  style: AppText.headline.copyWith(
                    color: ink,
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
                  color: ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  money(data?.sales),
                  key: const ValueKey('reports-sales'),
                  style: AppText.display.copyWith(
                    color: ink,
                    fontFeatures: AppText.tabular,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  part(
                    l10n.reportsReceived,
                    data?.received,
                    'reports-received',
                  ),
                  const SizedBox(width: AppSpacing.md),
                  part(l10n.reportsToCollect, data?.toCollect, 'reports-due'),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _WeekBars(values: data?.week ?? List.filled(7, 0)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.reportsLastWeek,
                style: AppText.footnote.copyWith(color: ink),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Seven bars, oldest first; today is dark.
class _WeekBars extends StatelessWidget {
  static const _height = 56.0;

  final List<double> values;

  const _WeekBars({required this.values});

  @override
  Widget build(BuildContext context) {
    final top = values.fold(0.0, (a, b) => b > a ? b : a);
    return SizedBox(
      height: _height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, value) in values.indexed) ...[
            if (i > 0) const SizedBox(width: 7),
            Expanded(
              child: Container(
                height: top <= 0 || value <= 0
                    ? 4
                    : (value / top * _height).clamp(4.0, _height),
                decoration: BoxDecoration(
                  color: i == values.length - 1
                      ? AppColors.ink900
                      : AppColors.ink900.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
