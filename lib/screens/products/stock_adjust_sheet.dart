part of '../products_screen.dart';

/// Whether an adjustment adds stock to or removes stock from a godown.
enum StockAdjustDirection { add, reduce }

/// Opens the Add / Reduce stock sheet for [product], starting on
/// [direction]. Returns true once the change is saved.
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

/// Add or reduce an item's stock: quantity, date, godown and an optional
/// note. This is the only way to change an existing item's stock outside
/// purchases and sales, so every change lands in its stock history.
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
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  List<GodownStock> _stock = const [];
  String? _godownUuid;
  bool _saving = false;
  String? _error;

  bool get _adding => _direction == StockAdjustDirection.add;

  GodownStock? get _selected {
    for (final entry in _stock) {
      if (entry.godown.uuid == _godownUuid) return entry;
    }
    return null;
  }

  /// Signed stock change, or null when the quantity is missing or zero.
  double? get _delta {
    final value = double.tryParse(_qtyController.text.trim());
    if (value == null || value <= 0) return null;
    return _adding ? value : -value;
  }

  @override
  void initState() {
    super.initState();
    _loadGodowns();
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadGodowns() async {
    try {
      final stock = await DatabaseHelper.instance.getGodownStock(
        widget.product.id!,
      );
      if (!mounted) return;
      setState(() {
        _stock = stock;
        _godownUuid = stock.first.godown.uuid;
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = 'Could not load godowns: ${friendlyError(error)}',
      );
    }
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
        godownUuid: _godownUuid,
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
    final product = widget.product;
    final delta = _delta;
    final unit = product.unit?.trim() ?? '';
    final muted = AppColors.secondaryLabelOf(context);
    final selected = _selected;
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
          Text(_adding ? 'Add stock' : 'Reduce stock', style: AppText.title),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${product.name} · total ${product.quantityLabel}',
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
            onSelectionChanged: (value) =>
                setState(() => _direction = value.single),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('stock-adjust-qty'),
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
                  key: const ValueKey('stock-adjust-date'),
                  label: 'Date',
                  date: _date,
                  onTap: _pickDate,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_stock.isNotEmpty)
            _GodownDropdown(
              key: const ValueKey('stock-adjust-godown'),
              stock: _stock,
              unit: unit,
              initialValue: _godownUuid,
              onChanged: (uuid) => setState(() => _godownUuid = uuid),
            ),
          if (delta != null && selected != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${selected.godown.name} becomes '
              '${_formatQuantityInput(selected.quantity + delta)} $unit',
              key: const ValueKey('stock-adjust-preview'),
              style: AppText.caption.copyWith(
                color: selected.quantity + delta < -stockQuantityEpsilon
                    ? AppColors.dangerOf(context)
                    : muted,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          TextField(
            key: const ValueKey('stock-adjust-note'),
            controller: _noteController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            key: const ValueKey('stock-adjust-save'),
            onPressed: _saving || _stock.isEmpty ? null : _save,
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

/// Picks a godown, showing the item's stock in each.
class _GodownDropdown extends StatelessWidget {
  final List<GodownStock> stock;
  final String unit;
  final String? initialValue;
  final ValueChanged<String> onChanged;
  final String label;

  const _GodownDropdown({
    super.key,
    required this.stock,
    required this.unit,
    required this.initialValue,
    required this.onChanged,
    this.label = 'Godown',
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: initialValue,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final entry in stock)
          DropdownMenuItem(
            value: entry.godown.uuid,
            child: Text(
              '${entry.godown.name} · '
              '${_formatQuantityInput(entry.quantity)} $unit',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (uuid) {
        if (uuid != null) onChanged(uuid);
      },
    );
  }
}

/// Read-only date field that opens a picker.
class _DatePickerField extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  const _DatePickerField({
    super.key,
    required this.label,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdRadius,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(
            Icons.calendar_month_outlined,
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
        child: Text(
          MaterialLocalizations.of(context).formatMediumDate(date),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body.copyWith(color: AppColors.labelOf(context)),
        ),
      ),
    );
  }
}

/// [day] at the current time of day (today: now), so same-day stock entries
/// keep the order they were made in.
DateTime dateAtCurrentTime(DateTime day) {
  final now = DateTime.now();
  if (DateUtils.isSameDay(day, now)) return now;
  return DateTime(
    day.year,
    day.month,
    day.day,
    now.hour,
    now.minute,
    now.second,
  );
}
