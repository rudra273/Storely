part of '../store_screen.dart';

class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel({required this.title});

  @override
  Widget build(BuildContext context) {
    // Sentence case at footnote size, inset to line up with the card text.
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.lg),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: AppText.footnote.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
      ),
    );
  }
}

/// Team members is its own row, shown only to a shop's owners and admins.
bool _showsMembers(CloudState state) =>
    state.isConfigured &&
    state.isSignedIn &&
    state.membership == CloudMembership.member &&
    state.isAdmin;

String _storeRoleLabel(AppLocalizations l10n, String role) => switch (role) {
  'owner' => l10n.storeRoleOwner,
  'admin' => l10n.storeRoleAdmin,
  'staff' => l10n.storeRoleStaff,
  _ => role,
};

/// The single "Account" row: who is signed in and how sync is doing. It opens
/// the cloud sheet, which holds sign in, sync status, premium and sign out.
class _AccountRow extends StatelessWidget {
  final VoidCallback onTap;

  const _AccountRow({required this.onTap});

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
        final status = SyncStatus.instance;
        final signedIn = state.isConfigured && state.isSignedIn;
        final email = state.user?.email;

        final lastSync = state.lastSyncedAt?.toLocal();
        final String syncLine;
        if (!signedIn) {
          syncLine = l10n.storeSignInHint;
        } else if (state.isSyncing) {
          syncLine = l10n.storeSyncing;
        } else if (lastSync != null) {
          final time = MaterialLocalizations.of(
            context,
          ).formatTimeOfDay(TimeOfDay.fromDateTime(lastSync));
          syncLine = [
            l10n.storeSyncLast(time),
            if (status.pendingTotal > 0)
              l10n.storeSyncPending(status.pendingTotal),
          ].join(' · ');
        } else {
          syncLine = l10n.storeSyncNow;
        }

        final StatusPill? attention;
        if (signedIn && state.error != null) {
          attention = StatusPill(
            label: l10n.storeSyncFailedShort,
            variant: PillVariant.out,
          );
        } else if (signedIn && status.conflicts.isNotEmpty) {
          attention = StatusPill(
            label: l10n.storeSyncConflicts(status.conflicts.length),
            variant: PillVariant.warning,
          );
        } else {
          attention = null;
        }

        return _SettingsRow(
          key: const ValueKey('store-account'),
          title: signedIn && email != null ? email : l10n.storeSignIn,
          subtitle: syncLine,
          attention: attention,
          icon: signedIn
              ? Icons.cloud_done_outlined
              : Icons.person_outline_rounded,
          onTap: onTap,
        );
      },
    );
  }
}
