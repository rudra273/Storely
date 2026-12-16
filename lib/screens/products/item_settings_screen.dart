part of '../products_screen.dart';

/// Shop-wide item settings: pricing and tracking switches, category GST,
/// and the item masters (godowns, labels, units).
class ItemSettingsScreen extends StatefulWidget {
  const ItemSettingsScreen({super.key});

  @override
  State<ItemSettingsScreen> createState() => _ItemSettingsScreenState();
}

class _ItemSettingsScreenState extends State<ItemSettingsScreen> {
  ItemSettings _settings = const ItemSettings();
  List<String> _categories = const [];
  Map<String, CategoryPricingSettings> _categoryTax = const {};
  bool _loading = true;
  bool _savingTax = false;
  GlobalPricingSettings _pricing = const GlobalPricingSettings();
  String _defaultBillTaxMode = BillSettings.taxModeInclusive;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = DatabaseHelper.instance;
    try {
      final settings = await db.getItemSettings();
      final pricing = await db.getGlobalPricingSettings();
      final billSettings = await db.getBillSettings();
      final categories = await db.getCategories();
      final categoryTax = <String, CategoryPricingSettings>{};
      for (final name in categories) {
        final pricing = await db.getCategoryPricing(name);
        if (pricing != null) categoryTax[name] = pricing;
      }
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _pricing = pricing;
        _defaultBillTaxMode = billSettings.defaultTaxMode;
        _categories = categories;
        _categoryTax = categoryTax;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showSnack('Could not load item settings: ${friendlyError(error)}');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Saves [next] at once; on failure the switch flips back.
  Future<void> _update(ItemSettings next) async {
    final previous = _settings;
    setState(() => _settings = next);
    try {
      await DatabaseHelper.instance.saveItemSettings(next);
    } catch (error) {
      if (!mounted) return;
      setState(() => _settings = previous);
      _showSnack('Could not save: ${friendlyError(error)}');
    }
  }

  Future<void> _renameSerial() async {
    final label = await showDialog<String>(
      context: context,
      builder: (_) => _SerialLabelDialog(initial: _settings.serialLabel),
    );
    if (label == null || label == _settings.serialLabel || !mounted) return;
    await _update(_settings.copyWith(serialLabel: label));
  }

  Future<void> _saveTaxDefaults({double? defaultRate, String? taxMode}) async {
    if (!_canEdit || _savingTax) return;
    setState(() => _savingTax = true);
    final db = DatabaseHelper.instance;
    try {
      final baseline = await db.captureSettingsEditBaseline();
      if (defaultRate != null) {
        final settings = await db.getGlobalPricingSettings();
        await db.saveGlobalPricingSettings(
          settings.copyWith(defaultGstPercent: defaultRate),
          baseline: baseline,
        );
      } else if (taxMode != null) {
        final settings = await db.getBillSettings();
        await db.saveBillSettings(
          settings.copyWith(defaultTaxMode: taxMode),
          baseline: baseline,
        );
      }
      if (!mounted) return;
      setState(() {
        _pricing = _pricing.copyWith(defaultGstPercent: defaultRate);
        _defaultBillTaxMode = taxMode ?? _defaultBillTaxMode;
      });
    } catch (error) {
      if (mounted) _showSnack('Could not save: ${friendlyError(error)}');
    } finally {
      if (mounted) setState(() => _savingTax = false);
    }
  }

  Future<void> _editCategoryTax(String name) async {
    final current = _categoryTax[name] ?? CategoryPricingSettings(name: name);
    final result = await showModalBottomSheet<CategoryPricingSettings>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CategoryGstSheet(settings: current),
    );
    if (result == null || !mounted) return;
    final db = DatabaseHelper.instance;
    try {
      await db.saveCategoryPricing(result);
      if (!mounted) return;
      setState(() => _categoryTax = {..._categoryTax, name: result});
      if (result.hasTaxDefault) await _offerApplyToItems(name, result);
    } catch (error) {
      if (mounted) _showSnack('Could not save: ${friendlyError(error)}');
    }
  }

