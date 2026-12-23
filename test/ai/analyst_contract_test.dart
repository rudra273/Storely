import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:storely/db/database_helper.dart';
import 'package:storely/services/ai/ai_messages.dart' hide Json;
import 'package:storely/services/ai/ai_tools.dart';
import 'package:storely/services/api/api_client.dart' show ApiException;

import '../support/ai_contract.dart';
import '../support/ai_shop.dart';
import '../support/test_database.dart';

/// Plays the scripted exchanges: checks each request, then answers with the
/// reply, a lost connection or an error.
class _Server implements AiClient {
  final List<Json> script;
  final sent = <Json>[];
  _Server(this.script);

  @override
  Future<ChatReply> chat(ChatTurn turn) async {
    final body = jsonDecode(jsonEncode(turn.json)) as Json;
    expect(messageProblem('chat_request', body), isNull);
    final step = script[sent.length];
    sent.add(body);
    final wanted = step['request'] as Json;
    expect(
      {...body}..remove('tool_results'),
      {...wanted}..remove('tool_results'),
    );
    // The phone's own tools produced these results.
    for (final (i, r)
        in (wanted['tool_results'] as List? ?? const []).cast<Json>().indexed) {
      final mine = (body['tool_results'] as List)[i] as Json;
      expect(mine['call_id'], r['call_id']);
      expect(mine['name'], r['name']);
      expect(mine['result'], fieldsOf(r['result']));
      expect(resultProblem(mine['name'] as String, mine['result']), isNull);
    }
    if (step['error'] case final String code) {
      throw ApiException(503, code, 'scripted');
    }
    if (step['reply_lost'] == true) throw ClientException('lost');
    expect(messageProblem('chat_reply', step['reply']), isNull);
    return ChatReply.parse(step['reply'] as Json, turn);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final db = DatabaseHelper.instance;
  late CheckoutScope scope;
  final cases = {for (final c in aiCases('analyst')) c['id']: c};

  setUpAll(initTestDatabase);
  setUp(() async {
    await resetTestDatabase('ai-analyst.db');
    scope = await db.captureCheckoutScope();
    await loadAiShop();
  });
  tearDown(disposeTestDatabase);

  Future<ChatTurnResult> play(_Server server) {
    final first = server.script.first['request'] as Json;
    return runChatTurn(
      client: server,
      tools: AiTools(
        db,
        scope,
        admin: true,
        now: () => DateTime.parse('2026-12-23T21:00:00+05:30'),
        resendAfter: Duration.zero,
      ),
      conversationId: first['conversation_id'] as String,
      turnId: first['turn_id'] as String,
      locale: first['locale'] as String,
      question: first['question'] as String,
      history: (first['history'] as List).cast<Json>(),
    );
  }

  List<Json> script(String id) => [
    for (final e in (cases[id]!['exchanges'] as List).cast<Json>())
      for (var i = 0; i < (e['times'] as int? ?? 1); i++) e,
  ];

  for (final id in [
    'analyst-one-tool',
    'analyst-no-tool',
    'analyst-lost-reply',
    'analyst-backup-mid-question',
  ]) {
    test(id, () async {
      final server = _Server(script(id));
      final result = await play(server);
      expect(server.sent, hasLength(server.script.length));
      final last = server.script.last;
      final reply = last['reply'] as Json;
      expect(result.answer, reply['answer']);
      expect(result.cards, hasLength((reply['cards'] as List).length));
      expect(result.history, [
        ...(last['request'] as Json)['history'] as List,
        ...reply['append'] as List,
      ]);
      expect(result.access.questionsLeft, 4);
      // Private model data is never part of what is saved.
      expect(jsonEncode(result.history), isNot(contains('opaque')));
      // The identical request was sent again after each lost reply.
      for (final (i, e) in server.script.indexed) {
        if (e['reply_lost'] == true) {
          expect(jsonEncode(server.sent[i + 1]), jsonEncode(server.sent[i]));
        }
      }
    });
  }

  test('analyst-lost-reply-too-often stops after three more tries', () async {
    // The fifth request of the case is the server refusing a client that asks
    // once more. This client never sends it.
    final server = _Server(script('analyst-lost-reply-too-often'));
    await expectLater(play(server), throwsA(isA<ClientException>()));
    expect(server.sent, hasLength(4));
  });

  test('a refused question is not sent again', () async {
    for (final id in [
      'analyst-same-ids-other-body',
      'analyst-history-changed',
      'analyst-wrong-result',
    ]) {
      final failure = script(id).last;
      final request = script(id).first['request'];
      final server = _Server([
        {'request': request, 'error': failure['error']},
      ]);
      await expectLater(
        play(server),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', failure['error']),
        ),
      );
      expect(server.sent, hasLength(1));
    }
  });

