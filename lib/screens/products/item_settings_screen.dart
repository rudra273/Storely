part of '../products_screen.dart';

/// Shop-wide item settings (design: grouped white cards): the item lists
/// (categories, units, labels, godowns), low-stock alert threshold, price and
/// GST defaults, and serial numbers. Category GST rates are set in
/// [CategoriesScreen].
class ItemSettingsScreen extends StatefulWidget {
  const ItemSettingsScreen({super.key});

  @override
  State<ItemSettingsScreen> createState() => _ItemSettingsScreenState();
}

class _ItemSettingsScreenState extends State<ItemSettingsScreen> {
  ItemSettings _settings = const ItemSettings();
  int _categoryCount = 0;
  bool _loading = true;

  /// Set when loading failed; the page then offers only to try again.
  Object? _loadError;
  bool _savingTax = false;
  GlobalPricingSettings _pricing = const GlobalPricingSettings();
  String _defaultBillTaxMode = BillSettings.taxModeInclusive;
  double _lowStockThreshold = 5;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _retry() {
    setState(() => _loading = true);
    return _load();
  }

  Future<void> _load() async {
    final db = DatabaseHelper.instance;
    try {
      final settings = await db.getItemSettings();
      final pricing = await db.getGlobalPricingSettings();
      final billSettings = await db.getBillSettings();
      final categories = await db.getCategories();
      final lowStockThreshold = await db.getLowStockThreshold();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _loadError = null;
        _pricing = pricing;
        _defaultBillTaxMode = billSettings.defaultTaxMode;
        _categoryCount = categories.length;
        _lowStockThreshold = lowStockThreshold;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error;
      });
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
      _showSnack(context.l10n.isgCouldNotSave(friendlyError(error)));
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

