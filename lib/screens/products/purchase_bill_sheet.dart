part of '../products_screen.dart';

String? _blankToNull(TextEditingController field) {
  final text = field.text.trim();
  return text.isEmpty ? null : text;
}

String? _optionalAmount(String? text, {int places = 2, bool signed = false}) {
  final raw = text?.trim() ?? '';
  if (raw.isEmpty) return null;
  final pattern = RegExp(
    '^${signed ? '-?' : ''}\\d{1,10}(\\.\\d{1,$places})?\$',
  );
  return pattern.hasMatch(raw)
      ? null
      : 'Enter a number with up to $places decimal places';
}

/// Bill number, tax, charges and payment. Returns the edited details.
class PurchaseBillSheet extends StatefulWidget {
  final PurchaseComposerDraft draft;
  const PurchaseBillSheet({super.key, required this.draft});
  @override
  State<PurchaseBillSheet> createState() => _PurchaseBillSheetState();
}

class _PurchaseBillSheetState extends State<PurchaseBillSheet> {
  static const _payments = {
    PurchaseBillDetails.notRecorded: 'Not recorded',
    PurchaseBillDetails.unpaid: 'Not paid yet',
    PurchaseBillDetails.partial: 'Paid part',
    PurchaseBillDetails.paid: 'Paid in full',
  };
  static const _methods = {
    'cash': 'Cash',
    'upi': 'UPI',
    'card': 'Card',
    'bank_transfer': 'Bank transfer',
    'online': 'Online',
  };
  final _form = GlobalKey<FormState>();
  PurchaseBillDetails get _initial => widget.draft.details;
  late final _invoice = TextEditingController(text: _initial.invoiceNumber);
  late final _tax = TextEditingController(text: _initial.tax);
  late final _charges = TextEditingController(text: _initial.charges);
  late final _discount = TextEditingController(text: _initial.discount);
  late final _roundOff = TextEditingController(text: _initial.roundOff);
  late final _printed = TextEditingController(text: _initial.printedTotal);
  late final _paid = TextEditingController(text: _initial.paidNow);
  late final _notes = TextEditingController(text: _initial.notes);
  late String _payment = _initial.payment;
  late String _method = _initial.paymentMethod;
  late DateTime? _due = _initial.dueDate;

