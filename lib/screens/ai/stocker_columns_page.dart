import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../services/ai/stocker.dart';
import '../../services/import_memory.dart';
import '../../theme/app_theme.dart';
import '../../utils/csv_importer.dart';
import 'stocker.dart';

/// The columns of [file] as the owner confirms them, or null when they left.
/// The answer is remembered for files with the same headings.
Future<ColumnChoice?> chooseFileColumns(
  BuildContext context,
  ImportFile file,
  Stocker stocker,
  String shopId,
) async {
  final memory = ImportMemory(shopId);
  final before = await memory.columnsFor(file);
  if (!context.mounted) return null;
  final choice = await Navigator.of(context).push<ColumnChoice>(
    MaterialPageRoute(
      builder: (_) =>
          StockerColumnsPage(file: file, stocker: stocker, remembered: before),
    ),
  );
  if (choice != null) await memory.keepColumns(file, choice);
  return choice;
}

/// Which column of a file holds what. Stocker only proposes; the owner always
/// confirms, and can choose everything by hand.
class StockerColumnsPage extends StatefulWidget {
  final ImportFile file;
  final Stocker stocker;

  /// Chosen before for the same headings, so nothing is asked.
  final ColumnChoice? remembered;
  const StockerColumnsPage({
    super.key,
    required this.file,
    required this.stocker,
    this.remembered,
  });

  @override
  State<StockerColumnsPage> createState() => _StockerColumnsPageState();
}

class _StockerColumnsPageState extends State<StockerColumnsPage> {
  static const _names = {
    'product_name': 'Item name',
    'quantity': 'Quantity',
    'purchase_price': 'Purchase price',
    'selling_price': 'Selling price',
    'mrp_price': 'MRP',
    'unit': 'Unit',
    'gst_percent': 'GST %',
    'hsn_code': 'HSN/SAC code',
    'barcode': 'Barcode',
    'product_code': 'Item code',
    'category': 'Category',
    'reorder_level': 'Low stock alert',
    'batch_no': 'Batch',
    'expiry_date': 'Expiry date',
  };

  late final int _width = widget.file.width;

  /// The first rows that are not empty, where headings may be.
  late final List<int> _tops = [
    for (var i = 0; i < widget.file.rows.length; i++)
      if (!widget.file.isBlank(i)) i,
  ].take(20).toList();
  late int? _header;
  Map<String, int> _columns = {};
  String? _note;
  bool _asking = false;

  /// The owner chose something, so a late answer does not replace it.
  bool _touched = false;

  ImportFile get _file => widget.file;

