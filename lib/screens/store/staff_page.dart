part of '../store_screen.dart';

String _staffDay(BuildContext context, DateTime date) =>
    DateFormat('d MMM yyyy', context.dateLocale).format(date.toLocal());

/// Everyone who can open the shop, and the people still to join.
class _StaffPage extends StatefulWidget {
  const _StaffPage();

  @override
  State<_StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<_StaffPage> {
  List<ShopMember> _members = const [];
  List<ShopInvite> _invites = const [];
  bool _loading = true;
  bool _busy = false;

  /// The open tab: who can do what, or the people.
  bool _showJobs = false;
  Object? _loadError;

  bool get _isOwner => CloudService.instance.state.value.shopRole == 'owner';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final (members, invites) = await (
        CloudService.instance.listMembers(),
        CloudService.instance.listPendingInvites(),
      ).wait;
      if (!mounted) return;
      setState(() {
        _members = members;
        _invites = invites;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      // Both lists load together; show the first real problem.
      final cause = error is ParallelWaitError
          ? switch (error.errors) {
              (final AsyncError first, _) => first.error,
              (_, final AsyncError second) => second.error,
              _ => error,
            }
          : error;
      setState(() {
        _loadError = cause;
        _loading = false;
      });
    }
  }

  void _say(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  /// Opens a page that returns a message once it has changed something.
  Future<void> _open(Widget page) async {
    final done = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute<String>(builder: (_) => page));
    if (done == null || !mounted) return;
    _say(done);
    await _load();
  }

  Future<void> _cancelInvite(ShopInvite invite) async {
    final l10n = context.l10n;
    final sure = await confirmLoss(
      context,
      title: l10n.askInviteTitle,
      body: l10n.askInviteBody(invite.email),
      action: l10n.askInviteAction,
      keep: l10n.askInviteKeep,
    );
    if (!sure || !mounted) return;
    setState(() => _busy = true);
    try {
      await CloudService.instance.revokeInvite(invite.id);
      if (!mounted) return;
      _say(l10n.staffInviteCancelled);
      await _load();
    } catch (error) {
      if (mounted) _say(_cleanCloudError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final empty = _members.isEmpty && _invites.isEmpty;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: Text(l10n.moreStaff)),
      body: _loading && empty
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null && empty
          ? AppErrorState(error: _loadError, onRetry: _load)
          : RefreshIndicator(
              color: AppColors.tintOf(context),
              onRefresh: _load,
              child: _list(l10n),
            ),
    );
  }

  Widget _list(AppLocalizations l10n) {
    final managers = _members.where((m) => m.role != 'staff').toList()
      ..sort((a, b) => (a.isOwner ? 0 : 1).compareTo(b.isOwner ? 0 : 1));
    final staff = _members.where((m) => m.role == 'staff').toList();
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _StaffTabs(
          jobs: _showJobs,
          onChanged: (jobs) => setState(() => _showJobs = jobs),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (!_showJobs)
          _StaffHero(
            people: _members.length,
            waiting: _invites.length,
            onAdd: _busy ? null : () => _open(_AddStaffPage(choose: _isOwner)),
          ),
        if (_loadError != null) ...[
          const SizedBox(height: AppSpacing.md),
          _CloudStatusMessage(
            text: _cleanCloudError(_loadError!),
            isError: true,
          ),
        ],
        if (_showJobs)
          ..._whoCan(l10n, [...managers.where((m) => !m.isOwner), ...staff])
        else ...[
          if (managers.isNotEmpty) ...[
            _StaffHeading(l10n.staffManagers),
            _StaffGroup([for (final m in managers) _memberRow(m)]),
          ],
          _StaffHeading(l10n.storeRoleStaff),
          if (staff.isEmpty)
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                l10n.staffNone,
                style: AppText.subheadline.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            )
          else
            _StaffGroup([for (final m in staff) _memberRow(m)]),
          if (_invites.isNotEmpty) ...[
            _StaffHeading(l10n.staffWaiting),
            _StaffGroup([
              for (final invite in _invites)
                _InviteRow(
                  invite: invite,
                  onCancel: _busy ? null : () => _cancelInvite(invite),
                ),
            ]),
          ],
        ],
      ],
    );
  }

  List<Widget> _whoCan(AppLocalizations l10n, List<ShopMember> people) {
    final muted = AppText.footnote.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    return [
      if (people.isEmpty)
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            l10n.staffNone,
            style: AppText.subheadline.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
        )
      else
        _WhoCanTable(
          people: people,
          onOpen: _isOwner && !_busy
              ? (person) => _open(_StaffMemberPage(member: person))
              : null,
        ),
      const SizedBox(height: AppSpacing.md),
      Text(l10n.staffOwnerAll, style: muted),
      if (_isOwner && people.isNotEmpty)
        Text(l10n.staffTapPerson, style: muted),
    ];
  }

  Widget _memberRow(ShopMember member) => _MemberRow(
    key: ValueKey('staff-${member.userId}'),
    member: member,
    you: member.userId == CloudService.instance.state.value.user?.id,
    onTap: _isOwner && !member.isOwner && !_busy
        ? () => _open(_StaffMemberPage(member: member))
        : null,
  );
}

