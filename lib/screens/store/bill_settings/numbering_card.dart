import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../models/invoice_numbering.dart';
import '../../../theme/app_theme.dart';
import 'bill_settings_form.dart';
import 'numbering_advanced.dart';
import 'simple_numbering.dart';

/// "Next invoice: INV/2627/0042" with Prefix, Next number and a yearly
/// reset switch. The full pattern editor sits under Advanced.
class NumberingCard extends StatelessWidget {
  final BillSettingsForm form;
  final InvoiceSeriesSettings series;
  final ValueChanged<InvoiceSeriesSettings> onSeriesChanged;

  /// A numbering field was typed in (rebuild the preview line).
  final VoidCallback onTyped;

  const NumberingCard({
    super.key,
    required this.form,
    required this.series,
    required this.onSeriesChanged,
    required this.onTyped,
  });

  void _useSimple() {
    form.prefix.text = 'INV';
    form.syncPatternFromPrefix();
    onSeriesChanged(
      series.copyWith(resetPeriod: SimpleNumbering.resetEveryYear),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppColors.secondaryLabelOf(context);
    final pattern = form.pattern.text.trim();
    final simplePrefix = SimpleNumbering.prefixOf(pattern, series.resetPeriod);
    final isSimple = simplePrefix != null;
    final problem = isSimple
        ? form.prefixProblem(l10n, series.resetPeriod)
        : form.patternProblem(series.resetPeriod);
    final next = SimpleNumbering.preview(
      template: pattern,
      padding: form.paddingValue,
      nextSequence: form.nextSequenceValue ?? 1,
    );
    final tooLong = next.length > InvoiceNumbering.maxLength;
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      // Switch and expansion tiles paint their ink on this Material.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.bsNextInvoice,
              style: AppText.caption.copyWith(color: muted),
            ),
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    next,
                    key: const ValueKey('bill-numbering-next'),
                    style: AppText.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${next.length}/${InvoiceNumbering.maxLength}',
                  style: AppText.caption.copyWith(
                    color: tooLong ? AppColors.dangerOf(context) : muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (isSimple)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('bill-numbering-prefix'),
                      controller: form.prefix,
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [
                        // A "/" would turn this into a custom pattern.
                        FilteringTextInputFormatter.allow(
                          RegExp('[A-Za-z0-9-]'),
                        ),
                        LengthLimitingTextInputFormatter(12),
                      ],
                      onChanged: (_) {
                        form.syncPatternFromPrefix();
                        onTyped();
                      },
                      decoration: InputDecoration(
                        labelText: l10n.bsPrefix,
                        errorText: problem,
                        errorMaxLines: 3,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _NextNumberField(form: form, onTyped: onTyped),
                  ),
                ],
              )
            else ...[
              _NextNumberField(form: form, onTyped: onTyped),
              const SizedBox(height: AppSpacing.sm),
              Text(
                problem ?? l10n.bsCustomPattern(pattern),
                style: AppText.caption.copyWith(
                  color: problem == null ? muted : AppColors.dangerOf(context),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: const ValueKey('bill-numbering-use-simple'),
                  onPressed: () {
                    _useSimple();
                    onTyped();
                  },
                  child: Text(l10n.bsUseSimpleFormat),
                ),
              ),
            ],
            if (isSimple)
              SwitchListTile(
                key: const ValueKey('bill-numbering-reset-yearly'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(l10n.bsResetYearly, style: AppText.body),
                subtitle: Text(
                  l10n.bsResetYearlyHint,
                  style: AppText.caption.copyWith(color: muted),
                ),
                value: series.resetPeriod == SimpleNumbering.resetEveryYear,
                onChanged: (value) => onSeriesChanged(
                  series.copyWith(
                    resetPeriod: SimpleNumbering.resetPeriod(everyYear: value),
                  ),
                ),
              ),
            NumberingAdvanced(
              form: form,
              series: series,
              onSeriesChanged: onSeriesChanged,
              onTyped: onTyped,
            ),
          ],
        ),
      ),
    );
  }
}

class _NextNumberField extends StatelessWidget {
  final BillSettingsForm form;
  final VoidCallback onTyped;

  const _NextNumberField({required this.form, required this.onTyped});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextField(
      key: const ValueKey('settings-next-sequence'),
      controller: form.nextSequence,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (_) => onTyped(),
      decoration: InputDecoration(
        labelText: l10n.bsNextNumber,
        errorText: form.nextSequenceProblem(l10n),
        errorMaxLines: 2,
      ),
    );
  }
}
