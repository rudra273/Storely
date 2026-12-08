part of '../products_screen.dart';

/// Clean scannable item row for the Items catalog: title + optional meta +
/// compact pricing on the left, one clean stock pill + chevron on the right.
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
    final unitSuffix =
        product.unit == null || product.unit!.trim().isEmpty
            ? ''
            : '/${product.unit!.trim()}';

    return Material(
      color: isSelected
          ? AppColors.accentSoftOf(context)
          : AppColors.surfaceOf(context),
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (selectionMode) ...[
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: isSelected
                      ? AppColors.accentOf(context)
                      : AppColors.tertiaryLabelOf(context),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            product.name,
                            style: AppText.headline.copyWith(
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
                        details.join(' · '),
                        style: AppText.footnote.copyWith(color: muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _InlinePrice(
                          label: withoutTax ? 'Sale (+tax)' : 'Sale',
                          value: '${_money(product.sellingPrice)}$unitSuffix',
                          emphasised: true,
                        ),
                        if (showPurchasePrice)
                          _InlinePrice(
                            label: 'Purchase',
                            value:
                                '${_money(product.purchasePrice)}$unitSuffix',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (!product.isService)
                _StockBadge(
                  product: product,
                  lowStockThreshold: lowStockThreshold,
                ),
              if (!selectionMode) ...[
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.tertiaryLabelOf(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InlinePrice extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasised;

  const _InlinePrice({
    required this.label,
    required this.value,
    this.emphasised = false,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: AppText.footnote.copyWith(color: muted),
          ),
          TextSpan(
            text: value,
            style: (emphasised ? AppText.callout : AppText.subheadline)
                .copyWith(
                  color: emphasised ? AppColors.labelOf(context) : muted,
                  fontWeight: emphasised ? FontWeight.w600 : FontWeight.w500,
                  fontFeatures: AppText.tabular,
                ),
          ),
        ],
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
