import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/settings_search.dart';
import 'package:storely/screens/store/reminders_screen.dart';
import 'package:storely/services/reminder_service.dart';
import 'package:storely/theme/app_theme.dart';

class _Scheduled {
  final int id;
  final String title;
  final String body;
  final DateTime firstAt;
  final String payload;
  _Scheduled(this.id, this.title, this.body, this.firstAt, this.payload);
}

class FakeScheduler implements ReminderScheduler {
  bool allow = true;
  bool exactAllowed = false;
  final exactFlags = <int, bool>{};
  String? launch;
  void Function(String?)? tap;
  final scheduled = <int, _Scheduled>{};
  final cancelled = <int>[];

  @override
  Future<void> initialize(void Function(String? payload) onTap) async =>
      tap = onTap;

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Future<bool> requestPermission() async => allow;

  @override
  Future<bool> canScheduleExact() async => exactAllowed;

  @override
  Future<bool> requestExact() async => exactAllowed = true;

  @override
  Future<void> scheduleDaily({
    required bool exact,
    required int id,
    required String title,
    required String body,
    required DateTime firstAt,
    required String payload,
    required String channelName,
    required String channelDescription,
  }) async {
    exactFlags[id] = exact;
    scheduled[id] = _Scheduled(id, title, body, firstAt, payload);
  }

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
    cancelled.add(id);
  }
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final hi = lookupAppLocalizations(const Locale('hi'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('messages say nothing when there is nothing to remind about', () {
    const none = ReminderFacts(dueCustomers: 0);
    expect(
      reminderMessage(ReminderKind.dues, none, en, private: false),
      isNull,
    );
    expect(
      reminderMessage(ReminderKind.lowStock, none, en, private: false),
      isNull,
    );
    expect(
      reminderMessage(ReminderKind.dailySales, none, en, private: false)!.title,
      "Today's sales",
    );
    // Staff never see dues.
    expect(
      reminderMessage(
        ReminderKind.dues,
        const ReminderFacts(),
        en,
        private: false,
      ),
      isNull,
    );
  });

  test(
    'dues and stock messages in English and Hindi; app lock hides money',
    () {
      const facts = ReminderFacts(
        dueCustomers: 3,
        dueAmount: 12500,
        lowStockCount: 1,
      );
      final dues = reminderMessage(
        ReminderKind.dues,
        facts,
        en,
        private: false,
      )!;
      expect(dues.body, startsWith('₹'));
      expect(dues.body, endsWith('to collect from 3 customers.'));
      expect(
        reminderMessage(ReminderKind.dues, facts, en, private: true)!.body,
        '3 customers still owe you money.',
      );
      expect(
        reminderMessage(ReminderKind.lowStock, facts, en, private: false)!.body,
        '1 item is low on stock.',
      );
      expect(
        reminderMessage(ReminderKind.dues, facts, hi, private: true)!.body,
        '3 ग्राहकों से पैसे लेने बाकी हैं।',
      );
      expect(
        reminderMessage(ReminderKind.lowStock, facts, hi, private: true)!.title,
        'कम स्टॉक',
      );
    },
  );

  test('next reminder time is always in the future', () {
    final now = DateTime(2026, 12, 31, 21, 0);
    expect(nextReminderTime(now, 21 * 60), DateTime(2027, 1, 1, 21, 0));
    expect(nextReminderTime(now, 21 * 60 + 1), DateTime(2026, 12, 31, 21, 1));
    expect(nextReminderTime(now, 9 * 60), DateTime(2027, 1, 1, 9, 0));
  });

  test('only known payloads open a screen', () async {
    final fake = FakeScheduler()..launch = 'dues';
    final service = ReminderService(
      fake,
      facts: () async => const ReminderFacts(),
    );
    await service.init();
    expect(service.openRequest.value, ReminderKind.dues);
    service.openRequest.value = null;
    fake.tap!('../../evil');
    expect(service.openRequest.value, isNull);
    fake.tap!('low_stock');
    expect(service.openRequest.value, ReminderKind.lowStock);
  });

  test(
    'enable, change time, disable; refused permission saves nothing',
    () async {
      var facts = const ReminderFacts(dueCustomers: 2, dueAmount: 500);
      final fake = FakeScheduler()..allow = false;
      final service = ReminderService(fake, facts: () async => facts);

      expect(await service.enable(ReminderKind.dues, 10 * 60), isFalse);
      expect(
        (await ReminderSettings.load())[ReminderKind.dues].enabled,
        isFalse,
      );
      expect(fake.scheduled, isEmpty);

      fake.allow = true;
      expect(await service.enable(ReminderKind.dues, 10 * 60), isTrue);
      final set = fake.scheduled[ReminderKind.dues.notificationId]!;
      expect(set.payload, 'dues');
      expect(set.firstAt.hour, 10);
      expect(
        fake.scheduled.containsKey(ReminderKind.dailySales.notificationId),
        isFalse,
      );

      await service.setTime(ReminderKind.dues, 18 * 60 + 30);
      final moved = fake.scheduled[ReminderKind.dues.notificationId]!;
      expect((moved.firstAt.hour, moved.firstAt.minute), (18, 30));

      // Once everything is paid, the reminder stops until there are dues again.
      facts = const ReminderFacts(dueCustomers: 0);
      await service.refresh();
      expect(fake.scheduled, isEmpty);

      facts = const ReminderFacts(dueCustomers: 1, dueAmount: 10);
      await service.refresh();
      expect(fake.scheduled, hasLength(1));
      await service.disable(ReminderKind.dues);
      expect(fake.scheduled, isEmpty);
      final saved = (await ReminderSettings.load())[ReminderKind.dues];
      expect((saved.enabled, saved.minuteOfDay), (false, 18 * 60 + 30));
    },
  );

  test('settings search finds reminders in both languages', () {
    expect(
      matchesSettingsSearch('notification', SettingsSearchTarget.reminders),
      isTrue,
    );
    expect(
      matchesSettingsSearch('रिमाइंडर', SettingsSearchTarget.reminders),
      isTrue,
    );
  });

  testWidgets('the Reminders screen turns a reminder on and shows its time', (
    tester,
  ) async {
    final fake = FakeScheduler();
    final service = ReminderService(
      fake,
      facts: () async => const ReminderFacts(lowStockCount: 4),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RemindersScreen(service: service),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Low stock'), findsOneWidget);
    expect(find.byKey(const ValueKey('reminder-time-low_stock')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('reminder-low_stock')));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('reminder-time-low_stock')),
      findsOneWidget,
    );
    expect(find.text('Time: 9:00 AM'), findsOneWidget);
    expect(fake.exactFlags[ReminderKind.lowStock.notificationId], isFalse);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('reminder-exact')), findsNothing);
    expect(fake.exactFlags[ReminderKind.lowStock.notificationId], isTrue);
    expect(
      fake.scheduled[ReminderKind.lowStock.notificationId]!.body,
      '4 items are low on stock.',
    );

    fake.allow = false;
    await tester.tap(find.byKey(const ValueKey('reminder-sales')));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.textContaining('Allow notifications'), findsOneWidget);
    expect(
      fake.scheduled.containsKey(ReminderKind.dailySales.notificationId),
      isFalse,
    );
  });
}
