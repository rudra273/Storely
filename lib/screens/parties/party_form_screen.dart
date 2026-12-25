part of '../parties_screen.dart';

/// Create or edit a party. Pops the saved [Party].
class PartyFormScreen extends StatefulWidget {
  final Party? party;

  /// Type preselected for a new party; null means customer.
  final String? initialType;

  const PartyFormScreen({super.key, this.party, this.initialType});

  @override
  State<PartyFormScreen> createState() => _PartyFormScreenState();
}

class _PartyFormScreenState extends State<PartyFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Party? _editing = widget.party;
  late final _name = TextEditingController(text: _editing?.name);
  late final _phone = TextEditingController(
    text: _editing?.phone == null ? '' : _displayPhone(_editing!.phone),
  );
  late final _gstin = TextEditingController(text: _editing?.gstin);
  late final _pan = TextEditingController(text: _editing?.pan);
  late final _billing = TextEditingController(text: _editing?.billingAddress);
  late final _shipping = TextEditingController(text: _editing?.shippingAddress);
  late final _opening = TextEditingController(
    text: (_editing?.openingBalance ?? 0).abs() < 0.005
        ? ''
        : _money(_editing!.openingBalance.abs()),
  );
  late final _creditDays = TextEditingController(
    text: _editing?.creditPeriodDays?.toString(),
  );
  late final _creditLimit = TextEditingController(
    text: _editing?.creditLimit == null ? '' : _money(_editing!.creditLimit!),
  );
  late final _email = TextEditingController(text: _editing?.email);
  late final _notes = TextEditingController(text: _editing?.notes);

  late String _type =
      _editing?.type ?? widget.initialType ?? PartyType.customer;

  /// Whether the opening balance is owed to the shop (To Collect).
  late bool _openingToCollect = _editing == null
      ? _type == PartyType.customer
      : _editing.openingBalance >= 0;
  late bool _sameShipping =
      _editing?.shippingAddress == null ||
      _editing!.shippingAddress == _editing.billingAddress;
  bool _saving = false;

  PartySettings _settings = const PartySettings();
  late String? _category = _editing?.category;

  /// One controller per custom field, by field id.
  final _customFields = <String, TextEditingController>{};

  List<TextEditingController> get _controllers => [
    ..._customFields.values,
    _name,
    _phone,
    _gstin,
    _pan,
    _billing,
    _shipping,
    _opening,
    _creditDays,
    _creditLimit,
    _email,
    _notes,
  ];

  late final String _saved;

  /// Everything typed or picked, except the extra fields, which load later.
  /// A new party's type alone is not worth a question.
  String get _entered => [
    for (final field in [
      _name,
      _phone,
      _gstin,
      _pan,
      _billing,
      _shipping,
      _opening,
      _creditDays,
      _creditLimit,
      _email,
      _notes,
    ])
      field.text,
    _category,
    if (_editing != null) ...[_openingToCollect, _sameShipping],
  ].join('\u0000');

  bool get _hasEdits =>
      _entered != _saved ||
      _customFields.entries.any(
        (field) =>
            field.value.text != (_editing?.customFields[field.key] ?? ''),
      );

  Future<void> _requestClose() async {
    if (_saving) return;
    if (_hasEdits) {
      final leave = await confirmLoss(
        context,
        title: context.l10n.askLeaveTitle,
        body: context.l10n.askPartyLeave,
        action: context.l10n.discard,
        keep: context.l10n.bsKeepEditing,
      );
      if (!leave || !mounted) return;
    }
    Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    _saved = _entered;
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final PartySettings settings;
    try {
      settings = await DatabaseHelper.instance.getPartySettings();
    } catch (error) {
      // The party can still be saved; its category and extra fields are kept.
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      return;
    }
    if (!mounted) return;
    setState(() {
      _settings = settings;
      for (final field in settings.customFields) {
        _customFields[field.id] = TextEditingController(
          text: _editing?.customFields[field.id],
        );
      }
    });
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  static String _money(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  void _setType(String type) => setState(() {
    _type = type;
    // A new supplier usually starts with money owed to them.
    _openingToCollect = type == PartyType.customer;
  });

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final opening = double.tryParse(_opening.text.trim()) ?? 0;
    final billing = _billing.text;
    final draft = (_editing ?? Party(name: '')).copyWith(
      type: _type,
      name: _name.text,
      phone: _phone.text,
      clearPhone: Party.cleanPhone(_phone.text) == null,
      gstin: _gstin.text,
      clearGstin: _gstin.text.trim().isEmpty,
      // A changed GSTIN no longer matches its verified details.
      clearGstDetails:
          (_editing?.gstin ?? '') !=
          _gstin.text.trim().replaceAll(' ', '').toUpperCase(),
      pan: _pan.text,
      clearPan: _pan.text.trim().isEmpty,
      billingAddress: billing,
      clearBillingAddress: billing.trim().isEmpty,
      shippingAddress: _sameShipping ? billing : _shipping.text,
      clearShippingAddress: (_sameShipping ? billing : _shipping.text)
          .trim()
          .isEmpty,
      openingBalance: _openingToCollect ? opening : -opening,
      creditPeriodDays: int.tryParse(_creditDays.text.trim()),
      clearCreditPeriod: _creditDays.text.trim().isEmpty,
      creditLimit: double.tryParse(_creditLimit.text.trim()),
      clearCreditLimit: _creditLimit.text.trim().isEmpty,
      email: _email.text,
      clearEmail: _email.text.trim().isEmpty,
      notes: _notes.text,
      clearNotes: _notes.text.trim().isEmpty,
      category: _category,
      clearCategory: _category == null,
      // Keeps values of fields the shop has since removed.
      customFields: {
        ...?_editing?.customFields,
        for (final entry in _customFields.entries) entry.key: entry.value.text,
      },
    );
    setState(() => _saving = true);
    try {
      final saved = await DatabaseHelper.instance.saveParty(draft);
      if (!mounted) return;
      Navigator.pop(context, saved);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ArgumentError ? '${error.message}' : friendlyError(error),
          ),
        ),
      );
    }
  }

  String? _required(String? value) =>
      (value?.trim().length ?? 0) < 2 ? 'Enter at least 2 characters' : null;

  String? _phoneCheck(String? value) {
    final digits = value?.replaceAll(RegExp(r'[^0-9]'), '') ?? '';
    if (digits.isEmpty) return null;
    return digits.length < 10 ? 'Enter a valid mobile number' : null;
  }

  String? _gstinCheck(String? value) {
    final text = value?.trim().replaceAll(' ', '').toUpperCase() ?? '';
    if (text.isEmpty) return null;
    return RegExp(r'^[0-9]{2}[A-Z0-9]{13}$').hasMatch(text)
        ? null
        : 'GSTIN has 15 letters and digits';
  }

  String? _panCheck(String? value) {
    final text = value?.trim().toUpperCase() ?? '';
    if (text.isEmpty) return null;
    return RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(text)
        ? null
        : 'PAN looks like ABCDE1234F';
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.md);
    const money = TextInputType.numberWithOptions(decimal: true);
    final moneyFormat = [
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Scaffold(
        backgroundColor: AppColors.surfaceOf(context),
        appBar: AppBar(
          title: Text(_editing == null ? 'Create Party' : 'Edit Party'),
        ),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            children: [
              SegmentedButton<String>(
                key: const ValueKey('party-type'),
                segments: [
                  for (final type in PartyType.values)
                    ButtonSegment(
                      value: type,
                      label: Text(PartyType.label(type)),
                    ),
                ],
                selected: {_type},
                // Fixed once saved: bills and purchases are linked to it.
                // Staff who buy add suppliers only.
                onSelectionChanged:
                    _editing == null &&
                        (DatabaseHelper.instance.isAdminMutationAllowed
                                ?.call() ??
                            true)
                    ? (value) => _setType(value.single)
                    : null,
              ),
              gap,
              TextFormField(
                key: const ValueKey('party-name'),
                controller: _name,
                autofocus: _editing == null,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Party Name *'),
                validator: _required,
              ),
              gap,
              TextFormField(
                key: const ValueKey('party-phone'),
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Mobile Number'),
                validator: _phoneCheck,
              ),
              if (_settings.categories.isNotEmpty) ...[
                gap,
                DropdownButtonFormField<String?>(
                  key: const ValueKey('party-category'),
                  initialValue: _settings.categories.contains(_category)
                      ? _category
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Party Category',
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('None')),
                    for (final name in _settings.categories)
                      DropdownMenuItem(value: name, child: Text(name)),
                  ],
                  onChanged: (value) => setState(() => _category = value),
                ),
              ],
              const _FormSection('GST & address'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('party-gstin'),
                      controller: _gstin,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'GSTIN'),
                      validator: _gstinCheck,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('party-pan'),
                      controller: _pan,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'PAN'),
                      validator: _panCheck,
                    ),
                  ),
                ],
              ),
              gap,
              TextFormField(
                key: const ValueKey('party-billing-address'),
                controller: _billing,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Billing Address'),
              ),
              CheckboxListTile(
                key: const ValueKey('party-same-shipping'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Shipping address same as billing'),
                value: _sameShipping,
                onChanged: (value) => setState(() => _sameShipping = value!),
              ),
              if (!_sameShipping)
                TextFormField(
                  key: const ValueKey('party-shipping-address'),
                  controller: _shipping,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Shipping Address',
                  ),
                ),
              const _FormSection('Balance & credit'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('party-opening-balance'),
                      controller: _opening,
                      keyboardType: money,
                      inputFormatters: moneyFormat,
                      decoration: const InputDecoration(
                        labelText: 'Opening Balance',
                        prefixText: '₹ ',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  SegmentedButton<bool>(
                    key: const ValueKey('party-opening-direction'),
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: true, label: Text('To Collect')),
                      ButtonSegment(value: false, label: Text('To Pay')),
                    ],
                    selected: {_openingToCollect},
                    onSelectionChanged: (value) =>
                        setState(() => _openingToCollect = value.single),
                  ),
                ],
              ),
              gap,
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('party-credit-days'),
                      controller: _creditDays,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Credit Period',
                        suffixText: 'days',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('party-credit-limit'),
                      controller: _creditLimit,
                      keyboardType: money,
                      inputFormatters: moneyFormat,
                      decoration: const InputDecoration(
                        labelText: 'Credit Limit',
                        prefixText: '₹ ',
                      ),
                    ),
                  ),
                ],
              ),
              const _FormSection('More'),
              TextFormField(
                key: const ValueKey('party-email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              gap,
              TextFormField(
                key: const ValueKey('party-notes'),
                controller: _notes,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Notes'),
              ),
              for (final field in _settings.customFields)
                if (_customFields[field.id] case final controller?) ...[
                  gap,
                  TextFormField(
                    key: ValueKey('party-custom-${field.id}'),
                    controller: controller,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(labelText: field.name),
                  ),
                ],
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: FilledButton(
              key: const ValueKey('party-save'),
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: Text(_saving ? 'Saving…' : 'Save Party'),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  final String title;

  const _FormSection(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.sm),
      child: Text(
        title.toUpperCase(),
        style: AppText.caption.copyWith(
          color: AppColors.secondaryLabelOf(context),
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
