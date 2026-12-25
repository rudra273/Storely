import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../l10n/l10n.dart';
import '../../models/product.dart';
import '../../models/purchase_bill.dart';
import '../../models/purchase_document.dart';
import '../../services/ai/bill_photo.dart';
import '../../services/ai/item_match.dart';
import '../../services/ai/party_match.dart';
import '../../services/ai/stocker.dart';
import '../../theme/app_theme.dart';

/// What the owner agreed the photo says. A new supplier is made only here.
class ReviewedBillPhoto {
  final List<PhotoChoice> choices;
  final String? supplier;
  final bool newSupplier;

  /// False: the bill names a supplier the owner has not settled.
  final bool supplierSettled;
  const ReviewedBillPhoto({
    required this.choices,
    required this.supplier,
    required this.newSupplier,
    required this.supplierSettled,
  });
}

class _Row {
  final PhotoFields line;
  final name = TextEditingController();
  final price = TextEditingController();
  final unit = TextEditingController();
  final pack = TextEditingController();
  Product? item;
  List<Product> options = const [];
  bool isNew = false;
  bool skipped = false;

  /// Chosen by the owner, so a change of supplier leaves it alone.
  bool touched = false;
  bool askPack = false;
  _Row(this.line);

  void dispose() {
    for (final field in [name, price, unit, pack]) {
      field.dispose();
    }
  }
}

/// Which item of the shop each printed line is. Quantities, rates and totals
/// are checked by Storely afterwards and marked on the purchase.
class BillPhotoReviewPage extends StatefulWidget {
  final BillPhotoReading reading;
  final List<Product> catalog;
  final List<String> suppliers;

  /// Supplier names by GSTIN.
  final Map<String, String> gstins;

  /// Already on the purchase. It is kept.
  final String? supplier;
  final PurchaseMemory memory;
  const BillPhotoReviewPage({
    super.key,
    required this.reading,
    required this.catalog,
    required this.suppliers,
    required this.memory,
    this.gstins = const {},
    this.supplier,
  });

  @override
  State<BillPhotoReviewPage> createState() => _BillPhotoReviewPageState();
}

class _BillPhotoReviewPageState extends State<BillPhotoReviewPage> {
  late final List<_Row> _rows;
  late final List<Product> _catalog;
  late final ItemMatcher _matcher;
  late final Set<String> _names;
  String? _supplier;
  bool _newSupplier = false;
  List<String> _supplierOptions = const [];

  /// The rows shown when the owner asks for those still to answer.
  Set<_Row>? _only;

  PhotoFields get _bill => widget.reading.bill!;
  String? get _printedSupplier => _bill['supplier_name'];

