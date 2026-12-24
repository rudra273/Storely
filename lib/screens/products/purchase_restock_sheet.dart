part of '../products_screen.dart';

class PurchaseProductPicker extends StatefulWidget {
  final List<Product> products;
  final Future<String?> Function(BuildContext) scanBarcode;
  const PurchaseProductPicker({
    super.key,
    required this.products,
    required this.scanBarcode,
  });
  @override
  State<PurchaseProductPicker> createState() => _PurchaseProductPickerState();
}

class _PurchaseProductPickerState extends State<PurchaseProductPicker> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final matches = widget.products
        .where(
          (p) =>
              p.trackStock &&
              (query.isEmpty ||
                  p.name.toLowerCase().contains(query) ||
                  (p.productCode?.toLowerCase().contains(query) ?? false) ||
                  (p.barcode?.toLowerCase().contains(query) ?? false)),
        )
        .toList();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .8,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Text(
                'Choose item to restock',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Search name, code or barcode',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'Scan barcode',
                    icon: const Icon(Icons.qr_code_scanner),
                    onPressed: () async {
                      final code = await widget.scanBarcode(context);
                      if (!mounted || code == null) return;
                      setState(() => _search.text = code);
                    },
                  ),
                ),
              ),
              Expanded(
                child: matches.isEmpty
                    ? const Center(
                        child: Text(
                          'No tracked items match. Add a new item from the purchase.',
                        ),
                      )
                    : ListView.builder(
                        itemCount: matches.length,
                        itemBuilder: (_, i) {
                          final p = matches[i];
                          return ListTile(
                            title: Text(p.name),
                            subtitle: Text(
                              '${p.productCode ?? p.barcode ?? 'No code'} · Stock ${p.quantityLabel}',
                            ),
                            onTap: () => Navigator.pop(context, p),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PurchaseRestockSheet extends StatefulWidget {
  final Product product;
  final PurchaseDraftLine? line;
  final PurchasePack? lastPack;

  /// Whether the shop is GST registered, which sets how costs are typed at
  /// first. Null follows the item.
  final bool? gstRegistered;
  const PurchaseRestockSheet({
    super.key,
    required this.product,
    this.line,
    this.lastPack,
    this.gstRegistered,
  });
  @override
  State<PurchaseRestockSheet> createState() => _PurchaseRestockSheetState();
}

class _PurchaseRestockSheetState extends State<PurchaseRestockSheet> {
  final _form = GlobalKey<FormState>();
  late TextEditingController _quantity;
  late TextEditingController _cost;
  late TextEditingController _batch;
  late final TextEditingController _gst;
  late final TextEditingController _free;
  late final TextEditingController _packName;
  late final TextEditingController _packSize;
  late final TextEditingController _discount;
  late final TextEditingController _newPrice;
  late final TextEditingController _newMrp;
  late bool _withGst;
  late final String _suggestedCost;
  DateTime? _expiry;
  bool get _isNew => widget.line != null && !widget.line!.isRestock;
  @override
  void initState() {
    super.initState();
    CloudService.instance.state.addListener(_accessChanged);
    final p = widget.line?.product ?? widget.product;
    final bill = widget.line?.bill;
    final gst = p.taxType == TaxType.taxable ? p.gstPercent ?? 0 : 0.0;
    _quantity = TextEditingController(
      text:
          bill?.quantity ??
          (widget.line == null
              ? ''
              : purchaseDecimal(widget.line!.quantityAdded)),
    );
    // Half a paisa from an old average cost must not stop the sheet opening.
    _cost = TextEditingController(
      text:
          bill?.rate ??
          // Never bought before: an empty box, not a cost of zero.
          (widget.line == null && p.purchasePrice == 0
              ? ''
              : normalizePurchaseDecimal(p.purchasePrice.toStringAsFixed(4))),
    );
    _withGst = bill?.isPriced == true
        ? bill!.rateIncludesTax
        : costIncludesTax(p);
    _gst = TextEditingController(
      text: bill?.isPriced == true
          ? bill!.gstPercent
          : gst > 0
          ? purchaseDecimal(gst)
          : '',
    );
    // Registered shops buy at prices before GST, others at prices with it. The
    // suggested last cost is converted, so it means the same either way.
    final withGst = widget.gstRegistered == null
        ? null
        : !widget.gstRegistered!;
    if (widget.line == null && withGst != null && withGst != _withGst) {
      if (gst > 0 && _cost.text.isNotEmpty) {
        _cost.text = convertRate(_cost.text, _gst.text, addTax: withGst);
      }
      _withGst = withGst;
    }
    _free = TextEditingController(text: bill?.freeQuantity);
    _packName = TextEditingController(text: bill?.packName);
    _packSize = TextEditingController(text: bill?.packSize);
    _discount = TextEditingController(text: bill?.discount);
    _newPrice = TextEditingController(text: bill?.newSellingPrice);
    _newMrp = TextEditingController(text: bill?.newMrp);
    _batch = TextEditingController(
      text: widget.line?.product.purchaseBatchNo ?? '',
    );
    _expiry = widget.line?.product.purchaseExpiry;
    _suggestedCost = widget.line == null ? _cost.text : '';
  }

  void _accessChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CloudService.instance.state.removeListener(_accessChanged);
    _quantity.dispose();
    _cost.dispose();
    _batch.dispose();
    for (final field in [
      _gst,
      _free,
      _packName,
      _packSize,
      _discount,
      _newPrice,
      _newMrp,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  String? _number(String? text, {bool positive = false}) {
    final raw = text?.trim() ?? '';
    if (!RegExp(r'^\d+(\.\d{1,4})?$').hasMatch(raw)) {
      return 'Enter a number with up to 4 decimal places';
    }
    final value = double.tryParse(raw);
    if (value == null ||
        !value.isFinite ||
        value > 9999999999.9999 ||
        (positive && value <= 0)) {
      return positive
          ? 'Enter a quantity greater than zero'
          : 'Enter a valid cost';
    }
    return null;
  }

  PurchaseLineBill get _bill => PurchaseLineBill(
    quantity: _blankToNull(_quantity),
    freeQuantity: _blankToNull(_free),
    packName: _blankToNull(_packSize) == null ? null : _blankToNull(_packName),
    packSize: _blankToNull(_packSize),
    rate: _blankToNull(_cost),
    rateIncludesTax: _withGst,
    discount: _blankToNull(_discount),
    gstPercent: _blankToNull(_gst),
    supplierItemName: widget.line?.bill?.supplierItemName,
    newSellingPrice: _blankToNull(_newPrice),
    newMrp: _blankToNull(_newMrp),
  );

  PurchaseLineAmounts? get _amounts {
    try {
      final amounts = _bill.amounts(
        costIncludesTax: costIncludesTax(widget.product),
      );
      return amounts;
    } catch (_) {
      return null; // Half typed; the fields say what is missing.
    }
  }

  /// What a stock unit costs now, against the item's cost before this bill.
  String? _summary(PurchaseLineAmounts? amounts) {
    if (amounts == null) return null;
    final unit = widget.product.unit ?? 'pcs';
    final cost = double.parse(amounts.unitCost);
    final last = widget.product.purchasePrice;
    final mode = amounts.tax == BigInt.zero
        ? ''
        : costIncludesTax(widget.product)
        ? ' (with GST)'
        : ' (before GST)';
    final text =
        'Adds ${amounts.stockQuantity} $unit at '
        '${purchaseMoney(amounts.unitCost)} each$mode. '
        'Line total ${purchaseMoney(purchaseCentsText(amounts.taxable + amounts.tax))}.';
    if (_isNew || last <= 0 || (cost - last).abs() < 0.005) return text;
    final change = (cost - last).abs() / last * 100;
    return '$text\nCost ${cost > last ? 'up' : 'down'} '
        '${change.toStringAsFixed(1)}% from ${rupees(last)}.';
  }

  void _save() {
    if (!(DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true)) {
      return;
    }
    if (!_form.currentState!.validate()) return;
    final PurchaseLineAmounts amounts;
    try {
      amounts = _bill.amounts(costIncludesTax: costIncludesTax(widget.product));
      normalizePurchaseDecimal(amounts.stockQuantity);
    } on FormatException catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    final quantity = double.parse(amounts.stockQuantity);
    final p = PurchaseDraftLine.productFromJson({
      ...PurchaseDraftLine.productJson(widget.product),
      'purchase_price': double.parse(amounts.unitCost),
      'quantity_cache': quantity,
      'purchase_batch_no': _batch.text.trim().isEmpty
          ? null
          : _batch.text.trim(),
      'purchase_expiry': _expiry?.toIso8601String(),
    });
    Navigator.pop(
      context,
      PurchaseDraftLine(
        product: p,
        quantityAdded: quantity,
        restockTarget: _isNew ? null : widget.product,
        bill: _bill,
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      !(DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true)
      ? const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Purchase costs are available to owners and admins only.',
            ),
          ),
        )
      : SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.viewInsetsOf(context).bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.product.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (!_isNew) ...[
                      Text('Current stock: ${widget.product.quantityLabel}'),
                      const Text(
                        'Selling price and item settings stay unchanged unless you set new prices below.',
                      ),
                    ],
                    if (widget.line?.bill?.unclear.isNotEmpty ?? false)
                      Text(
                        'Check against the bill: ${widget.line!.bill!.unclear.join(', ')}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _quantity,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText:
                            'Quantity received (${_blankToNull(_packSize) == null ? widget.product.unit ?? 'pcs' : _blankToNull(_packName) ?? 'packs'})',
                      ),
                      validator: (value) => _number(value, positive: true),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _cost,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: _blankToNull(_packSize) == null
                            ? 'Unit purchase cost'
                            : 'Cost per ${_blankToNull(_packName) ?? 'pack'}',
                        helperText: _suggestedCost.isEmpty
                            ? null
                            : 'Last cost is a suggestion. Enter the cost for this receipt.',
                        helperMaxLines: 3,
                      ),
                      validator: _number,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _gst,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'GST % on this item (optional)',
                      ),
                      validator: (value) {
                        final rate = double.tryParse((value ?? '').trim());
                        return (value ?? '').trim().isEmpty ||
                                (rate != null && isAllowedGstRate(rate))
                            ? null
                            : 'Use a GST rate such as 5, 12, 18 or 28';
                      },
                    ),
                    if (_blankToNull(_gst) != null) ...[
                      const SizedBox(height: 12),
                      const Text('The cost above is'),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          for (final withGst in [false, true])
                            ChoiceChip(
                              label: Text(withGst ? 'With GST' : 'Before GST'),
                              selected: _withGst == withGst,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.padded,
                              onSelected: (_) =>
                                  setState(() => _withGst = withGst),
                            ),
                        ],
                      ),
                    ],
                    ExpansionTile(
                      title: const Text('Box, free items and discount'),
                      // Room for the first field's floating label.
                      childrenPadding: const EdgeInsets.only(
                        top: AppSpacing.sm,
                      ),
                      maintainState: true,
                      initiallyExpanded:
                          widget.line?.bill?.packSize != null ||
                          widget.line?.bill?.freeQuantity != null ||
                          widget.line?.bill?.discount != null,
                      children: [
                        if (widget.lastPack != null &&
                            _blankToNull(_packSize) == null)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: () => setState(() {
                                // The suggested cost was for one unit.
                                if (_cost.text.isNotEmpty &&
                                    _cost.text == _suggestedCost) {
                                  _cost.text = packRate(
                                    _cost.text,
                                    widget.lastPack!.size,
                                  );
                                }
                                _packName.text = widget.lastPack!.name ?? '';
                                _packSize.text = widget.lastPack!.size;
                              }),
                              child: Text(
                                'Bought last time in ${widget.lastPack!.name ?? 'packs'} of ${widget.lastPack!.size}. Use this',
                              ),
                            ),
                          ),
                        TextFormField(
                          controller: _packSize,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText:
                                '${widget.product.unit ?? 'pcs'} in one box or pack',
                            helperText:
                                'Fill this when the bill counts boxes. Stock still counts ${widget.product.unit ?? 'pcs'}.',
                            helperMaxLines: 3,
                          ),
                          validator: (value) => (value ?? '').trim().isEmpty
                              ? null
                              : _number(value, positive: true),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _packName,
                          maxLength: 30,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Pack name, such as Box',
                          ),
                        ),
                        TextFormField(
                          controller: _free,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Free quantity',
                            helperText:
                                'For 10 + 1 free, enter 10 above and 1 here.',
                            helperMaxLines: 3,
                          ),
                          validator: (value) =>
                              _optionalAmount(value, places: 4),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _discount,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Discount on this line (₹)',
                          ),
                          validator: _optionalAmount,
                        ),
                      ],
                    ),
                    if (_summary(_amounts) case final summary?)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          summary,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    if (!_isNew)
                      ExpansionTile(
                        title: const Text('New selling price or MRP'),
                        // Room for the first field's floating label.
                        childrenPadding: const EdgeInsets.only(
                          top: AppSpacing.sm,
                        ),
                        maintainState: true,
                        children: [
                          TextFormField(
                            controller: _newPrice,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'New selling price (₹)',
                              helperText:
                                  'Now ${rupees(widget.product.sellingPrice)}. Blank keeps it.',
                              helperMaxLines: 3,
                            ),
                            validator: _optionalAmount,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _newMrp,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'New MRP (₹)',
                              helperText: widget.product.printedMrp == null
                                  ? 'No MRP saved yet.'
                                  : 'Now ${rupees(widget.product.printedMrp!)}. Blank keeps it.',
                              helperMaxLines: 3,
                            ),
                            validator: _optionalAmount,
                          ),
                        ],
                      ),
                    ExpansionTile(
                      title: const Text('Batch and expiry (optional)'),
                      // Room for the first field's floating label.
                      childrenPadding: const EdgeInsets.only(
                        top: AppSpacing.sm,
                      ),
                      children: [
                        TextFormField(
                          controller: _batch,
                          maxLength: 100,
                          decoration: const InputDecoration(
                            labelText: 'Batch number',
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton(
                              onPressed: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: _expiry ?? DateTime.now(),
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(2100),
                                );
                                if (date != null && mounted) {
                                  setState(() => _expiry = date);
                                }
                              },
                              child: Text(
                                _expiry == null
                                    ? 'Choose expiry date'
                                    : 'Expires ${_formatFullDate(_expiry!)}',
                              ),
                            ),
                            if (_expiry != null)
                              TextButton(
                                onPressed: () => setState(() => _expiry = null),
                                child: const Text('Clear expiry'),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _save,
                      child: Text(
                        widget.line == null ? 'Add to purchase' : 'Update line',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
}