  /// Category GST only fills new items; existing items change only when the
  /// owner says so. Issued bills are never touched.
  Future<void> _offerApplyToItems(
    String category,
    CategoryPricingSettings pricing,
  ) async {
    final db = DatabaseHelper.instance;
    final ids = await db.getProductIdsInCategory(category);
    if (ids.isEmpty || !mounted) return;
    final tax = _categoryTaxSelection(pricing);
    final apply = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Also update existing items?'),
        content: Text(
          'Set ${tax.label} on ${ids.length} item${ids.length == 1 ? '' : 's'} '
          'in $category. Bills already issued keep their GST.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('category-tax-new-only'),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('New items only'),
          ),
          FilledButton(
            key: const ValueKey('category-tax-update-items'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Update ${ids.length}'),
          ),
        ],
      ),
    );
    if (apply != true) return;
    final updated = await db.bulkSetProductTax(
      ids,
      taxType: tax.taxType,
      gstPercent: tax.gstPercent,
      cessPercent: tax.cessPercent,
    );
    if (mounted) {
      _showSnack(
        'Updated tax on $updated item${updated == 1 ? '' : 's'} in $category',
      );
    }
  }

  void _openGodowns() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const GodownsScreen()));
  }

  Future<void> _openLabels() async {
    final products = await DatabaseHelper.instance.getAllProducts();
    if (!mounted) return;
    if (products.isEmpty) {
      _showSnack('Add items first');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrSheetScreen(products: products),
      ),
    );
  }

  void _openUnits() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const _UnitsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    final l10n = context.l10n;
    final onChanged = _canEdit ? _update : null;
    return Scaffold(
      backgroundColor: AppColors.surfaceOf(context),
      appBar: AppBar(title: Text(l10n.storeTaxPricing)),
      body: _loading
          ? const AppSkeletonList()
          : ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              children: [
                const _SettingsHeader('Pricing'),
                _SettingSwitch(
                  key: const ValueKey('item-setting-wholesale'),
                  title: 'Wholesale price',
                  subtitle: 'A separate price for bulk buyers',
                  value: settings.wholesalePrice,
                  onChanged: onChanged == null
                      ? null
                      : (value) =>
                            onChanged(settings.copyWith(wholesalePrice: value)),
                ),
                _SettingSwitch(
                  key: const ValueKey('item-setting-party-price'),
                  title: 'Party-wise item price',
                  subtitle: 'Remember a price for each customer',
                  value: settings.partyWisePrice,
                  onChanged: onChanged == null
                      ? null
                      : (value) =>
                            onChanged(settings.copyWith(partyWisePrice: value)),
                ),
                const _SettingsHeader('Tax'),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        key: ValueKey(
                          'settings-default-tax-mode-$_defaultBillTaxMode',
                        ),
                        initialValue: _defaultBillTaxMode,
                        decoration: InputDecoration(
                          labelText: l10n.bsDefaultTaxMode,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: BillSettings.taxModeInclusive,
                            child: Text(l10n.bsTaxInclusive),
                          ),
                          DropdownMenuItem(
                            value: BillSettings.taxModeExclusive,
                            child: Text(l10n.bsTaxExclusive),
                          ),
                        ],
                        onChanged: _canEdit && !_savingTax
                            ? (mode) => _saveTaxDefaults(taxMode: mode)
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DropdownButtonFormField<double>(
                        key: ValueKey(
                          'settings-bill-default-gst-${_pricing.defaultGstPercent}',
                        ),
                        initialValue: _pricing.gstRegistered
                            ? _pricing.defaultGstPercent
                            : 0,
                        decoration: InputDecoration(
                          labelText: l10n.billDefaultGst,
                        ),
                        items: [
                          for (final rate in billEntryGstRates)
                            DropdownMenuItem(
                              value: rate,
                              child: Text(
                                '${rate.toString().replaceFirst(RegExp(r'\.0$'), '')}%',
                              ),
                            ),
                        ],
                        onChanged:
                            _canEdit && !_savingTax && _pricing.gstRegistered
                            ? (rate) => _saveTaxDefaults(defaultRate: rate)
                            : null,
                      ),
                    ],
                  ),
                ),
                _SettingSwitch(
                  key: const ValueKey('item-setting-category-gst'),
                  title: 'Category GST',
                  subtitle: 'New items take the GST of their category',
                  value: settings.categoryGst,
                  onChanged: onChanged == null
                      ? null
                      : (value) =>
                            onChanged(settings.copyWith(categoryGst: value)),
                ),
                if (settings.categoryGst)
                  _CategoryGstList(
                    categories: _categories,
                    categoryTax: _categoryTax,
                    onTap: _canEdit ? _editCategoryTax : null,
                  ),
                const _SettingsHeader('Tracking'),
                _SettingSwitch(
                  key: const ValueKey('item-setting-serial'),
                  title: '${settings.serialLabel} tracking',
                  subtitle: 'Track each unit by its own number',
                  value: settings.serialTracking,
                  onChanged: onChanged == null
                      ? null
                      : (value) =>
                            onChanged(settings.copyWith(serialTracking: value)),
                ),
                if (settings.serialTracking) ...[
                  ListTile(
                    key: const ValueKey('item-setting-serial-name'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    title: const Text('Name', style: AppText.body),
                    subtitle: Text(
                      'Ex: IMEI, Serial no., Chassis no.',
                      style: AppText.caption.copyWith(
                        color: AppColors.secondaryLabelOf(context),
                      ),
                    ),
                    trailing: Text(
                      settings.serialLabel,
                      style: AppText.subtitle.copyWith(
                        color: AppColors.tintOf(context),
                      ),
                    ),
                    onTap: _canEdit ? _renameSerial : null,
                  ),
                  _SettingSwitch(
                    key: const ValueKey('item-setting-serial-invoice'),
                    title: 'Show on invoice',
                    subtitle: 'Print the ${settings.serialLabel} on bills',
                    value: settings.serialOnInvoice,
                    onChanged: onChanged == null
                        ? null
                        : (value) => onChanged(
                            settings.copyWith(serialOnInvoice: value),
                          ),
                  ),
                ],
                const _SettingsHeader('Manage'),
                _SettingsLink(
                  key: const ValueKey('item-settings-godowns'),
                  icon: Icons.warehouse_outlined,
                  title: 'Godowns',
                  onTap: _openGodowns,
                ),
                _SettingsLink(
                  key: const ValueKey('item-settings-labels'),
                  icon: Icons.qr_code_2_rounded,
                  title: 'Item labels',
                  onTap: _openLabels,
                ),
                _SettingsLink(
                  key: const ValueKey('item-settings-units'),
                  icon: Icons.straighten_rounded,
                  title: 'Units',
                  onTap: _openUnits,
                ),
              ],
            ),
    );
  }
}

