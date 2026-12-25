part of '../bills_screen.dart';

// ── Cancelled bill card ───────────────────────────────────────────────────────

class _CancelledBillCard extends StatelessWidget {
  final Bill bill;

  /// Null for staff who may not make bills.
  final VoidCallback? onDuplicate;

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
              DateFormat.yMMMd(context.dateLocale).add_jm().format(cancelledAt),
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
              if (onDuplicate case final duplicate?)
                _ActionButton(
                  onPressed: duplicate,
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
