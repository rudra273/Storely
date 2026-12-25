import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/screens/onboarding/language_screen.dart';
import 'package:storely/screens/onboarding/login_screen.dart';
import 'package:storely/screens/store_screen.dart';
import 'package:storely/services/app_settings_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

Map<String, String> _strings(String file) => {
  for (final entry
      in (jsonDecode(File('lib/l10n/$file').readAsStringSync()) as Map).entries)
    if (!(entry.key as String).startsWith('@'))
      entry.key as String: entry.value as String,
};

/// Names in `{name}` and `{name, plural, …}`. Plural branches hold text after
/// their brace, so only a lone word or one before a comma counts.
Set<String> _placeholders(String text) => {
  for (final match in RegExp(r'\{(\w+)(?:\}|, plural)').allMatches(text))
    match[1]!,
};

final _devanagari = RegExp(r'[\u0900-\u097f]');

/// Like the real app: the saved language drives the locale.
Widget _app(Widget home, {double scale = 1}) => AnimatedBuilder(
  animation: AppSettingsService.instance,
  builder: (context, _) => MaterialApp(
    theme: StorelyTheme.light(),
    locale: AppSettingsService.instance.locale,
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: home,
  ),
);

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 1080 / 390;
  addTearDown(tester.view.reset);
}

void main() {
  final settings = AppSettingsService.instance;

  setUpAll(initTestDatabase);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await settings.reload();
  });

  test('Hinglish has every key and placeholder, in English letters', () {
    final english = _strings('app_en.arb');
    final hinglish = _strings('app_hi_Latn.arb');
    expect(hinglish.keys.toSet(), english.keys.toSet());
    for (final MapEntry(:key, :value) in english.entries) {
      expect(_placeholders(hinglish[key]!), _placeholders(value), reason: key);
      expect(hinglish[key], isNot(matches(_devanagari)), reason: key);
      expect(hinglish[key]!.trim(), isNotEmpty, reason: key);
    }
  });

  test('counts read right, zero included', () {
    final l10n = lookupAppLocalizations(hinglishLocale);
    expect(l10n.homeBillCount(0), '0 bill');
    expect(l10n.homeBillCount(1), '1 bill');
    expect(l10n.itemsShowCount(0), 'Koi item nahi');
    expect(l10n.itemsShowCount(3), '3 item dikhayein');
  });

  test('Hinglish is saved and restored, and old settings still load', () async {
    await settings.setLanguage(AppLanguage.hinglish);
    await settings.reload();
    expect(settings.language, AppLanguage.hinglish);
    expect(settings.locale, hinglishLocale);

    for (final (saved, language) in [
      ('system', AppLanguage.system),
      ('en', AppLanguage.english),
      ('hi', AppLanguage.hindi),
      ('something else', AppLanguage.system),
    ]) {
      SharedPreferences.setMockInitialValues({'app_language': saved});
      await settings.reload();
      expect(settings.language, language, reason: saved);
    }
    expect(lookupAppLocalizations(const Locale('hi')).navHome, 'होम');
  });

  test('the phone language decides the starting choice', () {
    expect(AppLanguage.forPhone(const Locale('hi', 'IN')), AppLanguage.hindi);
    expect(AppLanguage.forPhone(hinglishLocale), AppLanguage.hinglish);
    expect(AppLanguage.forPhone(const Locale('ta', 'IN')), AppLanguage.english);
  });

  testWidgets('first screen: choosing Hinglish switches and saves it', (
    tester,
  ) async {
    _phone(tester);
    var continued = 0;
    await tester.pumpWidget(
      _app(LanguageScreen(onContinue: () => continued++)),
    );
    await tester.tap(find.text('Hinglish'));
    await tester.pumpAndSettle();
    expect(find.text('Apni bhasha chunein'), findsOneWidget);
    await tester.tap(find.text('Aage badhein'));
    await tester.pumpAndSettle();
    expect(continued, 1);
    await settings.reload();
    expect(settings.language, AppLanguage.hinglish);
  });

  testWidgets('dates, times and Flutter buttons use English letters', (
    tester,
  ) async {
    await settings.setLanguage(AppLanguage.hinglish);
    late BuildContext context;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final day = DateTime(2026, 12, 24, 15, 5);
    expect(DateFormat.yMMMd(context.dateLocale).format(day), '24 Dec 2026');
    final material = MaterialLocalizations.of(context);
    expect(material.cancelButtonLabel, 'Cancel');
    expect(
      material.formatTimeOfDay(TimeOfDay.fromDateTime(day)),
      isNot(matches(_devanagari)),
    );

    await settings.setLanguage(AppLanguage.hindi);
    await tester.pumpAndSettle();
    expect(context.dateLocale, 'hi');
    expect(
      MaterialLocalizations.of(context).cancelButtonLabel,
      matches(_devanagari),
    );
  });

  testWidgets('first screens fit at 200 % text in Hinglish', (tester) async {
    _phone(tester);
    await settings.setLanguage(AppLanguage.hinglish);
    await tester.pumpWidget(_app(LanguageScreen(onContinue: () {}), scale: 2));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      _app(LoginScreen(onSignedIn: ({required joinedShop}) {}), scale: 2),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('More and its language picker fit at 200 % text in Hinglish', (
    tester,
  ) async {
    _phone(tester);
    await tester.runAsync(() => resetTestDatabase('hinglish-$pid.db'));
    await settings.setLanguage(AppLanguage.hinglish);
    await tester.pumpWidget(_app(const StoreScreen(), scale: 2));
    await waitForWidget(tester, find.byKey(const ValueKey('store-hero')));
    final row = find.text('App settings');
    await tester.scrollUntilVisible(
      row,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await waitForWidget(tester, find.byKey(const ValueKey('language-picker')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final picker = find.byKey(const ValueKey('language-picker'));
    expect(
      find.descendant(of: picker, matching: find.text('Hinglish')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
    await tester.runAsync(disposeTestDatabase);
  });
}
