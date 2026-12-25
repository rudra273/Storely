part of '../products_screen.dart';

/// The shop's items to tick off against the supplier's bill. The page stays
/// open while items are added; each change goes straight to the purchase.
class PurchaseItemPicker extends StatefulWidget {
  static const maxLines = 200;

  final List<Product> products;
  final String? supplier;
  final PurchaseMemory memory;
  final bool? gstRegistered;
  final double lowStockThreshold;

  /// Opens the scanner straight away.
  final bool startWithScan;

  /// The purchase's lines now, and how to replace them.
  final List<PurchaseDraftLine> Function() lines;
  final ValueChanged<List<PurchaseDraftLine>> onChanged;
  final Future<void> Function() onNewItem;
  final Future<String?> Function(BuildContext) scanBarcode;

  const PurchaseItemPicker({
    super.key,
    required this.products,
    required this.lines,
    required this.onChanged,
    required this.onNewItem,
    required this.scanBarcode,
    this.supplier,
    this.memory = const PurchaseMemory(),
    this.gstRegistered,
    this.lowStockThreshold = 5,
    this.startWithScan = false,
  });

  @override
  State<PurchaseItemPicker> createState() => _PurchaseItemPickerState();
}

class _PurchaseItemPickerState extends State<PurchaseItemPicker> {
  final _search = TextEditingController();
  bool _supplierOnly = false;
  bool _lowOnly = false;

