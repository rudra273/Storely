import 'package:flutter/material.dart';

import '../../config/cloud_defaults.dart';
import '../../l10n/l10n.dart';
import '../../services/api/api_client.dart';
import '../../services/app_settings_service.dart';
import '../../services/auth/google_auth.dart';
import '../../services/cloud_service.dart';
import '../../theme/app_theme.dart';
import '../privacy_policy_screen.dart';
import '../terms_screen.dart';
import '../shared/api_error_text.dart';
import '../shared/cloud_account_dialogs.dart';
import 'google_link_sheet.dart';
import 'google_sign_in_button.dart';

/// First-run step 2 (and whenever the phone is signed out): sign in with Google.
///
/// Everyone signs in. A person who already belongs to a shop (an owner on a new
/// phone, or staff the owner invited) syncs that shop and goes straight in;
/// anyone else goes on to their own shop. "Join a business" explains how
/// staff get in: the owner invites their Gmail, then they sign in here. If
/// that account has no invitation, staff are told so instead of being dropped
/// into an empty shop of their own.
class LoginScreen extends StatefulWidget {
  /// Called once signed in; `joinedShop` is true when the account already
  /// belongs to a shop (its data was synced to this phone).
  final void Function({required bool joinedShop}) onSignedIn;

  const LoginScreen({super.key, required this.onSignedIn});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;
  String? _error;

  /// L1: masked emails of accounts whose data is kept on this phone.
  List<String> _saved = const [];

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  /// Set after a "Join a business" sign-in that found no invitation: the
  /// signed-in account's email.
  String? _noInviteEmail;

  /// Set when the account has several businesses (or invitations) and this
  /// phone has none open: the person picks one instead of the app guessing.
  SignInBusinesses? _choices;

  Future<void> _loadSaved() async {
    try {
      final saved = await CloudService.instance.savedAccountsHint();
      if (mounted) setState(() => _saved = saved);
    } catch (error) {
      debugPrint('Saved accounts: $error');
    }
  }

  bool get _available => CloudDefaults.isAvailable && GoogleAuth.isConfigured;

  Future<bool> _confirmReplacement() async {
    if (!mounted) return false;
    final strings = context.l10n;
    return await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            scrollable: true,
            title: Text(strings.sessionReplaceTitle),
            content: Text(strings.sessionReplaceBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(strings.sessionReplaceAction),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _signIn({bool joining = false}) async {
    if (_busy || !_available) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final l10n = context.l10n;
    // Chosen on the first screen; a new account has no saved language yet.
    final language = AppSettingsService.instance.language;
    try {
      final cloud = CloudService.instance;
      cloud.confirmReplacement = _confirmReplacement;
      try {
        if (!await _signInWithGoogle(cloud)) {
          if (mounted) setState(() => _busy = false);
          return;
        }
      } on CloudMfaRequired {
        if (!mounted) return;
        final ok = await showMfaDialog(context, syncAfterAuth: false);
        if (!ok) {
          if (mounted) setState(() => _busy = false);
          return;
        }
      }
      if (!mounted) return;
      final api = cloud.accountApi;
      if (api != null) {
        final actor = api.user;
        await cloud.mobileAccess.reportAfterLogin(api, () async {
          if (!mounted) return null;
          return showAnalyticsChoice(context);
        });
        if (!mounted) return;
        if (actor == null || cloud.accountApi?.user?.id != actor.id) {
          setState(() => _busy = false);
          return;
        }
      }
      final found = await cloud.businessesForSignIn();
      final bool joinedShop;
      if (found.needsPicker ||
          (found.businesses.isEmpty && found.invites.length > 1)) {
        await _keepLanguage(language);
        if (!mounted) return;
        setState(() {
          _busy = false;
          _choices = found;
        });
        return;
      } else if (found.businesses.isNotEmpty) {
        joinedShop = true;
        await cloud.syncNow(reason: 'Logged in');
      } else if (found.invites.length == 1) {
        // First sign-in of invited staff: join the one business they were
        // invited to.
        await cloud.joinAtSignIn(found.invites.single);
        joinedShop = true;
      } else {
        joinedShop = await cloud.currentUserHasShopMembership();
        if (joinedShop) await cloud.syncNow(reason: 'Logged in');
      }
      if (joining && !joinedShop) {
        await _keepLanguage(language);
        if (!mounted) return;
        setState(() {
          _busy = false;
          _noInviteEmail = cloud.state.value.user?.email ?? '';
        });
        return;
      }
      await _keepLanguage(language);
      if (!mounted) return;
      widget.onSignedIn(joinedShop: joinedShop);
    } on GoogleAuthCancelled {
      if (mounted) setState(() => _busy = false);
    } on GoogleAuthUnavailable catch (error) {
      debugPrint('$error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.loginGoogleUnavailable;
      });
    } catch (error) {
      debugPrint('Sign-in failed: $error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is ApiException && error.code == 'replacement_cancelled'
            ? null
            : apiErrorText(l10n, error) ?? l10n.loginFailed;
      });
    } finally {
      CloudService.instance.confirmReplacement = null;
    }
  }

