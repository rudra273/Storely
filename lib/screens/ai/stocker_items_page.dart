import 'package:flutter/material.dart';

import '../../db/database_helper.dart';
import '../../models/product.dart';
import '../../models/product_purchase.dart';
import '../../services/ai/ai_messages.dart';
import '../../services/ai/item_match.dart';
import '../../services/ai/stocker.dart';
import '../../services/import_memory.dart';
import '../../theme/app_theme.dart';
import '../../utils/csv_importer.dart';
import '../../utils/money.dart';
import '../../utils/units.dart';
import '../purchases/bill_photo_review.dart' show PhotoItemSheet;

const _labels = {
  'name': 'Item name',
  'selling_price': 'Selling price',
  'purchase_price': 'Purchase price',
  'mrp': 'MRP',
  'quantity': 'Stock on the list',
  'unit': 'Unit',
  'gst_percent': 'GST %',
  'hsn_code': 'HSN/SAC code',
  'barcode': 'Barcode',
  'product_code': 'Item code',
};
const _prices = ['selling_price', 'purchase_price', 'mrp'];
const _numbers = {..._prices, 'quantity', 'gst_percent', 'hsn_code'};

/// What an item the shop already has can take from a list. Its name, unit and
/// codes stay as they are.
const _forExisting = [..._prices, 'quantity', 'gst_percent', 'hsn_code'];

class _Row {
  final PhotoFields read;

  /// The values as the owner leaves them. Empty: the list does not give it.
  final Map<String, String> text;

  /// Read with doubt, and not looked at yet.
  final Set<String> check;
  Product? item;
  List<Product> options = const [];
  bool isNew = false;
  bool skipped = false;
  bool open = false;

  /// The owner says the numbers are for the item's own unit.
  bool unitChecked = false;
  _Row(this.read)
    : text = {for (final f in listItemFields) f: read[f] ?? ''},
      check = {...read.unclear};

  String value(String field) => text[field]!.trim();
  double? number(String field) =>
      double.tryParse(value(field).isEmpty ? '' : value(field));

  List<String> get fields => item == null ? listItemFields : _forExisting;

  bool get unitDiffers {
    if (item == null || unitChecked) return false;
    if (check.contains('unit')) return true;
    if (value('unit').isEmpty) return false;
    return !sameUnitName(value('unit'), item!.unit);
  }
}

/// Items read from photos of a list. Nothing is saved before the owner has
/// looked at every doubtful value. Pops with what was saved.
class StockerItemsPage extends StatefulWidget {
  final ItemListReading reading;
  final List<Product> catalog;
  final String shopId;

  /// See [photosKey].
  final String photos;
  const StockerItemsPage({
    super.key,
    required this.reading,
    required this.catalog,
    required this.shopId,
    required this.photos,
  });

  @override
  State<StockerItemsPage> createState() => _StockerItemsPageState();
}

class _StockerItemsPageState extends State<StockerItemsPage> {
  final _scroll = ScrollController();
  late final List<_Row> _rows;
  late final List<Product> _catalog = [
    for (final p in widget.catalog)
      if (p.id != null) p,
  ];
  late final _matcher = ItemMatcher(_catalog);
  late final _taken = {
    for (final p in _catalog) ...[
      'name:${p.name.trim().toLowerCase()}',
      if (p.barcode != null) 'barcode:${p.barcode!.trim().toLowerCase()}',
      if (p.productCode != null)
        'product_code:${p.productCode!.trim().toLowerCase()}',
    ],
  };

  /// The list has one price and does not say which.
  late final bool _askPrice;
  String? _priceIs;
  bool _addStock = false;
  bool _saving = false;

  /// The rows shown when the owner asks for those still to answer.
  Set<_Row>? _only;

  bool get _priceOpen => _askPrice && _priceIs == null;

