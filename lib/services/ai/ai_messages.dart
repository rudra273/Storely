import 'dart:convert';

import '../../utils/units.dart';
import '../../models/product.dart';
import '../../models/sale_quantity.dart';
import '../api/api_client.dart';

export '../../utils/units.dart' show amountIn;

/// Messages of the Storely AI contract v3 (test/fixtures/ai/v3/README.md).
/// Anything outside the contract is refused with a [FormatException].
typedef Json = Map<String, dynamic>;

/// Tools the Analyst may call, and the two the Biller may call.
const analystTools = {
  'low_stock',
  'search_products',
  'sales_summary',
  'sales_by_day',
  'top_items',
  'customer_dues',
  'supplier_dues',
  'customer_activity',
  'list_bills',
  'purchases_summary',
  'profit_summary',
  'inventory_overview',
  'propose_bill',
};
const billerTools = {'propose_bill', 'correct_bill_item', 'set_bill_customer'};

final _id = RegExp(r'^[a-zA-Z0-9_.:-]{1,128}$');
bool validAiId(Object? value) => value is String && _id.hasMatch(value);

Never _bad(String what) => throw FormatException('Unexpected $what');

/// What today's plan still allows (contract §4).
class AiAccess {
  final bool analyst, biller;

  /// Left today for the shop owner's account, shared with their staff.
  final int questionsLeft, secondsLeft;

  /// Free only: chats that may still be started today.
  final int? chatsLeft;
  final DateTime resetsAt;

  /// Why something is unavailable: an `ai_…` error code, or null.
  final String? reason;
  final Set<String> providers;
  final int noticeVersion;

  /// Photos and files Stocker may still read today. Null: not now.
  final int? readsLeft;

  AiAccess._(
    this.analyst,
    this.biller,
    this.questionsLeft,
    this.secondsLeft,
    this.chatsLeft,
    this.resetsAt,
    this.reason,
    this.providers,
    this.noticeVersion,
    this.readsLeft,
  );

  factory AiAccess.fromJson(Json json) {
    if (json case {
      'v': 2,
      'analyst': {
        'available': final bool analyst,
        'questions_left': final int questions,
        'chats_left': final int? chats,
      },
      'biller': {
        'available': final bool biller,
        'seconds_left': final int seconds,
      },
      'resets_at': final String resets,
      'reason': final String? reason,
      'providers': final List<dynamic> providers,
      'notice_version': final int notice,
    }) {
      return AiAccess._(
        analyst,
        biller,
        questions,
        seconds,
        chats,
        DateTime.parse(resets).toUtc(),
        reason,
        providers.whereType<String>().toSet(),
        notice,
        switch (json['stocker']) {
          {'available': true, 'reads_left': final int left} => left,
          {'available': false, 'reads_left': 0} => 0,
          _ => null,
        },
      );
    }
    _bad('AI access');
  }

  /// Premium has no chat trial.
  bool get premium => chatsLeft == null;
}

/// A one-use ticket for one live Biller connection.
class BillerTicket {
  final String sessionId, ticket;
  final int secondsLeft;
  const BillerTicket(this.sessionId, this.ticket, this.secondsLeft);

  factory BillerTicket.fromJson(Json json) {
    if (json case {
      'v': 3,
      'session_id': final String id,
      'ticket': final String ticket,
      'seconds_left': final int seconds,
    } when validAiId(id) && RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(ticket)) {
      return BillerTicket(id, ticket, seconds);
    }
    _bad('voice session');
  }
}

/// Why the merchant reports an answer. The names are sent as they are.
enum ReportReason { wrong, offensive, other }

/// [text] cut to [max] code points, which is how the server counts.
String cutReportText(String text, int max) => text.runes.length <= max
    ? text
    : String.fromCharCodes(text.runes.take(max));

class AiClient {
  static const maxReportNote = 500;
  final ApiClient api;
  final String actor, shop;
  AiClient(this.api, this.actor, this.shop);
  String get _path => '/v1/shops/${Uri.encodeComponent(shop)}/ai';

  Future<AiAccess> access() async => AiAccess.fromJson(
    await api.getJson('$_path/access?v=2', expectedUserId: actor),
  );

  Future<Json> _send(String path, Json body) =>
      api.postJson('$_path/$path', body, expectedUserId: actor);