  /// Google sign-in, including confirming the address when the email already
  /// has a Storely account that Google does not vouch for (the server asks for
  /// a code emailed to it first). Returns false if the person backed out of
  /// that step; throws [CloudMfaRequired] when a second factor is still needed.
  Future<bool> _signInWithGoogle(CloudService cloud) async {
    try {
      await cloud.signInWithGoogle(syncAfterAuth: false);
      return true;
    } on CloudGoogleLinkRequired catch (link) {
      if (!mounted || link.email.isEmpty) rethrow;
      var needsMfa = false;
      final linked = await showGoogleLinkSheet(
        context,
        email: link.email,
        sendCode: () => cloud.sendGoogleLinkCode(link.email),
        submit: (code) async {
          try {
            // Google again, with a fresh nonce, plus the emailed code.
            await cloud.signInWithGoogle(syncAfterAuth: false, emailCode: code);
          } on CloudMfaRequired {
            needsMfa = true;
          }
        },
      );
      if (!linked) return false;
      if (needsMfa) throw const CloudMfaRequired();
      return true;
    }
  }

  /// Signing in shows the account's own settings. Keep the language picked a
  /// moment ago when the account has none saved, instead of asking again.
  Future<void> _keepLanguage(AppLanguage language) async {
    if (!AppSettingsService.instance.languageChosen) {
      await AppSettingsService.instance.setLanguage(language);
    }
  }