  Future<void> _editLowStockThreshold() async {
    if (!_canEdit) return;
    final db = DatabaseHelper.instance;
    final baseline = await db.captureSettingsEditBaseline();
    if (!mounted) return;
    final current = await db.getLowStockThreshold();
    if (!mounted) return;
    final value = await showDialog<double>(
      context: context,
      builder: (_) => _LowStockThresholdDialog(
        title: context.l10n.needsAttention,
        label: context.l10n.storeMinimumStock,
        initialValue: current,
        onSave: (value) => db.saveLowStockThreshold(value, baseline: baseline),
      ),
    );
    if (!mounted) return;
    if (value != null) {
      setState(() => _lowStockThreshold = value);
    }
    await _load();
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
      if (mounted) {
        _showSnack(context.l10n.isgCouldNotSave(friendlyError(error)));
      }
    } finally {
      if (mounted) setState(() => _savingTax = false);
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
      _showSnack(context.l10n.addProductsFirst);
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

  Future<void> _openCategories() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CategoriesScreen()));
    if (!mounted) return;
    final names = await DatabaseHelper.instance.getCategories();
    if (mounted) setState(() => _categoryCount = names.length);
  }

  /// The Items list reloads when this screen closes.
  Future<void> _addItems({bool withAi = false}) async {
    final changed = withAi
        ? await _ProductsScreenState._addItemsWithAi(context)
        : await _ProductsScreenState._importItems(context);
    if (changed && mounted) await _load();
  }

  Future<void> _pickDefaultRate() async {
    final current = _pricing.defaultGstPercent;
    final rate = await showModalBottomSheet<double>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surfaceOf(context),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(sheetContext.l10n.isgDefaultRate, style: AppText.title3),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final rate in billEntryGstRates)
                    ChoiceChip(
                      key: ValueKey('default-gst-${_formatRate(rate)}'),
                      label: Text(_formatRate(rate)),
                      selected: rate == current,
                      onSelected: (_) => Navigator.pop(sheetContext, rate),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (rate == null || rate == current || !mounted) return;
    await _saveTaxDefaults(defaultRate: rate);
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    final l10n = context.l10n;
    final onChanged = _canEdit ? _update : null;
    final taxEditable = _canEdit && !_savingTax;
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(title: Text(l10n.itemsSettings)),
      body: _loading
          ? const AppSkeletonList()
          : _loadError != null
          ? AppErrorState(error: _loadError, onRetry: _retry)
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                _SettingsHeader(l10n.isgLists),
                _GroupCard(
                  children: [
                    _IsRow(
                      key: const ValueKey('item-settings-categories'),
                      icon: Icons.category_outlined,
                      title: l10n.isgCategories,
                      value: '$_categoryCount',
                      onTap: _openCategories,
                    ),
                    _IsRow(
                      key: const ValueKey('item-settings-units'),
                      icon: Icons.straighten_rounded,
                      title: l10n.isgUnits,
                      subtitle: l10n.isgUnitsSub,
                      onTap: _openUnits,
                    ),
                    _IsRow(
                      key: const ValueKey('item-settings-labels'),
                      icon: Icons.qr_code_2_rounded,
                      title: l10n.isgLabels,
                      subtitle: l10n.isgLabelsSub,
                      onTap: _openLabels,
                    ),
                    _IsRow(
                      key: const ValueKey('item-settings-godowns'),
                      icon: Icons.warehouse_outlined,
                      title: l10n.isgGodowns,
                      subtitle: l10n.isgGodownsSub,
                      onTap: _openGodowns,
                    ),
                  ],
                ),
                if (_canEdit) ...[
                  _SettingsHeader(l10n.isgAddItems),
                  _GroupCard(
                    children: [
                      if (storelyAiEnabled)
                        _IsRow(
                          key: const ValueKey('item-settings-ai'),
                          leading: const StorelyAiMark(size: 40),
                          title: l10n.itemsAddWithAi,
                          subtitle: l10n.itemsAddWithAiHint,
                          onTap: () => _addItems(withAi: true),
                        ),
                      _IsRow(
                        key: const ValueKey('item-settings-import'),
                        icon: Icons.upload_file_outlined,
                        title: l10n.itemsImport,
                        subtitle: l10n.itemsImportHint,
                        onTap: _addItems,
                      ),
                    ],
                  ),
                ],
                _SettingsHeader(l10n.isgStock),
                _GroupCard(
                  children: [
                    _IsRow(
                      key: const ValueKey('item-settings-low-stock'),
                      icon: Icons.inventory_rounded,
                      title: l10n.storeLowStock,
                      subtitle: l10n.storeMinimumStock,
                      value: lowStockThresholdText(_lowStockThreshold),
                      onTap: _canEdit ? _editLowStockThreshold : null,
                    ),
                  ],
                ),
                _SettingsHeader(l10n.isgPrices),
                _GroupCard(
                  children: [
                    _IsSwitchRow(
                      key: const ValueKey('item-setting-wholesale'),
                      icon: Icons.inventory_2_outlined,
                      title: l10n.isgWholesale,
                      subtitle: l10n.isgWholesaleSub,
                      value: settings.wholesalePrice,
                      onChanged: onChanged == null
                          ? null
                          : (value) => onChanged(
                              settings.copyWith(wholesalePrice: value),
                            ),
                    ),
                    _IsSwitchRow(
                      key: const ValueKey('item-setting-party-price'),
                      icon: Icons.people_outline_rounded,
                      title: l10n.isgPartyPrice,
                      subtitle: l10n.isgPartyPriceSub,
                      value: settings.partyWisePrice,
                      onChanged: onChanged == null
                          ? null
                          : (value) => onChanged(
                              settings.copyWith(partyWisePrice: value),
                            ),
                    ),
                  ],
                ),
                _SettingsHeader(l10n.isgGst),
                _GroupCard(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.isgPricesAre,
                            style: AppText.body.copyWith(
                              color: AppColors.labelOf(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<String>(
                              key: const ValueKey('settings-default-tax-mode'),
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment(
                                  value: BillSettings.taxModeInclusive,
                                  label: Text(l10n.isgIncluding),
                                ),
                                ButtonSegment(
                                  value: BillSettings.taxModeExclusive,
                                  label: Text(l10n.isgPlus),
                                ),
                              ],
                              selected: {_defaultBillTaxMode},
                              onSelectionChanged: taxEditable
                                  ? (modes) =>
                                        _saveTaxDefaults(taxMode: modes.first)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _IsRow(
                      key: const ValueKey('settings-bill-default-gst'),
                      icon: Icons.percent_rounded,
                      title: l10n.isgDefaultRate,
                      subtitle: _pricing.gstRegistered
                          ? l10n.isgDefaultRateSub
                          : l10n.isgNotRegistered,
                      value: _pricing.gstRegistered
                          ? _formatRate(_pricing.defaultGstPercent)
                          : null,
                      onTap: taxEditable && _pricing.gstRegistered
                          ? _pickDefaultRate
                          : null,
                    ),
                    _IsSwitchRow(
                      key: const ValueKey('item-setting-category-gst'),
                      icon: Icons.category_outlined,
                      title: l10n.isgByCategory,
                      subtitle: l10n.isgByCategorySub,
                      value: settings.categoryGst,
                      onChanged: onChanged == null
                          ? null
                          : (value) => onChanged(
                              settings.copyWith(categoryGst: value),
                            ),
                    ),
                  ],
                ),
                _SettingsHeader(l10n.isgSerials),
                _GroupCard(
                  children: [
                    _IsSwitchRow(
                      key: const ValueKey('item-setting-serial'),
                      icon: Icons.qr_code_scanner_rounded,
                      title: l10n.isgTrackSerial,
                      subtitle: l10n.isgTrackSerialSub,
                      value: settings.serialTracking,
                      onChanged: onChanged == null
                          ? null
                          : (value) => onChanged(
                              settings.copyWith(serialTracking: value),
                            ),
                    ),
                    if (settings.serialTracking) ...[
                      _IsRow(
                        key: const ValueKey('item-setting-serial-name'),
                        icon: Icons.edit_outlined,
                        title: l10n.isgSerialName,
                        subtitle: l10n.isgSerialNameSub,
                        value: settings.serialLabel,
                        onTap: _canEdit ? _renameSerial : null,
                      ),
                      _IsSwitchRow(
                        key: const ValueKey('item-setting-serial-invoice'),
                        icon: Icons.receipt_long_outlined,
                        title: l10n.isgShowOnBill,
                        subtitle: l10n.isgShowOnBillSub(settings.serialLabel),
                        value: settings.serialOnInvoice,
                        onChanged: onChanged == null
                            ? null
                            : (value) => onChanged(
                                settings.copyWith(serialOnInvoice: value),
                              ),
                      ),
                    ],
                  ],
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

/// Small grey caps label above a group card.
class _SettingsHeader extends StatelessWidget {
  final String title;

  const _SettingsHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.xl,
        AppSpacing.xs,
        AppSpacing.sm,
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

/// A settings row: 40 dp tonal icon tile, title, grey subtitle, then a
/// trailing widget. The whole row is the touch target.
class _IsRowShell extends StatelessWidget {
  final IconData? icon;

  /// In place of the icon tile.
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const _IsRowShell({
    required this.icon,
    this.leading,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    final sub = subtitle;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              leading ??
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.fillOf(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: AppColors.labelOf(context),
                    ),
                  ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body.copyWith(
                        color: AppColors.labelOf(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (sub != null)
                      Text(sub, style: AppText.footnote.copyWith(color: muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// Row that opens something: optional value text, then a chevron.
class _IsRow extends StatelessWidget {
  final IconData? icon;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? value;
  final VoidCallback? onTap;

  const _IsRow({
    super.key,
    this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    final text = value;
    return _IsRowShell(
      icon: icon,
      leading: leading,
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (text != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.subheadline.copyWith(color: muted),
              ),
            ),
          if (onTap != null)
            Icon(Icons.chevron_right_rounded, color: muted)
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

/// Row with a switch; tapping anywhere on it flips the switch.
class _IsSwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;

  /// Null shows the switch read-only (staff).
  final ValueChanged<bool>? onChanged;

  const _IsSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return _IsRowShell(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: change == null ? null : () => change(!value),
      trailing: Switch(value: value, onChanged: change),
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

class _LowStockThresholdDialog extends StatefulWidget {
  final String title;
  final String label;
  final double initialValue;
  final Future<void> Function(double) onSave;

  const _LowStockThresholdDialog({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.onSave,
  });

  @override
  State<_LowStockThresholdDialog> createState() =>
      _LowStockThresholdDialogState();
}

class _LowStockThresholdDialogState extends State<_LowStockThresholdDialog> {
  bool _saving = false;
  String? _saveError;
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: lowStockThresholdText(widget.initialValue),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final value = LowStockThreshold.parse(_controller.text)!.value;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.onSave(value);
      if (mounted) Navigator.pop(context, value);
    } catch (error) {
      if (mounted) {
        setState(
          () => _saveError = error is FormatException
              ? context.l10n.storeInvalidThreshold
              : friendlyError(error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(widget.title),
        content: Form(
          key: _formKey,
          child: TextFormField(
            key: const ValueKey('low-stock-threshold-input'),
            enabled: !_saving,
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: widget.label,
              errorText: _saveError,
              suffixText: context.l10n.storeStockUnits,
            ),
            validator: (value) {
              return LowStockThreshold.parse(value) == null
                  ? context.l10n.storeInvalidThreshold
                  : null;
            },
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('low-stock-threshold-save'),
            onPressed: _saving ? null : _submit,
            child: Text(context.l10n.save),
          ),
        ],
      ),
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
  Object? _loadError;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final units = await DatabaseHelper.instance.getUnits();
      if (!mounted) return;
      setState(() {
        _custom = units
            .where((unit) => !Product.presetUnits.contains(unit))
            .toList();
        _loadError = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  Future<void> _retry() {
    setState(() => _loading = true);
    return _load();
  }

  Future<void> _delete(String unit) async {
    final sure = await confirmLoss(
      context,
      title: context.l10n.askFieldTitle(unit),
      body: context.l10n.askUnitBody,
      action: context.l10n.delete,
    );
    if (!sure || !mounted) return;
    await _apply(() => DatabaseHelper.instance.deleteUnitOption(unit));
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
          : _loadError != null
          ? AppErrorState(error: _loadError, onRetry: _retry)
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
                            onPressed: () => _delete(unit),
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
