import '../l10n/l10n.dart';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../theme/app_theme.dart';
import '../utils/test_keys.dart';
import '../db/database_helper.dart';
import '../models/godown.dart';
import '../models/bill_settings.dart';
import '../models/item_settings.dart';
import '../models/product.dart';
import '../models/product_purchase.dart';
import '../models/purchase_document.dart';
import '../models/purchase_composer_draft.dart';
import '../models/purchase_import_review.dart';
import '../models/pricing.dart';
import '../utils/csv_importer.dart';
import '../services/product_export.dart';
import '../services/cloud_service.dart';
import 'qr_sheet_screen.dart';
import 'shared/tax_selector.dart';
import '../utils/money.dart';
import '../services/home_search.dart';

import 'products/hsn_search_sheet.dart';
part 'products/product_models.dart';
part 'products/product_formatters.dart';
part 'products/product_filter_widgets.dart';
part 'products/new_purchase_screen.dart';
part 'products/purchase_restock_sheet.dart';
part 'products/purchase_import_review.dart';
part 'products/product_editor_widgets.dart';
part 'products/product_bulk_actions.dart';
part 'products/product_import_widgets.dart';
part 'products/stock_history_sheet.dart';
part 'products/product_cards.dart';
part 'products/stock_adjust_sheet.dart';
part 'products/item_form_screen.dart';
part 'products/bulk_actions_screen.dart';
part 'products/item_details_screen.dart';
part 'products/stock_transfer_sheet.dart';
part 'products/godowns_screen.dart';
part 'products/item_settings_screen.dart';

/// Billing reuses the full-screen item form but returns the committed
/// UUID-bearing row.
Future<Product?> showCheckoutQuickAdd(
  BuildContext context, {
  required String barcode,
  required CheckoutScope scope,
}) async {
  final db = DatabaseHelper.instance;
  final units = await db.getUnits();
  final categories = await db.getCategories();
  if (!context.mounted) return null;
  final result = await Navigator.of(context).push<Object?>(
    MaterialPageRoute<Object?>(
      builder: (_) => ItemFormScreen(
        units: units,
        categories: categories,
        scanBarcode: (_) async => null,
        initialBarcode: barcode,
        checkoutScope: scope,
      ),
    ),
  );
  return result is Product ? result : null;
}

/// Opens the standalone New Purchase flow from Purchases (decoupled from Items).
Future<void> openNewPurchaseFlow(BuildContext context) =>
    _ProductsScreenState.openNewPurchaseFlow(context);

class ProductsScreen extends StatefulWidget {
  final String? initialProductUuid;
  final bool initialLowStockOnly;
  final CheckoutScope? searchScope;
  final int refreshToken;
  final bool isActiveMainTab;
  final int openPurchaseFlowToken;
  final VoidCallback? onPurchaseFlowComplete;
  final VoidCallback? onBackToHome;

  const ProductsScreen({
    super.key,
    this.initialProductUuid,
    this.initialLowStockOnly = false,
    this.searchScope,
    this.refreshToken = 0,
    this.isActiveMainTab = true,
    this.openPurchaseFlowToken = 0,
    this.onPurchaseFlowComplete,
    this.onBackToHome,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  bool _openedSearchTarget = false;
  List<Product> _allProducts = [];
  List<Product> _filtered = [];
  List<String> _categories = [];
  List<String> _suppliers = [];
  List<String> _units = [];
  Set<int> _purchaseDateProductIds = {};
  final Set<String> _selectedCategories = {};
  final Set<String> _selectedSuppliers = {};
  final Set<int> _selectedProductIds = {};
  bool _isLoading = true;
  final _searchCtrl = TextEditingController();
  bool _searchOpen = false;
  bool _isOpeningRequestedPurchaseFlow = false;
  double _lowStockThreshold = 5;
  DateTime? _selectedPurchaseDate;
  _ProductSortMode _sortMode = _ProductSortMode.lastAdded;
  late bool _lowStockOnly = widget.initialLowStockOnly;

  /// [ItemType.product], [ItemType.service], or null for both.
  String? _typeFilter;

  bool get _selectionMode => _selectedProductIds.isNotEmpty;

  /// Every active filter (drives the removable chips row).
  int get _activeFilterCount =>
      _selectedCategories.length + _sheetFilterCount + (_lowStockOnly ? 1 : 0);

  /// Filters set from the Filter / Sort sheet (its pill's badge).
  int get _sheetFilterCount =>
      _selectedSuppliers.length +
      (_selectedPurchaseDate == null ? 0 : 1) +
      (_typeFilter == null ? 0 : 1);

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _searchCtrl.addListener(_applyFilter);
  }

  @override
  void didUpdateWidget(covariant ProductsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _loadProducts();
    }
    if (oldWidget.openPurchaseFlowToken != widget.openPurchaseFlowToken) {
      _openRequestedPurchaseFlow();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    if (!mounted) return;
    // Only the first load shows a skeleton; reloads swap the list quietly.
    if (_allProducts.isEmpty) setState(() => _isLoading = true);
    final db = DatabaseHelper.instance;
    try {
      if (widget.searchScope != null &&
          !await isCurrentHomeSearchScope(widget.searchScope!)) {
        throw StateError('Shop changed. Return to Home and search again.');
      }
      final allProducts = widget.searchScope == null
          ? await db.getAllProducts()
          : await db.getProductsForHomeSearch(widget.searchScope!.shopId);
      if (widget.searchScope != null &&
          !await isCurrentHomeSearchScope(widget.searchScope!)) {
        throw StateError('Shop changed. Return to Home and search again.');
      }
      final products = widget.searchScope == null
          ? allProducts
          : allProducts
                .where((p) => p.shopId == widget.searchScope!.shopId)
                .toList();
      final categories = await db.getCategories();
      final suppliers = await db.getSupplierNames();
      final units = await db.getUnits();
      final purchaseDateProductIds = _selectedPurchaseDate == null
          ? <int>{}
          : await db.getProductIdsPurchasedOn(_selectedPurchaseDate!);
      final lowStockThreshold = await db.getLowStockThreshold();
      if (widget.searchScope != null &&
          !await isCurrentHomeSearchScope(widget.searchScope!)) {
        throw StateError('Shop changed. Return to Home and search again.');
      }
      if (!mounted) return;
      setState(() {
        _allProducts = products;
        _categories = categories;
        _suppliers = suppliers;
        _units = units;
        _purchaseDateProductIds = purchaseDateProductIds;
        _lowStockThreshold = lowStockThreshold;
        _selectedCategories.removeWhere(
          (value) => !_categories.contains(value),
        );
        _selectedSuppliers.removeWhere((value) => !_suppliers.contains(value));
        final productIds = products
            .map((product) => product.id)
            .whereType<int>()
            .toSet();
        _selectedProductIds.removeWhere((id) => !productIds.contains(id));
        _isLoading = false;
      });
      _applyFilter();
      if (!_openedSearchTarget && widget.initialProductUuid != null) {
        _openedSearchTarget = true;
        final targets = products.where(
          (p) => p.uuid == widget.initialProductUuid,
        );
        if (targets.isEmpty) {
          throw StateError('This product is no longer available.');
        }
        if (!await isCurrentHomeSearchScope(widget.searchScope!) || !mounted) {
          return;
        }
        await _openItemDetails(targets.single);
      }
    } catch (e) {
      // Never leave the screen stuck on the loading spinner: clear the loading
      // flags and surface the failure instead of swallowing it.
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load items: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openRequestedPurchaseFlow() {
    if (_isOpeningRequestedPurchaseFlow) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _isOpeningRequestedPurchaseFlow) return;
      _isOpeningRequestedPurchaseFlow = true;
      try {
        await _loadProducts();
        if (!mounted) return;
        await _showQuickAdd();
      } finally {
        _isOpeningRequestedPurchaseFlow = false;
        widget.onPurchaseFlowComplete?.call();
      }
    });
  }

