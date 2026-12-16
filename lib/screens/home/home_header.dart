part of '../home_screen.dart';

/// Home's title: shop avatar, shop name and ▾. Opens your businesses, where
/// you can switch shop or see them all.
class _HomeShopButton extends StatelessWidget {
  final String name;
  final String shopName;
  final Uint8List? logo;
  final VoidCallback onTap;

  const _HomeShopButton({
    required this.name,
    required this.shopName,
    required this.logo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        button: true,
        hint: context.l10n.homeSwitchShopHint,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey('home-shop-button'),
            onTap: onTap,
            borderRadius: AppRadius.smRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StoreAvatar(name: shopName, logo: logo, size: 36),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title3.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.labelOf(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.labelOf(context),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _HomeMenuItem { syncStatus, language, shopSettings }

/// Home's ⋮ menu: backup & sync status, language and (owners) shop settings.
class _HomeMenuButton extends StatelessWidget {
  final VoidCallback onSyncStatus;
  final VoidCallback onLanguage;

  /// Null for staff, who cannot edit the shop.
  final VoidCallback? onShopSettings;

  const _HomeMenuButton({
    required this.onSyncStatus,
    required this.onLanguage,
    required this.onShopSettings,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    PopupMenuItem<_HomeMenuItem> item(
      _HomeMenuItem value,
      IconData icon,
      String label,
    ) => PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.labelOf(context)),
          const SizedBox(width: AppSpacing.md),
          Flexible(child: Text(label)),
        ],
      ),
    );

    return PopupMenuButton<_HomeMenuItem>(
      key: const ValueKey('home-more-menu'),
      tooltip: l10n.homeMoreOptions,
      icon: Icon(
        Icons.more_vert_rounded,
        size: 24,
        color: AppColors.labelOf(context),
      ),
      onSelected: (choice) => switch (choice) {
        _HomeMenuItem.syncStatus => onSyncStatus(),
        _HomeMenuItem.language => onLanguage(),
        _HomeMenuItem.shopSettings => onShopSettings?.call(),
      },
      itemBuilder: (context) => [
        item(
          _HomeMenuItem.syncStatus,
          Icons.cloud_sync_outlined,
          l10n.homeBackupSync,
        ),
        item(_HomeMenuItem.language, Icons.translate_rounded, l10n.language),
        if (onShopSettings != null)
          item(
            _HomeMenuItem.shopSettings,
            Icons.storefront_outlined,
            l10n.homeShopSettings,
          ),
      ],
    );
  }
}
