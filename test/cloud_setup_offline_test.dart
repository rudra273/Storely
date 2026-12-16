import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/config/cloud_defaults.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/screens/onboarding/language_screen.dart';
import 'package:storely/screens/onboarding/login_screen.dart';
import 'package:storely/services/app_settings_service.dart';
import 'package:storely/services/auth/google_auth.dart';

Widget _app(Widget home) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  testWidgets(
    'login cannot start in a build without the API and Google set up',
    (tester) async {
      expect(CloudDefaults.isAvailable, isFalse);
      expect(GoogleAuth.isConfigured, isFalse);
      await tester.pumpWidget(
        _app(LoginScreen(onSignedIn: ({required joinedShop}) {})),
      );
      final google = tester.widget<ButtonStyleButton>(
        find.descendant(
          of: find.byKey(const ValueKey('login-google')),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(google.onPressed, isNull);
      expect(
        find.text('Sign-in is not set up in this build of the app.'),
        findsOneWidget,
      );
      // No email or password fields: Android signs in with Google only.
      expect(find.byType(TextField), findsNothing);
    },
  );

  testWidgets('join a business explains the owner invite, then sign in', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(LoginScreen(onSignedIn: ({required joinedShop}) {})),
    );
    await tester.tap(find.text('Join a business'));
    await tester.pumpAndSettle();
    expect(find.text('Join a business as staff'), findsOneWidget);
    expect(find.textContaining('invite your Gmail address'), findsOneWidget);
  });

  testWidgets('language screen saves the choice on Continue', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await AppSettingsService.instance.load();
    expect(AppSettingsService.instance.languageChosen, isFalse);
    var continued = 0;
    await tester.pumpWidget(
      _app(LanguageScreen(onContinue: () => continued++)),
    );
    await tester.tap(find.text('हिन्दी (Hindi)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(continued, 1);
    expect(AppSettingsService.instance.languageChosen, isTrue);
    expect(AppSettingsService.instance.language, AppLanguage.hindi);
  });
}