  @override
  void dispose() {
    for (final field in [
      _invoice,
      _tax,
      _charges,
      _discount,
      _roundOff,
      _printed,
      _paid,
      _notes,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  bool get _owes =>
      _payment == PurchaseBillDetails.unpaid ||
      _payment == PurchaseBillDetails.partial;

  PurchaseBillDetails get _details => PurchaseBillDetails(
    invoiceNumber: _blankToNull(_invoice),
    notes: _blankToNull(_notes),
    tax: _blankToNull(_tax),
    charges: _blankToNull(_charges),
    discount: _blankToNull(_discount),
    roundOff: _blankToNull(_roundOff),
    printedTotal: _blankToNull(_printed),
    payment: _payment,
    paidNow: _payment == PurchaseBillDetails.partial
        ? _blankToNull(_paid)
        : null,
    paymentMethod: _method,
    dueDate: _owes ? _due : null,
    fileKeys: _initial.fileKeys,
  );

  PurchaseBillTotals? get _totals {
    try {
      return widget.draft.copyWith(details: _details).totals;
    } catch (_) {
      return null; // A number is half typed; its field shows the problem.
    }
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, _details);
  }

  Widget _amount(
    TextEditingController controller,
    String label, {
    String? helper,
    bool signed = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(
        decimal: true,
        signed: signed,
      ),
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 3,
      ),
      onChanged: (_) => setState(() {}),
      validator: (value) => _optionalAmount(value, signed: signed),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final totals = _totals;
    String money(BigInt value) => purchaseMoney(purchaseCentsText(value));
    final lineTax = totals?.lineTax ?? BigInt.zero;
    final difference = totals?.difference;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Bill details',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _invoice,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Supplier bill number',
                  ),
                ),
                _amount(
                  _tax,
                  'GST on this bill (₹)',
                  helper: lineTax > BigInt.zero
                      ? 'Blank uses the GST of the items: ${money(lineTax)}'
                      : 'Leave out GST already inside the item costs.',
                ),
                _amount(_charges, 'Freight and other charges (₹)'),
                _amount(_discount, 'Discount on the whole bill (₹)'),
                _amount(
                  _roundOff,
                  'Round-off (₹)',
                  helper: 'Use a minus sign when the bill was rounded down.',
                  signed: true,
                ),
                _amount(
                  _printed,
                  'Total printed on the bill (₹)',
                  helper: 'Storely checks that the purchase comes to this.',
                ),
                if (totals != null)
                  Text(
                    'This purchase comes to ${totals.total.isNegative ? '-' : ''}${money(totals.total.abs())}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                if (difference != null && difference != BigInt.zero)
                  Text(
                    '${money(difference.abs())} ${difference.isNegative ? 'more' : 'less'} than the bill',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                Text('Payment', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final MapEntry(:key, :value) in _payments.entries)
                      ChoiceChip(
                        label: Text(value),
                        selected: _payment == key,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) => setState(() => _payment = key),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(switch (_payment) {
                  PurchaseBillDetails.unpaid => 'You owe the whole bill.',
                  PurchaseBillDetails.partial => 'You owe the rest.',
                  PurchaseBillDetails.paid => 'Nothing is owed.',
                  _ => 'Left out of what you owe until you record it.',
                }),
                const SizedBox(height: AppSpacing.md),
                if (_payment == PurchaseBillDetails.partial)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: TextFormField(
                      controller: _paid,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Paid now (₹)',
                      ),
                      validator: (value) =>
                          (value ?? '').trim().isEmpty ||
                              purchasePaiseOrNull(value) == BigInt.zero
                          ? 'Enter the amount paid now'
                          : _optionalAmount(value),
                    ),
                  ),
                if (_payment == PurchaseBillDetails.partial ||
                    _payment == PurchaseBillDetails.paid)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: DropdownButtonFormField<String>(
                      initialValue: _method,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Paid by'),
                      items: [
                        for (final MapEntry(:key, :value) in _methods.entries)
                          DropdownMenuItem(value: key, child: Text(value)),
                      ],
                      onChanged: (value) => _method = value ?? 'cash',
                    ),
                  ),
                if (_owes)
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      TextButton(
                        onPressed: () async {
                          final from = widget.draft.date;
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _due == null || _due!.isBefore(from)
                                ? from
                                : _due!,
                            firstDate: from,
                            lastDate: DateTime(from.year + 3),
                          );
                          if (date != null && mounted) {
                            setState(() => _due = date);
                          }
                        },
                        child: Text(
                          _due == null
                              ? 'Choose due date (optional)'
                              : 'Due ${_formatFullDate(_due!)}',
                        ),
                      ),
                      if (_due != null)
                        TextButton(
                          onPressed: () => setState(() => _due = null),
                          child: const Text('Clear due date'),
                        ),
                    ],
                  ),
                TextFormField(
                  controller: _notes,
                  maxLength: 500,
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton(
                  onPressed: _save,
                  child: const Text('Save bill details'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Unfinished purchases to go on with. Pops the chosen one, or null for new.
class PurchaseDraftPicker extends StatelessWidget {
  final List<PurchaseComposerDraft> drafts;
  const PurchaseDraftPicker({super.key, required this.drafts});

  String _title(PurchaseComposerDraft draft) {
    final bill = draft.details.invoiceNumber;
    final supplier = draft.supplier ?? 'No supplier';
    return bill == null ? supplier : '$supplier · Bill $bill';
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
              'Unfinished purchases',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: drafts.length,
              itemBuilder: (_, i) => ListTile(
                title: Text(_title(drafts[i])),
                subtitle: Text(
                  '${drafts[i].lines.length} item(s) · ${_formatFullDate(drafts[i].date)}',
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
              label: const Text('Start a new purchase'),
            ),
          ),
        ],
      ),
    ),
  );
}
