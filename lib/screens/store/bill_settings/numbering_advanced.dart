import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../models/invoice_numbering.dart';
import '../../../theme/app_theme.dart';
import 'bill_settings_form.dart';

/// The full numbering controls: series name, token pattern, sequence
/// digits and reset period. Closed by default.
class NumberingAdvanced extends StatelessWidget {
  final BillSettingsForm form;
  final InvoiceSeriesSettings series;
  final ValueChanged<InvoiceSeriesSettings> onSeriesChanged;
  final VoidCallback onTyped;

  const NumberingAdvanced({
    super.key,
    required this.form,
    required this.series,
    required this.onSeriesChanged,
    required this.onTyped,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppColors.secondaryLabelOf(context);
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: const ValueKey('bill-numbering-advanced'),
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: AppSpacing.md),
        title: Text(
          l10n.bsAdvanced,
          style: AppText.body.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          l10n.bsAdvancedHint,
          style: AppText.caption.copyWith(color: muted),
        ),
        children: [
          TextField(
            key: const ValueKey('bill-numbering-series-name'),
            controller: form.seriesName,
            onChanged: (_) => onTyped(),
            decoration: InputDecoration(labelText: l10n.bsSeriesName),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const ValueKey('bill-numbering-pattern'),
            controller: form.pattern,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) {
              form.syncPrefixFromPattern(series.resetPeriod);
              onTyped();
            },
            decoration: InputDecoration(
              labelText: l10n.bsPattern,
              helperText: l10n.bsPatternTokens(
                InvoiceNumbering.tokens.join(', '),
              ),
              helperMaxLines: 3,
              errorText: form.patternProblem(series.resetPeriod),
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('bill-numbering-digits'),
                  controller: form.padding,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(1),
                  ],
                  onChanged: (_) => onTyped(),
                  decoration: InputDecoration(labelText: l10n.bsSequenceDigits),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('bill-numbering-reset-${series.resetPeriod}'),
                  initialValue: series.resetPeriod,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.bsReset),
                  items: [
                    DropdownMenuItem(
                      value: 'daily',
                      child: Text(l10n.bsResetDaily),
                    ),
                    DropdownMenuItem(
                      value: 'monthly',
                      child: Text(l10n.bsResetMonthly),
                    ),
                    DropdownMenuItem(
                      value: 'financial_year',
                      child: Text(l10n.bsResetFinancialYear),
                    ),
                    DropdownMenuItem(
                      value: 'never',
                      child: Text(l10n.bsResetNever),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    onSeriesChanged(series.copyWith(resetPeriod: value));
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.bsDeviceNote,
            style: AppText.caption.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}
