typedef HomeDateRange = ({String start, String end});

enum HomeDashboardPeriod {
  today,
  week,
  month;

  /// Dates are local calendar days. End dates are exclusive.
  ({HomeDateRange current, HomeDateRange previous}) ranges(DateTime now) {
    final date = now.toLocal();
    final year = date.year;
    final month = date.month;
    final day = date.day;
    final tomorrow = DateTime(year, month, day + 1);
    final today = DateTime(year, month, day);
    final weekStart = DateTime(year, month, day - 6);
    final monthStart = DateTime(year, month);
    final previousMonthStart = DateTime(year, month - 1);
    final lastMonthDays = DateTime(year, month, 0).day;
    final previousMonthEnd = day >= lastMonthDays
        ? monthStart
        : DateTime(year, month - 1, day + 1);

    return switch (this) {
      HomeDashboardPeriod.today => (
        current: _range(today, tomorrow),
        previous: _range(DateTime(year, month, day - 1), today),
      ),
      HomeDashboardPeriod.week => (
        current: _range(weekStart, tomorrow),
        previous: _range(DateTime(year, month, day - 13), weekStart),
      ),
      HomeDashboardPeriod.month => (
        current: _range(monthStart, tomorrow),
        previous: _range(previousMonthStart, previousMonthEnd),
      ),
    };
  }
}

HomeDateRange _range(DateTime start, DateTime end) => (
  start: start.toIso8601String().substring(0, 10),
  end: end.toIso8601String().substring(0, 10),
);
