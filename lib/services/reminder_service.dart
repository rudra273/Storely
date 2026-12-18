import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color, Locale, TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/bill_totals.dart' show roundMoney;
import '../utils/money.dart';
import 'app_log.dart';
import 'app_settings_service.dart';
import 'cloud_service.dart';

/// The three daily reminders a shop owner can turn on (Store → Reminders).
enum ReminderKind {
  dailySales(901, 'sales', 21 * 60),
  dues(902, 'dues', 10 * 60),
  lowStock(903, 'low_stock', 9 * 60);

  const ReminderKind(this.notificationId, this.storageId, this.defaultMinute);

  final int notificationId;

  /// Also the notification payload: only these fixed values are ever acted on.
  final String storageId;
  final int defaultMinute;

  static ReminderKind? fromPayload(String? payload) {
    for (final kind in values) {
      if (kind.storageId == payload) return kind;
    }
    return null;
  }
}

@immutable
class ReminderSetting {
  final bool enabled;

  /// Minutes after midnight, phone time.
  final int minuteOfDay;

  const ReminderSetting({required this.enabled, required this.minuteOfDay});

  TimeOfDay get time =>
      TimeOfDay(hour: minuteOfDay ~/ 60, minute: minuteOfDay % 60);

  static int minuteOf(TimeOfDay time) => time.hour * 60 + time.minute;
}

/// Reminder choices are per phone (not synced): each person picks their own.
class ReminderSettings {
  final Map<ReminderKind, ReminderSetting> _byKind;

  const ReminderSettings(this._byKind);

  ReminderSetting operator [](ReminderKind kind) =>
      _byKind[kind] ??
      ReminderSetting(enabled: false, minuteOfDay: kind.defaultMinute);

  int get enabledCount =>
      ReminderKind.values.where((kind) => this[kind].enabled).length;

  static String _onKey(ReminderKind kind) => 'reminder_${kind.storageId}_on';
  static String _minuteKey(ReminderKind kind) =>
      'reminder_${kind.storageId}_minute';

  static Future<ReminderSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ReminderSettings({
      for (final kind in ReminderKind.values)
        kind: ReminderSetting(
          enabled: prefs.getBool(_onKey(kind)) ?? false,
          minuteOfDay:
              _validMinute(prefs.getInt(_minuteKey(kind))) ??
              kind.defaultMinute,
        ),
    });
  }

  static Future<void> save(ReminderKind kind, ReminderSetting setting) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onKey(kind), setting.enabled);
    await prefs.setInt(_minuteKey(kind), setting.minuteOfDay);
  }

  static int? _validMinute(int? value) =>
      value != null && value >= 0 && value < 24 * 60 ? value : null;
}

/// What the reminders say, read from this phone's data when they are set.
@immutable
class ReminderFacts {
  /// Null when this person may not see dues (staff).
  final int? dueCustomers;
  final double dueAmount;
  final int lowStockCount;

  const ReminderFacts({
    this.dueCustomers,
    this.dueAmount = 0,
    this.lowStockCount = 0,
  });
}

/// The title and text of one reminder, or null when there is nothing to say
/// (no dues, no low stock) so no reminder is set.
({String title, String body})? reminderMessage(
  ReminderKind kind,
  ReminderFacts facts,
  AppLocalizations l10n, {
  required bool private,
}) {
  switch (kind) {
    case ReminderKind.dailySales:
      return (title: l10n.remSalesTitle, body: l10n.remSalesBody);
    case ReminderKind.dues:
      final count = facts.dueCustomers ?? 0;
      if (count == 0) return null;
      return (
        title: l10n.remDues,
        body: private
            ? l10n.remDuesBodyPrivate(count)
            : l10n.remDuesBody(count, rupees(facts.dueAmount, decimals: 0)),
      );
    case ReminderKind.lowStock:
      if (facts.lowStockCount == 0) return null;
      return (
        title: l10n.remLowStock,
        body: l10n.remLowStockBody(facts.lowStockCount),
      );
  }
}

