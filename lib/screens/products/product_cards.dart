part of '../products_screen.dart';

/// One white card per item (design Items list): a 40 dp initial tile (or a
/// check circle while selecting), name and details, then price and stock.
class _ProductRow extends StatelessWidget {
  final Product product;
  final double lowStockThreshold;
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ProductRow({
    required this.product,
    required this.lowStockThreshold,
    required this.selectionMode,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
  });

  /// ₹ amount with Indian grouping; paise only when the price has them.
  static String _money(double value) =>
      rupees(value, decimals: value == value.roundToDouble() ? 0 : 2);

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    final ink = AppColors.accentOf(context);
    final details = <String>[
      if (product.category != null) product.category!,
      if (product.barcode != null)
        product.barcode!
      else if (product.itemCode != null)
        product.itemCode!,
    ];
    final radius = BorderRadius.circular(16);
    // At large text the price and stock move under the name.
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13.5;
    final Widget priceText = Text(
      _money(product.sellingPrice),
      textAlign: TextAlign.end,
      style: AppText.headline.copyWith(
        color: AppColors.labelOf(context),
        fontWeight: FontWeight.w700,
        fontFeatures: AppText.tabular,
      ),
    );
    final Widget stockPill = product.isService
        ? const StatusPill(label: 'Service', variant: PillVariant.neutral)
        : _StockBadge(product: product, lowStockThreshold: lowStockThreshold);

    return Material(
      color: isSelected
          ? AppColors.accentSoftOf(context)
          : AppColors.surfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: isSelected ? ink : AppColors.cardBorderOf(context),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            child: Row(
              children: [
                selectionMode
                    ? _SelectCircle(selected: isSelected)
                    : _ItemInitialTile(name: product.name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        product.name,
                        style: AppText.headline.copyWith(
                          color: AppColors.labelOf(context),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          details.join(' · '),
                          style: AppText.footnote.copyWith(color: muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (stacked) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [priceText, stockPill],
                        ),
                      ],
                    ],
                  ),
                ),
                if (!stacked) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.42,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        priceText,
                        const SizedBox(height: 4),
                        stockPill,
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Single clean stock pill — combines count + status without awkward orphan text.
class _StockBadge extends StatelessWidget {
  final Product product;
  final double lowStockThreshold;

  const _StockBadge({required this.product, required this.lowStockThreshold});

  @override
  Widget build(BuildContext context) {
    if (!product.trackStock) {
      return const StatusPill(
        label: 'Not tracked',
        variant: PillVariant.neutral,
      );
    }
    final isOut = product.quantity <= stockQuantityEpsilon;
    final isLow = product.isLowStock(lowStockThreshold);
    if (isOut) {
      return StatusPill(
        label: context.l10n.outOfStock,
        variant: PillVariant.out,
      );
    }
    if (isLow) {
      return StatusPill(
        label: '${product.quantityLabel} · ${context.l10n.lowStock}',
        variant: PillVariant.low,
      );
    }
    return StatusPill(
      label: product.quantityLabel,
      variant: PillVariant.neutral,
    );
  }
}