  test('analyst-tools-offered', () {
    for (final o
        in (cases['analyst-tools-offered']!['offered'] as List)
            .cast<Json>()
            .where((o) => o['client'] == 'android')) {
      expect(
        AiTools.offered('analyst', admin: o['role'] != 'staff'),
        (o['tools'] as List).toSet(),
      );
    }
  });

  test('analyst-convert-v2', () {
    final c = cases['analyst-convert-v2']!;
    expect(convertV2History(c['v2'] as List), c['v3']);
    for (final item in convertV2History(c['v2'] as List)) {
      expect(messageProblem('history_item', item), isNull);
    }
  });

  test('converting an old chat drops only questions it cannot read', () {
    final good = cases['analyst-convert-v2']!['v2'] as List;
    final converted = convertV2History([
      {'type': 'model_output', 'text': 'an answer with no question'},
      {'type': 'user_input', 'content': 'stopped, never answered'},
      ...good,
      {'type': 'user_input', 'content': 'unreadable'},
      {'type': 'function_call', 'id': 'x', 'name': 'removed_tool'},
      {'type': 'model_output', 'text': 'ok'},
      {'type': 'user_input', 'content': 'plain'},
      {'type': 'model_output', 'text': 'x' * 5000},
      'not an item',
    ]);
    expect(converted.take(4), cases['analyst-convert-v2']!['v3']);
    expect(converted[4], {'type': 'question', 'text': 'plain'});
    expect((converted[5]['text'] as String).length, 4000);
    expect(converted, hasLength(6));
    expect(convertV2History(const []), isEmpty);
  });

  test('messages: everything the contract refuses is refused', () {
    final file = aiFixture('cases/messages.json');
    for (final c in (file['cases'] as List).cast<Json>()) {
      final message = c['message'] as Json;
      expect(
        messageProblem(c['schema'] as String, message),
        isNotNull,
        reason: c['id'] as String,
      );
      // What reaches this app is also refused by its own parser.
      if (c['schema'] == 'chat_reply') {
        final turn = ChatTurn(
          conversationId: 'c1',
          turnId: 't1',
          step: message['step'] as int,
          locale: 'auto',
          history: const [],
          question: message['step'] == 0 ? 'q' : null,
          toolResults: message['step'] == 0
              ? const []
              : const [ToolResult('k1', 'customer_dues', {})],
        );
        expect(
          () => ChatReply.parse(message, turn),
          throwsFormatException,
          reason: c['id'] as String,
        );
      }
    }
    for (final c in (file['valid'] as List).cast<Json>()) {
      expect(messageProblem(c['schema'] as String, c['message']), isNull);
    }
    Json valid(String schema) =>
        (file['valid'] as List).cast<Json>().singleWhere(
              (c) => c['schema'] == schema,
            )['message']
            as Json;
    final access = AiAccess.fromJson(valid('access'));
    expect(access.providers, {'google', 'openai'});
    expect(access.noticeVersion, 2);
    expect(access.premium, isFalse);
    expect(
      () => AiAccess.fromJson({...valid('access'), 'v': 1}),
      throwsFormatException,
    );
    expect(BillerTicket.fromJson(valid('session_reply')).sessionId, 's1');
  });
}
