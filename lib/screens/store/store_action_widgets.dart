part of '../store_screen.dart';

class _ShopPanel extends StatelessWidget {
  final ShopProfile? profile;
  final bool gstRegistered;
  final VoidCallback? onEdit;
  final String? roleLabel;

  const _ShopPanel({
    required this.profile,
    required this.gstRegistered,
    required this.onEdit,
    this.roleLabel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final gstScheme =
        profile?.gstScheme ??
        (gstRegistered ? GstScheme.regular : GstScheme.unregistered);
    final details = [
      if (profile?.phone != null) profile!.phone!,
      if (profile?.email != null) profile!.email!,
      if (profile?.gstin != null) 'GSTIN ${profile!.gstin}',
      switch (gstScheme) {
        GstScheme.regular => l10n.storeGstRegularStatus,
        GstScheme.composition => l10n.storeGstCompositionStatus,
        _ => l10n.storeGstUnregisteredStatus,
      },
    ];
    return _StorePanel(
      child: Row(
        children: [
          const _PanelIcon(icon: Icons.storefront_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(l10n.storeShop, style: AppText.caption),
                    if (roleLabel != null) ...[
                      const SizedBox(width: AppSpacing.sm),
                      StatusPill(
                        label: _storeRoleLabel(l10n, roleLabel!).toUpperCase(),
                        variant: roleLabel == 'owner' || roleLabel == 'admin'
                            ? PillVariant.warning
                            : PillVariant.info,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  profile?.name ?? l10n.storeNoShopName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    details.join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption,
                  ),
                ],
              ],
            ),
          ),
          if (onEdit != null)
            IconButton.filledTonal(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_rounded),
              tooltip: l10n.storeEditShop,
            )
          else
            Tooltip(
              message: l10n.storeEditShopRestricted,
              child: Icon(
                Icons.lock_outline_rounded,
                color: AppColors.inkMutedOf(context).withValues(alpha: 0.5),
                size: 22,
              ),
            ),
        ],
      ),
    );
  }
}

class _StoreActionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _StoreActionRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          _PanelIcon(icon: icon),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: AppColors.inkFaintOf(context),
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  final String name;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _OptionRow({
    required this.name,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.xs,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.subtitle,
              ),
            ),
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              tooltip: context.l10n.edit,
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 18),
              color: AppColors.error,
              tooltip: context.l10n.delete,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _StorePanel extends StatelessWidget {
  final Widget child;

  const _StorePanel({required this.child});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: child,
    );
  }
}

class _PanelIcon extends StatelessWidget {
  final IconData icon;

  const _PanelIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return LeadingIconChip(icon: icon, color: AppColors.amber);
  }
}

class _SettingsSheetFrame extends StatelessWidget {
  final String title;
  final Widget child;

  const _SettingsSheetFrame({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(24),
          border: isDark
              ? Border.all(color: AppColors.borderOf(context))
              : Border.all(color: Colors.transparent),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrongOf(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: TextStyle(
                  color: AppColors.brandOf(context),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
