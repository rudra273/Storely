part of '../products_screen.dart';

class _ProductSuggestionList extends StatelessWidget {
  final List<Product> products;
  final Map<int, ProductPurchaseSummary> summaries;
  final ValueChanged<Product> onSelected;

  const _ProductSuggestionList({
    required this.products,
    required this.summaries,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 220),
      decoration: BoxDecoration(
        color: AppColors.softFillOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 6),
        itemCount: products.length,
        separatorBuilder: (_, index) => Divider(
          height: 1,
          indent: 56,
          color: AppColors.cardBorderOf(context),
        ),
        itemBuilder: (_, index) {
          final product = products[index];
          final summary = product.id == null ? null : summaries[product.id];
          final lastDate = summary?.lastPurchaseDate == null
              ? 'No purchase date'
              : 'Last ${_formatFullDate(summary!.lastPurchaseDate!)}';
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.accentOf(context),
              foregroundColor: AppColors.onAccentOf(context),
              child: const Icon(Icons.inventory_2_outlined, size: 17),
            ),
            title: Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              [
                product.quantityLabel,
                lastDate,
                if (product.productCode != null) 'Code ${product.productCode}',
                if (product.barcode != null) 'Barcode ${product.barcode}',
                rupees(product.purchasePrice),
              ].join(' • '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.add_box_outlined),
            onTap: () => onSelected(product),
          );
        },
      ),
    );
  }
}

/// What an item file will do, before anything is saved.
class ItemImportDialog extends StatelessWidget {
  final ImportParseResult parsed;
  final bool repeated;
  const ItemImportDialog({
    super.key,
    required this.parsed,
    required this.repeated,
  });

  @override
  Widget build(BuildContext context) {
    final error = TextStyle(color: Theme.of(context).colorScheme.error);
    final errors = parsed.errors;
    return AlertDialog(
      title: Text('Import ${parsed.products.length} item(s)?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The quantities are added as stock you already have, not as a purchase. For a supplier bill, use New purchase.',
            ),
            if (repeated) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'This file was imported before. Importing it again adds its stock a second time.',
                style: error,
              ),
            ],
            for (final warning in parsed.warnings) ...[
              const SizedBox(height: AppSpacing.md),
              Text(warning),
            ],
            if (errors.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('${errors.length} row(s) will be left out:', style: error),
              for (final row in errors.take(5))
                Text('Row ${row.row}: ${row.message}'),
              if (errors.length > 5) Text('and ${errors.length - 5} more'),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: parsed.products.isEmpty
              ? null
              : () => Navigator.pop(context, true),
          child: Text(repeated ? 'Import again' : 'Import items'),
        ),
      ],
    );
  }
}

/// What to do with an item the file counts in another unit.
enum ImportUnitAnswer { leaveOut, keep, change }

/// Asks about every item a file counts in another unit than the shop does.
/// Pops with one answer for each row, or null when the owner leaves.
class ImportUnitsPage extends StatefulWidget {
  final List<Product> rows;

  /// The shop's own item for each position in [rows] to ask about.
  final Map<int, Product> items;
  const ImportUnitsPage({super.key, required this.rows, required this.items});

  @override
  State<ImportUnitsPage> createState() => _ImportUnitsPageState();
}

class _ImportUnitsPageState extends State<ImportUnitsPage> {
  final _answers = <int, ImportUnitAnswer>{};
  late final _at = widget.items.keys.toList();

  @override
  Widget build(BuildContext context) {
    final open = _at.length - _answers.length;
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(title: const Text('Check the units')),
      body: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: _at.length + 1,
        itemBuilder: (context, i) => i == 0
            ? Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Text(
                  'This file counts some of your items in another unit. Choose what to do with each one. Nothing is saved yet.',
                  style: AppText.body.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _question(_at[i - 1]),
              ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: FilledButton(
            key: const ValueKey('import-units-done'),
            onPressed: open > 0
                ? null
                : () => Navigator.pop(context, Map.of(_answers)),
            child: Text(open > 0 ? '$open left to choose' : 'Continue'),
          ),
        ),
      ),
    );
  }

  Widget _question(int at) {
    final row = widget.rows[at], item = widget.items[at]!;
    final own = item.unit ?? 'pcs', other = row.unit!;
    String amount(num v) => aiQuantity(v);
    final stock = amount(item.quantity), added = amount(row.quantity);
    final total = amount(item.quantity + row.quantity);
    String after(String unit) =>
        row.quantity == 0 ? 'Stock: $stock $unit' : 'Stock: $total $unit';
    Widget choice(ImportUnitAnswer value, String title, [String? subtitle]) =>
        RadioListTile<ImportUnitAnswer>(
          key: ValueKey('import-unit-$at-${value.name}'),
          contentPadding: EdgeInsets.zero,
          value: value,
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
        );
    return AppCard(
      child: Material(
        type: MaterialType.transparency,
        child: RadioGroup<ImportUnitAnswer>(
          groupValue: _answers[at],
          onChanged: (value) => setState(() => _answers[at] = value!),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(item.name, style: AppText.headline),
              const SizedBox(height: AppSpacing.xs),
              Text('You have $stock $own. The file says $added $other.'),
              choice(ImportUnitAnswer.leaveOut, 'Leave this item out'),
              choice(
                ImportUnitAnswer.keep,
                'Keep $own',
                'The file’s number is in $own. ${after(own)}',
              ),
              choice(
                ImportUnitAnswer.change,
                'Change to $other',
                'Your $stock $own is counted as $stock $other. ${after(other)}',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
