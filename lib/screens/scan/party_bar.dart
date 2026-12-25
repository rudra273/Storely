part of '../scan_screen.dart';

/// Label shown when no customer is picked: billing never waits for one.
const walkInPartyLabel = 'Walk-in / Cash';

/// Compact, always-visible party bar at the top of Create Bill.
/// Defaults to walk-in; tapping picks, searches or adds a party.
class _PartyBar extends StatelessWidget {
  final String name;
  final String phone;
  final VoidCallback onTap;

  const _PartyBar({
    required this.name,
    required this.phone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isWalkIn = name.trim().isEmpty;
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final hasPhone = digits.length > 2;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        0,
      ),
      child: AppCard(
        key: const ValueKey('bill-party-bar'),
        onTap: onTap,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 10,
        ),
        child: Row(
          children: [
            AppIconTile(
              icon: isWalkIn
                  ? Icons.storefront_outlined
                  : Icons.person_outline_rounded,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n.searchOrAddParty,
                    style: AppText.footnote.copyWith(
                      color: AppColors.secondaryLabelOf(context),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    isWalkIn ? context.l10n.walkInCash : name.trim(),
                    key: const ValueKey('bill-party-name'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.headline.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                  if (!isWalkIn && hasPhone)
                    Text(
                      phone.trim(),
                      style: AppText.footnote.copyWith(
                        color: AppColors.secondaryLabelOf(context),
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.tertiaryLabelOf(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Checkout raw fields for a walk-in sale (what the checkout form starts with).
Map<String, dynamic> _walkInPartyFields() => {
  'partyId': null,
  'name': '',
  'phone': '+91 ',
  'gstin': '',
  'legal': '',
  'trade': '',
  'address': '',
  'state': '',
  'billType': Bill.typeB2c,
};

/// Checkout raw fields for a saved [customer].
Map<String, dynamic> _customerPartyFields(PartySummary customer) => {
  'partyId': customer.party.id,
  'name': customer.party.name,
  'phone': _formatCheckoutCustomerPhoneInput(customer.party.phone),
  'gstin': customer.party.gstin ?? '',
  'legal': customer.party.gstLegalName ?? '',
  'trade': customer.party.gstTradeName ?? '',
  'address': customer.party.billingAddress ?? '',
  'state': customer.party.placeOfSupplyStateCode ?? '',
  'billType': customer.party.gstin != null ? Bill.typeB2b : Bill.typeB2c,
};

/// A saved party to tap: name, phone and balance.
class _PartyTile extends StatelessWidget {
  final PartySummary party;
  final VoidCallback? onTap;

  const _PartyTile({super.key, required this.party, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.person_outline_rounded),
    title: Text(party.party.name),
    subtitle: party.party.phone == null ? null : Text(party.party.phone!),
    trailing: Text(
      rupees(party.balance),
      semanticsLabel:
          '${context.l10n.billPartyBalance} ${rupees(party.balance)}',
    ),
    onTap: onTap,
  );
}

/// Shown when no saved party has this name. Nothing is made until it is
/// tapped.
class _CreatePartyTile extends StatelessWidget {
  final String name;

  /// Staff cannot save parties: the name then goes on this bill only.
  final bool canSave;
  final VoidCallback? onTap;

  const _CreatePartyTile({
    super.key,
    required this.name,
    required this.canSave,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.person_add_alt_1_outlined),
    title: Text(
      canSave
          ? context.l10n.partyCreate(name)
          : context.l10n.partyUseName(name),
    ),
    onTap: onTap,
  );
}

/// Pick a saved customer, search, add a new one (name + phone, saved with the
/// bill), or go back to walk-in. Pops the checkout raw fields to apply.
class _PartyPickerSheet extends StatefulWidget {
  final Future<List<PartySummary>> Function(String) searchCustomers;
  final String currentName;

  /// Makes a party with this name and returns its checkout raw fields.
  final Future<Map<String, dynamic>> Function(String) createParty;

  /// Whether [createParty] saves the party (staff cannot).
  final bool canSave;
  final String initialSearch;

  const _PartyPickerSheet({
    required this.searchCustomers,
    required this.currentName,
    required this.createParty,
    required this.canSave,
    this.initialSearch = '',
  });

  @override
  State<_PartyPickerSheet> createState() => _PartyPickerSheetState();
}

class _PartyPickerSheetState extends State<_PartyPickerSheet> {
  late final _searchController = TextEditingController(
    text: widget.initialSearch,
  );
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController(text: '+91 ');
  late Future<List<PartySummary>> _matches;
  bool _adding = false;
  bool _creating = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _matches = widget.searchCustomers(widget.initialSearch);
    _searchController.addListener(_search);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _search() {
    setState(() {
      _matches = widget.searchCustomers(_searchController.text.trim());
    });
  }

  /// A name is saved at once. A phone number still needs a name.
  Future<void> _create(String query) async {
    if (!RegExp(r'\p{L}', unicode: true).hasMatch(query)) {
      return _startAdding();
    }
    setState(() => _creating = true);
    try {
      final fields = await widget.createParty(query);
      if (mounted) Navigator.pop(context, fields);
    } catch (error, stack) {
      AppLog.error('Create party', error.runtimeType, stack);
      if (!mounted) return;
      setState(() => _creating = false);
      // The form says what is missing.
      _startAdding();
    }
  }

  void _startAdding() {
    final query = _searchController.text.trim();
    final digits = query.replaceAll(RegExp(r'[^0-9]'), '');
    setState(() {
      _adding = true;
      if (digits.length >= 10 && digits.length == query.length) {
        _phoneController.text = _formatCheckoutCustomerPhoneInput(digits);
      } else if (query.isNotEmpty) {
        _nameController.text = query;
      }
    });
  }

  void _submitNew() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = context.l10n.billNameRequired);
      return;
    }
    Navigator.pop(context, {
      ..._walkInPartyFields(),
      'name': name,
      'phone': _phoneController.text,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.searchOrAddParty, style: AppText.title),
          const SizedBox(height: AppSpacing.md),
          if (_adding) ...[
            TextField(
              key: const ValueKey('party-new-name'),
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.customerName,
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('party-new-phone'),
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: l10n.billPartyPhone),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _adding = false),
                    child: Text(l10n.billBack),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('party-new-save'),
                    onPressed: _submitNew,
                    child: Text(l10n.billUseForThisBill),
                  ),
                ),
              ],
            ),
          ] else ...[
            TextField(
              key: const ValueKey('party-search'),
              controller: _searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: l10n.searchOrAddParty,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              key: const ValueKey('party-walk-in'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.storefront_outlined),
              title: Text(l10n.walkInCash),
              trailing: widget.currentName.trim().isEmpty
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.pop(context, _walkInPartyFields()),
            ),
            ListTile(
              key: const ValueKey('party-add-new'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_add_alt_1_outlined),
              title: Text(l10n.billAddNewParty),
              onTap: _startAdding,
            ),
            const Divider(),
            Flexible(
              child: FutureBuilder<List<PartySummary>>(
                future: _matches,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const LinearProgressIndicator();
                  }
                  final matches = snapshot.data ?? const [];
                  final query = Party.cleanText(_searchController.text);
                  if (!snapshot.hasError && matches.isEmpty && query != null) {
                    return SingleChildScrollView(
                      child: _CreatePartyTile(
                        key: const ValueKey('party-create-typed'),
                        name: query,
                        canSave: widget.canSave,
                        onTap: _creating ? null : () => _create(query),
                      ),
                    );
                  }
                  if (snapshot.hasError || matches.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(
                        snapshot.hasError
                            ? l10n.billSearchFailed
                            : l10n.billNoPartyMatches,
                        style: AppText.caption,
                      ),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: matches.length,
                    itemBuilder: (_, index) {
                      final customer = matches[index];
                      return _PartyTile(
                        key: ValueKey('party-customer-${customer.party.uuid}'),
                        party: customer,
                        onTap: () => Navigator.pop(
                          context,
                          _customerPartyFields(customer),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
