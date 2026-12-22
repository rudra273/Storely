import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/screens/ai/living_mic.dart';

void main() {
  final level = ValueNotifier<double>(0);
  Future<void> show(WidgetTester tester, MicMood mood, {bool still = false}) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: Scaffold(
              body: Center(
                child: LivingMic(mood: mood, level: level, onTap: () {}),
              ),
            ),
          ),
        ),
      );
  double widest(WidgetTester tester) => tester
      .widgetList<Transform>(
        find.descendant(
          of: find.byType(LivingMic),
          matching: find.byType(Transform),
        ),
      )
      .map((t) => t.transform.storage[0])
      .reduce((a, b) => a > b ? a : b);

  testWidgets('every step has its own icon, no words, and a spoken label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final (mood, icon, label) in [
      (MicMood.waiting, Icons.mic_rounded, 'Please wait…'),
      (MicMood.searching, Icons.search_rounded, 'Searching your items'),
      (MicMood.choosing, Icons.touch_app_rounded, 'Choose an item'),
      (MicMood.adding, Icons.check_rounded, 'Added to this draft'),
      (MicMood.missed, Icons.mic_off_rounded, null),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await show(tester, mood);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byIcon(icon), findsOneWidget, reason: '$mood');
      expect(find.byType(Text), findsNothing);
      if (label != null) {
        expect(find.bySemanticsLabel(RegExp(label)), findsOneWidget);
      }
    }
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  testWidgets('the rings follow the voice', (tester) async {
    level.value = 0;
    await show(tester, MicMood.listening);
    await tester.pump(const Duration(milliseconds: 300));
    final quiet = widest(tester);
    level.value = 1;
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(widest(tester), greaterThan(quiet + .5));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the tick is seen before listening starts again', (tester) async {
    await show(tester, MicMood.adding);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await show(tester, MicMood.listening);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('nothing moves when animations are off', (tester) async {
    await show(tester, MicMood.searching, still: true);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
    await show(tester, MicMood.adding, still: true);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });
}
