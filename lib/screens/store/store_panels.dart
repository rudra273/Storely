part of '../store_screen.dart';

class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(title.toUpperCase(), style: AppText.label);
  }
}

List<SettingsSearchTarget> _accountSettingsTargets(CloudState state) => [
  state.isSignedIn ? SettingsSearchTarget.account : SettingsSearchTarget.signIn,
  SettingsSearchTarget.cloudSync,
  if (state.isConfigured &&
      state.isSignedIn &&
      state.membership == CloudMembership.member &&
      state.isAdmin)
    SettingsSearchTarget.members,
];

String _storeRoleLabel(AppLocalizations l10n, String role) => switch (role) {
  'owner' => l10n.storeRoleOwner,
  'admin' => l10n.storeRoleAdmin,
  'staff' => l10n.storeRoleStaff,
  _ => role,
};

/// The "Account" settings section: sign-in, cloud backup/sync, and (for
/// owners/admins) team members — rendered as standard [_StoreActionRow]s so it
/// matches the rest of the Store screen instead of a one-off panel.
class _AccountSection extends StatelessWidget {
  final String query;
  final VoidCallback onSetup;
  final VoidCallback onSyncStatus;
  final VoidCallback onMembers;

  const _AccountSection({
    this.query = '',
    required this.onSetup,
    required this.onSyncStatus,
    required this.onMembers,
  });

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
        final email = state.user?.email;
        final role = state.shopRole;
        final accountSubtitle = email == null
            ? l10n.storeSignInHint
            : [
                email,
                if (role != null && role.isNotEmpty)
                  _storeRoleLabel(l10n, role),
              ].join(' • ');

        final lastSync = state.lastSyncedAt?.toLocal();
        final String syncSubtitle;
        if (state.error != null) {
          syncSubtitle = l10n.storeSyncFailed;
        } else if (state.isSyncing) {
          syncSubtitle = l10n.storeSyncing;
        } else if (!state.isConfigured || !state.isSignedIn) {
          syncSubtitle = l10n.storeSyncSignIn;
        } else if (lastSync != null) {
          final status = SyncStatus.instance;
          final time = MaterialLocalizations.of(
            context,
          ).formatTimeOfDay(TimeOfDay.fromDateTime(lastSync));
          syncSubtitle = [
            l10n.storeSyncLast(time),
            if (status.pendingTotal > 0)
              l10n.storeSyncPending(status.pendingTotal),
            if (status.conflicts.isNotEmpty)
              l10n.storeSyncConflicts(status.conflicts.length),
          ].join(' · ');
        } else {
          syncSubtitle = l10n.storeSyncNow;
        }
        final canSync =
            state.isConfigured && state.isSignedIn && !state.isSyncing;

        final targets = _accountSettingsTargets(
          state,
        ).where((target) => matchesSettingsSearch(query, target));
        return Column(
          children: [
            for (final target in targets)
              Padding(
                padding: EdgeInsets.only(
                  top: target == targets.first ? 0 : AppSpacing.sm,
                ),
                child: switch (target) {
                  SettingsSearchTarget.cloudSync => _StoreActionRow(
                    title: target.title(l10n),
                    subtitle: syncSubtitle,
                    icon: Icons.cloud_sync_outlined,
                    onTap: canSync ? onSyncStatus : onSetup,
                  ),
                  SettingsSearchTarget.members => _StoreActionRow(
                    title: target.title(l10n),
                    subtitle: l10n.storeMembersHint,
                    icon: Icons.group_outlined,
                    onTap: onMembers,
                  ),
                  _ => _StoreActionRow(
                    title: target.title(l10n),
                    subtitle: accountSubtitle,
                    icon: Icons.person_outline_rounded,
                    onTap: onSetup,
                  ),
                },
              ),
          ],
        );
      },
    );
  }
}
