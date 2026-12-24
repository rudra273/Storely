import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Hinglish: Hindi in English letters. Its strings are in `app_hi_Latn.arb`; a
/// key missing there falls back to Hindi.
const hinglishLocale = Locale.fromSubtags(
  languageCode: 'hi',
  scriptCode: 'Latn',
);

extension AppLocale on Locale {
  bool get isHinglish => languageCode == 'hi' && scriptCode == 'Latn';

  /// Hindi in Devanagari. Checking `languageCode` alone also matches Hinglish.
  bool get isHindi => languageCode == 'hi' && !isHinglish;

  /// The language's own name.
  String get nativeName => isHinglish
      ? 'Hinglish'
      : isHindi
      ? 'हिन्दी'
      : 'English';

  /// Locale for `DateFormat`. Hinglish has no date words of its own, and
  /// Hindi's are in Devanagari, so it uses Indian English.
  String get dateName => isHinglish ? 'en_IN' : toString();
}

extension L10nContext on BuildContext {
  /// Translated strings for the current language.
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Pass this to `DateFormat`, never `l10n.localeName`.
  String get dateLocale => Localizations.localeOf(this).dateName;
}

/// Flutter's own words (OK, Cancel, date picker, times) for Hinglish come from
/// Indian English instead of Devanagari. These go before the generated ones,
/// because the first delegate that supports a locale wins.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  _HinglishDelegate<MaterialLocalizations>(
    GlobalMaterialLocalizations.delegate,
  ),
  _HinglishDelegate<CupertinoLocalizations>(
    GlobalCupertinoLocalizations.delegate,
  ),
  ...AppLocalizations.localizationsDelegates,
];

class _HinglishDelegate<T> extends LocalizationsDelegate<T> {
  final LocalizationsDelegate<T> _flutter;

  const _HinglishDelegate(this._flutter);

  @override
  bool isSupported(Locale locale) => locale.isHinglish;

  @override
  Future<T> load(Locale locale) => _flutter.load(const Locale('en', 'IN'));

  @override
  bool shouldReload(_HinglishDelegate<T> old) => false;
}
