part of '../products_screen.dart';

/// Whether an adjustment adds stock to or removes stock from the shop.
enum StockAdjustDirection { add, reduce }

/// Opens the Adjust Stock sheet for [product], starting on [direction].
/// Returns true once an adjustment is saved.
Future<bool> showStockAdjustSheet(
  BuildContext context,
  Product product, {
  StockAdjustDirection direction = StockAdjustDirection.add,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _StockAdjustSheet(product: product, direction: direction),
  );
  return saved == true;
}

/// Add or reduce stock by a quantity, with a reason. This is the only way
/// to change an existing item's stock outside purchases and sales, so every
/// change lands in the stock history with why it happened.
class _StockAdjustSheet extends StatefulWidget {
  final Product product;
  final StockAdjustDirection direction;

  const _StockAdjustSheet({required this.product, required this.direction});

  @override
  State<_StockAdjustSheet> createState() => _StockAdjustSheetState();
}

class _StockAdjustSheetState extends State<_StockAdjustSheet> {
  final _qtyController = TextEditingController();
  final _noteController = TextEditingController();
  late StockAdjustDirection _direction = widget.direction;
  late String _reason = _reasons.first;
  bool _saving = false;
  String? _error;

  bool get _adding => _direction == StockAdjustDirection.add;

  List<String> get _reasons =>
      _adding ? StockAdjustmentReason.adding : StockAdjustmentReason.removing;

  /// Signed stock change, or null when the quantity is missing or zero.
  double? get _delta {
    final value = double.tryParse(_qtyController.text.trim());
    if (value == null || value <= 0) return null;
    return _adding ? value : -value;
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _setDirection(StockAdjustDirection direction) {
    setState(() {
      _direction = direction;
      if (!_reasons.contains(_reason)) _reason = _reasons.first;
      _error = null;
    });
  }

  Future<void> _save() async {
    final delta = _delta;
    if (delta == null) {
      setState(() => _error = 'Enter a quantity');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await DatabaseHelper.instance.adjustStock(
        widget.product.id!,
        delta: delta,
        reason: _reason,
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
    final product = widget.product;
    final delta = _delta;
    final unit = product.unit?.trim() ?? '';
    final muted = AppColors.inkMutedOf(context);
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
          const Text('Adjust stock', style: AppText.title),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${product.name} · now ${product.quantityLabel}',
            style: AppText.caption.copyWith(color: muted),
          ),
          const SizedBox(height: AppSpacing.lg),
          SegmentedButton<StockAdjustDirection>(
            key: const ValueKey('stock-adjust-direction'),
            segments: const [
              ButtonSegment(
                value: StockAdjustDirection.add,
                icon: Icon(Icons.add_rounded),
                label: Text('Add'),
              ),
              ButtonSegment(
                value: StockAdjustDirection.reduce,
                icon: Icon(Icons.remove_rounded),
                label: Text('Reduce'),
              ),
            ],
            selected: {_direction},
            showSelectedIcon: false,
            onSelectionChanged: (value) => _setDirection(value.single),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            key: const ValueKey('stock-adjust-qty'),
            controller: _qtyController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}')),
            ],
            decoration: InputDecoration(
              labelText: _adding ? 'Quantity to add' : 'Quantity to reduce',
              suffixText: unit,
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          if (delta != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'New stock: ${_formatQuantityInput(product.quantity + delta)} $unit',
              key: const ValueKey('stock-adjust-preview'),
              style: AppText.caption.copyWith(
                color: product.quantity + delta < 0 ? AppColors.error : muted,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text('Reason', style: AppText.label.copyWith(color: muted)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final reason in _reasons)
                ChoiceChip(
                  key: ValueKey('stock-reason-$reason'),
                  label: Text(StockAdjustmentReason.label(reason)),
                  selected: _reason == reason,
                  onSelected: (_) => setState(() => _reason = reason),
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
            key: const ValueKey('stock-adjust-save'),
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
    );
  }
}
