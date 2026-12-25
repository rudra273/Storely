import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/config/cloud_defaults.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/screens/onboarding/google_sign_in_button.dart';
import 'package:storely/screens/onboarding/login_screen.dart';
import 'package:storely/screens/privacy_policy_screen.dart';
import 'package:storely/services/auth/google_auth.dart';
import 'package:storely/screens/terms_screen.dart';
import 'package:storely/services/auth/installation_consent.dart';

void main() {
  final terms = find.byKey(const ValueKey('login-terms-link')).last;
  final policy = find.byKey(const ValueKey('login-privacy-link')).last;
  final google = find.byType(GoogleSignInButton).last;
  final configured = CloudDefaults.isAvailable && GoogleAuth.isConfigured;

  Future<void> showWelcome(
    WidgetTester tester, {
    String language = 'en',
    double scale = 1,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: LoginScreen(
          onSignedIn: ({required joinedShop}) => fail('Unexpected login'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Owners can bill offline'), findsNothing);
    expect(find.textContaining('मालिक ऑफ़लाइन बिल'), findsNothing);
  }

  void check(WidgetTester tester) {
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      tester.widget<GoogleSignInButton>(google).onPressed != null,
      configured,
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  for (final staff in [false, true]) {
    testWidgets(
      'Immediate login and both legal links for ${staff ? "staff" : "owners"}',
      (tester) async {
        await showWelcome(tester);
        if (staff) await tap(tester, find.text('Join a business'));
        check(tester);
        await tap(tester, terms);
        expect(find.byType(TermsScreen), findsOneWidget);
        expect(find.text('Free and Premium'), findsOneWidget);
        expect(find.text('Storely AI'), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        check(tester);
        await tap(tester, policy);
        expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
        expect(find.byType(SwitchListTile), findsNothing);
        final text = tester
            .widget<SelectableText>(find.byType(SelectableText))
            .data!;
        expect(text, contains('180 days'));
        expect(text, contains('same installation'));
        expect(text, contains('You can decline'));
        expect(text, contains('4. Storely AI\n'));
        expect(text, contains('Google (Gemini) and OpenAI'));
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        check(tester);
      },
    );
  }

  testWidgets('Hindi terms and privacy links work with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await showWelcome(tester, language: 'hi', scale: 2);
    await tap(tester, terms);
    expect(find.byType(TermsScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tap(tester, policy);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      allOf(contains('180 दिनों'), contains('4. Storely AI\n')),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'analytics can be declined, enabled separately and withdrawn from settings',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final choice = InstallationConsent('owner');
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PrivacyPolicyScreen(userId: 'owner'),
        ),
      );
      await tester.pumpAndSettle();
      final setting = find.byKey(const ValueKey('analytics-setting'));
      expect(tester.widget<SwitchListTile>(setting).value, isFalse);
      await tap(tester, setting);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('180 days'),
        ),
        findsOneWidget,
      );
      await tap(tester, find.byKey(const ValueKey('analytics-decline')));
      expect(await choice.read(), isNot(true));
      await tap(tester, setting);
      await tap(tester, find.byKey(const ValueKey('analytics-accept')));
      expect(await choice.read(), isTrue);
      expect(await InstallationConsent('other').read(), isNull);
      await tap(tester, setting);
      expect(await choice.read(), isFalse);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );
}