class _StaffHero extends StatelessWidget {
  final int people;
  final int waiting;
  final VoidCallback? onAdd;

  const _StaffHero({
    required this.people,
    required this.waiting,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.brandGold,
        borderRadius: AppRadius.heroRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.staffPeople(people),
                      style: AppText.title1.copyWith(
                        color: AppColors.onHero,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      waiting > 0
                          ? l10n.staffWaitingCount(waiting)
                          : l10n.staffHeroHint,
                      style: AppText.subheadline.copyWith(
                        color: AppColors.onHeroMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (!AppText.isLarge(context)) ...[
                const SizedBox(width: AppSpacing.md),
                const AppPicture(AppPictures.staff, size: 76),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            key: const ValueKey('staff-add'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink900,
              foregroundColor: AppColors.onAccent,
            ),
            onPressed: onAdd,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(l10n.bannerStaffAction),
          ),
        ],
      ),
    );
  }
}

class _StaffHeading extends StatelessWidget {
  final String text;

  const _StaffHeading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.xs,
      AppSpacing.xl,
      AppSpacing.xs,
      AppSpacing.sm,
    ),
    child: Semantics(header: true, child: Text(text, style: AppText.headline)),
  );
}

/// One card with a hairline between its rows.
class _StaffGroup extends StatelessWidget {
  final List<Widget> rows;

  const _StaffGroup(this.rows);

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    // Rows paint their ripple on the nearest Material.
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 72,
                color: AppColors.separatorOf(context),
              ),
            row,
          ],
        ],
      ),
    ),
  );
}

class _StaffInitials extends StatelessWidget {
  final String name;
  final double size;

  const _StaffInitials(this.name, {this.size = 44});

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.avatarTintOf(context, name),
        ),
        child: Text(
          words.isEmpty
              ? '?'
              : words
                    .take(2)
                    .map((w) => w.characters.first.toUpperCase())
                    .join(),
          textScaler: TextScaler.noScaling,
          style: AppText.subheadline.copyWith(
            color: AppColors.labelOf(context),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  final ShopMember member;
  final bool you;
  final VoidCallback? onTap;

  const _MemberRow({
    super.key,
    required this.member,
    required this.you,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppColors.secondaryLabelOf(context);
    final name = member.displayName;
    final pill = StatusPill(
      label: _storeRoleLabel(l10n, member.role),
      variant: switch (member.role) {
        'owner' => PillVariant.warning,
        'admin' => PillVariant.info,
        _ => PillVariant.neutral,
      },
    );
    final large = AppText.isLarge(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            _StaffInitials(name),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    you ? l10n.staffYou(name) : name,
                    style: AppText.subtitle,
                  ),
                  if (member.email != null && member.email != name)
                    Text(
                      member.email!,
                      style: AppText.footnote.copyWith(color: muted),
                    ),
                  if (large) ...[const SizedBox(height: AppSpacing.xs), pill],
                ],
              ),
            ),
            if (!large) ...[const SizedBox(width: AppSpacing.sm), pill],
            if (onTap != null) Icon(Icons.chevron_right_rounded, color: muted),
          ],
        ),
      ),
    );
  }
}

