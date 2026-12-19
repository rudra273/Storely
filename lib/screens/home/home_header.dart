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

/// What a tap in the businesses sheet asks Home to do after it closes.
enum _BusinessChoice { profile, add }

/// "Your businesses": the open business (tap for its profile), the others
/// (tap to switch) and Add a business (Premium for more than one).
class _BusinessesSheet extends StatefulWidget {
  final String shopName;
  final Uint8List? logo;

  const _BusinessesSheet({required this.shopName, required this.logo});

  @override
  State<_BusinessesSheet> createState() => _BusinessesSheetState();
}

class _BusinessesSheetState extends State<_BusinessesSheet> {
  late final Future<BusinessOverview> _overview = CloudService.instance
      .loadBusinesses();
  String? _busyStep;

  Future<void> _switch(BusinessEntry business) async {
    if (_busyStep != null) return;
    setState(() => _busyStep = context.l10n.bizOpening);
    try {
      await CloudService.instance.switchBusiness(
        business.shopId,
        name: business.name,
        role: business.role,
        onProgress: (step) {
          if (mounted) setState(() => _busyStep = step);
        },
      );
      // Opening another business rebuilds the app; close if still here.
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _busyStep = null);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final busy = _busyStep;
    if (busy != null) {
      return Padding(
        key: const ValueKey('home-business-busy'),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.md),
            Text(busy, textAlign: TextAlign.center, style: AppText.body),
          ],
        ),
      );
    }
    return FutureBuilder<BusinessOverview>(
      future: _overview,
      builder: (context, snapshot) {
        final overview = snapshot.data;
        final loading = snapshot.connectionState != ConnectionState.done;
        // While loading (or when the list can't be read) show the open
        // business from Home so the sheet is never empty.
        final entries =
            overview?.businesses ??
            [
              BusinessEntry(
                shopId: '',
                name: widget.shopName,
                role: CloudService.instance.state.value.shopRole,
                onPhone: true,
                active: true,
              ),
            ];
        final premium = overview?.account?.premium ?? false;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final business in entries)
              AppSheetOption(
                key: ValueKey('home-business-${business.shopId}'),
                leading: business.active
                    ? StoreAvatar(
                        name: business.name,
                        logo: widget.logo,
                        size: 44,
                      )
                    : StoreAvatar(name: business.name, logo: null, size: 44),
                title: business.name,
                subtitle: [
                  if (business.role != null) _roleName(l10n, business.role!),
                  if (!business.onPhone) l10n.bizNotOnPhone,
                ].where((p) => p.isNotEmpty).join(' · '),
                trailing: business.active
                    ? Icon(
                        Icons.check_rounded,
                        color: AppColors.labelOf(context),
                      )
                    : Icon(
                        business.onPhone
                            ? Icons.chevron_right_rounded
                            : Icons.cloud_download_outlined,
                        size: 20,
                        color: AppColors.tertiaryLabelOf(context),
                      ),
                onTap: business.active
                    ? () => Navigator.of(context).pop(_BusinessChoice.profile)
                    : () => _switch(business),
              ),
            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: LinearProgressIndicator(),
              ),
            AppSheetOption(
              key: const ValueKey('home-business-add'),
              leading: const AppOptionIcon(Icons.add_rounded),
              title: l10n.homeAddBusiness,
              subtitle: l10n.homeAddBusinessHint,
              trailing: premium
                  ? null
                  : StatusPill(
                      label: l10n.bizPlanPremium,
                      variant: PillVariant.info,
                    ),
              onTap: () => Navigator.of(context).pop(_BusinessChoice.add),
            ),
          ],
        );
      },
    );
  }
}

String _roleName(AppLocalizations l10n, String role) => switch (role) {
  'owner' => l10n.storeRoleOwner,
  'admin' => l10n.storeRoleAdmin,
  'staff' => l10n.storeRoleStaff,
  _ => role,
};

/// Home's ⋮: opens the "Home" sheet (Backup & sync, Language and, for
/// owners, Shop settings).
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
    return IconButton(
      key: const ValueKey('home-more-menu'),
      tooltip: l10n.homeMoreOptions,
      icon: Icon(
        Icons.more_vert_rounded,
        size: 24,
        color: AppColors.labelOf(context),
      ),
      onPressed: () async {
        final choice = await showAppOptionSheet<VoidCallback>(
          context,
          title: l10n.homeMenuTitle,
          builder: (sheetContext) => _HomeMenuSheet(
            onSyncStatus: onSyncStatus,
            onLanguage: onLanguage,
            onShopSettings: onShopSettings,
          ),
        );
        // Run the choice after the sheet has closed.
        choice?.call();
      },
    );
  }
}

class _HomeMenuSheet extends StatelessWidget {
  final VoidCallback onSyncStatus;
  final VoidCallback onLanguage;
  final VoidCallback? onShopSettings;

  const _HomeMenuSheet({
    required this.onSyncStatus,
    required this.onLanguage,
    required this.onShopSettings,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void choose(VoidCallback action) => Navigator.of(context).pop(action);
    final language = switch (Localizations.localeOf(context).languageCode) {
      'hi' => 'हिन्दी',
      _ => 'English',
    };
    final settings = onShopSettings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder<CloudState>(
          valueListenable: CloudService.instance.state,
          builder: (context, cloud, _) => ListenableBuilder(
            listenable: SyncStatus.instance,
            builder: (context, _) {
              final status = SyncStatus.instance;
              final (icon, tint, line) = !cloud.isSignedIn
                  ? (Icons.cloud_off_outlined, null, l10n.homeSyncOff)
                  : cloud.isSyncing
                  ? (Icons.cloud_sync_outlined, null, l10n.homeSyncing)
                  : cloud.error != null || status.conflicts.isNotEmpty
                  ? (
                      Icons.cloud_off_outlined,
                      AppColors.dangerOf(context),
                      l10n.homeSyncProblem,
                    )
                  : status.pendingTotal > 0
                  ? (
                      Icons.cloud_upload_outlined,
                      AppColors.warningOf(context),
                      l10n.homeSyncWaiting(status.pendingTotal),
                    )
                  : (
                      Icons.cloud_done_outlined,
                      AppColors.successOf(context),
                      l10n.homeSyncAllSynced,
                    );
              return AppSheetOption(
                key: const ValueKey('home-menu-sync'),
                leading: AppOptionIcon(
                  icon,
                  color: tint,
                  background: tint?.withValues(alpha: 0.12),
                ),
                title: l10n.homeBackupSync,
                subtitle: line,
                onTap: () => choose(onSyncStatus),
              );
            },
          ),
        ),
        AppSheetOption(
          key: const ValueKey('home-menu-language'),
          leading: const AppOptionIcon(Icons.language_rounded),
          title: l10n.language,
          subtitle: language,
          onTap: () => choose(onLanguage),
        ),
        if (settings != null)
          AppSheetOption(
            key: const ValueKey('home-menu-shop'),
            leading: const AppOptionIcon(Icons.tune_rounded),
            title: l10n.homeShopSettings,
            subtitle: l10n.homeShopSettingsHint,
            onTap: () => choose(settings),
          ),
      ],
    );
  }
}