  @override
  void initState() {
    super.initState();
    _catalog = [
      for (final p in widget.catalog)
        if (p.trackStock && p.id != null) p,
    ];
    _matcher = ItemMatcher(_catalog);
    _names = {for (final p in widget.catalog) p.name.trim().toLowerCase()};
    _supplier = widget.supplier ?? widget.gstins[_bill['supplier_gstin']];
    if (_supplier == null && _printedSupplier != null) {
      final match = matchParty(
        _printedSupplier!,
        widget.suppliers,
        (name) => name,
      );
      _supplier = match.only;
      _supplierOptions = match.options.take(4).toList();
    }
    _rows = [for (final line in widget.reading.lines) _Row(line)];
    _rows.forEach(_match);
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _match(_Row row) {
    final found = matchPhotoItem(
      row.line['name'],
      catalog: _catalog,
      matcher: _matcher,
      supplier: _newSupplier ? null : _supplier,
      memory: widget.memory,
    );
    row.options = found.options;
    if (found.sure != null) {
      _useItem(row, found.sure!);
    } else if (found.options.isEmpty) {
      _useNew(row);
    } else {
      row
        ..item = null
        ..isNew = false
        ..askPack = false
        ..pack.clear();
    }
  }

  void _useItem(_Row row, Product item) {
    row
      ..item = item
      ..isNew = false
      ..skipped = false;
    _setPack(row, item.unit ?? 'pcs', widget.memory.packs[item.uuid]);
  }

  void _useNew(_Row row) {
    row
      ..item = null
      ..isNew = true
      ..skipped = false;
    if (row.name.text.isEmpty) row.name.text = row.line['name'] ?? '';
    if (row.price.text.isEmpty) row.price.text = row.line['mrp'] ?? '';
    if (row.unit.text.isEmpty) {
      final printed = row.line['unit'];
      // Boxes of 25 are sold as pieces; "Kg" is sold as it is printed.
      row.unit.text = printed == null || row.line['pack_size'] != null
          ? 'pcs'
          : photoPack(row.line, 'pcs').ask
          ? printed.toLowerCase()
          : 'pcs';
    }
    _setPack(row, row.unit.text, null);
  }

  void _setPack(_Row row, String unit, PurchasePack? last) {
    final pack = photoPack(row.line, unit, last: last);
    row
      ..askPack = pack.ask
      ..pack.text = pack.size ?? '';
  }

  static double? _positive(String text) {
    if (!RegExp(r'^\d{1,10}(\.\d{1,4})?$').hasMatch(text.trim())) return null;
    final value = double.parse(text.trim());
    return value > 0 ? value : null;
  }

  /// An earlier row that already makes this new item.
  _Row? _sameNew(_Row row) {
    final key = itemKey(row);
    for (final other in _rows) {
      if (other == row) return null;
      if (other.isNew && !other.skipped && itemKey(other) == key) return other;
    }
    return null;
  }

  static String itemKey(_Row row) => row.name.text.trim().toLowerCase();

  /// What the owner still has to say about [row], or null.
  String? _problem(_Row row) {
    if (row.skipped) return null;
    if (!row.isNew && row.item == null) return context.l10n.brWhich;
    if (row.isNew) {
      if (itemKey(row).isEmpty) return context.l10n.brNeedName;
      if (_names.contains(itemKey(row))) {
        return context.l10n.brNameTaken;
      }
      if (_sameNew(row) == null) {
        if (_positive(row.price.text) == null) return context.l10n.brNeedPrice;
        if (row.unit.text.trim().isEmpty) return context.l10n.brNeedUnit;
      }
    }
    if (row.pack.text.trim().isEmpty
        ? row.askPack
        : _positive(row.pack.text) == null) {
      return context.l10n.brNeedPack;
    }
    return null;
  }

  void _chooseSupplier(String? name, {bool add = false}) => setState(() {
    final same = _supplier == name && _newSupplier == add;
    _supplier = same ? null : name;
    _newSupplier = !same && add;
    // This supplier's own names for items may settle more rows.
    for (final row in _rows) {
      if (!row.touched && !row.isNew && row.item == null) _match(row);
    }
  });

  Future<void> _change(_Row row) async {
    final picked = await showModalBottomSheet<({Product? item})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PhotoItemSheet(
        printed: row.line['name'] ?? '',
        options: row.options.isEmpty ? _catalog : row.options,
        matcher: _matcher,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      row.touched = true;
      picked.item == null ? _useNew(row) : _useItem(row, picked.item!);
    });
  }

