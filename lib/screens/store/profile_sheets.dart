part of '../store_screen.dart';

class _ShopProfileSheet extends StatefulWidget {
  final ShopProfile profile;
  final Future<void> Function(ShopProfile) onSave;

  const _ShopProfileSheet({required this.profile, required this.onSave});

  @override
  State<_ShopProfileSheet> createState() => _ShopProfileSheetState();
}

class _ShopProfileSheetState extends State<_ShopProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _gstinCtrl;
  late final TextEditingController _addressCtrl;
  late String _gstScheme;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _nameCtrl = TextEditingController(text: profile.name);
    _phoneCtrl = TextEditingController(text: profile.phone ?? '');
    _emailCtrl = TextEditingController(text: profile.email ?? '');
    _gstinCtrl = TextEditingController(text: profile.gstin ?? '');
    _addressCtrl = TextEditingController(text: profile.address ?? '');
    _gstScheme = profile.gstScheme;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _gstinCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    if (_gstScheme != GstScheme.unregistered &&
        _cleanOptional(_gstinCtrl.text) == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.storeGstinRequired)));
      return;
    }
    final current = widget.profile;
    final result = ShopProfile(
      id: current.id,
      uuid: current.uuid,
      name: _nameCtrl.text.trim(),
      phone: _cleanOptional(_phoneCtrl.text),
      email: _cleanOptional(_emailCtrl.text),
      gstin: _cleanOptional(_gstinCtrl.text)?.toUpperCase(),
      address: _cleanOptional(_addressCtrl.text),
      gstScheme: _gstScheme,
      createdAt: current.createdAt,
      updatedAt: current.updatedAt,
    );
    setState(() => _saving = true);
    try {
      await widget.onSave(result);
      if (mounted) Navigator.pop(context, result);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _SettingsSheetFrame(
      title: l10n.storeShopProfile,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nameCtrl,
              autofocus: widget.profile.name.isEmpty,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: '${l10n.shopName} *',
                prefixIcon: const Icon(Icons.storefront_outlined, size: 18),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? l10n.required : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.bsShopPhone,
                prefixIcon: const Icon(Icons.phone_outlined, size: 18),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: l10n.bsShopEmail,
                prefixIcon: const Icon(Icons.email_outlined, size: 18),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return null;
                return email.contains('@') ? null : l10n.storeInvalidEmail;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _gstinCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'GSTIN',
                prefixIcon: Icon(Icons.receipt_long_outlined, size: 18),
              ),
              onChanged: (value) {
                final hasGstin = _cleanOptional(value) != null;
                setState(() {
                  if (!hasGstin) _gstScheme = GstScheme.unregistered;
                });
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _addressCtrl,
              minLines: 2,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.bsShopAddress,
                prefixIcon: const Icon(Icons.location_on_outlined, size: 18),
              ),
            ),
            const SizedBox(height: 8),
            Builder(
              builder: (context) {
                final hasGstin = _cleanOptional(_gstinCtrl.text) != null;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: GstScheme.regular,
                          label: _OneLine(l10n.storeGstRegular),
                        ),
                        ButtonSegment(
                          value: GstScheme.composition,
                          label: _OneLine(l10n.storeGstComposition),
                        ),
                        ButtonSegment(
                          value: GstScheme.unregistered,
                          label: _OneLine(l10n.storeGstUnregistered),
                        ),
                      ],
                      selected: {_gstScheme},
                      showSelectedIcon: false,
                      onSelectionChanged: (value) {
                        final scheme = value.first;
                        if (scheme != GstScheme.unregistered && !hasGstin) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.storeGstinFirst)),
                          );
                          return;
                        }
                        setState(() => _gstScheme = scheme);
                      },
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(switch (_gstScheme) {
                      GstScheme.regular => l10n.storeGstRegularHint,
                      GstScheme.composition => l10n.storeGstCompositionHint,
                      _ => l10n.storeGstUnregisteredHint,
                    }, style: AppText.caption),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            TestKeys.tag(
              TestKeys.saveBtn,
              FilledButton(
                onPressed: _saving ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(l10n.storeSaveShop),
              ),
              button: true,
            ),
          ],
        ),
      ),
    );
  }
}