  @override
  void initState() {
    super.initState();
    if (widget.remembered case final before?) {
      _header = before.header;
      _columns = {...before.columns};
      _note =
          'You chose these columns for a file with the same headings. Check them again.';
      return;
    }
    // A shop name above the table stands alone in its row.
    _header =
        _tops
            .where(
              (i) => _file.rows[i].where((c) => '$c'.trim() != '').length > 1,
            )
            .firstOrNull ??
        _tops.firstOrNull;
    _asking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  Future<void> _ask() async {
    String? note;
    ColumnChoice? found;
    try {
      final access = await widget.stocker.access();
      if (!mounted) return;
      note = access.problem;
      if (note == null) {
        if (await widget.stocker.agree(context)) {
          if (!mounted) return;
          final head = FileHead.of(_file);
          found = head.choice(
            await widget.stocker.read(
              head.request(const Uuid().v4(), purchase: _file.purchase),
            ),
          );
          note = found == null
              ? 'Storely Stocker did not see a list of items in this file.'
              : null;
        }
      }
    } catch (error) {
      note = stockerProblem(error);
    }
    if (!mounted) return;
    setState(() {
      _asking = false;
      if (_touched) return;
      if (found == null) {
        _note = [?note, 'Choose the columns yourself.'].join(' ');
      } else {
        _header = found.header;
        _columns = {...found.columns};
        _note = 'Storely Stocker chose these columns. Check each one.';
      }
    });
  }

  /// A, B, … Z, AA, as in Excel.
  static String _letter(int column) =>
      (column >= 26 ? _letter(column ~/ 26 - 1) : '') +
      String.fromCharCode(65 + column % 26);

  String _heading(int column) =>
      _header == null ? '' : _file.cell(_header!, column);

  List<String> _samples(int column) => [
    for (var i = (_header ?? -1) + 1; i < _file.rows.length && i < 200; i++)
      if (_file.cell(i, column) case final text when text.isNotEmpty) text,
  ].take(3).toList();

  String? get _problem {
    final used = <int, String>{};
    for (final field in _names.keys) {
      final column = _columns[field];
      if (column == null) continue;
      if (used[column] case final other?) {
        return 'Column ${_letter(column)} is chosen for both ${_names[other]} and ${_names[field]}.';
      }
      used[column] = field;
    }
    final missing = CsvImporter.missingColumns(
      _columns,
      purchase: _file.purchase,
    );
    if (missing.isEmpty) return null;
    return 'Choose the column for ${[for (final field in missing) !_file.purchase && field == 'selling_price' ? 'Selling price or Purchase price' : _names[field]].join(', ')}.';
  }

  void _change(VoidCallback change) => setState(() {
    _touched = true;
    change();
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    final problem = _problem;
    final columns = [
      for (var c = 0; c < _width; c++)
        if (_heading(c).isNotEmpty || _samples(c).isNotEmpty) c,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Check the columns')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            _file.purchase
                ? 'Say what each column of this supplier file holds. A purchase needs the item name, quantity and purchase price.'
                : 'Say what each column of this item list holds. It needs the item name and a price.',
            style: muted,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_asking) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Storely Stocker is reading the headings. You can also choose the columns yourself.',
              style: muted,
            ),
          ] else if (_note case final note?)
            Text(
              note,
              key: const ValueKey('columns-note'),
              style: AppText.body.copyWith(color: AppColors.labelOf(context)),
            ),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(
            key: const ValueKey('columns-headings'),
            contentPadding: EdgeInsets.zero,
            title: const Text('This file has headings'),
            subtitle: _header == null
                ? const Text('Every row is read as an item.')
                : null,
            value: _header != null,
            onChanged: _tops.isEmpty
                ? null
                : (on) => _change(() => _header = on ? _tops.first : null),
          ),
          if (_header case final header?)
            _Choice(
              key: ValueKey('columns-header-$header'),
              label: 'Headings are in',
              value: header,
              options: {
                for (final i in {..._tops, header})
                  i:
                      'Row ${i + 1}: ${[for (var c = 0; c < _file.rows[i].length; c++)
                        if (_file.cell(i, c).isNotEmpty) _file.cell(i, c)].take(4).join(', ')}',
              },
              onChanged: (row) => _change(() => _header = row),
            ),
          const Divider(),
          for (final MapEntry(key: field, value: name) in _names.entries)
            _Choice(
              key: ValueKey('column-$field-${_columns[field]}-$_header'),
              label: name,
              value: _columns[field],
              none: 'Not in this file',
              options: {
                for (final c in {...columns, ?_columns[field]})
                  c: '${_letter(c)} · ${_heading(c).isEmpty ? _samples(c).join(', ') : _heading(c)}',
              },
              samples: _columns[field] == null
                  ? null
                  : _samples(_columns[field]!),
              onChanged: (column) => _change(
                () => column == null
                    ? _columns.remove(field)
                    : _columns[field] = column,
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (problem != null) ...[
                Text(
                  problem,
                  key: const ValueKey('columns-problem'),
                  style: AppText.footnote.copyWith(
                    color: AppColors.dangerOf(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              FilledButton(
                key: const ValueKey('columns-done'),
                onPressed: problem != null
                    ? null
                    : () => Navigator.pop(
                        context,
                        ColumnChoice(_header, {..._columns}),
                      ),
                child: const Text('These are right'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Our field on the left, the file's column on the right. One above the other
/// at large text.
class _Choice extends StatelessWidget {
  final String label;
  final int? value;

  /// Offered when the field may be left out.
  final String? none;
  final Map<int, String> options;
  final List<String>? samples;
  final ValueChanged<int?> onChanged;
  const _Choice({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.none,
    this.samples,
  });

  @override
  Widget build(BuildContext context) {
    final name = Text(
      label,
      style: AppText.body.copyWith(
        color: AppColors.labelOf(context),
        fontWeight: FontWeight.w600,
      ),
    );
    final choice = DropdownButtonFormField<int?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        helperText: samples == null
            ? null
            : samples!.isEmpty
            ? 'This column is empty'
            : samples!.join(', '),
        helperMaxLines: 2,
      ),
      items: [
        if (none != null)
          DropdownMenuItem(
            value: null,
            child: Text(none!, overflow: TextOverflow.ellipsis),
          ),
        for (final MapEntry(:key, :value) in options.entries)
          DropdownMenuItem(
            value: key,
            child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: AppText.isLarge(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                name,
                const SizedBox(height: AppSpacing.xs),
                choice,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: name,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(flex: 3, child: choice),
              ],
            ),
    );
  }
}
