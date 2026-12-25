part of '../products_screen.dart';

/// Read-only view of one item, opened by tapping it in the Items list.
///
/// Stock is changed here only through [showStockAdjustSheet] (Add / Reduce
/// with a reason), never typed over. Edit opens [ItemFormScreen]. Pops `true`
/// when anything changed, so the list reloads.
class ItemDetailsScreen extends StatefulWidget {
  final Product product;
  final List<String> categories;
  final List<String> units;
  final Future<String?> Function(BuildContext context) scanBarcode;

  const ItemDetailsScreen({
    super.key,
    required this.product,
    required this.categories,
    required this.units,
    required this.scanBarcode,
  });

  @override
  State<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  /// History rows shown inline; the full list opens in a sheet.
  static const _recentMovementCount = 5;

  late Product _product = widget.product;
  List<StockMovement> _movements = const [];
  List<GodownStock> _godownStock = const [];
  PriceBreakdown? _pricing;
  double _lowStockThreshold = 5;
  bool _loading = true;
  Object? _loadError;
  bool _changed = false;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = _product.id;
    if (id == null) return;
    final db = DatabaseHelper.instance;
    try {
      final product = await db.getProductById(id);
      if (!mounted) return;
      if (product == null) {
        Navigator.pop(context, true);
        return;
      }
      final movements = await db.getStockMovementsForProduct(id);
      final pricing = await db.resolveProductPrice(product);
      final lowStockThreshold = await db.getLowStockThreshold();
      final godownStock = product.trackStock
          ? await db.getGodownStock(id)
          : const <GodownStock>[];
      if (!mounted) return;
      setState(() {
        _product = product;
        _loadError = null;
        _movements = movements;
        _godownStock = godownStock;
        _pricing = pricing;
        _lowStockThreshold = lowStockThreshold;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error;
      });
      // Prices are set by the first load; until then the page says so itself.
      if (_pricing == null) return;
      _showSnack('Could not load item: ${friendlyError(error)}');
    }
  }

  Future<void> _retry() {
    setState(() => _loading = true);
    return _load();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _adjust(StockAdjustDirection direction) async {
    final saved = await showStockAdjustSheet(
      context,
      _product,
      direction: direction,
    );
    if (!saved || !mounted) return;
    _changed = true;
    await _load();
  }

  Future<void> _transfer() async {
    final saved = await showStockTransferSheet(context, _product, _godownStock);
    if (!saved || !mounted) return;
    _changed = true;
    await _load();
  }

  Future<void> _openGodowns() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const GodownsScreen()));
    if (mounted) await _load();
  }

  /// Godown names for history rows; empty for a single-godown shop.
  Map<String, String> get _godownNames => _godownStock.length < 2
      ? const {}
      : {
          for (final entry in _godownStock)
            entry.godown.uuid: entry.godown.name,
        };

  String? get _defaultGodownUuid => _godownStock
      .where((entry) => entry.godown.isDefault)
      .map((entry) => entry.godown.uuid)
      .firstOrNull;

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => ItemFormScreen(
          product: _product,
          units: widget.units,
          categories: widget.categories,
          scanBarcode: widget.scanBarcode,
        ),
      ),
    );
    if (saved == null || !mounted) return;
    _changed = true;
    await _load();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.delete_outline,
          color: AppColors.dangerOf(context),
          size: 32,
        ),
        title: const Text('Delete item?'),
        content: Text('"${_product.name}" will be removed from your items.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('item-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            style: StorelyTheme.destructiveButton(context),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await DatabaseHelper.instance.deleteProduct(_product.id!);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      _showSnack('Could not delete: ${friendlyError(error)}');
    }
  }

  void _openLabels() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrSheetScreen(products: [_product]),
      ),
    );
  }

  Future<void> _openFullHistory() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StockMovementHistorySheet(
        product: _product,
        movements: _movements,
        godownNames: _godownNames,
        defaultGodownUuid: _defaultGodownUuid,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.surfaceOf(context),
        appBar: AppBar(
          title: const Text('Item'),
          actions: [
            if (_canEdit)
              IconButton(
                key: const ValueKey('item-details-edit'),
                tooltip: 'Edit item',
                icon: const Icon(Icons.edit_outlined),
                onPressed: _loading ? null : _edit,
              ),
            PopupMenuButton<VoidCallback>(
              tooltip: context.l10n.more,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _openLabels,
                  child: const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.qr_code_2_rounded),
                    title: Text('Print label'),
                  ),
                ),
                if (_canEdit)
                  PopupMenuItem(
                    value: _delete,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.delete_outline,
                        color: AppColors.dangerOf(context),
                      ),
                      title: Text(
                        context.l10n.delete,
                        style: TextStyle(color: AppColors.dangerOf(context)),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        body: _loading
            ? const AppSkeletonList()
            : _loadError != null && _pricing == null
            ? AppErrorState(error: _loadError, onRetry: _retry)
            : ListView(
                padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
                children: [
                  _DetailsHeader(product: _product),
                  if (!_product.isService)
                    _StockPanel(
                      product: _product,
                      lowStockThreshold: _lowStockThreshold,
                      canAdjust: _canEdit,
                      onAdd: () => _adjust(StockAdjustDirection.add),
                      onReduce: () => _adjust(StockAdjustDirection.reduce),
                    ),
                  if (_product.trackStock && _godownStock.isNotEmpty)
                    _GodownStockSection(
                      stock: _godownStock,
                      unit: _product.unit,
                      canEdit: _canEdit,
                      onTransfer: _transfer,
                      onManage: _openGodowns,
                    ),
                  _PricingSummary(
                    product: _product,
                    pricing: _pricing,
                    showCost: _canEdit,
                  ),
                  _DetailsInfo(product: _product),
                  if (_product.trackStock)
                    _RecentStockHistory(
                      product: _product,
                      movements: _movements,
                      godownNames: _godownNames,
                      defaultGodownUuid: _defaultGodownUuid,
                      visibleCount: _recentMovementCount,
                      onViewAll: _openFullHistory,
                    ),
                ],
              ),
      ),
    );
  }
}

