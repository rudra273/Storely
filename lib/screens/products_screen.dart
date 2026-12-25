import '../l10n/l10n.dart';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../theme/app_theme.dart';
import '../utils/test_keys.dart';
import '../config/features.dart';
import '../db/database_helper.dart';
import '../models/godown.dart';
import '../models/bill_settings.dart';
import '../models/item_settings.dart';
import '../models/low_stock_threshold.dart';
import '../models/product.dart';
import '../models/product_purchase.dart';
import '../models/purchase_bill.dart';
import '../models/purchase_document.dart';
import '../models/purchase_composer_draft.dart';
import '../models/purchase_import_review.dart';
import '../models/party.dart';
import '../models/pricing.dart';
import '../utils/csv_importer.dart';
import '../utils/decimal_text.dart';
import '../utils/units.dart';
import '../services/product_export.dart';
import '../services/cloud_service.dart';
import '../services/import_memory.dart';
import '../services/thermal/thermal_printer_service.dart';
import 'ai/billing_languages.dart';
import 'ai/stocker.dart';
import 'ai/stocker_columns_page.dart';
import 'ai/stocker_items_page.dart';
import 'ai/stocker_photo_page.dart';
import '../services/ai/ai_messages.dart' show aiQuantity;
import '../services/ai/bill_photo.dart';
import 'purchases/bill_photo_review.dart';
import 'purchases/purchase_widgets.dart';
import 'qr_sheet_screen.dart';
import 'shared/tax_selector.dart';
import 'store/printer_setup_screen.dart';
import '../utils/money.dart';
import '../services/home_search.dart';

import 'products/hsn_search_sheet.dart';
import 'job_gate.dart';
import '../models/shop_job.dart';
part 'products/product_models.dart';
part 'products/product_formatters.dart';
part 'products/product_filter_widgets.dart';
part 'products/new_purchase_screen.dart';
part 'products/purchase_item_picker.dart';
part 'products/purchase_restock_sheet.dart';
part 'products/purchase_supplier_picker.dart';
part 'products/purchase_bill_sheet.dart';
part 'products/purchase_import_review.dart';
part 'products/product_editor_widgets.dart';
part 'products/product_import_widgets.dart';
part 'products/stock_history_sheet.dart';
part 'products/product_cards.dart';
part 'products/stock_adjust_sheet.dart';
part 'products/item_form_screen.dart';
part 'products/categories_screen.dart';
part 'products/bulk_actions_screen.dart';
part 'products/item_details_screen.dart';
part 'products/stock_transfer_sheet.dart';
part 'products/godowns_screen.dart';
part 'products/billing_settings_screen.dart';
part 'products/item_settings_screen.dart';
part 'products/items_list_widgets.dart';
part 'products/items_filter_sheets.dart';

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
Future<void> openNewPurchaseFlow(BuildContext context, {bool withAi = false}) =>
    _ProductsScreenState.openNewPurchaseFlow(context, withAi: withAi);