  void _done() {
    final waiting = _rows.where((r) => _problem(r) != null).toSet();
    if (waiting.isNotEmpty) {
      setState(() => _only = waiting);
      return;
    }
    final batch = const Uuid().v4();
    final made = <_Row, Product>{};
    final choices = <PhotoChoice>[];
    for (final row in _rows) {
      if (row.skipped) continue;
      final line = row.line;
      final first = row.isNew ? _sameNew(row) ?? row : row;
      final gst = double.tryParse(line['gst_percent'] ?? '');
      final product =
          row.item ??
          (made[first] ??= Product(
            name: row.name.text.trim(),
            quantity: 0,
            sellingPrice: double.parse(row.price.text.trim()),
            purchasePrice: 0,
            unit: row.unit.text.trim(),
            hsnCode: line['hsn_code'],
            gstPercent: gst == null || gst == 0 ? null : gst,
            printedMrp: double.tryParse(line['mrp'] ?? ''),
            purchaseTaxMode: PriceTaxMode.withoutTax,
          ));
      final pack = row.pack.text.trim();
      choices.add(
        PhotoChoice(
          line: line,
          product: product,
          restock: !row.isNew,
          packSize: pack.isEmpty || (pack == '1' && line['unit'] == null)
              ? null
              : normalizePurchaseDecimal(pack),
          newProductKey: row.isNew
              ? 'photo:$batch:${_rows.indexOf(first)}'
              : null,
        ),
      );
    }
    Navigator.pop(
      context,
      ReviewedBillPhoto(
        choices: choices,
        supplier: _supplier,
        newSupplier: _newSupplier,
        supplierSettled: _supplier != null || _printedSupplier == null,
      ),
    );
  }

  Future<void> _leave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.brLeaveTitle),
        content: Text(context.l10n.brLeaveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.brStay),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.npLeave),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final waiting = _rows.where((r) => _problem(r) != null).length;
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
        appBar: AppBar(title: Text(context.l10n.brTitle)),
        body: ListView.separated(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: shown.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (_, i) => i == 0 ? _head() : _rowCard(shown[i - 1]),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: FilledButton(
              key: const ValueKey('bill-photo-done'),
              onPressed: count == 0 ? null : _done,
              child: Text(
                waiting > 0
                    ? context.l10n.brWaiting(waiting)
                    : context.l10n.brAdd(count),
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle get _muted =>
      AppText.subheadline.copyWith(color: AppColors.secondaryLabelOf(context));

  Widget _head() {
    final printed = _printedSupplier;
    final taken =
        printed != null &&
        widget.suppliers.any(
          (n) => n.toLowerCase() == printed.trim().toLowerCase(),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.brIntro, style: _muted),
        if (printed != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(context.l10n.brFrom(printed), style: AppText.title3),
          if (widget.supplier != null)
            Text(context.l10n.brOnPurchase(widget.supplier!), style: _muted)
          else
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final name in {
                  if (_supplier != null && !_newSupplier) _supplier!,
                  ..._supplierOptions,
                })
                  AppFilterChip(
                    label: name,
                    selected: _supplier == name && !_newSupplier,
                    onTap: () => _chooseSupplier(name),
                  ),
                if (!taken)
                  AppFilterChip(
                    label: context.l10n.brAddSupplier(printed),
                    icon: Icons.add_rounded,
                    selected: _newSupplier,
                    onTap: () => _chooseSupplier(printed.trim(), add: true),
                  ),
              ],
            ),
        ],
        if (_only != null)
          TextButton(
            onPressed: () => setState(() => _only = null),
            child: Text(context.l10n.brShowAll(_rows.length)),
          ),
      ],
    );
  }

  Widget _rowCard(_Row row) {
    final line = row.line;
    final problem = _problem(row);
    final rate = line['rate'], amount = line['amount'];
    final item = row.item;
    final same = row.isNew ? _sameNew(row) : null;
    final unit = item?.unit ?? (row.isNew ? row.unit.text.trim() : 'pcs');
    final label = AppText.headline.copyWith(color: AppColors.labelOf(context));
    return AppCard(
      key: ValueKey('bill-photo-${_rows.indexOf(row)}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.brOnBill, style: _muted),
          Text(line['name'] ?? context.l10n.brNoName, style: label),
          Text(
            [
              '${line['quantity'] ?? '?'} ${line['unit'] ?? ''} × ${rate == null ? '?' : purchaseMoney(rate)}',
              if (amount != null) purchaseMoney(amount),
            ].join(' · '),
            style: _muted,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (row.skipped)
            Text(context.l10n.brLeftOut, style: _muted)
          else if (item != null)
            Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 18,
                  color: AppColors.successOf(context),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(context.l10n.brYourItem(item.name), style: label),
                ),
              ],
            )
          else if (row.isNew) ...[
            Text(context.l10n.brNewForShop, style: label),
            const SizedBox(height: AppSpacing.md),
            _field(row, row.name, context.l10n.brItemName),
            if (same != null)
              Text(context.l10n.brSameNew, style: _muted)
            else ...[
              const SizedBox(height: AppSpacing.md),
              _field(row, row.price, context.l10n.brPrice, number: true),
              const SizedBox(height: AppSpacing.md),
              _field(
                row,
                row.unit,
                context.l10n.brUnit,
                onChanged: (text) => _setPack(row, text, null),
              ),
            ],
          ] else
            for (final option in row.options.take(3))
              CompactListRow(
                title: option.name,
                subtitle: context.l10n.npInStock(option.quantityLabel),
                onTap: () => setState(() {
                  row.touched = true;
                  _useItem(row, option);
                }),
              ),
          if (!row.skipped &&
              (item != null || row.isNew) &&
              (row.askPack || row.pack.text.isNotEmpty)) ...[
            const SizedBox(height: AppSpacing.md),
            _field(
              row,
              row.pack,
              context.l10n.brInOne(unit, line['unit'] ?? context.l10n.npPack),
              helper: context.l10n.brInOneHelp(unit),
              number: true,
            ),
          ],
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
                TextButton(
                  onPressed: () => _change(row),
                  child: Text(
                    item != null || row.isNew
                        ? context.l10n.brChange
                        : context.l10n.brAnother,
                  ),
                ),
                if (item == null && !row.isNew)
                  TextButton(
                    onPressed: () => setState(() {
                      row.touched = true;
                      _useNew(row);
                    }),
                    child: Text(context.l10n.npNewItem),
                  ),
              ],
              TextButton(
                onPressed: () => setState(() => row.skipped = !row.skipped),
                child: Text(
                  row.skipped
                      ? context.l10n.brPutBack
                      : context.l10n.brLeaveOut,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(
    _Row row,
    TextEditingController controller,
    String label, {
    String? helper,
    bool number = false,
    ValueChanged<String>? onChanged,
  }) => TextField(
    controller: controller,
    keyboardType: number
        ? const TextInputType.numberWithOptions(decimal: true)
        : null,
    onChanged: (text) => setState(() => onChanged?.call(text)),
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 3,
    ),
  );
}