  /// Items this supplier sold before, then the rest, each by name.
  late final Set<String> _fromSupplier = _supplierItems();
  late final List<Product> _products =
      widget.products.where((p) => p.trackStock).toList()..sort((a, b) {
        final known = (_known(a) ? 0 : 1) - (_known(b) ? 0 : 1);
        return known != 0
            ? known
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

  @override
  void initState() {
    super.initState();
    CloudService.instance.state.addListener(_changed);
    _search.addListener(_changed);
    if (widget.startWithScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CloudService.instance.state.removeListener(_changed);
    _search.dispose();
    super.dispose();
  }

  Set<String> _supplierItems() {
    final supplier = widget.supplier;
    if (supplier == null) return const {};
    final prefix = PurchaseMemory.key(supplier, '');
    return {
      for (final MapEntry(:key, :value) in widget.memory.items.entries)
        if (key.startsWith(prefix)) value,
      for (final p in widget.products)
        if (p.supplier?.toLowerCase() == supplier.toLowerCase()) p.uuid,
    };
  }

  bool _known(Product p) => _fromSupplier.contains(p.uuid);

  Future<void> _scan() async {
    final code = await widget.scanBarcode(context);
    if (!mounted || code == null) return;
    _search.text = code;
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  void _put(int? index, PurchaseDraftLine? line) {
    final lines = widget.lines();
    if (index == null) {
      if (lines.length >= PurchaseItemPicker.maxLines) {
        _say(context.l10n.npMaxLines(PurchaseItemPicker.maxLines));
        return;
      }
      lines.add(line!);
    } else if (line == null) {
      lines.removeAt(index);
    } else {
      lines[index] = line;
    }
    widget.onChanged(lines);
    setState(() {});
  }

  /// Adds one at the last cost. An item without a real cost needs it first.
  void _add(Product product) {
    final last = lastPurchaseCost(product, gstRegistered: widget.gstRegistered);
    if (last.rate.isEmpty || _costNotSet(product)) {
      _open(product, null);
      return;
    }
    _set(
      product,
      null,
      () => purchaseLineOf(
        product,
        PurchaseLineBill(
          quantity: '1',
          rate: last.rate,
          rateIncludesTax: last.withGst,
          gstPercent: last.gst.isEmpty ? null : last.gst,
        ),
      ),
    );
  }

  void _set(Product product, int? index, PurchaseDraftLine Function() make) {
    try {
      _put(index, make());
    } on FormatException catch (error) {
      _say(error.message);
    }
  }

  /// Sets how many the bill says, in boxes when the line is billed in boxes.
  void _quantity(Product product, int index, String quantity) {
    final line = widget.lines()[index];
    final bill = line.bill;
    _set(product, index, () {
      if (bill != null && bill.isPriced) {
        final next = purchaseLineOf(
          product,
          bill.withQuantity(quantity),
          batch: line.product.purchaseBatchNo,
          expiry: line.product.purchaseExpiry,
        );
        return line.withProduct(
          next.product,
          quantityAdded: next.quantityAdded,
          bill: next.bill,
        );
      }
      final value = double.parse(quantity);
      return line.withProduct(
        line.product.copyWith(quantity: value),
        quantityAdded: value,
      );
    });
  }

  Future<void> _open(Product product, int? index) async {
    final line = index == null ? null : widget.lines()[index];
    final updated = await showModalBottomSheet<PurchaseDraftLine>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PurchaseRestockSheet(
        product: product,
        line: line,
        lastPack: widget.memory.packs[product.uuid],
        gstRegistered: widget.gstRegistered,
        onAddAnother: line == null ? null : () => _open(product, null),
      ),
    );
    if (!mounted || updated == null) return;
    _put(
      index,
      line?.withProduct(
            updated.product,
            quantityAdded: updated.quantityAdded,
            bill: updated.bill,
          ) ??
          updated,
    );
  }

  Future<void> _newItem() async {
    await widget.onNewItem();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!(DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true)) {
      return Scaffold(
        appBar: AppBar(),
        body: AppEmptyState(
          icon: Icons.lock_outline_rounded,
          title: context.l10n.npOwnersOnly,
          message: context.l10n.npDraftKept,
        ),
      );
    }
    final query = _search.text.trim().toLowerCase();
    bool low(Product p) => p.isLowStock(widget.lowStockThreshold);
    final shown = [
      for (final p in _products)
        if ((!_supplierOnly || _known(p)) &&
            (!_lowOnly || low(p)) &&
            (query.isEmpty ||
                p.name.toLowerCase().contains(query) ||
                (p.productCode?.toLowerCase().contains(query) ?? false) ||
                (p.barcode?.toLowerCase().contains(query) ?? false)))
          p,
    ];
    final lines = widget.lines();
    final byProduct = <String, List<int>>{};
    var total = BigInt.zero;
    for (var i = 0; i < lines.length; i++) {
      final uuid = lines[i].restockTarget?.uuid;
      if (uuid != null) (byProduct[uuid] ??= []).add(i);
      total += _lineTotal(lines[i]);
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.addItems)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: AppSearchBar(
              controller: _search,
              hint: context.l10n.npItemSearch,
              clearTooltip: context.l10n.purClearSearch,
              onScan: _scan,
              scanTooltip: context.l10n.itemsScanBarcode,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  if (_fromSupplier.isNotEmpty) ...[
                    AppFilterChip(
                      label: context.l10n.npFrom(widget.supplier!),
                      selected: _supplierOnly,
                      onTap: () =>
                          setState(() => _supplierOnly = !_supplierOnly),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  AppFilterChip(
                    label: context.l10n.npRunningLow,
                    selected: _lowOnly,
                    onTap: () => setState(() => _lowOnly = !_lowOnly),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppFilterChip(
                    label: context.l10n.npNewItem,
                    icon: Icons.add_rounded,
                    selected: false,
                    onTap: _newItem,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? AppEmptyState(
                    icon: Icons.search_off_rounded,
                    title: context.l10n.npNoMatch,
                    message: context.l10n.npNoMatchHint,
                    actionLabel: context.l10n.npAddNewItem,
                    onAction: _newItem,
                  )
                : ListView.separated(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      indent: AppSpacing.lg,
                      color: AppColors.separatorOf(context),
                    ),
                    itemBuilder: (_, i) {
                      final product = shown[i];
                      final at = byProduct[product.uuid] ?? const <int>[];
                      return _PurchasePickRow(
                        key: ValueKey(product.uuid),
                        product: product,
                        lines: [for (final index in at) lines[index]],
                        pack: widget.memory.packs[product.uuid],
                        low: low(product),
                        onAdd: () => _add(product),
                        onOpen: () =>
                            _open(product, at.isEmpty ? null : at.last),
                        onQuantity: at.length == 1
                            ? (value) => _quantity(product, at.single, value)
                            : null,
                        onRemove: at.length == 1
                            ? () => _put(at.single, null)
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : _PurchaseFooter(
              title: purchasePaiseMoney(total),
              subtitle: context.l10n.npOnBill(
                context.l10n.purItems(lines.length),
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l10n.done),
                ),
              ],
            ),
    );
  }
}

/// Items saved without a cost before version 1.1 have their selling price as
/// the cost.
bool _costNotSet(Product product) =>
    product.purchasePrice == 0 || product.purchasePrice == product.sellingPrice;

/// What a line comes to on the bill, GST included.
BigInt _lineTotal(PurchaseDraftLine line) {
  final bill = line.bill;
  if (bill != null && bill.isPriced) {
    final amounts = bill.amounts(
      costIncludesTax: costIncludesTax(line.product),
    );
    return amounts.taxable + amounts.tax;
  }
  return purchaseLineCents(
    purchaseDecimal(line.quantityAdded),
    purchaseDecimal(line.product.purchasePrice),
  );
}

/// "10 pc × ₹20.00 · 5% GST · 1 free", as the supplier billed it.
String _lineDetail(BuildContext context, PurchaseDraftLine line) {
  final l10n = context.l10n;
  final bill = line.bill;
  final unit = line.product.unit ?? 'pc';
  if (bill != null && !bill.isPriced && bill.unclear.isNotEmpty) {
    final rate = bill.rate;
    return '${bill.quantity ?? '?'} ${bill.packName ?? unit} × '
        '${rate == null ? '?' : purchaseMoney(rate)}';
  }
  if (bill == null || !bill.isPriced) {
    return '${purchaseDecimal(line.quantityAdded)} $unit × '
        '${purchaseMoney(purchaseDecimal(line.product.purchasePrice))}';
  }
  final pack = bill.packSize == null ? unit : bill.packName ?? l10n.npPack;
  final discount = purchasePaise(bill.discount);
  return [
    '${bill.quantity} $pack × ${purchaseMoney(bill.rate!)}',
    if (bill.packSize != null) l10n.npPackEach('${bill.packSize} $unit'),
    if (bill.freeQuantity != null)
      l10n.npPacksFree('${bill.freeQuantity} $pack'),
    if (bill.discountPercent != null)
      l10n.npPercentOffLine(bill.discountPercent!)
    else if (discount > BigInt.zero)
      l10n.npAmountOffLine(purchasePaiseMoney(discount)),
    if (bill.gstPercent != null)
      bill.rateIncludesTax
          ? l10n.npInclGst(bill.gstPercent!)
          : l10n.npPlusGst(bill.gstPercent!),
  ].join(' · ');
}

class _PurchasePickRow extends StatelessWidget {
  final Product product;
  final List<PurchaseDraftLine> lines;
  final PurchasePack? pack;
  final bool low;
  final VoidCallback onAdd;
  final VoidCallback onOpen;
  final ValueChanged<String>? onQuantity;
  final VoidCallback? onRemove;

  const _PurchasePickRow({
    super.key,
    required this.product,
    required this.lines,
    required this.pack,
    required this.low,
    required this.onAdd,
    required this.onOpen,
    required this.onQuantity,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppText.footnote.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    final line = lines.length == 1 ? lines.single : null;
    final cost = _costNotSet(product)
        ? context.l10n.npNoCost
        : context.l10n.npLastCost(rupees(product.purchasePrice));
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.headline.copyWith(color: AppColors.labelOf(context)),
        ),
        const SizedBox(height: AppSpacing.xs / 2),
        if (line != null)
          Text(
            '${_lineDetail(context, line)}\n${purchasePaiseMoney(_lineTotal(line))}',
            style: muted.copyWith(color: AppColors.labelOf(context)),
          )
        else ...[
          Text.rich(
            TextSpan(
              text: '$cost · ',
              children: [
                TextSpan(
                  text: context.l10n.npStock(product.quantityLabel),
                  style: low
                      ? TextStyle(color: AppColors.warningOf(context))
                      : null,
                ),
              ],
            ),
            style: muted,
          ),
          if (pack != null && lines.isEmpty)
            Text(
              context.l10n.npCameIn(
                pack!.name ?? context.l10n.npPacks,
                pack!.size,
              ),
              style: muted,
            ),
        ],
      ],
    );
    final control = switch (lines.length) {
      0 => OutlinedButton(onPressed: onAdd, child: Text(context.l10n.npAdd)),
      1 => _PurchaseStepper(
        quantity:
            line!.bill?.quantity ?? purchaseDecimal(lines.single.quantityAdded),
        name: product.name,
        onChanged: onQuantity!,
        onRemove: onRemove!,
      ),
      _ => TextButton(
        onPressed: onOpen,
        child: Text(context.l10n.npLines(lines.length)),
      ),
    };
    return ColoredBox(
      color: lines.isEmpty
          ? AppColors.surfaceOf(context)
          : AppColors.brandGoldSoftOf(context),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: AppText.isLarge(context)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      text,
                      const SizedBox(height: AppSpacing.sm),
                      control,
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: text),
                      const SizedBox(width: AppSpacing.md),
                      control,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// − quantity +. The quantity can be typed. Going below one removes the line.
class _PurchaseStepper extends StatefulWidget {
  final String quantity;
  final String name;
  final ValueChanged<String> onChanged;
  final VoidCallback onRemove;
  const _PurchaseStepper({
    required this.quantity,
    required this.name,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  State<_PurchaseStepper> createState() => _PurchaseStepperState();
}

class _PurchaseStepperState extends State<_PurchaseStepper> {
  late final _field = TextEditingController(text: widget.quantity);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _field.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _field.text.length,
        );
      } else {
        _field.text = widget.quantity; // Drops anything half typed.
      }
    });
  }

  @override
  void didUpdateWidget(_PurchaseStepper old) {
    super.didUpdateWidget(old);
    if (old.quantity != widget.quantity && _value(_field.text) != _now) {
      _field.text = widget.quantity;
    }
  }

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  static final _one = BigInt.from(10000);
  BigInt? get _now => _value(widget.quantity);
  static BigInt? _value(String text) =>
      RegExp(r'^\d{1,9}(\.\d{1,4})?$').hasMatch(text.trim())
      ? decimalScaledInteger(text, scale: 4)
      : null;

  void _step(BigInt by) {
    final next = (_now ?? BigInt.zero) + by;
    if (next <= BigInt.zero) {
      widget.onRemove();
    } else {
      widget.onChanged(decimalTextFromScaled(next, scale: 4));
    }
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfaceOf(context),
      border: Border.all(color: AppColors.brandGoldOf(context)),
      borderRadius: AppRadius.mdRadius,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: context.l10n.npOneLess(widget.name),
          onPressed: () => _step(-_one),
          icon: Icon(
            (_now ?? BigInt.zero) <= _one
                ? Icons.delete_outline_rounded
                : Icons.remove_rounded,
            size: 20,
          ),
        ),
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(44),
          child: TextField(
            controller: _field,
            focusNode: _focus,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: AppText.headline.copyWith(fontFeatures: AppText.tabular),
            decoration: const InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            ),
            onChanged: (text) {
              final value = _value(text);
              if (value != null && value > BigInt.zero) {
                widget.onChanged(decimalTextFromScaled(value, scale: 4));
              }
            },
          ),
        ),
        IconButton(
          tooltip: context.l10n.npOneMore(widget.name),
          onPressed: () => _step(_one),
          icon: const Icon(Icons.add_rounded, size: 20),
        ),
      ],
    ),
  );
}

/// The amount and the next step, fixed to the bottom of a purchase page.
class _PurchaseFooter extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool problem;
  final List<Widget> actions;
  const _PurchaseFooter({
    required this.title,
    required this.subtitle,
    required this.actions,
    this.problem = false,
  });

  Widget _amount() => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Text(
      title,
      style: AppText.title2.copyWith(fontFeatures: AppText.tabular),
    ),
  );

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfaceOf(context),
      border: Border(top: BorderSide(color: AppColors.cardBorderOf(context))),
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (AppText.isLarge(context)) ...[
            _amount(),
            Row(
              children: [
                for (final (index, action) in actions.indexed) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(child: action),
                ],
              ],
            ),
          ] else
            Row(
              children: [
                Expanded(child: _amount()),
                for (final action in actions) ...[
                  const SizedBox(width: AppSpacing.sm),
                  action,
                ],
              ],
            ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            // The page says it in full; the bar must leave room for the page.
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.subheadline.copyWith(
              color: problem
                  ? AppColors.dangerOf(context)
                  : AppColors.secondaryLabelOf(context),
            ),
          ),
        ],
      ),
    ),
  );
}
