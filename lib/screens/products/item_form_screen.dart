part of '../products_screen.dart';

/// Full-screen Create / Edit Item page.
///
/// A fixed header (name, HSN/SAC, Product/Service) above two flat tabs:
/// Pricing (unit, category, sales/purchase price with tax mode, GST & cess)
/// and Stock (opening stock + date, item code, low-stock alert, SKU,
/// description). Every tab stays mounted so the whole form validates.
///
/// An existing item's stock is never typed over: it is shown read-only with
/// an Adjust button that records the change, with a reason, in the history.
/// Pops:
/// - the saved [Product] when [checkoutScope] is set (billing quick add),
/// - `true` after any other save.
class ItemFormScreen extends StatefulWidget {
  /// The item being edited; null creates a new item.
  final Product? product;
  final List<String> categories;
  final List<String> units;
  final String? initialBarcode;
  final CheckoutScope? checkoutScope;
  final Future<String?> Function(BuildContext context) scanBarcode;

  const ItemFormScreen({
    super.key,
    this.product,
    required this.categories,
    required this.units,
    required this.scanBarcode,
    this.initialBarcode,
    this.checkoutScope,
  });

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _codeController = TextEditingController();
  final _skuController = TextEditingController();
  final _costController = TextEditingController();
  final _qtyController = TextEditingController();
  final _reorderController = TextEditingController();
  final _hsnController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _nameFocus = FocusNode();
  late final TabController _tabs = TabController(length: 2, vsync: this)
    ..addListener(_onTabChanged);

  late List<String> _categories = List.of(widget.categories);
  late List<String> _units = List.of(widget.units);
  String _itemType = ItemType.product;
  String? _category;
  String? _unit = 'pcs';
  TaxSelection _tax = const TaxSelection();
  String? _taxHint;
  bool _trackStock = true;
  bool _customLowStock = false;
  String? _salesTaxMode;
  String? _purchaseTaxMode;
  String _billDefaultTaxMode = PriceTaxMode.withTax;
  DateTime _asOfDate = DateUtils.dateOnly(DateTime.now());
  double _shopLowStockThreshold = 5;

  /// Godowns offered for a new item's opening stock (default first).
  List<Godown> _godowns = const [];
  String? _openingGodownUuid;
  bool _saving = false;
  bool _dirty = false;
  bool _generating = false;
  String? _nameError;

  /// The item being edited, refreshed after a stock adjustment so the save
  /// uses its latest version.
  late Product? _editing = widget.product;
  bool _stockAdjusted = false;
  bool get _isEditing => _editing != null;
  bool get _isService => _itemType == ItemType.service;

  @override
  void initState() {
    super.initState();
    final product = _editing;
    if (product != null) {
      _nameController.text = product.name;
      _priceController.text = _moneyInput(product.sellingPrice);
      _codeController.text = product.barcode ?? '';
      _skuController.text = product.productCode ?? '';
      _costController.text = _moneyInput(product.purchasePrice);
      _reorderController.text = product.reorderLevel == null
          ? ''
          : _formatQuantityInput(product.reorderLevel!);
      _hsnController.text = product.hsnCode ?? '';
      _itemType = product.itemType;
      _category = product.category;
      _unit = product.unit;
      _trackStock = product.trackStock || product.isService;
      _tax = TaxSelection(
        taxType: product.taxType,
        gstPercent: product.gstPercent ?? 0,
        cessPercent: product.cessPercent,
      ).normalised();
      _customLowStock = product.reorderLevel != null;
      _salesTaxMode = product.salesTaxMode;
      _purchaseTaxMode = product.purchaseTaxMode;
      _descriptionController.text = product.description ?? '';
      if (product.gstPercent == null) _loadInheritedGst(product);
    } else {
      _codeController.text = widget.initialBarcode ?? '';
      _loadDefaultGst();
    }
    _loadShopDefaults();
    _snapshotTexts();
  }

  List<TextEditingController> get _textControllers => [
    _nameController,
    _priceController,
    _codeController,
    _skuController,
    _costController,
    _qtyController,
    _reorderController,
    _hsnController,
    _descriptionController,
  ];

  /// Text as last saved/opened; selection changes alone never count as edits.
  List<String> _savedTexts = const [];

