import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/ai/ai_messages.dart' show ToolCall;
import 'package:storely/services/ai/biller.dart';
import 'package:storely/services/ai/biller_live.dart';
import 'package:storely/services/ai/biller_memory.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/app_log.dart';

import '../support/ai_biller.dart';
import '../support/ai_contract.dart';
import '../support/ai_shop.dart';
import '../support/test_database.dart';

Json call(int seq, String id, String mention, {String quantity = '2'}) => {
  'type': 'tool.call',
  'seq': seq,
  'call_id': id,
  'name': 'propose_bill',
  'arguments': <String, dynamic>{
    'items': [
      {'mention': mention, 'quantity': quantity, 'unit': 'kg'},
    ],
  },
};

Json fix(int seq, String id, String ref, [String? quantity]) => {
  'type': 'tool.call',
  'seq': seq,
  'call_id': id,
  'name': 'correct_bill_item',
  'arguments': {
    'ref': ref,
    'action': quantity == null ? 'remove' : 'set_quantity',
    'quantity': ?quantity,
  },
};

void main() {
  late List<Product> products;
  late MemoryBill bill;
  late BillerItems items;
  late ScriptServer server;
  late FakeMic mic;
  late BillerLive live;
  late List<int> warnings;
  late Future<BillerStop> run;

  setUpAll(() async {
    initTestDatabase();
    await resetTestDatabase('biller-contract.db');
    await loadAiShop(withHistory: false);
    final db = DatabaseHelper.instance;
    products = await db.listCheckoutProducts(
      await db.captureCheckoutScope(),
      limit: null,
    );
  });
  tearDownAll(disposeTestDatabase);

  setUp(() {
    bill = MemoryBill(products);
    items = bill.items = BillerItems(bill);
    server = ScriptServer();
    mic = FakeMic();
    warnings = [];
  });

  void start({
    List<Duration> retry = const [Duration.zero, Duration.zero, Duration.zero],
  }) {
    live = BillerLive(
      items: items,
      ticket: server.ticket,
      connect: server.connect,
      mic: mic,
      onWarning: warnings.add,
      retry: retry,
    );
    run = live.run();
  }

  tearDown(() async {
    live.abort();
    await run;
    live.dispose();
    items.dispose();
  });

  Future<Json> result(ScriptSocket socket) async {
    final message = await socket.next();
    expect(message['type'], 'tool.result');
    return message;
  }

  group('items to check', () {
    Product item(int id, String name) => Product(
      id: id,
      uuid: 'u$id',
      name: name,
      unit: 'pcs',
      sellingPrice: 10,
      quantity: 99,
    );
    final kirana = [
      item(1, 'Maggi Noodles 70g'),
      item(2, 'Parle-G 5'),
      item(3, 'Parle-G 10'),
      item(4, 'Bread'),
    ];
    late BillerMemory memory;
    late ScriptSocket socket;
    var seq = 0;

    Future<VoiceItem> say(
      String mention, {
      List<String>? names,
      String unit = 'pc',
    }) async {
      seq++;
      final ask = call(seq, 'check-$seq', mention);
      (ask['arguments'] as Json)['items'] = [
        {'mention': mention, 'quantity': '2', 'unit': unit, 'names': ?names},
      ];
      socket.serve(ask);
      await result(socket);
      await items.settled;
      return items.items.last;
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      seq = 0;
      bill = MemoryBill([...kirana]);
      memory = BillerMemory(() async => 'shop-1');
      items = bill.items = BillerItems(bill, memory: memory);
      start();
      (socket, _) = await server.ready();
    });

    test('the only fit is added, checked once, then known', () async {
      final maggi = await say('Maggi');
      expect(maggi.status, VoiceStatus.added);
      expect(maggi.check, isTrue);
      expect(maggi.wire.containsKey('check'), isFalse);
      expect(bill.lines, {1: 2000});
      final again = BillerItems(MemoryBill(kirana))..load(bill.saved);
      expect(again.toCheck.single.name, 'Maggi Noodles 70g');

      await items.confirm(maggi.ref);
      expect(items.toCheck, isEmpty);
      expect((await say('maggi')).check, isFalse);
      expect(bill.lines, {1: 4000});
      // Another shop has made no such choice.
      final other = BillerMemory(() async => 'shop-2');
      await other.load();
      expect(other.recall('maggi'), isNull);
    });

    test('Change moves only the spoken amount and is remembered', () async {
      bill.lines[1] = 1000;
      final maggi = await say('maggi');
      expect(await items.choose(maggi.ref, kirana[3]), isTrue);
      expect(bill.lines, {1: 1000, 4: 2000});
      expect((await socket.next())['type'], 'bill.changed');
      expect(items.toCheck, isEmpty);
      // Maggi still fits, so both are offered.
      final next = await say('maggi');
      expect(next.unclear, isTrue);
      expect([for (final p in next.close) p.name].first, 'Bread');
    });

    test(
      'several fits are asked every time, the earlier choice first',
      () async {
        final first = await say('Parle-G');
        expect(first.unclear, isTrue);
        expect(first.close, hasLength(2));
        expect(bill.lines, isEmpty);
        expect(await items.choose(first.ref, kirana[2]), isTrue);
        expect((await socket.next())['type'], 'bill.changed');
        // The next customer may want the other one: asked again, 10 first.
        final next = await say('Parle-G');
        expect(next.unclear, isTrue);
        expect(bill.lines, {3: 2000});
        expect(
          [for (final p in next.close) p.name],
          ['Parle-G 10', 'Parle-G 5'],
        );
      },
    );

    test('the size that is said wins over an earlier choice', () async {
      await memory.remember('Parle-G', 'pc', 'u3');
      final five = await say(
        'Parle-G 5 rupees wala',
        names: ['Parle-G 5', 'Parle-G'],
      );
      expect((five.name, five.check), ('Parle-G 5', false));
      // Written with "rs": offered with one tap, then known by these words.
      final rupees = ['Parle G 5 rs', 'Parle G 5 rupees', 'Parle G biscuit'];
      final asked = await say('Parle-G ₹5 वाला', names: rupees);
      expect(asked.unclear, isTrue);
      expect([for (final p in asked.close) p.name].first, 'Parle-G 5');
      expect(await items.choose(asked.ref, kirana[1]), isTrue);
      expect((await socket.next())['type'], 'bill.changed');
      final again = await say('Parle-G ₹5 वाला', names: rupees);
      expect((again.name, again.check), ('Parle-G 5', true));
      // The model left the size out of the name: never the earlier one.
      final unsure = await say('5 rupees wala', names: ['Parle-G', 'biscuit']);
      expect(unsure.unclear, isTrue);
      expect(bill.lines, {2: 6000});
    });

    test('a choice that was taken off the bill is forgotten', () async {
      final first = await say('Maggi');
      await items.confirm(first.ref);
      expect((await say('Maggi')).recalled, isTrue);
      bill.lines.remove(1);
      items.lineEdited(1);
      expect((await socket.next())['type'], 'bill.changed');
      await pumpEventQueue();
      expect((await say('Maggi')).check, isTrue);
    });

    test('a packet of an item sold by the piece is asked once', () async {
      final first = await say('Maggi', unit: 'pack');
      expect((first.name, first.check), ('Maggi Noodles 70g', true));
      await items.confirm(first.ref);
      expect((await say('Maggi', unit: 'pack')).check, isFalse);
      expect(bill.lines, {1: 4000});
      // After a restart too.
      final later = BillerMemory(() async => 'shop-1');
      await later.load();
      expect(later.recall('maggi')?.units, {'pack'});
      // Not for a unit that was never accepted.
      expect((await say('Maggi', unit: 'kg')).unclear, isTrue);
    });

    // What the model really sent on 26 Dec 2026: the quantity as the mention.
    test('a quantity sent as the item is never shown or remembered', () async {
      bill.products.addAll([
        Product(
          id: 5,
          uuid: 'u5',
          name: 'Sugar',
          unit: 'kg',
          sellingPrice: 45,
          quantity: 99,
        ),
      ]);
      final parle = await say('एक', names: ['Parle-G', 'biscuit']);
      expect((parle.asked, parle.unclear), ('Parle-G', true));
      expect(await items.choose(parle.ref, kirana[2]), isTrue);
      expect((await socket.next())['type'], 'bill.changed');
      expect(memory.recall('एक'), isNull);
      expect(memory.recall('parle-g')?.uuid, 'u3');

      final sugar = await say('एक', names: ['Sugar'], unit: 'kg');
      expect((sugar.name, sugar.check), ('Sugar', false));
      final maggi = await say('दो पैकेट', names: ['Maggi', 'noodles']);
      expect(maggi.asked, 'Maggi');
      expect((maggi.name, maggi.check), ('Maggi Noodles 70g', true));
      final pepsi = await say('एक Pepsi', names: ['Pepsi', 'cold drink']);
      expect((pepsi.status, pepsi.asked), (VoiceStatus.notFound, 'Pepsi'));
    });

    test('an earlier choice for a name the shop does not have', () async {
      await memory.remember('Bread', 'pc', 'u1');
      await memory.remember('Red one', 'pc', 'u4');
      final red = await say('Red one');
      expect((red.name, red.check), ('Bread', true));
      // The shop's own exact name wins over any earlier choice.
      final bread = await say('Bread');
      expect((bread.name, bread.check), ('Bread', false));
    });

    test('a hand edit counts as checked', () async {
      await say('maggi');
      bill.lines[1] = 5000;
      items.lineEdited(1);
      expect(items.toCheck, isEmpty);
    });
  });

  test('timing is logged without what was said', () async {
    AppLog.clear();
    start();
    final (socket, _) = await server.ready();
    mic.sound!(Uint8List.fromList(List.filled(1280, 0x40)));
    socket
      ..serve({'type': 'transcript', 'text': 'do kilo zzsecret'})
      ..serve(call(1, 'timing-1', 'zzsecret'));
    await result(socket);
    await items.settled;
    final log = AppLog.lines.where((l) => l.contains('Biller ')).toList();
    expect(log, hasLength(2));
    expect(log.first, contains('Biller connect (ms): mic '));
    expect(
      log.last,
      matches(
        r'Biller propose_bill added 0 check 0 unclear 1 \(ms\): after sound \d+, '
        r'after words \d+, catalog \d+, match \d+, until its turn \d+, '
        r'prices \d+, save \d+, total \d+$',
      ),
    );
    // Heard, but the AI does nothing: that shows too, also when the mic goes off.
    socket
      ..serve({'type': 'transcript', 'text': 'zzsecret hatao'})
      ..serve({'type': 'session.ended', 'reason': 'user', 'seconds_used': 1});
    await pumpEventQueue();
    expect(
      AppLog.lines.last,
      contains('Biller heard words, no action (ms): after sound '),
    );
    expect(AppLog.lines.join(), isNot(contains('zzsecret')));
  });

  group('contract', () {
    for (final c in aiCases('biller')) {
      if (c['client'] == 'web') continue;
      test(c['id'] as String, () async {
        for (final [String name, String quantity]
            in (c['bill_before'] as List? ?? []).cast<List<dynamic>>()) {
          final product = products.where((p) => p.name == name).firstOrNull;
          bill.lines[product!.id!] = (double.parse(quantity) * 1000).round();
        }
        final script = (c['script'] as List).cast<Json>();
        start();
        ScriptSocket socket;
        if ((script.first['message'] as Json?)?['type'] == 'auth') {
          socket = await server.next();
        } else {
          (socket, _) = await server.ready();
        }
        final finishes = (c['match_finishes'] as List?)?.cast<String>();
        if (finishes != null) bill.gates = [];
        final calls = <String>[];
        for (final (i, step) in script.indexed) {
          final message = step['message'] as Json?;
          switch (step['from']) {
            case 'server':
              socket.serve(message!);
              if (message['type'] == 'tool.call') {
                calls.add(message['call_id'] as String);
              }
              if (finishes != null && calls.length == finishes.length) {
                await pumpEventQueue();
                for (final id in finishes) {
                  bill.gates![calls.indexOf(id)].complete();
                  await pumpEventQueue();
                }
              }
              if (message['reason'] == 'provider_lost' &&
                  i + 1 < script.length) {
                socket = await server.next();
              }
            case 'client' when message!['type'] == 'mic.stop':
              await pumpEventQueue();
              live.stop();
              expect(await socket.next(), message);
            case 'client':
              expect(await socket.next(), message);
              if (message!['type'] == 'tool.result') {
                // Saved before the server hears about it.
                final answer = message['result'] as Json;
                const refused = {'locked', 'unknown_item', 'too_much'};
                if (!refused.contains(answer['status'])) {
                  expect([
                    for (final a in bill.saved['applied'] as List) a['id'],
                  ], contains(message['call_id']));
                }
              }
            case 'user':
              switch (step['action']) {
                case {'choose': final String ref, 'product': final String p}:
                  expect(await items.choose(ref, bill.named(p)), isTrue);
                case {'undo': final String id}:
                  expect(await items.undo(id), isTrue);
                case {'set_line': final String p, 'quantity': final String q}:
                  final id = bill.named(p).id!;
                  bill.lines[id] = (double.parse(q) * 1000).round();
                  items.lineEdited(id);
                default:
                  fail('Unknown action ${step['action']}');
              }
            default:
              fail('Unknown step $step');
          }
        }
        await items.settled;
        expect(bill.shown, c['bill']);
        expect([
          for (final e in bill.events)
            if (e.startsWith('customer ')) e.substring(9),
        ], c['customers'] ?? const []);
        expect([for (final i in items.unclear) i.name], c['unclear']);
        final last = script.last['message'] as Json?;
        if (last?['type'] == 'session.ended') {
          expect(
            (await run).end,
            last!['reason'] == 'limit' ? BillerEnd.limit : BillerEnd.user,
          );
          expect(mic.stops, 1);
        }
        if (c['id'] == 'biller-limit') expect(warnings, [60]);
      });
    }
  });

  group('writing', () {
    test('a failed save changes nothing and can be tried again', () async {
      start();
      final (socket, _) = await server.ready();
      bill.failSave = true;
      socket.serve(call(1, 'k1', 'potato'));
      final failed = await result(socket);
      expect(failed['is_error'], isTrue);
      expect(bill.lines, isEmpty);
      expect(items.items, isEmpty);
      bill.failSave = false;
      socket.serve(call(2, 'k1', 'potato'));
      expect((await result(socket)).containsKey('is_error'), isFalse);
      expect(bill.shown, [
        ['Potato', '2'],
      ]);
      expect(bill.events, ['save', 'added']);
    });

    test('a failed correction puts the old amount back', () async {
      start();
      final (socket, _) = await server.ready();
      socket.serve(call(1, 'k1', 'potato'));
      await result(socket);
      bill.failSave = true;
      socket.serve(fix(2, 'k2', 'v1', '5'));
      expect((await result(socket))['is_error'], isTrue);
      socket.serve(fix(3, 'k3', 'v1'));
      expect((await result(socket))['is_error'], isTrue);
      expect(bill.shown, [
        ['Potato', '2'],
      ]);
      expect(items.items.single.quantity, '2');
      bill.failSave = false;
    });

    test('inputs outside the contract are refused, others go on', () async {
      start();
      final (socket, _) = await server.ready();
      for (final (i, bad) in [
        {'items': <Object?>[]},
        {
          'items': [
            {'mention': 'potato', 'quantity': '0', 'unit': 'kg'},
          ],
        },
        {
          'items': [
            {'mention': 'potato', 'quantity': '1', 'unit': 'kg', 'price': '1'},
          ],
        },
      ].indexed) {
        socket.raw(
          '{"type":"tool.call","seq":${i + 1},"call_id":"b$i",'
          '"name":"propose_bill","arguments":'
          '${jsonEncode(bad)}}',
        );
        expect((await result(socket))['is_error'], isTrue);
      }
      socket.serve(call(4, 'k4', 'potato'));
      await result(socket);
      expect(bill.shown, hasLength(1));
    });

    test('items are added even when the customer must be chosen', () async {
      start();
      final (socket, _) = await server.ready();
      bill.customerError = StateError('two customers');
      final message = call(1, 'k1', 'potato');
      (message['arguments'] as Json)['customer_name'] = 'Ravi';
      socket.serve(message);
      expect((await result(socket)).containsKey('is_error'), isFalse);
      expect(bill.events, ['customer Ravi', 'save', 'added']);
    });

    test('corrections of unclear, locked and unknown items', () async {
      start();
      final (socket, _) = await server.ready();
      socket.serve(call(1, 'k1', 'umbrella stand xyz', quantity: '1'));
      final first = (await result(socket))['result'] as Json;
      expect((first['items'] as List).single['status'], isNot('added'));
      socket.serve(fix(2, 'k2', 'v1', '4'));
      expect((await result(socket))['result'], {
        'ref': 'v1',
        'status': 'changed',
        'quantity': '4',
      });
      expect(items.unclear.single.quantity, '4');
      expect(bill.lines, isEmpty);
      expect(await items.undo('k2'), isTrue);
      expect((await socket.next())['type'], 'bill.changed');
      expect(items.unclear.single.quantity, '1');
      expect(await items.undo('k2'), isFalse);
      socket.serve(fix(3, 'k3', 'v9'));
      await result(socket);
      await items.remove('v1');
      expect(await socket.next(), {
        'type': 'bill.changed',
        'changed': <Object?>[],
        'removed': ['v1'],
      });
      expect(bill.events, contains('refused unknown'));
    });

    test('grams and dozens go on the bill in the unit it is sold in', () async {
      Product sold(int id, String name, String unit) => Product(
        id: id,
        name: name,
        sellingPrice: 10,
        quantity: 9,
        unit: unit,
      );
      final shop = [
        sold(901, 'Haldi', 'g'),
        sold(902, 'Egg', 'dozen'),
        sold(903, 'Jeera', 'pkt'),
      ];
      bill = MemoryBill(shop);
      items = bill.items = BillerItems(bill);
      start();
      final (socket, _) = await server.ready();
      final message = call(1, 'k1', 'haldi', quantity: '0.2');
      message['arguments'] = <String, dynamic>{
        'items': [
          {'mention': 'haldi', 'quantity': '0.2', 'unit': 'kg'},
          {'mention': 'egg', 'quantity': '12', 'unit': 'pc'},
          {'mention': 'jeera', 'quantity': '0.2', 'unit': 'kg'},
        ],
      };
      socket.serve(message);
      final answer = (await result(socket))['result'] as Json;
      expect(
        [
          for (final i in (answer['items'] as List).cast<Json>())
            [i['status'], i['quantity'], i['unit']],
        ],
        [
          ['added', '200', 'g'],
          ['added', '1', 'dozen'],
          ['needs_choice', '0.2', 'kg'],
        ],
      );
      // 200 grams is one packet once chosen, never 0.2 of a packet.
      expect(await items.choose('v3', shop[2]), isTrue);
      expect(bill.shown, [
        ['Haldi', '200'],
        ['Egg', '1'],
        ['Jeera', '1'],
      ]);
      expect(((await socket.next())['changed'] as List).single, {
        'ref': 'v3',
        'status': 'added',
        'name': 'Jeera',
        'quantity': '1',
        'unit': 'pkt',
      });
    });

    test('undo does nothing after a later change', () async {
      start();
      final (socket, _) = await server.ready();
      socket.serve(call(1, 'k1', 'potato'));
      socket.serve(fix(2, 'k2', 'v1', '3'));
      socket.serve(fix(3, 'k3', 'v1', '4'));
      for (var i = 0; i < 3; i++) {
        await result(socket);
      }
      expect(await items.undo('k2'), isFalse);
      expect(await items.undo('k3'), isTrue);
      expect(bill.shown.single, ['Potato', '3']);
    });

    test('removing the line by hand forgets its voice items', () async {
      start();
      final (socket, _) = await server.ready();
      socket.serve(call(1, 'k1', 'potato'));
      await result(socket);
      bill.lines.clear();
      items.lineEdited(bill.named('Potato').id);
      expect((await socket.next())['removed'], ['v1']);
      socket.serve(call(2, 'k2', 'potato'));
      final again = (await result(socket))['result'] as Json;
      expect((again['items'] as List).single['ref'], 'v2');
    });
  });

  test('voice items are the same after closing the app', () async {
    start();
    final (socket, _) = await server.ready();
    socket.serve(call(1, 'k1', 'potato'));
    await result(socket);
    socket.serve(call(2, 'k2', 'no such thing at all'));
    final second = await result(socket);
    final reopened = MemoryBill(products)..lines.addAll(bill.lines);
    final other = reopened.items = BillerItems(reopened)..load(bill.saved);
    expect(other.toJson(), items.toJson());
    expect(other.unclear, hasLength(1));
    final sent = <Json>[];
    final link = other.open(sent.add);
    link.receive(1, ToolCall.parse(call(1, 'k2', 'x'), {'propose_bill'}));
    await other.settled;
    expect(sent.single, second);
    expect(reopened.lines, bill.lines);
    other.dispose();
  });

  group('connection', () {
    final frame = Uint8List(1280);

    test('early sound is kept for eight seconds and sent first', () async {
      start();
      final socket = await server.next();
      await socket.next();
      await socket.next();
      for (var i = 0; i < 210; i++) {
        mic.sound!(Uint8List(1280)..[0] = i);
      }
      expect(socket.sounds, isEmpty);
      socket.serve({'type': 'session.ready', 'seconds_left': 9});
      await pumpEventQueue();
      expect(socket.sounds, hasLength(200));
      expect(socket.sounds.first[0], 10);
      mic.sound!(frame);
      expect(socket.sounds, hasLength(201));
      expect(live.phase, BillerPhase.listening);
    });

    test('a lost network reconnects without sound from the gap', () async {
      start();
      final (first, _) = await server.ready();
      first.serve(call(1, 'k1', 'potato'));
      await result(first);
      first.lose();
      final second = await server.next();
      expect(live.phase, BillerPhase.reconnecting);
      expect((await second.next())['session_id'], 's2');
      expect((await second.next())['items'], hasLength(1));
      mic.sound!(frame);
      second.serve({'type': 'session.ready', 'seconds_left': 9});
      await pumpEventQueue();
      expect(second.sounds, isEmpty);
      expect(server.keys.toSet(), hasLength(2));
      expect(mic.stops, 0);
    });

    test('a call still being matched when the line drops is in the next '
        'bill.state', () async {
      start();
      final (first, _) = await server.ready();
      bill.gates = [];
      first.serve(call(1, 'k1', 'potato'));
      await pumpEventQueue();
      first.lose();
      await pumpEventQueue();
      expect(server.sockets, hasLength(1));
      bill.gates!.single.complete();
      final (_, state) = await server.ready();
      expect(state['items'], hasLength(1));
    });

    test('gives up after three tries and keeps the bill', () async {
      start();
      final (first, _) = await server.ready();
      first.serve(call(1, 'k1', 'potato'));
      await result(first);
      server.refuse.addAll(List.filled(3, TimeoutException('offline')));
      first.lose();
      expect((await run).end, BillerEnd.offline);
      expect(server.keys, hasLength(4));
      expect(bill.shown, hasLength(1));
      expect(live.phase, BillerPhase.off);
      expect(mic.stops, 1);
    });

    test('a refused ticket ends at once with its reason', () async {
      server.refuse.add(const ApiException(429, 'ai_daily_limit', ''));
      start();
      expect(await run, (end: BillerEnd.failed, code: 'ai_daily_limit'));
      expect(server.keys, hasLength(1));
    });

    test('no permission opens nothing', () async {
      mic.allowed = false;
      start();
      expect((await run).end, BillerEnd.permission);
      expect(server.keys, isEmpty);
    });

    for (final (reason, end) in [
      ('silence', BillerEnd.silence),
      ('access_changed', BillerEnd.access),
      ('replaced', BillerEnd.replaced),
    ]) {
      test('$reason turns the mic off', () async {
        start();
        final (socket, _) = await server.ready();
        socket.serve({
          'type': 'session.ended',
          'reason': reason,
          'seconds_used': 3,
        });
        expect((await run).end, end);
        expect(socket.closed, isTrue);
      });
    }

    test('an error ends with its code; a phone call ends too', () async {
      start();
      final (socket, _) = await server.ready();
      socket.serve({
        'type': 'session.ended',
        'reason': 'error',
        'code': 'ai_capacity',
        'seconds_used': 3,
      });
      expect(await run, (end: BillerEnd.failed, code: 'ai_capacity'));
      live.dispose();
      start();
      await server.ready();
      mic.lost!();
      expect((await run).end, BillerEnd.interrupted);
    });

    test('a message outside the contract ends the session', () async {
      start();
      final (socket, _) = await server.ready();
      socket.raw('{"type":"speak","text":"hello"}');
      expect((await run).end, BillerEnd.failed);
    });

    test('after mic.stop the last items still arrive', () async {
      start();
      final (socket, _) = await server.ready();
      await pumpEventQueue();
      live.stop();
      expect((await socket.next())['type'], 'mic.stop');
      expect(mic.stops, 1);
      socket.serve(call(1, 'k1', 'potato'));
      await result(socket);
      socket.serve({
        'type': 'session.ended',
        'reason': 'user',
        'seconds_used': 3,
      });
      expect((await run).end, BillerEnd.user);
      expect(bill.shown, hasLength(1));
    });

    test('only the secure Storely address is used', () {
      start();
      expect(
        liveUri(Uri.parse('https://api.example.com'), 's1').toString(),
        'wss://api.example.com/v1/shops/s1/ai/live',
      );
      for (final (origin, shop) in [
        ('http://api.example.com', 's1'),
        ('https://u:p@api.example.com', 's1'),
        ('https://api.example.com', '../x'),
        ('https://api.example.com', ''),
      ]) {
        expect(() => liveUri(Uri.parse(origin), shop), throwsStateError);
      }
    });
  });
}