/// Opens the camera to read a barcode; null when closed without one.
Future<String?> scanItemBarcode(BuildContext context) =>
    _ProductsScreenState._scanBarcodeValue(context);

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
  Object? _loadError;
  final _searchCtrl = TextEditingController();

  /// Selection mode opened from ⋮ before anything is picked.
  bool _selecting = false;

  /// Add item shows its label until the list scrolls down.
  bool _fabExtended = true;
  bool _isOpeningRequestedPurchaseFlow = false;
  double _lowStockThreshold = 5;
  DateTime? _selectedPurchaseDate;
  _ProductSortMode _sortMode = _ProductSortMode.lastAdded;

  /// Low stock chip: low and out-of-stock items, out of stock first.
  late bool _lowStockOnly = widget.initialLowStockOnly;

  /// [ItemType.product], [ItemType.service], or null for both.
  String? _typeFilter;

  bool get _selectionMode => _selecting || _selectedProductIds.isNotEmpty;

  /// Every active filter ("No matching items" offers to clear them).
  int get _activeFilterCount =>
      _selectedCategories.length + _sheetFilterCount + (_lowStockOnly ? 1 : 0);

  /// Tracked stock at or under zero.
  static bool _isOutOfStock(Product p) =>
      !p.isService && p.trackStock && p.quantity <= stockQuantityEpsilon;

  /// Tracked stock at or under the alert level, including out of stock.
  bool _isLowOrOut(Product p) =>
      !p.isService && p.trackStock && p.isLowStock(_lowStockThreshold);

  /// Chips and sheet filters (not the search text). The sheets pass their
  /// unsaved choices to count "Show N items".
  bool _matchesFilters(
    Product p, {
    required Set<String> categories,
    required Set<String> suppliers,
    required DateTime? purchaseDate,
    required Set<int> purchaseDateIds,
    required String? type,
  }) =>
      (categories.isEmpty ||
          (p.category != null && categories.contains(p.category))) &&
      (suppliers.isEmpty ||
          (p.supplier != null && suppliers.contains(p.supplier))) &&
      (purchaseDate == null ||
          (p.id != null && purchaseDateIds.contains(p.id))) &&
      (type == null || p.itemType == type) &&
      (!_lowStockOnly || _isLowOrOut(p));

  /// Items the list would show for these filters, with today's search.
  int _countFor({
    Set<String>? categories,
    Set<String>? suppliers,
    DateTime? purchaseDate,
    Set<int>? purchaseDateIds,
    String? type,
    bool keepDate = true,
    bool keepType = true,
  }) {
    final query = _searchCtrl.text.toLowerCase();
    return _allProducts.where((p) {
      if (!_matchesFilters(
        p,
        categories: categories ?? _selectedCategories,
        suppliers: suppliers ?? _selectedSuppliers,
        purchaseDate: keepDate ? _selectedPurchaseDate : purchaseDate,
        purchaseDateIds: keepDate
            ? _purchaseDateProductIds
            : (purchaseDateIds ?? const {}),
        type: keepType ? _typeFilter : type,
      )) {
        return false;
      }
      return _matchesSearch(p, query);
    }).length;
  }

  static bool _matchesSearch(Product p, String query) =>
      query.isEmpty ||
      p.name.toLowerCase().contains(query) ||
      (p.itemCode?.toLowerCase().contains(query) ?? false) ||
      (p.barcode?.toLowerCase().contains(query) ?? false) ||
      (p.category?.toLowerCase().contains(query) ?? false) ||
      (p.unit?.toLowerCase().contains(query) ?? false) ||
      (p.supplier?.toLowerCase().contains(query) ?? false) ||
      p.sourceLabel.toLowerCase().contains(query);

  /// Filter chip badge: sheet filters plus a non-default sort.
  int get _filterBadgeCount =>
      _sheetFilterCount + (_sortMode == _ProductSortMode.lastAdded ? 0 : 1);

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
    if (_allProducts.isEmpty) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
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
        _loadError = null;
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
      setState(() {
        _isLoading = false;
        _loadError = e;
      });
      // The page itself says so when it has nothing to show. A search opened
      // from Home still needs its own message (the shop changed).
      if (_allProducts.isEmpty && widget.searchScope == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load items: ${friendlyError(e)}'),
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
        final matchesFilters = _matchesFilters(
          p,
          categories: _selectedCategories,
          suppliers: _selectedSuppliers,
          purchaseDate: _selectedPurchaseDate,
          purchaseDateIds: _purchaseDateProductIds,
          type: _typeFilter,
        );
        final matchesSearch = _matchesSearch(p, query);
        return matchesFilters && matchesSearch;
      }).toList();
      filtered.sort((a, b) {
        if (_lowStockOnly) {
          final outFirst = (_isOutOfStock(a) ? 0 : 1).compareTo(
            _isOutOfStock(b) ? 0 : 1,
          );
          if (outFirst != 0) return outFirst;
        }
        return _compareProducts(a, b);
      });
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
    setState(() {
      _selectedProductIds.clear();
      _selecting = false;
    });
  }

  void _toggleLowStock() {
    setState(() => _lowStockOnly = !_lowStockOnly);
    _applyFilter();
  }

  /// Scan a barcode into the search box (search matches barcodes).
  Future<void> _scanIntoSearch() async {
    final code = await _scanBarcodeValue(context);
    if (!mounted || code == null || code.trim().isEmpty) return;
    _searchCtrl.text = code.trim();
  }

  /// Barcode label sheets for [products] (the existing labels screen).
  void _openLabels(List<Product> products) {
    if (products.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.addProductsFirst)));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrSheetScreen(products: products),
      ),
    );
  }

  /// ⋮ in the app bar: export, select, labels and help. Item settings has
  /// its own ⚙ beside it.
  Future<void> _openItemsMenu() async {
    final l10n = context.l10n;
    final hasItems = _allProducts.isNotEmpty;
    final action = await showAppOptionSheet<VoidCallback>(
      context,
      title: l10n.itemsMenuTitle,
      builder: (sheet) {
        Widget row(
          String key,
          IconData icon,
          String title,
          VoidCallback run, {
          String? subtitle,
        }) => AppSheetOption(
          key: ValueKey(key),
          leading: AppOptionIcon(icon),
          title: title,
          subtitle: subtitle,
          onTap: () => Navigator.of(sheet).pop(run),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasItems) ...[
              row(
                'items-menu-export-excel',
                Icons.table_chart_outlined,
                l10n.itemsExportExcel,
                () => _exportProducts(ExportFormat.xlsx),
                subtitle: l10n.itemsExportHint,
              ),
              row(
                'items-menu-export-csv',
                Icons.file_download_outlined,
                l10n.itemsExportCsv,
                () => _exportProducts(ExportFormat.csv),
              ),
              row(
                'items-menu-select',
                Icons.check_circle_outline_rounded,
                l10n.itemsSelect,
                () => setState(() => _selecting = true),
                subtitle: l10n.itemsSelectHint,
              ),
              row(
                'items-menu-labels',
                Icons.sell_outlined,
                l10n.itemsPrintLabels,
                () => _openLabels(_allProducts),
              ),
            ],
            if (canDo(ShopJob.items)) ...[
              if (storelyAiEnabled)
                AppSheetOption(
                  key: const ValueKey('items-menu-ai'),
                  leading: const StorelyAiMark(size: 44),
                  title: l10n.itemsAddWithAi,
                  subtitle: l10n.itemsAddWithAiHint,
                  onTap: () =>
                      Navigator.of(sheet).pop(() => _add(withAi: true)),
                ),
              row(
                'items-menu-import',
                Icons.upload_file_outlined,
                l10n.itemsImport,
                _add,
                subtitle: l10n.itemsImportHint,
              ),
            ],
            row(
              'items-menu-help',
              Icons.info_outline_rounded,
              l10n.itemsHelp,
              _showItemsHelp,
            ),
          ],
        );
      },
    );
    if (!mounted) return;
    action?.call();
  }

  /// Category chip: pick one or more categories.
  Future<void> _showCategoryFilter() async {
    final counts = <String, int>{};
    for (final p in _allProducts) {
      final c = p.category;
      if (c != null) counts[c] = (counts[c] ?? 0) + 1;
    }
    final picked = await _showItemsFilterSheet<Set<String>>(
      context,
      builder: (_) => _CategoryFilterSheet(
        categories: _categories,
        itemCounts: counts,
        initial: _selectedCategories,
        countFor: (categories) => _countFor(categories: categories),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedCategories
        ..clear()
        ..addAll(picked);
    });
    _applyFilter();
  }

  Future<void> _deleteSelectedProducts() async {
    final selectedIds = Set<int>.from(_selectedProductIds);
    if (selectedIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.delete_outline,
          color: AppColors.dangerOf(context),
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
            style: StorelyTheme.destructiveButton(context),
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
  /// [dialogContext]. Returns null on cancel/empty/error. With [stocker], the
  /// owner can choose the columns when our own rules do not know the headings.
  static Future<ImportParseResult?> _pickAndParseImportFile(
    BuildContext dialogContext, {
    bool itemList = false,
    Stocker? stocker,
  }) async {
    final ctx = dialogContext;
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt', 'xlsx'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;

    // Show loading
    var loading = ctx.mounted;
    void closeLoading() {
      if (loading && ctx.mounted) Navigator.pop(ctx);
      loading = false;
    }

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
      final ImportParseResult parsed;
      if (stocker == null) {
        parsed = await CsvImporter.parseBytesDetailed(
          bytes,
          fileName: file.name,
          extension: file.extension,
          itemList: itemList,
        );
        if (!ctx.mounted) return null;
        closeLoading();
      } else {
        final table = await CsvImporter.readFile(
          bytes,
          fileName: file.name,
          extension: file.extension,
          itemList: itemList,
        );
        if (table.width == 0) throw Exception('File is empty');
        final shopId = await DatabaseHelper.instance.currentShopId();
        if (!ctx.mounted) return null;
        closeLoading();
        final columns =
            CsvImporter.findColumns(table) ??
            await chooseFileColumns(ctx, table, stocker, shopId);
        if (columns == null || !ctx.mounted) return null;
        parsed = CsvImporter.parseColumns(table, columns);
      }

      if (parsed.products.isEmpty && parsed.errors.isEmpty) {
        ScaffoldMessenger.of(
          ctx,
        ).showSnackBar(const SnackBar(content: Text('No items found in file')));
        return null;
      }
      return parsed;
    } catch (e) {
      closeLoading();
      if (ctx.mounted) _showImportErrorDialog(ctx, e);
      return null;
    }
  }

  /// Adds items and the stock the shop already has. A supplier's bill goes
  /// through New purchase instead, so nothing here counts as bought.
  /// True when items may have changed.
  static Future<bool> _importItems(
    BuildContext context, {
    Stocker? stocker,
  }) async {
    final read = await _pickAndParseImportFile(
      context,
      itemList: true,
      stocker: stocker,
    );
    if (read == null || !context.mounted) return false;
    final db = DatabaseHelper.instance;
    try {
      final others = await db.importUnitChanges(read.products);
      if (!context.mounted) return false;
      var answers = const <int, ImportUnitAnswer>{};
      if (others.isNotEmpty) {
        final chosen = await Navigator.of(context)
            .push<Map<int, ImportUnitAnswer>>(
              MaterialPageRoute(
                builder: (_) =>
                    ImportUnitsPage(rows: read.products, items: others),
              ),
            );
        if (chosen == null || !context.mounted) return false;
        answers = chosen;
      }
      final left = {
        for (final MapEntry(:key, :value) in answers.entries)
          if (value == ImportUnitAnswer.leaveOut) key,
      };
      final parsed = read.without(left);
      final kept = [
        for (var i = 0; i < read.products.length; i++)
          if (!left.contains(i)) i,
      ];
      final memory = ImportMemory(await db.currentShopId());
      final fileKey = parsed.fileKey!;
      final repeated =
          await db.hasItemImport(fileKey) || await memory.wasSaved([fileKey]);
      if (!context.mounted) return false;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => ItemImportDialog(parsed: parsed, repeated: repeated),
      );
      if (confirmed != true || !context.mounted) return false;
      final result = await db.mergeProducts(
        parsed.products,
        fileKey: fileKey,
        unpriced: {
          for (final (i, row) in parsed.rows.indexed)
            if (!row.priced) i,
        },
        changeUnit: {
          for (final (i, was) in kept.indexed)
            if (answers[was] case final answer?)
              i: answer == ImportUnitAnswer.change,
        },
      );
      await memory.keepSaved([fileKey]);
      if (context.mounted) _showItemsAdded(context, result);
      return true;
    } catch (error) {
      if (context.mounted) _showImportErrorDialog(context, error);
      return false;
    }
  }

  /// "Add using AI" for items: photos or a file of an item list, checked by
  /// the owner. True when items may have changed.
  static Future<bool> _addItemsWithAi(BuildContext context) async {
    try {
      final db = DatabaseHelper.instance;
      final shopId = await db.currentShopId();
      if (!context.mounted) return false;
      final stocker = Stocker.of(shopId);
      final from = await showStockerSheet(context, stocker, purchase: false);
      if (from == null || !context.mounted) return false;
      if (from == 'file') return await _importItems(context, stocker: stocker);
      final read = await readStockerPhotos(
        context,
        stocker,
        bill: false,
        from: from,
      );
      if (read == null) return false;
      final catalog = await db.getAllProducts();
      if (!context.mounted) return false;
      final result = await Navigator.of(context).push<ProductImportResult>(
        MaterialPageRoute(
          builder: (_) => StockerItemsPage(
            reading: read.items!,
            catalog: catalog,
            shopId: shopId,
            photos: read.photosKey,
          ),
        ),
      );
      if (result == null) return false;
      if (context.mounted) _showItemsAdded(context, result);
      return true;
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
      return false;
    }
  }

  static void _showItemsAdded(
    BuildContext context,
    ProductImportResult result,
  ) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('${result.added} added, ${result.updated} updated')),
  );

  Future<void> _add({bool withAi = false}) async {
    final changed = withAi
        ? await _addItemsWithAi(context)
        : await _importItems(context);
    if (changed && mounted) await _loadProducts();
  }

  static void _showImportErrorDialog(BuildContext context, Object error) {
    if (!context.mounted) return;
    final message = friendlyError(error);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.error_outline,
          color: AppColors.dangerOf(context),
          size: 36,
        ),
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
        SnackBar(content: Text('Could not export: ${friendlyError(error)}')),
      );
    }
  }

  Future<void> _showQuickAdd() async {
    if (!canDo(ShopJob.items)) return showAskOwner(context);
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
            color: AppColors.surfaceElevatedOf(ctx),
            borderRadius: AppRadius.xlRadius,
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
                        style: AppText.title3.copyWith(
                          color: AppColors.labelOf(ctx),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      tooltip: MaterialLocalizations.of(ctx).closeButtonTooltip,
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
                  errorBuilder: (context, error, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.videocam_off_outlined,
                            size: 36,
                            color: AppColors.secondaryLabelOf(context),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            error.errorCode ==
                                    MobileScannerErrorCode.permissionDenied
                                ? 'Camera permission is off. Allow it in Settings, or type the barcode.'
                                : 'Camera is not available. Type the barcode instead.',
                            textAlign: TextAlign.center,
                            style: AppText.body.copyWith(
                              color: AppColors.secondaryLabelOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Filter chip: item type, supplier, purchase date and sort order.
  Future<void> _showProductFilters() async {
    final choice = await _showItemsFilterSheet<_ProductFilterChoice>(
      context,
      builder: (_) => _ProductFilterSheet(
        suppliers: _suppliers,
        initial: (
          suppliers: _selectedSuppliers,
          purchaseDate: _selectedPurchaseDate,
          purchaseDateIds: _purchaseDateProductIds,
          type: _typeFilter,
          sort: _sortMode,
        ),
        countFor: (c) => _countFor(
          suppliers: c.suppliers,
          purchaseDate: c.purchaseDate,
          purchaseDateIds: c.purchaseDateIds,
          type: c.type,
          keepDate: false,
          keepType: false,
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() {
      _selectedSuppliers
        ..clear()
        ..addAll(choice.suppliers);
      _selectedPurchaseDate = choice.purchaseDate;
      _purchaseDateProductIds = choice.purchaseDateIds;
      _typeFilter = choice.type;
      _sortMode = choice.sort;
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

  Future<void> _openItemSettings() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ItemSettingsScreen()));
    if (mounted) await _loadProducts();
  }

  void _showItemsHelp() {
    showAppInfoDialog(
      context,
      title: 'Items Help',
      intro:
          'Manage your item catalog, pricing, GST/cess, barcodes, and opening stock here. Record supplier purchases from Home → Purchases.',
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
  /// [withAi] opens "Add using AI" at once.
  static Future<void> openNewPurchaseFlow(
    BuildContext context, {
    bool withAi = false,
  }) async {
    if (!canDo(ShopJob.purchases)) return showAskOwner(context);
    try {
      // "Save & new" goes straight on to an empty purchase.
      for (var first = true; ; first = false) {
        final another = await _composePurchase(
          context,
          offerDrafts: first,
          withAi: withAi && first,
        );
        if (!another || !context.mounted) return;
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  /// One purchase. True when the owner wants to enter the next one.
  static Future<bool> _composePurchase(
    BuildContext context, {
    required bool offerDrafts,
    bool withAi = false,
  }) async {
    final db = DatabaseHelper.instance;
    final drafts = offerDrafts
        ? await db.getPurchaseDrafts()
        : const <PurchaseComposerDraft>[];
    if (!context.mounted) return false;
    ({PurchaseComposerDraft? draft})? choice = (draft: null);
    if (drafts.isNotEmpty) {
      choice = await showModalBottomSheet<({PurchaseComposerDraft? draft})>(
        context: context,
        isScrollControlled: true,
        builder: (_) => PurchaseDraftPicker(drafts: drafts),
      );
      if (choice == null) return false;
    }
    final draft = choice.draft ?? await db.openPurchaseDraft(another: true);
    final memory = await db.getPurchaseMemory();
    final shop = await db.getShopProfile();
    final catalog = await db.getAllProducts();
    final suppliers = await db.getSupplierNames();
    final gstins = {
      for (final party in await db.getParties(type: PartyType.supplier))
        ?party.gstin: party.name,
    };
    final categories = await db.getCategories();
    final units = await db.getUnits();
    final lowStock = await db.getLowStockThreshold();
    if (!context.mounted) return false;
    final another = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => NewPurchaseScreen(
          initialDraft: draft,
          catalog: List<Product>.from(catalog),
          suppliers: List<String>.from(suppliers),
          scanBarcode: _scanBarcodeValue,
          addSupplier: (typed) async {
            final value =
                _normaliseOptionName(typed) ??
                await _showAddOptionDialog(context, 'Supplier');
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
          editProduct: (line, names, date, supplier) => _showPurchaseLineEditor(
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
          memory: memory,
          gstRegistered: shop?.gstRegistered,
          lowStockThreshold: lowStock,
          supplierGstins: gstins,
          stocker: storelyAiEnabled ? Stocker.of : null,
          importWithAi: (context, stocker) =>
              _pickAndParseImportFile(context, stocker: stocker),
          startWithAi: withAi,
          supplierDues: () async => {
            for (final supplier in await db.getPartySummaries(
              type: PartyType.supplier,
            ))
              supplier.party.name.toLowerCase(): supplier.toPay,
          },
        ),
      ),
    );
    return another ?? false;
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
                      icon: Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.warningOf(dialogCtx),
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
                          style: StorelyTheme.destructiveButton(context),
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
        !canDo(ShopJob.items, ShopJob.purchases)) {
      return Scaffold(
        appBar: navyAppBar(title: 'Item'),
        body: const Center(child: Text('Return to Home and search again.')),
      );
    }

    final l10n = context.l10n;
    final selecting = _selectionMode;
    final count = _selectedProductIds.length;
    final allVisibleSelected =
        _filtered.isNotEmpty &&
        _filtered
            .map((product) => product.id)
            .whereType<int>()
            .every(_selectedProductIds.contains);
    final selectedProducts = _allProducts
        .where((p) => p.id != null && _selectedProductIds.contains(p.id))
        .toList();

    return PopScope(
      canPop:
          !widget.isActiveMainTab ||
          (!selecting && widget.onBackToHome == null),
      onPopInvokedWithResult: (didPop, result) {
        if (!widget.isActiveMainTab) return;
        if (didPop) return;
        if (selecting) {
          _clearProductSelection();
          return;
        }
        widget.onBackToHome?.call();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: selecting
            ? AppBar(
                key: const ValueKey('items-selection-bar'),
                backgroundColor: AppColors.accentSoftOf(context),
                leading: IconButton(
                  key: const ValueKey('items-selection-close'),
                  onPressed: _clearProductSelection,
                  tooltip: l10n.itemsClearSelection,
                  icon: const Icon(Icons.close_rounded),
                ),
                title: Text(
                  count == 0
                      ? l10n.itemsSelect
                      : l10n.itemsSelectedCount(count),
                ),
                actions: [
                  IconButton(
                    key: const ValueKey('items-select-all'),
                    onPressed: allVisibleSelected
                        ? () => setState(_selectedProductIds.clear)
                        : _selectAllFilteredProducts,
                    tooltip: allVisibleSelected
                        ? l10n.itemsClearSelection
                        : l10n.itemsSelectAll,
                    icon: Icon(
                      allVisibleSelected
                          ? Icons.deselect_rounded
                          : Icons.select_all_rounded,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('items-print-labels-selected'),
                    onPressed: count == 0
                        ? null
                        : () => _openLabels(selectedProducts),
                    tooltip: l10n.itemsPrintLabels,
                    icon: const Icon(Icons.sell_outlined),
                  ),
                  if (canDo(ShopJob.items))
                    IconButton(
                      key: const ValueKey('items-delete-selected'),
                      onPressed: count == 0 ? null : _deleteSelectedProducts,
                      tooltip: l10n.delete,
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              )
            : AppBar(
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        l10n.navProducts,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_allProducts.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.sm),
                      HeaderCount(_allProducts.length),
                    ],
                  ],
                ),
                actions: [
                  IconButton(
                    key: const ValueKey('items-settings'),
                    onPressed: _openItemSettings,
                    tooltip: l10n.itemsSettings,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                  IconButton(
                    key: const ValueKey('items-more-menu'),
                    onPressed: _openItemsMenu,
                    tooltip: l10n.more,
                    icon: const Icon(Icons.more_vert_rounded),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ),
        floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
        floatingActionButton:
            !selecting &&
                canDo(ShopJob.items) &&
                widget.isActiveMainTab &&
                !_isLoading &&
                _allProducts.isNotEmpty
            ? AppExtendedFab(
                label: l10n.itemsAddItem,
                extended: _fabExtended,
                onPressed: _showQuickAdd,
                buttonKey: const ValueKey('items-add-item'),
                semanticsId: TestKeys.addProductBtn,
              )
            : null,
        body: _isLoading
            ? const AppSkeletonList()
            : _allProducts.isEmpty && _loadError != null
            ? AppErrorState(error: _loadError, onRetry: _loadProducts)
            : _allProducts.isEmpty
            ? _buildEmpty()
            : _buildContent(),
      ),
    );
  }

  Widget _buildEmpty() {
    final l10n = context.l10n;
    return AppEmptyState(
      art: AppArts.items,
      title: l10n.itemsEmptyTitle,
      message: l10n.itemsEmptyMessage,
      actionLabel: widget.isActiveMainTab && canDo(ShopJob.items)
          ? l10n.itemsAddFirst
          : null,
      actionIcon: Icons.add_rounded,
      onAction: widget.isActiveMainTab && canDo(ShopJob.items)
          ? _showQuickAdd
          : null,
    );
  }

  Widget _buildContent() {
    final l10n = context.l10n;
    final categoryLabel = _selectedCategories.isEmpty
        ? l10n.itemsChipCategory
        : _selectedCategories.length == 1
        ? _selectedCategories.first
        : l10n.itemsChipCategories(_selectedCategories.length);
    final lowCount = _allProducts.where(_isLowOrOut).length;
    final selecting = _selectionMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          child: AppSearchBar(
            controller: _searchCtrl,
            hint: l10n.itemsSearchCount(_allProducts.length),
            clearTooltip: l10n.clearSearch,
            onScan: _scanIntoSearch,
            scanTooltip: l10n.itemsScanBarcode,
            fieldKey: const ValueKey('items-search'),
            clearKey: const ValueKey('items-search-clear'),
            scanKey: const ValueKey('items-search-scan'),
            semanticsId: TestKeys.productSearchField,
          ),
        ),
        SingleChildScrollView(
          key: const ValueKey('items-chips'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 2,
          ),
          child: Row(
            children: [
              AppFilterChip(
                key: const ValueKey('items-filter-low-stock'),
                label: l10n.itemsChipLow,
                count: lowCount,
                selected: _lowStockOnly,
                onTap: _toggleLowStock,
              ),
              const AppChipDivider(),
              AppFilterChip(
                key: const ValueKey('items-filter-category'),
                label: categoryLabel,
                selected: _selectedCategories.isNotEmpty,
                trailingIcon: Icons.keyboard_arrow_down_rounded,
                onTap: _showCategoryFilter,
                clearTooltip: l10n.itemsClearCategory,
                onClear: _selectedCategories.isEmpty
                    ? null
                    : () {
                        setState(_selectedCategories.clear);
                        _applyFilter();
                      },
              ),
              const SizedBox(width: AppSpacing.sm),
              TestKeys.tag(
                TestKeys.productFilterBtn,
                AppFilterChip(
                  key: const ValueKey('items-filter-sort'),
                  label: l10n.itemsChipFilter,
                  badge: _filterBadgeCount > 0 ? _filterBadgeCount : null,
                  selected: _filterBadgeCount > 0,
                  icon: Icons.filter_list_rounded,
                  onTap: _showProductFilters,
                ),
                button: true,
              ),
            ],
          ),
        ),
        Expanded(
          child: _filtered.isEmpty
              ? AppEmptyState(
                  art: AppArts.search,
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
              : NotificationListener<UserScrollNotification>(
                  onNotification: (n) {
                    final extend = n.direction != ScrollDirection.reverse;
                    if (n.direction != ScrollDirection.idle &&
                        extend != _fabExtended) {
                      setState(() => _fabExtended = extend);
                    }
                    return false;
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      96,
                    ),
                    itemCount: _filtered.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, i) {
                      final product = _filtered[i];
                      return TestKeys.tag(
                        TestKeys.productRow(product.id ?? i),
                        _ProductRow(
                          product: product,
                          lowStockThreshold: _lowStockThreshold,
                          selectionMode: selecting,
                          isSelected:
                              product.id != null &&
                              _selectedProductIds.contains(product.id),
                          onTap: () => selecting
                              ? _toggleProductSelection(product)
                              : _openItemDetails(product),
                          onLongPress: () => _toggleProductSelection(product),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