  void _applyFilter() {
    if (!mounted) return;
    final query = _searchCtrl.text.toLowerCase();
    setState(() {
      final filtered = _allProducts.where((p) {
        final matchesCategory =
            _selectedCategories.isEmpty ||
            (p.category != null && _selectedCategories.contains(p.category));
        final matchesSupplier =
            _selectedSuppliers.isEmpty ||
            (p.supplier != null && _selectedSuppliers.contains(p.supplier));
        final matchesPurchaseDate =
            _selectedPurchaseDate == null ||
            (p.id != null && _purchaseDateProductIds.contains(p.id));
        final matchesType = _typeFilter == null || p.itemType == _typeFilter;
        final matchesLowStock =
            !_lowStockOnly || p.isLowStock(_lowStockThreshold);
        final matchesSearch =
            query.isEmpty ||
            p.name.toLowerCase().contains(query) ||
            (p.itemCode?.toLowerCase().contains(query) ?? false) ||
            (p.barcode?.toLowerCase().contains(query) ?? false) ||
            (p.category?.toLowerCase().contains(query) ?? false) ||
            (p.unit?.toLowerCase().contains(query) ?? false) ||
            (p.supplier?.toLowerCase().contains(query) ?? false) ||
            p.sourceLabel.toLowerCase().contains(query);
        return matchesCategory &&
            matchesSupplier &&
            matchesPurchaseDate &&
            matchesType &&
            matchesLowStock &&
            matchesSearch;
      }).toList();
      filtered.sort(_compareProducts);
      _filtered = filtered;
    });
  }

  int _compareProducts(Product a, Product b) {
    switch (_sortMode) {
      case _ProductSortMode.lastAdded:
        return b.createdAt.compareTo(a.createdAt);
      case _ProductSortMode.firstAdded:
        return a.createdAt.compareTo(b.createdAt);
      case _ProductSortMode.nameAsc:
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      case _ProductSortMode.nameDesc:
        return b.name.toLowerCase().compareTo(a.name.toLowerCase());
    }
  }

  void _toggleProductSelection(Product product) {
    final id = product.id;
    if (id == null) return;
    setState(() {
      if (_selectedProductIds.contains(id)) {
        _selectedProductIds.remove(id);
      } else {
        _selectedProductIds.add(id);
      }
    });
  }

  void _selectAllFilteredProducts() {
    setState(() {
      _selectedProductIds.addAll(
        _filtered.map((product) => product.id).whereType<int>(),
      );
    });
  }

  void _clearProductSelection() {
    setState(_selectedProductIds.clear);
  }