/// The next time [minuteOfDay] comes round, strictly after [now].
DateTime nextReminderTime(DateTime now, int minuteOfDay) {
  var at = DateTime(
    now.year,
    now.month,
    now.day,
    minuteOfDay ~/ 60,
    minuteOfDay % 60,
  );
  if (!at.isAfter(now)) {
    at = DateTime(at.year, at.month, at.day + 1, at.hour, at.minute);
  }
  return at;
}

/// Talks to the phone's notification system; replaced in tests.
abstract class ReminderScheduler {
  Future<void> initialize(void Function(String? payload) onTap);
  Future<String?> launchPayload();
  Future<bool> requestPermission();

  /// Whether Android lets reminders fire at the exact minute.
  Future<bool> canScheduleExact();

  /// Opens Android's "Alarms & reminders" setting for Storely.
  Future<bool> requestExact();
  Future<void> scheduleDaily({
    required bool exact,
    required int id,
    required String title,
    required String body,
    required DateTime firstAt,
    required String payload,
    required String channelName,
    required String channelDescription,
  });
  Future<void> cancel(int id);
}

class LocalNotificationScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> initialize(void Function(String? payload) onTap) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_reminder'),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
  }

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return null;
    return details!.notificationResponse?.payload;
  }

  @override
  Future<bool> requestPermission() async {
    final android = _android;
    if (android == null) return false;
    if (await android.areNotificationsEnabled() == true) return true;
    return await android.requestNotificationsPermission() ?? false;
  }

  @override
  Future<bool> canScheduleExact() async =>
      await _android?.canScheduleExactNotifications() ?? false;

  @override
  Future<bool> requestExact() async =>
      await _android?.requestExactAlarmsPermission() ?? false;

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
  }) {
    // Scheduled in UTC, repeating at the same clock time: right for Indian
    // time, which has no daylight saving. Exact only when the user allowed it.
    return _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(firstAt, tz.UTC),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'store_reminders',
          channelName,
          channelDescription: channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          color: const Color(0xFFFFC21A),
        ),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);
}

/// Sets the daily reminders from this phone's data. Android shows them even
/// when the app is closed; [refresh] runs on every open so numbers stay fresh.
class ReminderService {
  static final instance = ReminderService(LocalNotificationScheduler());

  ReminderService(this._scheduler, {Future<ReminderFacts> Function()? facts})
    : _loadFactsOverride = facts;

  final ReminderScheduler _scheduler;
  final Future<ReminderFacts> Function()? _loadFactsOverride;
  bool _initialized = false;
  Future<void> _queue = Future.value();

  /// A reminder the user tapped; the app shell opens its screen and clears it.
  final openRequest = ValueNotifier<ReminderKind?>(null);

  Future<void> init() async {
    if (_initialized) return;
    try {
      await _scheduler.initialize(_onTap);
      _initialized = true;
      _onTap(await _scheduler.launchPayload());
    } catch (error, stack) {
      AppLog.error('Reminders init', error, stack);
    }
  }

  void _onTap(String? payload) {
    final kind = ReminderKind.fromPayload(payload);
    if (kind != null) openRequest.value = kind;
  }

  /// Turns a reminder on; false when the phone will not allow notifications.
  Future<bool> enable(ReminderKind kind, int minuteOfDay) async {
    await init();
    if (!await _scheduler.requestPermission()) return false;
    await ReminderSettings.save(
      kind,
      ReminderSetting(enabled: true, minuteOfDay: minuteOfDay),
    );
    await refresh();
    return true;
  }

  Future<void> disable(ReminderKind kind) async {
    final current = (await ReminderSettings.load())[kind];
    await ReminderSettings.save(
      kind,
      ReminderSetting(enabled: false, minuteOfDay: current.minuteOfDay),
    );
    await refresh();
  }

  Future<void> setTime(ReminderKind kind, int minuteOfDay) async {
    final current = (await ReminderSettings.load())[kind];
    await ReminderSettings.save(
      kind,
      ReminderSetting(enabled: current.enabled, minuteOfDay: minuteOfDay),
    );
    await refresh();
  }

