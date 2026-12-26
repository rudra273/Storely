part of '../scan_screen.dart';

/// Full-screen "Add items" picker: one list where each row's ADD turns into
/// a quantity stepper, so the list itself is the cart. A sticky footer shows
/// the running total and finishes the bill.
class _ItemPickerView extends StatelessWidget {
  final TextEditingController searchCtrl;
  final List<Product> products;
  final bool loading;
  final bool failed;
  final List<BillItem> items;
  final double subtotal;
  final bool canAddCustomLines;
  final bool enabled;
  final bool busy;
  final bool scanOpen;
  final num lowStockThreshold;
  final Widget scanner;
  final VoidCallback onBack;
  final VoidCallback onToggleScan;
  final ValueChanged<String> onSubmit;
  final ValueChanged<String> onQuickAdd;
  final ValueChanged<Product> onAdd;
  final void Function(int index, int delta) onAdjust;
  final void Function(int index, String value) onQuantity;
  final ValueChanged<int> onEditLine;
  final VoidCallback onDone;

  const _ItemPickerView({
    required this.searchCtrl,
    required this.products,
    required this.loading,
    required this.failed,
    required this.items,
    required this.subtotal,
    required this.canAddCustomLines,
    required this.enabled,
    required this.busy,
    required this.scanOpen,
    required this.lowStockThreshold,
    required this.scanner,
    required this.onBack,
    required this.onToggleScan,
    required this.onSubmit,
    required this.onQuickAdd,
    required this.onAdd,
    required this.onAdjust,
    required this.onQuantity,
    required this.onEditLine,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = searchCtrl.text.trim();
    final cartByProduct = {
      for (var index = 0; index < items.length; index++)
        ?items[index].productId: index,
    };
    return Scaffold(
      backgroundColor: AppColors.surfaceOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.surfaceOf(context),
        foregroundColor: AppColors.labelOf(context),
        systemOverlayStyle: AppColors.isDark(context)
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleSpacing: 0,
        leading: IconButton(
          key: const ValueKey('checkout-picker-back'),
          tooltip: l10n.billBack,
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: SizedBox(
          height: 40,
          child: TextField(
            key: const ValueKey('checkout-product-search'),
            controller: searchCtrl,
            autofocus: !scanOpen,
            onSubmitted: onSubmit,
            textInputAction: TextInputAction.search,
            textAlignVertical: TextAlignVertical.center,
            style: AppText.body.copyWith(color: AppColors.labelOf(context)),
            decoration: InputDecoration(
              hintText: l10n.searchBillItemHint,
              hintStyle: AppText.body.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
              prefixIcon: const Icon(Icons.search_rounded, size: 19),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              filled: true,
              fillColor: AppColors.fillOf(context),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 8,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.mdRadius,
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.mdRadius,
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.mdRadius,
                borderSide: BorderSide(
                  color: AppColors.cardBorderOf(context),
                  width: 1,
                ),
              ),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.clear,
                      onPressed: searchCtrl.clear,
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
        ),
        actions: [
          IconButton(
            key: const ValueKey('checkout-picker-scan'),
            tooltip: l10n.scanBarcode,
            isSelected: scanOpen,
            onPressed: onToggleScan,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            selectedIcon: Icon(
              Icons.qr_code_scanner_rounded,
              color: AppColors.tintOf(context),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Column(
        children: [
          if (scanOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: scanner,
            ),
          if (canAddCustomLines && query.isNotEmpty)
            ListTile(
              key: const ValueKey('checkout-quick-item'),
              dense: true,
              enabled: enabled && !busy,
              leading: Icon(
                Icons.add_rounded,
                color: AppColors.tintOf(context),
              ),
              title: Text(
                l10n.billAddItemQuery(query),
                style: AppText.subtitle.copyWith(
                  color: AppColors.tintOf(context),
                ),
              ),
              onTap: () => onQuickAdd(query),
            ),
          if (loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: products.isEmpty
                ? (loading
                      ? const SizedBox.shrink()
                      : _ManualEmptyState(
                          icon: Icons.search_off_rounded,
                          message: failed
                              ? l10n.billSearchFailed
                              : query.isEmpty
                              ? l10n.noItemsYet
                              : l10n.noMatchingProducts,
                        ))
                : ListView.separated(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 0.75,
                      thickness: 0.75,
                      indent: AppSpacing.lg,
                      color: AppColors.separatorOf(context),
                    ),
                    itemBuilder: (_, index) {
                      final product = products[index];
                      final cartIndex = cartByProduct[product.id];
                      return _PickerProductRow(
                        product: product,
                        item: cartIndex == null ? null : items[cartIndex],
                        lowStock: product.isLowStock(lowStockThreshold),
                        enabled: enabled,
                        onAdd: () => onAdd(product),
                        onAdjust: cartIndex == null
                            ? null
                            : (delta) => onAdjust(cartIndex, delta),
                        onQuantity: cartIndex == null
                            ? null
                            : (value) => onQuantity(cartIndex, value),
                        onEdit: cartIndex == null
                            ? null
                            : () => onEditLine(cartIndex),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: items.isEmpty
          ? null
          : _PickerFooter(
              summary:
                  '${l10n.billFooterItemCount(items.length)} · ${rupees(subtotal)}',
              onDone: onDone,
            ),
    );
  }
}

class _PickerProductRow extends StatelessWidget {
  final Product product;
  final BillItem? item;
  final bool lowStock;
  final bool enabled;
  final VoidCallback onAdd;
  final ValueChanged<int>? onAdjust;
  final ValueChanged<String>? onQuantity;
  final VoidCallback? onEdit;

  const _PickerProductRow({
    required this.product,
    required this.item,
    required this.lowStock,
    required this.enabled,
    required this.onAdd,
    required this.onAdjust,
    required this.onQuantity,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final line = item;
    final muted = AppColors.secondaryLabelOf(context);
    final outOfStock =
        product.trackStock && product.quantity <= stockQuantityEpsilon;
    final stockColor = outOfStock
        ? AppColors.dangerOf(context)
        : lowStock
        ? AppColors.warningOf(context)
        : muted;
    return InkWell(
      onTap: !enabled
          ? null
          : line == null
          ? onAdd
          : onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 11,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.headline.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: product.priceLabel,
                          style: AppText.subheadline.copyWith(
                            color: AppColors.labelOf(context),
                            fontWeight: FontWeight.w500,
                            fontFeatures: AppText.tabular,
                          ),
                        ),
                        if (product.trackStock)
                          TextSpan(
                            text:
                                ' · ${context.l10n.billPickerStock(product.quantityLabel)}',
                            style: AppText.footnote.copyWith(color: stockColor),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            if (line == null)
              OutlinedButton(
                key: ValueKey('checkout-product-add-${product.id}'),
                onPressed: enabled ? onAdd : null,
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surfaceOf(context),
                  foregroundColor: AppColors.labelOf(context),
                  side: BorderSide(color: AppColors.cardBorderOf(context)),
                  minimumSize: const Size(68, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.smRadius,
                  ),
                  textStyle: AppText.subheadline.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(context.l10n.addBillItem),
              )
            else
              _CompactStepper(
                line: line,
                fieldKey: ValueKey('checkout-product-qty-${product.id}'),
                enabled: enabled,
                onAdjust: (delta) => onAdjust?.call(delta),
                onQuantity: (value) => onQuantity?.call(value),
              ),
          ],
        ),
      ),
    );
  }
}

class _CompactStepper extends StatelessWidget {
  final BillItem line;
  final Key fieldKey;
  final bool enabled;
  final ValueChanged<int> onAdjust;
  final ValueChanged<String> onQuantity;

  const _CompactStepper({
    required this.line,
    required this.fieldKey,
    required this.enabled,
    required this.onAdjust,
    required this.onQuantity,
  });

  @override
  Widget build(BuildContext context) {
    // 44 wide (Apple's minimum) and 48 tall (Android's) keeps the stepper
    // narrow enough to leave room for the item name.
    const buttonSize = BoxConstraints(minWidth: 44, minHeight: 48);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.accentOf(context), width: 1.5),
        borderRadius: AppRadius.smRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: enabled ? () => onAdjust(-1) : null,
            tooltip: context.l10n.decreaseQuantity,
            constraints: buttonSize,
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.remove_rounded, size: 18),
          ),
          SizedBox(
            width: 44,
            child: _QuantityInput(
              key: ObjectKey(line),
              fieldKey: fieldKey,
              quantity: line.quantity,
              invalidInput: line.draftQuantityInput,
              enabled: enabled,
              onChanged: onQuantity,
            ),
          ),
          IconButton(
            onPressed: enabled ? () => onAdjust(1) : null,
            tooltip: context.l10n.increaseQuantity,
            constraints: buttonSize,
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.add_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _PickerFooter extends StatelessWidget {
  final String summary;

  /// The picker's footer finishes with Done; the bill page's with [onBill].
  final VoidCallback? onDone;
  final String? billLabel;
  final VoidCallback? onBill;
  final Key? billKey;
  final Key summaryKey;

  const _PickerFooter({
    required this.summary,
    this.summaryKey = const ValueKey('checkout-picker-summary'),
    this.billKey,
    this.onDone,
    this.billLabel,
    this.onBill,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border(top: BorderSide(color: AppColors.cardBorderOf(context))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  summary,
                  key: summaryKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.subtitle,
                ),
              ),
              if (onDone != null)
                FilledButton(
                  key: const ValueKey('checkout-picker-done'),
                  onPressed: onDone,
                  child: Text(context.l10n.done),
                )
              else
                TestKeys.tag(
                  TestKeys.scanBillBtn,
                  FilledButton(
                    key: billKey,
                    onPressed: onBill,
                    child: Text(billLabel ?? context.l10n.bill),
                  ),
                  button: true,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One bill line on the bill page. Line 1: name and line total. Line 2:
/// quantity × rate, a stepper, line settings and remove. Tapping the name
/// also opens the line settings.
class _BillLineRow extends StatelessWidget {
  final int index;
  final BillItem item;
  final String? badge;
  final bool enabled;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final ValueChanged<int> onAdjust;
  final ValueChanged<String> onQuantity;

  /// Shown under the line when voice was not fully sure of the item.
  final Widget? check;

  const _BillLineRow({
    required this.index,
    required this.item,
    required this.badge,
    required this.enabled,
    required this.onEdit,
    required this.onRemove,
    required this.onAdjust,
    required this.onQuantity,
    this.check,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final invalidQuantity =
        item.draftQuantityInput != null ||
        saleQuantityThousandths(item.quantity.toString()) == null;
    final detail = [
      '${item.quantityLabel} × ${rupees(item.sellingPriceSnapshot)}',
      ?badge,
    ].join(' · ');
    const iconSize = BoxConstraints(minWidth: 44, minHeight: 48);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: ValueKey('cart-item-name-$index'),
            onTap: enabled ? onEdit : null,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.subtitle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(rupees(item.subtotal), style: AppText.subtitle),
                ],
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.footnote.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ),
              _CompactStepper(
                line: item,
                fieldKey: ValueKey('cart-item-qty-$index'),
                enabled: enabled,
                onAdjust: onAdjust,
                onQuantity: onQuantity,
              ),
              IconButton(
                key: ValueKey('cart-item-edit-$index'),
                tooltip: l10n.billEdit,
                onPressed: enabled ? onEdit : null,
                constraints: iconSize,
                icon: const Icon(Icons.tune_rounded, size: 20),
              ),
              IconButton(
                key: ValueKey('cart-item-remove-$index'),
                tooltip: l10n.delete,
                onPressed: enabled ? onRemove : null,
                constraints: iconSize,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.dangerOf(context),
                ),
              ),
            ],
          ),
          if (invalidQuantity)
            Text(
              saleQuantityGuidance,
              style: AppText.caption.copyWith(
                color: AppColors.dangerOf(context),
              ),
            ),
          ?check,
        ],
      ),
    );
  }
}

/// "Add item" box on the bill page. It opens the full-screen item list with the
/// keyboard up; the scanner icon opens it with the camera.
class _BillSearchField extends StatelessWidget {
  final VoidCallback onSearch;
  final VoidCallback onScan;

  const _BillSearchField({required this.onSearch, required this.onScan});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: AppColors.surfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdRadius,
        side: BorderSide(color: AppColors.cardBorderOf(context)),
      ),
      child: InkWell(
        key: const ValueKey('checkout-add-items'),
        borderRadius: AppRadius.mdRadius,
        onTap: onSearch,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.billAddItemOptional,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 22,
                color: AppColors.separatorOf(context),
              ),
              IconButton(
                key: const ValueKey('checkout-open-scan'),
                tooltip: l10n.scanBarcode,
                onPressed: onScan,
                icon: Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 20,
                  color: AppColors.labelOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Amount box on an empty bill: type the bill total straight in. The bill
/// page's Bill button calls [_AmountFieldState.submit].
class _AmountField extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onBill;

  const _AmountField({
    super.key,
    required this.controller,
    required this.onBill,
  });

  /// The largest total a typed bill can have.
  static const maxAmount = 999999999;

  @override
  State<_AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<_AmountField> {
  final _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// Bills the typed amount. Without one, says what is missing and opens the
  /// keypad on the field.
  void submit() {
    final amount = double.tryParse(widget.controller.text) ?? 0;
    if (amount > 0 && amount <= _AmountField.maxAmount) {
      widget.onBill();
      return;
    }
    final l10n = context.l10n;
    setState(
      () =>
          _error = amount > 0 ? l10n.billAmountTooLarge : l10n.billAmountNeeded,
    );
    if (_focus.hasFocus) {
      // Focused with the keypad closed (back button): focusing again would
      // not reopen it.
      unawaited(SystemChannels.textInput.invokeMethod('TextInput.show'));
    } else {
      _focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextField(
      key: const ValueKey('checkout-amount-field'),
      controller: widget.controller,
      focusNode: _focus,
      // Keeps the message under the field in view above the keypad.
      scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 72),
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      // Done on an empty field only closes the keypad.
      onSubmitted: (text) {
        if (text.isNotEmpty) submit();
      },
      style: AppText.headline.copyWith(
        color: AppColors.labelOf(context),
        fontFeatures: AppText.tabular,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.surfaceOf(context),
        hintText: l10n.billEnterAmount,
        hintStyle: AppText.body.copyWith(
          color: AppColors.secondaryLabelOf(context),
        ),
        // Always shown (prefixText hides until focus), in line with "Add item".
        prefixIcon: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.md,
            end: AppSpacing.xs,
          ),
          child: Text(
            '₹',
            style: AppText.headline.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(),
        errorText: _error,
        errorMaxLines: 3,
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdRadius,
          borderSide: BorderSide(color: AppColors.cardBorderOf(context)),
        ),
      ),
    );
  }
}
