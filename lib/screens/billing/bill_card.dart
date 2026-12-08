part of '../bills_screen.dart';

class _BillListRow extends StatelessWidget {
  final Bill bill;
  final bool waitingToSync;
  final VoidCallback onTap;

  const _BillListRow({
    required this.bill,
    required this.waitingToSync,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    child: _BillRowContent(bill: bill, waitingToSync: waitingToSync),
  );
}

class _BillRowContent extends StatelessWidget {
  final Bill bill;
  final bool waitingToSync;

  const _BillRowContent({required this.bill, this.waitingToSync = false});

  @override
  Widget build(BuildContext context) {
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(bill.createdAt));
    final cancelled = bill.isCancelled;
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _billDisplayId(bill),
                        style: AppText.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      time,
                      style: AppText.footnote.copyWith(
                        color: AppColors.secondaryLabelOf(context),
                      ),
                    ),
                  ],
                ),
                if (!_isWalkIn(bill.customerName)) ...[
                  const SizedBox(height: 2),
                  Text(
                    bill.customerName,
                    style: AppText.subheadline.copyWith(
                      color: AppColors.secondaryLabelOf(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    rupees(bill.totalAmount),
                    style: cancelled
                        ? AppText.subtitle.copyWith(
                            color: AppColors.secondaryLabelOf(context),
                            decoration: TextDecoration.lineThrough,
                          )
                        : AppText.subtitle,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (waitingToSync)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: AppSpacing.xs,
                        ),
                        child: Tooltip(
                          message: context.l10n.waitingToSync,
                          child: Icon(
                            Icons.cloud_upload_outlined,
                            color: AppColors.secondaryLabelOf(context),
                            size: AppSpacing.lg,
                          ),
                        ),
                      ),
                    Flexible(
                      child: cancelled
                          ? StatusPill(
                              label: context.l10n.cancelled,
                              variant: PillVariant.neutral,
                            )
                          : _BillStatus(bill: bill),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

bool _isWalkIn(String name) => switch (name.trim().toLowerCase()) {
  '' || 'walk-in' || 'walk-in customer' => true,
  _ => false,
};

class _BillStatus extends StatelessWidget {
  final Bill bill;
  const _BillStatus({required this.bill});

  @override
  Widget build(BuildContext context) => bill.isCreditNote
      ? StatusPill(label: context.l10n.creditNote, variant: PillVariant.warning)
      : _PaymentChip(status: bill.paymentStatus);
}

class _BillMetaRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _BillMetaRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: AppSpacing.lg,
            color: AppColors.secondaryLabelOf(context),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: AppText.caption)),
        ],
      ),
    );
  }
}