  @override
  void initState() {
    super.initState();
    _rows = [for (final item in widget.reading.items) _Row(item)];
    _askPrice =
        !widget.reading.priceLabelled &&
        _rows.any(
          (r) =>
              r.read['selling_price'] != null ||
              r.read.unclear.contains('selling_price'),
        );
    for (final row in _rows) {
      final found = matchListItem(
        row.read,
        catalog: _catalog,
        matcher: _matcher,
      );
      row.options = found.options;
      if (found.sure != null) {
        row.item = found.sure;
      } else if (found.options.isEmpty) {
        row.isNew = true;
      }
    }
    final problems = _problems();
    for (final row in _rows) {
      row.open = problems[row] != null && (row.isNew || row.item != null);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _use(_Row row, Product? item) => setState(() {
    row
      ..item = item
      ..isNew = item == null
      ..skipped = false
      ..unitChecked = false
      ..open = item == null || row.check.any(_forExisting.contains);
  });

  /// Puts the list's only price in [field]. What the owner typed is kept.
  void _setPrice(String field) => setState(() {
    final from = _priceIs ?? 'selling_price';
    _priceIs = field;
    if (from == field) return;
    for (final row in _rows) {
      final text = row.text[from]!;
      row.text[from] = row.text[field]!;
      row.text[field] = text;
      final was = row.check.remove(from), now = row.check.remove(field);
      if (was) row.check.add(field);
      if (now) row.check.add(from);
    }
  });

  static final _plain = RegExp(r'^\d{1,10}(\.\d{1,4})?$');

  String? _wrong(_Row row, String field) {
    final text = row.value(field);
    if (row.check.contains(field)) return 'Not clear on the list. Check it.';
    if (text.isEmpty) return null;
    if (_prices.contains(field)) {
      return _plain.hasMatch(text) && double.parse(text) > 0
          ? null
          : 'Enter an amount above 0, or leave it empty.';
    }
    return switch (field) {
      'quantity' when !_plain.hasMatch(text) =>
        'Enter a number, or leave it empty.',
      'gst_percent'
          when !_plain.hasMatch(text) ||
              !CsvImporter.gstRates.contains(double.parse(text)) =>
        'Enter a GST rate, such as 5 or 18.',
      'hsn_code' when !stockerHsn.hasMatch(text) => 'Use 4 to 8 digits.',
      _ => null,
    };
  }

  /// What the owner still has to say about each row.
  Map<_Row, String> _problems() {
    final problems = <_Row, String>{};
    final seen = <String>{};
    for (final row in _rows) {
      if (row.skipped) continue;
      if (row.item == null && !row.isNew) {
        problems[row] = 'Which item is this?';
        continue;
      }
      final keys = {
        if (row.item case final item?)
          'item:${item.uuid}'
        else
          for (final field in ['name', 'barcode', 'product_code'])
            if (row.value(field).isNotEmpty)
              '$field:${row.value(field).toLowerCase()}',
      };
      final problem = row.fields.any((f) => _wrong(row, f) != null)
          ? 'Check ${[for (final f in row.fields)
              if (_wrong(row, f) != null) _label(f)].join(', ')}.'
          : row.unitDiffers
          ? 'The list says “${row.value('unit').isEmpty ? '?' : row.value('unit')}”. You count this item in ${row.item!.unit ?? 'pcs'}. Change the numbers if needed.'
          : row.isNew && row.value('name').isEmpty
          ? 'Enter the item name.'
          : row.isNew && keys.any(_taken.contains)
          ? 'You already have an item with this name or code. Tap Change to choose it.'
          : keys.any(seen.contains)
          ? 'This item is on the list twice. Leave one out.'
          : row.isNew && !_priceOpen && row.value('selling_price').isEmpty
          ? 'Enter the selling price.'
          : null;
      seen.addAll(keys);
      if (problem != null) problems[row] = problem;
    }
    return problems;
  }

  String _label(String field) => field == 'selling_price' && _priceOpen
      ? 'Price on the list'
      : _labels[field]!;

  double _added(_Row row) => _addStock && (row.item?.trackStock ?? true)
      ? row.number('quantity') ?? 0
      : 0;

  /// The cost after saving, worked out as the database does.
  double _cost(_Row row, Product item) => importedCost(
    onHand: item.quantity.toDouble(),
    currentCost: item.purchasePrice,
    added: _added(row),
    addedCost: row.number('purchase_price') ?? 0,
  );