  /// Asks the server again: the owner may have sent the invite just now.
  Future<void> _checkInviteAgain() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final l10n = context.l10n;
    final cloud = CloudService.instance;
    try {
      final joined = await cloud.currentUserHasShopMembership(
        checkInvites: true,
      );
      if (joined) await cloud.syncNow(reason: 'Joined a business');
      if (!mounted) return;
      if (joined) {
        widget.onSignedIn(joinedShop: true);
        return;
      }
      setState(() {
        _busy = false;
        _error = l10n.joinStillNoInvite;
      });
    } catch (error) {
      debugPrint('Invite check failed: $error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.loginFailed;
      });
    }
  }

  /// Return to the welcome screen so the next account can choose how to log in.
  Future<void> _useAnotherAccount() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await CloudService.instance.signOut();
    } catch (error) {
      debugPrint('Sign-out failed: $error');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _noInviteEmail = null;
      _error = null;
    });
  }

  /// Opens the business (or accepts the invitation) picked in the list.
  Future<void> _pick(Future<void> Function() open) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final l10n = context.l10n;
    try {
      await open();
      if (!mounted) return;
      widget.onSignedIn(joinedShop: true);
    } catch (error) {
      debugPrint('Opening the business failed: $error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.loginFailed;
      });
    }
  }

  /// Not staff after all: go in with their own shop.
  void _startOwnBusiness() => widget.onSignedIn(joinedShop: false);

  Future<void> _showJoinHelp() async {
    final signIn = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => _JoinBusinessSheet(
        actions: _LoginActions(
          onContinue: _available ? () => Navigator.of(sheet).pop(true) : null,
        ),
      ),
    );
    if (signIn == true && mounted) await _signIn(joining: true);
  }

  @override
  Widget build(BuildContext context) {
    final choices = _choices;
    if (choices != null) {
      final cloud = CloudService.instance;
      return BusinessPicker(
        choices: choices,
        busy: _busy,
        error: _error,
        onOpen: (business) => _pick(() => cloud.openBusinessAtSignIn(business)),
        onJoin: (invite) => _pick(() => cloud.joinAtSignIn(invite)),
      );
    }
    final noInviteEmail = _noInviteEmail;
    if (noInviteEmail != null) {
      return _NoInvitation(
        email: noInviteEmail,
        busy: _busy,
        error: _error,
        onTryAgain: _checkInviteAgain,
        onUseAnotherAccount: _useAnotherAccount,
        onStartOwnBusiness: _startOwnBusiness,
      );
    }
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                children: [
                  const SizedBox(height: AppSpacing.xxxl),
                  Align(
                    child: ClipRRect(
                      borderRadius: AppRadius.lgRadius,
                      child: Image.asset(
                        dark
                            ? 'assets/icon/app/storely-clear-dark.png'
                            : 'assets/icon/android/storely.png',
                        width: 72,
                        height: 72,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'Storely',
                    textAlign: TextAlign.center,
                    style: AppText.display.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.accLoginTagline,
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(
                      color: AppColors.secondaryLabelOf(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  if (CloudService.instance.sessionEnded) ...[
                    Text(l10n.sessionEnded, style: AppText.body),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  for (final email in _saved) ...[
                    _SavedAccountHint(text: l10n.accL1(email)),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _LoginActions(
                    busy: _busy,
                    onContinue: _available ? _signIn : null,
                  ),
                  if (!_available) ...[
                    const SizedBox(height: AppSpacing.md),
                    _Notice(text: l10n.loginNotAvailable),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _Notice(text: _error!, error: true),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                0,
                AppSpacing.xxl,
                AppSpacing.lg,
              ),
              child: TextButton.icon(
                onPressed: _busy ? null : _showJoinHelp,
                icon: const Icon(Icons.group_add_outlined),
                label: Text(l10n.loginJoinBusiness),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpacing.minTouch),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// L1: a yellow-50 card saying another account's data is kept here (masked
/// email only; never shop names or money).
class _SavedAccountHint extends StatelessWidget {
  final String text;

  const _SavedAccountHint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('login-saved-account'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.yellow50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.yellow300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 20,
            color: AppColors.ink900,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppText.subheadline.copyWith(color: AppColors.ink900),
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final String text;
  final bool error;

  const _Notice({required this.text, this.error = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: AppText.footnote.copyWith(
        color: error
            ? AppColors.dangerOf(context)
            : AppColors.secondaryLabelOf(context),
      ),
    );
  }
}

/// Show the same terms on both owner and staff entry points.
class _LoginActions extends StatelessWidget {
  const _LoginActions({required this.onContinue, this.busy = false});

  final VoidCallback? onContinue;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    WidgetSpan link(String key, String label, Widget page) => WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: Semantics(
        link: true,
        child: InkWell(
          key: ValueKey(key),
          onTap: busy
              ? null
              : () => Navigator.of(
                  context,
                ).push<void>(MaterialPageRoute(builder: (_) => page)),
          child: Text(
            label,
            style: style.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.labelOf(context),
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GoogleSignInButton(
          key: const ValueKey('login-google'),
          label: l10n.loginWithGoogle,
          busy: busy,
          onPressed: busy ? null : onContinue,
        ),
        const SizedBox(height: AppSpacing.md),
        Text.rich(
          TextSpan(
            style: style.copyWith(height: 1.65),
            children: [
              TextSpan(text: l10n.loginLegalStart),
              link('login-terms-link', l10n.termsTitle, const TermsScreen()),
              TextSpan(text: l10n.loginLegalMiddle),
              link(
                'login-privacy-link',
                l10n.privacyTitle,
                const PrivacyPolicyScreen(),
              ),
              TextSpan(text: l10n.loginLegalEnd),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// How staff join: the owner invites their Gmail, then they sign in.
class _JoinBusinessSheet extends StatelessWidget {
  final Widget actions;

  const _JoinBusinessSheet({required this.actions});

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
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.joinBusinessTitle,
              style: AppText.title2.copyWith(color: AppColors.labelOf(context)),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Step(number: 1, text: l10n.joinBusinessStep1),
            const SizedBox(height: AppSpacing.md),
            _Step(number: 2, text: l10n.joinBusinessStep2),
            const SizedBox(height: AppSpacing.md),
            actions,
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;

  const _Step({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.accentSoftOf(context),
          child: Text(
            '$number',
            style: AppText.footnote.copyWith(
              color: AppColors.onAccentSoftOf(context),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            text,
            style: AppText.body.copyWith(color: AppColors.labelOf(context)),
          ),
        ),
      ],
    );
  }
}

/// Shown when "Join a business" signed in with an account no shop invited.
class _NoInvitation extends StatelessWidget {
  final String email;
  final bool busy;
  final String? error;
  final VoidCallback onTryAgain;
  final VoidCallback onUseAnotherAccount;
  final VoidCallback onStartOwnBusiness;

  const _NoInvitation({
    required this.email,
    required this.busy,
    required this.error,
    required this.onTryAgain,
    required this.onUseAnotherAccount,
    required this.onStartOwnBusiness,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final buttonSize = const Size.fromHeight(AppSpacing.buttonHeight);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          key: const ValueKey('login-no-invite'),
          padding: const EdgeInsets.all(AppSpacing.xxl),
          children: [
            const SizedBox(height: AppSpacing.xxxl),
            Icon(
              Icons.mark_email_unread_outlined,
              size: 56,
              color: AppColors.tintOf(context),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.joinNoInviteTitle,
              textAlign: TextAlign.center,
              style: AppText.title1.copyWith(color: AppColors.labelOf(context)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.joinNoInviteBody(email),
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            FilledButton(
              key: const ValueKey('login-no-invite-retry'),
              onPressed: busy ? null : onTryAgain,
              style: FilledButton.styleFrom(minimumSize: buttonSize),
              child: busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.joinTryAgain),
            ),
            if (error != null) ...[
              const SizedBox(height: AppSpacing.md),
              _Notice(text: error!, error: true),
            ],
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              key: const ValueKey('login-no-invite-other'),
              onPressed: busy ? null : onUseAnotherAccount,
              style: OutlinedButton.styleFrom(minimumSize: buttonSize),
              child: Text(l10n.joinUseAnotherAccount),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              key: const ValueKey('login-no-invite-own'),
              onPressed: busy ? null : onStartOwnBusiness,
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSpacing.minTouch),
              ),
              child: Text(l10n.joinStartOwnBusiness),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown after sign-in when the account has several businesses (or several
/// invitations) and this phone has none of them open yet.
class BusinessPicker extends StatelessWidget {
  final SignInBusinesses choices;
  final bool busy;
  final String? error;
  final ValueChanged<CloudBusiness> onOpen;
  final ValueChanged<BusinessInvite> onJoin;

  const BusinessPicker({
    super.key,
    required this.choices,
    required this.busy,
    required this.error,
    required this.onOpen,
    required this.onJoin,
  });

  String _role(AppLocalizations l10n, String role) => switch (role) {
    'owner' => l10n.storeRoleOwner,
    'admin' => l10n.storeRoleAdmin,
    'staff' => l10n.storeRoleStaff,
    _ => role,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          key: const ValueKey('login-business-picker'),
          padding: const EdgeInsets.all(AppSpacing.xxl),
          children: [
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.bizPickTitle,
              textAlign: TextAlign.center,
              style: AppText.title1.copyWith(color: AppColors.labelOf(context)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.bizPickBody,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            if (busy) ...[
              const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: AppSpacing.md),
            ],
            if (choices.businesses.isNotEmpty)
              AppListSection(
                header: l10n.bizYours,
                rows: [
                  for (final business in choices.businesses)
                    CompactListRow(
                      key: ValueKey('login-pick-${business.shopId}'),
                      leading: const AppIconTile(
                        icon: Icons.storefront_outlined,
                      ),
                      title: business.name.trim().isEmpty
                          ? l10n.bizUnnamed
                          : business.name.trim(),
                      subtitle: _role(l10n, business.role),
                      onTap: busy ? null : () => onOpen(business),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.tertiaryLabelOf(context),
                        size: 18,
                      ),
                    ),
                ],
              ),
            if (choices.invites.isNotEmpty) ...[
              if (choices.businesses.isNotEmpty)
                const SizedBox(height: AppSpacing.xl),
              AppListSection(
                header: l10n.bizInvitations,
                rows: [
                  for (final invite in choices.invites)
                    CompactListRow(
                      key: ValueKey('login-join-${invite.shopId}'),
                      leading: const AppIconTile(
                        icon: Icons.group_add_outlined,
                      ),
                      title: invite.shopName ?? l10n.bizUnnamed,
                      subtitle: l10n.bizInvitedAs(_role(l10n, invite.role)),
                      onTap: busy ? null : () => onJoin(invite),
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
            if (error != null) ...[
              const SizedBox(height: AppSpacing.md),
              _Notice(text: error!, error: true),
            ],
          ],
        ),
      ),
    );
  }
}
