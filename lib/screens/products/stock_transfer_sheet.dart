part of '../products_screen.dart';

/// Opens the sheet that moves [product]'s stock between godowns.
/// Returns true once the transfer is saved.
Future<bool> showStockTransferSheet(
  BuildContext context,
  Product product,
  List<GodownStock> stock,
) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _StockTransferSheet(product: product, stock: stock),
  );
  return saved == true;
}

/// Move stock from one godown to another: from, to, quantity, date, note.
/// The item's total stock does not change.
class _StockTransferSheet extends StatefulWidget {
  final Product product;
  final List<GodownStock> stock;

  const _StockTransferSheet({required this.product, required this.stock});

  @override
  State<_StockTransferSheet> createState() => _StockTransferSheetState();
}

class _StockTransferSheetState extends State<_StockTransferSheet> {
  final _qtyController = TextEditingController();
  final _noteController = TextEditingController();
  late String _fromUuid = _initialFrom.godown.uuid;
  late String _toUuid = widget.stock
      .firstWhere((entry) => entry.godown.uuid != _fromUuid)
      .godown
      .uuid;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  bool _saving = false;
  String? _error;

  /// The godown holding the most stock is the likeliest source.
  GodownStock get _initialFrom => widget.stock.reduce(
    (best, entry) => entry.quantity > best.quantity ? entry : best,
  );

  @override
  void dispose() {
    _qtyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final quantity = double.tryParse(_qtyController.text.trim());
    if (quantity == null || quantity <= 0) {
      setState(() => _error = 'Enter a quantity');
      return;
    }
    if (_fromUuid == _toUuid) {
      setState(() => _error = 'Pick two different godowns');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await DatabaseHelper.instance.transferStock(
        widget.product.id!,
        fromGodownUuid: _fromUuid,
        toGodownUuid: _toUuid,
        quantity: quantity,
        date: dateAtCurrentTime(_date),
        note: _noteController.text,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save: ${friendlyError(error)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.product.unit?.trim() ?? '';
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Transfer stock', style: AppText.title),
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.product.name,
            style: AppText.caption.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _GodownDropdown(
            key: const ValueKey('stock-transfer-from'),
            label: 'From',
            stock: widget.stock,
            unit: unit,
            initialValue: _fromUuid,
            onChanged: (uuid) => setState(() => _fromUuid = uuid),
          ),
          const SizedBox(height: AppSpacing.md),
          _GodownDropdown(
            key: const ValueKey('stock-transfer-to'),
            label: 'To',
            stock: widget.stock,
            unit: unit,
            initialValue: _toUuid,
            onChanged: (uuid) => setState(() => _toUuid = uuid),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('stock-transfer-qty'),
                  controller: _qtyController,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,3}'),
                    ),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Quantity',
                    suffixText: unit,
                    errorText: _error,
                  ),
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _DatePickerField(
                  label: 'Date',
                  date: _date,
                  onTap: _pickDate,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _noteController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            key: const ValueKey('stock-transfer-save'),
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text(_saving ? 'Saving…' : 'Transfer'),
          ),
        ],
      ),
    );
  }
}