TaxSelection _categoryTaxSelection(CategoryPricingSettings pricing) =>
    TaxSelection(
      taxType: pricing.taxType ?? TaxType.taxable,
      gstPercent: pricing.gstPercent ?? 0,
      cessPercent: pricing.cessPercent ?? 0,
    ).normalised();

class _SettingsHeader extends StatelessWidget {
  final String title;

  const _SettingsHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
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

class _SettingSwitch extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;

  /// Null shows the switch read-only (staff).
  final ValueChanged<bool>? onChanged;

  const _SettingSwitch({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      title: Text(title, style: AppText.body),
      subtitle: Text(
        subtitle,
        style: AppText.caption.copyWith(
          color: AppColors.secondaryLabelOf(context),
        ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _SettingsLink extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _SettingsLink({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: Icon(icon, color: AppColors.tintOf(context)),
      title: Text(title, style: AppText.body),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: AppColors.secondaryLabelOf(context),
      ),
      onTap: onTap,
    );
  }
}

/// Each category with its GST; tapping one edits it.
class _CategoryGstList extends StatelessWidget {
  final List<String> categories;
  final Map<String, CategoryPricingSettings> categoryTax;
  final ValueChanged<String>? onTap;

  const _CategoryGstList({
    required this.categories,
    required this.categoryTax,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    if (categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        child: Text(
          'No categories yet. Add them from Store → Categories.',
          style: AppText.caption.copyWith(color: muted),
        ),
      );
    }
    return Column(
      children: [
        for (final name in categories)
          ListTile(
            key: ValueKey('category-gst-$name'),
            contentPadding: const EdgeInsets.only(
              left: AppSpacing.xxl,
              right: AppSpacing.lg,
            ),
            dense: true,
            title: Text(name, style: AppText.body),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(switch (categoryTax[name]) {
                  final pricing? when pricing.hasTaxDefault =>
                    _categoryTaxSelection(pricing).label,
                  _ => 'Not set',
                }, style: AppText.caption.copyWith(color: muted)),
                Icon(Icons.chevron_right_rounded, color: muted),
              ],
            ),
            onTap: onTap == null ? null : () => onTap!(name),
          ),
      ],
    );
  }
}

/// GST and cess a category gives its new items.
class _CategoryGstSheet extends StatefulWidget {
  final CategoryPricingSettings settings;

  const _CategoryGstSheet({required this.settings});

