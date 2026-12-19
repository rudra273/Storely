import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../services/cloud_service.dart';
import '../../premium/premium_promo_sheet.dart';
import 'bill_settings_form.dart';
import 'settings_rows.dart';

/// Title, footer text and terms.
class FooterSection extends StatelessWidget {
  final BillSettings settings;
  final BillSettingsForm form;
  final ValueChanged<BillSettings> onChanged;

  const FooterSection({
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
        BillSettingsHeader(l10n.bsFooter),
        BillSettingsSwitch(
          title: l10n.bsShowTitle,
          value: s.showInvoiceTitle,
          onChanged: (v) => onChanged(s.copyWith(showInvoiceTitle: v)),
        ),
        BillSettingsField(
          child: TextField(
            key: const ValueKey('bill-setting-title'),
            controller: form.title,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: l10n.bsInvoiceTitle,
              helperText: l10n.bsInvoiceTitleHint,
              helperMaxLines: 3,
            ),
          ),
        ),
        BillSettingsSwitch(
          title: l10n.bsShowFooter,
          value: s.showFooterText,
          onChanged: (v) => onChanged(s.copyWith(showFooterText: v)),
        ),
        BillSettingsField(
          child: TextField(
            key: const ValueKey('bill-setting-footer'),
            controller: form.footer,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(labelText: l10n.bsFooterText),
          ),
        ),
        BillSettingsField(
          child: TextField(
            key: const ValueKey('bill-setting-terms'),
            controller: form.terms,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: l10n.bsTerms,
              hintText: l10n.bsTermsHint,
            ),
          ),
        ),
        BillSettingsSwitch(
          key: const ValueKey('bill-setting-storely-mark'),
          title: l10n.bsShowStorelyMark,
          subtitle: l10n.bsShowStorelyMarkHint,
          value: s.showStorelyMark,
          onChanged: (show) {
            final plan = CloudService.instance.state.value.plan;
            if (!show && plan?.premium != true) {
              showPremiumPromo(context);
              return;
            }
            onChanged(s.copyWith(showStorelyMark: show));
          },
        ),
      ],
    );
  }
}

/// Default copies and the Original / Duplicate / Triplicate labels.
class PrintSection extends StatelessWidget {
  final BillSettings settings;
  final ValueChanged<BillSettings> onChanged;

  const PrintSection({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BillSettingsHeader(l10n.bsPrint),
        BillSettingsChoices<int>(
          keyPrefix: 'bill-print-copies',
          label: l10n.bsCopies,
          options: [
            for (
              var n = BillSettings.minPrintCopies;
              n <= BillSettings.maxPrintCopies;
              n++
            )
              (n, '$n'),
          ],
          selected: s.printCopies,
          onSelected: (v) => onChanged(s.copyWith(printCopies: v)),
        ),
        BillSettingsSwitch(
          key: const ValueKey('bill-print-copy-labels'),
          title: l10n.bsCopyLabels,
          subtitle: l10n.bsCopyLabelsHint,
          value: s.copyLabels,
          onChanged: (v) => onChanged(s.copyWith(copyLabels: v)),
        ),
      ],
    );
  }
}
