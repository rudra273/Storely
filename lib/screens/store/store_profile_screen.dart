import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../db/database_helper.dart';
import '../../l10n/l10n.dart';
import '../../models/gst_states.dart';
import '../../models/shop_profile.dart';
import '../store_screen.dart' show MyBusinessSection, openBusinesses;
import '../../theme/app_theme.dart';
import '../../utils/test_keys.dart';

final _gstinPattern = RegExp(
  r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$',
);
final _panPattern = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');

/// Industry keys stored on the profile; labels come from l10n.
const storeIndustries = [
  'grocery',
  'electronics',
  'mobile',
  'hardware',
  'clothing',
  'footwear',
  'pharmacy',
  'cosmetics',
  'stationery',
  'furniture',
  'food',
  'jewellery',
  'auto',
  'other',
];

String storeIndustryLabel(AppLocalizations l10n, String key) => switch (key) {
  'grocery' => l10n.indGrocery,
  'electronics' => l10n.indElectronics,
  'mobile' => l10n.indMobile,
  'hardware' => l10n.indHardware,
  'clothing' => l10n.indClothing,
  'footwear' => l10n.indFootwear,
  'pharmacy' => l10n.indPharmacy,
  'cosmetics' => l10n.indCosmetics,
  'stationery' => l10n.indStationery,
  'furniture' => l10n.indFurniture,
  'food' => l10n.indFood,
  'jewellery' => l10n.indJewellery,
  'auto' => l10n.indAuto,
  'other' => l10n.indOther,
  _ => key,
};

String _businessTypeLabel(AppLocalizations l10n, String type) => switch (type) {
  BusinessType.retailer => l10n.btRetailer,
  BusinessType.wholesaler => l10n.btWholesaler,
  BusinessType.distributor => l10n.btDistributor,
  BusinessType.manufacturer => l10n.btManufacturer,
  _ => l10n.btServices,
};

/// Full-page store profile: identity, contact, tax, address and business
/// details. Pops `true` once saved.
class StoreProfileScreen extends StatefulWidget {
  final ShopProfile profile;
  final SettingsEditBaseline baseline;

  const StoreProfileScreen({
    super.key,
    required this.profile,
    required this.baseline,
  });

  @override
  State<StoreProfileScreen> createState() => _StoreProfileScreenState();
}

class _DetailRow {
  final TextEditingController name;
  final TextEditingController value;

  _DetailRow(String name, String value)
    : name = TextEditingController(text: name),
      value = TextEditingController(text: value);

  void dispose() {
    name.dispose();
    value.dispose();
  }
}