  /// What saving does to an item the shop already has.
  List<String> _changes(_Row row, Product item) {
    String money(double? v) => v == null || v == 0 ? 'none' : rupees(v);
    final selling = _priceOpen ? null : row.number('selling_price');
    final cost = _cost(row, item), mrp = row.number('mrp');
    final gst = row.number('gst_percent'), hsn = row.value('hsn_code');
    bool moved(double? now, double? before) =>
        now != null && (now - (before ?? 0)).abs() > .00005;
    final unit = item.unit ?? 'pcs';
    return [
      if (moved(selling, item.sellingPrice))
        'Selling price ${money(item.sellingPrice)} → ${money(selling)}',
      if (moved(cost, item.purchasePrice))
        'Purchase price ${money(item.purchasePrice)} → ${money(cost)}',
      if (moved(mrp, item.printedMrp))
        'MRP ${money(item.printedMrp)} → ${money(mrp)}',
      if (gst != null && gst != item.gstPercent)
        'GST ${item.gstPercent == null ? 'none' : '${aiQuantity(item.gstPercent!)}%'} → ${aiQuantity(gst)}%',
      if (hsn.isNotEmpty && hsn != item.hsnCode)
        'HSN ${item.hsnCode ?? 'none'} → $hsn',
      if (_added(row) > 0)
        'Stock ${aiQuantity(item.quantity)} → ${aiQuantity(item.quantity + _added(row))} $unit',
    ];
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_priceOpen) {
      setState(() => _only = null);
      _scroll.jumpTo(0);
      return;
    }
    final waiting = _problems().keys.toSet();
    if (waiting.isNotEmpty) {
      setState(() {
        _only = waiting;
        for (final row in waiting) {
          row.open = row.isNew || row.item != null;
        }
      });
      _scroll.jumpTo(0);
      return;
    }
    // An item that stays the same is not written again.
    final rows = [
      for (final row in _rows)
        if (!row.skipped &&
            (row.item == null || _changes(row, row.item!).isNotEmpty))
          row,
    ];
    if (rows.isEmpty) {
      _say('Nothing on this list changes your items.');
      return;
    }
    setState(() => _saving = true);
    try {
      final db = DatabaseHelper.instance;
      final memory = ImportMemory(widget.shopId);
      final key = widget.reading.key;
      if (await memory.wasSaved([key, widget.photos]) ||
          await db.hasItemImport(key)) {
        if (!mounted) return;
        if (!await _saveAgain()) {
          if (mounted) setState(() => _saving = false);
          return;
        }
      }
      final result = await db.mergeProducts(
        [
          for (final row in rows)
            Product(
              name: row.item?.name ?? row.value('name'),
              sellingPrice: row.number('selling_price') ?? 0,
              purchasePrice: row.number('purchase_price') ?? 0,
              printedMrp: row.number('mrp'),
              quantity: _added(row),
              gstPercent: row.number('gst_percent'),
              hsnCode: _some(row, 'hsn_code'),
              unit: row.isNew ? _some(row, 'unit') : null,
              barcode: row.isNew ? _some(row, 'barcode') : null,
              productCode: row.isNew ? _some(row, 'product_code') : null,
            ),
        ],
        fileKey: key,
        targets: {
          for (final (i, row) in rows.indexed)
            if (row.item != null) i: row.item!.uuid,
        },
      );
      await memory.keepSaved([key, widget.photos]);
      if (mounted) Navigator.pop(context, result);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _say(friendlyError(error));
    }
  }

  static String? _some(_Row row, String field) =>
      row.value(field).isEmpty ? null : row.value(field);

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<bool> _ask(String title, String text, String no, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(no),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;

  Future<bool> _saveAgain() => _ask(
    'This list was saved before',
    _addStock
        ? 'Saving it again adds its stock a second time.'
        : 'Saving it again sets its prices again. No stock is added.',
    'Do not save',
    'Save again',
  );

  Future<void> _leave() async {
    if (_saving) return;
    final leave = await _ask(
      'Leave this list?',
      'Nothing was added. To use this list later, its photo has to be read again.',
      'Stay',
      'Leave',
    );
    if (leave && mounted) Navigator.pop(context);
  }

  Future<void> _change(_Row row) async {
    final picked = await showModalBottomSheet<({Product? item})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PhotoItemSheet(
        printed: row.value('name'),
        options: row.options.isEmpty ? _catalog : row.options,
        matcher: _matcher,
      ),
    );
    if (picked != null && mounted) _use(row, picked.item);
  }

  @override
  Widget build(BuildContext context) {
    final problems = _problems();
    final count = _rows.where((r) => !r.skipped).length;
    final shown = _only == null
        ? _rows
        : [
            for (final row in _rows)
              if (_only!.contains(row)) row,
          ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _leave();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Check the items')),
        body: AbsorbPointer(
          absorbing: _saving,
          child: ListView.separated(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: shown.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (_, i) =>
                i == 0 ? _head() : _card(shown[i - 1], problems[shown[i - 1]]),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: FilledButton(
              key: const ValueKey('list-save'),
              onPressed: count == 0 || _saving ? null : _save,
              child: Text(
                _saving
                    ? 'Saving…'
                    : _priceOpen
                    ? 'Say which price this is'
                    : problems.isNotEmpty
                    ? '${problems.length} still to check'
                    : 'Save $count ${count == 1 ? 'item' : 'items'}',
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle get _muted =>
      AppText.subheadline.copyWith(color: AppColors.secondaryLabelOf(context));

  Widget _head() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Storely Stocker can read a list wrongly. Check every name and price. Nothing changes until you save.',
        style: _muted,
      ),
      if (_askPrice) ...[
        const SizedBox(height: AppSpacing.lg),
        const Text(
          'The list has one price. What is it?',
          style: AppText.title3,
        ),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final field in _prices)
              AppFilterChip(
                key: ValueKey('list-price-$field'),
                label: _labels[field]!,
                selected: _priceIs == field,
                onTap: () => _setPrice(field),
              ),
          ],
        ),
      ],
      if (_rows.any((r) => !r.skipped && (r.number('quantity') ?? 0) > 0))
        SwitchListTile(
          key: const ValueKey('list-add-stock'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Add these quantities to stock'),
          subtitle: Text(
            _addStock
                ? 'Added on top of the stock you have now.'
                : 'Off: stock stays as it is.',
          ),
          value: _addStock,
          onChanged: (on) => setState(() => _addStock = on),
        ),
      if (_only != null)
        TextButton(
          onPressed: () => setState(() => _only = null),
          child: Text('Show all ${_rows.length} rows'),
        ),
    ],
  );

  Widget _card(_Row row, String? problem) {
    final item = row.item;
    final label = AppText.headline.copyWith(color: AppColors.labelOf(context));
    final changes = item == null ? const <String>[] : _changes(row, item);
    final settled = item != null || row.isNew;
    return AppCard(
      key: ValueKey('list-item-${_rows.indexOf(row)}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.value('name').isEmpty ? 'Name not readable' : row.value('name'),
            style: label,
          ),
          Text(
            [
              for (final field in listItemFields.skip(1))
                if (row.value(field).isNotEmpty)
                  '${_label(field)} ${_prices.contains(field) ? '₹' : ''}${row.value(field)}',
            ].join(' · '),
            style: _muted,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (row.skipped)
            Text('Left out', style: _muted)
          else if (item != null) ...[
            Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 18,
                  color: AppColors.successOf(context),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text('Your item: ${item.name}', style: label)),
              ],
            ),
            for (final change in changes.isEmpty ? ['No change'] : changes)
              Text(
                change,
                style: AppText.body.copyWith(color: AppColors.labelOf(context)),
              ),
            // Stock already paid for does not get a new cost from a list.
            if ((row.number('purchase_price') ?? 0) > 0 &&
                (_cost(row, item) - item.purchasePrice).abs() < .00005 &&
                (row.number('purchase_price')! - item.purchasePrice).abs() >
                    .00005)
              Text(
                'Your purchase price stays ${rupees(item.purchasePrice)}. It changes only when stock is added.',
                style: _muted,
              ),
          ] else if (row.isNew)
            Text('New item for your shop', style: label)
          else
            for (final option in row.options.take(3))
              CompactListRow(
                title: option.name,
                subtitle:
                    '${rupees(option.sellingPrice)} · In stock ${option.quantityLabel}',
                onTap: () => _use(row, option),
              ),
          if (row.open && settled && !row.skipped)
            for (final field in row.fields) _field(row, field),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                problem,
                style: AppText.footnote.copyWith(
                  color: AppColors.dangerOf(context),
                ),
              ),
            ),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              if (!row.skipped) ...[
                if (settled && row.unitDiffers)
                  TextButton(
                    onPressed: () => setState(() => row.unitChecked = true),
                    child: Text('Numbers are for ${item!.unit ?? 'pcs'}'),
                  ),
                if (settled)
                  TextButton(
                    onPressed: () => setState(() => row.open = !row.open),
                    child: Text(row.open ? 'Close' : 'Edit'),
                  ),
                TextButton(
                  onPressed: () => _change(row),
                  child: Text(settled ? 'Change' : 'Another item'),
                ),
                if (!settled)
                  TextButton(
                    onPressed: () => _use(row, null),
                    child: const Text('New item'),
                  ),
              ],
              TextButton(
                onPressed: () => setState(() => row.skipped = !row.skipped),
                child: Text(row.skipped ? 'Put back' : 'Leave out'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(_Row row, String field) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.md),
    child: TextFormField(
      // A price that moves to another field shows its new value.
      key: ValueKey('list-${_rows.indexOf(row)}-$field-$_priceIs'),
      initialValue: row.text[field],
      keyboardType: _numbers.contains(field)
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      onChanged: (text) => setState(() {
        row.text[field] = text;
        row.check.remove(field);
      }),
      decoration: InputDecoration(
        labelText: _prices.contains(field)
            ? '${_label(field)} (₹)'
            : _label(field),
        errorText: _wrong(row, field),
        errorMaxLines: 3,
        suffixIcon: row.check.contains(field)
            ? IconButton(
                tooltip: 'This is right',
                onPressed: () => setState(() => row.check.remove(field)),
                icon: const Icon(Icons.check_rounded),
              )
            : null,
      ),
    ),
  );
}