class _InviteRow extends StatelessWidget {
  final ShopInvite invite;
  final VoidCallback? onCancel;

  const _InviteRow({required this.invite, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sent = invite.createdAt;
    final large = AppText.isLarge(context);
    final cancel = TextButton(
      key: ValueKey('staff-cancel-${invite.id}'),
      onPressed: onCancel,
      child: Text(l10n.cancel),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.fillOf(context),
            ),
            child: const Icon(Icons.schedule_rounded, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invite.email, style: AppText.subtitle),
                Text(
                  [
                    _storeRoleLabel(l10n, invite.role),
                    if (sent != null) l10n.staffSent(_staffDay(context, sent)),
                  ].join(' · '),
                  style: AppText.footnote.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
                if (large) cancel,
              ],
            ),
          ),
          if (!large) cancel,
        ],
      ),
    );
  }
}

extension _ShopJobText on ShopJob {
  IconData get icon => switch (this) {
    ShopJob.billing => Icons.receipt_long_outlined,
    ShopJob.items => Icons.inventory_2_outlined,
    ShopJob.purchases => Icons.local_shipping_outlined,
    ShopJob.returns => Icons.assignment_return_outlined,
    ShopJob.expenses => Icons.payments_outlined,
    ShopJob.reports => Icons.bar_chart_rounded,
  };

  String title(AppLocalizations l10n) => switch (this) {
    ShopJob.billing => l10n.jobBilling,
    ShopJob.items => l10n.jobItems,
    ShopJob.purchases => l10n.jobPurchases,
    ShopJob.returns => l10n.jobReturns,
    ShopJob.expenses => l10n.expenses,
    ShopJob.reports => l10n.reports,
  };

  String hint(AppLocalizations l10n) => switch (this) {
    ShopJob.billing => l10n.jobBillingHint,
    ShopJob.items => l10n.jobItemsHint,
    ShopJob.purchases => l10n.jobPurchasesHint,
    ShopJob.returns => l10n.jobReturnsHint,
    ShopJob.expenses => l10n.jobExpensesHint,
    ShopJob.reports => l10n.jobReportsHint,
  };
}

/// Round yellow tick, or [off] when not allowed.
class _JobMark extends StatelessWidget {
  final bool on;
  final Widget off;

  const _JobMark({required this.on, required this.off});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 28,
    child: on
        ? const DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.brandGold,
            ),
            child: Icon(Icons.check_rounded, size: 18, color: AppColors.onHero),
          )
        : off,
  );
}

/// The six jobs, one tap each. Without [onChanged] it only shows them.
class _JobChecklist extends StatelessWidget {
  final String title;
  final List<ShopJob> shown;
  final Set<ShopJob> jobs;

  /// Under the list.
  final String note;
  final bool canAllowAll;
  final ValueChanged<Set<ShopJob>>? onChanged;

