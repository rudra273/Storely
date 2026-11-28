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
  final CheckoutScope? searchScope;
  final int refreshToken;
  final bool isActiveMainTab;
  final int openPurchaseFlowToken;
  final VoidCallback? onPurchaseFlowComplete;
  final VoidCallback? onBackToHome;

  const ProductsScreen({
    super.key,
    this.initialProductUuid,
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
  bool _isUpdatingPrices = false;
  bool _isOpeningRequestedPurchaseFlow = false;
  double _lowStockThreshold = 5;
  DateTime? _selectedPurchaseDate;
  _ProductSortMode _sortMode = _ProductSortMode.lastAdded;
  bool _lowStockOnly = false;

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
    setState(() {
      if (_allProducts.isEmpty) {
        _isLoading = true;
      } else {
        _isUpdatingPrices = true;
      }
    });
    final db = DatabaseHelper.instance;
    try {
      if (widget.searchScope != null) {
        if (!await isCurrentHomeSearchScope(widget.searchScope!)) {
          throw StateError('Shop changed. Return to Home and search again.');
        }
      } else {
        await db.refreshAllProductSellingPrices();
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
      final suppliers = await db.getSuppliers();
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
        _isUpdatingPrices = false;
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
        await _openItemEditor(targets.single);
      }
    } catch (e) {
      // Never leave the screen stuck on the loading spinner: clear the loading
      // flags and surface the failure instead of swallowing it.
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isUpdatingPrices = false;
      });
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

  Future<void> _showBulkCategoryPicker() async {
    final selected = await _showBulkOptionPicker(
      title: 'Set Category',
      options: _categories,
      emptyLabel: 'No Category',
      addLabel: 'Add Category',
      onAdd: DatabaseHelper.instance.addCategoryOption,
    );
    if (selected == null) return;
    await _bulkUpdateProducts(changeCategory: true, category: selected);
  }

  Future<void> _showBulkSupplierPicker() async {
    final selected = await _showBulkOptionPicker(
      title: 'Set Supplier',
      options: _suppliers,
      emptyLabel: 'No Supplier',
      addLabel: 'Add Supplier',
      onAdd: DatabaseHelper.instance.addSupplierOption,
    );
    if (selected == null) return;
    await _bulkUpdateProducts(changeSupplier: true, supplier: selected);
  }

  Future<String?> _showBulkOptionPicker({
    required String title,
    required List<String> options,
    required String emptyLabel,
    required String addLabel,
    required Future<void> Function(String value) onAdd,
  }) {
    return showModalBottomSheet<String?>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.75,
          ),
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(ctx),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrongOf(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.block_rounded),
                title: Text(emptyLabel),
                onTap: () => Navigator.pop(ctx, ''),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (_, index) {
                    final option = options[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(option, overflow: TextOverflow.ellipsis),
                      onTap: () => Navigator.pop(ctx, option),
                    );
                  },
                ),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.add_rounded),
                title: Text(addLabel),
                onTap: () async {
                  final value = await _showAddOptionDialog(
                    ctx,
                    title.replaceFirst('Set ', ''),
                  );
                  if (value == null || !mounted || !ctx.mounted) return;
                  await onAdd(value);
                  if (ctx.mounted) Navigator.pop(ctx, value);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _bulkUpdateProducts({
    bool changeCategory = false,
    String? category,
    bool changeSupplier = false,
    String? supplier,
  }) async {
    final selectedIds = Set<int>.from(_selectedProductIds);
    if (selectedIds.isEmpty) return;

    try {
      for (final product in _allProducts.where(
        (product) => product.id != null && selectedIds.contains(product.id),
      )) {
        await DatabaseHelper.instance.updateProduct(
          _productWithBulkFields(
            product,
            changeCategory: changeCategory,
            category: category?.isEmpty == true ? null : category,
            changeSupplier: changeSupplier,
            supplier: supplier?.isEmpty == true ? null : supplier,
          ),
          expectedUpdatedAt: product.updatedAt,
        );
      }
      _clearProductSelection();
      await _loadProducts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated ${selectedIds.length} items'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      _showImportError(e);
    }
  }

  /// "Set GST" bulk action: one batch update of tax type, GST % and cess %
  /// on the selected items. Issued bills keep their own GST snapshots.
  Future<void> _showBulkGstPicker() async {
    final selectedIds = Set<int>.from(_selectedProductIds);
    if (selectedIds.isEmpty) return;
    final selection = await showTaxSelectionSheet(
      context,
      title: 'Set GST',
      subtitle:
          'Applies to ${selectedIds.length} selected item${selectedIds.length == 1 ? '' : 's'}. '
          'Bills already issued keep their GST.',
    );
    if (selection == null || !mounted) return;
    try {
      final changed = await DatabaseHelper.instance.bulkSetProductTax(
        selectedIds,
        taxType: selection.taxType,
        gstPercent: selection.gstPercent,
        cessPercent: selection.cessPercent,
      );
      _clearProductSelection();
      await _loadProducts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Set ${selection.label} on $changed item${changed == 1 ? '' : 's'}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      _showImportError(e);
    }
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
    if (confirmed != true) return;

    try {
      for (final id in selectedIds) {
        await DatabaseHelper.instance.deleteProduct(id);
      }
      _clearProductSelection();
      await _loadProducts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted ${selectedIds.length} items'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      _showImportError(e);
    }
  }

  Product _productWithBulkFields(
    Product product, {
    required bool changeCategory,
    String? category,
    required bool changeSupplier,
    String? supplier,
  }) {
    return product.copyWith(
      clearCategory: changeCategory && category == null,
      category: changeCategory ? category : null,
      clearSupplier: changeSupplier && supplier == null,
      supplier: changeSupplier ? supplier : null,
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

  void _showImportError(Object error) => _showImportErrorDialog(context, error);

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

  void _openQrSheet() {
    if (_allProducts.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Add items first!')));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => QrSheetScreen(products: _allProducts)),
    );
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

  /// Opens the full-screen item form for [product].
  Future<void> _openItemEditor(Product product) async {
    if (widget.searchScope != null &&
        (!(DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true) ||
            !await isCurrentHomeSearchScope(widget.searchScope!))) {
      return;
    }
    if (!mounted) return;
    final saved = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => ItemFormScreen(
          product: product,
          units: _units,
          categories: _categories,
          scanBarcode: _scanBarcodeValue,
        ),
      ),
    );
    if (!mounted || saved == null) return;
    await _loadProducts();
  }

  Future<void> _adjustStock(Product product) async {
    final adjusted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _StockAdjustSheet(product: product),
    );
    if (!mounted || adjusted != true) return;
    await _loadProducts();
  }

  Future<void> _showStockHistory(Product product) async {
    final id = product.id;
    if (id == null) return;
    final movements = await DatabaseHelper.instance.getStockMovementsForProduct(
      id,
    );
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _StockMovementHistorySheet(product: product, movements: movements),
    );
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
            'Long press items to select multiple rows for bulk category, GST, supplier, or delete actions.',
            'Item labels opens QR or barcode sheets for printing.',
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
      final suppliers = await db.getSuppliers();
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
              await db.addSupplierOption(value);
              if (!suppliers.contains(value)) suppliers.add(value);
              return value;
            },
            addProduct: (names, date, supplier) => _showPurchaseLineEditor(
              context,
              catalog: catalog,
              categories: categories,
              units: units,
              stageOnly: true,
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
                  stageOnly: true,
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
  // When [stageOnly] is true, saving does NOT touch the DB; it returns a
  // [_PurchaseDraft] for the caller (the batch staging screen) to commit later.
  // [stagedNames] are names already in the current batch, blocked as duplicates.
  static Future<_PurchaseDraft?> _showPurchaseLineEditor(
    BuildContext context, {
    required List<Product> catalog,
    required List<String> categories,
    required List<String> units,
    Product? product,
    DateTime? initialPurchaseDate,
    String? initialSupplier,
    bool stageOnly = false,
    Set<String> stagedNames = const {},
    Product? stagedRestockTarget,
  }) async {
    final isCatalogEditing = product != null && !stageOnly;
    final isEditing = product != null;
    final db = DatabaseHelper.instance;
    final globalPricing = await db.getGlobalPricingSettings();
    var selectedCategoryPricing = product?.category == null
        ? null
        : await db.getCategoryPricing(product!.category!);
    if (!context.mounted) return null;

    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final productCodeCtrl = TextEditingController(
      text: product?.productCode ?? '',
    );
    final barcodeCtrl = TextEditingController(text: product?.barcode ?? '');
    final hsnCtrl = TextEditingController(text: product?.hsnCode ?? '');
    final purchaseCtrl = TextEditingController(
      text: product != null ? product.purchasePrice.toString() : '',
    );
    final manualPriceCtrl = TextEditingController(
      text: product?.manualPrice != null
          ? product!.manualPrice!.toStringAsFixed(2)
          : product != null
          ? product.mrp.toStringAsFixed(2)
          : '',
    );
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
    final lockedRestockTarget = stageOnly && stagedRestockTarget != null;
    var purchaseDate = initialPurchaseDate ?? DateTime.now();
    var hideProductSuggestions = false;
    double effectiveGst() =>
        selectedCategoryPricing?.gstPercent ?? globalPricing.defaultGstPercent;
    double effectiveOverhead() =>
        selectedCategoryPricing?.overheadCost ??
        globalPricing.defaultOverheadCost;
    double effectiveMargin() =>
        selectedCategoryPricing?.profitMarginPercent ??
        globalPricing.defaultProfitMarginPercent;
    var gstCustom = product?.gstPercent != null;
    var overheadCustom = product?.overheadCost != null;
    var marginCustom = product?.profitMarginPercent != null;

    String sourceHint(bool custom, bool hasCategoryValue) {
      if (custom) return 'product custom';
      if (hasCategoryValue) return 'from category';
      return 'global default';
    }

    final gstCtrl = TextEditingController(
      text: (product?.gstPercent ?? effectiveGst()).toStringAsFixed(2),
    );
    final overheadCtrl = TextEditingController(
      text: (product?.overheadCost ?? effectiveOverhead()).toStringAsFixed(2),
    );
    final marginCtrl = TextEditingController(
      text: (product?.profitMarginPercent ?? effectiveMargin()).toStringAsFixed(
        2,
      ),
    );
    var formulaMarginText = marginCtrl.text;
    var directPrice = product?.directPriceToggle ?? false;
    final formKey = GlobalKey<FormState>();
    String? nameError;
    var syncingTotals = false;
    var syncingPrice = false;
    var hasUserEdited = false;
    var isSaving = false;
    var priceBreakdownOpen = true;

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

    double marginForSellingPrice(double sellingPrice) {
      final purchasePrice = double.tryParse(purchaseCtrl.text) ?? 0;
      final gstPercent = double.tryParse(gstCtrl.text) ?? 0;
      final overhead = double.tryParse(overheadCtrl.text) ?? 0;
      final purchaseGst = globalPricing.gstRegistered
          ? 0.0
          : purchasePrice * gstPercent / 100;
      final totalCost = purchasePrice + purchaseGst + overhead;
      final preGstSelling = globalPricing.gstRegistered
          ? sellingPrice / (1 + gstPercent / 100)
          : sellingPrice;
      return totalCost <= 0 ? 0 : (preGstSelling - totalCost) / totalCost * 100;
    }

    void updateMarginFromDirectPrice() {
      if (syncingPrice || !directPrice) return;
      final sellingPrice = double.tryParse(manualPriceCtrl.text);
      if (sellingPrice == null || sellingPrice <= 0) return;
      syncingPrice = true;
      setFieldText(
        marginCtrl,
        marginForSellingPrice(sellingPrice).toStringAsFixed(2),
      );
      syncingPrice = false;
    }

    void restoreFormulaMargin() {
      setFieldText(marginCtrl, formulaMarginText);
    }

    PriceBreakdown buildPreview() {
      final purchasePrice = double.tryParse(purchaseCtrl.text) ?? 0;
      final manualPrice = double.tryParse(manualPriceCtrl.text);
      final draft = Product(
        id: product?.id,
        uuid: product?.uuid,
        shopId: product?.shopId ?? '',
        productCode: productCodeCtrl.text,
        barcode: barcodeCtrl.text,
        name: nameCtrl.text.trim().isEmpty ? 'Product' : nameCtrl.text.trim(),
        hsnCode: hsnCtrl.text,
        categoryId: product?.categoryId,
        category: selectedCategory,
        supplierId: product?.supplierId,
        unitId: product?.unitId,
        mrp: manualPrice ?? product?.mrp ?? purchasePrice,
        purchasePrice: purchasePrice,
        gstPercent: gstCustom ? double.tryParse(gstCtrl.text) : null,
        overheadCost: overheadCustom
            ? double.tryParse(overheadCtrl.text)
            : null,
        profitMarginPercent: marginCustom
            ? double.tryParse(marginCtrl.text)
            : null,
        directPriceToggle: directPrice,
        manualPrice: manualPrice,
        quantity: double.tryParse(qtyCtrl.text) ?? 0,
        unit: selectedUnit,
        supplier: selectedSupplier,
        source: product?.source ?? ProductSource.mobile,
        createdAt: product?.createdAt,
      );
      return PricingCalculator.resolveProductPrice(
        draft,
        globalPricing,
        selectedCategoryPricing,
      );
    }

    Future<void> updateCategoryPricing(
      String? value,
      StateSetter setSheet,
    ) async {
      selectedCategory = value;
      selectedCategoryPricing = value == null
          ? null
          : await DatabaseHelper.instance.getCategoryPricing(value);
      if (!gstCustom) setFieldText(gstCtrl, effectiveGst().toStringAsFixed(2));
      if (!overheadCustom) {
        setFieldText(overheadCtrl, effectiveOverhead().toStringAsFixed(2));
      }
      if (!marginCustom) {
        formulaMarginText = effectiveMargin().toStringAsFixed(2);
        if (!directPrice) {
          setFieldText(marginCtrl, formulaMarginText);
        }
      }
      updateMarginFromDirectPrice();
      if (context.mounted) setSheet(() {});
    }

    purchaseCtrl.addListener(updateTotalFromPriceAndQty);
    qtyCtrl.addListener(updateTotalFromPriceAndQty);
    manualPriceCtrl.addListener(updateMarginFromDirectPrice);
    updateMarginFromDirectPrice();

    final draft = await Navigator.of(context)
        .push<_PurchaseDraft>(
          MaterialPageRoute<_PurchaseDraft>(
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, setSheet) {
                final preview = buildPreview();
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
                  final customGst = double.tryParse(gstCtrl.text);
                  if (gstCustom &&
                      (customGst == null || !isAllowedGstRate(customGst))) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'GST must be one of ${allowedGstRates.map(_formatQuantityInput).join(', ')}%.',
                        ),
                      ),
                    );
                    return;
                  }
                  setSheet(() => isSaving = true);
                  try {
                    final name = nameCtrl.text.trim();
                    final restockingExisting =
                        !isCatalogEditing && selectedExistingProduct != null;

                    // In staging mode, block a name already in this batch (unless it's
                    // the same staged item being edited).
                    if (stageOnly && stagedNames.contains(name.toLowerCase())) {
                      if (ctx.mounted) {
                        setSheet(() {
                          nameError = '"$name" is already in this batch';
                          isSaving = false;
                        });
                      }
                      return;
                    }

                    // For a normal (non-staging) save we hard-block duplicate catalog
                    // names. In staging mode a catalog match just becomes a restock on
                    // confirm, so we don't block it here.
                    final unique =
                        stageOnly ||
                        restockingExisting ||
                        await DatabaseHelper.instance.isNameUnique(
                          name,
                          excludeId: product?.id,
                        );
                    if (!unique) {
                      if (ctx.mounted) {
                        setSheet(() {
                          nameError = '"$name" already exists';
                          isSaving = false;
                        });
                      }
                      return;
                    }
                    if (restockingExisting) {
                      final existing = selectedExistingProduct!;
                      final updated = Product(
                        id: existing.id,
                        uuid: existing.uuid,
                        shopId: existing.shopId,
                        productCode: _optionalControllerText(productCodeCtrl),
                        barcode: _optionalControllerText(barcodeCtrl),
                        hsnCode: _optionalControllerText(hsnCtrl),
                        name: name,
                        categoryId: existing.categoryId,
                        category: selectedCategory,
                        supplierId: existing.supplierId,
                        supplier: selectedSupplier,
                        unitId: existing.unitId,
                        unit: selectedUnit,
                        mrp: preview.sellingPrice,
                        purchasePrice: double.parse(purchaseCtrl.text),
                        gstPercent: gstCustom
                            ? double.tryParse(gstCtrl.text)
                            : null,
                        overheadCost: overheadCustom
                            ? double.tryParse(overheadCtrl.text)
                            : null,
                        profitMarginPercent: marginCustom
                            ? double.tryParse(marginCtrl.text)
                            : null,
                        directPriceToggle: directPrice,
                        manualPrice: directPrice
                            ? double.tryParse(manualPriceCtrl.text)
                            : null,
                        quantity: existing.quantity,
                        itemType: existing.itemType,
                        taxType: existing.taxType,
                        cessPercent: existing.cessPercent,
                        trackStock: trackStock,
                        reorderLevel: double.tryParse(reorderCtrl.text.trim()),
                        printedMrp: double.tryParse(mrpCtrl.text.trim()),
                        purchaseBatchNo: batchCtrl.text.trim().isEmpty
                            ? null
                            : batchCtrl.text.trim(),
                        purchaseExpiry: expiryDate,
                        source: existing.source,
                        createdAt: existing.createdAt,
                        updatedAt: existing.updatedAt,
                      );
                      final quantityAdded = double.parse(qtyCtrl.text);
                      if (stageOnly) {
                        hasUserEdited = false;
                        if (ctx.mounted) {
                          Navigator.pop(
                            ctx,
                            _PurchaseDraft(
                              // Carry the added qty on the product so re-editing the
                              // staged row shows it; restockProduct recomputes the
                              // real total at commit, so this value is display-only.
                              product: updated.copyWith(
                                quantity: quantityAdded,
                              ),
                              quantityAdded: quantityAdded,
                              restockTarget: existing,
                            ),
                          );
                        }
                        return;
                      }
                      await DatabaseHelper.instance.restockProduct(
                        updated,
                        quantityAdded: quantityAdded,
                        purchaseDate: purchaseDate,
                        source: ProductSource.mobile,
                      );
                      hasUserEdited = false;
                      if (ctx.mounted) Navigator.pop(ctx);
                      return;
                    }
                    final p = Product(
                      id: product?.id,
                      uuid: product?.uuid,
                      shopId: product?.shopId ?? '',
                      productCode: _optionalControllerText(productCodeCtrl),
                      barcode: _optionalControllerText(barcodeCtrl),
                      hsnCode: _optionalControllerText(hsnCtrl),
                      name: name,
                      categoryId: product?.categoryId,
                      category: selectedCategory,
                      supplierId: product?.supplierId,
                      supplier: selectedSupplier,
                      unitId: product?.unitId,
                      unit: selectedUnit,
                      mrp: preview.sellingPrice,
                      purchasePrice: double.parse(purchaseCtrl.text),
                      gstPercent: gstCustom
                          ? double.tryParse(gstCtrl.text)
                          : null,
                      overheadCost: overheadCustom
                          ? double.tryParse(overheadCtrl.text)
                          : null,
                      profitMarginPercent: marginCustom
                          ? double.tryParse(marginCtrl.text)
                          : null,
                      directPriceToggle: directPrice,
                      manualPrice: directPrice
                          ? double.tryParse(manualPriceCtrl.text)
                          : null,
                      quantity: double.parse(qtyCtrl.text),
                      itemType: product?.itemType ?? ItemType.product,
                      taxType: product?.taxType ?? TaxType.taxable,
                      cessPercent: product?.cessPercent ?? 0,
                      trackStock: trackStock,
                      reorderLevel: double.tryParse(reorderCtrl.text.trim()),
                      printedMrp: double.tryParse(mrpCtrl.text.trim()),
                      purchaseBatchNo: batchCtrl.text.trim().isEmpty
                          ? null
                          : batchCtrl.text.trim(),
                      purchaseExpiry: expiryDate,
                      source: product?.source ?? ProductSource.mobile,
                      createdAt: product?.createdAt,
                      updatedAt: product?.updatedAt,
                    );
                    if (stageOnly) {
                      hasUserEdited = false;
                      if (ctx.mounted) {
                        Navigator.pop(
                          ctx,
                          _PurchaseDraft(
                            product: p,
                            quantityAdded: double.parse(qtyCtrl.text),
                          ),
                        );
                      }
                      return;
                    }
                    if (isEditing) {
                      await DatabaseHelper.instance.updateProduct(
                        p,
                        expectedUpdatedAt: product.updatedAt,
                      );
                    } else {
                      await DatabaseHelper.instance.insertProduct(
                        p,
                        purchaseDate: purchaseDate,
                      );
                    }
                    hasUserEdited = false;
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    if (ctx.mounted) setSheet(() => isSaving = false);
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
                    }
                  }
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
                                                    manualPriceCtrl,
                                                    (match.manualPrice ??
                                                            match.mrp)
                                                        .toStringAsFixed(2),
                                                  );
                                                  setFieldText(qtyCtrl, '');
                                                  setFieldText(totalCtrl, '');
                                                  selectedCategory =
                                                      match.category;
                                                  selectedUnit = match.unit;
                                                  gstCustom =
                                                      match.gstPercent != null;
                                                  overheadCustom =
                                                      match.overheadCost !=
                                                      null;
                                                  marginCustom =
                                                      match
                                                          .profitMarginPercent !=
                                                      null;
                                                  setFieldText(
                                                    gstCtrl,
                                                    (match.gstPercent ??
                                                            effectiveGst())
                                                        .toStringAsFixed(2),
                                                  );
                                                  setFieldText(
                                                    overheadCtrl,
                                                    (match.overheadCost ??
                                                            effectiveOverhead())
                                                        .toStringAsFixed(2),
                                                  );
                                                  setFieldText(
                                                    marginCtrl,
                                                    (match.profitMarginPercent ??
                                                            effectiveMargin())
                                                        .toStringAsFixed(2),
                                                  );
                                                  directPrice =
                                                      match.directPriceToggle;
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
                                              updateCategoryPricing(
                                                value,
                                                setSheet,
                                              );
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
                                              await updateCategoryPricing(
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
                                                updateMarginFromDirectPrice();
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
                                            showBatch: !isCatalogEditing,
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
                                          _DirectPriceControl(
                                            directPrice: directPrice,
                                            onChanged: (value) => setSheet(() {
                                              markEdited();
                                              if (!directPrice) {
                                                formulaMarginText =
                                                    marginCtrl.text;
                                              }
                                              directPrice = value;
                                              if (directPrice) {
                                                updateMarginFromDirectPrice();
                                              } else {
                                                restoreFormulaMargin();
                                              }
                                            }),
                                          ),
                                          if (directPrice) ...[
                                            const SizedBox(height: 10),
                                            TextFormField(
                                              controller: manualPriceCtrl,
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
                                                labelText:
                                                    'Direct Selling Price *',
                                                prefixText: '₹',
                                                prefixIcon: Icon(
                                                  Icons.sell_outlined,
                                                  size: 18,
                                                ),
                                              ),
                                              onChanged: (_) {
                                                markEdited();
                                                updateMarginFromDirectPrice();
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
                                          ],
                                          const SizedBox(height: 10),
                                          _PricingCalculationTable(
                                            gstCtrl: gstCtrl,
                                            overheadCtrl: overheadCtrl,
                                            marginCtrl: marginCtrl,
                                            directPrice: directPrice,
                                            expanded: priceBreakdownOpen,
                                            breakdown: preview,
                                            gstRegistered:
                                                globalPricing.gstRegistered,
                                            gstSourceHint: sourceHint(
                                              gstCustom,
                                              selectedCategoryPricing
                                                      ?.gstPercent !=
                                                  null,
                                            ),
                                            overheadSourceHint: sourceHint(
                                              overheadCustom,
                                              selectedCategoryPricing
                                                      ?.overheadCost !=
                                                  null,
                                            ),
                                            marginSourceHint: sourceHint(
                                              directPrice || marginCustom,
                                              selectedCategoryPricing
                                                      ?.profitMarginPercent !=
                                                  null,
                                            ),
                                            onGstChanged: () {
                                              markEdited();
                                              gstCustom = true;
                                              updateMarginFromDirectPrice();
                                              setSheet(() {});
                                            },
                                            onOverheadChanged: () {
                                              markEdited();
                                              overheadCustom = true;
                                              updateMarginFromDirectPrice();
                                              setSheet(() {});
                                            },
                                            onMarginChanged: () {
                                              markEdited();
                                              marginCustom = true;
                                              formulaMarginText =
                                                  marginCtrl.text;
                                              updateMarginFromDirectPrice();
                                              setSheet(() {});
                                            },
                                            onResetGst: () => setSheet(() {
                                              markEdited();
                                              gstCustom = false;
                                              setFieldText(
                                                gstCtrl,
                                                effectiveGst().toStringAsFixed(
                                                  2,
                                                ),
                                              );
                                              updateMarginFromDirectPrice();
                                            }),
                                            onResetOverhead: () => setSheet(() {
                                              markEdited();
                                              overheadCustom = false;
                                              setFieldText(
                                                overheadCtrl,
                                                effectiveOverhead()
                                                    .toStringAsFixed(2),
                                              );
                                              updateMarginFromDirectPrice();
                                            }),
                                            onResetMargin: directPrice
                                                ? null
                                                : () => setSheet(() {
                                                    markEdited();
                                                    marginCustom = false;
                                                    formulaMarginText =
                                                        effectiveMargin()
                                                            .toStringAsFixed(2);
                                                    setFieldText(
                                                      marginCtrl,
                                                      formulaMarginText,
                                                    );
                                                    updateMarginFromDirectPrice();
                                                  }),
                                            onToggleExpanded: () => setSheet(
                                              () => priceBreakdownOpen =
                                                  !priceBreakdownOpen,
                                            ),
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
                                sellingPrice: preview.sellingPrice,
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
            manualPriceCtrl.dispose();
            gstCtrl.dispose();
            overheadCtrl.dispose();
            marginCtrl.dispose();
            qtyCtrl.dispose();
            reorderCtrl.dispose();
            mrpCtrl.dispose();
            batchCtrl.dispose();
            totalCtrl.dispose();
          });
        });
    return draft;
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.delete_outline, color: AppColors.error, size: 32),
        title: const Text('Delete Item'),
        content: Text('Remove "${product.name}"?'),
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
    if (confirmed == true) {
      await DatabaseHelper.instance.deleteProduct(product.id!);
      _loadProducts();
    }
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
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    cursorColor: AppColors.amber,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      hintText: 'Search items...',
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 16,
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
                    Text(context.l10n.navProducts),
                    if (_allProducts.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.sm),
                      HeaderCount(_allProducts.length),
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
              PopupMenuButton<_ItemsMenuAction>(
                key: const ValueKey('items-overflow-menu'),
                tooltip: context.l10n.more,
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (action) {
                  switch (action) {
                    case _ItemsMenuAction.labels:
                      _openQrSheet();
                    case _ItemsMenuAction.exportExcel:
                      _exportProducts(ExportFormat.xlsx);
                    case _ItemsMenuAction.exportCsv:
                      _exportProducts(ExportFormat.csv);
                    case _ItemsMenuAction.help:
                      _showItemsHelp();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: _ItemsMenuAction.labels,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.qr_code_2_rounded),
                      title: Text('Item labels'),
                    ),
                  ),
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
        body: _isLoading
            ? const AppSkeletonList()
            : _allProducts.isEmpty
            ? _buildEmpty()
            : _buildContent(),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: _selectionMode || !widget.isActiveMainTab
            ? null
            : _ItemsBottomActions(
                onCreate: _showQuickAdd,
                onBulkAction: _openBulkActions,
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
                label: 'Low Stock',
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
        if (_isUpdatingPrices) const LinearProgressIndicator(minHeight: 2),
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
              onSetCategory: _showBulkCategoryPicker,
              onSetSupplier: _showBulkSupplierPicker,
              onSetGst: _showBulkGstPicker,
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
                            : _openItemEditor(product),
                        onLongPress: () => _toggleProductSelection(product),
                        onHistory: () => _showStockHistory(product),
                        onAdjust: () => _adjustStock(product),
                        onDelete: () => _deleteProduct(product),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

enum _ItemsMenuAction { labels, exportExcel, exportCsv, help }
