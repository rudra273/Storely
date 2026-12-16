part of '../store_screen.dart';

/// What [BusinessesScreen] calls; the defaults talk to [CloudService].
/// Tests pass their own.
class BusinessActions {
  final Future<BusinessOverview> Function() load;
  final Future<void> Function(BusinessEntry, void Function(String step)) open;
  final Future<void> Function(String name, void Function(String step)) add;
  final Future<void> Function(BusinessInvite, void Function(String step)) join;

  const BusinessActions({
    required this.load,
    required this.open,
    required this.add,
    required this.join,
  });

  factory BusinessActions.cloud() {
    final cloud = CloudService.instance;
    return BusinessActions(
      load: cloud.loadBusinesses,
      open: (business, progress) => cloud.switchBusiness(
        business.shopId,
        name: business.name,
        role: business.role,
        onProgress: progress,
      ),
      add: (name, progress) => cloud.addBusiness(name, onProgress: progress),
      join: (invite, progress) =>
          cloud.joinBusiness(invite, onProgress: progress),
    );
  }
}

/// Store, Businesses: the businesses of this account and phone, which one is
/// open, and adding or joining another. Opening one rebuilds the app for it.
class BusinessesScreen extends StatefulWidget {
  final BusinessActions? actions;

  /// Opens the Premium request screen (tests replace it).
  final VoidCallback? onRequestPremium;

  /// Starts adding a business as soon as the list has loaded.
  final bool startWithAdd;

  const BusinessesScreen({
    super.key,
    this.actions,
    this.onRequestPremium,
    this.startWithAdd = false,
  });

  @override
  State<BusinessesScreen> createState() => _BusinessesScreenState();
}

class _BusinessesScreenState extends State<BusinessesScreen> {
  late final BusinessActions _actions =
      widget.actions ?? BusinessActions.cloud();
  late Future<BusinessOverview> _overview;
  String? _busyStep;

  @override
  void initState() {
    super.initState();
    _overview = _actions.load();
    if (widget.startWithAdd) _addWhenLoaded();
  }

  Future<void> _addWhenLoaded() async {
    final BusinessOverview overview;
    try {
      overview = await _overview;
    } on Object {
      return; // The error view shows it.
    }
    if (!mounted) return;
    await _add(overview);
  }

  Future<void> _reload() async {
    // Opening another business rebuilds the app, so this screen may be gone.
    if (!mounted) return;
    final next = _actions.load();
    // A block body: an arrow would return the Future to setState.
    setState(() {
      _overview = next;
    });
    try {
      await next;
    } on Object {
      // The error view shows it.
    }
  }

