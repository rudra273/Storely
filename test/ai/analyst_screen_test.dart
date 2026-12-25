import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/l10n/app_localizations_en.dart';
import 'package:storely/screens/ai/storely_ai.dart';
import 'package:storely/services/ai/ai_dictation.dart';
import 'package:storely/services/ai/ai_messages.dart' show ReportReason;
import 'package:storely/services/ai/biller_live.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/ai_contract.dart';
import '../support/fake_cloud.dart';
import '../support/test_database.dart';
import '../support/widget_io.dart';

/// The chat page with a scripted server and a mocked speech service.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final db = DatabaseHelper.instance;
  final l = AppLocalizationsEn();
  late CloudState cloudState;
  late FakeCloud cloud;
  late String shop;
  late List<Json> asked;
  late List<String> speech;
  late Completer<String?> heard;
  var hears = true, allowed = true;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUpAll(initTestDatabase);
  setUp(() async {
    cloudState = CloudService.instance.state.value;
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'storely_ai_notice.${cloudUser['id']}': 1,
    });
    await resetTestDatabase('analyst-screen.db');
    hears = allowed = true;
    asked = [];
    speech = [];
    heard = Completer();
    messenger.setMockMethodCallHandler(AiDictation.channel, (call) async {
      speech.add(call.method);
      return switch (call.method) {
        'available' => hears,
        'listen' => await heard.future,
        _ => null,
      };
    });
    messenger.setMockMethodCallHandler(PhoneMic.channel, (call) async {
      speech.add(call.method);
      return allowed;
    });
  });
  tearDown(() async {
    messenger.setMockMethodCallHandler(AiDictation.channel, null);
    messenger.setMockMethodCallHandler(PhoneMic.channel, null);
    CloudService.instance.setBackendForTesting(null);
    CloudService.instance.state.value = cloudState;
    db.onDatabaseChanged = null;
    await disposeTestDatabase();
  });

  Future<void> open(
    WidgetTester tester, {
    Map<String, Object?>? access,
    double scale = 1,
    Size size = const Size(390, 844),
    String? Function(String key)? saved,
    ThemeData? theme,
  }) async {
    cloud = FakeCloud(userAgent: 'StorelyApp/1.1.0+9');
    addTearDown(cloud.dispose);
    final claims = base64Url.encode(
      utf8.encode(jsonEncode({'sub': cloudUser['id']})),
    );
    cloud.routes['POST /v1/auth/login'] = (_) =>
        jsonReply({...cloudTokens, 'access_token': 'test.$claims.test'});
    await tester.runAsync(cloud.signIn);
    shop = (await tester.runAsync(db.currentShopId))!;
    cloud.routes['GET /v1/shops/$shop/ai/access'] = (_) =>
        jsonReply(access ?? aiAccessReply());
    cloud.routes['POST /v1/shops/$shop/ai/chat'] = (request) {
      final body = jsonDecode(request.body) as Json;
      asked.add(body);
      return jsonReply({
        'v': 3,
        'conversation_id': body['conversation_id'],
        'turn_id': body['turn_id'],
        'step': body['step'],
        'status': 'answer',
        'answer': 'An answer.',
        'cards': <String>[],
        'append': [
          {'type': 'question', 'text': body['question']},
          {'type': 'answer', 'text': 'An answer.'},
        ],
        'access': aiAccessReply(),
      });
    };
    if (saved != null) {
      final role = CloudService.instance.state.value.isAdmin
          ? 'admin'
          : 'staff';
      final key = 'storely.ai.1.${cloudUser['id']}.$shop.$role';
      FlutterSecureStorage.setMockInitialValues({key: saved(key)!});
    }
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const StorelyAiPage(),
      ),
    );
    await settleIo(tester, rounds: 15);
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  final mic = find.byTooltip(l.aiMicSpeak);
  String box(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  testWidgets('spoken words can be edited and are sent only with Send', (
    tester,
  ) async {
    await open(tester);
    // Opening the page asks for nothing.
    expect(speech, ['available']);
    await tester.tap(mic);
    await settleIo(tester);
    expect(speech, ['available', 'permission', 'listen']);
    await messenger.handlePlatformMessage(
      AiDictation.channel.name,
      AiDictation.channel.codec.encodeMethodCall(
        const MethodCall('words', 'who owes'),
      ),
      (_) {},
    );
    await tester.pump();
    expect(box(tester), 'who owes');
    await tester.tap(find.byTooltip(l.aiMicFinish));
    heard.complete('who owes me money');
    await settleIo(tester);
    expect(speech.last, 'finish');
    expect(box(tester), 'who owes me money');
    expect(asked, isEmpty);

    await tester.enterText(find.byType(TextField), 'who owes me most');
    await tester.pump();
    expect(asked, isEmpty);
    await tester.tap(find.byTooltip('Send'));
    await settleIo(tester, rounds: 15);
    expect(asked.single['question'], 'who owes me most');
    expect(messageProblem('chat_request', asked.single), isNull);
    await leave(tester);
  });

  testWidgets('no speech service hides the mic; a refusal is explained', (
    tester,
  ) async {
    hears = false;
    await open(tester);
    expect(mic, findsNothing);
    expect(find.byTooltip('Send'), findsOneWidget);
    await leave(tester);

    hears = true;
    allowed = false;
    await open(tester);
    await tester.tap(mic);
    await settleIo(tester);
    expect(speech, isNot(contains('listen')));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(mic, findsOneWidget);
    await leave(tester);
  });

  testWidgets('leaving the app stops listening and keeps nothing', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(mic);
    await settleIo(tester);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settleIo(tester);
    expect(speech.last, 'cancel');
    heard.complete('too late');
    await settleIo(tester);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settleIo(tester);
    expect(box(tester), isNot(contains('too late')));
    expect(asked, isEmpty);
    await leave(tester);
  });

  testWidgets('a new notice version is shown before anything is sent, and '
      'fits a small phone at 200% text', (tester) async {
    await open(
      tester,
      access: {...aiAccessReply(), 'notice_version': 2},
      scale: 2,
      size: const Size(320, 568),
    );
    Future<void> send() async {
      await tester.enterText(find.byType(TextField), 'hello');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await settleIo(tester, rounds: 20);
    }

    await send();
    expect(find.byKey(const ValueKey('ai-notice')), findsOneWidget);
    expect(tester.takeException(), isNull);
    final agree = find.byKey(const ValueKey('ai-notice-agree'));
    expect(tester.getSize(agree).height, greaterThanOrEqualTo(48));
    await tester.tap(find.text(l.aiNoticeLater));
    await settleIo(tester);
    expect(asked, isEmpty);

    await send();
    await tester.tap(agree);
    await settleIo(tester, rounds: 15);
    expect(asked, hasLength(1));
    await send();
    expect(find.byKey(const ValueKey('ai-notice')), findsNothing);
    expect(asked, hasLength(2));
    await leave(tester);
  });

  testWidgets('chats saved by the previous version are all kept, and their '
      'memory is converted once', (tester) async {
    final old = aiCases(
      'analyst',
    ).firstWhere((c) => c['id'] == 'analyst-convert-v2');
    Json thread(String id, Object? history) => {
      'id': id,
      'title': 'Chat $id',
      'date': DateTime.now().toIso8601String(),
      'messages': [
        {
          'id': 'm$id',
          'q': 'Question $id',
          'kind': 'chat',
          'answer': 'Old $id',
        },
      ],
      'history': ?history,
    };
    late String key;
    await open(
      tester,
      saved: (k) {
        key = k;
        return jsonEncode({
          'language': 'auto',
          'chats': [
            thread('one', old['v2']),
            thread('two', ['not readable']),
            thread('three', null),
          ],
        });
      },
    );
    final stored =
        jsonDecode(
              (await tester.runAsync<String?>(
                () => const FlutterSecureStorage().read(key: key),
              ))!,
            )
            as Json;
    final chats = (stored['chats'] as List).cast<Json>();
    expect([for (final c in chats) c['id']], ['one', 'two', 'three']);
    expect(chats.first['memory'], old['v3']);
    expect(chats.any((c) => c.containsKey('history')), isFalse);
    expect(chats[1]['messages'], thread('two', null)['messages']);

    await tester.tap(find.text('Chat one'));
    await settleIo(tester);
    await tester.enterText(find.byType(TextField), 'and now?');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await settleIo(tester, rounds: 15);
    expect(asked.single['history'], old['v3']);
    expect(asked.single['conversation_id'], 'one');
    await leave(tester);
  });

  group('Report this answer', () {
    late String storageKey;
    final send = find.byKey(const ValueKey('ai-report-send'));
    final note = find.byKey(const ValueKey('ai-report-note'));
    String route() => 'POST /v1/shops/$shop/ai/reports';
    int sent() => cloud.calls.where((c) => c == route()).length;

    Future<void> menu(WidgetTester tester) async {
      await tester.ensureVisible(find.byTooltip('Feedback'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Feedback'));
      await tester.pumpAndSettle();
    }

    /// Opens a chat saved by the version before reports, then the sheet.
    Future<void> openSheet(
      WidgetTester tester, {
      String question = 'Who owes me money?',
      String answer = 'Ramesh owes ₹500.',
      List<Json> cards = const [],
      double scale = 1,
      Size size = const Size(390, 844),
      ThemeData? theme,
    }) async {
      await open(
        tester,
        scale: scale,
        size: size,
        theme: theme,
        saved: (key) {
          storageKey = key;
          return jsonEncode({
            'language': 'auto',
            'chats': [
              {
                'id': 'one',
                'title': 'Chat one',
                'date': DateTime.now().toIso8601String(),
                'messages': [
                  {
                    'id': 'm1',
                    'q': question,
                    'kind': 'chat',
                    'answer': answer,
                    'cards': cards,
                    'feedback': 'Something is wrong',
                  },
                ],
              },
            ],
          });
        },
      );
      await tester.scrollUntilVisible(
        find.text('Chat one'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(find.text('Chat one'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chat one'));
      await settleIo(tester);
      await menu(tester);
      expect(find.text('This was helpful'), findsOneWidget);
      expect(find.text('Something is wrong'), findsNothing);
      await tester.tap(find.text(l.aiReportTitle));
      await tester.pumpAndSettle();
      expect(send, findsOneWidget);
    }

    Future<Json> message(WidgetTester tester) async {
      final stored = await tester.runAsync<String?>(
        () => const FlutterSecureStorage().read(key: storageKey),
      );
      final chats = (jsonDecode(stored!) as Json)['chats'] as List;
      return ((chats.first as Json)['messages'] as List).first as Json;
    }

    testWidgets('nothing is sent before the button; one report is sent and '
        'the answer is marked', (tester) async {
      await openSheet(
        tester,
        cards: [
          {
            'kind': 'dues',
            'title': 'Dues',
            'rows': [
              {'name': 'Ramesh', 'value': '₹500'},
            ],
          },
        ],
      );
      final reply = Completer<http.Response>();
      cloud.routes[route()] = (_) => reply.future;
      expect(find.text(l.aiReportSent), findsOneWidget);
      await tester.tap(find.text(l.aiReportOffensive));
      await tester.enterText(note, '  Wrong total  ');
      await settleIo(tester);
      expect(sent(), 0);

      // Two taps before the button has had time to redraw.
      await tester.tap(send);
      await tester.tap(send);
      await settleIo(tester);
      expect(sent(), 1);
      expect(tester.widget<FilledButton>(send).onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(send);
      await settleIo(tester);
      expect(sent(), 1);
      expect(cloud.bodies[route()], {
        'client': 'android',
        'app_version': '1.1.0+9',
        'reason': 'offensive',
        'note': 'Wrong total',
        'question': 'Who owes me money?',
        'answer': 'Ramesh owes ₹500.\nDues\nRamesh  ₹500',
      });

      reply.complete(http.Response('', 204));
      await settleIo(tester);
      expect(send, findsNothing);
      expect(find.text(l.aiReportThanks), findsOneWidget);
      expect(find.text(l.aiReported), findsOneWidget);
      expect((await message(tester))['reported'], true);

      await menu(tester);
      await tester.tap(find.text(l.aiReportTitle), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(send, findsNothing);
      await leave(tester);
    });

    testWidgets('long text is cut to what the server takes', (tester) async {
      await openSheet(tester, question: '😀' * 2100, answer: 'a' * 8100);
      cloud.routes[route()] = (_) => http.Response('', 204);
      // 300 letters as they look, 600 code points.
      await tester.enterText(note, 'कि' * 300);
      await tester.ensureVisible(send);
      await tester.tap(send);
      await settleIo(tester);
      final body = cloud.bodies[route()] as Json;
      expect(body['reason'], 'wrong');
      expect((body['note'] as String).runes, hasLength(500));
      expect(body['question'], '😀' * 2000);
      expect(body['answer'], 'a' * 8000);
      await leave(tester);
    });

    testWidgets('a failure keeps the text and can be tried again', (
      tester,
    ) async {
      await openSheet(tester);
      cloud.routes[route()] = (_) =>
          failureReply(503, 'ai_report_failed', 'No email');
      await tester.enterText(note, 'Wrong name');
      await tester.tap(send);
      await settleIo(tester);
      expect(find.text(l.aiReportFailed), findsOneWidget);
      expect(find.text('Wrong name'), findsOneWidget);
      expect(find.text(l.aiReported), findsNothing);

      cloud.routes[route()] = (_) => throw http.ClientException('offline');
      await tester.tap(send);
      await settleIo(tester);
      expect(find.text(l.aiReportFailed), findsOneWidget);

      cloud.routes[route()] = (_) =>
          failureReply(429, 'ai_report_limit', 'Limit');
      await tester.tap(send);
      await settleIo(tester);
      expect(find.text(l.aiReportLimit), findsOneWidget);
      expect(find.text(l.aiReportFailed), findsNothing);
      expect(find.text('Wrong name'), findsOneWidget);

      cloud.routes[route()] = (_) => http.Response('', 204);
      await tester.tap(send);
      await settleIo(tester);
      expect(sent(), 4);
      expect((cloud.bodies[route()] as Json)['note'], 'Wrong name');
      expect(find.text(l.aiReported), findsOneWidget);
      await leave(tester);
    });

    testWidgets('closing the sheet while sending still tells the result', (
      tester,
    ) async {
      await openSheet(tester);
      var reply = Completer<http.Response>();
      cloud.routes[route()] = (_) => reply.future;
      Future<void> sendAndClose() async {
        await tester.tap(send);
        await settleIo(tester);
        await tester.tapAt(const Offset(20, 20));
        await settleIo(tester);
        expect(send, findsNothing);
      }

      await sendAndClose();
      // The answer cannot be reported again while its report is on its way.
      await menu(tester);
      await tester.tap(find.text(l.aiReportTitle), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(send, findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      reply.complete(failureReply(503, 'ai_report_failed', 'No email'));
      await settleIo(tester);
      expect(find.text(l.aiReportFailed), findsOneWidget);
      expect(find.byType(StorelyAiPage), findsOneWidget);

      reply = Completer();
      await menu(tester);
      await tester.tap(find.text(l.aiReportTitle));
      await tester.pumpAndSettle();
      await sendAndClose();
      reply.complete(http.Response('', 204));
      await settleIo(tester);
      expect(find.text(l.aiReported), findsOneWidget);
      expect(find.byType(StorelyAiPage), findsOneWidget);
      expect(sent(), 2);
      await leave(tester);
    });

    for (final dark in [false, true]) {
      testWidgets('fits a small phone at 200% text above the keyboard, '
          '${dark ? 'dark' : 'light'}', (tester) async {
        await openSheet(
          tester,
          scale: 2,
          size: const Size(320, 568),
          theme: dark ? StorelyTheme.dark() : StorelyTheme.light(),
        );
        cloud.routes[route()] = (_) =>
            failureReply(503, 'ai_report_failed', 'No email');
        expect(tester.takeException(), isNull);
        for (final e in find.byType(RadioListTile<ReportReason>).evaluate()) {
          expect(e.size!.height, greaterThanOrEqualTo(48));
        }
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.pumpAndSettle();
        await tester.ensureVisible(note);
        await tester.enterText(note, 'Wrong total');
        await tester.pumpAndSettle();
        await tester.ensureVisible(send);
        await tester.pumpAndSettle();
        expect(tester.getRect(send).bottom, lessThanOrEqualTo(568 - 260));
        expect(tester.getSize(send).height, greaterThanOrEqualTo(48));
        await tester.tap(send);
        await settleIo(tester);
        expect(find.text(l.aiReportFailed), findsOneWidget);
        expect(tester.takeException(), isNull);

        cloud.routes[route()] = (_) => http.Response('', 204);
        await tester.ensureVisible(send);
        await tester.pumpAndSettle();
        await tester.tap(send);
        tester.view.resetViewInsets();
        await settleIo(tester);
        expect(find.text(l.aiReported), findsOneWidget);
        expect(tester.takeException(), isNull);
        await leave(tester);
      });
    }
  });
}
