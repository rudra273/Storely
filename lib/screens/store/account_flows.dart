part of '../store_screen.dart';

// More → Account: log out and remove data (copy ids S2–S5 and R1 from
// docs/account-switching-plan.md §5; no Switch account, decided 18 Dec 2026).
// The logic is CloudService's: signOut, localAccountDataSummary,
// removeLocalAccountData. signOut(confirmLock:) and removeLocalAccountData
// ask for the App Lock themselves, so the UI never prompts for it again.

/// Account card (who, status, Log out) and the separate Remove card.
class _AccountSection extends StatefulWidget {
  final VoidCallback onOpenSync;
  final VoidCallback onPremium;

  const _AccountSection({required this.onOpenSync, required this.onPremium});

  @override
  State<_AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<_AccountSection> {
  bool _online = true;

  @override
  void initState() {
    super.initState();
    _checkOnline();
    // Sync state changes when the connection comes and goes.
    CloudService.instance.state.addListener(_checkOnline);
  }

  Future<void> _checkOnline() async {
    try {
      final results = await Connectivity().checkConnectivity();
      final online = !results.contains(ConnectivityResult.none);
      if (mounted && online != _online) setState(() => _online = online);
    } catch (_) {
      // No connectivity plugin (tests): keep the last known value.
    }
  }

  @override
  void dispose() {
    CloudService.instance.state.removeListener(_checkOnline);
    super.dispose();
  }

  void _openOwnedElsewhere() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ShopOwnedElsewhereScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        CloudService.instance.state,
        SyncStatus.instance,
      ]),
      builder: (context, _) {
        final state = CloudService.instance.state.value;
        final l10n = context.l10n;
        final signedIn = state.isConfigured && state.isSignedIn;
        final email = state.user?.email ?? '';
        if (!signedIn) {
          return _AccountCard(
            children: [
              _AccountActionRow(
                key: const ValueKey('store-account'),
                icon: Icons.person_outline_rounded,
                title: l10n.storeSignIn,
                subtitle: l10n.storeSignInHint,
                onTap: widget.onOpenSync,
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AccountCard(
              children: [
                _AccountWhoRow(
                  email: email,
                  status: _status(context, state),
                  onTap: state.shopOwnedElsewhere
                      ? _openOwnedElsewhere
                      : widget.onOpenSync,
                ),
                _AccountActionRow(
                  key: const ValueKey('account-sign-out'),
                  icon: Icons.logout_rounded,
                  title: l10n.accSignOut,
                  subtitle: l10n.accSignOutSub,
                  onTap: () => startSignOut(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _AccountCard(
              children: [
                _AccountActionRow(
                  key: const ValueKey('account-remove'),
                  icon: Icons.delete_outline_rounded,
                  title: l10n.accRemove,
                  subtitle: l10n.accRemoveSub,
                  danger: true,
                  onTap: () => startRemoveAccountData(
                    context,
                    onPremium: widget.onPremium,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  _AccountStatus _status(BuildContext context, CloudState state) {
    final l10n = context.l10n;
    if (state.shopOwnedElsewhere) {
      return _AccountStatus(l10n.shopOwnedElsewhereRow, _StatusTone.danger);
    }
    if (state.isSyncing) {
      return _AccountStatus(l10n.storeSyncing, _StatusTone.muted);
    }
    if (!_online) return _AccountStatus(l10n.accOffline, _StatusTone.muted);
    if (state.error != null) {
      return _AccountStatus(l10n.storeSyncFailedShort, _StatusTone.danger);
    }
    final pending = SyncStatus.instance.pendingTotal - state.heldRecords;
    if (pending > 0) {
      return _AccountStatus(l10n.accPending(pending), _StatusTone.warning);
    }
    final last = state.lastSyncedAt?.toLocal();
    if (last == null) {
      return _AccountStatus(l10n.storeSyncNow, _StatusTone.muted);
    }
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(last));
    return _AccountStatus(l10n.accSynced(time), _StatusTone.success);
  }
}

enum _StatusTone { success, warning, muted, danger }

class _AccountStatus {
  final String text;
  final _StatusTone tone;
  const _AccountStatus(this.text, this.tone);
}

/// White card on the canvas holding rows split by hairlines.
class _AccountCard extends StatelessWidget {
  final List<Widget> children;

  const _AccountCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.cardBorderOf(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 72,
                color: AppColors.separatorOf(context),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Who is signed in: initial, email, and a status line with a dot.
class _AccountWhoRow extends StatelessWidget {
  final String email;
  final _AccountStatus status;
  final VoidCallback onTap;

  const _AccountWhoRow({
    required this.email,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = switch (status.tone) {
      _StatusTone.success => AppColors.successOf(context),
      _StatusTone.warning => AppColors.warningOf(context),
      _StatusTone.danger => AppColors.dangerOf(context),
      _StatusTone.muted => AppColors.tertiaryLabelOf(context),
    };
    return InkWell(
      key: const ValueKey('store-account'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.yellow500,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  email.isEmpty ? '?' : email.characters.first.toUpperCase(),
                  textScaler: TextScaler.noScaling,
                  style: AppText.headline.copyWith(
                    color: AppColors.ink900,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      email,
                      style: AppText.body.copyWith(
                        color: AppColors.labelOf(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 4, right: 6),
                          child: status.tone == _StatusTone.danger
                              ? Icon(
                                  Icons.error_outline_rounded,
                                  size: 14,
                                  color: color,
                                )
                              : Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                        ),
                        Expanded(
                          child: Text(
                            status.text,
                            key: const ValueKey('account-status'),
                            style: AppText.footnote.copyWith(
                              color: status.tone == _StatusTone.muted
                                  ? AppColors.secondaryLabelOf(context)
                                  : color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.tertiaryLabelOf(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool danger;
  final VoidCallback onTap;

  const _AccountActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final coral = AppColors.dangerOf(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: danger
                      ? AppColors.dangerSoftOf(context)
                      : AppColors.fillOf(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: danger ? coral : AppColors.labelOf(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body.copyWith(
                        color: danger ? coral : AppColors.labelOf(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: AppText.footnote.copyWith(
                        color: AppColors.secondaryLabelOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- sheets

enum _AccButtonStyle { yellow, tonal, ink, danger, outlined, text }

/// Full-width sheet button (48 dp+). Yellow goes forward; ink signs out;
/// red-filled is only the final Remove.
class _AccButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final _AccButtonStyle style;
  final VoidCallback? onPressed;

  const _AccButton({
    super.key,
    required this.label,
    required this.style,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final (Color? bg, Color fg, BorderSide? side) = switch (style) {
      _AccButtonStyle.yellow => (AppColors.yellow500, AppColors.ink900, null),
      _AccButtonStyle.tonal => (
        AppColors.fillOf(context),
        AppColors.labelOf(context),
        null,
      ),
      _AccButtonStyle.ink => (
        AppColors.labelOf(context),
        AppColors.surfaceOf(context),
        null,
      ),
      _AccButtonStyle.danger => (
        AppColors.dangerOf(context),
        Colors.white,
        null,
      ),
      _AccButtonStyle.outlined => (
        null,
        AppColors.labelOf(context),
        BorderSide(color: AppColors.cardBorderOf(context), width: 1.5),
      ),
      _AccButtonStyle.text => (null, AppColors.labelOf(context), null),
    };
    final child = Text(label, textAlign: TextAlign.center);
    final buttonStyle = TextButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: fg,
      disabledBackgroundColor: bg?.withValues(alpha: 0.4),
      disabledForegroundColor: fg.withValues(alpha: 0.6),
      minimumSize: const Size.fromHeight(52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: side ?? BorderSide.none,
      ),
      textStyle: AppText.headline.copyWith(fontWeight: FontWeight.w700),
    );
    return icon == null
        ? TextButton(style: buttonStyle, onPressed: onPressed, child: child)
        : TextButton.icon(
            style: buttonStyle,
            onPressed: onPressed,
            icon: Icon(icon, size: 20),
            label: child,
          );
  }
}

/// Shared sheet frame: tinted icon tile + title, scrolling body, and the
/// buttons stacked in a sticky footer (they survive 200 % text).
class _AccountSheetFrame extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final Color iconColor;
  final String title;
  final List<Widget> body;
  final List<Widget> buttons;

  const _AccountSheetFrame({
    required this.icon,
    required this.tint,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.buttons,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 22, color: iconColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: AppText.title3.copyWith(
                          color: AppColors.labelOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ...body,
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < buttons.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  buttons[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

enum _SummaryIcon { pending, held, offline, safe }

/// The summary box: paper fill, line border, one line per fact.
class _SummaryBox extends StatelessWidget {
  final List<(_SummaryIcon, String)> lines;

  const _SummaryBox({required this.lines});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('account-summary'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  switch (lines[i].$1) {
                    _SummaryIcon.pending => Icons.cloud_upload_outlined,
                    _SummaryIcon.held => Icons.error_outline_rounded,
                    _SummaryIcon.offline => Icons.cloud_off_rounded,
                    _SummaryIcon.safe => Icons.verified_user_outlined,
                  },
                  size: 20,
                  color: switch (lines[i].$1) {
                    _SummaryIcon.pending ||
                    _SummaryIcon.held => AppColors.warningOf(context),
                    _SummaryIcon.offline => AppColors.secondaryLabelOf(context),
                    _SummaryIcon.safe => AppColors.successOf(context),
                  },
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    lines[i].$2,
                    style: AppText.subheadline.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

List<(_SummaryIcon, String)> _summaryLines(
  AppLocalizations l10n,
  LocalAccountData data, {
  String? safe,
}) => [
  if (data.unsyncedTotal > 0)
    (
      _SummaryIcon.pending,
      l10n.accPendingLine(data.unsyncedTotal, data.activeShopName),
    ),
  if (data.hasHeldBack)
    (_SummaryIcon.held, l10n.accHeldLine(data.heldProducts + data.heldBills)),
  if (!data.online) (_SummaryIcon.offline, l10n.accOfflineLine),
  if (safe != null) (_SummaryIcon.safe, safe),
];

Future<T?> _showAccountSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool dismissible = true,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: dismissible,
  isDismissible: dismissible,
  enableDrag: dismissible,
  backgroundColor: AppColors.surfaceOf(context),
  builder: builder,
);

/// Log out (S2). Loads the summary (it syncs first when online). When
/// nothing would stay behind it logs out at once; otherwise it shows what
/// stays on this phone and asks first (with the phone's lock, when App Lock
/// is on).
///
/// The sheet does the log-out itself. Logging out closes every screen of the
/// business, this sheet included, so it closes itself only if it is still
/// open: popping a second time would pop the login screen.
class _LogOutSheet extends StatefulWidget {
  const _LogOutSheet();

  @override
  State<_LogOutSheet> createState() => _LogOutSheetState();
}

class _LogOutSheetState extends State<_LogOutSheet> {
  LocalAccountData? _data;
  bool _loaded = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    LocalAccountData? data;
    try {
      data = await CloudService.instance.localAccountDataSummary();
    } catch (_) {
      // Could not count: ask anyway, with the lock, rather than guess.
      data = null;
    }
    if (!mounted) return;
    final nothingLeft =
        data != null &&
        data.unsyncedTotal == 0 &&
        !data.hasHeldBack &&
        data.online;
    setState(() {
      _data = data;
      _loaded = true;
    });
    if (nothingLeft) await _logOut();
  }

  Future<void> _logOut() async {
    if (_busy) return;
    final data = _data;
    final route = ModalRoute.of(context);
    setState(() => _busy = true);
    var loggedOut = false;
    try {
      loggedOut = await CloudService.instance.signOut(
        confirmLock: data == null || data.unsyncedTotal > 0 || data.hasHeldBack,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
    if (!loggedOut) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final data = _data;
    final quiet =
        data != null &&
        data.unsyncedTotal == 0 &&
        !data.hasHeldBack &&
        data.online;
    if (!_loaded || (_busy && quiet)) {
      return SizedBox(
        height: 160,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              if (_busy) ...[
                const SizedBox(height: AppSpacing.md),
                Text(l10n.accSigningOut),
              ],
            ],
          ),
        ),
      );
    }
    return _AccountSheetFrame(
      icon: Icons.logout_rounded,
      tint: AppColors.fillOf(context),
      iconColor: AppColors.labelOf(context),
      title: l10n.accS2Title,
      body: [
        _SummaryBox(
          lines: data == null
              ? [(_SummaryIcon.safe, l10n.accS2Safe)]
              : _summaryLines(l10n, data, safe: l10n.accS2Safe),
        ),
      ],
      buttons: [
        _AccButton(
          key: const ValueKey('account-leave-confirm'),
          label: _busy ? l10n.accSigningOut : l10n.accSignOut,
          style: _AccButtonStyle.ink,
          onPressed: _busy ? null : _logOut,
        ),
        _AccButton(
          label: l10n.cancel,
          style: _AccButtonStyle.tonal,
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
      ],
    );
  }
}

/// More → Log out.
Future<void> startSignOut(BuildContext context) =>
    _showAccountSheet<void>(context, (_) => const _LogOutSheet());

// ------------------------------------------------------------- remove data

/// Remove this account's data: S3 (sync first) or S4 (held records) when
/// needed, then the final S5. The App Lock is asked inside
/// removeLocalAccountData.
Future<void> startRemoveAccountData(
  BuildContext context, {
  required VoidCallback onPremium,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final cloud = CloudService.instance;
  var data = await _showAccountSheet<LocalAccountData>(
    context,
    (_) => const _SummaryLoader(),
  );
  while (data != null) {
    if (!context.mounted) return;
    final needsSync = !data.online || !data.synced || data.unsyncedTotal > 0;
    if (needsSync) {
      await _showAccountSheet<void>(
        context,
        (_) => _SyncFirstSheet(data: data!, messenger: messenger),
      );
      return;
    }
    if (data.hasHeldBack && !BackupService.savedThisSession) {
      final go = await _showAccountSheet<bool>(
        context,
        (_) => _HeldRecordsSheet(data: data!, onPremium: onPremium),
      );
      if (go != true) return;
    }
    if (!context.mounted) return;
    final confirmed = await _showAccountSheet<bool>(
      context,
      (_) => _FinalRemoveSheet(email: data!.email),
    );
    if (confirmed != true) return;
    final result = await cloud.removeLocalAccountData(
      allowHeldLoss: data.hasHeldBack,
    );
    switch (result) {
      case RemoveLocalDataResult.removed:
      case RemoveLocalDataResult.signedOut:
        messenger.showSnackBar(SnackBar(content: Text(l10n.accRemovedToast)));
        return;
      case RemoveLocalDataResult.lockRefused:
        return;
      case RemoveLocalDataResult.unsynced:
      case RemoveLocalDataResult.offline:
      case RemoveLocalDataResult.syncFailed:
      case RemoveLocalDataResult.heldBack:
      case RemoveLocalDataResult.backupNeeded:
        // Something changed since the summary: look again.
        if (!context.mounted) return;
        data = await cloud.localAccountDataSummary(syncFirst: false);
    }
  }
}

/// Loads the summary (syncing first when online) and pops it.
class _SummaryLoader extends StatefulWidget {
  const _SummaryLoader();

  @override
  State<_SummaryLoader> createState() => _SummaryLoaderState();
}

class _SummaryLoaderState extends State<_SummaryLoader> {
  @override
  void initState() {
    super.initState();
    CloudService.instance.localAccountDataSummary().then((data) {
      if (mounted) Navigator.pop(context, data);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 160,
    child: Center(child: CircularProgressIndicator()),
  );
}

/// S3: changes have not reached the cloud (or offline / the sync failed).
class _SyncFirstSheet extends StatefulWidget {
  final LocalAccountData data;
  final ScaffoldMessengerState messenger;

  const _SyncFirstSheet({required this.data, required this.messenger});

  @override
  State<_SyncFirstSheet> createState() => _SyncFirstSheetState();
}

class _SyncFirstSheetState extends State<_SyncFirstSheet> {
  bool _syncing = false;

  Future<void> _syncNow() async {
    setState(() => _syncing = true);
    final l10n = context.l10n;
    await CloudService.instance.syncNow(reason: 'Before removing data');
    final after = await CloudService.instance.localAccountDataSummary(
      syncFirst: false,
    );
    if (!mounted) return;
    Navigator.pop(context);
    if (after.unsyncedTotal == 0 && after.synced) {
      widget.messenger.showSnackBar(SnackBar(content: Text(l10n.accAllSynced)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final data = widget.data;
    final lead = !data.online
        ? l10n.accS3Offline
        : data.unsyncedTotal > 0
        ? l10n.accS3Pending(data.unsyncedTotal)
        : l10n.accS3Failed;
    return _AccountSheetFrame(
      icon: Icons.cloud_upload_outlined,
      tint: AppColors.warningSoftOf(context),
      iconColor: AppColors.warningOf(context),
      title: l10n.accS3Title,
      body: [
        Text(
          '$lead ${l10n.accS3Tail}',
          style: AppText.body.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
      ],
      buttons: [
        _AccButton(
          key: const ValueKey('account-sync-now'),
          label: _syncing ? l10n.storeSyncing : l10n.accSyncNow,
          icon: Icons.sync_rounded,
          style: _AccButtonStyle.yellow,
          onPressed: data.online && !_syncing ? _syncNow : null,
        ),
        _AccButton(
          label: l10n.close,
          style: _AccButtonStyle.tonal,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}

/// S4: free-plan records that exist only on this phone. After a backup it
/// becomes "Backup saved" with Remove anyway (pops true).
class _HeldRecordsSheet extends StatefulWidget {
  final LocalAccountData data;
  final VoidCallback onPremium;

  const _HeldRecordsSheet({required this.data, required this.onPremium});

  @override
  State<_HeldRecordsSheet> createState() => _HeldRecordsSheetState();
}

class _HeldRecordsSheetState extends State<_HeldRecordsSheet> {
  bool _backingUp = false;

  Future<void> _backup() async {
    setState(() => _backingUp = true);
    try {
      await BackupService.shareBackup();
    } finally {
      if (mounted) setState(() => _backingUp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (BackupService.savedThisSession) {
      return _AccountSheetFrame(
        icon: Icons.check_rounded,
        tint: AppColors.successSoftOf(context),
        iconColor: AppColors.successOf(context),
        title: l10n.accBackupSavedTitle,
        body: [
          Text(
            l10n.accBackupSavedBody,
            style: AppText.body.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
        ],
        buttons: [
          _AccButton(
            key: const ValueKey('account-remove-anyway'),
            label: l10n.accRemoveAnyway,
            style: _AccButtonStyle.danger,
            onPressed: () => Navigator.pop(context, true),
          ),
          _AccButton(
            label: l10n.cancel,
            style: _AccButtonStyle.tonal,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      );
    }
    final held = widget.data.heldProducts + widget.data.heldBills;
    return _AccountSheetFrame(
      icon: Icons.error_outline_rounded,
      tint: AppColors.warningSoftOf(context),
      iconColor: AppColors.warningOf(context),
      title: l10n.accS4Title,
      body: [
        Text(
          l10n.accS4Body(held),
          style: AppText.body.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
      ],
      buttons: [
        _AccButton(
          key: const ValueKey('account-backup'),
          label: l10n.accBackupFile,
          icon: Icons.description_outlined,
          style: _AccButtonStyle.yellow,
          onPressed: _backingUp ? null : _backup,
        ),
        _AccButton(
          label: l10n.accGetPremium,
          icon: Icons.workspace_premium_outlined,
          style: _AccButtonStyle.tonal,
          onPressed: () {
            Navigator.pop(context, false);
            widget.onPremium();
          },
        ),
        _AccButton(
          label: l10n.cancel,
          style: _AccButtonStyle.text,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}

/// S5: the final confirm, the only red-filled button in the app.
class _FinalRemoveSheet extends StatelessWidget {
  final String email;

  const _FinalRemoveSheet({required this.email});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _AccountSheetFrame(
      icon: Icons.delete_outline_rounded,
      tint: AppColors.dangerSoftOf(context),
      iconColor: AppColors.dangerOf(context),
      title: l10n.accS5Title,
      body: [
        Text(
          l10n.accS5Body(email),
          style: AppText.body.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
      ],
      buttons: [
        _AccButton(
          key: const ValueKey('account-remove-confirm'),
          label: l10n.accRemoveBtn,
          icon: Icons.delete_outline_rounded,
          style: _AccButtonStyle.danger,
          onPressed: () => Navigator.pop(context, true),
        ),
        _AccButton(
          label: l10n.cancel,
          style: _AccButtonStyle.tonal,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- R1

/// R1: this phone's shop belongs to a different account. Names only the shop
/// stored on the phone and the signed-in email, never the owner.
class ShopOwnedElsewhereScreen extends StatefulWidget {
  const ShopOwnedElsewhereScreen({super.key});

  @override
  State<ShopOwnedElsewhereScreen> createState() =>
      _ShopOwnedElsewhereScreenState();
}

class _ShopOwnedElsewhereScreenState extends State<ShopOwnedElsewhereScreen> {
  bool _busy = false;

  Future<void> _startNewShop() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final email = CloudService.instance.state.value.user?.email ?? '';
    setState(() => _busy = true);
    try {
      await CloudService.instance.startNewShopForThisAccount();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      messenger.showSnackBar(SnackBar(content: Text(l10n.accR1NewDone(email))));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  /// The owner logs in after this account logs out.
  Future<void> _logOutForOwner() async {
    final navigator = Navigator.of(context, rootNavigator: true);
    navigator.popUntil((route) => route.isFirst);
    // This screen is gone now; the overlay lives below the navigator.
    final below = navigator.overlay?.context;
    if (below != null && below.mounted) await startSignOut(below);
  }

  Future<void> _backup() async {
    setState(() => _busy = true);
    try {
      await BackupService.shareBackup();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = CloudService.instance.state.value;
    final shop = state.ownedElsewhereShopName ?? '';
    final email = state.user?.email ?? '';
    final muted = AppColors.secondaryLabelOf(context);
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.dangerSoftOf(context),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.storefront_outlined,
                  size: 30,
                  color: AppColors.dangerOf(context),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.shopOwnedElsewhereTitle,
              style: AppText.title2.copyWith(
                color: AppColors.labelOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.accR1Body(shop, email),
              style: AppText.body.copyWith(color: muted),
            ),
            const SizedBox(height: AppSpacing.lg),
            _SummaryBox(
              lines: [
                (_SummaryIcon.safe, l10n.accR1Safe),
                (_SummaryIcon.offline, l10n.accR1Paused),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _AccButton(
              key: const ValueKey('r1-new-shop'),
              label: l10n.accR1New,
              icon: Icons.add_rounded,
              style: _AccButtonStyle.yellow,
              onPressed: _busy ? null : _startNewShop,
            ),
            const SizedBox(height: AppSpacing.sm),
            _AccButton(
              key: const ValueKey('r1-owner'),
              label: l10n.accR1Owner,
              icon: Icons.logout_rounded,
              style: _AccButtonStyle.tonal,
              onPressed: _busy ? null : _logOutForOwner,
            ),
            const SizedBox(height: AppSpacing.sm),
            _AccButton(
              key: const ValueKey('r1-backup'),
              label: l10n.accBackupFile,
              icon: Icons.description_outlined,
              style: _AccButtonStyle.outlined,
              onPressed: _busy ? null : _backup,
            ),
            const SizedBox(height: 14),
            Text(
              l10n.accR1Foot(email, shop),
              style: AppText.footnote.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}