  /// Asks for a ticket to open one live Biller connection. [languages] are
  /// spoken besides English, main one first.
  Future<BillerTicket> startBiller(
    String requestKey,
    List<String> languages,
  ) async => BillerTicket.fromJson(
    await _send('sessions', {
      'v': 3,
      'agent': 'biller',
      'request_key': requestKey,
      'languages': languages,
    }),
  );

  /// One read by Stocker (contract §7). The same key with the same content is
  /// not counted again.
  Future<Json> stocker(Json request) => api.postJson(
    '$_path/stocker',
    request,
    expectedUserId: actor,
    timeout: const Duration(seconds: 100),
  );

  /// One model step of an Analyst question (contract §5.1).
  Future<ChatReply> chat(ChatTurn turn) async =>
      ChatReply.parse(await _send('chat', turn.json), turn);

  /// Emails a bad answer to the Storely team. The server keeps no copy.
  Future<void> report({
    required ReportReason reason,
    required String note,
    required String question,
    required String answer,
  }) {
    final agent = api.userAgent.split('/');
    final about = cutReportText(note.trim(), maxReportNote);
    return _send('reports', {
      'client': 'android',
      if (agent.length > 1) 'app_version': cutReportText(agent.last, 40),
      'reason': reason.name,
      if (about.isNotEmpty) 'note': about,
      'question': cutReportText(question, 2000),
      'answer': cutReportText(answer, 8000),
    });
  }
}

/// The request of one chat step. Built only through [ChatTurn.new], which
/// enforces the contract bounds before anything leaves the phone.
class ChatTurn {
  static const maxSteps = 6, maxHistoryItems = 60, maxHistoryBytes = 96 * 1024;
  static const maxResultBytes = 16 * 1024, maxStateBytes = 64 * 1024;
  static const locales = {'auto', 'en', 'hi', 'hinglish'};
  final String conversationId, turnId, locale;
  final int step;
  final String? question;
  final List<Json> history;
  final List<ToolResult> toolResults;

  /// The model's private data from the reply before, returned unchanged. It is
  /// kept in memory for this question only.
  final String? providerState;

  ChatTurn({
    required this.conversationId,
    required this.turnId,
    required this.step,
    required this.locale,
    required this.history,
    this.question,
    this.toolResults = const [],
    this.providerState,
  }) {
    final q = question;
    if (!validAiId(conversationId) ||
        !validAiId(turnId) ||
        step < 0 ||
        step >= maxSteps ||
        !locales.contains(locale) ||
        (step == 0) != (q != null) ||
        (step == 0) != toolResults.isEmpty ||
        (step == 0 && providerState != null) ||
        toolResults.length > 8 ||
        (q != null && (q.isEmpty || q.runes.length > 1000))) {
      throw ArgumentError('Invalid chat step');
    }
  }

  Json get json => {
    'v': 3,
    'conversation_id': conversationId,
    'turn_id': turnId,
    'step': step,
    'locale': locale,
    'history': history,
    'question': ?question,
    if (step > 0) 'tool_results': [for (final r in toolResults) r.json],
    'provider_state': ?providerState,
  };
}

/// What one tool call returned, for the model.
class ToolResult {
  final String callId, name;
  final Json result;
  final bool isError;
  const ToolResult(this.callId, this.name, this.result, {this.isError = false});

  Json get json => {
    'call_id': callId,
    'name': name,
    'result': result,
    if (isError) 'is_error': true,
  };
}

class ToolCall {
  final String callId, name;
  final Json arguments;
  const ToolCall(this.callId, this.name, this.arguments);

  static ToolCall parse(Object? json, Set<String> tools) {
    if (json case {
      'call_id': final String id,
      'name': final String name,
      'arguments': final Map<dynamic, dynamic> arguments,
    } when validAiId(id) && tools.contains(name)) {
      return ToolCall(id, name, Map<String, dynamic>.from(arguments));
    }
    _bad('tool call');
  }
}

/// A validated chat reply. A malformed one is never shown as an answer.
class ChatReply {
  final List<ToolCall> toolCalls;
  final String? answer, providerState;
  final List<String> cards;

  /// New history items, to add unchanged to the end of the history.
  final List<Json> append;
  final AiAccess access;
  const ChatReply._(
    this.toolCalls,
    this.answer,
    this.providerState,
    this.cards,
    this.append,
    this.access,
  );

  bool get done => answer != null;

