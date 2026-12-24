part of '../store_screen.dart';

/// Everything about the signed-in person: their name, cloud sync, plan,
/// logging out, and removing data or the account.
class _AccountScreen extends StatefulWidget {
  const _AccountScreen();

  @override
  State<_AccountScreen> createState() => _AccountScreenState();
}

/// Which cloud section of the Account page to show, derived from [CloudState].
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

class _AccountScreenState extends State<_AccountScreen> {
  bool _isBusy = false;
  String? _sheetError;
  String? _sheetMessage;
  bool _wasSignedIn = CloudService.instance.state.value.isSignedIn;

  @override
  void initState() {
    super.initState();
    CloudService.instance.state.addListener(_onCloud);
    unawaited(CloudService.instance.refreshAccountName());
  }

  @override
  void dispose() {
    CloudService.instance.state.removeListener(_onCloud);
    super.dispose();
  }

  /// Logged out here or by the server: nothing of the account stays open
  /// over the login screen.
  void _onCloud() {
    final signedIn = CloudService.instance.state.value.isSignedIn;
    final loggedOut = _wasSignedIn && !signedIn;
    _wasSignedIn = signedIn;
    if (loggedOut && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _editName() => showDialog<void>(
    context: context,
    builder: (_) => const _AccountNameDialog(),
  );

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

  void _openUpgrade() {
    showPremiumPromo(
      context,
      promo: PremiumPromoContext.forCloud(CloudService.instance.state.value),
    );
  }

  void _openHeldPremium() =>
      showPremiumPromo(context, promo: PremiumPromoContext.held);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const gap = SizedBox(height: AppSpacing.lg);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.storeAccount)),
      body: _AccountStatusBuilder(
        builder: (context, state, status) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xxxl,
          ),
          children: [
            if (state.isSignedIn) ...[
              _AccountHeader(state: state),
              gap,
              _SectionLabel(title: l10n.accDetails),
              const SizedBox(height: AppSpacing.sm),
              _AccountCard(
                children: [
                  _AccountActionRow(
                    key: const ValueKey('account-name'),
                    icon: Icons.badge_outlined,
                    title: l10n.accYourName,
                    subtitle:
                        CloudService.instance.accountName.value ??
                        l10n.accNameHint,
                    onTap: _editName,
                  ),
                ],
              ),
              gap,
            ],
            _SectionLabel(title: l10n.cloudTitle),
            _buildBanner(state),
            const SizedBox(height: AppSpacing.sm),
            ..._buildStage(_stageFor(state), state, status),
            if (state.isSignedIn) ...[
              gap,
              _AccButton(
                key: const ValueKey('account-sign-out'),
                label: l10n.accSignOut,
                icon: Icons.logout_rounded,
                style: _AccButtonStyle.ink,
                onPressed: _isBusy ? null : () => startSignOut(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.accSignOutSub,
                textAlign: TextAlign.center,
                style: AppText.footnote.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _AccountCard(
                children: [
                  _AccountActionRow(
                    key: const ValueKey('account-remove'),
                    icon: Icons.phonelink_erase_rounded,
                    title: l10n.accRemove,
                    subtitle: l10n.accRemoveSub,
                    danger: true,
                    onTap: _isBusy
                        ? null
                        : () => startRemoveAccountData(
                            context,
                            onPremium: _openHeldPremium,
                          ),
                  ),
                  _AccountActionRow(
                    key: const ValueKey('delete-account'),
                    icon: Icons.person_remove_outlined,
                    title: l10n.deleteAccount,
                    subtitle: l10n.accDeleteSub,
                    danger: true,
                    onTap: _isBusy ? null : _deleteAccount,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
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

  List<Widget> _buildStage(
    _CloudStage stage,
    CloudState state,
    _AccountStatus status,
  ) {
    switch (stage) {
      case _CloudStage.signedOut:
        return [Text(context.l10n.cloudSignedOutStage)];
      case _CloudStage.needsRegistration:
        return [Text(context.l10n.cloudSettingUp)];
      case _CloudStage.firstSyncChoice:
        return [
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
          _AccountCard(
            children: [
              _AccountActionRow(
                key: const ValueKey('cloud-sync-status'),
                icon: Icons.cloud_sync_outlined,
                title: context.l10n.storeSyncStatus,
                subtitle: status.text,
                subtitleColor: status.tone.color(context),
                onTap: () => showSyncStatusSheet(context),
              ),
              if (canUpload)
                _AccountActionRow(
                  icon: Icons.cloud_upload_outlined,
                  title: context.l10n.cloudUploadLocal,
                  onTap: _isBusy ? null : _resyncExistingData,
                ),
              if (plan?.premium == true)
                _AccountActionRow(
                  key: const ValueKey('account-premium'),
                  icon: Icons.workspace_premium_outlined,
                  title: context.l10n.storePremium,
                  subtitle: context.l10n.morePremiumActive,
                  onTap: () => showPremiumPromo(context),
                ),
            ],
          ),
          if (plan != null && plan.isFree) ...[
            const SizedBox(height: AppSpacing.md),
            _FreePlanCard(state: state, onUpgrade: _openUpgrade),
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

/// Top of the Account page: initial, name (or email), email and role.
class _AccountHeader extends StatelessWidget {
  final CloudState state;

  const _AccountHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    final email = state.user?.email ?? context.l10n.cloudSignedIn;
    final name = CloudService.instance.accountName.value;
    final role = state.shopRole;
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.yellow500,
            shape: BoxShape.circle,
          ),
          child: Text(
            (name ?? email).characters.first.toUpperCase(),
            textScaler: TextScaler.noScaling,
            style: AppText.display.copyWith(color: AppColors.ink900),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          name ?? email,
          textAlign: TextAlign.center,
          style: AppText.title3.copyWith(color: AppColors.labelOf(context)),
        ),
        if (name != null)
          Text(
            email,
            textAlign: TextAlign.center,
            style: AppText.subheadline.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
        if (role != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.accentSoftOf(context),
              borderRadius: AppRadius.pillRadius,
            ),
            child: Text(
              _storeRoleLabel(context.l10n, role),
              style: AppText.footnote.copyWith(
                color: AppColors.labelOf(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Asks for the person's own name; blank removes it. Stays open with the
/// reason when the server could not save it.
class _AccountNameDialog extends StatefulWidget {
  const _AccountNameDialog();

  @override
  State<_AccountNameDialog> createState() => _AccountNameDialogState();
}

class _AccountNameDialogState extends State<_AccountNameDialog> {
  final _name = TextEditingController(
    text: CloudService.instance.accountName.value,
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await CloudService.instance.saveAccountName(_name.text);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = friendlyError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.accYourName),
      content: TextField(
        key: const ValueKey('account-name-field'),
        controller: _name,
        autofocus: true,
        maxLength: 60,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          helperText: l10n.accNameHint,
          helperMaxLines: 3,
          errorText: _error,
          errorMaxLines: 4,
          counterText: '',
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('account-name-save'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.save),
        ),
      ],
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
            : TextInputType.text,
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
