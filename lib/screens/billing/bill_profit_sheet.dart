part of '../bills_screen.dart';

class _BillProfitSheet extends StatefulWidget {
  final Bill bill;
  const _BillProfitSheet({required this.bill});

  @override
  State<_BillProfitSheet> createState() => _BillProfitSheetState();
}

class _BillProfitSheetState extends State<_BillProfitSheet> {
  late final TextEditingController _commissionCtrl;
  late double _commissionPercent;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _commissionPercent = widget.bill.profitCommissionPercent;
    _commissionCtrl = TextEditingController(
      text: _commissionPercent == 0
          ? ''
          : _commissionPercent.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _commissionCtrl.dispose();
    super.dispose();
  }

  /// The commission is the owner's and admins' to set.
  bool get _canSave => CloudService.instance.state.value.isAdmin;

  Future<void> _saveCommission() async {
    final billId = widget.bill.id;
    if (billId == null) return;
    try {
      await DatabaseHelper.instance.updateBillProfitCommissionPercent(
        billId,
        _commissionPercent,
      );
      if (!mounted) return;
      // Close first: a message shown now would sit behind this sheet.
      final messenger = ScaffoldMessenger.of(context);
      final saved = context.l10n.profitSaved;
      Navigator.pop(context, true);
      messenger.showSnackBar(SnackBar(content: Text(saved)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saveError = friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bill = widget.bill;
    // Sales after discount - GST - cost = profit.
    final revenue = bill.items.fold(0.0, (sum, item) => sum + item.lineAmount);
    final cost = bill.items.fold(0.0, (sum, item) => sum + item.totalCost);
    final profit = bill.items.fold(0.0, (sum, item) => sum + item.lineProfit);
    final commission = profit > 0 ? profit * _commissionPercent / 100 : 0.0;
    final gst = bill.items.fold(0.0, (sum, item) => sum + item.totalGst);
    final net = profit - commission;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(
            maxHeight:
                (MediaQuery.sizeOf(context).height -
                    MediaQuery.viewInsetsOf(context).bottom) *
                0.9,
          ),
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(context),
            borderRadius: AppRadius.lgRadius,
            border: Border.all(color: AppColors.cardBorderOf(context)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorderOf(context),
                      borderRadius: AppRadius.pillRadius,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.profitTitle(billDisplayId(bill)),
                  style: AppText.title,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  color: AppColors.backgroundOf(context),
                  child: Column(
                    children: [
                      _ProfitRow(l10n.profitSales, revenue),
                      if (gst > 0) _ProfitRow('GST', gst),
                      _ProfitRow(l10n.profitCost, cost),
                      const Divider(height: AppSpacing.lg),
                      _ProfitRow(
                        profit < 0 ? l10n.profitLoss : l10n.profitGross,
                        profit,
                        isBold: true,
                        color: profit < 0
                            ? AppColors.dangerOf(context)
                            : AppColors.successOf(context),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.profitCommissionPercent,
                              style: AppText.caption.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          SizedBox(
                            width: 80,
                            child: TextField(
                              controller: _commissionCtrl,
                              readOnly: !_canSave,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textAlign: TextAlign.center,
                              style: AppText.subheadline.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              decoration: InputDecoration(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                                suffixText: '%',
                                border: OutlineInputBorder(
                                  borderRadius: AppRadius.smRadius,
                                  borderSide: BorderSide(
                                    color: AppColors.cardBorderOf(context),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: AppRadius.smRadius,
                                  borderSide: BorderSide(
                                    color: AppColors.cardBorderOf(context),
                                  ),
                                ),
                                filled: true,
                                fillColor: AppColors.surfaceOf(context),
                              ),
                              onChanged: (value) => setState(() {
                                _commissionPercent =
                                    (double.tryParse(value) ?? 0)
                                        .clamp(0, 100)
                                        .toDouble();
                              }),
                            ),
                          ),
                        ],
                      ),
                      if (commission > 0) ...[
                        const SizedBox(height: AppSpacing.sm),
                        _ProfitRow(
                          l10n.profitCommission,
                          -commission,
                          color: AppColors.dangerOf(context),
                        ),
                      ],
                      const Divider(height: AppSpacing.xl),
                      _ProfitRow(
                        net < 0 ? l10n.profitNetLoss : l10n.profitNet,
                        net,
                        isBold: true,
                        total: true,
                        color: net < 0 ? AppColors.dangerOf(context) : null,
                      ),
                    ],
                  ),
                ),
                if (_saveError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _saveError!,
                    style: AppText.footnote.copyWith(
                      color: AppColors.dangerOf(context),
                    ),
                  ),
                ],
                if (_canSave) ...[
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton.icon(
                    onPressed: _saveCommission,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(l10n.profitSave),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Small widgets ─────────────────────────────────────────────────────────────

class _ProfitRow extends StatelessWidget {
  final String label;
  final double value;
  final bool isBold;
  final Color? color;
  final bool total;

  const _ProfitRow(
    this.label,
    this.value, {
    this.isBold = false,
    this.color,
    this.total = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: (total ? AppText.headline : AppText.subheadline).copyWith(
                color: color ?? AppColors.secondaryLabelOf(context),
                fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            '${value < 0 ? '−' : ''}${rupees(value.abs())}',
            style: (total ? AppText.title3 : AppText.subheadline).copyWith(
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: color,
              fontFeatures: AppText.tabular,
            ),
          ),
        ],
      ),
    );
  }
}