  static ChatReply parse(Json json, ChatTurn turn) {
    final status = json['status'];
    final append = json['append'];
    final state = json['provider_state'];
    if (json['v'] != 3 ||
        json['conversation_id'] != turn.conversationId ||
        json['turn_id'] != turn.turnId ||
        json['step'] != turn.step ||
        append is! List ||
        append.isEmpty ||
        json['access'] is! Json) {
      _bad('chat reply');
    }
    final items = [
      for (final item in append)
        isHistoryItem(item) ? item as Json : _bad('history item'),
    ];
    final access = AiAccess.fromJson(json['access'] as Json);
    if (status == 'answer') {
      final answer = json['answer'];
      final cards = json['cards'];
      if (answer is! String ||
          answer.trim().isEmpty ||
          answer.runes.length > 4000 ||
          cards is! List ||
          cards.any((c) => !validAiId(c)) ||
          json.containsKey('tool_calls') ||
          state != null) {
        _bad('answer');
      }
      return ChatReply._(
        const [],
        answer.trim(),
        null,
        cards.cast<String>(),
        items,
        access,
      );
    }
    final calls = json['tool_calls'];
    if (status != 'tool_calls' ||
        calls is! List ||
        calls.isEmpty ||
        calls.length > 8 ||
        json.containsKey('answer') ||
        (state != null &&
            (state is! String ||
                state.isEmpty ||
                state.length > ChatTurn.maxStateBytes))) {
      _bad('tool calls');
    }
    final parsed = [for (final c in calls) ToolCall.parse(c, analystTools)];
    if ({for (final c in parsed) c.callId}.length != parsed.length) {
      _bad('tool calls');
    }
    return ChatReply._(parsed, null, state as String?, const [], items, access);
  }
}

/// One of the four neutral history items (contract §5.2).
bool isHistoryItem(Object? item) {
  if (item is! Json) return false;
  bool only(Set<String> keys) => item.keys.every(keys.contains);
  bool text(int most) {
    final value = item['text'];
    return value is String &&
        value.isNotEmpty &&
        value.runes.length <= most &&
        only(const {'type', 'text'});
  }

  bool tool(String data) =>
      validAiId(item['call_id']) &&
      analystTools.contains(item['name']) &&
      item[data] is Map;
  return switch (item['type']) {
    'question' => text(1000),
    'answer' => text(4000),
    'tool_call' =>
      tool('arguments') && only(const {'type', 'call_id', 'name', 'arguments'}),
    'tool_result' =>
      tool('result') &&
          (!item.containsKey('is_error') || item['is_error'] == true) &&
          only(const {'type', 'call_id', 'name', 'result', 'is_error'}),
    _ => false,
  };
}

/// Drops whole oldest questions until the history fits, so it always starts at
/// a `question`. Items are never edited.
List<Json> boundChatHistory(
  List<Json> history, {
  int maxItems = ChatTurn.maxHistoryItems,
  int maxBytes = ChatTurn.maxHistoryBytes,
}) {
  var start = 0;
  int size(int from) => utf8.encode(jsonEncode(history.sublist(from))).length;
  while (start < history.length &&
      (history[start]['type'] != 'question' ||
          history.length - start > maxItems ||
          size(start) > maxBytes)) {
    start++;
    while (start < history.length && history[start]['type'] != 'question') {
      start++;
    }
  }
  return history.sublist(start);
}

/// Turns the model memory of a chat saved by contract v2 into neutral history.
/// Provider thoughts and signatures are dropped. A question whose items cannot
/// be read is left out; the chat's own messages are never touched.
List<Json> convertV2History(List<dynamic> old) {
  final questions = <List<Json?>>[];
  for (final item in old) {
    if (item is! Map || item['type'] == 'thought') continue;
    final next = _convertV2(item);
    if (item['type'] == 'user_input') {
      questions.add([next]);
    } else if (questions.isNotEmpty) {
      questions.last.add(next);
    }
  }
  return [
    for (final q in questions)
      if (_complete(q)) ...q.cast<Json>(),
  ];
}