  void _snapshotTexts() =>
      _savedTexts = [for (final c in _textControllers) c.text];

  bool get _hasEdits {
    if (_dirty) return true;
    final texts = _textControllers;
    for (var i = 0; i < texts.length; i++) {
      if (texts[i].text != _savedTexts[i]) return true;
    }
    return false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _codeController.dispose();
    _skuController.dispose();
    _costController.dispose();
    _qtyController.dispose();
    _reorderController.dispose();
    _hsnController.dispose();
    _descriptionController.dispose();
    _tabs
      ..removeListener(_onTabChanged)
      ..dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  static String _moneyInput(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  void _onTabChanged() {
    if (!_tabs.indexIsChanging && mounted) setState(() {});
  }

  /// The bill's default tax mode (what a price means when the item does not
  /// say) and the shop's low-stock threshold, for display only.
  Future<void> _loadShopDefaults() async {
    final db = DatabaseHelper.instance;
    try {
      final settings = await db.getBillSettings();
      final threshold = await db.getLowStockThreshold();
      final godowns = _isEditing ? const <Godown>[] : await db.getGodowns();
      if (!mounted) return;
      setState(() {
        _billDefaultTaxMode =
            PriceTaxMode.cleanOptional(settings.defaultTaxMode) ??
            PriceTaxMode.withTax;
        _shopLowStockThreshold = threshold;
        _godowns = godowns;
        _openingGodownUuid = godowns.firstOrNull?.uuid;
      });
    } catch (_) {
      // Defaults only; opening stock still goes to the default godown.
    }
  }

  /// Shown sales price mode: the item's own, else the bill default.
  String get _effectiveSalesTaxMode => _salesTaxMode ?? _billDefaultTaxMode;

  /// Purchase prices are usually entered before GST (input credit).
  String get _effectivePurchaseTaxMode =>
      _purchaseTaxMode ?? PriceTaxMode.withoutTax;

  Future<void> _pickAsOfDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _asOfDate,
      firstDate: DateTime(now.year - 10),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _asOfDate = DateUtils.dateOnly(picked);
      _dirty = true;
    });
  }

  Future<void> _loadDefaultGst() async {
    final global = await DatabaseHelper.instance.getGlobalPricingSettings();
    if (!mounted || _dirty || _category != null) return;
    setState(() => _tax = TaxSelection(gstPercent: global.defaultGstPercent));
  }

  /// Items saved before M1.0 may inherit GST from their category or the shop
  /// default; show the effective rate.
  Future<void> _loadInheritedGst(Product product) async {
    final db = DatabaseHelper.instance;
    final global = await db.getGlobalPricingSettings();
    final category = product.category == null
        ? null
        : await db.getCategoryPricing(product.category!);
    if (!mounted || !_tax.isTaxable) return;
    setState(() {
      _tax = _tax.copyWith(
        gstPercent: category?.gstPercent ?? global.defaultGstPercent,
      );
    });
  }

  Future<void> _selectCategory(String? value) async {
    setState(() {
      _category = value;
      _dirty = true;
    });
    if (value == null || _isEditing) return;
    final defaults = await DatabaseHelper.instance.getCategoryPricing(value);
    if (!mounted || _category != value) return;
    if (defaults == null || !defaults.hasTaxDefault) {
      setState(() => _taxHint = null);
      return;
    }
    setState(() {
      _tax = TaxSelection(
        taxType: defaults.taxType ?? TaxType.taxable,
        gstPercent: defaults.gstPercent ?? _tax.gstPercent,
        cessPercent: defaults.cessPercent ?? 0,
      ).normalised();
      _taxHint = 'From category $value. You can change it for this item.';
    });
  }

  Future<void> _addCategory() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => const _AddOptionDialog(label: 'Category'),
    );
    if (value == null || !mounted) return;
    try {
      await DatabaseHelper.instance.addCategoryOption(value);
    } catch (error) {
      if (!mounted) return;
      _showSnack(friendlyError(error));
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!_categories.contains(value)) _categories = [..._categories, value];
    });
    await _selectCategory(value);
  }

  Future<void> _addUnit() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => const _AddOptionDialog(label: 'Unit'),
    );
    if (value == null || !mounted) return;
    try {
      await DatabaseHelper.instance.addUnitOption(value);
    } catch (error) {
      if (!mounted) return;
      _showSnack(friendlyError(error));
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!_units.contains(value)) _units = [..._units, value];
      _unit = value;
      _dirty = true;
    });
  }

  List<String> get _unitOptions {
    final seen = <String>{};
    return [
      for (final unit in [...Product.presetUnits, ..._units])
        if (seen.add(unit.toLowerCase())) unit,
    ];
  }

  Future<bool> _confirmReplaceCode(String action) async {
    if (_codeController.text.trim().isEmpty) return true;
    final replace = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Replace item code?'),
        content: Text(
          '"${_codeController.text.trim()}" is already entered. $action a new code instead?',
        ),
        actions: [
          TextButton(
            key: const ValueKey('item-code-keep'),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            key: const ValueKey('item-code-replace'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    return replace == true;
  }

  Future<void> _scanCode() async {
    final value = await widget.scanBarcode(context);
    if (!mounted || value == null || value.trim().isEmpty) return;
    if (value.trim() == _codeController.text.trim()) return;
    if (!await _confirmReplaceCode('Use the scanned')) return;
    if (!mounted) return;
    setState(() => _codeController.text = value.trim());
  }

  Future<void> _generateCode() async {
    if (_generating) return;
    if (!await _confirmReplaceCode('Generate')) return;
    if (!mounted) return;
    setState(() => _generating = true);
    try {
      final code = await DatabaseHelper.instance.generateUniqueItemCode();
      if (!mounted) return;
      setState(() => _codeController.text = code);
    } catch (error) {
      if (!mounted) return;
      _showSnack(friendlyError(error));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  String? _price(String? value) {
    final n = double.tryParse(value?.trim() ?? '');
    return n == null || n <= 0 ? 'Enter a price' : null;
  }

  /// Tab index (0 Pricing, 1 Stock) of the first field that fails
  /// validation, or null when only the always-visible header is invalid.
  int? _firstInvalidTab() {
    if (_price(_priceController.text) != null ||
        _optionalNumber(_costController.text) != null) {
      return 0;
    }
    final tracked = !_isService && _trackStock;
    if (tracked &&
        ((!_isEditing && _optionalNumber(_qtyController.text) != null) ||
            (_customLowStock &&
                _optionalNumber(_reorderController.text) != null))) {
      return 1;
    }
    return null;
  }

  String? _optionalNumber(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final n = double.tryParse(text);
    return n == null || n < 0 ? 'Enter a valid number' : null;
  }

  Product _buildProduct() {
    final price = double.parse(_priceController.text.trim());
    final cost = double.tryParse(_costController.text.trim());
    final tax = _tax.normalised();
    final tracked = !_isService && _trackStock;
    final reorder = tracked && _customLowStock
        ? double.tryParse(_reorderController.text.trim())
        : null;
    final description = _optionalControllerText(_descriptionController);
    final existing = _editing;
    if (existing == null) {
      return Product(
        name: _nameController.text.trim(),
        itemType: _itemType,
        category: _category,
        sellingPrice: price,
        manualPrice: price,
        directPriceToggle: true,
        // Without a cost, profit shows as zero rather than as 100%.
        purchasePrice: cost ?? price,
        taxType: tax.taxType,
        gstPercent: tax.gstPercent,
        cessPercent: tax.cessPercent,
        quantity: tracked
            ? double.tryParse(_qtyController.text.trim()) ?? 0
            : 0.0,
        trackStock: tracked,
        reorderLevel: reorder,
        unit: _unit,
        barcode: _optionalControllerText(_codeController),
        productCode: _optionalControllerText(_skuController),
        hsnCode: _optionalControllerText(_hsnController),
        salesTaxMode: _effectiveSalesTaxMode,
        purchaseTaxMode: _effectivePurchaseTaxMode,
        description: description,
      );
    }
    final priceChanged = (price - existing.sellingPrice).abs() > 0.004;
    final code = _optionalControllerText(_codeController);
    final sku = _optionalControllerText(_skuController);
    final hsn = _optionalControllerText(_hsnController);
    return existing.copyWith(
      name: _nameController.text.trim(),
      itemType: _itemType,
      trackStock: tracked,
      clearCategory: _category == null,
      category: _category,
      clearUnit: _unit == null,
      unit: _unit,
      // A new selling price becomes the item's direct price; an untouched
      // one keeps the item's pricing rule (formula or direct).
      directPriceToggle: priceChanged ? true : null,
      manualPrice: priceChanged ? price : null,
      sellingPrice: priceChanged ? price : null,
      purchasePrice: cost ?? existing.purchasePrice,
      taxType: tax.taxType,
      gstPercent: tax.gstPercent,
      cessPercent: tax.cessPercent,
      // Stock only changes through adjustments, never through this form.
      quantity: existing.quantity,
      clearReorderLevel: reorder == null,
      reorderLevel: reorder,
      clearBarcode: code == null,
      barcode: code,
      clearItemCode: sku == null,
      productCode: sku,
      clearHsnCode: hsn == null,
      hsnCode: hsn,
      // Untouched legacy items keep following the bill's tax mode.
      salesTaxMode: _salesTaxMode,
      purchaseTaxMode: _purchaseTaxMode,
      clearDescription: description == null,
      description: description,
    );
  }

  Future<void> _save({required bool addAnother}) async {
    if (_saving) return;
    setState(() => _nameError = null);
    if (!_formKey.currentState!.validate()) {
      // An invalid field on another tab would otherwise block saving
      // silently: jump to the first tab that has one.
      final tab = _firstInvalidTab();
      if (tab != null && tab != _tabs.index) _tabs.animateTo(tab);
      return;
    }
    if (_tax.isTaxable && !isAllowedGstRate(_tax.gstPercent)) {
      _showSnack('Pick a GST rate: this item\'s old rate is not a GST slab.');
      return;
    }
    final name = _nameController.text.trim();
    final db = DatabaseHelper.instance;
    setState(() => _saving = true);
    try {
      if (!await db.isNameUnique(name, excludeId: _editing?.id)) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _nameError = 'An item with this name exists';
        });
        return;
      }
      final product = _buildProduct();
      Product? saved;
      final editing = _editing;
      if (editing != null) {
        await db.updateProduct(product, expectedUpdatedAt: editing.updatedAt);
      } else if (widget.checkoutScope case final scope?) {
        saved = await db.insertProductForCheckout(product, scope);
      } else {
        await db.insertProduct(
          product,
          purchaseDate: dateAtCurrentTime(_asOfDate),
          godownUuid: _openingGodownUuid,
        );
      }
      if (!mounted) return;
      _dirty = false;
      if (!addAnother) {
        Navigator.pop<Object?>(context, saved ?? true);
        return;
      }
      for (final controller in _textControllers) {
        controller.clear();
      }
      _snapshotTexts();
      _dirty = false;
      setState(() {
        _saving = false;
        _customLowStock = false;
      });
      _tabs.animateTo(0);
      _nameFocus.requestFocus();
      _showSnack('Added "$name"');
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack('Could not save: ${friendlyError(error)}');
    }
  }

  Future<void> _requestClose() async {
    if (_saving) return;
    if (!_hasEdits) {
      _close();
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your item changes have not been saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Editing'),
          ),
          FilledButton(
            key: const ValueKey('item-form-discard'),
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(context.l10n.discard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) _close();
  }

  /// Leaves without saving; still reports a saved stock adjustment so the
  /// caller refreshes.
  void _close() =>
      Navigator.pop<Object?>(context, _stockAdjusted ? true : null);

  Future<void> _adjustStock() async {
    final item = _editing;
    if (item == null) return;
    final saved = await showStockAdjustSheet(context, item);
    if (!saved || !mounted) return;
    try {
      final fresh = await DatabaseHelper.instance.getProductById(item.id!);
      if (!mounted || fresh == null) return;
      setState(() {
        _editing = fresh;
        _stockAdjusted = true;
      });
    } catch (error) {
      if (!mounted) return;
      _showSnack('Could not reload stock: ${friendlyError(error)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final inCheckout = widget.checkoutScope != null;
    final tracked = !_isService && _trackStock;
    final unitSuffix = _unit == null || _unit!.trim().isEmpty
        ? null
        : '/${_unit!.trim().toUpperCase()}';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Scaffold(
        backgroundColor: AppColors.surfaceOf(context),
        appBar: AppBar(
          leading: IconButton(
            key: const ValueKey('quick-add-cancel'),
            tooltip: context.l10n.cancel,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _saving ? null : _requestClose,
          ),
          title: Text(_isEditing ? 'Edit Item' : 'Create New Item'),
        ),
        body: Form(
          key: _formKey,
          // The header scrolls away while typing; only the tab bar stays
          // pinned, leaving room for fields above the keyboard.
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: _ItemFormHeader(
                  nameController: _nameController,
                  hsnController: _hsnController,
                  nameFocus: _nameFocus,
                  autofocusName: !_isEditing,
                  nameError: _nameError,
                  nameValidator: _required,
                  itemType: _itemType,
                  onItemTypeChanged: (value) => setState(() {
                    _itemType = value;
                    _dirty = true;
                  }),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _PinnedTabBarDelegate(
                  _ItemFormTabBar(
                    controller: _tabs,
                    secondTabLabel: _isService ? 'Details' : 'Stock',
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Every tab stays mounted (offstage when hidden) so
                      // Form.validate() sees all fields.
                      _TabPane(
                        visible: _tabs.index == 0,
                        child: _buildPricingTab(),
                      ),
                      _TabPane(
                        visible: _tabs.index == 1,
                        child: _buildStockTab(
                          tracked: tracked,
                          unitSuffix: unitSuffix,
                          inCheckout: inCheckout,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _ItemFormFooter(
          saving: _saving,
          isEditing: _isEditing,
          showSaveAndNew: !_isEditing && !inCheckout,
          onSave: () => _save(addAnother: false),
          onSaveAndNew: () => _save(addAnother: true),
        ),
      ),
    );
  }

  Widget _buildPricingTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _OptionDropdown(
                key: ValueKey('item-unit-$_unit'),
                label: context.l10n.unit,
                value: _unit,
                options: _unitOptions,
                noValueLabel: 'No Unit',
                addLabel: 'Add custom',
                onChanged: (value) => setState(() {
                  _unit = value;
                  _dirty = true;
                }),
                onAdd: _addUnit,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _OptionDropdown(
                key: ValueKey('item-category-$_category'),
                label: 'Category',
                value: _category,
                options: _categories,
                noValueLabel: 'No Category',
                addLabel: 'Add Category',
                onChanged: _selectCategory,
                onAdd: _addCategory,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _PriceWithTaxField(
          fieldKey: const ValueKey('quick-add-price'),
          modeKey: const ValueKey('item-sales-tax-mode'),
          label: _isEditing ? 'Sales Price' : 'Sales Price *',
          controller: _priceController,
          taxMode: _effectiveSalesTaxMode,
          validator: _price,
          onTaxModeChanged: (mode) => setState(() {
            _salesTaxMode = mode;
            _dirty = true;
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        _PriceWithTaxField(
          fieldKey: const ValueKey('item-purchase-price'),
          modeKey: const ValueKey('item-purchase-tax-mode'),
          label: 'Purchase Price',
          hint: context.l10n.optional,
          controller: _costController,
          taxMode: _effectivePurchaseTaxMode,
          validator: _optionalNumber,
          onTaxModeChanged: (mode) => setState(() {
            _purchaseTaxMode = mode;
            _dirty = true;
          }),
        ),
        const SizedBox(height: AppSpacing.xl),
        TaxSelector(
          value: _tax,
          helperText: _taxHint,
          onChanged: (value) => setState(() {
            _tax = value.normalised();
            _taxHint = null;
            _dirty = true;
          }),
        ),
      ],
    );
  }

  Widget _buildStockTab({
    required bool tracked,
    required String? unitSuffix,
    required bool inCheckout,
  }) {
    const numberKeyboard = TextInputType.numberWithOptions(decimal: true);
    final decimal = [
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isService)
          const _FormNote(
            icon: Icons.handyman_outlined,
            text:
                "Services don't track stock: billing never checks or "
                'reduces it.',
          )
        else ...[
          _FlatSwitchRow(
            key: const ValueKey('item-track-stock'),
            icon: Icons.inventory_2_outlined,
            title: context.l10n.trackStock,
            subtitle: 'Turn off for loose items',
            value: _trackStock,
            onChanged: (value) => setState(() {
              _trackStock = value;
              _dirty = true;
            }),
          ),
          if (tracked) ...[
            const SizedBox(height: AppSpacing.md),
            if (_editing case final item?)
              _LockedStockRow(stock: item.quantityLabel, onAdjust: _adjustStock)
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _LabeledField(
                      label: 'Opening Stock',
                      child: TextFormField(
                        key: const ValueKey('quick-add-qty'),
                        controller: _qtyController,
                        keyboardType: numberKeyboard,
                        inputFormatters: decimal,
                        decoration: InputDecoration(
                          hintText: '0',
                          suffixText: unitSuffix,
                        ),
                        validator: _optionalNumber,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _LabeledField(
                      label: 'As of Date',
                      child: _DateField(
                        key: const ValueKey('item-as-of-date'),
                        date: _asOfDate,
                        onTap: _pickAsOfDate,
                      ),
                    ),
                  ),
                ],
              ),
            if (_editing == null && _godowns.length > 1) ...[
              const SizedBox(height: AppSpacing.md),
              _LabeledField(
                label: 'Godown',
                child: DropdownButtonFormField<String>(
                  key: const ValueKey('item-opening-godown'),
                  initialValue: _openingGodownUuid,
                  isExpanded: true,
                  items: [
                    for (final godown in _godowns)
                      DropdownMenuItem(
                        value: godown.uuid,
                        child: Text(godown.name),
                      ),
                  ],
                  onChanged: (uuid) => setState(() {
                    _openingGodownUuid = uuid;
                    _dirty = true;
                  }),
                ),
              ),
            ],
          ],
        ],
        const SizedBox(height: AppSpacing.lg),
        _LabeledField(
          label: 'Item Code / Barcode',
          child: TextFormField(
            key: const ValueKey('quick-add-barcode'),
            controller: _codeController,
            decoration: const InputDecoration(hintText: 'Ex: 8901234567890'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('item-code-generate'),
                onPressed: _generating ? null : _generateCode,
                icon: const Icon(Icons.view_week_outlined),
                label: const Text('Generate'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('item-code-scan'),
                // The billing camera stays with the bill screen.
                onPressed: inCheckout ? null : _scanCode,
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('Scan Barcode'),
              ),
            ),
          ],
        ),
        if (tracked) ...[
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.sm),
          _FlatSwitchRow(
            key: const ValueKey('item-low-stock-alert'),
            icon: Icons.notifications_none_rounded,
            title: 'Low stock alert',
            subtitle: _customLowStock
                ? 'Alert when stock falls to this level'
                : 'Off: uses shop default '
                      '(${_formatQuantityInput(_shopLowStockThreshold)})',
            value: _customLowStock,
            onChanged: (value) => setState(() {
              _customLowStock = value;
              _dirty = true;
            }),
          ),
          if (_customLowStock) ...[
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: const ValueKey('item-reorder'),
              controller: _reorderController,
              keyboardType: numberKeyboard,
              inputFormatters: decimal,
              decoration: InputDecoration(
                labelText: 'Alert at',
                hintText: _formatQuantityInput(_shopLowStockThreshold),
                suffixText: unitSuffix,
              ),
              validator: _optionalNumber,
            ),
          ],
        ],
        const SizedBox(height: AppSpacing.lg),
        const Divider(height: 1),
        const SizedBox(height: AppSpacing.lg),
        _LabeledField(
          label: 'Short Code / SKU',
          child: TextFormField(
            key: const ValueKey('item-sku'),
            controller: _skuController,
            decoration: InputDecoration(hintText: context.l10n.optional),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _LabeledField(
          label: 'Item Description',
          child: TextFormField(
            key: const ValueKey('item-description'),
            controller: _descriptionController,
            minLines: 3,
            maxLines: 6,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Ex: 100% pure, long-grain basmati',
            ),
          ),
        ),
      ],
    );
  }
}

/// Always-visible top of the item form: name, HSN/SAC and item type.
class _ItemFormHeader extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController hsnController;
  final FocusNode nameFocus;
  final bool autofocusName;
  final String? nameError;
  final FormFieldValidator<String> nameValidator;
  final String itemType;
  final ValueChanged<String> onItemTypeChanged;

  const _ItemFormHeader({
    required this.nameController,
    required this.hsnController,
    required this.nameFocus,
    required this.autofocusName,
    required this.nameError,
    required this.nameValidator,
    required this.itemType,
    required this.onItemTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isService = itemType == ItemType.service;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LabeledField(
            label: 'Item Name',
            required: true,
            child: TextFormField(
              key: const ValueKey('quick-add-name'),
              controller: nameController,
              focusNode: nameFocus,
              autofocus: autofocusName,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Ex: Basmati Rice 1 kg',
                errorText: nameError,
              ),
              validator: nameValidator,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _LabeledField(
                  label: isService ? 'SAC' : 'HSN',
                  child: TextFormField(
                    key: const ValueKey('item-hsn'),
                    controller: hsnController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    decoration: InputDecoration(
                      hintText: isService ? 'Ex: 998729' : 'Ex: 1006',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _LabeledField(
                  label: 'Item Type',
                  child: Row(
                    key: const ValueKey('item-type'),
                    children: [
                      Expanded(
                        child: _TypePill(
                          label: 'Product',
                          selected: !isService,
                          onTap: () => onItemTypeChanged(ItemType.product),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _TypePill(
                          label: 'Service',
                          selected: isService,
                          onTap: () => onItemTypeChanged(ItemType.service),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Flat underline tab bar with a hairline above and below.
class _ItemFormTabBar extends StatelessWidget {
  final TabController controller;
  final String secondTabLabel;

  static const indicatorWeight = 3.0;

  const _ItemFormTabBar({
    required this.controller,
    required this.secondTabLabel,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brandOf(context);
    final hairline = BorderSide(color: AppColors.borderOf(context));
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: hairline, bottom: hairline),
      ),
      child: TabBar(
        controller: controller,
        labelColor: brand,
        unselectedLabelColor: AppColors.inkMutedOf(context),
        indicatorColor: AppColors.amber,
        indicatorWeight: indicatorWeight,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: AppText.subtitle,
        unselectedLabelStyle: AppText.body,
        tabs: [
          const Tab(key: ValueKey('item-tab-pricing'), text: 'Pricing'),
          Tab(key: const ValueKey('item-tab-stock'), text: secondTabLabel),
        ],
      ),
    );
  }
}

/// Pins the tab bar at the top of the form while the header scrolls away.
class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  final _ItemFormTabBar tabBar;

  const _PinnedTabBarDelegate(this.tabBar);

  /// Text tabs, the indicator and the two hairlines.
  static const _height =
      kTextTabBarHeight + _ItemFormTabBar.indicatorWeight + 2;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    // Material (not a coloured box) keeps the tabs' ink splashes visible.
    return Material(
      color: AppColors.surfaceOf(context),
      child: SizedBox(height: _height, child: tabBar),
    );
  }

  @override
  bool shouldRebuild(_PinnedTabBarDelegate oldDelegate) =>
      oldDelegate.tabBar.secondTabLabel != tabBar.secondTabLabel ||
      oldDelegate.tabBar.controller != tabBar.controller;
}

/// Keeps a hidden tab mounted (its fields still validate) without laying it
/// out or painting it.
class _TabPane extends StatelessWidget {
  final bool visible;
  final Widget child;

  const _TabPane({required this.visible, required this.child});

  @override
  Widget build(BuildContext context) {
    return Visibility(visible: visible, maintainState: true, child: child);
  }
}

/// Field caption above its input, matching the flat form style.
class _LabeledField extends StatelessWidget {
  final String label;
  final bool required;
  final Widget child;

  const _LabeledField({
    required this.label,
    required this.child,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.inkMutedOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: [
              if (required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.error),
                ),
            ],
          ),
          style: AppText.label.copyWith(color: muted),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        child,
      ],
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brandOf(context);
    return Material(
      color: selected
          ? brand.withValues(alpha: AppColors.isDark(context) ? 0.18 : 0.08)
          : AppColors.softBgOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.pillRadius,
        side: BorderSide(
          color: selected ? brand : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Text(
              label,
              style: AppText.label.copyWith(
                color: selected ? brand : AppColors.inkOf(context),
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rupee price input with an inline "With Tax / Without Tax" selector.
class _PriceWithTaxField extends StatelessWidget {
  final Key fieldKey;
  final Key modeKey;
  final String label;
  final String? hint;
  final TextEditingController controller;
  final String taxMode;
  final FormFieldValidator<String> validator;
  final ValueChanged<String> onTaxModeChanged;

  const _PriceWithTaxField({
    required this.fieldKey,
    required this.modeKey,
    required this.label,
    required this.controller,
    required this.taxMode,
    required this.validator,
    required this.onTaxModeChanged,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return _LabeledField(
      label: label,
      child: TextFormField(
        key: fieldKey,
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}')),
        ],
        decoration: InputDecoration(
          prefixText: '₹ ',
          hintText: hint ?? '0',
          suffixIcon: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs + 2),
            child: _TaxModeMenu(
              key: modeKey,
              value: taxMode,
              onChanged: onTaxModeChanged,
            ),
          ),
        ),
        validator: validator,
      ),
    );
  }
}

class _TaxModeMenu extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _TaxModeMenu({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Price includes tax?',
      initialValue: value,
      onSelected: onChanged,
      position: PopupMenuPosition.under,
      itemBuilder: (_) => [
        for (final mode in const [
          PriceTaxMode.withTax,
          PriceTaxMode.withoutTax,
        ])
          PopupMenuItem(value: mode, child: Text(PriceTaxMode.label(mode))),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.softBgOf(context),
          borderRadius: AppRadius.smRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              PriceTaxMode.label(value),
              style: AppText.label.copyWith(color: AppColors.inkOf(context)),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: AppColors.inkMutedOf(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _DateField({super.key, required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdRadius,
      child: InputDecorator(
        decoration: InputDecoration(
          suffixIcon: Icon(
            Icons.calendar_month_outlined,
            color: AppColors.inkMutedOf(context),
          ),
        ),
        child: Text(
          MaterialLocalizations.of(context).formatMediumDate(date),
          style: AppText.body.copyWith(color: AppColors.inkOf(context)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// Flat icon + title + switch row (no card).
class _FlatSwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _FlatSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: Icon(icon, color: AppColors.brandOf(context)),
      title: Text(title, style: AppText.body),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: AppText.caption.copyWith(
                color: AppColors.inkMutedOf(context),
              ),
            ),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// An existing item's stock: read-only, changed only through Adjust.
class _LockedStockRow extends StatelessWidget {
  final String stock;
  final VoidCallback onAdjust;

  const _LockedStockRow({required this.stock, required this.onAdjust});

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.inkMutedOf(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.softBgOf(context),
        borderRadius: AppRadius.mdRadius,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current Stock',
                  style: AppText.caption.copyWith(color: muted),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      stock,
                      key: const ValueKey('item-locked-stock'),
                      style: AppText.subtitle.copyWith(
                        color: AppColors.inkOf(context),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(Icons.lock_outline_rounded, size: 14, color: muted),
                  ],
                ),
              ],
            ),
          ),
          OutlinedButton(
            key: const ValueKey('item-stock-adjust'),
            onPressed: onAdjust,
            child: const Text('Adjust'),
          ),
        ],
      ),
    );
  }
}

class _FormNote extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FormNote({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.inkMutedOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 20, color: muted),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(text, style: AppText.caption.copyWith(color: muted)),
          ),
        ],
      ),
    );
  }
}

/// Sticky footer: "Save & New" text action and the primary Save button.
class _ItemFormFooter extends StatelessWidget {
  final bool saving;
  final bool isEditing;
  final bool showSaveAndNew;
  final VoidCallback onSave;
  final VoidCallback onSaveAndNew;

  const _ItemFormFooter({
    required this.saving,
    required this.isEditing,
    required this.showSaveAndNew,
    required this.onSave,
    required this.onSaveAndNew,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border(top: BorderSide(color: AppColors.borderOf(context))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Row(
            children: [
              if (showSaveAndNew) ...[
                Expanded(
                  child: TextButton(
                    key: const ValueKey('item-save-another'),
                    onPressed: saving ? null : onSaveAndNew,
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: const Text('Save & New'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                flex: showSaveAndNew ? 2 : 1,
                child: FilledButton(
                  key: const ValueKey('quick-add-save'),
                  onPressed: saving ? null : onSave,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isEditing ? 'Update Item' : context.l10n.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
