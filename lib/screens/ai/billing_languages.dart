import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_theme.dart';

/// Languages a merchant may bill in besides English, in contract order.
const billingLanguageNames = {
  'hi': ('हिन्दी', 'Hindi'),
  'or': ('ଓଡ଼ିଆ', 'Odia'),
  'bn': ('বাংলা', 'Bengali'),
  'mr': ('मराठी', 'Marathi'),
  'gu': ('ગુજરાતી', 'Gujarati'),
  'pa': ('ਪੰਜਾਬੀ', 'Punjabi'),
  'ta': ('தமிழ்', 'Tamil'),
  'te': ('తెలుగు', 'Telugu'),
  'kn': ('ಕನ್ನಡ', 'Kannada'),
  'ml': ('മലയാളം', 'Malayalam'),
  'as': ('অসমীয়া', 'Assamese'),
  'ur': ('اردو', 'Urdu'),
};

/// English is always understood, so it is not counted or saved.
const maxBillingLanguages = 2;

String _key(String actor) => 'storely_ai_languages.$actor';

/// What this account chose on this phone, main language first. Null until it
/// has chosen; empty means English only.
Future<List<String>?> savedBillingLanguages(String actor) async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getStringList(_key(actor));
  return saved
      ?.where(billingLanguageNames.containsKey)
      .take(maxBillingLanguages)
      .toList();
}

/// "ଓଡ଼ିଆ, हिन्दी, English"
String billingLanguagesLabel(List<String> languages) => [
  for (final code in languages) billingLanguageNames[code]!.$1,
  'English',
].join(', ');

/// Asks which languages this account bills in and saves the answer. Returns
/// null when the user goes back.
Future<List<String>?> chooseBillingLanguages(
  BuildContext context, {
  required String actor,
}) async {
  final saved = await savedBillingLanguages(actor);
  if (!context.mounted) return null;
  final chosen = await showDialog<List<String>>(
    context: context,
    builder: (_) => _LanguagesDialog(saved ?? const ['hi']),
  );
  if (chosen == null) return null;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(_key(actor), chosen);
  return chosen;
}

class _LanguagesDialog extends StatefulWidget {
  const _LanguagesDialog(this.initial);
  final List<String> initial;

  @override
  State<_LanguagesDialog> createState() => _LanguagesDialogState();
}

class _LanguagesDialogState extends State<_LanguagesDialog> {
  /// In the order they were chosen: the first is the main language.
  late final _chosen = [...widget.initial];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final full = _chosen.length >= maxBillingLanguages;
    return AlertDialog(
      key: const ValueKey('billing-languages'),
      scrollable: true,
      title: Text(l.billingLanguagesTitle),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l.billingLanguagesHint,
            style: AppText.body.copyWith(color: AppColors.labelOf(context)),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final MapEntry(key: code, value: (native, english))
              in billingLanguageNames.entries)
            CheckboxListTile(
              key: ValueKey('billing-language-$code'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(native),
              subtitle: Text(english),
              value: _chosen.contains(code),
              onChanged: full && !_chosen.contains(code)
                  ? null
                  : (on) => setState(
                      () => on! ? _chosen.add(code) : _chosen.remove(code),
                    ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const ValueKey('billing-languages-done'),
          onPressed: () => Navigator.pop(context, _chosen),
          child: Text(l.done),
        ),
      ],
    );
  }
}
