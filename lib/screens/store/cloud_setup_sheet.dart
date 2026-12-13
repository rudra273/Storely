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

  Future<void> _signOut() =>
      _run(CloudService.instance.signOut, successMessage: 'Signed out');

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
        ? 'Uploading your existing data…'
        : 'Starting fresh — only new data will sync.',
  );

  Future<void> _resyncExistingData() => _run(
    CloudService.instance.resyncExistingData,
    successMessage: 'Checking your existing data…',
  );

  Future<void> _moveShopHere() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Move shop to this phone?'),
        content: const Text(
          'The free plan syncs on one phone. The other phone stops syncing; '
          'everything it already backed up stays in the cloud and comes to '
          'this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Move here'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      CloudService.instance.moveShopToThisPhone,
      successMessage: 'This phone now syncs the shop',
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
                    const Text(
                      'Cloud Sync',
                      style: TextStyle(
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
                          label: const Text('Sign Out'),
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
        return const [
          Text('You are signed out. Sign in with Google to sync this shop.'),
        ];
      case _CloudStage.needsRegistration:
        return [
          _CloudAccountCard(state: state, compact: true),
          const SizedBox(height: 12),
          const Text(
            'Setting up free cloud sync for this shop. It finishes on the next '
            'sync with an internet connection.',
          ),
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
              label: const Text('Upload My Existing Data'),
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
              label: const Text('Start Fresh (new data only)'),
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
                label: const Text('Upload Local Data to Cloud'),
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
        '${state.heldProducts} item${state.heldProducts == 1 ? '' : 's'}',
      if (state.heldBills > 0)
        '${state.heldBills} bill${state.heldBills == 1 ? '' : 's'}',
    ];
    return AppCard(
      key: const ValueKey('free-plan-card'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Free plan', style: AppText.headline)),
              if (state.hasHeldBack)
                const StatusPill(label: 'Full', variant: PillVariant.warning),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _UsageLine(
            label: 'Items in cloud',
            used: plan.productsUsed,
            limit: plan.productLimit,
          ),
          const SizedBox(height: AppSpacing.sm),
          _UsageLine(
            label: 'Bills in cloud',
            used: plan.billsUsed,
            limit: plan.billLimit,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            held.isEmpty
                ? 'One phone. Deleted items and bills count too.'
                : 'Not backed up: ${held.join(' and ')}, kept on this phone '
                      'only. Billing keeps working; upgrade to back them up.',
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
              label: const Text('Upgrade to Premium'),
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
          Text('Syncing on another phone', style: AppText.headline),
          const SizedBox(height: AppSpacing.sm),
          Text(
            onMove == null
                ? 'The free plan syncs on one phone. Ask the shop owner to '
                      'upgrade to Premium to use more phones.'
                : 'The free plan syncs on one phone. Billing here keeps working '
                      'offline but is not backed up. Move the shop here, or '
                      'upgrade to use both phones.',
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
                label: const Text('Move Shop to This Phone'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: busy ? null : onUpgrade,
              icon: const Icon(Icons.workspace_premium_outlined),
              label: const Text('Upgrade to Premium'),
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
              'This device already has data. Upload it to the cloud now, or '
              'start fresh and sync only data you add from now on.',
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
    final email = state.user?.email ?? 'Signed in';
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
