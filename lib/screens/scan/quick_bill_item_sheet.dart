part of '../scan_screen.dart';

class _QuickBillItemInput {
  final String name;
  final double price;
  final String? unit;
  final String? hsn;
  final String? barcode;
  final double gstRate;
  final double cost;
  final double stock;
  final bool saveToCatalog;

  const _QuickBillItemInput({
    required this.name,
    required this.price,
    required this.unit,
    required this.hsn,
    required this.barcode,
    required this.gstRate,
    required this.cost,
    required this.stock,
    required this.saveToCatalog,
  });
}

class _QuickBillItemSheet extends StatefulWidget {
  final String query;
  final String? barcode;

  /// The item as it was said, and its unit, when voice did not find it.
  final String? spoken, unit;
  final bool amountOnly;
  final bool gstRegistered;
  final double defaultGst;
  final Future<BillItem?> Function(_QuickBillItemInput) onSave;

  const _QuickBillItemSheet({
    required this.query,
    required this.barcode,
    this.spoken,
    this.unit,
    required this.amountOnly,
    required this.gstRegistered,
    required this.defaultGst,
    required this.onSave,
  });

  @override
  State<_QuickBillItemSheet> createState() => _QuickBillItemSheetState();
}

class _QuickBillItemSheetState extends State<_QuickBillItemSheet> {
  late final _name = TextEditingController(text: widget.query);
  final _price = TextEditingController();
  late final _unit = TextEditingController(text: widget.unit ?? 'pcs');
  final _hsn = TextEditingController();
  late final _barcode = TextEditingController(text: widget.barcode);
  final _cost = TextEditingController();
  final _stock = TextEditingController();
  late double _gstRate = widget.gstRegistered ? widget.defaultGst : 0;
  late bool _saveToCatalog = !widget.amountOnly;
  bool _more = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _price,
      _unit,
      _hsn,
      _barcode,
      _cost,
      _stock,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _money(String text) {
    final value = double.tryParse(text.trim());
    return value != null && value.isFinite && value >= 0 && value <= 999999999
        ? value
        : null;
  }

