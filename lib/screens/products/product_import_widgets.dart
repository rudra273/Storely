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
