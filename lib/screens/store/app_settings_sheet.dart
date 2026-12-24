part of '../store_screen.dart';

class _AppSettingsSheet extends StatefulWidget {
  const _AppSettingsSheet();

  @override
  State<_AppSettingsSheet> createState() => _AppSettingsSheetState();
}

class _AppSettingsSheetState extends State<_AppSettingsSheet> {
  AppThemePreference _themePreference =
      AppSettingsService.instance.themePreference;
  bool _appLockEnabled = AppSettingsService.instance.appLockEnabled;
  bool _checkingAppLock = false;
  String? _appLockMessage;

  /// Voice billing needs an account, and each account has its own languages.
  final String? _actor = storelyAiEnabled
      ? CloudService.instance.accountApi?.user?.id
      : null;
  List<String>? _billingLanguages;

  @override
  void initState() {
    super.initState();
    if (_actor case final actor?) {
      savedBillingLanguages(actor).then((saved) {
        if (mounted) setState(() => _billingLanguages = saved);
      });
    }
  }

  Future<void> _chooseBillingLanguages(String actor) async {
    final chosen = await chooseBillingLanguages(context, actor: actor);
    if (chosen != null && mounted) setState(() => _billingLanguages = chosen);
  }

  Future<void> _setTheme(AppThemePreference value) async {
    setState(() => _themePreference = value);
    await AppSettingsService.instance.setThemePreference(value);
  }

  Future<void> _setAppLock(bool value) async {
    if (value == _appLockEnabled || _checkingAppLock) return;

    setState(() {
      _checkingAppLock = true;
      _appLockMessage = null;
    });

    final supported = !value || await AppLockService.instance.isSupported();
    if (!mounted) return;
    if (!supported) {
      setState(() {
        _checkingAppLock = false;
        _appLockMessage = context.l10n.storeLockSetup;
      });
      return;
    }

    // Turning the lock off needs the same proof as turning it on, so
    // whoever picks up an unlocked phone cannot simply switch it off.
    final l10n = context.l10n;
    final result = await AppLockService.instance.authenticate(
      reason: value ? l10n.storeLockEnable : l10n.storeLockDisable,
    );
    if (!mounted) return;

    if (!result.success) {
      setState(() {
        _checkingAppLock = false;
        _appLockMessage = context.l10n.localeName == 'en'
            ? result.message ?? context.l10n.storeLockVerifyFailed
            : context.l10n.storeLockVerifyFailed;
      });
      return;
    }

    setState(() {
      _appLockEnabled = value;
      _checkingAppLock = false;
      _appLockMessage = null;
    });
    await AppSettingsService.instance.setAppLockEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _SettingsSheetFrame(
      title: l10n.storeAppSettings,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: _SectionLabel(title: l10n.storeAppearanceLanguage),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const _PanelIcon(icon: Icons.palette_outlined),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.storeTheme, style: AppText.subtitle),
                    const SizedBox(height: 2),
                    Text(l10n.storeThemeHint, style: AppText.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SegmentedButton<AppThemePreference>(
            segments: [
              ButtonSegment(
                value: AppThemePreference.system,
                icon: const Icon(Icons.brightness_auto_outlined),
                label: _OneLine(l10n.storeThemeSystem),
              ),
              ButtonSegment(
                value: AppThemePreference.light,
                icon: const Icon(Icons.light_mode_outlined),
                label: _OneLine(l10n.storeThemeLight),
              ),
              ButtonSegment(
                value: AppThemePreference.dark,
                icon: const Icon(Icons.dark_mode_outlined),
                label: _OneLine(l10n.storeThemeDark),
              ),
            ],
            selected: {_themePreference},
            showSelectedIcon: false,
            onSelectionChanged: (selection) => _setTheme(selection.first),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              const _PanelIcon(icon: Icons.translate_rounded),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(context.l10n.language, style: AppText.subtitle),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<AppLanguage>(
            key: const ValueKey('language-picker'),
            segments: [
              for (final language in AppLanguage.values)
                ButtonSegment(
                  value: language,
                  label: Text(
                    language == AppLanguage.system
                        ? l10n.storeLanguageAuto
                        : language.label,
                  ),
                ),
            ],
            selected: {AppSettingsService.instance.language},
            showSelectedIcon: false,
            onSelectionChanged: (selection) async {
              await AppSettingsService.instance.setLanguage(selection.first);
              if (mounted) setState(() {});
            },
          ),
          if (_actor case final actor?) ...[
            const SizedBox(height: AppSpacing.md),
            Material(
              type: MaterialType.transparency,
              child: ListTile(
                key: const ValueKey('settings-billing-languages'),
                contentPadding: EdgeInsets.zero,
                leading: const _PanelIcon(icon: Icons.mic_none_rounded),
                title: Text(l10n.billingLanguages),
                subtitle: _billingLanguages == null
                    ? null
                    : Text(
                        billingLanguagesLabel(_billingLanguages!),
                        style: AppText.caption,
                      ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _chooseBillingLanguages(actor),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: _SectionLabel(title: l10n.storeSecurity),
          ),
          const SizedBox(height: AppSpacing.sm),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              secondary: const _PanelIcon(icon: Icons.lock_outline_rounded),
              title: Text(l10n.storeLock),
              subtitle: Text(
                _appLockEnabled
                    ? l10n.storeLockActiveHint
                    : l10n.storeLockInactiveHint,
                style: AppText.caption,
              ),
              value: _appLockEnabled,
              activeThumbColor: AppColors.tintOf(context),
              onChanged: _checkingAppLock ? null : _setAppLock,
            ),
          ),
          if (_checkingAppLock) ...[
            const SizedBox(height: AppSpacing.xs),
            const LinearProgressIndicator(minHeight: 2),
          ],
          if (_appLockMessage != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _appLockMessage!,
              style: AppText.caption.copyWith(color: AppColors.error),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.done),
            ),
          ),
        ],
      ),
    );
  }
}

/// A segment label that never breaks mid-word on a narrow phone: it shrinks
/// a little instead.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, softWrap: false),
  );
}

String _themeLabel(AppLocalizations l10n, AppThemePreference preference) =>
    switch (preference) {
      AppThemePreference.system => l10n.storeThemeSystem,
      AppThemePreference.light => l10n.storeThemeLight,
      AppThemePreference.dark => l10n.storeThemeDark,
    };