  Future<void> _submit() async {
    if (_saving) return;
    final l10n = context.l10n;
    final name = _name.text.trim().isEmpty && widget.amountOnly
        ? l10n.billSaleDescription
        : _name.text.trim();
    final price = _money(_price.text);
    final cost = widget.amountOnly || _cost.text.trim().isEmpty
        ? 0.0
        : _money(_cost.text);
    final stock =
        !_saveToCatalog ||
            _stock.text.trim().isEmpty ||
            double.tryParse(_stock.text) == 0
        ? 0.0
        : saleQuantityValue(_stock.text);
    if (name.isEmpty || price == null || price <= 0) {
      setState(() => _error = l10n.billItemInvalid);
      return;
    }
    if (cost == null || stock == null) {
      setState(() => _error = l10n.billItemOptionalInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final item = await widget.onSave(
        _QuickBillItemInput(
          name: name,
          price: double.parse(price.toStringAsFixed(2)),
          unit: widget.amountOnly || _unit.text.trim().isEmpty
              ? null
              : _unit.text.trim(),
          hsn: widget.amountOnly || _hsn.text.trim().isEmpty
              ? null
              : _hsn.text.trim(),
          barcode: _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
          gstRate: _gstRate,
          cost: cost,
          stock: stock,
          saveToCatalog: _saveToCatalog,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, item);
    } catch (error, stack) {
      AppLog.error('Add billing item', error, stack);
      if (!mounted) return;
      setState(() {
        _error = error is ArgumentError
            ? error.message.toString()
            : l10n.billItemCreationError;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rates = {...billEntryGstRates, _gstRate}.toList()..sort();
    return PopScope(
      canPop: !_saving,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.amountOnly ? l10n.enterBillAmount : l10n.addItems,
                style: AppText.title,
              ),
              if (widget.spoken case final spoken?)
                Text(
                  spoken,
                  style: AppText.body.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              if (!widget.amountOnly) _nameField(l10n.billItemName),
              if (!widget.amountOnly) const SizedBox(height: AppSpacing.sm),
              TextField(
                key: const ValueKey('checkout-quick-item-price'),
                controller: _price,
                enabled: !_saving,
                autofocus: widget.amountOnly,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [_BillDecimalInput(2)],
                decoration: InputDecoration(
                  labelText: widget.amountOnly
                      ? l10n.billAmount
                      : l10n.billUnitPrice,
                  prefixText: '₹ ',
                ),
                onSubmitted: widget.amountOnly ? (_) => _submit() : null,
              ),
              if (widget.amountOnly) ...[
                const SizedBox(height: AppSpacing.sm),
                _nameField(l10n.saleDescriptionOptional),
              ] else ...[
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _unit,
                  enabled: !_saving,
                  maxLength: 30,
                  decoration: InputDecoration(
                    labelText: l10n.billUnit,
                    counterText: '',
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<double>(
                key: const ValueKey('checkout-quick-item-gst'),
                initialValue: _gstRate,
                items: [
                  for (final rate in rates)
                    DropdownMenuItem(
                      value: rate,
                      child: Text('${_plainAmount(rate)}%'),
                    ),
                ],
                onChanged: _saving || !widget.gstRegistered
                    ? null
                    : (value) => setState(() => _gstRate = value ?? 0),
                decoration: InputDecoration(labelText: l10n.billGstRate),
              ),
              if (widget.barcode != null && _saveToCatalog) ...[
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const ValueKey('checkout-quick-item-barcode'),
                  controller: _barcode,
                  enabled: !_saving,
                  maxLength: 128,
                  decoration: InputDecoration(
                    labelText: l10n.billItemBarcode,
                    counterText: '',
                  ),
                ),
              ],
              if (!widget.amountOnly) ...[
                SwitchListTile(
                  key: const ValueKey('checkout-quick-item-save-catalog'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.saveToMyItems),
                  value: _saveToCatalog,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _saveToCatalog = value),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _more = !_more),
                    icon: Icon(_more ? Icons.remove : Icons.add),
                    label: Text(l10n.billItemMore),
                  ),
                ),
                if (_more) ...[
                  TextField(
                    controller: _hsn,
                    enabled: !_saving,
                    maxLength: 8,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: l10n.billHsn),
                  ),
                  _optionalNumber(_cost, l10n.billItemCost, 2),
                  if (_saveToCatalog) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _optionalNumber(
                      _stock,
                      l10n.billOpeningStock,
                      3,
                      key: const ValueKey('checkout-quick-item-opening-stock'),
                    ),
                  ],
                ],
              ],
              if (_error case final error?) _CheckoutError(message: error),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('checkout-quick-item-cancel'),
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      key: ValueKey(
                        widget.amountOnly
                            ? 'checkout-amount-submit'
                            : 'checkout-quick-item-submit',
                      ),
                      onPressed: _saving ? null : _submit,
                      child: Text(l10n.addItems),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nameField(String label) => TextField(
    key: const ValueKey('checkout-quick-item-name'),
    controller: _name,
    enabled: !_saving,
    maxLength: 200,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(labelText: label, counterText: ''),
  );

  Widget _optionalNumber(
    TextEditingController controller,
    String label,
    int decimals, {
    Key? key,
  }) => TextField(
    key: key,
    controller: controller,
    enabled: !_saving,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [_BillDecimalInput(decimals)],
    decoration: InputDecoration(labelText: label),
  );
}

class _BillDecimalInput extends TextInputFormatter {
  final RegExp _pattern;

  _BillDecimalInput(int decimals)
    : _pattern = RegExp(r'^\d*\.?\d{0,' + decimals.toString() + r'}$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _pattern.hasMatch(newValue.text) ? newValue : oldValue;
}