  const _JobChecklist({
    required this.title,
    this.shown = ShopJob.values,
    required this.jobs,
    required this.note,
    this.canAllowAll = true,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final change = onChanged;
    final allowAll = TextButton(
      key: const ValueKey('staff-allow-all'),
      onPressed: change == null || jobs.length == ShopJob.values.length
          ? null
          : () => change({...ShopJob.all}),
      child: Text(l10n.staffAllowAll),
    );
    final heading = Semantics(
      header: true,
      child: Text(title, style: AppText.headline),
    );
    final large = AppText.isLarge(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (large) ...[
          heading,
          if (canAllowAll)
            Align(alignment: AlignmentDirectional.centerStart, child: allowAll),
        ] else
          Row(
            children: [
              Expanded(child: heading),
              if (canAllowAll) allowAll,
            ],
          ),
        const SizedBox(height: AppSpacing.xs),
        AppCard(
          padding: EdgeInsets.zero,
          // Rows paint their ripple on the nearest Material.
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (final (i, job) in shown.indexed) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 52,
                      color: AppColors.separatorOf(context),
                    ),
                  _JobRow(
                    key: ValueKey('staff-job-${job.name}'),
                    job: job,
                    on: jobs.contains(job),
                    onTap: change == null
                        ? null
                        : () => change(
                            jobs.contains(job)
                                ? ({...jobs}..remove(job))
                                : {...jobs, job},
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          note,
          style: AppText.footnote.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
      ],
    );
  }
}

class _JobRow extends StatelessWidget {
  final ShopJob job;
  final bool on;
  final VoidCallback? onTap;

  const _JobRow({
    super.key,
    required this.job,
    required this.on,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MergeSemantics(
      child: Semantics(
        checked: on,
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(job.icon, size: 22),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job.title(l10n), style: AppText.subtitle),
                      Text(
                        job.hint(l10n),
                        style: AppText.footnote.copyWith(
                          color: AppColors.secondaryLabelOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                _JobMark(
                  on: on,
                  off: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.tertiaryLabelOf(context),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// People, or who can do what.
class _StaffTabs extends StatelessWidget {
  final bool jobs;
  final ValueChanged<bool> onChanged;

  const _StaffTabs({required this.jobs, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget tab(String key, String label, bool value) => Expanded(
      child: Semantics(
        button: true,
        selected: jobs == value,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: jobs == value
              ? AppColors.surfaceOf(context)
              : Colors.transparent,
          borderRadius: AppRadius.smRadius,
          child: InkWell(
            key: ValueKey(key),
            borderRadius: AppRadius.smRadius,
            onTap: () => onChanged(value),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppText.subheadline.copyWith(
                  color: AppColors.labelOf(context),
                  fontWeight: jobs == value ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.fillOf(context),
        borderRadius: AppRadius.mdRadius,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tab('staff-tab-people', l10n.staffTabPeople, false),
            tab('staff-tab-jobs', l10n.staffTabJobs, true),
          ],
        ),
      ),
    );
  }
}

/// Everyone but the owner in one table: a row for each job, a column for each
/// person. The job names stay in place while the people scroll sideways.
class _WhoCanTable extends StatelessWidget {
  final List<ShopMember> people;

  /// Null when this person may not change anyone.
  final ValueChanged<ShopMember>? onOpen;

  const _WhoCanTable({required this.people, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scaler = MediaQuery.textScalerOf(context);
    // Both halves are laid out apart, so their heights are fixed: room for a
    // job name on two lines, and for a one-line name under the initials.
    final rowHeight = math.max(48.0, scaler.scale(42));
    final headHeight = 36 + AppSpacing.xl + scaler.scale(18);
    final divider = Divider(height: 1, color: AppColors.separatorOf(context));
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: LayoutBuilder(
        builder: (context, box) {
          final names = math.min(scaler.scale(128), box.maxWidth * 0.46);
          final least = math.max(60.0, math.min(scaler.scale(60), 96.0));
          final width = math.max(
            least,
            (box.maxWidth - names) / math.max(1, people.length),
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: names,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: headHeight),
                    for (final job in ShopJob.values) ...[
                      divider,
                      Container(
                        height: rowHeight,
                        alignment: AlignmentDirectional.centerStart,
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.lg,
                        ),
                        // Read out with each person's mark instead.
                        child: ExcludeSemantics(
                          child: Text(
                            job.title(l10n),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.subheadline.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('staff-jobs-scroll'),
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final person in people)
                        SizedBox(
                          width: width,
                          child: _column(
                            context,
                            person,
                            headHeight,
                            rowHeight,
                            divider,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _column(
    BuildContext context,
    ShopMember person,
    double headHeight,
    double rowHeight,
    Widget divider,
  ) {
    final l10n = context.l10n;
    final open = onOpen;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: ValueKey('staff-column-${person.userId}'),
        onTap: open == null ? null : () => open(person),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: headHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _StaffInitials(person.displayName, size: 36),
                  const SizedBox(height: AppSpacing.xs),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: Text(
                      _firstName(person),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      semanticsLabel: person.displayName,
                      style: AppText.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (final job in ShopJob.values) ...[
              divider,
              SizedBox(
                height: rowHeight,
                child: Semantics(
                  label: job.title(l10n),
                  checked: person.jobs.contains(job),
                  child: Center(
                    child: _JobMark(
                      on: person.jobs.contains(job),
                      off: Icon(
                        Icons.remove_rounded,
                        size: 18,
                        color: AppColors.tertiaryLabelOf(context),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Imran" of Imran Khan; the part before the @ of an address.
String _firstName(ShopMember member) =>
    member.displayName.trim().split(RegExp(r'\s+')).first.split('@').first;

/// Asks before leaving a staff page with something still to save or send.
Future<bool> _leaveStaffPage(BuildContext context) => confirmLoss(
  context,
  title: context.l10n.askLeaveTitle,
  body: context.l10n.staffLeave,
  action: context.l10n.discard,
  keep: context.l10n.bsKeepEditing,
);

/// Invites one person by Gmail address. Returns a message once sent.
class _AddStaffPage extends StatefulWidget {
  /// Only the owner chooses the jobs; an admin's invite is for billing.
  final bool choose;

  const _AddStaffPage({required this.choose});

  @override
  State<_AddStaffPage> createState() => _AddStaffPageState();
}

class _AddStaffPageState extends State<_AddStaffPage> {
  final _email = TextEditingController();
  Set<ShopJob> _jobs = ShopJob.usual;
  bool _badEmail = false;
  bool _busy = false;
  String? _error;

  bool get _edited =>
      _email.text.trim().isNotEmpty || !setEquals(_jobs, ShopJob.usual);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _badEmail = true);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await CloudService.instance.inviteMember(email, 'staff', jobs: _jobs);
      if (!mounted) return;
      Navigator.pop(context, context.l10n.staffInvited(email));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _cleanCloudError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: !_busy && !_edited,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _busy) return;
        if (await _leaveStaffPage(context) && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(title: Text(l10n.bannerStaffAction)),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            TextField(
              key: const ValueKey('staff-email'),
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              onChanged: (_) => setState(() => _badEmail = false),
              decoration: InputDecoration(
                labelText: l10n.inviteEmailLabel,
                helperText: l10n.staffEmailHelp,
                helperMaxLines: 5,
                errorText: _badEmail ? l10n.inviteBadEmail : null,
                errorMaxLines: 3,
                prefixIcon: const Icon(Icons.mail_outline_rounded),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _JobChecklist(
              title: l10n.staffWhatCanDo,
              shown: widget.choose ? ShopJob.values : const [ShopJob.billing],
              jobs: _jobs,
              note: widget.choose
                  ? l10n.staffLookUp
                  : '${l10n.staffLookUp} ${l10n.staffOwnerAllows}',
              canAllowAll: widget.choose,
              onChanged: _busy || !widget.choose
                  ? null
                  : (jobs) => setState(() => _jobs = jobs),
            ),
          ],
        ),
        bottomNavigationBar: _StaffBottomBar(
          error: _error,
          child: FilledButton(
            key: const ValueKey('staff-send'),
            onPressed: _busy ? null : _send,
            child: Text(l10n.staffSend),
          ),
        ),
      ),
    );
  }
}

/// One person: what they may do, and removing them. For the owner only.
/// Returns a message once changed.
class _StaffMemberPage extends StatefulWidget {
  final ShopMember member;

  const _StaffMemberPage({required this.member});

  @override
  State<_StaffMemberPage> createState() => _StaffMemberPageState();
}

class _StaffMemberPageState extends State<_StaffMemberPage> {
  late Set<ShopJob> _jobs = widget.member.jobs;
  bool _busy = false;
  String? _error;

  bool get _isAdmin => widget.member.role == 'admin';
  bool get _edited => !_isAdmin && !setEquals(_jobs, widget.member.jobs);

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      Navigator.pop(context, done);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _cleanCloudError(error);
      });
    }
  }

  Future<void> _remove() async {
    final l10n = context.l10n;
    final name = widget.member.displayName;
    final sure = await confirmLoss(
      context,
      title: l10n.staffRemoveTitle(name),
      body: l10n.staffRemoveBody,
      action: l10n.staffRemoveAction,
    );
    if (!sure || !mounted) return;
    await _run(
      () => CloudService.instance.removeMember(widget.member.userId),
      l10n.staffRemoved(name),
    );
  }

  Future<void> _setRole(String role) async {
    final l10n = context.l10n;
    final name = widget.member.displayName;
    final admin = role == 'admin';
    final sure = await confirmLoss(
      context,
      title: admin
          ? l10n.staffMakeAdminTitle(name)
          : l10n.staffMakeStaffTitle(name),
      body: admin ? l10n.adminCanAll : l10n.staffMakeStaffBody,
      action: admin ? l10n.staffMakeAdmin : l10n.staffMakeStaff,
    );
    if (!sure || !mounted) return;
    await _run(
      () => CloudService.instance.changeMember(
        widget.member.userId,
        role: role,
        jobs: admin ? null : ShopJob.usual,
      ),
      l10n.staffRoleSaved(name, _storeRoleLabel(l10n, role)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final member = widget.member;
    final name = member.displayName;
    final joined = member.joinedAt;
    return PopScope(
      canPop: !_busy && !_edited,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _busy) return;
        if (await _leaveStaffPage(context) && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(title: Text(name)),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                _StaffInitials(name),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(member.email ?? name, style: AppText.subtitle),
                      if (joined != null)
                        Text(
                          l10n.staffJoined(_staffDay(context, joined)),
                          style: AppText.footnote.copyWith(
                            color: AppColors.secondaryLabelOf(context),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_isAdmin)
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.storeRoleAdmin, style: AppText.headline),
                    const SizedBox(height: AppSpacing.xs),
                    Text(l10n.adminCanAll, style: AppText.subheadline),
                    const SizedBox(height: AppSpacing.lg),
                    OutlinedButton(
                      key: const ValueKey('staff-make-staff'),
                      onPressed: _busy ? null : () => _setRole('staff'),
                      child: Text(l10n.staffMakeStaff),
                    ),
                  ],
                ),
              )
            else
              _JobChecklist(
                title: l10n.staffPersonCan(_firstName(member)),
                jobs: _jobs,
                note: l10n.staffLookUp,
                onChanged: _busy
                    ? null
                    : (jobs) => setState(() => _jobs = jobs),
              ),
            const SizedBox(height: AppSpacing.xl),
            if (!_isAdmin)
              TextButton(
                key: const ValueKey('staff-make-admin'),
                onPressed: _busy || _edited ? null : () => _setRole('admin'),
                child: Text(l10n.staffMakeAdmin),
              ),
            TextButton.icon(
              key: const ValueKey('staff-remove'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.dangerOf(context),
              ),
              onPressed: _busy ? null : _remove,
              icon: const Icon(Icons.person_remove_outlined),
              label: Text(l10n.staffRemoveAction),
            ),
          ],
        ),
        bottomNavigationBar: !_edited && _error == null
            ? null
            : _StaffBottomBar(
                error: _error,
                child: FilledButton(
                  key: const ValueKey('staff-save'),
                  onPressed: _busy || !_edited
                      ? null
                      : () => _run(
                          () => CloudService.instance.changeMember(
                            member.userId,
                            jobs: _jobs,
                          ),
                          l10n.staffJobsSaved(name),
                        ),
                  child: Text(l10n.save),
                ),
              ),
      ),
    );
  }
}

/// The main button, with what went wrong above it, clear of the keyboard.
class _StaffBottomBar extends StatelessWidget {
  final String? error;
  final Widget child;

  const _StaffBottomBar({required this.error, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      minimum: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            _CloudStatusMessage(text: error!, isError: true),
            const SizedBox(height: AppSpacing.md),
          ],
          child,
        ],
      ),
    ),
  );
}
