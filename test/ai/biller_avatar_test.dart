import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/screens/ai/avatar_sheet.dart';
import 'package:storely/screens/ai/biller_avatar.dart';
import 'package:storely/screens/ai/billing_manual.dart';
import 'package:storely/theme/app_theme.dart';

/// The five avatars, the sheet that switches them, and the Manual.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BillerAvatar.current.value = BillerAvatar.round;
  });

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    String locale = 'en',
    double scale = 1,
    bool dark = false,
    bool still = false,
    Size size = const Size(360, 780),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? StorelyTheme.dark() : StorelyTheme.light(),
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: still,
          ),
          child: child!,
        ),
        home: home,
      ),
    );
  }

  testWidgets('every avatar draws every mood, moving and still', (
    tester,
  ) async {
    final level = ValueNotifier<double>(.6);
    addTearDown(level.dispose);
    for (final still in [false, true]) {
      for (final avatar in BillerAvatar.values) {
        await show(
          tester,
          Column(
            children: [
              for (final mood in BillerMood.values)
                BillerAvatarView(
                  avatar: avatar,
                  mood: mood,
                  level: level,
                  size: avatar.size,
                ),
            ],
          ),
          still: still,
        );
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 170));
        }
        expect(tester.takeException(), isNull, reason: '$avatar');
      }
      // Nothing moves when animations are off.
      expect(tester.hasRunningAnimations, !still);
    }
  });

  testWidgets('a sleeping avatar comes to rest', (tester) async {
    await show(
      tester,
      const BillerAvatarView(
        avatar: BillerAvatar.dot,
        mood: BillerMood.off,
        size: 68,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(seconds: 11));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a tap switches the avatar and it is kept', (tester) async {
    await show(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAvatarSheet(context),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    for (final avatar in BillerAvatar.values) {
      expect(find.byKey(ValueKey('avatar-${avatar.name}')), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('avatar-paperBag')));
    await tester.pump();
    expect(BillerAvatar.current.value, BillerAvatar.paperBag);
    await tester.tap(find.byKey(const ValueKey('avatar-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('avatar-done')), findsNothing);
    BillerAvatar.current.value = BillerAvatar.round;
    await BillerAvatar.load();
    expect(BillerAvatar.current.value, BillerAvatar.paperBag);
  });

  testWidgets('an unknown saved avatar falls back to the round mic', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'storely_biller_avatar': 'smile'});
    await BillerAvatar.load();
    expect(BillerAvatar.current.value, BillerAvatar.round);
  });

  for (final locale in ['en', 'hi']) {
    for (final dark in [false, true]) {
      testWidgets('manual and avatar sheet fit a small phone at 200% text '
          '($locale, ${dark ? 'dark' : 'light'})', (tester) async {
        final l = lookupAppLocalizations(Locale(locale));
        await show(
          tester,
          const BillingManualScreen(),
          locale: locale,
          scale: 2,
          dark: dark,
          size: const Size(320, 568),
        );
        for (final tab in [l.manualVoice, l.items, l.bill]) {
          await tester.tap(find.widgetWithText(Tab, tab));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          for (var i = 0; i < 12; i++) {
            await tester.drag(
              find.byType(ListView).last,
              const Offset(0, -400),
            );
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(tester.takeException(), isNull, reason: tab);
        }
        showAvatarSheet(tester.element(find.byType(TabBar)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        expect(find.text(l.avatarTitle), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
