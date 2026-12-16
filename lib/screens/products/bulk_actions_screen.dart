part of '../products_screen.dart';

/// Bulk Actions hub opened from the Items screen's "Bulk Action" button.
///
/// Placeholder while bulk tools are reworked: every row explains that it is
/// coming soon. Bulk Category / GST / Supplier / Delete already work today by
/// long-pressing items in the list.
class BulkActionsScreen extends StatelessWidget {
  const BulkActionsScreen({super.key});

  static const comingSoonMessage =
      'Bulk actions are being redesigned — coming in the next update';

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(comingSoonMessage),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    void soon() => _comingSoon(context);
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(title: const Text('Bulk Actions')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        children: [
          const _BulkTip(),
          const _BulkGroupHeader('Edit Items in Bulk'),
          _BulkGroup(
            children: [
              _BulkActionRow(
                key: const ValueKey('bulk-row-gst'),
                icon: Icons.percent_rounded,
                title: 'Edit Bulk GST Tax Rate',
                subtitle: 'Update GST & cess for many items at once',
                onTap: soon,
              ),
              _BulkActionRow(
                key: const ValueKey('bulk-row-category'),
                icon: Icons.category_outlined,
                title: 'Bulk Update Category',
                subtitle: 'Move many items to a category',
                onTap: soon,
              ),
            ],
          ),
          const _BulkGroupHeader('Import & Export'),
          _BulkGroup(
            children: [
              _BulkActionRow(
                key: const ValueKey('bulk-row-import'),
                icon: Icons.upload_file_rounded,
                title: 'Import from Excel / CSV',
                subtitle: 'Upload your item list',
                onTap: soon,
              ),
              _BulkActionRow(
                key: const ValueKey('bulk-row-export'),
                icon: Icons.file_download_outlined,
                title: 'Export Items (Excel / CSV)',
                subtitle: 'Download your full item list',
                onTap: soon,
              ),
              _BulkActionRow(
                key: const ValueKey('bulk-row-labels'),
                icon: Icons.qr_code_2_rounded,
                title: 'Print Barcode / QR Labels',
                subtitle: 'Label sheets for many items',
                onTap: soon,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BulkTip extends StatelessWidget {
  const _BulkTip();

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, size: 18, color: muted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Tip: long-press items in the list to select and delete '
              'several at once.',
              style: AppText.caption.copyWith(color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _BulkGroupHeader extends StatelessWidget {
  final String title;

  const _BulkGroupHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Text(
        title,
        style: AppText.label.copyWith(
          color: AppColors.secondaryLabelOf(context),
        ),
      ),
    );
  }
}

/// Flat white band of rows separated by hairlines (no card).
class _BulkGroup extends StatelessWidget {
  final List<Widget> children;

  const _BulkGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    final hairline = BorderSide(color: AppColors.cardBorderOf(context));
    // Material (not a coloured box) so the rows' ink splashes stay visible.
    return Material(
      color: AppColors.surfaceOf(context),
      shape: Border(top: hairline, bottom: hairline),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 56),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _BulkActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _BulkActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryLabelOf(context);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: Icon(icon, color: AppColors.tintOf(context)),
      title: Text(title, style: AppText.body),
      subtitle: Text(subtitle, style: AppText.caption.copyWith(color: muted)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const StatusPill(label: 'Coming soon', variant: PillVariant.neutral),
          const SizedBox(width: AppSpacing.xs),
          Icon(Icons.chevron_right_rounded, color: muted),
        ],
      ),
    );
  }
}
