part of '../bills_screen.dart';

enum _BillDatePreset { today, yesterday, week, month, custom }

enum _BillFilterField { date, status, method }

typedef _BillFilters = ({
  _BillDatePreset? preset,
  DateTimeRange? custom,
  BillStatusFilter? status,
  BillMethodFilter? method,
});

extension on _BillFilters {
  int get count =>
      [preset, status, method].where((value) => value != null).length;
}

BillDateRange? _billDateRange(_BillFilters filters, DateTime now) {
  DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);
  final (start, end) = switch (filters.preset) {
    _BillDatePreset.today => (day(0), day(1)),
    _BillDatePreset.yesterday => (day(-1), day(0)),
    _BillDatePreset.week => (day(-6), day(1)),
    _BillDatePreset.month => (DateTime(now.year, now.month), day(1)),
    _BillDatePreset.custom => (
      filters.custom!.start,
      DateUtils.addDaysToDate(filters.custom!.end, 1),
    ),
    null => (null, null),
  };
  if (start == null || end == null) return null;
  return (
    start: start.toIso8601String().substring(0, 10),
    end: end.toIso8601String().substring(0, 10),
  );
}

String _billDateLabel(AppLocalizations l10n, _BillDatePreset? preset) =>
    switch (preset) {
      _BillDatePreset.today => l10n.today,
      _BillDatePreset.yesterday => l10n.yesterday,
      _BillDatePreset.week => l10n.homeSevenDays,
      _BillDatePreset.month => l10n.billThisMonth,
      _BillDatePreset.custom => l10n.billCustomDates,
      null => l10n.billAllDates,
    };

String _billStatusLabel(AppLocalizations l10n, BillStatusFilter? status) =>
    switch (status) {
      BillStatusFilter.paid => l10n.paid,
      BillStatusFilter.unpaid => l10n.unpaid,
      BillStatusFilter.partial => l10n.partial,
      BillStatusFilter.outstanding => l10n.unpaidBills,
      null => l10n.billAllStatuses,
    };

String _billMethodLabel(AppLocalizations l10n, BillMethodFilter? method) =>
    switch (method) {
      BillMethodFilter.cash => l10n.cash,
      BillMethodFilter.upi => l10n.paymentUpi,
      BillMethodFilter.card => l10n.cardPayment,
      BillMethodFilter.credit => l10n.creditPayment,
      null => l10n.billAllMethods,
    };

String _customBillDates(BuildContext context, DateTimeRange range) {
  final date = DateFormat.yMMMd(context.l10n.localeName);
  return DateUtils.isSameDay(range.start, range.end)
      ? date.format(range.start)
      : '${date.format(range.start)} – ${date.format(range.end)}';
}

class _BillFiltersSheet extends StatefulWidget {
  final _BillFilters initial;
  const _BillFiltersSheet({required this.initial});

  @override
  State<_BillFiltersSheet> createState() => _BillFiltersSheetState();
}

class _BillFiltersSheetState extends State<_BillFiltersSheet> {
  late _BillDatePreset? _preset = widget.initial.preset;
  late DateTimeRange? _custom = widget.initial.custom;
  late BillStatusFilter? _status = widget.initial.status;
  late BillMethodFilter? _method = widget.initial.method;

  Future<void> _pickDates() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: _custom,
    );
    if (!mounted || picked == null) return;
    setState(() {
      _preset = _BillDatePreset.custom;
      _custom = picked;
    });
  }

  void _selectDate(_BillDatePreset? preset) {
    if (preset == _BillDatePreset.custom) {
      _pickDates();
    } else {
      setState(() {
        _preset = preset;
        _custom = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: l10n.billFilters),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _BillFilterSection(
                      title: l10n.billDateRange,
                      chips: [
                        for (final preset in [null, ..._BillDatePreset.values])
                          ChoiceChip(
                            label: Text(
                              preset == _BillDatePreset.custom &&
                                      _custom != null
                                  ? _customBillDates(context, _custom!)
                                  : _billDateLabel(l10n, preset),
                            ),
                            selected: _preset == preset,
                            onSelected: (_) => _selectDate(preset),
                          ),
                      ],
                    ),
                    _BillFilterSection(
                      title: l10n.billPaymentStatus,
                      chips: [
                        for (final status in [
                          null,
                          BillStatusFilter.paid,
                          BillStatusFilter.unpaid,
                          BillStatusFilter.partial,
                          if (_status == BillStatusFilter.outstanding)
                            BillStatusFilter.outstanding,
                        ])
                          ChoiceChip(
                            label: Text(_billStatusLabel(l10n, status)),
                            selected: _status == status,
                            onSelected: (_) => setState(() => _status = status),
                          ),
                      ],
                    ),
                    _BillFilterSection(
                      title: l10n.paymentMethod,
                      chips: [
                        for (final method in [null, ...BillMethodFilter.values])
                          ChoiceChip(
                            label: Text(_billMethodLabel(l10n, method)),
                            selected: _method == method,
                            onSelected: (_) => setState(() => _method = method),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => setState(() {
                      _preset = null;
                      _custom = null;
                      _status = null;
                      _method = null;
                    }),
                    child: Text(l10n.clear),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton(
                    onPressed: () => Navigator.pop<_BillFilters>(context, (
                      preset: _preset,
                      custom: _custom,
                      status: _status,
                      method: _method,
                    )),
                    child: Text(l10n.ioApply),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BillFilterSection extends StatelessWidget {
  final String title;
  final List<Widget> chips;
  const _BillFilterSection({required this.title, required this.chips});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.subtitle),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: chips,
          ),
        ],
      ),
    );
  }
}

class _BillFilterChips extends StatelessWidget {
  final _BillFilters filters;
  final bool hideOutstanding;
  final ValueChanged<_BillFilterField> onRemove;
  const _BillFilterChips({
    required this.filters,
    this.hideOutstanding = false,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.sm,
        children: [
          if (filters.preset != null)
            InputChip(
              label: Text(
                filters.custom == null
                    ? _billDateLabel(l10n, filters.preset)
                    : _customBillDates(context, filters.custom!),
              ),
              onDeleted: () => onRemove(_BillFilterField.date),
            ),
          if (filters.status != null &&
              (!hideOutstanding ||
                  filters.status != BillStatusFilter.outstanding))
            InputChip(
              label: Text(_billStatusLabel(l10n, filters.status)),
              onDeleted: () => onRemove(_BillFilterField.status),
            ),
          if (filters.method != null)
            InputChip(
              label: Text(_billMethodLabel(l10n, filters.method)),
              onDeleted: () => onRemove(_BillFilterField.method),
            ),
        ],
      ),
    );
  }
}
