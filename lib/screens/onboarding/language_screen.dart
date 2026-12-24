import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../services/app_settings_service.dart';
import '../../theme/app_theme.dart';

/// First-run step 1: pick the app language, then Continue at the bottom.
///
/// The phone's language is selected to start with. Choosing one switches the app
/// right away, so this page and the next already read in that language.
class LanguageScreen extends StatefulWidget {
  final VoidCallback onContinue;

  /// First run: greets the new user above the language choice.
  final bool welcome;

  const LanguageScreen({
    super.key,
    required this.onContinue,
    this.welcome = false,
  });

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  static const _choices = [AppLanguage.english, AppLanguage.hindi];
  late AppLanguage _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final current = AppSettingsService.instance.language;
    final phone = WidgetsBinding.instance.platformDispatcher.locale;
    _selected = current != AppLanguage.system
        ? current
        : phone.languageCode == 'hi'
        ? AppLanguage.hindi
        : AppLanguage.english;
  }

  Future<void> _choose(AppLanguage language) async {
    setState(() => _selected = language);
    await AppSettingsService.instance.setLanguage(language);
  }

  Future<void> _continue() async {
    if (_saving) return;
    setState(() => _saving = true);
    await AppSettingsService.instance.setLanguage(_selected);
    if (!mounted) return;
    widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
                  const SizedBox(height: AppSpacing.lg),
                  const Center(child: AppArt(AppArts.shop, width: 208)),
                  const SizedBox(height: AppSpacing.lg),
                  if (widget.welcome) ...[
                    Text(
                      l10n.onboardWelcome,
                      style: AppText.headline.copyWith(
                        color: AppColors.secondaryLabelOf(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  Text(
                    l10n.onboardLanguageTitle,
                    style: AppText.display.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.onboardLanguageHint,
                    style: AppText.body.copyWith(
                      color: AppColors.secondaryLabelOf(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  for (final language in _choices) ...[
                    _LanguageOption(
                      label: language.label,
                      selected: language == _selected,
                      onTap: () => _choose(language),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                AppSpacing.sm,
                AppSpacing.xxl,
                AppSpacing.xxl,
              ),
              child: FilledButton(
                onPressed: _saving ? null : _continue,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
                ),
                child: Text(l10n.continueLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: AppCard(
        onTap: onTap,
        borderColor: selected ? AppColors.tintOf(context) : null,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppText.headline.copyWith(
                    color: AppColors.labelOf(context),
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
    );
  }
}
