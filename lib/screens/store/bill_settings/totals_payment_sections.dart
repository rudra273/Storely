import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../theme/app_theme.dart';
import 'bill_settings_form.dart';
import 'settings_rows.dart';

/// Total lines, tax display, default tax mode and round off.
class TotalsTaxSection extends StatelessWidget {
  final BillSettings settings;
  final ValueChanged<BillSettings> onChanged;

  const TotalsTaxSection({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  static String _incrementKey(double value) => value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = settings;
    Widget row(String title, bool value, BillSettings Function(bool) apply) =>
        BillSettingsSwitch(
          title: title,
          value: value,
          onChanged: (v) => onChanged(apply(v)),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BillSettingsHeader(l10n.bsTotalsTax),
        row(
          l10n.bsSubtotal,
          s.showSubtotal,
          (v) => s.copyWith(showSubtotal: v),
        ),
        row(
          l10n.bsDiscount,
          s.showDiscount,
          (v) => s.copyWith(showDiscount: v),
        ),
        row(
          l10n.bsTaxableAmount,
          s.showTaxableAmount,
          (v) => s.copyWith(showTaxableAmount: v),
        ),
        row(
          l10n.bsCgstSgstIgst,
          s.showCgstSgstIgst,
          (v) => s.copyWith(showCgstSgstIgst: v),
        ),
        row(
          l10n.bsGstTotal,
          s.showGstTotal,
          (v) => s.copyWith(showGstTotal: v),
        ),
        row(
          l10n.bsGrandTotal,
          s.showGrandTotal,
          (v) => s.copyWith(showGrandTotal: v),
        ),
        row(
          l10n.bsGstBreakdown,
          s.showGstBreakdown,
          (v) => s.copyWith(showGstBreakdown: v),
        ),
        row(
          l10n.bsHsnSummary,
          s.showHsnSummary,
          (v) => s.copyWith(showHsnSummary: v),
        ),
        row(
          l10n.bsAmountInWords,
          s.showAmountInWords,
          (v) => s.copyWith(showAmountInWords: v),
        ),
        BillSettingsChoices<String>(
          key: const ValueKey('settings-default-tax-mode'),
          keyPrefix: 'settings-default-tax-mode',
          label: l10n.bsDefaultTaxMode,
          options: [
            (BillSettings.taxModeInclusive, l10n.bsTaxInclusive),
            (BillSettings.taxModeExclusive, l10n.bsTaxExclusive),
          ],
          selected: s.defaultTaxMode,
          onSelected: (v) => onChanged(s.copyWith(defaultTaxMode: v)),
        ),
        BillSettingsChoices<String>(
          key: const ValueKey('settings-round-off-mode'),
          keyPrefix: 'settings-round-off-mode',
          label: l10n.bsRoundOff,
          options: [
            (BillSettings.roundOffNone, l10n.bsRoundNone),
            (BillSettings.roundOffNearest, l10n.bsRoundNearest),
            (BillSettings.roundOffUp, l10n.bsRoundUp),
            (BillSettings.roundOffDown, l10n.bsRoundDown),
          ],
          selected: s.roundOffMode,
          onSelected: (v) => onChanged(s.copyWith(roundOffMode: v)),
        ),
        if (s.roundOffMode != BillSettings.roundOffNone)
          BillSettingsChoices<String>(
            key: const ValueKey('settings-round-off-increment'),
            keyPrefix: 'settings-round-off-increment',
            label: l10n.bsRoundOffTo,
            options: [
              for (final inc in BillSettings.roundOffIncrements)
                (
                  _incrementKey(inc),
                  inc == 0.5 ? '₹0.50' : '₹${inc.toStringAsFixed(0)}',
                ),
            ],
            selected: _incrementKey(s.roundOffIncrement),
            onSelected: (v) =>
                onChanged(s.copyWith(roundOffIncrement: double.parse(v))),
          ),
      ],
    );
  }
}

/// UPI QR, bank details and the payment block.
class PaymentSection extends StatelessWidget {
  final BillSettings settings;
  final BillSettingsForm form;
  final ValueChanged<BillSettings> onChanged;

  const PaymentSection({
    super.key,
    required this.settings,
    required this.form,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BillSettingsHeader(l10n.bsPayment),
        BillSettingsSwitch(
          title: l10n.bsPaymentDetails,
          subtitle: l10n.bsPaymentDetailsHint,
          value: s.showPaymentDetails,
          onChanged: (v) => onChanged(s.copyWith(showPaymentDetails: v)),
        ),
        BillSettingsSwitch(
          title: l10n.bsUpiQr,
          subtitle: l10n.bsUpiQrHint,
          value: s.showUpiQr,
          onChanged: (v) => onChanged(s.copyWith(showUpiQr: v)),
        ),
        BillSettingsField(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: form.upi,
            builder: (context, _, _) => TextField(
              key: const ValueKey('bill-setting-upi'),
              controller: form.upi,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: l10n.bsUpiId,
                hintText: 'shopname@okicici',
                errorText: form.upiProblem(l10n),
                prefixIcon: const Icon(Icons.qr_code_2_rounded),
              ),
            ),
          ),
        ),
        BillSettingsField(
          child: TextField(
            key: const ValueKey('bill-setting-bank'),
            controller: form.bank,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: l10n.bsBankDetails,
              hintText: l10n.bsBankDetailsHint,
              prefixIcon: const Icon(Icons.account_balance_rounded),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
      ],
    );
  }
}
