import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../models/bill_settings.dart';
import '../../models/invoice_options.dart';
import '../../theme/app_theme.dart';
import '../store/bill_settings/template_choice.dart';

/// What the Invoice options sheet returned: [options] for this bill, or
/// null to print with the saved settings.
class InvoiceOptionsResult {
  final InvoiceOptions? options;

  const InvoiceOptionsResult(this.options);
}

/// Paper, design and copies for one bill. Returns null when dismissed.
Future<InvoiceOptionsResult?> showInvoiceOptionsSheet(
  BuildContext context, {
  required BillSettings saved,
  InvoiceOptions? current,
}) => showModalBottomSheet<InvoiceOptionsResult>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _InvoiceOptionsSheet(saved: saved, current: current),
);

/// Short label for the checkout button, like "A5 · Modern · 2 copies".
String invoiceOptionsSummary(BuildContext context, InvoiceOptions options) {
  final settings = options.applyTo(BillSettings());
  return context.l10n.ioSummary(
    BillSettings.paperLabel(options.paperSize),
    TemplateChoice.selected(settings).name,
    options.copies,
  );
}

class _InvoiceOptionsSheet extends StatefulWidget {
  final BillSettings saved;
  final InvoiceOptions? current;

  const _InvoiceOptionsSheet({required this.saved, required this.current});

  @override
  State<_InvoiceOptionsSheet> createState() => _InvoiceOptionsSheetState();
}

class _InvoiceOptionsSheetState extends State<_InvoiceOptionsSheet> {
  late InvoiceOptions _options =
      widget.current ?? InvoiceOptions.from(widget.saved);

  void _apply() {
    final unchanged = _options == InvoiceOptions.from(widget.saved);
    Navigator.pop(context, InvoiceOptionsResult(unchanged ? null : _options));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppColors.secondaryLabelOf(context);
    final choices = TemplateChoice.all(thermal: _options.isThermal);
    final selectedId = TemplateChoice.selected(
      _options.applyTo(BillSettings()),
    ).id;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(text, style: AppText.caption.copyWith(color: muted)),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.ioTitle, style: AppText.title),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.ioHint, style: AppText.caption.copyWith(color: muted)),
            label(l10n.ioPaper),
            SegmentedButton<String>(
              key: const ValueKey('invoice-options-paper'),
              segments: [
                for (final paper in const [
                  BillSettings.paperA4,
                  BillSettings.paperA5,
                  BillSettings.paper80mm,
                  BillSettings.paper58mm,
                ])
                  ButtonSegment(
                    value: paper,
                    label: Text(
                      BillSettings.paperLabel(paper),
                      key: ValueKey('invoice-options-paper-$paper'),
                    ),
                  ),
              ],
              selected: {_options.paperSize},
              showSelectedIcon: false,
              onSelectionChanged: (value) => setState(
                () => _options = _options.copyWith(paperSize: value.first),
              ),
            ),
            label(l10n.ioDesign),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final choice in choices)
                  ChoiceChip(
                    key: ValueKey('invoice-options-template-${choice.id}'),
                    label: Text(choice.name),
                    selected: choice.id == selectedId,
                    onSelected: (_) => setState(
                      () => _options = _options.isThermal
                          ? _options.copyWith(thermalTemplate: choice.id)
                          : _options.copyWith(invoiceTemplate: choice.id),
                    ),
                  ),
              ],
            ),
            label(l10n.ioCopies),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (
                  var n = BillSettings.minPrintCopies;
                  n <= BillSettings.maxPrintCopies;
                  n++
                )
                  ChoiceChip(
                    key: ValueKey('invoice-options-copies-$n'),
                    label: Text('$n'),
                    selected: _options.copies == n,
                    onSelected: (_) =>
                        setState(() => _options = _options.copyWith(copies: n)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                TextButton(
                  key: const ValueKey('invoice-options-use-saved'),
                  onPressed: () =>
                      Navigator.pop(context, const InvoiceOptionsResult(null)),
                  child: Text(l10n.ioUseSaved),
                ),
                const Spacer(),
                FilledButton(
                  key: const ValueKey('invoice-options-apply'),
                  onPressed: _apply,
                  child: Text(l10n.ioApply),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
