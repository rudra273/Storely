part of '../products_screen.dart';

/// What an item cost last time, as this shop types costs. Registered shops buy
/// at prices before GST and others at prices with it, so the saved cost is
/// converted to mean the same. [rate] is empty for an item never bought.
({String rate, bool withGst, String gst}) lastPurchaseCost(
  Product product, {
  bool? gstRegistered,
}) {
  final percent = product.taxType == TaxType.taxable
      ? product.gstPercent ?? 0
      : 0.0;
  final gst = percent > 0 ? purchaseDecimal(percent) : '';
  final saved = costIncludesTax(product);
  final withGst = gstRegistered == null ? saved : !gstRegistered;
  // Half a paisa from an old average cost must not stop a purchase.
  var rate = product.purchasePrice == 0
      ? ''
      : normalizePurchaseDecimal(product.purchasePrice.toStringAsFixed(4));
  if (withGst != saved && gst.isNotEmpty && rate.isNotEmpty) {
    rate = convertRate(rate, gst, addTax: withGst);
  }
  return (rate: rate, withGst: withGst, gst: gst);
}

class PurchaseRestockSheet extends StatefulWidget {
  final Product product;
  final PurchaseDraftLine? line;
  final PurchasePack? lastPack;

  /// Whether the shop is GST registered, which sets how costs are typed at
  /// first. Null follows the item.
  final bool? gstRegistered;

