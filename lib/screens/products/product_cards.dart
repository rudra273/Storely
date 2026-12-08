part of '../products_screen.dart';

/// Flat item row for the Items list: name + details on the left, a stock
/// badge on the right. Tap opens the item; long-press selects it. Rows are separated by hairline
/// dividers in the list, not boxed in cards.
class _ProductRow extends StatelessWidget {
  final Product product;
  final double lowStockThreshold;
  final bool showPurchasePrice;
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ProductRow({
    required this.product,
    required this.lowStockThreshold,
    required this.showPurchasePrice,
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
    final details = <String>[
      if (product.category != null) product.category!,
      if (product.barcode != null)
        product.barcode!
      else if (product.itemCode != null)
        product.itemCode!,
    ];
    final withoutTax = product.salesTaxMode == PriceTaxMode.withoutTax;

    return Material(
      color: isSelected ? AppColors.accentSoftOf(context) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selectionMode) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    isSelected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 22,
                    color: isSelected
                        ? AppColors.onAccentSoftOf(context)
                        : AppColors.tertiaryLabelOf(context),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            product.name,
                            style: AppText.subtitle.copyWith(
                              color: AppColors.labelOf(context),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (product.isService) ...[
                          const SizedBox(width: AppSpacing.sm),
                          const StatusPill(
                            label: 'Service',
                            variant: PillVariant.neutral,
                          ),
                        ],
                      ],
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        details.join('  ·  '),
                        style: AppText.caption.copyWith(color: muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.lg,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _PriceCell(
                          label: withoutTax ? 'Sale (+tax)' : 'Sale',
                          value: _money(product.sellingPrice),
                          unit: product.unit,
                          emphasised: true,
                        ),
                        if (showPurchasePrice)
                          _PriceCell(
                            label: 'Purchase',
                            value: _money(product.purchasePrice),
                            unit: product.unit,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (!product.isService) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: _StockBadge(
                    product: product,
                    lowStockThreshold: lowStockThreshold,
                  ),
                ),
              ],
              if (!selectionMode)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.xs, top: 2),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceCell extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final bool emphasised;

  const _PriceCell({
    required this.label,
    required this.value,
    this.unit,
    this.emphasised = false,
  });

  @override
  Widget build(BuildContext context) {
    final unitText = unit == null || unit!.trim().isEmpty
        ? ''
        : ' / ${unit!.trim()}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.caption.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
        Text(
          '$value$unitText',
          style: (emphasised ? AppText.subtitle : AppText.body).copyWith(
            color: emphasised
                ? AppColors.labelOf(context)
                : AppColors.secondaryLabelOf(context),
          ),
        ),
      ],
    );
  }
}

/// Stock count, colour-coded: red when out, amber when low.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        StatusPill(
          label: product.quantityLabel,
          variant: isOut
              ? PillVariant.out
              : isLow
              ? PillVariant.low
              : PillVariant.neutral,
        ),
        if (isOut || isLow) ...[
          const SizedBox(height: 2),
          Text(
            isOut ? context.l10n.outOfStock : context.l10n.lowStock,
            style: AppText.caption.copyWith(
              color: isOut
                  ? AppColors.dangerOf(context)
                  : AppColors.warningOf(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