/// Every item of the shop, or a new one. Pops null when closed.
class PhotoItemSheet extends StatefulWidget {
  final String printed;
  final List<Product> options;
  final ItemMatcher matcher;
  const PhotoItemSheet({
    super.key,
    required this.printed,
    required this.options,
    required this.matcher,
  });

  @override
  State<PhotoItemSheet> createState() => _PhotoItemSheetState();
}

class _PhotoItemSheetState extends State<PhotoItemSheet> {
  final _search = TextEditingController();
  late List<Product> _shown = widget.options;

  @override
  void initState() {
    super.initState();
    _search.addListener(_find);
  }

  void _find() {
    final text = _search.text.trim();
    setState(
      () =>
          _shown = text.isEmpty ? widget.options : widget.matcher.search(text),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppSearchBar(
              controller: _search,
              hint: context.l10n.brSearch,
              clearTooltip: context.l10n.purClearSearch,
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _shown.length + 1,
              itemBuilder: (_, i) => i == 0
                  ? CompactListRow(
                      leading: const Icon(Icons.add_rounded),
                      title: context.l10n.brNewNamed(widget.printed),
                      onTap: () => Navigator.pop(context, (item: null)),
                    )
                  : CompactListRow(
                      title: _shown[i - 1].name,
                      subtitle: context.l10n.npInStock(
                        _shown[i - 1].quantityLabel,
                      ),
                      onTap: () =>
                          Navigator.pop(context, (item: _shown[i - 1])),
                    ),
            ),
          ),
        ],
      ),
    ),
  );
}