  /// Set to offer buying the same item again at another cost or batch.
  final VoidCallback? onAddAnother;
  const PurchaseRestockSheet({
    super.key,
    required this.product,
    this.line,
    this.lastPack,
    this.gstRegistered,
    this.onAddAnother,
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
  late bool _discountPercent;
  late final String _suggestedCost;
  DateTime? _expiry;
  bool get _isNew => widget.line != null && !widget.line!.isRestock;
  @override
  void initState() {
    super.initState();
    CloudService.instance.state.addListener(_accessChanged);
    final p = widget.line?.product ?? widget.product;
    final bill = widget.line?.bill;
    final last = lastPurchaseCost(
      p,
      gstRegistered: widget.line == null ? widget.gstRegistered : null,
    );
    // Numbers a photo did not show stay empty, never filled from last time.
    final unread = bill?.unclear.isNotEmpty ?? false;
    _quantity = TextEditingController(
      text:
          bill?.quantity ??
          (widget.line == null || unread
              ? ''
              : purchaseDecimal(widget.line!.quantityAdded)),
    );
    _cost = TextEditingController(
      text:
          bill?.rate ??
          (unread
              ? ''
              : widget.line != null && last.rate.isEmpty
              ? '0'
              : last.rate),
    );
    final priced = unread || bill?.isPriced == true;
    _withGst = priced ? bill!.rateIncludesTax : last.withGst;
    _gst = TextEditingController(text: priced ? bill!.gstPercent : last.gst);
    _free = TextEditingController(text: bill?.freeQuantity);
    _packName = TextEditingController(text: bill?.packName);
    _packSize = TextEditingController(text: bill?.packSize);
    _discount = TextEditingController(
      text: bill?.discountPercent ?? bill?.discount,
    );
    _discountPercent = bill?.discountPercent != null;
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
      return context.l10n.npDecimals(4);
    }
    final value = double.tryParse(raw);
    if (value == null ||
        !value.isFinite ||
        value > 9999999999.9999 ||
        (positive && value <= 0)) {
      return positive ? context.l10n.npQtyPositive : context.l10n.npBadCost;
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
    discount: _discountPercent && _blankToNull(_discount) != null
        ? PurchaseLineBill.lineDiscount(
            _blankToNull(_quantity),
            _blankToNull(_cost),
            _blankToNull(_discount)!,
          )
        : _blankToNull(_discount),
    discountPercent: _discountPercent ? _blankToNull(_discount) : null,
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
        ? ' ${context.l10n.npModeWith}'
        : ' ${context.l10n.npModeBefore}';
    final text = context.l10n.npAdds(
      '${amounts.stockQuantity} $unit',
      purchaseMoney(amounts.unitCost),
      mode,
      purchaseMoney(purchaseCentsText(amounts.taxable + amounts.tax)),
    );
    if (_isNew || last <= 0 || (cost - last).abs() < 0.005) return text;
    final change = ((cost - last).abs() / last * 100).toStringAsFixed(1);
    final compared = cost > last
        ? context.l10n.npCostUp(change, rupees(last))
        : context.l10n.npCostDown(change, rupees(last));
    return '$text\n$compared';
  }

  void _save() {
    if (!(DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true)) {
      return;
    }
    if (!_form.currentState!.validate()) return;
    try {
      Navigator.pop(
        context,
        purchaseLineOf(
          widget.product,
          _bill,
          restock: !_isNew,
          batch: _blankToNull(_batch),
          expiry: _expiry,
        ),
      );
    } on FormatException catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) =>
      !(DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true)
      ? SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(context.l10n.npCostsOwners),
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
            // The button stays above the keyboard while the fields scroll.
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    child: Form(
                      key: _form,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(widget.product.name, style: AppText.title2),
                          if (!_isNew)
                            Text(
                              [
                                context.l10n.npInStock(
                                  widget.product.quantityLabel,
                                ),
                                if (widget.product.purchasePrice > 0)
                                  context.l10n.npLastCostSmall(
                                    rupees(widget.product.purchasePrice),
                                  ),
                              ].join(' · '),
                              style: AppText.subheadline.copyWith(
                                color: AppColors.secondaryLabelOf(context),
                              ),
                            ),
                          if (widget.line?.bill?.unclear.isNotEmpty ?? false)
                            Text(
                              context.l10n.npCheckBill(
                                purchaseFieldNames(
                                  widget.line!.bill!.unclear,
                                  context.l10n,
                                ),
                              ),
                              style: TextStyle(
                                color: AppColors.dangerOf(context),
                              ),
                            ),
                          const SizedBox(height: 16),
                          _SideBySide(
                            TextFormField(
                              controller: _quantity,
                              autofocus: true,
                              textInputAction: TextInputAction.next,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: context.l10n.npQuantity(
                                  _blankToNull(_packSize) == null
                                      ? widget.product.unit ?? 'pcs'
                                      : _blankToNull(_packName) ??
                                            context.l10n.npPacks,
                                ),
                                errorMaxLines: 3,
                              ),
                              validator: (value) =>
                                  _number(value, positive: true),
                            ),
                            TextFormField(
                              controller: _cost,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: context.l10n.npCostPer(
                                  _blankToNull(_packSize) == null
                                      ? widget.product.unit ?? 'pc'
                                      : _blankToNull(_packName) ??
                                            context.l10n.npPack,
                                ),
                                errorMaxLines: 3,
                              ),
                              validator: _number,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _gst,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: context.l10n.npGstField,
                            ),
                            validator: (value) {
                              final rate = double.tryParse(
                                (value ?? '').trim(),
                              );
                              return (value ?? '').trim().isEmpty ||
                                      (rate != null && isAllowedGstRate(rate))
                                  ? null
                                  : context.l10n.npGstRate;
                            },
                          ),
                          if (_blankToNull(_gst) != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.npCostIs,
                              style: AppText.subheadline.copyWith(
                                color: AppColors.secondaryLabelOf(context),
                              ),
                            ),
                            Wrap(
                              spacing: AppSpacing.sm,
                              children: [
                                for (final withGst in [false, true])
                                  AppFilterChip(
                                    label: withGst
                                        ? context.l10n.npWithGst
                                        : context.l10n.npBeforeGst,
                                    selected: _withGst == withGst,
                                    onTap: () =>
                                        setState(() => _withGst = withGst),
                                  ),
                              ],
                            ),
                          ],
                          ExpansionTile(
                            title: Text(context.l10n.npBoxTitle),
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
                                      _packName.text =
                                          widget.lastPack!.name ?? '';
                                      _packSize.text = widget.lastPack!.size;
                                    }),
                                    child: Text(
                                      context.l10n.npLastPack(
                                        widget.lastPack!.name ??
                                            context.l10n.npPacks,
                                        widget.lastPack!.size,
                                      ),
                                    ),
                                  ),
                                ),
                              TextFormField(
                                controller: _packSize,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: context.l10n.npPerPack(
                                    widget.product.unit ?? 'pcs',
                                  ),
                                  helperText: context.l10n.npPerPackHelp(
                                    widget.product.unit ?? 'pcs',
                                  ),
                                  helperMaxLines: 3,
                                ),
                                validator: (value) =>
                                    (value ?? '').trim().isEmpty
                                    ? null
                                    : _number(value, positive: true),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _packName,
                                maxLength: 30,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: context.l10n.npPackName,
                                  counterText: '',
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _free,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: context.l10n.npFree,
                                  helperText: context.l10n.npFreeHelp,
                                  helperMaxLines: 3,
                                ),
                                validator: (value) => _optionalAmount(
                                  context.l10n,
                                  value,
                                  places: 4,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: _AmountOrPercent(
                                  percent: _discountPercent,
                                  onChanged: (value) => setState(() {
                                    _discountPercent = value;
                                    _discount.clear();
                                  }),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              TextFormField(
                                controller: _discount,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: context.l10n.npLineDiscount(
                                    _discountPercent ? '%' : '₹',
                                  ),
                                ),
                                validator: (value) => _discountPercent
                                    ? _optionalPercent(context.l10n, value)
                                    : _optionalAmount(context.l10n, value),
                              ),
                            ],
                          ),
                          if (_summary(_amounts) case final summary?)
                            AppCard(
                              margin: const EdgeInsets.symmetric(
                                vertical: AppSpacing.sm,
                              ),
                              padding: const EdgeInsets.all(AppSpacing.md),
                              color: AppColors.brandGoldSoftOf(context),
                              borderColor: AppColors.brandGoldBorderOf(context),
                              child: Text(
                                summary,
                                style: AppText.callout.copyWith(
                                  color: AppColors.labelOf(context),
                                ),
                              ),
                            ),
                          if (!_isNew)
                            ExpansionTile(
                              title: Text(context.l10n.npNewPriceTitle),
                              // Room for the first field's floating label.
                              childrenPadding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                              ),
                              maintainState: true,
                              children: [
                                TextFormField(
                                  controller: _newPrice,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: context.l10n.npNewPrice,
                                    helperText: context.l10n.npNowKeeps(
                                      rupees(widget.product.sellingPrice),
                                    ),
                                    helperMaxLines: 3,
                                  ),
                                  validator: (value) =>
                                      _optionalAmount(context.l10n, value),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _newMrp,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: context.l10n.npNewMrp,
                                    helperText:
                                        widget.product.printedMrp == null
                                        ? context.l10n.npNoMrp
                                        : context.l10n.npNowKeeps(
                                            rupees(widget.product.printedMrp!),
                                          ),
                                    helperMaxLines: 3,
                                  ),
                                  validator: (value) =>
                                      _optionalAmount(context.l10n, value),
                                ),
                              ],
                            ),
                          ExpansionTile(
                            title: Text(context.l10n.npBatchTitle),
                            // Room for the first field's floating label.
                            childrenPadding: const EdgeInsets.only(
                              top: AppSpacing.sm,
                            ),
                            children: [
                              TextFormField(
                                controller: _batch,
                                maxLength: 100,
                                decoration: InputDecoration(
                                  labelText: context.l10n.npBatchNo,
                                  counterText: '',
                                ),
                              ),
                              const SizedBox(height: 12),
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
                                          ? context.l10n.npChooseExpiry
                                          : context.l10n.purExpires(
                                              purchaseDay(context, _expiry!),
                                            ),
                                    ),
                                  ),
                                  if (_expiry != null)
                                    TextButton(
                                      onPressed: () =>
                                          setState(() => _expiry = null),
                                      child: Text(context.l10n.npClearExpiry),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _save,
                  child: Text(
                    widget.line == null
                        ? context.l10n.npAddToPurchase
                        : context.l10n.npUpdateLine,
                  ),
                ),
                if (widget.onAddAnother case final another?)
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      another();
                    },
                    child: Text(context.l10n.npAddAgain),
                  ),
              ],
            ),
          ),
        );
}

/// Two fields in a row, or one under the other at large text sizes.
class _SideBySide extends StatelessWidget {
  final Widget first;
  final Widget second;
  const _SideBySide(this.first, this.second);

  @override
  Widget build(BuildContext context) => AppText.isLarge(context)
      ? Column(
          children: [
            first,
            const SizedBox(height: AppSpacing.md),
            second,
          ],
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: second),
          ],
        );
}
