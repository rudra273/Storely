import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/ai/assist.dart';
import 'package:storely/services/ai/assist_tools.dart';
import 'package:storely/services/api/api_client.dart' show ApiException;

import '../support/test_database.dart';

/// Scripted server: each step's JSON reply, built from the request.
class _Server implements AssistClient {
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
  required List<Json> history,
}) => {
  'conversation_id': t.conversationId,
  'turn_id': t.turnId,
  'step': t.step,
  'status': answer == null ? 'tool_calls' : 'answer',
  'tool_calls': ?calls,
  'answer': ?answer,
  if (answer != null) 'cards': cards,
  'history': history,
  'allowance': {
    'contract_version': 1,
    'modes': ['text'],
    'features': ['help', 'bill', 'chat'],
    'remaining': 2,
    'reset_at': '2026-12-23T00:00:00+05:30',
    'reason': null,
  },
};

Json user(String text) => {'type': 'user_input', 'content': text};
Json call(String id, String name) => {
  'type': 'function_call',
  'id': id,
  'name': name,
};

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
          history: [user(first), call('c1', 'low_stock')],
        ),
        (t) {
          final result = t.toolResults.single;
          expect(result.callId, 'c1');
          expect(result.isError, isFalse);
          expect(result.result['items'].single['name'], 'Soap');
          expect(result.result['source'], 'phone');
          return reply(
            t,
            answer: 'Soap — 5 left.',
            cards: ['c1'],
            history: [
              ...t.history,
              {'type': 'model_output', 'text': 'Soap'},
            ],
          );
        },
        // Turn 2 starts from the stored history, unchanged.
        (t) {
          expect(t.message, second);
          expect(t.history, hasLength(3));
          expect(t.history.first['content'], first);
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
            history: [...t.history, user(second), call('c9', 'low_stock')],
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
            history: [
              ...t.history,
              {'type': 'model_output', 'text': 'ok'},
            ],
          );
        },
      ]);
      final tools = AssistTools(db, scope, admin: false);
      final labels = <String>[];
      final one = await runChatTurn(
        client: server,
        tools: tools,
        conversationId: 'conv',
        locale: 'auto',
        message: first,
        history: const [],
        onStep: labels.add,
      );
      expect(one.answer, 'Soap — 5 left.');
      expect(one.cards.single['kind'], 'stock');
      expect(one.cards.single['rows'].single['name'], 'Soap');
      expect(one.allowance?.features, contains('chat'));
      expect(labels, ['Checking stock…']);
      expect(server.requests[0].step, 0);
      expect(server.requests[1].step, 1);
      expect(server.requests[0].turnId, server.requests[1].turnId);

      final two = await runChatTurn(
        client: server,
        tools: tools,
        conversationId: 'conv',
        locale: 'hinglish',
        message: second,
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
          history: [user('Ramesh ka bill: 2 kg chini')],
        ),
        (t) => reply(
          t,
          answer: 'Draft ready: Sugar 2 kg, ₹90.00. Open it to save.',
          cards: ['b1'],
          history: t.history,
        ),
      ]);
      final result = await runChatTurn(
        client: server,
        tools: AssistTools(db, scope, admin: false),
        conversationId: 'conv',
        locale: 'auto',
        message: 'Ramesh ka bill: 2 kg chini',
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
        history: [...t.history, user(t.message!)],
      );
      final server = _Server([busy, done]);
      final result = await runChatTurn(
        client: server,
        tools: AssistTools(db, scope, admin: true),
        conversationId: 'conv',
        locale: 'en',
        message: 'Which items are running low?',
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
          tools: AssistTools(db, scope, admin: true),
          conversationId: 'conv',
          locale: 'en',
          message: 'again',
          history: const [],
        ),
        throwsA(isA<ApiException>()),
      );
      expect(capped.requests, hasLength(1));
    },
  );

  test('a dropped connection resends the identical step once', () async {
    Json drop(ChatTurn t) => throw ClientException('Connection closed');
    Json done(ChatTurn t) => reply(
      t,
      answer: 'Nothing is low.',
      history: [...t.history, user(t.message!)],
    );
    Future<ChatTurnResult> run(_Server server) => runChatTurn(
      client: server,
      tools: AssistTools(db, scope, admin: true),
      conversationId: 'conv',
      locale: 'en',
      message: 'Which items are running low?',
      history: const [],
    );
    final once = _Server([drop, done]);
    expect((await run(once)).answer, 'Nothing is low.');
    expect(
      jsonEncode(once.requests[0].json),
      jsonEncode(once.requests[1].json),
    );
    final offline = _Server([drop, drop, done]);
    await expectLater(run(offline), throwsA(isA<ClientException>()));
    expect(offline.requests, hasLength(2));
  });

  test('the loop stops after six steps', () async {
    Json again(ChatTurn t) => reply(
      t,
      calls: [
        {'call_id': 'c${t.step}', 'name': 'low_stock', 'arguments': {}},
      ],
      history: t.history,
    );
    final server = _Server(List.filled(6, again));
    await expectLater(
      runChatTurn(
        client: server,
        tools: AssistTools(db, scope, admin: true),
        conversationId: 'conv',
        locale: 'en',
        message: 'loop',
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
      message: 'hi',
    );
    Json base() => reply(turn, answer: 'Hello', history: const []);
    expect(ChatReply.parse(base(), turn).answer, 'Hello');
    for (final bad in <Json Function(Json)>[
      (j) => j..['turn_id'] = 'other',
      (j) => j..['step'] = 1,
      (j) => j..['status'] = 'done',
      (j) => j..['answer'] = '',
      (j) => j..['history'] = 'x',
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
        message: 'not allowed after step 0',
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
        message: 'hi',
      ),
      throwsArgumentError,
    );
  });

  test('history drops whole oldest turns to stay in bounds', () {
    final history = [
      for (var i = 0; i < 30; i++) ...[
        user('q$i'),
        call('c$i', 'low_stock'),
        {'type': 'model_output', 'text': 'a$i'},
      ],
    ];
    final bounded = boundChatHistory(history);
    expect(bounded.length, lessThanOrEqualTo(60));
    expect(bounded.first['type'], 'user_input');
    expect(bounded.last, history.last);
    final small = boundChatHistory(history, maxBytes: 200);
    expect(small.first['type'], 'user_input');
    expect(utf8.encode(jsonEncode(small)).length, lessThanOrEqualTo(200));
    expect(boundChatHistory(history.take(6).toList()), history.take(6));
  });
}