Json? _convertV2(Map<dynamic, dynamic> item) {
  String? text() {
    final content = item['content'] ?? item['text'];
    final value = content is String
        ? content
        : content is List
        ? [
            for (final part in content)
              if (part case {'text': final String t}) t,
          ].join('\n')
        : '';
    return value.trim().isEmpty ? null : value;
  }

  Json? words(String type, int most) => switch (text()) {
    null => null,
    final t => {
      'type': type,
      'text': t.runes.length > most
          ? String.fromCharCodes(t.runes.take(most))
          : t,
    },
  };

  final converted = switch (item['type']) {
    'user_input' => words('question', 1000),
    'model_output' => words('answer', 4000),
    'function_call' => <String, dynamic>{
      'type': 'tool_call',
      'call_id': item['id'],
      'name': item['name'],
      'arguments': item['arguments'] ?? const <String, dynamic>{},
    },
    'function_result' => <String, dynamic>{
      'type': 'tool_result',
      'call_id': item['call_id'],
      'name': item['name'],
      'result': item['result'],
      if (item['is_error'] == true) 'is_error': true,
    },
    _ => null,
  };
  return isHistoryItem(converted) ? converted : null;
}

/// Only an answered question whose calls all have results can be sent again.
bool _complete(List<Json?> q) {
  if (q.contains(null) || q.last!['type'] != 'answer') return false;
  Set<Object?> ids(String type) => {
    for (final i in q)
      if (i!['type'] == type) i['call_id'],
  };
  final calls = ids('tool_call'), results = ids('tool_result');
  return calls.length == results.length && calls.containsAll(results);
}

/// One item the merchant said or typed, from `propose_bill`.
class SpokenItem {
  final String id, mention, unit;
  final double quantity;
  final String? customerName;

  /// Other ways the shop may have written the item, from the model.
  final List<String> names;
  const SpokenItem(
    this.id,
    this.mention,
    this.unit,
    this.quantity, {
    this.customerName,
    this.names = const [],
  });

  /// The quantity in the unit [p] is sold in is the same amount.
  bool sameUnit(Product p) => amountIn(quantity, unit, p.unit ?? '').same;

  /// Also when one is counted in packets and the other in pieces: "ek packet
  /// Maggi" sold by the piece. Only for items the merchant still looks at.
  bool nearUnit(Product p) {
    if (sameUnit(p)) return true;
    bool counted(String unit) =>
        amountIn(1, unit, 'pcs').same || amountIn(1, unit, 'pack').same;
    return unit != 'dozen' && counted(unit) && counted(p.unit ?? '');
  }

  /// This request with its quantity in the unit [p] is sold in.
  SpokenItem soldAs(Product p) {
    final amount = amountIn(quantity, unit, p.unit ?? '').quantity;
    if (unit == 'catalog' || amount == quantity) return this;
    return SpokenItem(
      id,
      mention,
      p.unit ?? 'pc',
      amount,
      customerName: customerName,
      names: names,
    );
  }

  /// Never guess pack sizes or substitute another unit on our own. The
  /// model's likeliest name counts, so "sabun" can be exactly "Soap".
  bool exact(Product p) {
    if (!sameUnit(p)) return false;
    final name = itemName(p.name);
    return name == itemName(mention) ||
        (names.isNotEmpty && name == itemName(names.first)) ||
        [
          p.productCode,
          p.barcode,
        ].any((id) => id?.toLowerCase() == mention.toLowerCase());
  }
}

/// "1.5", "2": a decimal string with at most three places.
String aiQuantity(num v) {
  final text = v.toStringAsFixed(3);
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}

final _aiQuantity = RegExp(r'^(?!0+(\.0+)?$)[0-9]{1,6}(\.[0-9]{1,3})?$');

/// A quantity the contract allows, or null.
double? readAiQuantity(Object? raw) =>
    raw is String && _aiQuantity.hasMatch(raw) ? saleQuantityValue(raw) : null;

String itemName(String raw) => raw
    .toLowerCase()
    .trim()
    .split(RegExp(r'[\s,./_-]+'))
    .map(
      (s) => switch (s) {
        'आलू' || 'आलु' || 'aalo' || 'aaloo' || 'aloo' || 'potatoes' => 'potato',
        'चावल' || 'chawal' || 'chaval' => 'rice',
        'दूध' || 'dudh' || 'doodh' => 'milk',
        'चीनी' || 'chini' => 'sugar',
        'आटा' || 'aata' => 'atta',
        _ => s,
      },
    )
    .join(' ');

/// Items the Analyst matched, waiting to be opened in New Bill. It opens only
/// while the bill is still the one it was prepared for.
class AiDraft {
  final String? cart;
  final int revision;
  final String actor, shop, device;
  final Map<SpokenItem, Product> lines;
  const AiDraft({
    required this.cart,
    required this.revision,
    required this.actor,
    required this.shop,
    required this.device,
    required this.lines,
  });
}
