part of '../store_screen.dart';

class _AppSettingsScreen extends StatefulWidget {
  const _AppSettingsScreen();

  @override
  State<_AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<_AppSettingsScreen> {
  AppThemePreference _themePreference =
      AppSettingsService.instance.themePreference;
  bool _appLockEnabled = AppSettingsService.instance.appLockEnabled;
  bool _checkingAppLock = false;
  String? _appLockMessage;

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
    final language = AppSettingsService.instance.language;
    const gap = SizedBox(height: AppSpacing.xl);
    const labelGap = SizedBox(height: AppSpacing.sm);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.storeAppSettings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xxxl,
        ),
        children: [
          _SectionLabel(title: l10n.storeTheme),
          labelGap,
          Row(
            children: [
              for (final (i, (theme, icon)) in const [
                (AppThemePreference.system, Icons.brightness_auto_outlined),
                (AppThemePreference.light, Icons.light_mode_outlined),
                (AppThemePreference.dark, Icons.dark_mode_outlined),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _ThemeChoice(
                    key: ValueKey('theme-${theme.name}'),
                    icon: icon,
                    label: _themeLabel(l10n, theme),
                    selected: theme == _themePreference,
                    onTap: () => _setTheme(theme),
                  ),
                ),
              ],
            ],
          ),
          gap,
          _SectionLabel(title: l10n.language),
          labelGap,
          _AccountCard(
            key: const ValueKey('language-picker'),
            indent: AppSpacing.lg,
            children: [
              for (final choice in AppLanguage.values)
                _LanguageRow(
                  key: ValueKey('language-${choice.storageValue}'),
                  label: choice == AppLanguage.system
                      ? l10n.languageSamePhone
                      : choice.label,
                  selected: choice == language,
                  onTap: () async {
                    await AppSettingsService.instance.setLanguage(choice);
                    if (mounted) setState(() {});
                  },
                ),
            ],
          ),
          gap,
          _SectionLabel(title: l10n.storeSecurity),
          labelGap,
          _AccountCard(
            children: [
              SwitchListTile.adaptive(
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
            ],
          ),
          if (_checkingAppLock) ...[
            const SizedBox(height: AppSpacing.xs),
            const LinearProgressIndicator(minHeight: 2),
          ],
          if (_appLockMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _appLockMessage!,
              style: AppText.footnote.copyWith(
                color: AppColors.dangerOf(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChoice({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    inMutuallyExclusiveGroup: true,
    button: true,
    child: AppCard(
      onTap: onTap,
      borderColor: selected ? AppColors.tintOf(context) : null,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: selected
                ? AppColors.labelOf(context)
                : AppColors.secondaryLabelOf(context),
          ),
          const SizedBox(height: AppSpacing.xs),
          DefaultTextStyle.merge(
            style: AppText.subheadline.copyWith(
              color: AppColors.labelOf(context),
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
            child: _OneLine(label),
          ),
        ],
      ),
    ),
  );
}

class _LanguageRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppText.body.copyWith(
                    color: AppColors.labelOf(context),
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected
                    ? AppColors.tintOf(context)
                    : AppColors.tertiaryLabelOf(context),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A theme label that never breaks mid-word on a narrow phone: it shrinks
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
