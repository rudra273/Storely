import 'package:flutter_test/flutter_test.dart';
import 'package:storely/theme/app_theme.dart';

/// SQLite runs outside the widget test's fake clock. Yield to it between
/// frames, advancing animations and debounce timers using simulated time.
Future<void> settleIo(WidgetTester tester, {int rounds = 8}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await waitForIo(
    tester,
    () => find.byType(AppSkeletonList).evaluate().isEmpty,
    reason: 'Expected the loading placeholders to disappear',
  );
}

/// Wait for observable state when a single action can start several writes.
/// Bound the wait and yield between attempts, even on a stalled screen.
Future<void> waitForIo(
  WidgetTester tester,
  bool Function() ready, {
  required String reason,
}) async {
  for (var attempt = 0; attempt < 200; attempt++) {
    if (ready()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(ready(), isTrue, reason: reason);
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settleIo(tester);
}

Future<void> enterField(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.enterText(finder, text);
  await settleIo(tester);
}

Future<void> waitForWidget(WidgetTester tester, Finder finder) => waitForIo(
  tester,
  () => finder.evaluate().isNotEmpty,
  reason: 'Expected to find $finder',
);
