part of '../store_screen.dart';

class _CloudSetupSheet extends StatefulWidget {
  const _CloudSetupSheet();

  @override
  State<_CloudSetupSheet> createState() => _CloudSetupSheetState();
}

/// Which section of the Cloud Sync sheet to show, derived from [CloudState].
enum _CloudStage {
  /// Not signed in. The app's Google login screen takes over from here.
  signedOut,

  /// Signed in but attached to no shop — prompt to register a shop.
  needsRegistration,

  /// Signed in, first sync found local data — upload-vs-fresh choice.
  firstSyncChoice,

  /// Signed in and a member of a cloud shop — show the account card.
  member,
}

class _CloudSetupSheetState extends State<_CloudSetupSheet> {
  bool _isBusy = false;
  String? _sheetError;
  String? _sheetMessage;

  _CloudStage _stageFor(CloudState state) {
    if (!state.isConfigured || !state.isSignedIn) {
      return _CloudStage.signedOut;
    }
    if (state.needsShopRegistration) return _CloudStage.needsRegistration;
    if (state.firstSyncChoicePending) return _CloudStage.firstSyncChoice;
    return _CloudStage.member;
  }

  Future<void> _run(
    Future<void> Function() action, {
    String? successMessage,
    VoidCallback? onSuccess,
  }) async {
    setState(() {
      _isBusy = true;
      _sheetError = null;
      _sheetMessage = null;
    });
    try {
      await action();
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _sheetMessage = successMessage;
      });
      onSuccess?.call();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _sheetError = _cleanCloudError(error);
      });
    }
  }

  /// Sign out goes through More's flow (S2 and the progress sheet); this
  /// sheet closes first so it is not left over the login screen.
  void _signOut() {
    final below = Navigator.of(context).overlay?.context;
    Navigator.of(context).pop();
    if (below != null && below.mounted) startSignOut(below);
  }

  /// Asks, confirms it is them (Google or password), then deletes the account.
  /// Signing out returns the app to the login screen.
  Future<void> _deleteAccount() async {
    final l10n = context.l10n;
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteAccountTitle),
        content: Text(l10n.deleteAccountBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('delete-account-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.dangerOf(ctx),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.deleteAccountConfirm),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    var deleted = false;
    await _run(() async {
      deleted = await CloudService.instance.deleteAccount(
        askPassword: () =>
            _askSecret(l10n.deleteAccountPassword, password: true),
        askCode: () => _askSecret(l10n.deleteAccountCode),
      );
    });
    if (deleted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.deleteAccountDone)));
    }
  }

  /// A one-field dialog for the password or a two-factor code.
  Future<String?> _askSecret(String title, {bool password = false}) async {
    if (!mounted) return null;
    return showDialog<String>(
      context: context,
      builder: (_) => _SecretDialog(title: title, password: password),
    );
  }

  Future<void> _chooseFirstSync(FirstSyncMode mode) => _run(
    () => CloudService.instance.chooseFirstSync(mode),
    successMessage: mode == FirstSyncMode.uploadExisting
        ? context.l10n.cloudUploading
        : context.l10n.cloudStartingFresh,
  );

  Future<void> _resyncExistingData() => _run(
    CloudService.instance.resyncExistingData,
    successMessage: context.l10n.cloudChecking,
  );

  Future<void> _moveShopHere() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.cloudMoveTitle),
        content: Text(context.l10n.cloudMoveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.cloudMoveHere),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      CloudService.instance.moveShopToThisPhone,
      successMessage: context.l10n.cloudMovedHere,
    );
  }

  void _openUpgrade() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PremiumRequestScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final isDark = AppColors.isDark(context);
    return ValueListenableBuilder<CloudState>(
      valueListenable: CloudService.instance.state,
      builder: (context, state, _) {
        final stage = _stageFor(state);
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: isDark
                    ? Border.all(color: AppColors.cardBorderOf(context))
                    : null,
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        height: 4,
                        width: 42,
                        decoration: BoxDecoration(
                          color: AppColors.separatorOf(context),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      context.l10n.cloudTitle,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _buildBanner(state),
                    const SizedBox(height: 16),
                    ..._buildStage(stage, state),
                    if (state.isSignedIn) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _isBusy ? null : _signOut,
                          icon: const Icon(Icons.logout_rounded),
                          label: Text(context.l10n.accSignOut),
                        ),
                      ),
                      TextButton.icon(
                        key: const ValueKey('delete-account'),
                        onPressed: _isBusy ? null : _deleteAccount,
                        icon: const Icon(
                          Icons.person_remove_outlined,
                          size: 18,
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.dangerOf(context),
                          minimumSize: const Size.fromHeight(
                            AppSpacing.minTouch,
                          ),
                        ),
                        label: Text(context.l10n.deleteAccount),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The status / error banner shown under the title for every stage.
  Widget _buildBanner(CloudState state) {
    if (_sheetError != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _CloudStatusMessage(text: _sheetError!, isError: true),
      );
    }
    if (_sheetMessage != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _CloudStatusMessage(text: _sheetMessage!),
      );
    }
    if (state.shopOwnedElsewhere) {
      // R1-row: instead of the endless "Sync failed".
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Material(
          color: AppColors.dangerSoftOf(context),
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('cloud-owned-elsewhere'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ShopOwnedElsewhereScreen(),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.dangerOf(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.l10n.shopOwnedElsewhereRow,
                        style: AppText.subheadline.copyWith(
                          color: AppColors.dangerOf(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.dangerOf(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (state.error != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _CloudStatusMessage(text: state.error!, isError: true),
      );
    }
    return const SizedBox.shrink();
  }

  List<Widget> _buildStage(_CloudStage stage, CloudState state) {
    switch (stage) {
      case _CloudStage.signedOut:
        return [Text(context.l10n.cloudSignedOutStage)];
      case _CloudStage.needsRegistration:
        return [
          _CloudAccountCard(state: state, compact: true),
          const SizedBox(height: 12),
          Text(context.l10n.cloudSettingUp),
        ];
      case _CloudStage.firstSyncChoice:
        return [
          _CloudAccountCard(state: state, compact: true),
          const SizedBox(height: 12),
          const _FirstSyncChoicePrompt(),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isBusy
                  ? null
                  : () => _chooseFirstSync(FirstSyncMode.uploadExisting),
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(context.l10n.cloudUploadExisting),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isBusy
                  ? null
                  : () => _chooseFirstSync(FirstSyncMode.startFresh),
              icon: const Icon(Icons.fiber_new_outlined),
              label: Text(context.l10n.cloudStartFreshNew),
            ),
          ),
        ];
      case _CloudStage.member:
        final canUpload =
            state.shopRole == 'owner' || state.shopRole == 'admin';
        final plan = state.plan;
        return [
          _CloudAccountCard(state: state, compact: false),
          if (state.deviceBlocked) ...[
            const SizedBox(height: AppSpacing.md),
            _OtherPhoneCard(
              busy: _isBusy,
              onMove: state.shopRole == 'owner' ? _moveShopHere : null,
              onUpgrade: _openUpgrade,
            ),
          ] else if (plan != null && plan.isFree) ...[
            const SizedBox(height: AppSpacing.md),
            _FreePlanCard(state: state, onUpgrade: _openUpgrade),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('cloud-sync-status'),
              onPressed: () => showSyncStatusSheet(context),
              icon: const Icon(Icons.cloud_sync_outlined),
              label: Text(context.l10n.storeSyncStatus),
            ),
          ),
          if (canUpload) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isBusy ? null : _resyncExistingData,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: Text(context.l10n.cloudUploadLocal),
              ),
            ),
          ],
        ];
    }
  }
}

