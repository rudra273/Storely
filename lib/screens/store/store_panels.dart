part of '../store_screen.dart';

class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: AppText.label.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
      ),
    );
  }
}

/// Team members is its own row, shown to a shop's owners and admins. Before
/// the shop is on the cloud (no Premium yet) it explains that staff need
/// Premium (the Premium pop-up, staff context).
bool _showsMembers(CloudState state) =>
    state.isConfigured && state.isSignedIn && state.isAdmin;

/// True when the Members sheet can load: the shop is on the cloud.
bool _membersOnCloud(CloudState state) =>
    state.membership == CloudMembership.member;

String _storeRoleLabel(AppLocalizations l10n, String role) => switch (role) {
  'owner' => l10n.storeRoleOwner,
  'admin' => l10n.storeRoleAdmin,
  'staff' => l10n.storeRoleStaff,
  _ => role,
};

/// The single "Account" row: who is signed in and how sync is doing. It opens
/// the cloud sheet, which holds sign in, sync status, premium and sign out.
