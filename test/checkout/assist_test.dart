import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/services/ai/assist_voice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/product.dart';
import 'package:storely/l10n/app_localizations_en.dart';
import 'package:storely/l10n/app_localizations_hi.dart';
import 'package:storely/screens/ai/living_mic.dart';
import 'package:storely/screens/assist_sheet.dart';
import 'package:storely/screens/ai/storely_ai.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/ai/assist.dart';
import 'package:storely/services/ai/item_match.dart';

void main() {
  test(
    'A paper bill flags unclear lines and keeps the original for review',
    () {
      const text = 'Rice 2 45\nMilk 1 30\nTotal 120';
      final proposal = paperBillPreview(text);
      expect(proposal['rows'][2]['warn'], true);
      expect(proposal['ocr'], text);
      expect(proposal['total'], '₹120.00');
    },
  );
  testWidgets('Voice billing has one inline microphone and no sheet', (
    tester,
  ) async {
    var stopped = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: LivingMic(
            mood: micMood(VoiceStage.listening),
            size: 56,
            onTap: () => stopped = true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('voice-bill-mic')));
    expect(stopped, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
    'Disclose Gemini and localize rejection without exposing raw errors',
    () {
      for (final l in [AppLocalizationsEn(), AppLocalizationsHi()]) {
        expect(l.assistDisclosure, contains('Google Gemini'));
        const invalid = ApiException(
          422,
          'ai_invalid_task',
          'private provider details',
        );
        expect(assistFailure(l, invalid, bill: true), l.assistUnsupportedBill);
        expect(assistFailure(l, invalid, bill: false), l.assistUnsupportedHelp);
        const unavailable = ApiException(
          503,
          'ai_unavailable',
          'private provider details',
        );
        expect(
          assistFailure(l, unavailable, bill: true),
          l.assistUnavailableBill,
        );
        expect(assistFailure(l, unavailable, bill: false), l.assistManual);
        expect(
          assistFailure(
            l,
            const ApiException(
              429,
              'ai_daily_limit',
              'private provider details',
            ),
            bill: true,
          ),
          l.assistLimit,
        );
        expect(
          assistFailure(
            l,
            const FormatException('private provider details'),
            bill: true,
          ),
          l.assistUnavailableBill,
        );
      }
    },
  );
  final catalog = [
    for (var i = 1; i <= 500; i++)
      Product(id: i, name: 'Unrelated $i', quantity: 1),
    Product(id: 501, name: 'Regular Rice', quantity: 2, unit: 'kg'),
    Product(id: 502, name: 'Basmati चावल', quantity: 0, unit: 'kg'),
    Product(id: 503, name: 'Rice', quantity: 2, unit: 'pack'),
    Product(id: 504, name: 'दूध', quantity: 2, unit: 'pack', barcode: '000124'),
    Product(id: 505, name: 'Milk', quantity: 2, unit: 'l'),
  ];
  test(
    'A lost receipt retries once and a touch edit carries both revisions',
    () async {
      final wire = _Wire();
      final session = AssistSession(
        'cart',
        '7',
        wire.actor,
        wire.shop,
        'phone',
      );
      final first = await session.propose(
        wire,
        'en',
        'add 2 packs milk and 1 kg rice',
      );
      session.settle('cart', '8', {
        first.first.id: 'applied',
        first.last.id: 'needs_choice',
      });
      await expectLater(session.flush(wire), throwsStateError);
      expect(session.pendingAck, isNotNull);
      session.revision =
          '9'; // A local change while the acknowledgement was pending.
      await session.propose(wire, 'hi', 'डेढ़ किलो चावल');
      expect(session.pendingAck, isNull);
      expect(wire.receipts, hasLength(2));
      expect(wire.receipts.first, wire.receipts.last);
      expect(wire.revisions, [('7', '7'), ('9', '8')]);
    },
  );
  test('F01 shared proposal and receipt agree with the API', () {
    final fixture =
        jsonDecode(File('test/fixtures/ai/v1/F01.json').readAsStringSync())
            as Json;
    final turn = fixture['turn'] as Json;
    final ops = AssistAdd.parse(
      {
        'events': [fixture['event']],
      },
      session: 'session-1',
      task: 'session-1',
      turn: turn['turn_id'],
      cart: 'cart-1',
      revision: turn['base_revision'],
      after: 0,
    );
    final matcher = ItemMatcher(catalog);
    expect(matcher.find(ops.first).options.first.id, 504);
    expect(matcher.find(ops.last).sure, isNull);
    final receipt = AssistAdd.ack(turn['turn_id'], '8', {
      ops.first.id: 'applied',
      ops.last.id: 'needs_choice',
    });
    expect({...receipt, 'event_id': 'ack-1'}, fixture['ack']);
  });
  test(
    'An empty cart never reuses a session across actors, shops or devices',
    () {
      final s = AssistSession(null, '0', 'user', 'shop', 'device');
      expect(s.reusable(null, 'user', 'shop', 'device'), isTrue);
      expect(s.reusable(null, 'other', 'shop', 'device'), isFalse);
      expect(s.reusable(null, 'user', 'other', 'device'), isFalse);
      expect(s.reusable(null, 'user', 'shop', 'other'), isFalse);
      expect(s.reusable('cart', 'user', 'shop', 'device'), isFalse);
      s.expiresAt = DateTime.utc(2000);
      expect(s.reusable(null, 'user', 'shop', 'device'), isFalse);
    },
  );

  test(
    'Bilingual matches beyond the default picker include unavailable items and list other units last',
    () {
      final matcher = ItemMatcher(catalog);
      for (final word in ['rice', 'Rice', 'rcie', 'chawal', 'चावल']) {
        final match = matcher.find(AssistAdd('id', word, 'kg', 1.5));
        final ids = [for (final p in match.options) p.id];
        expect(ids.take(2), unorderedEquals([501, 502]));
        expect(ids.last, 503);
        expect(match.sure, isNull);
      }
      for (final word in ['milk', '000124', 'doodh']) {
        expect(
          matcher.find(AssistAdd('id', word, 'pack', 2)).options.first.id,
          504,
        );
      }
      expect(
        matcher.find(const AssistAdd('id', 'Rice', 'litre', 1)).sure,
        isNull,
      );
    },
  );
  final operation = {
    'op_id': 'op1',
    'op': 'add',
    'quantity': '1.5',
    'unit': 'kg',
    'mention': 'चावल',
  };
  List<AssistAdd> parse({Json overrides = const {}, List<Json>? ops}) =>
      AssistAdd.parse(
        {
          'events': [
            {
              'event_id': 'event',
              'v': 1,
              'type': 'draft.proposed',
              'cart_id': 'cart',
              'session_id': 's',
              'task_id': 't',
              'turn_id': 'turn',
              'seq': 1,
              'base_revision': '7',
              'payload': {
                'operations': ops ?? [operation],
              },
              ...overrides,
            },
          ],
        },
        session: 's',
        task: 't',
        turn: 'turn',
        cart: 'cart',
        revision: '7',
        after: 0,
      );
  test('A named bill uses the catalog unit and Hindi product aliases', () {
    final row = {
      ...operation,
      'unit': 'catalog',
      'mention': 'aalo',
      'quantity': '2',
    };
    final named = parse(
      overrides: {
        'payload': {
          'customer_name': 'Ramesh',
          'operations': [row],
        },
      },
    ).single;
    final potato = Product(id: 123, name: 'आलू', unit: 'kg', quantity: 5);
    expect(named.customerName, 'Ramesh');
    expect(ItemMatcher([potato]).find(named).sure, potato);
    expect(named.exact(potato), isTrue);
    expect(parse().single.customerName, isNull);
    expect(
      () => parse(
        overrides: {
          'payload': {
            'customer_name': '123',
            'operations': [row],
          },
        },
      ),
      throwsFormatException,
    );
  });
  test('Only complete, ordered, scoped additions are accepted', () {
    expect(parse().single.quantity, 1.5);
    for (final change in [
      {'cart_id': 'other'},
      {'session_id': 'other'},
      {'task_id': 'other'},
      {'type': 'input.partial'},
      {'base_revision': '8'},
      {'seq': 0},
      {'seq': 2},
      {'v': 2},
    ]) {
      expect(() => parse(overrides: change), throwsFormatException);
    }
    for (final change in [
      {'op': 'pay'},
      {'unit': 'kg bag'},
      for (final q in ['0', '-1', '1e4', '1000000', '0.0001']) {'quantity': q},
    ]) {
      expect(
        () => parse(
          ops: [
            {...operation, ...change},
          ],
        ),
        throwsFormatException,
      );
    }
    expect(() => parse(ops: [operation, operation]), throwsFormatException);
  });
  test('Unknown contracts fail closed', () {
    final access = AssistAccess.fromJson({
      'features': ['bill'],
      'remaining': 1,
      'modes': ['text'],
      'reset_at': '2026-01-01T18:30:00Z',
      'contract_version': 2,
    });
    expect(access.features, isEmpty);
  });
}

class _Wire implements AssistClient {
  @override
  final actor = 'actor';
  @override
  final shop = 'shop';
  final receipts = <Json>[];
  final revisions = <(String, String)>[];
  late String cartId;
  @override
  Future<Json> open(
    String locale,
    String cart,
    String revision,
    String key, {
    bool voice = false,
  }) async {
    cartId = cart;
    return {
      'session_id': 'session-1',
      'task_id': 'session-1',
      'expires_at': '2099-01-01T00:00:00Z',
    };
  }

  @override
  Future<Json> turn(
    String session,
    String text,
    String id,
    String revision,
    String previous,
  ) async {
    revisions.add((revision, previous));
    final fixture =
        jsonDecode(File('test/fixtures/ai/v1/F01.json').readAsStringSync())
            as Json;
    return {
      'events': [
        {
          ...fixture['event'] as Json,
          'cart_id': cartId,
          'base_revision': revision,
          'turn_id': id,
          'seq': revisions.length,
        },
      ],
    };
  }

  @override
  Future<Json> acknowledge(String session, Json body) async {
    receipts.add(body);
    if (receipts.length == 1) throw StateError('Disconnected');
    return {'events': []};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
