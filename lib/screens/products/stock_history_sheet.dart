part of '../products_screen.dart';

/// Pairs newest-first [movements] with the stock balance after each one,
/// walking backward from [product]'s current quantity.
List<({StockMovement movement, double balanceAfter})> stockMovementsWithBalance(
  Product product,
  List<StockMovement> movements,
) {
  var balance = product.quantity;
  final rows = <({StockMovement movement, double balanceAfter})>[];
  for (final movement in movements) {
    rows.add((movement: movement, balanceAfter: balance));
    balance -= movement.quantityDelta;
  }
  return rows;
}

/// Full stock history of one item, filterable by movement type.
class StockMovementHistorySheet extends StatefulWidget {
  final Product product;
  final List<StockMovement> movements;

  /// Godown names by UUID; movements without a godown show the default.
  /// Empty hides godown names (a single-godown shop).
  final Map<String, String> godownNames;
  final String? defaultGodownUuid;

  const StockMovementHistorySheet({
    super.key,
    required this.product,
    required this.movements,
    this.godownNames = const {},
    this.defaultGodownUuid,
  });

  @override
  State<StockMovementHistorySheet> createState() =>
      _StockMovementHistorySheetState();
}

class _StockMovementHistorySheetState extends State<StockMovementHistorySheet> {
  String? _selectedType;

  static const _typeFilters = <(String?, String, String)>[
    (null, 'All', 'stock-filter-all'),
    (StockMovementType.sale, 'Sale', 'stock-filter-sale'),
    (StockMovementType.purchase, 'Purchase', 'stock-filter-purchase'),
    (
      StockMovementType.adjustment,
      'Added / reduced',
      'stock-filter-adjustment',
    ),
    (StockMovementType.transfer, 'Transfer', 'stock-filter-transfer'),
    (StockMovementType.returnIn, 'Return', 'stock-filter-return'),
    (StockMovementType.voidSale, 'Void', 'stock-filter-void'),
  ];

  @override
  Widget build(BuildContext context) {
    final allRows = stockMovementsWithBalance(widget.product, widget.movements);
    final filtered = _selectedType == null
        ? allRows
        : allRows
              .where((row) => row.movement.movementType == _selectedType)
              .toList();
    final muted = AppColors.secondaryLabelOf(context);

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Stock history', style: AppText.title),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${widget.product.name} · now ${widget.product.quantityLabel}',
              style: AppText.caption.copyWith(color: muted),
            ),
            const SizedBox(height: AppSpacing.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final filter in _typeFilters) ...[
                    ChoiceChip(
                      key: ValueKey(filter.$3),
                      label: Text(filter.$2),
                      selected: _selectedType == filter.$1,
                      onSelected: (_) =>
                          setState(() => _selectedType = filter.$1),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxl,
                      ),
                      child: Text(
                        widget.movements.isEmpty
                            ? 'No stock changes yet'
                            : 'No matching stock movements',
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(color: muted),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, index) => _StockMovementRow(
                        movement: filtered[index].movement,
                        balanceAfter: filtered[index].balanceAfter,
                        godownName: _godownName(
                          filtered[index].movement.godownUuid,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String? _godownName(String? uuid) =>
      widget.godownNames[uuid ?? widget.defaultGodownUuid];
}

/// One stock movement: what happened, when, where and the balance after.
class _StockMovementRow extends StatelessWidget {
  final StockMovement movement;
  final double balanceAfter;

  /// Shown only when the shop has more than one godown.
  final String? godownName;

  const _StockMovementRow({
    required this.movement,
    required this.balanceAfter,
    this.godownName,
  });

  @override
  Widget build(BuildContext context) {
    final positive = movement.quantityDelta >= 0;
    final color = positive
        ? AppColors.successOf(context)
        : AppColors.dangerOf(context);
    final muted = AppColors.secondaryLabelOf(context);
    final subtitle = [
      _formatFullDate(movement.createdAt),
      ?godownName,
      if (movement.notes?.trim() case final note? when note.isNotEmpty) note,
    ].join('  ·  ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: AppRadius.smRadius,
            ),
            child: Icon(
              positive ? Icons.add_rounded : Icons.remove_rounded,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title,
                  style: AppText.subtitle.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${positive ? '+' : ''}${_formatQuantityInput(movement.quantityDelta)}',
                style: AppText.subtitle.copyWith(color: color),
              ),
              Text(
                'Bal: ${_formatQuantityInput(balanceAfter)}',
                style: AppText.caption.copyWith(color: muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String get _title => switch (movement.movementType) {
    StockMovementType.purchase => 'Purchase',
    StockMovementType.sale => 'Sale',
    StockMovementType.returnIn => 'Return',
    StockMovementType.voidSale => 'Bill cancelled',
    StockMovementType.transfer =>
      movement.quantityDelta >= 0 ? 'Transfer in' : 'Transfer out',
    StockMovementType.stocktake => 'Stock count',
    _ => movement.quantityDelta >= 0 ? 'Stock added' : 'Stock reduced',
  };
}