  void _progress(String step) {
    if (mounted) setState(() => _busyStep = step);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busyStep != null) return;
    setState(() => _busyStep = context.l10n.bizOpening);
    try {
      await action();
      if (!mounted) return;
      setState(() => _busyStep = null);
      await _reload();
    } on AddBusinessRefused catch (refusal) {
      if (!mounted) return;
      setState(() => _busyStep = null);
      final overview = await _overview.catchError(
        (_) => const BusinessOverview(businesses: []),
      );
      if (!mounted) return;
      await _explainRefusal(
        premiumRequired: refusal.premiumRequired,
        limit:
            overview.account?.businessLimit ?? AccountPlan.defaultBusinessLimit,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _busyStep = null);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  Future<void> _open(BusinessEntry business) async {
    if (business.active) return;
    await _run(() => _actions.open(business, _progress));
  }

  Future<void> _join(BusinessInvite invite) =>
      _run(() => _actions.join(invite, _progress));

  Future<void> _add(BusinessOverview overview) async {
    final l10n = context.l10n;
    final account = overview.account;
    if (account == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.bizNeedsInternet)));
      return;
    }
    if (!account.canAddBusiness) {
      await _explainRefusal(
        premiumRequired: !account.premium,
        limit: account.businessLimit,
      );
      return;
    }
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(title: l10n.bizAdd, label: l10n.bizNameLabel),
    );
    if (!mounted || name == null) return;
    await _run(() => _actions.add(name, _progress));
  }

  Future<void> _explainRefusal({
    required bool premiumRequired,
    required int limit,
  }) async {
    final request = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _AddBusinessRefusedSheet(
        premiumRequired: premiumRequired,
        limit: limit,
      ),
    );
    if (request != true || !mounted) return;
    final custom = widget.onRequestPremium;
    if (custom != null) {
      custom();
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const PremiumRequestScreen()),
    );
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final busy = _busyStep;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(l10n.bizTitle),
        bottom: busy == null
            ? null
            : const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              ),
      ),
      body: FutureBuilder<BusinessOverview>(
        future: _overview,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const AppSkeletonList(rows: 4);
          }
          if (snapshot.hasError) {
            return AppErrorState(error: snapshot.error, onRetry: _reload);
          }
          final overview = snapshot.data!;
          return AbsorbPointer(
            absorbing: busy != null,
            child: RefreshIndicator(
              color: AppColors.tintOf(context),
              onRefresh: _reload,
              child: _BusinessesList(
                overview: overview,
                busyStep: busy,
                onOpen: _open,
                onAdd: () => _add(overview),
                onJoin: _join,
                onCheckInvites: _reload,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BusinessesList extends StatelessWidget {
  final BusinessOverview overview;
  final String? busyStep;
  final ValueChanged<BusinessEntry> onOpen;
  final VoidCallback onAdd;
  final ValueChanged<BusinessInvite> onJoin;
  final VoidCallback onCheckInvites;

  const _BusinessesList({
    required this.overview,
    required this.busyStep,
    required this.onOpen,
    required this.onAdd,
    required this.onJoin,
    required this.onCheckInvites,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final account = overview.account;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        if (busyStep != null) ...[
          Text(
            busyStep!,
            key: const ValueKey('businesses-progress'),
            style: AppText.subheadline.copyWith(
              color: AppColors.labelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppListSection(
          header: l10n.bizYours,
          footer: overview.offline ? l10n.bizOffline : null,
          rows: [
            for (final business in overview.businesses)
              _BusinessRow(business: business, onTap: () => onOpen(business)),
            CompactListRow(
              key: const ValueKey('businesses-add'),
              leading: const AppIconTile(icon: Icons.add_business_outlined),
              title: l10n.bizAdd,
              subtitle: account != null && account.premium
                  ? l10n.bizUsed(account.ownedBusinesses, account.businessLimit)
                  : null,
              onTap: onAdd,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        if (overview.invites.isEmpty)
          AppListSection(
            header: l10n.bizInvitations,
            rows: [
              CompactListRow(
                key: const ValueKey('businesses-no-invites'),
                leading: const AppIconTile(icon: Icons.group_add_outlined),
                title: l10n.bizJoin,
                subtitle: l10n.bizNoInvites,
                onTap: onCheckInvites,
              ),
            ],
          )
        else
          AppListSection(
            header: l10n.bizInvitations,
            rows: [
              for (final invite in overview.invites)
                CompactListRow(
                  key: ValueKey('businesses-invite-${invite.shopId}'),
                  leading: const AppIconTile(icon: Icons.group_add_outlined),
                  title: invite.shopName ?? l10n.bizUnnamed,
                  subtitle: l10n.bizInvitedAs(_roleLabel(l10n, invite.role)),
                  onTap: () => onJoin(invite),
                  trailing: Text(
                    l10n.bizJoinButton,
                    style: AppText.headline.copyWith(
                      color: AppColors.tintOf(context),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

String _roleLabel(AppLocalizations l10n, String? role) => switch (role) {
  'owner' => l10n.storeRoleOwner,
  'admin' => l10n.storeRoleAdmin,
  'staff' => l10n.storeRoleStaff,
  _ => role ?? '',
};

class _BusinessRow extends StatelessWidget {
  final BusinessEntry business;
  final VoidCallback onTap;

  const _BusinessRow({required this.business, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final details = [
      if (business.role != null) _roleLabel(l10n, business.role),
      if (business.premium == true) l10n.bizPlanPremium,
      if (business.premium == false) l10n.bizPlanFree,
      if (!business.onPhone) l10n.bizNotOnPhone,
    ].where((part) => part.isNotEmpty).join(' · ');
    return CompactListRow(
      key: ValueKey('businesses-row-${business.shopId}'),
      leading: AppIconTile(
        icon: Icons.storefront_outlined,
        brand: business.active,
      ),
      title: business.name,
      subtitle: details.isEmpty ? null : details,
      onTap: onTap,
      trailing: business.active
          ? StatusPill(label: l10n.bizOpenNow, variant: PillVariant.success)
          : Icon(
              business.onPhone
                  ? Icons.chevron_right_rounded
                  : Icons.cloud_download_outlined,
              color: AppColors.tertiaryLabelOf(context),
              size: 18,
            ),
    );
  }
}

/// Why another business cannot be added, with the way to Premium when that
/// is the reason.
class _AddBusinessRefusedSheet extends StatelessWidget {
  final bool premiumRequired;
  final int limit;

  const _AddBusinessRefusedSheet({
    required this.premiumRequired,
    required this.limit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          0,
          AppSpacing.xxl,
          AppSpacing.xxl,
        ),
        child: Column(
          key: const ValueKey('businesses-refused'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              premiumRequired ? l10n.bizNeedsPremiumTitle : l10n.bizLimitTitle,
              style: AppText.title2.copyWith(color: AppColors.labelOf(context)),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              premiumRequired
                  ? l10n.bizNeedsPremiumBody(limit)
                  : l10n.bizLimitBody(limit),
              style: AppText.body.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
            if (premiumRequired) ...[
              const SizedBox(height: AppSpacing.lg),
              const PremiumBenefitList(),
            ],
            const SizedBox(height: AppSpacing.xxl),
            if (premiumRequired)
              FilledButton(
                key: const ValueKey('businesses-request-premium'),
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
                ),
                child: Text(l10n.premiumUpgradeAction),
              )
            else
              FilledButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
                ),
                child: Text(l10n.bizDone),
              ),
          ],
        ),
      ),
    );
  }
}

/// Opens Store, Businesses; with [add] it goes straight to adding one (or to
/// why it can't be added yet).
Future<void> openBusinesses(BuildContext context, {bool add = false}) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BusinessesScreen(startWithAdd: add),
      ),
    );

/// "My business": the open business (tap to switch or see all) and the way
/// to add another. Used on Store and on Store profile.
class MyBusinessSection extends StatelessWidget {
  final String name;
  final VoidCallback onOpen;

  /// Shows "Add a business" when set (Store); Store profile leaves it out.
  final VoidCallback? onAdd;

  const MyBusinessSection({
    super.key,
    required this.name,
    required this.onOpen,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppListSection(
      key: const ValueKey('my-business'),
      header: l10n.bizMine,
      rows: [
        CompactListRow(
          key: const ValueKey('my-business-open'),
          leading: const AppIconTile(icon: Icons.storefront_outlined),
          title: name.trim().isEmpty ? l10n.bizMine : name.trim(),
          subtitle: l10n.bizMineHint,
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: AppColors.tertiaryLabelOf(context),
            size: 18,
          ),
          onTap: onOpen,
        ),
        if (onAdd case final add?)
          CompactListRow(
            key: const ValueKey('my-business-add'),
            leading: const AppIconTile(icon: Icons.add_business_outlined),
            title: l10n.bizAdd,
            trailing: Icon(
              Icons.add_rounded,
              color: AppColors.tintOf(context),
              size: 22,
            ),
            onTap: add,
          ),
      ],
    );
  }
}

/// What Premium unlocks, as a short checklist.
class PremiumBenefitList extends StatelessWidget {
  const PremiumBenefitList({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = <(IconData, String)>[
      (
        Icons.add_business_outlined,
        l10n.premiumBenefitBusinesses(AccountPlan.defaultBusinessLimit),
      ),
      (Icons.cloud_done_outlined, l10n.premiumBenefitSync),
      (Icons.group_add_outlined, l10n.premiumBenefitStaff),
      (Icons.devices_outlined, l10n.premiumBenefitPhones),
      (Icons.language_rounded, l10n.premiumBenefitWeb),
      (Icons.auto_awesome_outlined, l10n.premiumBenefitMore),
    ];
    return Column(
      key: const ValueKey('premium-benefits'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (icon, text) in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: AppColors.tintOf(context)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    text,
                    style: AppText.body.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Shown to free accounts on Store: what Premium unlocks and the way to it.
class PremiumUpgradeCard extends StatelessWidget {
  final VoidCallback onUpgrade;

  const PremiumUpgradeCard({super.key, required this.onUpgrade});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      key: const ValueKey('premium-upgrade'),
      borderColor: AppColors.brandGoldBorderOf(context),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const AppIconTile(
                icon: Icons.workspace_premium_rounded,
                brand: true,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.premiumUpgradeTitle,
                  style: AppText.headline.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.premiumUpgradeBody,
            style: AppText.subheadline.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const PremiumBenefitList(),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const ValueKey('premium-upgrade-action'),
            onPressed: onUpgrade,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
            ),
            child: Text(l10n.premiumUpgradeAction),
          ),
        ],
      ),
    );
  }
}
