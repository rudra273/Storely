part of '../scan_screen.dart';

class _ManualEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _ManualEmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.inkMutedOf(context)),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(message, style: AppText.caption)),
        ],
      ),
    );
  }
}

class _ManualProductTile extends StatelessWidget {
  final Product product;
  final VoidCallback onAdd;
  final BillItem? item;
  final ValueChanged<int>? onAdjust;
  final ValueChanged<String>? onQuantity;
  final bool enabled;

  const _ManualProductTile({
    required this.product,
    required this.onAdd,
    required this.item,
    required this.onAdjust,
    required this.onQuantity,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final line = item;
    return Material(
      color: AppColors.softBgOf(context),
      borderRadius: AppRadius.mdRadius,
      child: InkWell(
        onTap: enabled && line == null ? onAdd : null,
        borderRadius: AppRadius.mdRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.subtitle,
                    ),
                    Text(
                      [
                        product.priceLabel,
                        ?product.itemCode,
                        ?product.barcode,
                        if (product.trackStock && product.quantity <= 0)
                          context.l10n.billOutOfStock,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              if (line == null)
                TextButton(
                  key: ValueKey('checkout-product-add-${product.id}'),
                  onPressed: enabled ? onAdd : null,
                  child: Text(context.l10n.addBillItem),
                )
              else ...[
                IconButton(
                  onPressed: enabled ? () => onAdjust?.call(-1) : null,
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 42,
                  child: _QuantityInput(
                    key: ObjectKey(line),
                    fieldKey: ValueKey('checkout-product-qty-${product.id}'),
                    quantity: line.quantity,
                    invalidInput: line.draftQuantityInput,
                    enabled: enabled,
                    onChanged: (value) => onQuantity?.call(value),
                  ),
                ),
                IconButton(
                  onPressed: enabled ? () => onAdjust?.call(1) : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown in place of the camera when it is missing or permission is denied,
/// so billing can continue by search.
class _ScannerUnavailable extends StatelessWidget {
  final String message;
  final VoidCallback onUseSearch;

  const _ScannerUnavailable({required this.message, required this.onUseSearch});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceOf(context),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.no_photography_outlined,
                size: 36,
                color: AppColors.inkMutedOf(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(
                  color: AppColors.inkMutedOf(context),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: onUseSearch,
                icon: const Icon(Icons.search_rounded),
                label: Text(context.l10n.searchItemsBtn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