class _FreePlanCard extends StatelessWidget {
  final CloudState state;
  final VoidCallback onUpgrade;

  const _FreePlanCard({required this.state, required this.onUpgrade});

  @override
  Widget build(BuildContext context) {
    final plan = state.plan!;
    final held = [
      if (state.heldProducts > 0)
        context.l10n.cloudItemsCount(state.heldProducts),
      if (state.heldBills > 0) context.l10n.cloudBillsCount(state.heldBills),
    ];
    return AppCard(
      key: const ValueKey('free-plan-card'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.l10n.bizPlanFree, style: AppText.headline),
              ),
              if (state.hasHeldBack)
                StatusPill(
                  label: context.l10n.cloudFull,
                  variant: PillVariant.warning,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _UsageLine(
            label: context.l10n.cloudItemsInCloud,
            used: plan.productsUsed,
            limit: plan.productLimit,
          ),
          const SizedBox(height: AppSpacing.sm),
          _UsageLine(
            label: context.l10n.cloudBillsInCloud,
            used: plan.billsUsed,
            limit: plan.billLimit,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            held.isEmpty
                ? context.l10n.cloudOnePhone
                : context.l10n.cloudNotBackedUp(
                    held.length == 2
                        ? context.l10n.cloudAnd(held[0], held[1])
                        : held.single,
                  ),
            style: AppText.footnote.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('free-plan-upgrade'),
              onPressed: onUpgrade,
              icon: const Icon(Icons.workspace_premium_outlined),
              label: Text(context.l10n.cloudUpgrade),
            ),
          ),
        ],
      ),
    );
  }
}

class _UsageLine extends StatelessWidget {
  final String label;
  final int used;
  final int? limit;

  const _UsageLine({required this.label, required this.used, this.limit});

