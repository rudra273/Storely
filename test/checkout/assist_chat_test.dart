import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/ai/ai_messages.dart';
import 'package:storely/services/ai/ai_tools.dart';
import 'package:storely/services/api/api_client.dart' show ApiException;

import '../support/test_database.dart';

/// Scripted server: each step's JSON reply, built from the request.
class _Server implements AiClient {
  final List<Json Function(ChatTurn)> script;
  final requests = <ChatTurn>[];
  _Server(this.script);
  @override
  final actor = 'actor';
  @override
  final shop = 'shop';
  @override
  Future<ChatReply> chat(ChatTurn turn) async {
    requests.add(turn);
    // Round-trip through JSON exactly like the wire.
    final sent = jsonDecode(jsonEncode(turn.json)) as Json;
    expect(sent['conversation_id'], turn.conversationId);
    return ChatReply.parse(script[requests.length - 1](turn), turn);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Json reply(
  ChatTurn t, {
  List<Json>? calls,
  String? answer,
  List<String> cards = const [],
  required List<Json> append,
}) => {
  'v': 3,
  'conversation_id': t.conversationId,
  'turn_id': t.turnId,
  'step': t.step,
  'status': answer == null ? 'tool_calls' : 'answer',
  'tool_calls': ?calls,
  'answer': ?answer,
  if (answer != null) 'cards': cards,
  'append': append,
  'access': {
    'v': 2,
    'analyst': {'available': true, 'questions_left': 2, 'chats_left': null},
    'biller': {'available': true, 'seconds_left': 60},
    'resets_at': '2026-12-22T18:30:00Z',
    'reason': null,
    'providers': ['google'],
    'notice_version': 1,
  },
};

Json user(String text) => {'type': 'question', 'text': text};
Json call(String id, String name, [Json arguments = const {}]) => {
  'type': 'tool_call',
  'call_id': id,
  'name': name,
  'arguments': arguments,
};
Json said(String text) => {'type': 'answer', 'text': text};
List<Json> results(ChatTurn t) => [
  for (final r in t.toolResults) {'type': 'tool_result', ...r.json},
];

void main() {
  final db = DatabaseHelper.instance;
  late CheckoutScope scope;
  setUpAll(initTestDatabase);
  setUp(() async {
    await resetTestDatabase('assist-chat.db');
    scope = await db.captureCheckoutScope();
    await db.insertProduct(
      Product(name: 'Soap', sellingPrice: 40, quantity: 5, reorderLevel: 10),
    );
  });
  tearDown(disposeTestDatabase);

  test(
    'a follow-up reuses history and re-runs the tool on this phone',
    () async {
      const first = 'Which items are running low?';
      const second = 'firse check karo aor kya kam hai';
      final server = _Server([
        (t) => reply(
          t,
          calls: [
            {
              'call_id': 'c1',
              'name': 'low_stock',
              'arguments': {'limit': 10},
            },
          ],
          append: [user(first), call('c1', 'low_stock')],
        ),
        (t) {
          final result = t.toolResults.single;
          expect(result.callId, 'c1');
          expect(result.isError, isFalse);
          expect(result.result['items'].single['name'], 'Soap');
          expect(result.result['coverage'], 'device');
          return reply(
            t,
            answer: 'Soap — 5 left.',
            cards: ['c1'],
            append: [...results(t), said('Soap')],
          );
        },
        // Turn 2 starts from the stored history, unchanged.
        (t) {
          expect(t.question, second);
          expect(t.history, hasLength(4));
          expect(t.history.first['text'], first);
          return reply(
            t,
            calls: [
              {'call_id': 'c9', 'name': 'low_stock', 'arguments': {}},
              {
                'call_id': 'c10',
                'name': 'sales_summary',
                'arguments': {'from': '2026-12-22', 'to': '2026-12-22'},
              },
            ],
            append: [
              user(second),
              call('c9', 'low_stock'),
              call('c10', 'sales_summary'),
            ],
          );
        },
        (t) {
          expect(t.toolResults.map((r) => r.callId), ['c9', 'c10']);
          // Staff role: sales are refused locally, stock still answers.
          expect(t.toolResults[1].isError, isTrue);
          return reply(
            t,
            answer: 'Abhi bhi sirf Soap kam hai — 5 bache hain.',
            cards: ['c9', 'c10', 'unknown'],
            append: [...results(t), said('ok')],
          );
        },
      ]);
      final tools = AiTools(db, scope, admin: false);
      final labels = <String>[];
      final one = await runChatTurn(
        client: server,
        tools: tools,
        conversationId: 'conv',
        locale: 'auto',
        question: first,
        history: const [],
        onStep: labels.add,
      );
      expect(one.answer, 'Soap — 5 left.');
      expect(one.cards.single['kind'], 'stock');
      expect(one.cards.single['rows'].single['name'], 'Soap');
      expect(one.access.analyst, isTrue);
      expect(labels, ['Checking stock…']);
      expect(server.requests[0].step, 0);
      expect(server.requests[1].step, 1);
      expect(server.requests[0].turnId, server.requests[1].turnId);

      final two = await runChatTurn(
        client: server,
        tools: tools,
        conversationId: 'conv',
        locale: 'hinglish',
        question: second,
        history: one.history,
      );
      expect(two.answer, contains('Soap'));
      // Only successful, known cards are shown, in the order given.
      expect(two.cards, hasLength(1));
      expect(server.requests[2].turnId, isNot(server.requests[0].turnId));
      expect(server.requests[2].locale, 'hinglish');
    },
  );

  test(
    'a proposed bill becomes an openable draft, never a saved bill',
    () async {
      await db.insertProduct(
        Product(name: 'Sugar', sellingPrice: 45, quantity: 9, unit: 'kg'),
      );
      final server = _Server([
        (t) => reply(
          t,
          calls: [
            {
              'call_id': 'b1',
              'name': 'propose_bill',
              'arguments': {
                'customer_name': 'Ramesh',
                'items': [
                  {'mention': 'chini', 'quantity': '2', 'unit': 'kg'},
                ],
              },
            },
          ],
          append: [user('Ramesh ka bill: 2 kg chini')],
        ),
        (t) => reply(
          t,
          answer: 'Draft ready: Sugar 2 kg, ₹90.00. Open it to save.',
          cards: ['b1'],
          append: [...results(t), said('Draft ready')],
        ),
      ]);
      final result = await runChatTurn(
        client: server,
        tools: AiTools(db, scope, admin: false),
        conversationId: 'conv',
        locale: 'auto',
        question: 'Ramesh ka bill: 2 kg chini',
        history: const [],
      );
      final card = result.cards.single;
      expect(card['kind'], 'bill');
      expect(result.bills[card['draft']]!.lines.values.single.name, 'Sugar');
      expect(await db.getBillsBetween('2000-01-01', '2100-01-01'), isEmpty);
    },
  );

  test(
    'a busy step is resent once, identically; other errors are not',
    () async {
      Json busy(ChatTurn t) => throw const ApiException(
        429,
        'ai_throttled',
        'Gemini is busy.',
        retryAfter: Duration(milliseconds: 1),
      );
      Json done(ChatTurn t) => reply(
        t,
        answer: 'Nothing is low.',
        append: [user(t.question!), said('Nothing is low.')],
      );
      final server = _Server([busy, done]);
      final result = await runChatTurn(
        client: server,
        tools: AiTools(db, scope, admin: true),
        conversationId: 'conv',
        locale: 'en',
        question: 'Which items are running low?',
        history: const [],
      );
      expect(result.answer, 'Nothing is low.');
      expect(server.requests, hasLength(2));
      expect(
        jsonEncode(server.requests[0].json),
        jsonEncode(server.requests[1].json),
      );
      Json limit(ChatTurn t) => throw const ApiException(
        429,
        'ai_throttled',
        'This chat reached its question limit.',
      );
      final capped = _Server([limit, done]);
      await expectLater(
        runChatTurn(
          client: capped,
          tools: AiTools(db, scope, admin: true),
          conversationId: 'conv',
          locale: 'en',
          question: 'again',
          history: const [],
        ),
        throwsA(isA<ApiException>()),
      );
      expect(capped.requests, hasLength(1));
    },
  );

  test(
    'a dropped connection resends the identical step, at most three times',
    () async {
      Json drop(ChatTurn t) => throw ClientException('Connection closed');
      Json done(ChatTurn t) => reply(
        t,
        answer: 'Nothing is low.',
        append: [user(t.question!), said('Nothing is low.')],
      );
      Future<ChatTurnResult> run(_Server server) => runChatTurn(
        client: server,
        tools: AiTools(db, scope, admin: true, resendAfter: Duration.zero),
        conversationId: 'conv',
        locale: 'en',
        question: 'Which items are running low?',
        history: const [],
      );
      final once = _Server([drop, done]);
      expect((await run(once)).answer, 'Nothing is low.');
      expect(
        jsonEncode(once.requests[0].json),
        jsonEncode(once.requests[1].json),
      );
      final offline = _Server([drop, drop, drop, drop, done]);
      await expectLater(run(offline), throwsA(isA<ClientException>()));
      expect(offline.requests, hasLength(4));
    },
  );

  test('the loop stops after six steps', () async {
    Json again(ChatTurn t) => reply(
      t,
      calls: [
        {'call_id': 'c${t.step}', 'name': 'low_stock', 'arguments': {}},
      ],
      append: [
        if (t.step == 0) user('loop'),
        ...results(t),
        call('c${t.step}', 'low_stock'),
      ],
    );
    final server = _Server(List.filled(6, again));
    await expectLater(
      runChatTurn(
        client: server,
        tools: AiTools(db, scope, admin: true),
        conversationId: 'conv',
        locale: 'en',
        question: 'loop',
        history: const [],
      ),
      throwsFormatException,
    );
    expect(server.requests, hasLength(6));
  });

  test('replies outside the contract fail closed', () {
    final turn = ChatTurn(
      conversationId: 'conv',
      turnId: 't',
      step: 0,
      locale: 'auto',
      history: const [],
      question: 'hi',
    );
    Json base() => reply(turn, answer: 'Hello', append: [said('Hello')]);
    expect(ChatReply.parse(base(), turn).answer, 'Hello');
    for (final bad in <Json Function(Json)>[
      (j) => j..['turn_id'] = 'other',
      (j) => j..['step'] = 1,
      (j) => j..['status'] = 'done',
      (j) => j..['answer'] = '',
      (j) => j..['append'] = 'x',
      (j) => j
        ..['append'] = [
          {'type': 'thought', 'text': 'x'},
        ],
      (j) => j..['v'] = 2,
      (j) => j..['cards'] = [1],
      (j) => j
        ..['status'] = 'tool_calls'
        ..['tool_calls'] = [
          {'call_id': 'a', 'name': 'low_stock'},
          {'call_id': 'a', 'name': 'low_stock'},
        ],
    ]) {
      expect(() => ChatReply.parse(bad(base()), turn), throwsFormatException);
    }
    expect(
      () => ChatTurn(
        conversationId: 'c',
        turnId: 't',
        step: 1,
        locale: 'auto',
        history: const [],
        question: 'not allowed after step 0',
      ),
      throwsArgumentError,
    );
    expect(
      () => ChatTurn(
        conversationId: 'c',
        turnId: 't',
        step: 0,
        locale: 'fr',
        history: const [],
        question: 'hi',
      ),
      throwsArgumentError,
    );
  });

  test('history drops whole oldest turns to stay in bounds', () {
    final history = [
      for (var i = 0; i < 30; i++) ...[
        user('q$i'),
        call('c$i', 'low_stock'),
        said('a$i'),
      ],
    ];
    final bounded = boundChatHistory(history);
    expect(bounded.length, lessThanOrEqualTo(60));
    expect(bounded.first['type'], 'question');
    expect(bounded.last, history.last);
    final small = boundChatHistory(history, maxBytes: 200);
    expect(small.first['type'], 'question');
    expect(utf8.encode(jsonEncode(small)).length, lessThanOrEqualTo(200));
    expect(boundChatHistory(history.take(6).toList()), history.take(6));
  });
}
