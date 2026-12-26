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
import 'package:storely/screens/ai/biller_avatar.dart';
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
    BillerAvatar.current.value = BillerAvatar.round;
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

  Future<void> name(
    WidgetTester tester,
    ScriptSocket socket,
    String customer,
  ) async {
    seq++;
    socket.serve({
      'type': 'tool.call',
      'seq': seq,
      'call_id': 'k$seq',
      'name': 'set_bill_customer',
      'arguments': {'customer_name': customer},
    });
    await settleIo(tester);
  }

  Future<List<BillItem>> lines(WidgetTester tester) async =>
      (await tester.runAsync(() => db.loadCheckoutCart(scope)))?.cart.items ??
      const [];

  /// The saved bill once it has [count] lines, however busy the machine is.
  Future<List<BillItem>> saved(WidgetTester tester, int count) async {
    for (var i = 0; i < 100; i++) {
      final now = await lines(tester);
      if (now.length == count) return now;
      await settleIo(tester, rounds: 1);
    }
    fail('Expected $count saved lines');
  }

  Future<Json?> voice(WidgetTester tester) async =>
      await tester.runAsync<Json?>(() async => db.loadBillerDraft(scope));

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  String? partyName(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('bill-party-name'))).data;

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
    await tester.tap(find.byKey(const ValueKey('ai-pick-close')));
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

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settleIo(tester);
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('one tap checks, changes or chooses, at ${scale}x text', (
      tester,
    ) async {
      await tester.runAsync(
        () => db.insertProduct(
          Product(
            name: 'Maggi Noodles 70g',
            unit: 'pcs',
            sellingPrice: 14,
            quantity: 50,
          ),
        ),
      );
      await open(tester, scale: scale);
      final socket = await speak(tester);
      await say(tester, socket, 'maggi', unit: 'pc');
      expect((await saved(tester, 1)).single.productName, 'Maggi Noodles 70g');
      expect(find.text(l.billerCheck('maggi')), findsOneWidget);
      expect(find.textContaining(l.billerCheckIt), findsWidgets);
      expect(tester.takeException(), isNull);
      // At large text the bubble covers the last line until it closes.
      await tester.pump(const Duration(seconds: 5));
      await press(tester, find.byKey(const ValueKey('voice-right-v1')));
      expect(find.byKey(const ValueKey('voice-check-v1')), findsNothing);

      await say(tester, socket, 'milk', quantity: '1', unit: 'pack');
      expect(tester.takeException(), isNull);
      await press(tester, find.text('Amul Milk · ₹28.00'));
      expect(find.byKey(const ValueKey('voice-unclear')), findsNothing);
      expect((await saved(tester, 2)).last.productName, 'Amul Milk');
      // Both milks fit, so it asks again and adds nothing by itself.
      await say(tester, socket, 'milk', quantity: '1', unit: 'pack');
      expect((await lines(tester)).last.quantity, 1);
      await tester.pump(const Duration(seconds: 5));
      await press(tester, find.text('Nandini Milk · ₹26.00'));
      expect(
        [for (final i in await saved(tester, 3)) (i.productName, i.quantity)],
        [('Maggi Noodles 70g', 2), ('Amul Milk', 1), ('Nandini Milk', 1)],
      );
      expect(audio, isNot(contains('stop')));
      await leave(tester);
    });
  }

  testWidgets('an item that is not found is made without stopping the mic', (
    tester,
  ) async {
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'Pepsi', unit: 'pc');
    await press(tester, find.byKey(const ValueKey('voice-create-v1')));
    // In the list and in the form.
    expect(find.text('“Pepsi” · 2 pc'), findsNWidgets(2));
    await tester.enterText(
      find.byKey(const ValueKey('checkout-quick-item-price')),
      '40',
    );
    await press(
      tester,
      find.byKey(const ValueKey('checkout-quick-item-submit')),
    );
    final made = (await saved(tester, 1)).single;
    expect((made.productName, made.quantity), ('Pepsi', 2));
    expect(made.productId, isNotNull);

    // Only for this bill.
    await say(tester, socket, 'Umbrella', quantity: '3', unit: 'pc');
    await press(tester, find.byKey(const ValueKey('voice-create-v2')));
    await tester.enterText(
      find.byKey(const ValueKey('checkout-quick-item-price')),
      '200',
    );
    await press(
      tester,
      find.byKey(const ValueKey('checkout-quick-item-save-catalog')),
    );
    await press(
      tester,
      find.byKey(const ValueKey('checkout-quick-item-submit')),
    );
    final once = (await saved(tester, 2)).last;
    expect((once.productName, once.quantity), ('Umbrella', 3));
    expect(once.productId, isNull);
    expect(find.byKey(const ValueKey('voice-unclear')), findsNothing);
    expect(audio, isNot(contains('stop')));
    await leave(tester);
  });

  testWidgets('an item to check reminds once but does not block the bill', (
    tester,
  ) async {
    await tester.runAsync(
      () => db.insertProduct(
        Product(
          name: 'Maggi Noodles',
          unit: 'pcs',
          sellingPrice: 14,
          quantity: 9,
        ),
      ),
    );
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'maggi', unit: 'pc');
    await tester.tap(find.widgetWithText(FilledButton, l.bill));
    await tester.pump();
    socket.serve({
      'type': 'session.ended',
      'reason': 'user',
      'seconds_used': 5,
    });
    await waitForIo(
      tester,
      () => find.text(l.billerCheckReminder(1)).evaluate().isNotEmpty,
      reason: 'Expected the reminder',
    );
    await press(tester, find.text(l.billerContinue));
    expect(find.byKey(const ValueKey('voice-check-reminder')), findsNothing);
    await waitForIo(
      tester,
      () => find.byKey(const ValueKey('checkout-save')).evaluate().isNotEmpty,
      reason: 'Expected the checkout',
    );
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

  testWidgets('billing settings open from the menu, stop the mic and keep the '
      'bill', (tester) async {
    await open(tester);
    Future<void> tap(String key) async {
      await tester.tap(find.byKey(ValueKey(key)));
      await settleIo(tester);
    }

    // An empty bill has nothing to hold or clear, but has settings.
    await tap('checkout-more-menu');
    expect(find.byKey(const ValueKey('checkout-hold')), findsNothing);
    expect(find.byKey(const ValueKey('checkout-clear')), findsNothing);
    expect(find.byKey(const ValueKey('checkout-settings')), findsOneWidget);
    await tester.tapAt(const Offset(5, 800));
    await settleIo(tester);

    final socket = await speak(tester);
    await say(tester, socket, 'potato');
    await tester.tap(find.byKey(const ValueKey('checkout-more-menu')));
    await settleIo(tester, rounds: 3);
    expect(find.byKey(const ValueKey('checkout-hold')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('checkout-settings')));
    await tester.pump();
    expect(audio.last, 'stop');
    socket.serve({
      'type': 'session.ended',
      'reason': 'user',
      'seconds_used': 5,
    });
    await settleIo(tester);
    expect(find.text(l.billingSettings), findsOneWidget);
    expect(find.text('हिन्दी, English'), findsOneWidget);

    await tap('settings-billing-languages');
    await tester.ensureVisible(
      find.byKey(const ValueKey('billing-language-kn')),
    );
    await tap('billing-language-kn');
    await tap('billing-languages-done');
    expect(find.text('हिन्दी, ಕನ್ನಡ, English'), findsOneWidget);
    expect(await savedBillingLanguages('${cloudUser['id']}'), ['hi', 'kn']);

    await tester.pageBack();
    await settleIo(tester);
    expect([for (final i in await lines(tester)) i.productName], ['Potato']);
    expect(find.text('Potato'), findsWidgets);
    await leave(tester);
  });

  testWidgets('taking 2 kg away from 3 kg leaves 1 kg', (tester) async {
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'potato', quantity: '3');
    await correct(tester, socket, 'v1', '2', 'reduce');
    expect((await lines(tester)).single.quantity, 1);
    expect(find.text(l.billerUpdated('Potato')), findsOneWidget);
    expect(find.text('3 → 1 kg'), findsOneWidget);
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
    expect(find.text('2 → 3 kg'), findsOneWidget);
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
    expect(find.text(l.partySaid('Ravi')), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text('Ravi Shah'), findsOneWidget);
    expect(find.text(l.partyCreate('Ravi')), findsOneWidget);
    expect(partyName(tester), l.walkInCash);
    // Saying the full name settles it.
    await say(tester, socket, 'salt', customer: 'Ravi Shah');
    expect(partyName(tester), 'Ravi Shah');
    // Hearing the short name again asks nothing.
    await say(tester, socket, 'salt', customer: 'Ravi');
    expect(partyName(tester), 'Ravi Shah');
    expect(find.text(l.partySaid('Ravi')), findsNothing);
    // Another name never replaces the customer.
    await say(tester, socket, 'salt', customer: 'Someone New');
    expect(partyName(tester), 'Ravi Shah');
    expect(find.text(l.partyCreate('Someone New')), findsOneWidget);
    expect((await lines(tester)).last.quantity, 6);
    final cart = await tester.runAsync(() => db.loadCheckoutCart(scope));
    expect((cart!.state['raw'] as Map)['name'], 'Ravi Shah');
    await leave(tester);
  });

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(ValueKey(key)));
    await tester.pump();
    await tester.tap(find.byKey(ValueKey(key)));
    await settleIo(tester);
  }

  Future<Party> party(WidgetTester tester, String name) async =>
      (await tester.runAsync(() => db.saveParty(Party(name: name))))!;

  testWidgets('the only Ramesh goes on the bill at once, with Undo', (
    tester,
  ) async {
    final ramesh = await party(tester, 'Ramesh Kumar');
    await party(tester, 'Rameshwar Traders');
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'potato', customer: 'Ramesh');
    expect(partyName(tester), 'Ramesh Kumar');
    await tapKey(tester, 'biller-undo');
    expect(partyName(tester), l.walkInCash);
    expect(find.text(l.partyCreate('Ramesh')), findsOneWidget);
    // Taken back once, so hearing it again only asks.
    await say(tester, socket, 'salt', customer: 'Ramesh');
    expect(partyName(tester), l.walkInCash);
    await tapKey(tester, 'said-party-${ramesh.uuid}');
    expect(partyName(tester), 'Ramesh Kumar');
    expect(find.byKey(const ValueKey('said-party')), findsNothing);
    expect(await lines(tester), hasLength(2));
    final cart = await tester.runAsync(() => db.loadCheckoutCart(scope));
    expect((cart!.state['raw'] as Map)['partyId'], ramesh.id);
    await leave(tester);
  });

  testWidgets('a name said alone in the middle of the bill is used', (
    tester,
  ) async {
    final ramesh = await party(tester, 'Ramesh Kumar');
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'potato');
    await name(tester, socket, 'Ramesh');
    expect(partyName(tester), 'Ramesh Kumar');
    expect(find.byKey(const ValueKey('biller-undo')), findsOneWidget);
    // Saved with the bill at once, without another item.
    final cart = await tester.runAsync(() => db.loadCheckoutCart(scope));
    expect((cart!.state['raw'] as Map)['partyId'], ramesh.id);
    await name(tester, socket, 'Suresh');
    expect(partyName(tester), 'Ramesh Kumar');
    expect(find.text(l.partyCreate('Suresh')), findsOneWidget);
    await say(tester, socket, 'salt');
    expect(await lines(tester), hasLength(2));
    await leave(tester);
  });

  testWidgets('a name said first works on an empty bill', (tester) async {
    await open(tester);
    final socket = await speak(tester);
    await name(tester, socket, 'Suresh');
    expect(partyName(tester), l.walkInCash);
    await tapKey(tester, 'said-party-create');
    expect(partyName(tester), 'Suresh');
    await say(tester, socket, 'potato');
    expect(partyName(tester), 'Suresh');
    expect(await lines(tester), hasLength(1));
    await leave(tester);
  });

  testWidgets('a new name is saved only when its row is tapped', (
    tester,
  ) async {
    await open(tester, scale: 2);
    final socket = await speak(tester);
    await say(tester, socket, 'potato', customer: 'Suresh');
    expect(partyName(tester), l.walkInCash);
    Future<List<PartySummary>> saved() async =>
        (await tester.runAsync(() => db.getPartySummaries(search: 'Suresh')))!;
    expect(await saved(), isEmpty);
    await tapKey(tester, 'said-party-create');
    expect(partyName(tester), 'Suresh');
    final made = (await saved()).single.party;
    final cart = await tester.runAsync(() => db.loadCheckoutCart(scope));
    expect((cart!.state['raw'] as Map)['partyId'], made.id);
    expect(tester.takeException(), isNull);
    await leave(tester);
  });

  testWidgets('a typed name without a match offers a new party', (
    tester,
  ) async {
    await open(tester);
    await tapKey(tester, 'bill-party-bar');
    await tester.enterText(
      find.byKey(const ValueKey('party-search')),
      'Mohan Stores',
    );
    await settleIo(tester);
    await tapKey(tester, 'party-create-typed');
    expect(partyName(tester), 'Mohan Stores');
    expect(
      (await tester.runAsync(
        () => db.getPartySummaries(search: 'Mohan'),
      ))!.single.party.name,
      'Mohan Stores',
    );
    await leave(tester);
  });

  testWidgets('staff can use a new name on the bill but not save a party', (
    tester,
  ) async {
    await open(tester);
    final allowed = db.isAdminMutationAllowed;
    addTearDown(() => db.isAdminMutationAllowed = allowed);
    db.isAdminMutationAllowed = () => false;
    final socket = await speak(tester);
    await say(tester, socket, 'potato', customer: 'Suresh');
    expect(find.text(l.partyUseName('Suresh')), findsOneWidget);
    await tapKey(tester, 'said-party-create');
    expect(partyName(tester), 'Suresh');
    expect(
      await tester.runAsync(() => db.getPartySummaries(search: 'Suresh')),
      isEmpty,
    );
    await leave(tester);
  });

  testWidgets(
    'a price of their own is never applied to a filled bill unasked',
    (tester) async {
      final ramesh = await party(tester, 'Ramesh Kumar');
      await tester.runAsync(() async {
        await db.saveItemSettings(
          (await db.getItemSettings()).copyWith(partyWisePrice: true),
        );
        final potato = (await db.getAllProducts()).firstWhere(
          (p) => p.name == 'Potato',
        );
        await db.setPartyItemPrice(ramesh.id!, potato.id!, 25);
      });
      await open(tester);
      final socket = await speak(tester);
      await say(tester, socket, 'potato');
      await say(tester, socket, 'salt', customer: 'Ramesh');
      expect(partyName(tester), l.walkInCash);
      expect((await lines(tester)).first.sellingPriceSnapshot, 30);
      await tapKey(tester, 'said-party-${ramesh.uuid}');
      expect(partyName(tester), 'Ramesh Kumar');
      expect((await lines(tester)).first.sellingPriceSnapshot, 25);
      await leave(tester);
    },
  );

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
    expect(find.text(l.billerStateOffline), findsOneWidget);
    expect(find.text(l.billerItemsSafe), findsOneWidget);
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

  testWidgets('the bubble asks which item was meant and opens the list', (
    tester,
  ) async {
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'milk', quantity: '1', unit: 'pack');
    expect(find.text(l.billerWhich('milk')), findsOneWidget);
    // It stays until the merchant has chosen.
    await tester.pump(const Duration(seconds: 20));
    expect(find.text(l.billerMatches('2')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('biller-pop')));
    await settleIo(tester);
    expect(find.text('₹28.00'), findsOneWidget);
    expect(find.text(l.assistPickStock('9 pack')), findsNWidgets(2));
    expect(find.text(l.billerPerUnit('pack')), findsNWidgets(2));
    expect(audio, isNot(contains('stop')));
    await tester.tap(find.text('Amul Milk'));
    await settleIo(tester);
    expect((await lines(tester)).single.productName, 'Amul Milk');
    expect(find.text(l.billerAdded('Amul Milk')), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.byKey(const ValueKey('biller-pop')), findsNothing);
    await leave(tester);
  });

  testWidgets('the avatar works after a pause in speech, then listens', (
    tester,
  ) async {
    await open(tester);
    final socket = await speak(tester);
    BillerMood mood() => tester
        .widget<BillerAvatarView>(
          find.descendant(of: mic, matching: find.byType(BillerAvatarView)),
        )
        .mood;
    expect(mood(), BillerMood.listening);
    socket.serve({'type': 'transcript', 'text': 'two kilo'});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(mood(), BillerMood.listening);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(mood(), BillerMood.working);
    // The words were not about the bill.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(mood(), BillerMood.listening);
    socket.serve({'type': 'transcript', 'text': 'two kilo potato'});
    await tester.pump(const Duration(milliseconds: 500));
    await say(tester, socket, 'potato');
    expect(mood(), BillerMood.happy);
    expect(find.text(l.billerAdded('Potato')), findsOneWidget);
    await leave(tester);
  });

  testWidgets('the mic shows off at once; the last item still arrives', (
    tester,
  ) async {
    await open(tester);
    final socket = await speak(tester);
    BillerMood mood() =>
        tester.widget<BillerAvatarView>(find.byType(BillerAvatarView)).mood;
    await tester.tap(mic);
    await tester.pump();
    expect(mood(), BillerMood.off);
    expect(fab, findsOneWidget);
    await say(tester, socket, 'potato');
    expect((await saved(tester, 1)).single.productName, 'Potato');
    expect(mood(), BillerMood.off);

    // Tapped on again before the server has finished: starts after it.
    await tester.tap(fab);
    await tester.pump();
    expect(mood(), BillerMood.working);
    expect(server.sockets, hasLength(1));
    socket.serve({
      'type': 'session.ended',
      'reason': 'user',
      'seconds_used': 5,
    });
    await waitForIo(
      tester,
      () => server.sockets.length == 2,
      reason: 'Expected a new connection',
    );
    server.sockets.last.serve({'type': 'session.ready', 'seconds_left': 240});
    await settleIo(tester, rounds: 3);
    expect(mic, findsOneWidget);

    // Going on to the bill waits for the last items, and shows it.
    await tester.tap(find.widgetWithText(FilledButton, l.bill));
    await tester.pump();
    expect(mood(), BillerMood.working);
    expect(find.byKey(const ValueKey('checkout-save')), findsNothing);
    await say(tester, server.sockets.last, 'salt');
    server.sockets.last.serve({
      'type': 'session.ended',
      'reason': 'user',
      'seconds_used': 5,
    });
    await waitForIo(
      tester,
      () => find.byKey(const ValueKey('checkout-save')).evaluate().isNotEmpty,
      reason: 'Expected the checkout',
    );
    await saved(tester, 2);
    await leave(tester);
  });

  testWidgets('selling more than the stock is said beside the mic', (
    tester,
  ) async {
    await open(tester);
    final socket = await speak(tester);
    await say(tester, socket, 'potato', quantity: '60');
    expect(find.textContaining('Only 50 in stock'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await leave(tester);
  });

  testWidgets('Avatar and Manual open from the menu', (tester) async {
    await open(tester);
    expect(find.byIcon(Icons.info_outline_rounded), findsNothing);
    await tapKey(tester, 'checkout-more-menu');
    await tapKey(tester, 'checkout-avatar');
    await tapKey(tester, 'avatar-dot');
    await tapKey(tester, 'avatar-done');
    expect(BillerAvatar.current.value, BillerAvatar.dot);
    expect(tester.getSize(fab), const Size(68, 68));
    await tapKey(tester, 'checkout-more-menu');
    await tapKey(tester, 'checkout-manual');
    expect(find.text(l.manualVoiceIntro), findsOneWidget);
    await tester.pageBack();
    await settleIo(tester);
    expect(fab, findsOneWidget);
    await leave(tester);
  });

  testWidgets('large text keeps the name readable beside Undo', (tester) async {
    await open(tester, scale: 2, size: const Size(360, 780));
    final socket = await speak(tester);
    await say(tester, socket, 'potato');
    await correct(tester, socket, 'v1', '3');
    final title = find.text(l.billerUpdated('Potato'));
    final undo = find.byKey(const ValueKey('biller-undo'));
    expect(
      tester.getTopLeft(undo).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(title).dy),
    );
    expect(tester.getSize(undo).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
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