class _DetailsHeader extends StatelessWidget {
  final Product product;

  const _DetailsHeader({required this.product});

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      product.isService ? 'Service' : 'Product',
      if (product.category != null) product.category!,
      if (product.hsnCode != null) '${product.taxCodeLabel} ${product.hsnCode}',
    ].join('  ·  ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product.name,
            key: const ValueKey('item-details-name'),
            style: AppText.title.copyWith(color: AppColors.labelOf(context)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppText.caption.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Current stock with Reduce / Add — the only way to change it here.
class _StockPanel extends StatelessWidget {
  final Product product;
  final double lowStockThreshold;
  final bool canAdjust;
  final VoidCallback onAdd;
  final VoidCallback onReduce;

  const _StockPanel({
    required this.product,
    required this.lowStockThreshold,
    required this.canAdjust,
    required this.onAdd,
    required this.onReduce,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    final isOut = product.quantity <= stockQuantityEpsilon;
    final isLow = product.isLowStock(lowStockThreshold);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.softFillOf(context),
        borderRadius: AppRadius.lgRadius,
      ),
      child: !product.trackStock
          ? Text(
              'Stock is not tracked for this item.',
              style: AppText.body.copyWith(color: muted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('In stock', style: AppText.caption.copyWith(color: muted)),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      product.quantityLabel,
                      key: const ValueKey('item-details-stock'),
                      style: AppText.display.copyWith(
                        color: AppColors.labelOf(context),
                      ),
                    ),
                    if (isOut || isLow) ...[
                      StatusPill(
                        label: isOut
                            ? context.l10n.outOfStock
                            : context.l10n.lowStock,
                        variant: isOut ? PillVariant.out : PillVariant.low,
                      ),
                    ],
                  ],
                ),
                if (canAdjust) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('item-stock-reduce'),
                          onPressed: onReduce,
                          icon: const Icon(Icons.remove_rounded),
                          label: const Text('Reduce'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('item-stock-add'),
                          onPressed: onAdd,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

class _PricingSummary extends StatelessWidget {
  final Product product;
  final PriceBreakdown? pricing;
  final bool showCost;

  const _PricingSummary({
    required this.product,
    required this.pricing,
    required this.showCost,
  });

  static String _money(double value) =>
      rupees(value, decimals: value == value.roundToDouble() ? 0 : 2);

  @override
  Widget build(BuildContext context) {
    final unit = product.unit?.trim();
    final perUnit = unit == null || unit.isEmpty ? '' : ' / $unit';
    final profit = pricing?.profitAmount;
    final cost = pricing?.totalCost;
    final margin = profit != null && cost != null && cost > 0
        ? profit / cost * 100
        : null;
    final cells = <Widget>[
      _SummaryCell(
        label: 'Sale price',
        value: '${_money(product.sellingPrice)}$perUnit',
        note: PriceTaxMode.label(product.salesTaxMode).toLowerCase(),
      ),
      if (showCost)
        _SummaryCell(
          label: 'Purchase price',
          value: product.purchasePrice > 0
              ? '${_money(product.purchasePrice)}$perUnit'
              : context.l10n.reportsNoCost,
          note: product.purchaseTaxMode == null
              ? null
              : PriceTaxMode.label(product.purchaseTaxMode).toLowerCase(),
        ),
      _SummaryCell(
        label: 'GST',
        value: taxLabel(
          product.taxType,
          pricing?.gstPercent ?? product.gstPercent,
          product.cessPercent,
        ),
      ),
      if (showCost && profit != null)
        _SummaryCell(
          label: 'Profit per unit',
          value: _money(profit),
          note: margin == null ? null : '${margin.toStringAsFixed(1)}% margin',
          valueColor: profit < 0 ? AppColors.dangerOf(context) : null,
        ),
    ];
    final rows = <Widget>[];
    if (AppText.isLarge(context)) {
      for (final cell in cells) {
        if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.lg));
        rows.add(cell);
      }
      cells.clear();
    }
    for (var i = 0; i < cells.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: AppSpacing.lg));
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: cells[i]),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: i + 1 < cells.length
                  ? cells[i + 1]
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  final String label;
  final String value;
  final String? note;
  final Color? valueColor;

  const _SummaryCell({
    required this.label,
    required this.value,
    this.note,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppText.caption.copyWith(color: muted)),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppText.subtitle.copyWith(
            color: valueColor ?? AppColors.labelOf(context),
          ),
        ),
        if (note != null)
          Text(note!, style: AppText.caption.copyWith(color: muted)),
      ],
    );
  }
}