  /// Category pill: pick one category (or all).
  Future<void> _showCategoryFilter() async {
    final current = _selectedCategories.length == 1
        ? _selectedCategories.first
        : null;
    const allValue = '__storely_all_categories__';
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                AppSpacing.sm,
              ),
              child: Text('Select Category', style: AppText.title),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                children: [
                  _SheetOptionTile(
                    label: 'All categories',
                    selected: _selectedCategories.isEmpty,
                    onTap: () => Navigator.pop(ctx, allValue),
                  ),
                  if (_categories.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        'No categories yet. Add one from an item\'s Other tab.',
                        style: AppText.caption.copyWith(
                          color: AppColors.inkMutedOf(ctx),
                        ),
                      ),
                    ),
                  for (final category in _categories)
                    _SheetOptionTile(
                      label: category,
                      selected: category == current,
                      onTap: () => Navigator.pop(ctx, category),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _selectedCategories.clear();
      if (selected != allValue) _selectedCategories.add(selected);
    });
    _applyFilter();
  }

  Future<void> _deleteSelectedProducts() async {
    final selectedIds = Set<int>.from(_selectedProductIds);
    if (selectedIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.delete_outline,
          color: AppColors.error,
          size: 34,
        ),
        title: const Text('Delete Selected Items'),
        content: Text(
          'Remove ${selectedIds.length} selected item${selectedIds.length == 1 ? '' : 's'}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      for (final id in selectedIds) {
        await DatabaseHelper.instance.deleteProduct(id);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete: ${friendlyError(error)}')),
      );
      await _loadProducts();
      return;
    }
    if (!mounted) return;
    _clearProductSelection();
    await _loadProducts();
    if (!mounted) return;
    final count = selectedIds.length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted $count item${count == 1 ? '' : 's'}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── CSV/Excel Import ──
  /// Picks a file and parses it into products. Shows a loading spinner over
  /// [dialogContext]. Returns null on cancel/empty/error.
  static Future<ImportParseResult?> _pickAndParseImportFile(
    BuildContext dialogContext,
  ) async {
    final ctx = dialogContext;
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt', 'xlsx'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;

    // Show loading
    if (ctx.mounted) {
      showDialog(
        context: ctx,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
    }

    try {
      final bytes =
          file.bytes ??
          (file.path != null
              ? await File(file.path!).readAsBytes()
              : throw Exception('Could not read the selected file'));
      final parsed = await CsvImporter.parseBytesDetailed(
        bytes,
        fileName: file.name,
        extension: file.extension,
      );

      if (ctx.mounted) Navigator.pop(ctx); // dismiss loading
      if (!ctx.mounted) return null;

      if (parsed.products.isEmpty && parsed.errors.isEmpty) {
        ScaffoldMessenger.of(
          ctx,
        ).showSnackBar(const SnackBar(content: Text('No items found in file')));
        return null;
      }
      return parsed;
    } catch (e) {
      if (ctx.mounted) {
        Navigator.pop(ctx); // dismiss loading
        _showImportErrorDialog(ctx, e);
      }
      return null;
    }
  }

  static void _showImportErrorDialog(BuildContext context, Object error) {
    if (!context.mounted) return;
    final message = error.toString().replaceFirst('Exception: ', '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: AppColors.error, size: 36),
        title: const Text('Import Failed'),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportProducts(ExportFormat format) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final shop = await DatabaseHelper.instance.getShopProfile();
      await ProductExport.share(
        _allProducts,
        format: format,
        shopName: shop?.name ?? 'Storely',
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not export: $error')),
      );
    }
  }

  Future<void> _showQuickAdd() async {
    await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => ItemFormScreen(
          units: _units,
          categories: _categories,
          scanBarcode: _scanBarcodeValue,
        ),
      ),
    );
    if (!mounted) return;
    await _loadProducts();
  }

  /// Opens the read-only details screen for [product]; editing and stock
  /// changes happen from there.
  Future<void> _openItemDetails(Product product) async {
    if (widget.searchScope != null &&
        !await isCurrentHomeSearchScope(widget.searchScope!)) {
      return;
    }
    if (!mounted) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ItemDetailsScreen(
          product: product,
          units: _units,
          categories: _categories,
          scanBarcode: _scanBarcodeValue,
        ),
      ),
    );
    if (!mounted || changed != true) return;
    await _loadProducts();
  }

  static Future<String?> _scanBarcodeValue(BuildContext sheetContext) {
    var scanned = false;
    return showModalBottomSheet<String>(
      context: sheetContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Container(
          height: MediaQuery.sizeOf(ctx).height * 0.62,
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(ctx),
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Scan Barcode',
                        style: TextStyle(
                          color: AppColors.inkOf(ctx),
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: MobileScanner(
                  onDetect: (capture) {
                    if (scanned) return;
                    final raw = capture.barcodes
                        .map((barcode) => barcode.rawValue)
                        .whereType<String>()
                        .firstOrNull;
                    if (raw == null || raw.trim().isEmpty) return;
                    scanned = true;
                    Navigator.pop(ctx, raw.trim());
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Filter / Sort pill: supplier, item type, purchase date and sort order.
  Future<void> _showProductFilters() async {
    final nextSuppliers = Set<String>.from(_selectedSuppliers);
    var nextPurchaseDate = _selectedPurchaseDate;
    var nextType = _typeFilter;
    var nextSort = _sortMode;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Text('Filter & Sort', style: AppText.title),
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                  ),
                  children: [
                    const _SheetSectionLabel('Item Type'),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final (value, label) in const [
                          (null, 'All'),
                          (ItemType.product, 'Products'),
                          (ItemType.service, 'Services'),
                        ])
                          ChoiceChip(
                            key: ValueKey('item-filter-type-${value ?? 'all'}'),
                            label: Text(label),
                            selected: nextType == value,
                            onSelected: (_) => setSheet(() => nextType = value),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const _SheetSectionLabel('Sort By'),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final mode in _ProductSortMode.values)
                          ChoiceChip(
                            label: Text(mode.label),
                            selected: nextSort == mode,
                            onSelected: (_) => setSheet(() => nextSort = mode),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _FilterSheetSection(
                      title: 'Supplier',
                      icon: Icons.storefront_outlined,
                      options: _suppliers,
                      selected: nextSuppliers,
                      emptyText: 'No suppliers yet',
                      onChanged: (value, selected) {
                        setSheet(() {
                          if (selected) {
                            nextSuppliers.add(value);
                          } else {
                            nextSuppliers.remove(value);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _PurchaseDateFilterTile(
                      date: nextPurchaseDate,
                      onPick: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: nextPurchaseDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );
                        if (picked == null || !ctx.mounted) return;
                        setSheet(() => nextPurchaseDate = picked);
                      },
                      onClear: nextPurchaseDate == null
                          ? null
                          : () => setSheet(() => nextPurchaseDate = null),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        setSheet(() {
                          nextSuppliers.clear();
                          nextPurchaseDate = null;
                          nextType = null;
                          nextSort = _ProductSortMode.lastAdded;
                        });
                      },
                      child: const Text('Reset'),
                    ),
                    const Spacer(),
                    FilledButton(
                      key: const ValueKey('item-filter-apply'),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Apply'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (applied != true) return;
    final ids = nextPurchaseDate == null
        ? <int>{}
        : await DatabaseHelper.instance.getProductIdsPurchasedOn(
            nextPurchaseDate!,
          );
    if (!mounted) return;
    setState(() {
      _selectedSuppliers
        ..clear()
        ..addAll(nextSuppliers);
      _selectedPurchaseDate = nextPurchaseDate;
      _purchaseDateProductIds = ids;
      _typeFilter = nextType;
      _sortMode = nextSort;
    });
    _applyFilter();
  }

  void _clearAllFilters() {
    setState(() {
      _selectedCategories.clear();
      _selectedSuppliers.clear();
      _selectedPurchaseDate = null;
      _purchaseDateProductIds = {};
      _typeFilter = null;
      _lowStockOnly = false;
    });
    _applyFilter();
  }

  void _openItemSettings() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ItemSettingsScreen()));
  }

  void _openBulkActions() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const BulkActionsScreen()));
  }

  void _showItemsHelp() {
    showAppInfoDialog(
      context,
      title: 'Items Help',
      intro:
          'Manage your item catalog, pricing, GST/cess, barcodes, and opening stock here. Record supplier purchases from Store → Purchases.',
      sections: const [
        AppInfoSection(
          title: 'Find and manage items',
          points: [
            'Search by name, item code, barcode, category, unit, supplier, or source.',
            'Use Low Stock, Category and Filter / Sort to narrow the list.',
            'Long press items to select several and delete them together.',
            'Item settings (⚙) holds category GST, godowns, item labels and units.',
          ],
        ),
      ],
    );
  }

  static Future<String?> _showAddOptionDialog(
    BuildContext context,
    String label,
  ) async {
    return showDialog<String>(
      context: context,
      builder: (ctx) => _AddOptionDialog(label: label),
    );
  }

  // Purchase drafts are device-local and resume automatically on this shop.
  static Future<void> openNewPurchaseFlow(BuildContext context) async {
    try {
      final db = DatabaseHelper.instance;
      final draft = await db.openPurchaseDraft();
      final catalog = await db.getAllProducts();
      final suppliers = await db.getSupplierNames();
      final categories = await db.getCategories();
      final units = await db.getUnits();
      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => NewPurchaseScreen(
            initialDraft: draft,
            catalog: List<Product>.from(catalog),
            suppliers: List<String>.from(suppliers),
            scanBarcode: _scanBarcodeValue,
            addSupplier: () async {
              final value = await _showAddOptionDialog(context, 'Supplier');
              if (value == null) return null;
              await db.addSupplier(value);
              if (!suppliers.contains(value)) suppliers.add(value);
              return value;
            },
            addProduct: (names, date, supplier) => _showPurchaseLineEditor(
              context,
              catalog: catalog,
              categories: categories,
              units: units,
              initialPurchaseDate: date,
              initialSupplier: supplier,
              stagedNames: names,
            ),
            editProduct: (line, names, date, supplier) =>
                _showPurchaseLineEditor(
                  context,
                  catalog: catalog,
                  categories: categories,
                  units: units,
                  product: line.product,
                  initialPurchaseDate: date,
                  initialSupplier: supplier,
                  stagedNames: names,
                ),
            pickAndParseImport: _pickAndParseImportFile,
            commitBatch: _commitPurchaseBatch,
          ),
        ),
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  /// Confirm the saved snapshot; draft revision and posting guard are checked
  /// inside the same SQLite transaction as stock and receipt creation.
  static Future<int> _commitPurchaseBatch(PurchaseComposerDraft draft) =>
      DatabaseHelper.instance.commitProductPurchaseBatch(
        [
          for (final line in draft.lines)
            ProductPurchaseCommit(
              product: line.product,
              quantityAdded: line.quantityAdded,
              restockTarget: line.restockTarget,
            ),
        ],
        purchaseDate: draft.date,
        importedRows: draft.importedRows,
        usePurchaseSupplier: true,
        purchaseSupplier: draft.supplier,
        composerDraft: draft,
      );

  // ── Purchase Line Editor ──
  // Saving never touches the DB: it returns a [_PurchaseDraft] for the batch
  // staging screen to commit later. [stagedNames] are names already in the
  // current batch, blocked as duplicates.
  static Future<_PurchaseDraft?> _showPurchaseLineEditor(
    BuildContext context, {
    required List<Product> catalog,
    required List<String> categories,
    required List<String> units,
    Product? product,
    DateTime? initialPurchaseDate,
    String? initialSupplier,
    Set<String> stagedNames = const {},
    Product? stagedRestockTarget,
  }) async {
    final isEditing = product != null;
    final db = DatabaseHelper.instance;
    final globalPricing = await db.getGlobalPricingSettings();
    final categoryGst = (await db.getItemSettings()).categoryGst;
    if (!context.mounted) return null;

    String gstText(Product? item) =>
        item == null || item.taxType != TaxType.taxable
        ? ''
        : _formatQuantityInput(item.gstPercent ?? 0);

    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final productCodeCtrl = TextEditingController(
      text: product?.productCode ?? '',
    );
    final barcodeCtrl = TextEditingController(text: product?.barcode ?? '');
    final hsnCtrl = TextEditingController(text: product?.hsnCode ?? '');
    final purchaseCtrl = TextEditingController(
      text: product != null ? product.purchasePrice.toString() : '',
    );
    final sellingPriceCtrl = TextEditingController(
      text: product?.sellingPrice.toStringAsFixed(2) ?? '',
    );
    final gstCtrl = TextEditingController(text: gstText(product));
    final qtyCtrl = TextEditingController(
      text: product != null ? product.quantity.toString() : '',
    );
    final totalCtrl = TextEditingController(
      text: product != null
          ? (product.purchasePrice * product.quantity).toStringAsFixed(2)
          : '',
    );
    var trackStock = product?.trackStock ?? true;
    final mrpCtrl = TextEditingController(
      text: product?.printedMrp == null
          ? ''
          : product!.printedMrp!.toStringAsFixed(2),
    );
    final batchCtrl = TextEditingController(
      text: product?.purchaseBatchNo ?? '',
    );
    DateTime? expiryDate = product?.purchaseExpiry;
    final reorderCtrl = TextEditingController(
      text: product?.reorderLevel == null
          ? ''
          : _formatQuantityInput(product!.reorderLevel!),
    );
    String? selectedCategory = product?.category;
    String? selectedSupplier = product?.supplier ?? initialSupplier;
    String? selectedUnit = product?.unit;
    Product? selectedExistingProduct = stagedRestockTarget;
    final lockedRestockTarget = stagedRestockTarget != null;
    var hideProductSuggestions = false;
    var gstEdited = product != null;
    final formKey = GlobalKey<FormState>();
    String? nameError;
    var syncingTotals = false;
    var hasUserEdited = false;
    var isSaving = false;
    final purchaseDate = initialPurchaseDate ?? DateTime.now();

    void markEdited() {
      hasUserEdited = true;
    }

    void setFieldText(TextEditingController controller, String value) {
      if (controller.text == value) return;
      controller.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }

    void updateTotalFromPriceAndQty() {
      if (syncingTotals) return;
      syncingTotals = true;
      final price = double.tryParse(purchaseCtrl.text);
      final quantity = double.tryParse(qtyCtrl.text);
      if (price != null && price > 0 && quantity != null && quantity >= 0) {
        setFieldText(totalCtrl, (price * quantity).toStringAsFixed(2));
      } else if (purchaseCtrl.text.isEmpty || qtyCtrl.text.isEmpty) {
        setFieldText(totalCtrl, '');
      }
      syncingTotals = false;
    }

    void updateQtyFromTotal() {
      if (syncingTotals) return;
      syncingTotals = true;
      final price = double.tryParse(purchaseCtrl.text);
      final total = double.tryParse(totalCtrl.text);
      if (price != null && price > 0 && total != null && total >= 0) {
        setFieldText(qtyCtrl, _formatQuantityInput(total / price));
      } else if (totalCtrl.text.isEmpty) {
        setFieldText(qtyCtrl, '');
      }
      syncingTotals = false;
    }

    /// With category GST on (Item settings), a new line takes the picked
    /// category's rate unless the GST field was already typed in.
    Future<void> selectCategory(String? value, StateSetter setSheet) async {
      selectedCategory = value;
      if (categoryGst && !gstEdited && value != null) {
        final defaults = await DatabaseHelper.instance.getCategoryPricing(
          value,
        );
        if (defaults?.taxType == TaxType.taxable ||
            defaults?.gstPercent != null) {
          setFieldText(
            gstCtrl,
            _formatQuantityInput(defaults!.gstPercent ?? 0),
          );
        }
      }
      if (context.mounted) setSheet(() {});
    }

    purchaseCtrl.addListener(updateTotalFromPriceAndQty);
    qtyCtrl.addListener(updateTotalFromPriceAndQty);

    final draft = await Navigator.of(context)
        .push<_PurchaseDraft>(
          MaterialPageRoute<_PurchaseDraft>(
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, setSheet) {
                Future<void> requestClose() async {
                  if (isSaving) return;
                  if (!hasUserEdited) {
                    Navigator.pop(ctx);
                    return;
                  }
                  final discard = await showDialog<bool>(
                    context: ctx,
                    builder: (dialogCtx) => AlertDialog(
                      icon: const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.amber,
                        size: 34,
                      ),
                      title: const Text('Discard changes?'),
                      content: const Text(
                        'Your item changes have not been saved.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogCtx, false),
                          child: const Text('Keep Editing'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dialogCtx, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.error,
                          ),
                          child: Text(context.l10n.discard),
                        ),
                      ],
                    ),
                  );
                  if (discard == true && ctx.mounted) Navigator.pop(ctx);
                }

                Future<void> saveProduct() async {
                  if (isSaving) return;
                  if (!formKey.currentState!.validate()) return;
                  final gstInput = gstCtrl.text.trim();
                  final gst = gstInput.isEmpty
                      ? null
                      : double.tryParse(gstInput);
                  if (gstInput.isNotEmpty &&
                      (gst == null || !isAllowedGstRate(gst))) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'GST must be one of ${allowedGstRates.map(_formatQuantityInput).join(', ')}%.',
                        ),
                      ),
                    );
                    return;
                  }
                  final name = nameCtrl.text.trim();
                  // Block a name already in this batch (unless it's the same
                  // staged item being edited). A catalog match becomes a
                  // restock on confirm, so it is not blocked here.
                  if (stagedNames.contains(name.toLowerCase())) {
                    setSheet(
                      () => nameError = '"$name" is already in this batch',
                    );
                    return;
                  }
                  setSheet(() => isSaving = true);
                  final existing = selectedExistingProduct;
                  final base = existing ?? product;
                  // A blank GST field keeps a restocked item's own tax type.
                  final taxType = gst != null
                      ? TaxType.taxable
                      : existing?.taxType ?? TaxType.none;
                  final line = Product(
                    id: base?.id,
                    uuid: base?.uuid,
                    shopId: base?.shopId ?? '',
                    productCode: _optionalControllerText(productCodeCtrl),
                    barcode: _optionalControllerText(barcodeCtrl),
                    hsnCode: _optionalControllerText(hsnCtrl),
                    name: name,
                    categoryId: base?.categoryId,
                    category: selectedCategory,
                    supplierId: base?.supplierId,
                    supplier: selectedSupplier,
                    unitId: base?.unitId,
                    unit: selectedUnit,
                    sellingPrice: double.parse(sellingPriceCtrl.text),
                    purchasePrice: double.parse(purchaseCtrl.text),
                    gstPercent: gst ?? existing?.gstPercent,
                    quantity: double.parse(qtyCtrl.text),
                    itemType: base?.itemType ?? ItemType.product,
                    taxType: taxType,
                    cessPercent: base?.cessPercent ?? 0,
                    salesTaxMode: base?.salesTaxMode ?? PriceTaxMode.withoutTax,
                    purchaseTaxMode:
                        base?.purchaseTaxMode ?? PriceTaxMode.withoutTax,
                    trackStock: trackStock,
                    reorderLevel: double.tryParse(reorderCtrl.text.trim()),
                    printedMrp: double.tryParse(mrpCtrl.text.trim()),
                    purchaseBatchNo: batchCtrl.text.trim().isEmpty
                        ? null
                        : batchCtrl.text.trim(),
                    purchaseExpiry: expiryDate,
                    source: base?.source ?? ProductSource.mobile,
                    createdAt: base?.createdAt,
                    updatedAt: base?.updatedAt,
                  );
                  hasUserEdited = false;
                  // A restock carries the added qty on the product so
                  // re-editing the staged row shows it; the commit recomputes
                  // the real total, so this value is display-only.
                  Navigator.pop(
                    ctx,
                    _PurchaseDraft(
                      product: line,
                      quantityAdded: line.quantity,
                      restockTarget: existing,
                    ),
                  );
                }

                return PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, result) {
                    if (!didPop) requestClose();
                  },
                  // Full-screen page (M1.0): never a cramped bottom sheet.
                  child: Scaffold(
                    backgroundColor: AppColors.surfaceOf(ctx),
                    body: SafeArea(
                      child: Form(
                        key: formKey,
                        child: Column(
                          children: [
                            _ProductSheetHeader(
                              title: isEditing ? 'Edit Item' : 'Add Item',
                              onClose: requestClose,
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  10,
                                  14,
                                  14,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (!isEditing)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        child: _PurchaseContextBar(
                                          date: purchaseDate,
                                          supplier: selectedSupplier,
                                        ),
                                      ),
                                    _EditorSection(
                                      title: 'Item Details',
                                      icon: Icons.inventory_2_outlined,
                                      trailing: selectedExistingProduct != null
                                          ? const _ModePill(
                                              label: 'Update stock',
                                              active: true,
                                            )
                                          : _SourcePill(
                                              label: isEditing
                                                  ? product.sourceLabel
                                                  : 'In-app',
                                              imported:
                                                  product?.isImported ?? false,
                                            ),
                                      child: Column(
                                        children: [
                                          TestKeys.tag(
                                            TestKeys.productNameField,
                                            TextFormField(
                                              controller: nameCtrl,
                                              textCapitalization:
                                                  TextCapitalization.words,
                                              decoration: InputDecoration(
                                                labelText: 'Item Name *',
                                                errorText: nameError,
                                                prefixIcon: const Icon(
                                                  Icons.label_outline_rounded,
                                                  size: 18,
                                                ),
                                              ),
                                              onChanged: (_) {
                                                markEdited();
                                                hideProductSuggestions = false;
                                                if (!lockedRestockTarget) {
                                                  selectedExistingProduct =
                                                      null;
                                                }
                                                if (nameError != null) {
                                                  setSheet(
                                                    () => nameError = null,
                                                  );
                                                } else {
                                                  setSheet(() {});
                                                }
                                              },
                                              validator: (v) =>
                                                  (v == null ||
                                                      v.trim().isEmpty)
                                                  ? 'Required'
                                                  : null,
                                            ),
                                            textField: true,
                                          ),
                                          if (!isEditing &&
                                              !hideProductSuggestions &&
                                              () {
                                                final q = nameCtrl.text
                                                    .trim()
                                                    .toLowerCase();
                                                if (q.isEmpty) return false;
                                                return catalog.any(
                                                  (p) => p.name
                                                      .toLowerCase()
                                                      .contains(q),
                                                );
                                              }()) ...[
                                            const SizedBox(height: 10),
                                            _ProductSuggestionList(
                                              products: catalog
                                                  .where(
                                                    (p) => p.name
                                                        .toLowerCase()
                                                        .contains(
                                                          nameCtrl.text
                                                              .trim()
                                                              .toLowerCase(),
                                                        ),
                                                  )
                                                  .take(4)
                                                  .toList(),
                                              summaries: const {},
                                              onSelected: (match) {
                                                setSheet(() {
                                                  selectedExistingProduct =
                                                      match;
                                                  hideProductSuggestions = true;
                                                  nameError = null;
                                                  setFieldText(
                                                    nameCtrl,
                                                    match.name,
                                                  );
                                                  setFieldText(
                                                    productCodeCtrl,
                                                    match.productCode ?? '',
                                                  );
                                                  setFieldText(
                                                    barcodeCtrl,
                                                    match.barcode ?? '',
                                                  );
                                                  setFieldText(
                                                    hsnCtrl,
                                                    match.hsnCode ?? '',
                                                  );
                                                  setFieldText(
                                                    purchaseCtrl,
                                                    match.purchasePrice
                                                        .toStringAsFixed(2),
                                                  );
                                                  setFieldText(
                                                    sellingPriceCtrl,
                                                    match.sellingPrice
                                                        .toStringAsFixed(2),
                                                  );
                                                  setFieldText(qtyCtrl, '');
                                                  setFieldText(totalCtrl, '');
                                                  selectedCategory =
                                                      match.category;
                                                  selectedUnit = match.unit;
                                                  gstEdited = true;
                                                  setFieldText(
                                                    gstCtrl,
                                                    gstText(match),
                                                  );
                                                });
                                              },
                                            ),
                                          ],
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: TextFormField(
                                                  controller: productCodeCtrl,
                                                  textCapitalization:
                                                      TextCapitalization
                                                          .characters,
                                                  decoration:
                                                      const InputDecoration(
                                                        labelText:
                                                            'Product Code',
                                                        prefixIcon: Icon(
                                                          Icons.tag_outlined,
                                                          size: 18,
                                                        ),
                                                      ),
                                                  onChanged: (_) {
                                                    markEdited();
                                                    setSheet(() {});
                                                  },
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: TestKeys.tag(
                                                  TestKeys.productBarcodeField,
                                                  TextFormField(
                                                    controller: barcodeCtrl,
                                                    keyboardType:
                                                        TextInputType.text,
                                                    decoration: InputDecoration(
                                                      labelText: 'Barcode',
                                                      prefixIcon: const Icon(
                                                        Icons
                                                            .qr_code_scanner_rounded,
                                                        size: 18,
                                                      ),
                                                      suffixIcon: IconButton(
                                                        tooltip: context
                                                            .l10n
                                                            .scanBarcode,
                                                        icon: const Icon(
                                                          Icons
                                                              .center_focus_strong,
                                                        ),
                                                        onPressed: () async {
                                                          final value =
                                                              await _scanBarcodeValue(
                                                                ctx,
                                                              );
                                                          if (value == null ||
                                                              !ctx.mounted) {
                                                            return;
                                                          }
                                                          markEdited();
                                                          setFieldText(
                                                            barcodeCtrl,
                                                            value,
                                                          );
                                                          setSheet(() {});
                                                        },
                                                      ),
                                                    ),
                                                    onTapOutside: (_) =>
                                                        FocusScope.of(
                                                          ctx,
                                                        ).unfocus(),
                                                    onChanged: (_) {
                                                      markEdited();
                                                      setSheet(() {});
                                                    },
                                                    onFieldSubmitted: (_) =>
                                                        FocusScope.of(
                                                          ctx,
                                                        ).unfocus(),
                                                  ),
                                                  textField: true,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          TextFormField(
                                            controller: hsnCtrl,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                              LengthLimitingTextInputFormatter(
                                                8,
                                              ),
                                            ],
                                            decoration: const InputDecoration(
                                              labelText: 'HSN/SAC Code',
                                              prefixIcon: Icon(
                                                Icons.numbers_outlined,
                                                size: 18,
                                              ),
                                            ),
                                            onChanged: (_) {
                                              markEdited();
                                              setSheet(() {});
                                            },
                                          ),
                                          const SizedBox(height: 10),
                                          _OptionDropdown(
                                            label: 'Category',
                                            value: selectedCategory,
                                            options: categories,
                                            onChanged: (value) {
                                              markEdited();
                                              selectCategory(value, setSheet);
                                            },
                                            onAdd: () async {
                                              final value =
                                                  await _showAddOptionDialog(
                                                    ctx,
                                                    'Category',
                                                  );
                                              if (value == null ||
                                                  !ctx.mounted) {
                                                return;
                                              }
                                              await DatabaseHelper.instance
                                                  .addCategoryOption(value);
                                              if (!ctx.mounted) {
                                                return;
                                              }
                                              if (!categories.contains(value)) {
                                                categories.add(value);
                                                categories.sort();
                                              }
                                              await selectCategory(
                                                value,
                                                setSheet,
                                              );
                                              markEdited();
                                            },
                                          ),
                                          const SizedBox(height: 10),
                                          TestKeys.tag(
                                            TestKeys.productCostField,
                                            TextFormField(
                                              controller: purchaseCtrl,
                                              keyboardType:
                                                  const TextInputType.numberWithOptions(
                                                    decimal: true,
                                                  ),
                                              inputFormatters: [
                                                FilteringTextInputFormatter.allow(
                                                  RegExp(r'^\d*\.?\d{0,2}'),
                                                ),
                                              ],
                                              decoration: const InputDecoration(
                                                labelText: 'Purchase Price *',
                                                prefixText: '₹',
                                                prefixIcon: Icon(
                                                  Icons.inventory_2_outlined,
                                                  size: 18,
                                                ),
                                              ),
                                              onChanged: (_) {
                                                markEdited();
                                                setSheet(() {});
                                              },
                                              validator: (value) {
                                                final number = double.tryParse(
                                                  value ?? '',
                                                );
                                                return number == null ||
                                                        number <= 0
                                                    ? 'Invalid'
                                                    : null;
                                              },
                                            ),
                                            textField: true,
                                          ),
                                          const SizedBox(height: 10),
                                          _OptionDropdown(
                                            label: context.l10n.unit,
                                            value: selectedUnit,
                                            options: units,
                                            noValueLabel: 'No Unit',
                                            addLabel: 'Add custom',
                                            onChanged: (value) {
                                              markEdited();
                                              setSheet(
                                                () => selectedUnit = value,
                                              );
                                            },
                                            onAdd: () async {
                                              final value =
                                                  await _showAddOptionDialog(
                                                    ctx,
                                                    'Unit',
                                                  );
                                              if (value == null ||
                                                  !ctx.mounted) {
                                                return;
                                              }
                                              await DatabaseHelper.instance
                                                  .addUnitOption(value);
                                              if (!ctx.mounted) {
                                                return;
                                              }
                                              if (!units.any(
                                                (unit) =>
                                                    unit.toLowerCase() ==
                                                    value.toLowerCase(),
                                              )) {
                                                units.add(value);
                                                units.sort(
                                                  (a, b) =>
                                                      a.toLowerCase().compareTo(
                                                        b.toLowerCase(),
                                                      ),
                                                );
                                              }
                                              markEdited();
                                              setSheet(
                                                () => selectedUnit = value,
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 10),
                                          _MrpAndBatchFields(
                                            mrpController: mrpCtrl,
                                            batchController: batchCtrl,
                                            expiryDate: expiryDate,
                                            showBatch: true,
                                            onExpiryChanged: (value) {
                                              markEdited();
                                              setSheet(
                                                () => expiryDate = value,
                                              );
                                            },
                                            onChanged: markEdited,
                                          ),
                                          const SizedBox(height: 10),
                                          _StockTrackingFields(
                                            trackStock: trackStock,
                                            reorderController: reorderCtrl,
                                            onTrackStockChanged: (value) {
                                              markEdited();
                                              setSheet(
                                                () => trackStock = value,
                                              );
                                            },
                                            onChanged: markEdited,
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: TestKeys.tag(
                                                  TestKeys.productQtyField,
                                                  TextFormField(
                                                    controller: qtyCtrl,
                                                    keyboardType:
                                                        const TextInputType.numberWithOptions(
                                                          decimal: true,
                                                        ),
                                                    inputFormatters: [
                                                      FilteringTextInputFormatter.allow(
                                                        RegExp(
                                                          r'^\d*\.?\d{0,3}',
                                                        ),
                                                      ),
                                                    ],
                                                    decoration:
                                                        const InputDecoration(
                                                          labelText:
                                                              'Quantity *',
                                                          prefixIcon: Icon(
                                                            Icons
                                                                .layers_outlined,
                                                            size: 18,
                                                          ),
                                                        ),
                                                    onChanged: (_) {
                                                      markEdited();
                                                      setSheet(() {});
                                                    },
                                                    validator: (v) {
                                                      if (v == null ||
                                                          v.isEmpty) {
                                                        return 'Required';
                                                      }
                                                      final n = double.tryParse(
                                                        v,
                                                      );
                                                      return (n == null ||
                                                              n < 0)
                                                          ? 'Invalid'
                                                          : null;
                                                    },
                                                  ),
                                                  textField: true,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: TextFormField(
                                                  controller: totalCtrl,
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                        decimal: true,
                                                      ),
                                                  inputFormatters: [
                                                    FilteringTextInputFormatter.allow(
                                                      RegExp(r'^\d*\.?\d{0,2}'),
                                                    ),
                                                  ],
                                                  decoration:
                                                      const InputDecoration(
                                                        labelText:
                                                            'Stock Value (₹)',
                                                        prefixIcon: Icon(
                                                          Icons
                                                              .calculate_outlined,
                                                          size: 18,
                                                        ),
                                                      ),
                                                  onChanged: (_) {
                                                    markEdited();
                                                    updateQtyFromTotal();
                                                    setSheet(() {});
                                                  },
                                                  validator: (v) {
                                                    if (v == null ||
                                                        v.isEmpty) {
                                                      return null;
                                                    }
                                                    final n = double.tryParse(
                                                      v,
                                                    );
                                                    return (n == null || n < 0)
                                                        ? 'Invalid'
                                                        : null;
                                                  },
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _EditorSection(
                                      title: 'Selling Price',
                                      icon: Icons.payments_outlined,
                                      trailing: _ModePill(
                                        label: globalPricing.gstRegistered
                                            ? 'GST registered'
                                            : 'GST not registered',
                                        active: globalPricing.gstRegistered,
                                      ),
                                      child: Column(
                                        children: [
                                          TextFormField(
                                            key: const ValueKey(
                                              'purchase-line-selling-price',
                                            ),
                                            controller: sellingPriceCtrl,
                                            keyboardType:
                                                const TextInputType.numberWithOptions(
                                                  decimal: true,
                                                ),
                                            inputFormatters: [
                                              FilteringTextInputFormatter.allow(
                                                RegExp(r'^\d*\.?\d{0,2}'),
                                              ),
                                            ],
                                            decoration: const InputDecoration(
                                              labelText: 'Selling Price *',
                                              prefixText: '₹',
                                              prefixIcon: Icon(
                                                Icons.sell_outlined,
                                                size: 18,
                                              ),
                                            ),
                                            onChanged: (_) {
                                              markEdited();
                                              setSheet(() {});
                                            },
                                            validator: (value) {
                                              final number = double.tryParse(
                                                value ?? '',
                                              );
                                              return number == null ||
                                                      number <= 0
                                                  ? 'Invalid'
                                                  : null;
                                            },
                                          ),
                                          const SizedBox(height: 10),
                                          TextFormField(
                                            key: const ValueKey(
                                              'purchase-line-gst',
                                            ),
                                            controller: gstCtrl,
                                            keyboardType:
                                                const TextInputType.numberWithOptions(
                                                  decimal: true,
                                                ),
                                            decoration: const InputDecoration(
                                              labelText: 'GST %',
                                              hintText: 'Blank = no GST',
                                              suffixText: '%',
                                              prefixIcon: Icon(
                                                Icons.percent_rounded,
                                                size: 18,
                                              ),
                                            ),
                                            onChanged: (_) {
                                              markEdited();
                                              gstEdited = true;
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            TestKeys.tag(
                              TestKeys.saveBtn,
                              _ProductSheetActionBar(
                                sellingPrice:
                                    double.tryParse(sellingPriceCtrl.text) ?? 0,
                                unit: selectedUnit,
                                isEditing: isEditing,
                                isSaving: isSaving,
                                onPressed: saveProduct,
                              ),
                              button: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        )
        .whenComplete(() {
          Future<void>.delayed(const Duration(milliseconds: 350), () {
            purchaseCtrl.removeListener(updateTotalFromPriceAndQty);
            qtyCtrl.removeListener(updateTotalFromPriceAndQty);
            nameCtrl.dispose();
            productCodeCtrl.dispose();
            barcodeCtrl.dispose();
            purchaseCtrl.dispose();
            sellingPriceCtrl.dispose();
            gstCtrl.dispose();
            qtyCtrl.dispose();
            reorderCtrl.dispose();
            mrpCtrl.dispose();
            batchCtrl.dispose();
            totalCtrl.dispose();
          });
        });
    return draft;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.searchScope != null &&
        !(DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true)) {
      return Scaffold(
        appBar: navyAppBar(title: 'Item'),
        body: const Center(child: Text('Return to Home and search again.')),
      );
    }

    return PopScope(
      canPop:
          !widget.isActiveMainTab ||
          (!_selectionMode && !_searchOpen && widget.onBackToHome == null),
      onPopInvokedWithResult: (didPop, result) {
        if (!widget.isActiveMainTab) return;
        if (didPop) return;
        if (_searchOpen) {
          setState(() {
            _searchOpen = false;
            _searchCtrl.clear();
          });
          return;
        }
        if (_selectionMode) {
          _clearProductSelection();
          return;
        }
        widget.onBackToHome?.call();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: _selectionMode
              ? Text('${_selectedProductIds.length} selected')
              : _searchOpen
              ? TestKeys.tag(
                  TestKeys.productSearchField,
                  TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    style: AppText.body.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                    cursorColor: AppColors.tintOf(context),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      hintText: 'Search items...',
                      hintStyle: AppText.body.copyWith(
                        color: AppColors.secondaryLabelOf(context),
                      ),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                  textField: true,
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.initialLowStockOnly && _lowStockOnly
                          ? context.l10n.needsAttention
                          : context.l10n.navProducts,
                    ),
                    if (_allProducts.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.sm),
                      HeaderCount(
                        widget.initialLowStockOnly && _lowStockOnly
                            ? _filtered.length
                            : _allProducts.length,
                      ),
                    ],
                  ],
                ),
          actions: [
            if (_selectionMode) ...[
              IconButton(
                onPressed: _clearProductSelection,
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Clear selection',
              ),
            ] else ...[
              IconButton(
                key: const ValueKey('items-search-toggle'),
                onPressed: () {
                  setState(() {
                    _searchOpen = !_searchOpen;
                    if (!_searchOpen) _searchCtrl.clear();
                  });
                },
                tooltip: _searchOpen ? 'Close search' : 'Search items',
                icon: Icon(
                  _searchOpen ? Icons.close_rounded : Icons.search_rounded,
                ),
              ),
              IconButton(
                key: const ValueKey('items-settings'),
                onPressed: _openItemSettings,
                tooltip: 'Item settings',
                icon: const Icon(Icons.settings_outlined),
              ),
              PopupMenuButton<_ItemsMenuAction>(
                key: const ValueKey('items-overflow-menu'),
                tooltip: context.l10n.more,
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (action) {
                  switch (action) {
                    case _ItemsMenuAction.exportExcel:
                      _exportProducts(ExportFormat.xlsx);
                    case _ItemsMenuAction.exportCsv:
                      _exportProducts(ExportFormat.csv);
                    case _ItemsMenuAction.help:
                      _showItemsHelp();
                  }
                },
                itemBuilder: (_) => [
                  if (_allProducts.isNotEmpty) ...const [
                    PopupMenuItem(
                      value: _ItemsMenuAction.exportExcel,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.table_chart_outlined),
                        title: Text('Export to Excel'),
                      ),
                    ),
                    PopupMenuItem(
                      value: _ItemsMenuAction.exportCsv,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.file_download_outlined),
                        title: Text('Export to CSV'),
                      ),
                    ),
                  ],
                  const PopupMenuItem(
                    value: _ItemsMenuAction.help,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.info_outline_rounded),
                      title: Text('Help'),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ],
        ),
        // The action bar is laid over the body, not put in the floating
        // action button slot: that slot scales and rotates its child in
        // every time the tab opens.
        body: Stack(
          children: [
            Positioned.fill(
              child: _isLoading
                  ? const AppSkeletonList()
                  : _allProducts.isEmpty
                  ? _buildEmpty()
                  : _buildContent(),
            ),
            if (!_selectionMode && widget.isActiveMainTab)
              Positioned(
                left: 0,
                right: 0,
                bottom: AppSpacing.lg,
                child: _ItemsBottomActions(
                  onCreate: _showQuickAdd,
                  onBulkAction: _openBulkActions,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    // No CTA here: the bottom action bar already offers Create New Item.
    return const Padding(
      padding: EdgeInsets.only(bottom: 96),
      child: AppEmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'No items yet',
        message: 'Create your first item, or import a list with Bulk Action.',
      ),
    );
  }

  Widget _buildContent() {
    final categoryLabel = _selectedCategories.isEmpty
        ? 'Category'
        : _selectedCategories.length == 1
        ? _selectedCategories.first
        : '${_selectedCategories.length} categories';
    final showPurchasePrice =
        DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_selectionMode)
          _ItemsFilterBar(
            children: [
              _FilterPill(
                key: const ValueKey('items-filter-low-stock'),
                label: context.l10n.homeLowStockFilter,
                icon: Icons.trending_down_rounded,
                active: _lowStockOnly,
                onTap: () {
                  setState(() => _lowStockOnly = !_lowStockOnly);
                  _applyFilter();
                },
              ),
              _FilterPill(
                key: const ValueKey('items-filter-category'),
                label: categoryLabel,
                trailingIcon: Icons.keyboard_arrow_down_rounded,
                active: _selectedCategories.isNotEmpty,
                onTap: _showCategoryFilter,
              ),
              TestKeys.tag(
                TestKeys.productFilterBtn,
                _FilterPill(
                  label: _sheetFilterCount > 0
                      ? 'Filter / Sort ($_sheetFilterCount)'
                      : 'Filter / Sort',
                  trailingIcon: Icons.tune_rounded,
                  active: _sheetFilterCount > 0,
                  onTap: _showProductFilters,
                ),
                button: true,
              ),
            ],
          ),
        if (_activeFilterCount > 0 && !_selectionMode)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (_lowStockOnly)
                  _ActiveFilterChip(
                    label: 'Low stock',
                    onDeleted: () {
                      setState(() => _lowStockOnly = false);
                      _applyFilter();
                    },
                  ),
                if (_selectedCategories.isNotEmpty)
                  _ActiveFilterChip(
                    label: 'Category: $categoryLabel',
                    onDeleted: () {
                      setState(_selectedCategories.clear);
                      _applyFilter();
                    },
                  ),
                if (_typeFilter != null)
                  _ActiveFilterChip(
                    label: _typeFilter == ItemType.service
                        ? 'Services'
                        : 'Products',
                    onDeleted: () {
                      setState(() => _typeFilter = null);
                      _applyFilter();
                    },
                  ),
                if (_selectedSuppliers.isNotEmpty)
                  _ActiveFilterChip(
                    label: _selectedSuppliers.length == 1
                        ? 'Supplier: ${_selectedSuppliers.first}'
                        : 'Supplier: ${_selectedSuppliers.length}',
                    onDeleted: () {
                      setState(_selectedSuppliers.clear);
                      _applyFilter();
                    },
                  ),
                if (_selectedPurchaseDate != null)
                  _ActiveFilterChip(
                    label: 'Date: ${_formatShortDate(_selectedPurchaseDate!)}',
                    onDeleted: () {
                      setState(() {
                        _selectedPurchaseDate = null;
                        _purchaseDateProductIds = {};
                      });
                      _applyFilter();
                    },
                  ),
                if (_activeFilterCount > 1)
                  _ActiveFilterChip(
                    label: 'Clear all',
                    onDeleted: _clearAllFilters,
                    isClearAction: true,
                  ),
              ],
            ),
          ),
        if (_selectionMode)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: _BulkSelectionBar(
              count: _selectedProductIds.length,
              allVisibleSelected:
                  _filtered.isNotEmpty &&
                  _filtered
                      .map((product) => product.id)
                      .whereType<int>()
                      .every(_selectedProductIds.contains),
              onSelectAll: _selectAllFilteredProducts,
              onClear: _clearProductSelection,
              onDelete: _deleteSelectedProducts,
            ),
          ),
        Expanded(
          child: _filtered.isEmpty
              ? AppEmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matching items',
                  message: _activeFilterCount > 0
                      ? 'Try removing a filter.'
                      : 'Try a different name, code or barcode.',
                  secondaryAction: _activeFilterCount > 0
                      ? TextButton(
                          onPressed: _clearAllFilters,
                          child: const Text('Clear filters'),
                        )
                      : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.xs,
                    // Room for the floating Create / Bulk Action bar.
                    bottom: 112,
                  ),
                  itemCount: _filtered.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    indent: AppSpacing.lg,
                    endIndent: AppSpacing.lg,
                  ),
                  itemBuilder: (_, i) {
                    final product = _filtered[i];
                    return TestKeys.tag(
                      TestKeys.productRow(product.id ?? i),
                      _ProductRow(
                        product: product,
                        lowStockThreshold: _lowStockThreshold,
                        showPurchasePrice: showPurchasePrice,
                        selectionMode: _selectionMode,
                        isSelected:
                            product.id != null &&
                            _selectedProductIds.contains(product.id),
                        onTap: () => _selectionMode
                            ? _toggleProductSelection(product)
                            : _openItemDetails(product),
                        onLongPress: () => _toggleProductSelection(product),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

enum _ItemsMenuAction { exportExcel, exportCsv, help }
