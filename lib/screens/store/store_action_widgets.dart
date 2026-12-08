part of '../store_screen.dart';

/// The compact store header at the top of the Store page: logo or initial,
/// store name, one status line, and a shortcut to the full store profile.
class _StoreHeader extends StatelessWidget {
  final ShopProfile? profile;
  final Uint8List? logo;
  final bool gstRegistered;
  final VoidCallback? onEdit;
  final String? roleLabel;

  const _StoreHeader({
    required this.profile,
    required this.logo,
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
    final status = [
      switch (gstScheme) {
        GstScheme.regular => l10n.storeGstRegularStatus,
        GstScheme.composition => l10n.storeGstCompositionStatus,
        _ => l10n.storeGstUnregisteredStatus,
      },
      if (profile?.city != null) profile!.city!,
    ].join(' · ');
    final name = profile?.name.trim() ?? '';
    return AppCard(
      onTap: onEdit,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          _StoreAvatar(name: name, logo: logo),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? l10n.storeNoShopName : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title3.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.footnote.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
                if (roleLabel != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  StatusPill(
                    label: _storeRoleLabel(l10n, roleLabel!),
                    variant: roleLabel == 'owner' || roleLabel == 'admin'
                        ? PillVariant.warning
                        : PillVariant.info,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          // At large text sizes the label would crowd out the shop name;
          // the chevron alone still says the card opens the profile.
          if (onEdit != null && AppText.isLarge(context))
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.tertiaryLabelOf(context),
              semanticLabel: l10n.storeShopProfile,
            )
          else if (onEdit != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.storeShopProfile,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.tertiaryLabelOf(context),
                  size: 18,
                ),
              ],
            )
          else
            Tooltip(
              message: l10n.storeEditShopRestricted,
              child: Icon(
                Icons.lock_outline_rounded,
                color: AppColors.secondaryLabelOf(
                  context,
                ).withValues(alpha: 0.5),
                size: 22,
              ),
            ),
        ],
      ),
    );
  }
}

class _StoreAvatar extends StatelessWidget {
  final String name;
  final Uint8List? logo;

  const _StoreAvatar({required this.name, required this.logo});

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty
        ? null
        : String.fromCharCode(name.runes.first).toUpperCase();
    final fallback = Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.accentOf(context),
        borderRadius: AppRadius.mdRadius,
      ),
      child: initial == null
          ? Icon(
              Icons.storefront_rounded,
              size: 22,
              color: AppColors.onAccentOf(context),
            )
          : Text(
              initial,
              style: AppText.title3.copyWith(
                color: AppColors.onAccentOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
    );
    final bytes = logo;
    if (bytes == null) return fallback;
    return ClipRRect(
      borderRadius: AppRadius.mdRadius,
      child: Image.memory(
        bytes,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        cacheWidth: 144,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// The highlighted "Storely Premium" row under the store header: crisp white
/// card with subtle gold border and one brand-gold icon tile.
class _PremiumRow extends StatelessWidget {
  final VoidCallback onTap;

  const _PremiumRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      key: const ValueKey('store-premium'),
      onTap: onTap,
      borderColor: AppColors.brandGoldBorderOf(context),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 12,
      ),
      child: Row(
        children: [
          const AppIconTile(icon: Icons.workspace_premium_rounded, brand: true),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.storePremium,
                  style: AppText.headline.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.storePremiumHint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: AppColors.tertiaryLabelOf(context),
            size: 18,
          ),
        ],
      ),
    );
  }
}

/// One row inside a grouped settings card: icon, title, an optional short
/// value on the right, a pill only when something needs attention.
class _SettingsRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? value;
  final StatusPill? attention;
  final IconData icon;
  final VoidCallback onTap;

  const _SettingsRow({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.value,
    this.attention,
  });

  @override
  Widget build(BuildContext context) {
    return CompactListRow(
      leading: _PanelIcon(icon: icon),
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (attention != null) ...[attention!, const SizedBox(width: 6)],
          if (value != null && value!.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 132),
              child: Text(
                value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppText.subheadline.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            ),
          const SizedBox(width: 2),
          Icon(
            Icons.chevron_right_rounded,
            color: AppColors.tertiaryLabelOf(context),
            size: 18,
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
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 18),
              color: AppColors.dangerOf(context),
              tooltip: context.l10n.delete,
            ),
          ],
        ),
      ),
    );
  }
}

class _PanelIcon extends StatelessWidget {
  final IconData icon;

  const _PanelIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return AppIconTile(icon: icon);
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
          color: AppColors.surfaceElevatedOf(context),
          borderRadius: AppRadius.xlRadius,
          border: isDark
              ? Border.all(color: AppColors.cardBorderOf(context))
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
                    color: AppColors.separatorOf(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: AppText.title3.copyWith(
                  color: AppColors.labelOf(context),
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
