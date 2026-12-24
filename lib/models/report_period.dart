import 'home_dashboard_period.dart';

/// How the bars of the sales card are grouped.
enum SalesBarUnit { hour, day, week, month }

/// The dates a report covers, with the dates it is compared to. Dates are
/// local calendar days; the end of a [HomeDateRange] is exclusive.
class ReportPeriod {
  final HomeDateRange current;
  final HomeDateRange previous;

  const ReportPeriod._(this.current, this.previous);

  factory ReportPeriod._home(HomeDashboardPeriod period, DateTime? now) {
    final ranges = period.ranges(now ?? DateTime.now());
    return ReportPeriod._(ranges.current, ranges.previous);
  }

  /// Today, compared to yesterday.
  factory ReportPeriod.today([DateTime? now]) =>
      ReportPeriod._home(HomeDashboardPeriod.today, now);

  /// The last 7 days including today, compared to the 7 days before.
  factory ReportPeriod.week([DateTime? now]) =>
      ReportPeriod._home(HomeDashboardPeriod.week, now);

  /// This month so far, compared to the same days of last month.
  factory ReportPeriod.month([DateTime? now]) =>
      ReportPeriod._home(HomeDashboardPeriod.month, now);

  /// [first] to [last], both included, compared to the same number of days
  /// just before.
  factory ReportPeriod.custom(DateTime first, DateTime last) {
    if (last.isBefore(first)) (first, last) = (last, first);
    final days = _daysBetween(first, last) + 1;
    final start = _day(first);
    return ReportPeriod._(
      (start: start, end: _day(last, 1)),
      (start: _day(first, -days), end: start),
    );
  }

  /// First and last day (yyyy-MM-dd, both included), as the other report
  /// queries take them.
  String get from => current.start;
  String get to => _day(DateTime.parse(current.end), -1);
  String get previousFrom => previous.start;
  String get previousTo => _day(DateTime.parse(previous.end), -1);

  int get days =>
      _daysBetween(DateTime.parse(current.start), DateTime.parse(current.end));

  /// Few enough bars to read on a phone, whatever the range.
  SalesBarUnit get barUnit => switch (days) {
    <= 1 => SalesBarUnit.hour,
    <= 31 => SalesBarUnit.day,
    <= 92 => SalesBarUnit.week,
    _ => SalesBarUnit.month,
  };
}

/// Percent change from [previous] to [current], or null when there is nothing
/// sensible to compare to (no sales before, or a loss).
double? changePercent(double current, double previous) =>
    previous <= 0.005 ? null : (current - previous) * 100 / previous;

String _day(DateTime date, [int add = 0]) => DateTime(
  date.year,
  date.month,
  date.day + add,
).toIso8601String().substring(0, 10);

int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
