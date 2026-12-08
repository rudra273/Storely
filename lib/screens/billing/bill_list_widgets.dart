part of '../bills_screen.dart';

// ── Unpaid summary (collapsible) ──────────────────────────────────────────────

class _UnpaidSummary extends StatelessWidget {
  final int count;
  final double balance;
  final VoidCallback onViewUnpaid;
  final VoidCallback onViewCustomers;

  const _UnpaidSummary({
    required this.count,
    required this.balance,
    required this.onViewUnpaid,
    required this.onViewCustomers,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: l10n.unpaidBillsSummary),
          Text(
            '${l10n.pendingBillsCount(count)} · ${rupees(balance)}',
            style: AppText.subtitle.copyWith(
              color: AppColors.dangerOf(context),
              fontFeatures: AppText.tabular,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              OutlinedButton(
                onPressed: onViewUnpaid,
                child: Text(l10n.unpaidBills),
              ),
              TextButton(
                onPressed: onViewCustomers,
                child: Text(l10n.dueByCustomer),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnpaidCustomerTotals extends StatefulWidget {
  final String shopId;
  const _UnpaidCustomerTotals({required this.shopId});

  @override
  State<_UnpaidCustomerTotals> createState() => _UnpaidCustomerTotalsState();
}

class _UnpaidCustomerTotalsState extends State<_UnpaidCustomerTotals> {
  static const _pageSize = 50;
  final _totals = <({String customer, double balance})>[];
  bool _loading = false;
  bool _failed = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await DatabaseHelper.instance.getUnpaidCustomerTotals(
        shopId: widget.shopId,
        limit: _pageSize + 1,
        offset: _totals.length,
      );
      if (!mounted) return;
      setState(() {
        _totals.addAll(page.take(_pageSize));
        _hasMore = page.length > _pageSize;
        _loading = false;
      });
    } catch (error) {
      debugPrint('Customer balances failed to load: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: FractionallySizedBox(
      heightFactor: 0.7,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: context.l10n.dueByCustomer),
            Expanded(
              child: _failed && _totals.isEmpty
                  ? AppErrorState(onRetry: _loadMore)
                  : ListView.builder(
                      itemCount: _totals.length + (_hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _totals.length) {
                          return _loading
                              ? const Center(child: CircularProgressIndicator())
                              : TextButton(
                                  onPressed: _loadMore,
                                  child: Text(
                                    _failed
                                        ? context.l10n.retry
                                        : context.l10n.loadMore,
                                  ),
                                );
                        }
                        final total = _totals[index];
                        return CompactListRow(
                          title: _isWalkIn(total.customer)
                              ? context.l10n.walkIn
                              : total.customer,
                          trailing: Text(
                            rupees(total.balance),
                            style: AppText.subtitle,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ── Active / Cancelled filter ─────────────────────────────────────────────────

class _BillFilterTabs extends StatelessWidget {
  final bool showCancelled;
  final int activeCount;
  final int cancelledCount;
  final ValueChanged<bool> onChanged;

  const _BillFilterTabs({
    required this.showCancelled,
    required this.activeCount,
    required this.cancelledCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.softFillOf(context),
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _FilterChip(
              label: context.l10n.active,
              count: activeCount,
              selected: !showCancelled,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _FilterChip(
              label: context.l10n.cancelled,
              count: cancelledCount,
              selected: showCancelled,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceOf(context) : Colors.transparent,
          borderRadius: AppRadius.smRadius,
          border: selected
              ? Border.all(color: AppColors.cardBorderOf(context))
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '$label ($count)',
          style: AppText.subheadline.copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected
                ? AppColors.labelOf(context)
                : AppColors.secondaryLabelOf(context),
          ),
        ),
      ),
    );
  }
}

// ── Cancelled bill card ───────────────────────────────────────────────────────

class _CancelledBillCard extends StatelessWidget {
  final Bill bill;
  final VoidCallback onDuplicate;

  const _CancelledBillCard({required this.bill, required this.onDuplicate});

  @override
  Widget build(BuildContext context) {
    final cancelledAt = bill.cancelledAt ?? bill.updatedAt;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BillRowContent(bill: bill),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.sm),
          _BillMetaRow(
            icon: Icons.event_busy_outlined,
            text: context.l10n.billCancelledOn(
              DateFormat.yMMMd(
                context.l10n.localeName,
              ).add_jm().format(cancelledAt),
            ),
          ),
          if (bill.cancelReason != null && bill.cancelReason!.isNotEmpty)
            _BillMetaRow(
              icon: Icons.notes_outlined,
              text: context.l10n.billCancelReason(bill.cancelReason!),
            ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            children: [
              _ActionButton(
                onPressed: onDuplicate,
                icon: Icons.copy_rounded,
                label: context.l10n.duplicateAsNew,
                color: AppColors.tintOf(context),
              ),
              _ActionButton(
                onPressed: () => showBillHistory(context, bill),
                icon: Icons.history_rounded,
                label: context.l10n.history,
                color: AppColors.secondaryLabelOf(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Date label ────────────────────────────────────────────────────────────────

class _DateLabel extends StatelessWidget {
  final String title;
  final BillDayTotal dayTotal;
  const _DateLabel({required this.title, required this.dayTotal});

  @override
  Widget build(BuildContext context) => Text(
    context.l10n.billDayTotals(title, dayTotal.count, rupees(dayTotal.total)),
    style: AppText.label,
  );
}