/// Codes and description; hidden when the item has none of them.
class _DetailsInfo extends StatelessWidget {
  final Product product;

  const _DetailsInfo({required this.product});

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      if (product.barcode != null) ('Item code / barcode', product.barcode!),
      if (product.itemCode != null) ('Short code / SKU', product.itemCode!),
      if (product.description != null) ('Description', product.description!),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    final muted = AppColors.secondaryLabelOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (label, value) in rows) ...[
            Text(label, style: AppText.caption.copyWith(color: muted)),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppText.body.copyWith(color: AppColors.labelOf(context)),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _RecentStockHistory extends StatelessWidget {
  final Product product;
  final List<StockMovement> movements;
  final Map<String, String> godownNames;
  final String? defaultGodownUuid;
  final int visibleCount;
  final VoidCallback onViewAll;

  const _RecentStockHistory({
    required this.product,
    required this.movements,
    required this.godownNames,
    required this.defaultGodownUuid,
    required this.visibleCount,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final rows = stockMovementsWithBalance(
      product,
      movements,
    ).take(visibleCount).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Stock history',
                  style: AppText.subtitle.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
              ),
              if (movements.length > visibleCount)
                TextButton(
                  key: const ValueKey('item-history-view-all'),
                  onPressed: onViewAll,
                  child: Text('View all (${movements.length})'),
                ),
            ],
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                'No stock changes yet',
                style: AppText.caption.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            )
          else
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              _StockMovementRow(
                movement: rows[i].movement,
                balanceAfter: rows[i].balanceAfter,
                godownName:
                    godownNames[rows[i].movement.godownUuid ??
                        defaultGodownUuid],
              ),
            ],
        ],
      ),
    );
  }
}

/// The item's stock in each godown, with Transfer when there are two or more.
class _GodownStockSection extends StatelessWidget {
  final List<GodownStock> stock;
  final String? unit;
  final bool canEdit;
  final VoidCallback onTransfer;
  final VoidCallback onManage;

  const _GodownStockSection({
    required this.stock,
    required this.unit,
    required this.canEdit,
    required this.onTransfer,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    final unitText = unit?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Stock by godown',
                  style: AppText.subtitle.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
              ),
              if (canEdit && stock.length > 1)
                TextButton.icon(
                  key: const ValueKey('item-stock-transfer'),
                  onPressed: onTransfer,
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: const Text('Transfer'),
                ),
              TextButton(
                key: const ValueKey('item-godowns-manage'),
                onPressed: onManage,
                child: const Text('Godowns'),
              ),
            ],
          ),
          for (final entry in stock)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
              child: Row(
                children: [
                  Icon(Icons.warehouse_outlined, size: 18, color: muted),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      entry.godown.isDefault
                          ? '${entry.godown.name} (default)'
                          : entry.godown.name,
                      style: AppText.body.copyWith(
                        color: AppColors.labelOf(context),
                      ),
                    ),
                  ),
                  Text(
                    '${_formatQuantityInput(entry.quantity)} $unitText',
                    key: ValueKey('godown-stock-${entry.godown.name}'),
                    style: AppText.subtitle.copyWith(
                      color: entry.quantity < -stockQuantityEpsilon
                          ? AppColors.dangerOf(context)
                          : AppColors.labelOf(context),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
