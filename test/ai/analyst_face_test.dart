import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/screens/ai/analyst_face.dart';

/// Star rests when nothing happens, and stays still when animations are off.
void main() {
  Future<void> show(
    WidgetTester tester,
    AnalystMood mood, {
    bool still = false,
    bool animate = true,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: Center(
        child: AnalystFace(mood: mood, animate: animate),
      ),
    ),
  );

  for (final mood in AnalystMood.values) {
    testWidgets('${mood.name} draws, and stops when it should', (tester) async {
      await show(tester, mood);
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 15));
      await tester.pump();
      expect(
        tester.hasRunningAnimations,
        mood == AnalystMood.listening || mood == AnalystMood.thinking,
      );
      await show(tester, mood, still: true);
      expect(tester.hasRunningAnimations, isFalse);
      await show(tester, mood, animate: false);
      expect(tester.hasRunningAnimations, isFalse);
    });
  }
}
