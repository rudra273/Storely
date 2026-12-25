import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/screens/shared/app_status_widgets.dart';
import 'package:storely/services/app_status_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/fake_cloud.dart';

void main() {
  var now = DateTime(2026, 12, 25, 10);
  Map<String, Object?> reply = {};
  var calls = <Uri>[];
  var offline = false;

  Future<AppStatusService> service({String version = '1.1.0'}) async {
    final made = AppStatusService(
      apiUrl: 'https://api.test.invalid',
      version: () async => version,
      now: () => now,
      client: () => MockClient((request) async {
        calls.add(request.url);
        if (offline) throw http.ClientException('no internet');
        return jsonReply(reply);
      }),
    );
    await made.load();
    return made;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 12, 25, 10);
    reply = {};
    calls = [];
    offline = false;
  });

  test('versions compare by number, and unreadable ones are never older', () {
    expect(compareVersions('1.9.0', '1.10.0'), lessThan(0));
    expect(compareVersions('1.1.0+9', '1.1'), 0);
    expect(compareVersions('2.0', '1.9.9'), greaterThan(0));
    expect(compareVersions('dev', '9.9.9'), 0);
  });

  test('ask and must look at their own version only', () async {
    final app = await service();
    AppUpdate update(String mode, {String? latest, String? min}) {
      app.status = AppStatus(
        mode: mode,
        latestVersion: latest,
        minVersion: min,
      );
      return app.update;
    }

    expect(update('ask', latest: '1.2.0'), AppUpdate.ask);
    expect(app.pausesSync, isFalse);
    expect(update('ask', latest: '1.1.0'), AppUpdate.none);
    expect(update('must', latest: '1.2.0', min: '1.1.0'), AppUpdate.none);
    expect(update('must', latest: '1.2.0', min: '1.1.1'), AppUpdate.must);
    expect(app.pausesSync, isTrue);
    expect(update('none', latest: '9.0.0', min: '9.0.0'), AppUpdate.none);
    expect(update('something new', min: '9.0.0'), AppUpdate.none);
  });

  test(
    'asks the server at most every 15 minutes and keeps the answer',
    () async {
      reply = {'mode': 'must', 'min_version': '1.2.0', 'message_en': 'Update'};
      final app = await service();
      await app.refresh();
      await app.refresh();
      expect(calls, hasLength(1));
      expect(calls.single.toString(), 'https://api.test.invalid/v1/app/status');

      // Next start, no internet: still known. After the update: gone.
      offline = true;
      final again = await service();
      await again.refresh();
      expect(again.pausesSync, isTrue);
      expect((await service(version: '1.2.0')).pausesSync, isFalse);
    },
  );

  test(
    'an update that can wait is offered once a day for each version',
    () async {
      final app = await service();
      app.status = const AppStatus(mode: 'ask', latestVersion: '1.2.0');
      expect(app.shouldAsk, isTrue);
      await app.markAsked();
      expect(app.shouldAsk, isFalse);
      now = now.add(const Duration(days: 1));
      expect(app.shouldAsk, isTrue);
      await app.markAsked();
      app.status = const AppStatus(mode: 'ask', latestVersion: '1.3.0');
      expect(app.shouldAsk, isTrue);
    },
  );

  Widget screen(AppStatusService app, {Locale? locale, double text = 1}) =>
      MaterialApp(
        theme: StorelyTheme.light(),
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: AppStatusHost(
          service: app,
          child: Scaffold(body: AppStatusNotices(service: app)),
        ),
      );

  testWidgets('a required update can be put off, and Home keeps saying why', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    reply = {
      'mode': 'must',
      'min_version': '1.2.0',
      'message_en': 'This version has a sync problem.',
      'maintenance': true,
    };
    await tester.pumpWidget(screen(await service(), text: 2));
    await tester.pumpAndSettle();
    expect(find.text('Please update Storely'), findsOneWidget);
    expect(find.text('This version has a sync problem.'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('app-update-later')));
    await tester.tap(find.text('Keep billing for now'));
    await tester.pumpAndSettle();
    expect(find.text('Please update Storely'), findsNothing);
    expect(find.byKey(const ValueKey('home-update-row')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-maintenance')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a closed notice stays closed until the text changes', (
    tester,
  ) async {
    reply = {
      'notice_en': 'Sync pauses tonight',
      'notice_hi': 'आज रात सिंक रुकेगा',
    };
    final app = await service();
    await tester.pumpWidget(screen(app, locale: const Locale('hi')));
    await tester.pumpAndSettle();
    expect(find.text('आज रात सिंक रुकेगा'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-notice')), findsNothing);
    expect((await service()).openNotice(hindi: false), isEmpty);
    app.status = const AppStatus(noticeEn: 'Another');
    expect(app.openNotice(hindi: true), 'Another');
  });

  testWidgets('nothing to say takes no room', (tester) async {
    await tester.pumpWidget(screen(await service()));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppStatusNotices)).height, 0);
  });
}
