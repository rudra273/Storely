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

  const BusinessesScreen({super.key, this.actions, this.onRequestPremium});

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
  }

  Future<void> _reload() async {
    final next = _actions.load();
    setState(() => _overview = next);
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
            const SizedBox(height: AppSpacing.xxl),
            if (premiumRequired)
              FilledButton(
                key: const ValueKey('businesses-request-premium'),
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
                ),
                child: Text(l10n.bizRequestPremium),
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