  @override
  Widget build(BuildContext context) {
    final cap = limit;
    final full = cap != null && used >= cap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: AppText.subheadline)),
            Text(
              cap == null ? '$used' : '$used / $cap',
              style: AppText.subheadline.copyWith(
                fontFeatures: AppText.tabular,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        if (cap != null) ...[
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: AppRadius.pillRadius,
            child: LinearProgressIndicator(
              value: cap == 0 ? 1 : (used / cap).clamp(0, 1).toDouble(),
              minHeight: 6,
              backgroundColor: AppColors.fillOf(context),
              color: full
                  ? AppColors.warningOf(context)
                  : AppColors.accentOf(context),
            ),
          ),
        ],
      ],
    );
  }
}

/// Free plan: the shop syncs on another phone, so this one does not.
class _OtherPhoneCard extends StatelessWidget {
  final bool busy;
  final VoidCallback? onMove;
  final VoidCallback onUpgrade;

  const _OtherPhoneCard({
    required this.busy,
    required this.onMove,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const ValueKey('other-phone-card'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.cloudOtherPhoneTitle, style: AppText.headline),
          const SizedBox(height: AppSpacing.sm),
          Text(
            onMove == null
                ? context.l10n.cloudOtherPhoneStaff
                : context.l10n.cloudOtherPhoneOwner,
            style: AppText.footnote.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (onMove != null) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('move-shop-here'),
                onPressed: busy ? null : onMove,
                icon: const Icon(Icons.phone_android_rounded),
                label: Text(context.l10n.cloudMoveShopBtn),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: busy ? null : onUpgrade,
              icon: const Icon(Icons.workspace_premium_outlined),
              label: Text(context.l10n.cloudUpgrade),
            ),
          ),
        ],
      ),
    );
  }
}

class _FirstSyncChoicePrompt extends StatelessWidget {
  const _FirstSyncChoicePrompt();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.softFillOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.cloud_sync_outlined,
            size: 18,
            color: AppColors.tintOf(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.l10n.cloudFirstSyncPrompt,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.labelOf(context),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Signed-in account card: email, role pill, and last-sync time. Used as a
/// compact header on the registration / first-sync stages and as the full card
/// on the member stage.
class _CloudAccountCard extends StatelessWidget {
  final CloudState state;
  final bool compact;

  const _CloudAccountCard({required this.state, required this.compact});

  @override
  Widget build(BuildContext context) {
    final email = state.user?.email ?? context.l10n.cloudSignedIn;
    final role = state.shopRole;
    final lastSync = state.lastSyncedAt;
    return AppCard(
      child: Row(
        children: [
          const LeadingIconChip(
            icon: Icons.cloud_done_outlined,
            color: AppColors.success,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.subtitle,
                ),
                if (!compact && lastSync != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    _formatCloudTime(lastSync.toLocal()),
                    style: AppText.caption,
                  ),
                ],
              ],
            ),
          ),
          if (role != null) ...[
            const SizedBox(width: 10),
            StatusPill(
              label: role.toUpperCase(),
              variant: role == 'owner' || role == 'admin'
                  ? PillVariant.warning
                  : PillVariant.info,
            ),
          ],
        ],
      ),
    );
  }
}

class _CloudStatusMessage extends StatelessWidget {
  final String text;
  final bool isError;

  const _CloudStatusMessage({required this.text, this.isError = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isError
            ? AppColors.error.withValues(alpha: 0.08)
            : AppColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isError ? AppColors.error : AppColors.success,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _cleanCloudError(Object error) {
  final value = error.toString();
  return value
      .replaceFirst('AuthException(message: ', '')
      .replaceFirst('PostgrestException(message: ', '')
      .replaceFirst('StorageException(message: ', '')
      .replaceFirst('Exception: ', '')
      .replaceFirst('Invalid argument: ', '')
      .replaceAll(RegExp(r', statusCode:.*\)$'), '')
      .replaceAll(RegExp(r', code:.*\)$'), '')
      .trim();
}

String _formatCloudTime(DateTime value) {
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return 'last sync $hour:$minute';
}

/// Asks for one secret (a password or a two-factor code); pops it, or null.
class _SecretDialog extends StatefulWidget {
  final String title;
  final bool password;

  const _SecretDialog({required this.title, required this.password});

  @override
  State<_SecretDialog> createState() => _SecretDialogState();
}

class _SecretDialogState extends State<_SecretDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = widget.password ? _controller.text : _controller.text.trim();
    Navigator.pop(context, raw.isEmpty ? null : raw);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        obscureText: widget.password,
        keyboardType: widget.password
            ? TextInputType.visiblePassword
            : TextInputType.number,
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.continueLabel)),
      ],
    );
  }
}
