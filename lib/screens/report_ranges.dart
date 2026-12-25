part of 'reports_screens.dart';

/// The periods offered on Reports.
enum ReportRangeChoice { today, yesterday, week, month, year, custom }

/// A chosen period with the chip it came from.
class ReportRange {
  final ReportRangeChoice choice;
  final ReportPeriod period;

  ReportRange(this.choice, [DateTime? now])
    : period = _periodOf(choice, now ?? DateTime.now());

  ReportRange.custom(DateTime first, DateTime last)
    : choice = ReportRangeChoice.custom,
      period = ReportPeriod.custom(first, last);

  static ReportPeriod _periodOf(ReportRangeChoice choice, DateTime now) {
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    return switch (choice) {
      ReportRangeChoice.today ||
      ReportRangeChoice.custom => ReportPeriod.today(now),
      ReportRangeChoice.yesterday => ReportPeriod.custom(yesterday, yesterday),
      ReportRangeChoice.week => ReportPeriod.week(now),
      ReportRangeChoice.month => ReportPeriod.month(now),
      // The Indian financial year starts on 1 April.
      ReportRangeChoice.year => ReportPeriod.custom(
        DateTime(now.month < 4 ? now.year - 1 : now.year, 4),
        now,
      ),
    };
  }
}

/// "24 Dec 2026", or "1 Dec – 24 Dec 2026" for more than one day.
String _periodText(ReportPeriod period, String locale) {
  final from = DateTime.parse(period.from), to = DateTime.parse(period.to);
  final last = DateFormat('d MMM yyyy', locale).format(to);
  if (period.days <= 1) return last;
  final first = DateFormat(
    from.year == to.year ? 'd MMM' : 'd MMM yyyy',
    locale,
  ).format(from);
  return '$first – $last';
}

/// One scrolling row of periods, with the dates it covers below.
class ReportRangeChips extends StatelessWidget {
  final ReportRange range;
  final ValueChanged<ReportRange> onChanged;

  const ReportRangeChips({
    super.key,
    required this.range,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context, ReportRangeChoice choice) async {
    if (choice != ReportRangeChoice.custom) {
      onChanged(ReportRange(choice));
      return;
    }
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: DateTime.parse(range.period.from),
        end: DateTime.parse(range.period.to),
      ),
    );
    if (!context.mounted || picked == null) return;
    onChanged(ReportRange.custom(picked.start, picked.end));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String label(ReportRangeChoice choice) => switch (choice) {
      ReportRangeChoice.today => l10n.today,
      ReportRangeChoice.yesterday => l10n.yesterday,
      ReportRangeChoice.week => l10n.homeSevenDays,
      ReportRangeChoice.month => l10n.reportsThisMonth,
      ReportRangeChoice.year => l10n.reportsThisYear,
      ReportRangeChoice.custom => l10n.reportsPickDates,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          child: Row(
            children: [
              for (final choice in ReportRangeChoice.values)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    key: ValueKey('period-${choice.name}'),
                    label: Text(label(choice)),
                    selected: choice == range.choice,
                    showCheckmark: false,
                    onSelected: (_) => _pick(context, choice),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            0,
          ),
          child: Text(
            _periodText(range.period, context.dateLocale),
            key: const ValueKey('period-dates'),
            style: AppText.footnote.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
        ),
      ],
    );
  }
}
