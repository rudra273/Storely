part of '../products_screen.dart';

/// Shown while items are selected (long-press): select all and delete.
class _BulkSelectionBar extends StatelessWidget {
  final int count;
  final bool allVisibleSelected;
  final VoidCallback onSelectAll;
  final VoidCallback onClear;
  final VoidCallback onDelete;

  const _BulkSelectionBar({
    required this.count,
    required this.allVisibleSelected,
    required this.onSelectAll,
    required this.onClear,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceOf(context),
      shape: Border(bottom: BorderSide(color: AppColors.cardBorderOf(context))),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            TextButton.icon(
              key: const ValueKey('items-select-all'),
              onPressed: allVisibleSelected ? onClear : onSelectAll,
              icon: Icon(
                allVisibleSelected
                    ? Icons.deselect_rounded
                    : Icons.select_all_rounded,
              ),
              label: Text(allVisibleSelected ? 'Clear' : 'Select all'),
            ),
            Expanded(
              child: Text(
                '$count selected',
                textAlign: TextAlign.center,
                style: AppText.subtitle.copyWith(
                  color: AppColors.labelOf(context),
                ),
              ),
            ),
            TextButton.icon(
              key: const ValueKey('items-delete-selected'),
              onPressed: onDelete,
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(context.l10n.delete),
            ),
          ],
        ),
      ),
    );
  }
}
