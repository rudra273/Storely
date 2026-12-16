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

/// A row in Home's sheets (design `.opt`): a 44 dp icon tile, a bold title
/// and a grey line under it; at least 64 dp tall.
class _SheetOption extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SheetOption({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    final end = trailing;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdRadius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppText.headline.copyWith(
                        color: AppColors.labelOf(context),
                      ),
                    ),
                    if (sub != null && sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: AppText.footnote.copyWith(
                          fontWeight: FontWeight.w500,
                          color: AppColors.tertiaryLabelOf(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (end != null) ...[const SizedBox(width: AppSpacing.sm), end],
            ],
          ),
        ),
      ),
    );
  }
}

/// 44 dp rounded icon tile for [_SheetOption].
class _OptionIcon extends StatelessWidget {
  final IconData icon;
  final Color? background;
  final Color? color;

  const _OptionIcon(this.icon, {this.background, this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: background ?? AppColors.fillOf(context),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, size: 22, color: color ?? AppColors.labelOf(context)),
  );
}

/// Sheet frame from the design: 24 dp top corners, handle, a title, then
/// rows. Scrolls when the text is large.
Future<T?> _showHomeSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (sheetContext) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                title,
                style: AppText.title2.copyWith(
                  color: AppColors.labelOf(sheetContext),
                ),
              ),
            ),
            builder(sheetContext),
          ],
        ),
      ),
    ),
  ),
);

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
              _SheetOption(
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
            _SheetOption(
              key: const ValueKey('home-business-add'),
              leading: const _OptionIcon(Icons.add_rounded),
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
        final choice = await _showHomeSheet<VoidCallback>(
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
              return _SheetOption(
                key: const ValueKey('home-menu-sync'),
                leading: _OptionIcon(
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
        _SheetOption(
          key: const ValueKey('home-menu-language'),
          leading: const _OptionIcon(Icons.language_rounded),
          title: l10n.language,
          subtitle: language,
          onTap: () => choose(onLanguage),
        ),
        if (settings != null)
          _SheetOption(
            key: const ValueKey('home-menu-shop'),
            leading: const _OptionIcon(Icons.tune_rounded),
            title: l10n.homeShopSettings,
            subtitle: l10n.homeShopSettingsHint,
            onTap: () => choose(settings),
          ),
      ],
    );
  }
}
