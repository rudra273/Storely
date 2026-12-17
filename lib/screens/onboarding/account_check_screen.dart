import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../services/cloud_service.dart';
import '../../theme/app_theme.dart';
import 'login_screen.dart';

/// Signed in, but whose data is on this phone is not settled yet. Nothing of
/// it is shown until it is (design "Login · old shop (S6)" / "offline (S7)"):
/// - S7: no internet to check the owner; retries by itself when online.
/// - S6: the phone's shop never synced and its owner is unknown; the person
///   says whether it is theirs.
class AccountCheckScreen extends StatefulWidget {
  const AccountCheckScreen({super.key});

  @override
  State<AccountCheckScreen> createState() => _AccountCheckScreenState();
}

class _AccountCheckScreenState extends State<AccountCheckScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useAnotherAccount() async {
    // Login opens Google's account picker by itself.
    LoginScreen.openGooglePickerNext = true;
    await CloudService.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final cloud = CloudService.instance;
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      body: SafeArea(
        child: ValueListenableBuilder<CloudState>(
          valueListenable: cloud.state,
          builder: (context, state, _) {
            final question = state.legacyChoice;
            final email = state.user?.email ?? '';
            if (question == null) {
              return _ConnectOnce(
                email: email,
                busy: _busy,
                onTryAgain: () => _run(cloud.retryAccountCheck),
                onOther: () => _run(_useAnotherAccount),
              );
            }
            return _UseThisShop(
              summary: question,
              busy: _busy,
              onUse: () =>
                  _run(() => cloud.resolveLegacyChoice(useForMyAccount: true)),
              onFresh: () =>
                  _run(() => cloud.resolveLegacyChoice(useForMyAccount: false)),
            );
          },
        ),
      ),
    );
  }
}

/// S7: a cloud-off tile, why, who is signed in, Try again / another account.
/// Shows no shop data.
class _ConnectOnce extends StatelessWidget {
  final String email;
  final bool busy;
  final VoidCallback onTryAgain;
  final VoidCallback onOther;

  const _ConnectOnce({
    required this.email,
    required this.busy,
    required this.onTryAgain,
    required this.onOther,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppColors.secondaryLabelOf(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.fillOf(context),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(
                    Icons.cloud_off_rounded,
                    size: 32,
                    color: AppColors.labelOf(context),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.accS7Title,
                textAlign: TextAlign.center,
                style: AppText.title2.copyWith(
                  color: AppColors.labelOf(context),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.accS7Body,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: muted),
              ),
              if (email.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.accSignedInAs(email),
                  textAlign: TextAlign.center,
                  style: AppText.footnote.copyWith(
                    color: AppColors.tertiaryLabelOf(context),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              _CheckButton(
                key: const ValueKey('account-check-retry'),
                label: l10n.joinTryAgain,
                icon: Icons.sync_rounded,
                yellow: true,
                onPressed: busy ? null : onTryAgain,
              ),
              const SizedBox(height: AppSpacing.sm),
              _CheckButton(
                key: const ValueKey('account-check-other'),
                label: l10n.joinUseAnotherAccount,
                yellow: false,
                onPressed: busy ? null : onOther,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// S6: this phone's shop was never in an account; use it, or start fresh
/// (it stays on the phone, hidden).
class _UseThisShop extends StatelessWidget {
  final LegacyShopSummary summary;
  final bool busy;
  final VoidCallback onUse;
  final VoidCallback onFresh;

  const _UseThisShop({
    required this.summary,
    required this.busy,
    required this.onUse,
    required this.onFresh,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppColors.secondaryLabelOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 16),
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.yellow100,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    size: 28,
                    color: AppColors.ink900,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.legacyShopTitle,
                style: AppText.title2.copyWith(
                  color: AppColors.labelOf(context),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.legacyShopBody(summary.shopName),
                style: AppText.body.copyWith(color: muted),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                key: const ValueKey('legacy-shop-summary'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorderOf(context)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 20, color: muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${summary.shopName} · '
                        '${l10n.legacyShopCounts(summary.items, summary.bills)}'
                        ' · ${l10n.accS6Made}',
                        style: AppText.subheadline.copyWith(
                          color: AppColors.labelOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.accS6Foot(summary.shopName),
                style: AppText.footnote.copyWith(color: muted),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CheckButton(
                key: const ValueKey('legacy-use'),
                label: l10n.legacyUseForMe,
                yellow: true,
                onPressed: busy ? null : onUse,
              ),
              const SizedBox(height: AppSpacing.sm),
              _CheckButton(
                key: const ValueKey('legacy-fresh'),
                label: l10n.legacyStartFresh,
                yellow: false,
                onPressed: busy ? null : onFresh,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Full-width 52 dp button: yellow to go forward, tonal otherwise.
class _CheckButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool yellow;
  final VoidCallback? onPressed;

  const _CheckButton({
    super.key,
    required this.label,
    required this.yellow,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bg = yellow ? AppColors.yellow500 : AppColors.fillOf(context);
    final fg = yellow ? AppColors.ink900 : AppColors.labelOf(context);
    final style = TextButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: fg,
      disabledBackgroundColor: bg.withValues(alpha: 0.4),
      disabledForegroundColor: fg.withValues(alpha: 0.6),
      minimumSize: const Size.fromHeight(52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: AppText.headline.copyWith(fontWeight: FontWeight.w700),
    );
    final text = Text(label, textAlign: TextAlign.center);
    final iconData = icon;
    return iconData == null
        ? TextButton(style: style, onPressed: onPressed, child: text)
        : TextButton.icon(
            style: style,
            onPressed: onPressed,
            icon: Icon(iconData, size: 20),
            label: text,
          );
  }
}
