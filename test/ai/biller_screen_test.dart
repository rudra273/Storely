import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/l10n/app_localizations_en.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/ai/billing_languages.dart';
import 'package:storely/screens/scan_screen.dart';
import 'package:storely/services/ai/biller_live.dart';
import 'package:storely/services/cloud_service.dart';

import '../support/ai_biller.dart';
import '../support/ai_contract.dart';
import '../support/fake_cloud.dart';
import '../support/test_database.dart';
import '../support/widget_io.dart';

/// New Bill with a scripted Biller server and a mocked microphone.
void main() {
  final db = DatabaseHelper.instance;
  final l = AppLocalizationsEn();
  late CloudState cloudState;
  late FakeCloud cloud;
  late ScriptServer server;
  late CheckoutScope scope;
  late List<String> audio;
  final openSocket = openBillerSocket;
  var access = aiAccessReply();

  setUpAll(initTestDatabase);
  setUp(() async {
    cloudState = CloudService.instance.state.value;
    SharedPreferences.setMockInitialValues({
      'storely_ai_notice.${cloudUser['id']}': 1,
      'storely_ai_languages.${cloudUser['id']}': ['hi'],
    });
    await resetTestDatabase('biller-screen.db');
    await db.saveBillSettings(BillSettings());
    for (final p in [
      Product(name: 'Potato', unit: 'kg', sellingPrice: 30, quantity: 50),
      Product(name: 'Salt', unit: 'kg', sellingPrice: 20, quantity: 50),
      Product(name: 'Amul Milk', unit: 'pack', sellingPrice: 28, quantity: 9),
      Product(
        name: 'Nandini Milk',
        unit: 'pack',
        sellingPrice: 26,
        quantity: 9,
      ),
    ]) {
      await db.insertProduct(p);
    }
    server = ScriptServer();
    openBillerSocket = (_) => server.connect();
    audio = [];
    access = aiAccessReply();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(PhoneMic.channel, (call) async {
          audio.add(call.method);
          return call.method == 'permission' ? true : null;
        });
  });
  tearDown(() async {
    openBillerSocket = openSocket;
    CloudService.instance.setBackendForTesting(null);
    CloudService.instance.state.value = cloudState;
    db.onDatabaseChanged = null;
    await disposeTestDatabase();
  });

  Future<void> open(
    WidgetTester tester, {
    bool signIn = true,
    double scale = 1,
    Size size = const Size(390, 844),
  }) async {
    if (signIn) {
      cloud = FakeCloud();
      addTearDown(cloud.dispose);
      final claims = base64Url.encode(
        utf8.encode(jsonEncode({'sub': cloudUser['id']})),
      );
      cloud.routes['POST /v1/auth/login'] = (_) =>
          jsonReply({...cloudTokens, 'access_token': 'test.$claims.test'});
      await tester.runAsync(cloud.signIn);
      scope = (await tester.runAsync(db.captureCheckoutScope))!;
      cloud.routes['GET /v1/shops/${scope.shopId}/ai/access'] = (_) =>
          jsonReply(access);
      cloud.routes['POST /v1/shops/${scope.shopId}/ai/sessions'] = (_) =>
          jsonReply({
            'v': 3,
            'session_id': 's${server.sockets.length + 1}',
            'ticket': 'A' * 43,
            'seconds_left': 240,
          });
    }
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const ScanScreen(initialMode: BillingEntryMode.manual),
      ),
    );
    await settleIo(tester);
  }

  Future<ScriptSocket> speak(WidgetTester tester) async {
    await tester.ensureVisible(
      find.byKey(const ValueKey('checkout-start-voice')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('checkout-start-voice')));
    await waitForIo(
      tester,
      () => server.sockets.isNotEmpty,
      reason: 'Expected a live connection',
    );
    final socket = server.sockets.last;
    socket.serve({'type': 'session.ready', 'seconds_left': 240});
    await settleIo(tester, rounds: 3);
    return socket;
  }

  var seq = 0;
  setUp(() => seq = 0);
  Future<void> say(
    WidgetTester tester,
    ScriptSocket socket,
    String mention, {
    String quantity = '2',
    String unit = 'kg',
    String? customer,
  }) async {
    seq++;
    socket.serve({
      'type': 'tool.call',
      'seq': seq,
      'call_id': 'k$seq',
      'name': 'propose_bill',
      'arguments': {
        'customer_name': ?customer,
        'items': [
          {'mention': mention, 'quantity': quantity, 'unit': unit},
        ],
      },
    });
    await settleIo(tester);
  }

  Future<void> correct(
    WidgetTester tester,
    ScriptSocket socket,
    String ref, [
    String? quantity,
    String action = 'set_quantity',
  ]) async {
    seq++;
    socket.serve({
      'type': 'tool.call',
      'seq': seq,
      'call_id': 'k$seq',
      'name': 'correct_bill_item',
      'arguments': {
        'ref': ref,
        'action': quantity == null ? 'remove' : action,
        'quantity': ?quantity,
      },
    });
    await settleIo(tester);
  }

  Future<List<BillItem>> lines(WidgetTester tester) async =>
      (await tester.runAsync(() => db.loadCheckoutCart(scope)))?.cart.items ??
      const [];
  Future<Json?> voice(WidgetTester tester) async =>
      await tester.runAsync<Json?>(() async => db.loadBillerDraft(scope));

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  final mic = find.byKey(const ValueKey('voice-bill-mic'));
  final fab = find.byKey(const ValueKey('checkout-start-voice'));

  testWidgets('the mic stays open while items go on the bill, unclear ones are '
      'listed, and checkout waits for them', (tester) async {
    await open(tester);
    expect(find.byKey(const ValueKey('ai-speaker')), findsNothing);
    final socket = await speak(tester);
    expect(mic, findsOneWidget);
    await say(tester, socket, 'potato');
    await say(tester, socket, 'milk', quantity: '1', unit: 'pack');
    await say(tester, socket, 'salt');
    expect(find.byType(Dialog), findsNothing);
    expect(
      [for (final i in await lines(tester)) i.productName],
      ['Potato', 'Salt'],
    );
    expect(find.text(l.billerUnclearCount(1)), findsOneWidget);
    // Never in the total.
    expect(find.textContaining('₹100'), findsWidgets);
    expect(audio.where((a) => a == 'chime'), hasLength(2));
    expect(audio, isNot(contains('stop')));

    await tester.tap(find.byKey(const ValueKey('voice-choose-v2')));
    await settleIo(tester);
    expect(find.text('Amul Milk'), findsOneWidget);
    // Choosing does not stop the mic either.
    expect(audio, isNot(contains('stop')));
    await tester.tap(find.byKey(const ValueKey('ai-pick-skip')));
    await settleIo(tester);

    await tester.tap(find.widgetWithText(FilledButton, l.bill));
    await tester.pump();
    expect(audio.last, 'stop');
    socket.serve({
      'type': 'session.ended',
      'reason': 'user',
      'seconds_used': 5,
    });
    await settleIo(tester);
    expect(find.text(l.billerReminder(1)), findsOneWidget);
    await tester.tap(find.text(l.billerReview));
    await settleIo(tester);
    expect(fab, findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('voice-choose-v2')));
    await settleIo(tester);
    await tester.tap(find.text('Amul Milk'));
    await settleIo(tester);
    expect(find.byKey(const ValueKey('voice-unclear')), findsNothing);
    expect(await lines(tester), hasLength(3));
    await leave(tester);
  });

  testWidgets('billing languages are asked once and sent, at 200% text', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'storely_ai_notice.${cloudUser['id']}': 1,
    });
    await open(tester, scale: 2);
    final mic = find.byKey(const ValueKey('checkout-start-voice'));
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await settleIo(tester);
    }

    Finder language(String code) =>
        find.byKey(ValueKey('billing-language-$code'));

    // Going back does not start the mic and saves nothing.
    await tap(mic);
    expect(find.text(l.billingLanguagesTitle), findsOneWidget);
    await tap(find.text(l.cancel));
    expect(server.sockets, isEmpty);
    expect(await savedBillingLanguages('${cloudUser['id']}'), isNull);

    await tap(mic);
    expect(tester.widget<CheckboxListTile>(language('hi')).value, isTrue);
    await tap(language('hi'));
    await tap(language('or'));
    await tap(language('hi'));
    expect(tester.widget<CheckboxListTile>(language('bn')).onChanged, isNull);
    await tap(find.byKey(const ValueKey('billing-languages-done')));
    await waitForIo(
      tester,
      () => server.sockets.isNotEmpty,
      reason: 'Expected a live connection',
    );
    final sent = cloud.bodies['POST /v1/shops/${scope.shopId}/ai/sessions'];
    expect((sent as Map)['languages'], ['or', 'hi']);
    expect(await savedBillingLanguages('${cloudUser['id']}'), ['or', 'hi']);
    expect(tester.takeException(), isNull);
    await leave(tester);
  });

  testWidgets('taking 2 kg away from 3 kg leaves 1 kg', (tester) async {
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'potato', quantity: '3');
    await correct(tester, socket, 'v1', '2', 'reduce');
    expect((await lines(tester)).single.quantity, 1);
    expect(find.text(l.billerChanged('Potato', '1 kg')), findsOneWidget);
    await tester.tap(find.text(l.undo));
    await settleIo(tester);
    expect((await lines(tester)).single.quantity, 3);

    await correct(tester, socket, 'v1', '5', 'reduce');
    expect((await lines(tester)).single.quantity, 3);
    expect(find.text(l.billerTooMuch), findsOneWidget);
    await correct(tester, socket, 'v1', '3', 'reduce');
    expect(await lines(tester), isEmpty);
    await leave(tester);
  });

  testWidgets('a spoken correction can be undone; a hand edit locks', (
    tester,
  ) async {
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'potato');
    await correct(tester, socket, 'v1', '3');
    expect((await lines(tester)).single.quantity, 3);
    expect(find.text(l.billerChanged('Potato', '3 kg')), findsOneWidget);
    await tester.tap(find.text(l.undo));
    await settleIo(tester);
    expect((await lines(tester)).single.quantity, 2);

    await correct(tester, socket, 'v1');
    expect(await lines(tester), isEmpty);
    await tester.tap(find.text(l.undo));
    await settleIo(tester);
    expect((await lines(tester)).single.quantity, 2);

    await tester.enterText(find.byKey(const ValueKey('cart-item-qty-0')), '5');
    await settleIo(tester);
    await correct(tester, socket, 'v1', '1');
    expect((await lines(tester)).single.quantity, 5);
    expect(find.text(l.billerLocked), findsOneWidget);
    expect(
      ((await voice(tester))!['items'] as List).single['status'],
      'locked',
    );
    await correct(tester, socket, 'v9', '1');
    expect(find.text(l.billerUnknown), findsOneWidget);
    await leave(tester);
  });

  testWidgets('unclear items survive closing the bill, with nothing else on '
      'it, and leaving asks first', (tester) async {
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'milk', quantity: '1', unit: 'pack');
    expect(await lines(tester), isEmpty);
    await leave(tester);
    expect(audio.last, 'stop');
    expect(socket.closed, isTrue);

    await open(tester, signIn: false);
    expect(find.byKey(const ValueKey('voice-choose-v1')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settleIo(tester);
    expect(find.byKey(const ValueKey('checkout-keep-exit')), findsOneWidget);
    await tester.tap(find.text(l.keepBilling));
    await settleIo(tester);

    await tester.tap(find.byKey(const ValueKey('voice-remove-v1')));
    await settleIo(tester);
    expect(find.byKey(const ValueKey('voice-unclear')), findsNothing);
    // The next reference goes on from here.
    expect((await voice(tester))!['next'], 2);
    await leave(tester);
  });

  testWidgets('the customer is filled in only when it is certain', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final name in ['Ravi Kumar', 'Ravi Shah']) {
        await db.saveParty(Party(name: name, type: PartyType.customer));
      }
    });
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'potato', customer: 'Ravi');
    expect(await lines(tester), hasLength(1));
    expect(find.text(l.billerChooseCustomer('Ravi')), findsOneWidget);
    await say(tester, socket, 'salt', customer: 'Ravi Shah');
    expect(find.text('Ravi Shah'), findsOneWidget);
    await say(tester, socket, 'salt', customer: 'Someone New');
    expect(find.text('Ravi Shah'), findsOneWidget);
    expect((await lines(tester)).last.quantity, 4);
    final cart = await tester.runAsync(() => db.loadCheckoutCart(scope));
    expect((cart!.state['raw'] as Map)['name'], 'Ravi Shah');
    await leave(tester);
  });

  testWidgets('time warning, reconnecting and the end of today\'s time', (
    tester,
  ) async {
    await open(tester);
    final first = await speak(tester);
    await say(tester, first, 'potato');
    first.serve({'type': 'limit.warning', 'seconds_left': 60});
    await settleIo(tester, rounds: 3);
    expect(find.text(l.billerWarning(60)), findsOneWidget);
    first.lose();
    await tester.pump();
    await tester.pump();
    expect(find.text(l.billerReconnecting), findsOneWidget);
    await waitForIo(
      tester,
      () => server.sockets.length == 2,
      reason: 'Expected a second connection',
    );
    server.sockets.last
      ..serve({'type': 'session.ready', 'seconds_left': 9})
      ..serve({'type': 'session.ended', 'reason': 'limit', 'seconds_used': 9});
    await settleIo(tester);
    expect(find.text(l.billerEndedLimit), findsOneWidget);
    expect(fab, findsOneWidget);
    expect(await lines(tester), hasLength(1));
    await leave(tester);
  });

  testWidgets('the mic opens only after the notice, and not when voice is '
      'unavailable', (tester) async {
    access = {...aiAccessReply(), 'notice_version': 2};
    await open(tester);
    await tester.tap(fab);
    await settleIo(tester);
    expect(find.byKey(const ValueKey('ai-notice')), findsOneWidget);
    expect(audio, isEmpty);
    await tester.tap(find.text(l.aiNoticeLater));
    await settleIo(tester);
    expect(audio, isEmpty);
    expect(server.sockets, isEmpty);

    access = aiAccessReply(biller: false, reason: 'ai_daily_limit');
    await tester.tap(fab);
    await settleIo(tester);
    expect(find.text(l.billerEndedLimit), findsOneWidget);
    expect(audio, isEmpty);
    await leave(tester);
  });

  testWidgets('opening the item picker or leaving the app turns the mic off', (
    tester,
  ) async {
    await open(tester);
    await speak(tester);
    await tester.tap(find.byKey(const ValueKey('checkout-add-items')));
    await tester.pump();
    expect(audio.last, 'stop');
    server.sockets.last.serve({
      'type': 'session.ended',
      'reason': 'user',
      'seconds_used': 1,
    });
    await settleIo(tester);
    await tester.binding.handlePopRoute();
    await settleIo(tester);
    await tester.tap(fab);
    await waitForIo(
      tester,
      () => server.sockets.length == 2,
      reason: 'Expected a new session',
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await settleIo(tester);
    expect(audio.last, 'stop');
    expect(server.sockets.last.closed, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await leave(tester);
  });

  testWidgets('sound goes to the server only once it is ready', (tester) async {
    await open(tester);
    final socket = await speak(tester);
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      PhoneMic.channel.name,
      PhoneMic.channel.codec.encodeMethodCall(
        MethodCall('pcm', Uint8List(1280)),
      ),
      (_) {},
    );
    expect(socket.sounds.single, hasLength(1280));
    await leave(tester);
  });

  testWidgets('the bill with unclear items fits a small phone at 200% text', (
    tester,
  ) async {
    await open(tester, scale: 2, size: const Size(320, 568));
    final socket = await speak(tester);
    await say(tester, socket, 'milk', quantity: '1', unit: 'pack');
    expect(tester.takeException(), isNull);
    await say(tester, socket, 'potato');
    expect(tester.takeException(), isNull);
    final remove = find.byKey(const ValueKey('voice-remove-v1'));
    await tester.scrollUntilVisible(
      remove,
      60,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.getSize(remove).height, greaterThanOrEqualTo(48));
    expect(jsonEncode(await voice(tester)), isNot(contains('price')));
    await leave(tester);
  });
}