class _StoreProfileScreenState extends State<StoreProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _gstin;
  late final TextEditingController _pan;
  late final TextEditingController _street;
  late final TextEditingController _city;
  late final TextEditingController _pincode;
  final List<_DetailRow> _details = [];
  late String _gstScheme;
  String? _stateCode;
  late Set<String> _businessTypes;
  String? _industry;
  late bool _tds;
  late bool _tcs;

  String? _savedLogo;
  String? _logo;
  bool _logoLoaded = false;
  bool _saving = false;
  late ShopProfile _initial;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _name = TextEditingController(text: p.name);
    _phone = TextEditingController(text: p.phone ?? '');
    _email = TextEditingController(text: p.email ?? '');
    _gstin = TextEditingController(text: p.gstin ?? '');
    _pan = TextEditingController(text: p.pan ?? '');
    _street = TextEditingController(text: p.address ?? '');
    _city = TextEditingController(text: p.city ?? '');
    _pincode = TextEditingController(text: p.pincode ?? '');
    for (final d in p.extraDetails) {
      _details.add(_DetailRow(d.name, d.value));
    }
    _gstScheme = p.gstScheme;
    _stateCode = p.stateCode;
    _businessTypes = p.businessTypes.toSet();
    _industry = storeIndustries.contains(p.industryType)
        ? p.industryType
        : null;
    _tds = p.tdsEnabled;
    _tcs = p.tcsEnabled;
    _initial = _build();
    _loadLogo();
  }

  Future<void> _loadLogo() async {
    final settings = await DatabaseHelper.instance.getBillSettings();
    if (!mounted) return;
    setState(() {
      _savedLogo = settings.shopLogoBase64;
      _logo = _savedLogo;
      _logoLoaded = true;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _email,
      _gstin,
      _pan,
      _street,
      _city,
      _pincode,
    ]) {
      c.dispose();
    }
    for (final row in _details) {
      row.dispose();
    }
    super.dispose();
  }

  String? _clean(String text) {
    final t = text.trim();
    return t.isEmpty ? null : t;
  }

  String get _gstinText =>
      _gstin.text.replaceAll(RegExp(r'\s+'), '').toUpperCase();

  ShopProfile _build() {
    final current = widget.profile;
    return ShopProfile(
      id: current.id,
      uuid: current.uuid,
      name: _name.text.trim(),
      phone: _clean(_phone.text),
      email: _clean(_email.text),
      gstin: _clean(_gstinText),
      pan: _clean(_pan.text),
      address: _clean(_street.text),
      city: _clean(_city.text),
      stateCode: _stateCode,
      pincode: _clean(_pincode.text),
      businessTypes: _businessTypes.toList(),
      industryType: _industry,
      tdsEnabled: _tds,
      tcsEnabled: _tcs,
      extraDetails: [
        for (final row in _details)
          ShopExtraDetail(row.name.text, row.value.text),
      ],
      gstScheme: _gstScheme,
      createdAt: current.createdAt,
      updatedAt: current.updatedAt,
    );
  }

  bool get _isDirty =>
      !mapEquals(_build().toMap(), _initial.toMap()) || _logo != _savedLogo;

  void _onGstinChanged(String value) {
    final gstin = _gstinText;
    setState(() {
      if (gstin.isEmpty) _gstScheme = GstScheme.unregistered;
      if (_gstinPattern.hasMatch(gstin)) {
        // A GSTIN carries the state code and the PAN; fill the blanks.
        final code = gstStateCode(gstin);
        if (_stateCode == null && gstStateNames.containsKey(code)) {
          _stateCode = code;
        }
        if (_pan.text.trim().isEmpty) {
          _pan.text = gstin.substring(2, 12);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(context.l10n.spPanFromGstin)),
            );
        }
      }
    });
  }

  Future<void> _pickLogo() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final bytes = picked?.files.single.bytes;
    if (bytes == null || bytes.isEmpty || !mounted) return;
    if (bytes.length > 400 * 1024) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.bsImageTooLarge)));
      return;
    }
    setState(() => _logo = base64Encode(bytes));
  }

  Future<void> _logoMenu() async {
    if (_logo == null) return _pickLogo();
    final l10n = context.l10n;
    final remove = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: Text(l10n.spChangeLogo),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.spRemoveLogo),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (!mounted || remove == null) return;
    if (remove) {
      setState(() => _logo = null);
    } else {
      await _pickLogo();
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = context.l10n;
    if (!_formKey.currentState!.validate()) return;
    if (_gstScheme != GstScheme.unregistered && _gstinText.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.storeGstinRequired)));
      return;
    }
    final profile = _build();
    setState(() => _saving = true);
    try {
      await DatabaseHelper.instance.saveShopProfile(
        profile,
        baseline: widget.baseline,
        logo: _logo == _savedLogo ? null : (base64: _logo),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.spSaved)));
      _initial = profile;
      _savedLogo = _logo;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmLeave() async {
    final l10n = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.spDiscardTitle),
        content: Text(l10n.spDiscardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.spKeepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.spDiscard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dark = AppColors.isDark(context);
    return PopScope(
      // Typing does not rebuild the page, so decide on back, not in build.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _saving) return;
        if (_isDirty) {
          _confirmLeave();
        } else {
          Navigator.of(context).pop(false);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.backgroundOf(context),
        appBar: AppBar(
          backgroundColor: AppColors.surfaceOf(context),
          foregroundColor: AppColors.labelOf(context),
          systemOverlayStyle: dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            l10n.storeShopProfile,
            style: AppText.title.copyWith(color: AppColors.labelOf(context)),
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            key: const ValueKey('store-profile-list'),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            children: [
              MyBusinessSection(
                name: widget.profile.name,
                onOpen: () => openBusinesses(context),
                onAdd: () => openBusinesses(context, add: true),
              ),
              const SizedBox(height: AppSpacing.lg),
              _identityCard(l10n),
              _Section(
                title: l10n.spContact,
                children: [
                  TextFormField(
                    key: const ValueKey('store-profile-phone'),
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: l10n.bsShopPhone,
                      prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                    ),
                  ),
                  TextFormField(
                    key: const ValueKey('store-profile-email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: l10n.bsShopEmail,
                      prefixIcon: const Icon(Icons.email_outlined, size: 18),
                    ),
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (email.isEmpty) return null;
                      return email.contains('@')
                          ? null
                          : l10n.storeInvalidEmail;
                    },
                  ),
                ],
              ),
              _Section(title: l10n.spTax, children: _taxFields(l10n)),
              _Section(
                title: l10n.spAddress,
                children: [
                  TextFormField(
                    key: const ValueKey('store-profile-street'),
                    controller: _street,
                    minLines: 1,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.spStreet,
                      prefixIcon: const Icon(
                        Icons.location_on_outlined,
                        size: 18,
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const ValueKey('store-profile-city'),
                          controller: _city,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(labelText: l10n.spCity),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: TextFormField(
                          key: const ValueKey('store-profile-pincode'),
                          controller: _pincode,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          decoration: InputDecoration(
                            labelText: l10n.spPincode,
                          ),
                          validator: (value) {
                            final pin = value?.trim() ?? '';
                            return pin.isEmpty || pin.length == 6
                                ? null
                                : l10n.spInvalidPincode;
                          },
                        ),
                      ),
                    ],
                  ),
                  DropdownButtonFormField<String?>(
                    key: const ValueKey('store-profile-state'),
                    initialValue: _stateCode,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.spState),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l10n.spIndustryNone),
                      ),
                      for (final entry in gstStateNames.entries)
                        // Same list as the web: no retired or special codes.
                        if (!const {'25', '28', '99'}.contains(entry.key) ||
                            entry.key == _stateCode)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(
                              entry.value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                    ],
                    onChanged: (value) => setState(() => _stateCode = value),
                  ),
                ],
              ),
              _Section(
                title: l10n.spBusiness,
                children: [
                  Text(l10n.spBusinessType, style: AppText.label),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final type in BusinessType.values)
                        FilterChip(
                          key: ValueKey('store-profile-type-$type'),
                          label: Text(_businessTypeLabel(l10n, type)),
                          selected: _businessTypes.contains(type),
                          onSelected: (on) => setState(() {
                            on
                                ? _businessTypes.add(type)
                                : _businessTypes.remove(type);
                          }),
                        ),
                    ],
                  ),
                  DropdownButtonFormField<String?>(
                    key: const ValueKey('store-profile-industry'),
                    initialValue: _industry,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.spIndustry),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l10n.spIndustryNone),
                      ),
                      for (final key in storeIndustries)
                        DropdownMenuItem(
                          value: key,
                          child: Text(storeIndustryLabel(l10n, key)),
                        ),
                    ],
                    onChanged: (value) => setState(() => _industry = value),
                  ),
                ],
              ),
              _Section(
                title: l10n.spTdsTcs,
                caption: l10n.spTdsTcsHint,
                children: [
                  SwitchListTile(
                    key: const ValueKey('store-profile-tds'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.spTds, style: AppText.body),
                    value: _tds,
                    onChanged: (on) => setState(() => _tds = on),
                  ),
                  SwitchListTile(
                    key: const ValueKey('store-profile-tcs'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.spTcs, style: AppText.body),
                    value: _tcs,
                    onChanged: (on) => setState(() => _tcs = on),
                  ),
                ],
              ),
              _Section(
                title: l10n.spMoreDetails,
                caption: l10n.spMoreDetailsHint,
                children: [
                  for (var i = 0; i < _details.length; i++) _detailRow(l10n, i),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('store-profile-add-detail'),
                      onPressed: () =>
                          setState(() => _details.add(_DetailRow('', ''))),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.spAddDetail),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              border: Border(
                top: BorderSide(color: AppColors.cardBorderOf(context)),
              ),
            ),
            child: TestKeys.tag(
              TestKeys.saveBtn,
              FilledButton(
                key: const ValueKey('store-profile-save'),
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(l10n.storeSaveShop),
              ),
              button: true,
            ),
          ),
        ),
      ),
    );
  }

  Widget _identityCard(AppLocalizations l10n) {
    final logo = _logo;
    final ink = AppColors.labelOf(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: logo == null ? l10n.spUploadLogo : l10n.spChangeLogo,
            child: InkWell(
              key: const ValueKey('store-profile-logo'),
              onTap: _logoLoaded ? _logoMenu : null,
              borderRadius: AppRadius.mdRadius,
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: AppColors.backgroundOf(context),
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(color: AppColors.cardBorderOf(context)),
                ),
                clipBehavior: Clip.antiAlias,
                child: logo != null
                    ? Image.memory(
                        base64Decode(logo),
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image_outlined),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            color: AppColors.tintOf(context),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.spLogo,
                            style: AppText.caption.copyWith(color: ink),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: TextFormField(
              key: const ValueKey('store-profile-name'),
              controller: _name,
              autofocus: widget.profile.name.isEmpty,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: '${l10n.shopName} *'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? l10n.required : null,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _taxFields(AppLocalizations l10n) {
    final hasGstin = _gstinText.isNotEmpty;
    return [
      TextFormField(
        key: const ValueKey('store-profile-gstin'),
        controller: _gstin,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(
          labelText: 'GSTIN',
          prefixIcon: Icon(Icons.receipt_long_outlined, size: 18),
        ),
        validator: (_) {
          final gstin = _gstinText;
          return gstin.isEmpty || _gstinPattern.hasMatch(gstin)
              ? null
              : l10n.spInvalidGstin;
        },
        onChanged: _onGstinChanged,
      ),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          for (final (scheme, label) in [
            (GstScheme.regular, l10n.storeGstRegular),
            (GstScheme.composition, l10n.storeGstComposition),
            (GstScheme.unregistered, l10n.storeGstUnregistered),
          ])
            ChoiceChip(
              key: ValueKey('store-profile-scheme-$scheme'),
              label: Text(label),
              selected: _gstScheme == scheme,
              showCheckmark: false,
              onSelected: (_) {
                if (scheme != GstScheme.unregistered && !hasGstin) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l10n.storeGstinFirst)));
                  return;
                }
                setState(() => _gstScheme = scheme);
              },
            ),
        ],
      ),
      Text(switch (_gstScheme) {
        GstScheme.regular => l10n.storeGstRegularHint,
        GstScheme.composition => l10n.storeGstCompositionHint,
        _ => l10n.storeGstUnregisteredHint,
      }, style: AppText.caption),
      TextFormField(
        key: const ValueKey('store-profile-pan'),
        controller: _pan,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: [LengthLimitingTextInputFormatter(10)],
        decoration: InputDecoration(
          labelText: l10n.spPan,
          prefixIcon: const Icon(Icons.badge_outlined, size: 18),
        ),
        validator: (value) {
          final pan = (value ?? '').trim().toUpperCase();
          return pan.isEmpty || _panPattern.hasMatch(pan)
              ? null
              : l10n.spInvalidPan;
        },
      ),
    ];
  }

  Widget _detailRow(AppLocalizations l10n, int index) {
    final row = _details[index];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            key: ValueKey('store-profile-detail-name-$index'),
            controller: row.name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l10n.spDetailName),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: TextFormField(
            key: ValueKey('store-profile-detail-value-$index'),
            controller: row.value,
            decoration: InputDecoration(labelText: l10n.spDetailValue),
          ),
        ),
        IconButton(
          key: ValueKey('store-profile-detail-remove-$index'),
          tooltip: l10n.spRemoveDetail,
          onPressed: () => setState(() => _details.removeAt(index).dispose()),
          icon: const Icon(Icons.close, size: 20),
        ),
      ],
    );
  }
}

/// A titled card holding one group of fields, spaced evenly.
class _Section extends StatelessWidget {
  final String title;
  final String? caption;
  final List<Widget> children;

  const _Section({required this.title, this.caption, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: title),
          if (caption != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(caption!, style: AppText.caption),
          ],
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            // Switch rows paint their ripple on the nearest Material.
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.md),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
