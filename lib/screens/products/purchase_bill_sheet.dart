part of '../products_screen.dart';

String? _blankToNull(TextEditingController field) {
  final text = field.text.trim();
  return text.isEmpty ? null : text;
}

String? _optionalAmount(
  AppLocalizations l10n,
  String? text, {
  int places = 2,
  bool signed = false,
}) {
  final raw = text?.trim() ?? '';
  if (raw.isEmpty) return null;
  final pattern = RegExp(
    '^${signed ? '-?' : ''}\\d{1,10}(\\.\\d{1,$places})?\$',
  );
  return pattern.hasMatch(raw) ? null : l10n.npDecimals(places);
}

/// What was typed in a [PurchaseFieldSheet]. Both null: the field was cleared.
typedef PurchaseFieldValue = ({String? value, String? percent});

/// One field of the bill at a time: its number, freight, discount and so on.
/// Pops a [PurchaseFieldValue], or null when closed without saving.
class PurchaseFieldSheet extends StatefulWidget {
  final String title;
  final String label;
  final String? helper;
  final String? value;

  /// Money unless false; then any text up to [maxLength].
  final bool amount;
  final bool signed;
  final int maxLength;

  /// Refuses an empty or zero amount with this message.
  final String? required;

  /// Set to let the owner type a percentage of this many paise instead.
  final BigInt? percentOf;
  final String? percent;

  /// A ready answer, such as the round-off that makes whole rupees.
  final ({String label, String value})? suggestion;

  const PurchaseFieldSheet({
    super.key,
    required this.title,
    required this.label,
    this.helper,
    this.value,
    this.amount = true,
    this.signed = false,
    this.maxLength = 100,
    this.required,
    this.percentOf,
    this.percent,
    this.suggestion,
  });

  @override
  State<PurchaseFieldSheet> createState() => _PurchaseFieldSheetState();
}

class _PurchaseFieldSheetState extends State<PurchaseFieldSheet> {
  final _form = GlobalKey<FormState>();
  late bool _asPercent = widget.percent != null;
  late final _field = TextEditingController(
    text: widget.percent ?? widget.value,
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  String? _check(String? value) {
    if (!widget.amount) return null;
    if (_asPercent) return _optionalPercent(context.l10n, value);
    final problem = _optionalAmount(context.l10n, value, signed: widget.signed);
    if (problem != null) return problem;
    return widget.required != null && purchasePaise(value) == BigInt.zero
        ? widget.required
        : null;
  }

  String? get _helper {
    final base = widget.percentOf;
    if (!_asPercent || base == null) return widget.helper;
    final text = _field.text.trim();
    return text.isEmpty || _optionalPercent(context.l10n, text) != null
        ? context.l10n.npPercentOf(purchasePaiseMoney(base))
        : context.l10n.npPercentOff(
            purchaseMoney(percentAmount(base, text)),
            purchasePaiseMoney(base),
          );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final text = _blankToNull(_field);
    final PurchaseFieldValue result = _asPercent && text != null
        ? (value: percentAmount(widget.percentOf!, text), percent: text)
        : (value: text, percent: null);
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: AppText.title2),
            const SizedBox(height: AppSpacing.md),
            if (widget.percentOf != null) ...[
              _AmountOrPercent(
                percent: _asPercent,
                onChanged: (value) => setState(() {
                  _asPercent = value;
                  _field.clear();
                }),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextFormField(
              controller: _field,
              autofocus: true,
              maxLength: widget.amount ? null : widget.maxLength,
              minLines: 1,
              maxLines: widget.maxLength > 100 ? 4 : 1,
              keyboardType: widget.amount
                  ? TextInputType.numberWithOptions(
                      decimal: true,
                      signed: widget.signed,
                    )
                  : null,
              textCapitalization: widget.amount
                  ? TextCapitalization.none
                  : TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: _asPercent
                    ? context.l10n.npDiscountPercent
                    : widget.label,
                helperText: _helper,
                helperMaxLines: 3,
                errorMaxLines: 3,
              ),
              onChanged: (_) => setState(() {}),
              onFieldSubmitted: (_) => _save(),
              validator: _check,
            ),
            if (widget.suggestion case final suggestion?)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => _field.text = suggestion.value),
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                  label: Text(suggestion.label),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: _save, child: Text(context.l10n.done)),
          ],
        ),
      ),
    ),
  );
}

String? _optionalPercent(AppLocalizations l10n, String? text) {
  final problem = _optionalAmount(l10n, text);
  if (problem != null) return problem;
  return (double.tryParse((text ?? '').trim()) ?? 0) > 100
      ? l10n.npMax100
      : null;
}

/// Switches a discount between rupees and a percentage.
class _AmountOrPercent extends StatelessWidget {
  final bool percent;
  final ValueChanged<bool> onChanged;
  const _AmountOrPercent({required this.percent, required this.onChanged});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    children: [
      for (final value in [false, true])
        AppFilterChip(
          label: value ? context.l10n.npPercent : context.l10n.npRupees,
          selected: percent == value,
          onTap: () {
            if (percent != value) onChanged(value);
          },
        ),
    ],
  );
}

/// Unfinished purchases to go on with. Pops the chosen one, or null for new.
class PurchaseDraftPicker extends StatelessWidget {
  final List<PurchaseComposerDraft> drafts;
  const PurchaseDraftPicker({super.key, required this.drafts});

  String _title(BuildContext context, PurchaseComposerDraft draft) {
    final bill = draft.details.invoiceNumber;
    final supplier = draft.supplier ?? context.l10n.purNoSupplier;
    return bill == null
        ? supplier
        : '$supplier · ${context.l10n.purBillNo(bill)}';
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              context.l10n.npUnfinished,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: drafts.length,
              itemBuilder: (_, i) => ListTile(
                title: Text(_title(context, drafts[i])),
                subtitle: Text(
                  '${context.l10n.purItems(drafts[i].lines.length)} · ${purchaseDay(context, drafts[i].date)}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(context, (draft: drafts[i])),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, (draft: null)),
              icon: const Icon(Icons.add),
              label: Text(context.l10n.npStartNew),
            ),
          ),
        ],
      ),
    ),
  );
}