  @override
  State<_CategoryGstSheet> createState() => _CategoryGstSheetState();
}

class _CategoryGstSheetState extends State<_CategoryGstSheet> {
  late bool _hasTax = widget.settings.hasTaxDefault;
  late TaxSelection _tax = _categoryTaxSelection(widget.settings);

  void _save() {
    final tax = _tax.normalised();
    Navigator.pop(
      context,
      widget.settings.copyWith(
        taxType: _hasTax ? tax.taxType : null,
        clearTaxType: !_hasTax,
        gstPercent: _hasTax ? tax.gstPercent : null,
        clearGstPercent: !_hasTax,
        cessPercent: _hasTax ? tax.cessPercent : null,
        clearCessPercent: !_hasTax,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${widget.settings.name} GST', style: AppText.title),
          SwitchListTile(
            key: const ValueKey('category-tax-default'),
            contentPadding: EdgeInsets.zero,
            title: const Text('GST for new items', style: AppText.body),
            subtitle: Text(
              _hasTax
                  ? 'New items in this category start with this tax.'
                  : 'Off: new items start with no GST.',
              style: AppText.caption.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
            value: _hasTax,
            onChanged: (value) => setState(() => _hasTax = value),
          ),
          if (_hasTax)
            TaxSelector(
              value: _tax,
              onChanged: (value) => setState(() => _tax = value.normalised()),
            ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            key: const ValueKey('category-gst-save'),
            onPressed: _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text(context.l10n.save),
          ),
        ],
      ),
    );
  }
}

class _SerialLabelDialog extends StatefulWidget {
  final String initial;

  const _SerialLabelDialog({required this.initial});

  @override
  State<_SerialLabelDialog> createState() => _SerialLabelDialogState();
}

class _SerialLabelDialogState extends State<_SerialLabelDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final label = _controller.text.trim();
    if (label.isEmpty) {
      setState(() => _error = 'Enter a name');
      return;
    }
    Navigator.pop(context, label);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename'),
      content: TextField(
        key: const ValueKey('serial-label'),
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        inputFormatters: [LengthLimitingTextInputFormatter(24)],
        decoration: InputDecoration(
          labelText: 'Name',
          hintText: 'Ex: IMEI',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('serial-label-save'),
          onPressed: _submit,
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}

/// Preset units plus the shop's own; custom ones can be added or removed.
class _UnitsScreen extends StatefulWidget {
  const _UnitsScreen();

  @override
  State<_UnitsScreen> createState() => _UnitsScreenState();
}

class _UnitsScreenState extends State<_UnitsScreen> {
  List<String> _custom = const [];
  bool _loading = true;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final units = await DatabaseHelper.instance.getUnits();
    if (!mounted) return;
    setState(() {
      _custom = units
          .where((unit) => !Product.presetUnits.contains(unit))
          .toList();
      _loading = false;
    });
  }

  Future<void> _apply(Future<void> Function() change) async {
    try {
      await change();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      return;
    }
    await _load();
  }

  Future<void> _add() async {
    final value = await _ProductsScreenState._showAddOptionDialog(
      context,
      'Unit',
    );
    if (value == null) return;
    await _apply(() => DatabaseHelper.instance.addUnitOption(value));
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    return Scaffold(
      backgroundColor: AppColors.surfaceOf(context),
      appBar: AppBar(title: const Text('Units')),
      body: _loading
          ? const AppSkeletonList()
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                const _SettingsHeader('Your units'),
                if (_custom.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Text(
                      'No custom units yet.',
                      style: AppText.caption.copyWith(color: muted),
                    ),
                  ),
                for (final unit in _custom)
                  ListTile(
                    contentPadding: const EdgeInsets.only(
                      left: AppSpacing.lg,
                      right: AppSpacing.xs,
                    ),
                    title: Text(unit, style: AppText.body),
                    trailing: _canEdit
                        ? IconButton(
                            tooltip: context.l10n.delete,
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => _apply(
                              () => DatabaseHelper.instance.deleteUnitOption(
                                unit,
                              ),
                            ),
                          )
                        : null,
                  ),
                const _SettingsHeader('Built in'),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Text(
                    Product.presetUnits.join(', '),
                    style: AppText.caption.copyWith(color: muted),
                  ),
                ),
              ],
            ),
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      floatingActionButton: _canEdit
          ? FloatingActionButton.extended(
              key: const ValueKey('unit-add'),
              onPressed: _add,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add unit'),
            )
          : null,
    );
  }
}
