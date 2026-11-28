part of '../products_screen.dart';

class _ProductSheetHeader extends StatelessWidget {
  final String title;
  final VoidCallback onClose;

  const _ProductSheetHeader({required this.title, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(bottom: BorderSide(color: AppColors.borderOf(context))),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrongOf(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.softBgOf(context),
                    foregroundColor: AppColors.inkOf(context),
                    minimumSize: const Size(38, 38),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchaseContextBar extends StatelessWidget {
  final DateTime date;
  final String? supplier;

  const _PurchaseContextBar({required this.date, required this.supplier});

  @override
  Widget build(BuildContext context) {
    final supplierLabel = (supplier == null || supplier!.isEmpty)
        ? 'No supplier'
        : supplier!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.softBgOf(context),
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 16,
            color: AppColors.brandOf(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${_formatFullDate(date)}  ·  $supplierLabel',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.brandOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  const _EditorSection({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border.all(color: AppColors.borderOf(context)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.brandOf(context).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 17, color: AppColors.brandOf(context)),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ),
              if (trailing != null)
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: trailing!,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool active;

  const _ModePill({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: active
            ? AppColors.success.withValues(alpha: 0.12)
            : AppColors.amber.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? AppColors.success : AppColors.amber,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ProductSheetActionBar extends StatelessWidget {
  final double sellingPrice;
  final String? unit;
  final bool isEditing;
  final bool isSaving;
  final Future<void> Function() onPressed;

  const _ProductSheetActionBar({
    required this.sellingPrice,
    required this.unit,
    required this.isEditing,
    required this.isSaving,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final unitText = unit == null || unit!.trim().isEmpty ? '' : ' / $unit';
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 14 + bottomPadding),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border(top: BorderSide(color: AppColors.borderOf(context))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selling Price',
                    style: TextStyle(
                      color: AppColors.inkMutedOf(context),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${rupees(sellingPrice)}$unitText',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.brandOf(context),
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: isSaving ? null : onPressed,
            icon: isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(isEditing ? Icons.check_rounded : Icons.add_rounded),
            label: Text(
              isSaving
                  ? 'Saving'
                  : isEditing
                  ? 'Update'
                  : 'Add',
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandOf(context),
              foregroundColor: AppColors.isDark(context)
                  ? Colors.black
                  : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionDropdown extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> options;
  final String? noValueLabel;
  final String? addLabel;
  final ValueChanged<String?> onChanged;
  final VoidCallback onAdd;
  static const _addValue = '__storely_add_option__';

  const _OptionDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    this.noValueLabel,
    this.addLabel,
    required this.onChanged,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      if (value != null && value!.isNotEmpty && !options.contains(value))
        value!,
      ...options,
    ];

    return DropdownButtonFormField<String>(
      initialValue: value != null && value!.isNotEmpty ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem<String>(
          value: null,
          child: Text(noValueLabel ?? 'No $label'),
        ),
        ...items.map(
          (option) => DropdownMenuItem(
            value: option,
            child: Text(option, overflow: TextOverflow.ellipsis),
          ),
        ),
        DropdownMenuItem<String>(
          value: _addValue,
          child: Row(
            children: [
              const Icon(Icons.add_rounded, size: 18),
              const SizedBox(width: 8),
              Text(addLabel ?? 'Add $label'),
            ],
          ),
        ),
      ],
      onChanged: (selected) {
        if (selected == _addValue) {
          onAdd();
          return;
        }
        onChanged(selected);
      },
    );
  }
}

class _SourcePill extends StatelessWidget {
  final String label;
  final bool imported;

  const _SourcePill({required this.label, required this.imported});

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brandOf(context);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: brand.withValues(
            alpha: AppColors.isDark(context) ? 0.16 : 0.08,
          ),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              imported
                  ? Icons.upload_file_rounded
                  : Icons.phone_android_rounded,
              size: 12,
              color: brand,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: brand,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Track stock" switch plus the per-product reorder level.
class _StockTrackingFields extends StatelessWidget {
  final bool trackStock;
  final TextEditingController reorderController;
  final ValueChanged<bool> onTrackStockChanged;
  final VoidCallback onChanged;

  const _StockTrackingFields({
    required this.trackStock,
    required this.reorderController,
    required this.onTrackStockChanged,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
            key: const ValueKey('product-track-stock'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Track stock'),
            subtitle: Text(
              trackStock
                  ? 'Warns at billing when stock runs out'
                  : 'For services and loose items — no stock count',
              style: AppText.caption,
            ),
            value: trackStock,
            onChanged: onTrackStockChanged,
          ),
        ),
        if (trackStock)
          TextFormField(
            key: const ValueKey('product-reorder-level'),
            controller: reorderController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}')),
            ],
            decoration: const InputDecoration(
              labelText: 'Reorder level',
              hintText: 'Shop default',
              helperText: 'Marked "Low" at or below this',
              prefixIcon: Icon(Icons.notifications_active_outlined, size: 18),
            ),
            onChanged: (_) => onChanged(),
          ),
      ],
    );
  }
}

/// Printed MRP, plus batch no. and expiry for the stock being purchased.
class _MrpAndBatchFields extends StatelessWidget {
  final TextEditingController mrpController;
  final TextEditingController batchController;
  final DateTime? expiryDate;
  final bool showBatch;
  final ValueChanged<DateTime?> onExpiryChanged;
  final VoidCallback onChanged;

  const _MrpAndBatchFields({
    required this.mrpController,
    required this.batchController,
    required this.expiryDate,
    required this.showBatch,
    required this.onExpiryChanged,
    required this.onChanged,
  });

  Future<void> _pickExpiry(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: expiryDate ?? DateTime(now.year, now.month + 6, now.day),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
      helpText: 'Expiry date',
    );
    if (picked != null) onExpiryChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const ValueKey('product-mrp'),
          controller: mrpController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          decoration: const InputDecoration(
            labelText: 'MRP (optional)',
            helperText: 'Printed on the pack. Bills show the saving.',
            prefixText: '₹ ',
            prefixIcon: Icon(Icons.local_offer_outlined, size: 18),
          ),
          onChanged: (_) => onChanged(),
        ),
        if (showBatch) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: const ValueKey('purchase-batch'),
                  controller: batchController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Batch no.',
                    hintText: 'Optional',
                  ),
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  key: const ValueKey('purchase-expiry'),
                  onTap: () => _pickExpiry(context),
                  borderRadius: AppRadius.mdRadius,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Expiry',
                      suffixIcon: expiryDate == null
                          ? const Icon(Icons.event_outlined, size: 18)
                          : IconButton(
                              tooltip: 'Clear expiry',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () => onExpiryChanged(null),
                            ),
                    ),
                    child: Text(
                      expiryDate == null
                          ? 'None'
                          : _formatFullDate(expiryDate!),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