  Future<bool> exactAllowed() async {
    await init();
    try {
      return await _scheduler.canScheduleExact();
    } catch (error, stack) {
      AppLog.error('Reminders exact check', error, stack);
      return false;
    }
  }

  /// Asks Android for on-time reminders, then re-sets them either way.
  Future<bool> allowExact() async {
    await init();
    final allowed = await _scheduler.requestExact();
    await refresh();
    return allowed;
  }

  /// Cancels every scheduled reminder (signing out: they carry the shop's
  /// customer names and amounts). Calls run one at a time.
  Future<void> cancelAll() {
    final next = _queue.then((_) async {
      await init();
      if (!_initialized) return;
      for (final kind in ReminderKind.values) {
        await _scheduler.cancel(kind.notificationId);
      }
    });
    _queue = next.catchError((Object error, StackTrace stack) {
      AppLog.error('Reminders cancel', error, stack);
    });
    return _queue;
  }

  /// Re-sets every reminder with today's numbers. Calls run one at a time.
  Future<void> refresh() {
    final next = _queue.then((_) => _refresh());
    _queue = next.catchError((Object error, StackTrace stack) {
      AppLog.error('Reminders refresh', error, stack);
    });
    return _queue;
  }

  Future<void> _refresh() async {
    await init();
    if (!_initialized) return;
    final settings = await ReminderSettings.load();
    final access = CloudService.instance.mobileAccess;
    if (settings.enabledCount == 0 ||
        (CloudService.instance.state.value.isSignedIn && !access.owner)) {
      for (final kind in ReminderKind.values) {
        await _scheduler.cancel(kind.notificationId);
      }
      return;
    }
    final facts = await (_loadFactsOverride ?? _loadFacts)();
    final l10n = _localizations();
    final private = AppSettingsService.instance.appLockEnabled;
    final now = DateTime.now();
    final exact = await _scheduler.canScheduleExact();
    for (final kind in ReminderKind.values) {
      final setting = settings[kind];
      final message = setting.enabled
          ? reminderMessage(kind, facts, l10n, private: private)
          : null;
      if (message == null) {
        await _scheduler.cancel(kind.notificationId);
        continue;
      }
      await _scheduler.scheduleDaily(
        exact: exact,
        id: kind.notificationId,
        title: message.title,
        body: message.body,
        firstAt: nextReminderTime(now, setting.minuteOfDay),
        payload: kind.storageId,
        channelName: l10n.remChannel,
        channelDescription: l10n.remChannelHint,
      );
    }
  }

  static AppLocalizations _localizations() {
    final chosen = AppSettingsService.instance.locale;
    final phone = PlatformDispatcher.instance.locale.languageCode;
    return lookupAppLocalizations(
      chosen ?? Locale(phone == 'hi' ? 'hi' : 'en'),
    );
  }

  static Future<ReminderFacts> _loadFacts() async {
    final db = DatabaseHelper.instance;
    final settings = await ReminderSettings.load();
    final cloud = CloudService.instance.state.value;
    final canSeeDues =
        cloud.isAdmin && (db.isAdminMutationAllowed?.call() ?? true);
    int? dueCustomers;
    var dueAmount = 0.0;
    if (canSeeDues && settings[ReminderKind.dues].enabled) {
      final rows = (await db.receivablesAgeing())
          .where((row) => row.total > 0.005)
          .toList();
      dueCustomers = rows.length;
      dueAmount = roundMoney(rows.fold(0.0, (sum, row) => sum + row.total));
    }
    var lowStock = 0;
    if (settings[ReminderKind.lowStock].enabled) {
      final scope = await db.captureCheckoutScope();
      lowStock = await db.getLowStockCount(
        shopId: scope.shopId,
        threshold: await db.getLowStockThreshold(),
      );
    }
    return ReminderFacts(
      dueCustomers: dueCustomers,
      dueAmount: dueAmount,
      lowStockCount: lowStock,
    );
  }
}
