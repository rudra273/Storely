part of '../scan_screen.dart';

class _ManualEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _ManualEmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.secondaryLabelOf(context)),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(message, style: AppText.caption)),
        ],
      ),
    );
  }
}

/// Shown in place of the camera when it is missing or permission is denied,
/// so billing can continue by search.
class _ScannerUnavailable extends StatelessWidget {
  final String message;
  final VoidCallback onUseSearch;

  const _ScannerUnavailable({required this.message, required this.onUseSearch});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceOf(context),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.no_photography_outlined,
                size: 36,
                color: AppColors.secondaryLabelOf(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: onUseSearch,
                icon: const Icon(Icons.search_rounded),
                label: Text(context.l10n.searchItemsBtn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
