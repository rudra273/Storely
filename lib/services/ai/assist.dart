import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../../models/product.dart';
import '../../models/sale_quantity.dart';
import '../api/api_client.dart';

typedef Json = Map<String, dynamic>;

class AssistAccess {
  final Set<String> features;
  final int? remaining;

  /// Left today for the shop owner's account, shared with their staff.
  final int? questionsLeft, voiceLeft;
  final bool voice;
  final DateTime reset;
  AssistAccess.fromJson(Json json)
    : voice =
          (json['modes'] as List).contains('voice') &&
          json['contract_version'] == 1 &&
          json['reason'] == null,
      features = (json['features'] as List).cast<String>().toSet(),
      remaining = json['remaining'] as int?,
      questionsLeft = json['questions_left'] as int?,
      voiceLeft = json['voice_left'] as int?,
      reset = DateTime.parse(json['reset_at'] as String).toUtc() {
    if (json['contract_version'] != 1 ||
        !(json['modes'] as List).contains('text') ||
        json['reason'] != null) {
      features.clear();
    }
  }

  /// Premium never spends trials.
  bool get premium => remaining == null;
}

class AssistClient {
  final ApiClient api;
  final String actor, shop;
  AssistClient(this.api, this.actor, this.shop);
  String get _path => '/v1/shops/${Uri.encodeComponent(shop)}/ai';
  Future<AssistAccess> access() async => AssistAccess.fromJson(
    await api.getJson('$_path/access', expectedUserId: actor),
  );
  Future<Json> _send(String path, Json body) =>
      api.postJson('$_path/$path', body, expectedUserId: actor);
  Future<Json> ask(String locale, String prompt, String key) => _send(
    'questions',
    {'request_key': key, 'intent': 'help', 'locale': locale, 'prompt': prompt},
  );
  Future<Json> ticket(String session) =>
      _send('sessions/${Uri.encodeComponent(session)}/ticket', {});
  Future<Json> open(
    String locale,
    String cart,
    String revision,
    String key, {
    bool voice = false,
  }) => _send('sessions', {
    'request_key': key,
    'mode': voice ? 'voice' : 'text',
    'task': 'bill',
    'supports_named_bills': true,
    'locale': locale,
    'cart_id': cart,
    'base_revision': revision,
  });
  Future<Json> turn(
    String session,
    String text,
    String id,
    String revision,
    String previous,
  ) => _send('sessions/${Uri.encodeComponent(session)}/turns', {
    'turn_id': id,
    'text': text,
    if (previous != revision) 'previous_revision': previous,
    'base_revision': revision,
  });
  Future<Json> acknowledge(String session, Json body) =>
      _send('sessions/${Uri.encodeComponent(session)}/events', body);

  /// One model step of a chat turn (docs/AI_CHAT_CONTRACT.md §2). Step 0
  /// carries the user's [message]; later steps carry [toolResults] for the
  /// pending calls. [history] is sent back exactly as the server returned it.
  Future<ChatReply> chat(ChatTurn turn) async =>
      ChatReply.parse(await _send('chat', turn.json), turn);
}

/// The request of one chat step. Built only through [ChatTurn.new], which
/// enforces the contract bounds before anything leaves the phone.
class ChatTurn {
  static const maxSteps = 6, maxHistorySteps = 60, maxHistoryBytes = 96 * 1024;
  static const locales = {'auto', 'en', 'hi', 'hinglish'};
  final String conversationId, turnId, locale;
  final int step;
  final String? message;
  final List<Json> history;
  final List<ToolResult> toolResults;

  ChatTurn({
    required this.conversationId,
    required this.turnId,
    required this.step,
    required this.locale,
    required this.history,
    this.message,
    this.toolResults = const [],
  }) {
    if (step < 0 ||
        step >= maxSteps ||
        !locales.contains(locale) ||
        (step == 0) != (message != null) ||
        (step == 0) != toolResults.isEmpty ||
        toolResults.length > 8 ||
        (message != null && message!.length > 1000)) {
      throw ArgumentError('Invalid chat step');
    }
  }

  Json get json => {
    'conversation_id': conversationId,
    'turn_id': turnId,
    'step': step,
    'locale': locale,
    'message': ?message,
    'history': history,
    if (step > 0) 'tool_results': [for (final r in toolResults) r.json],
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
    'is_error': isError,
  };
}

class ToolCall {
  final String callId, name;
  final Json arguments;
  const ToolCall(this.callId, this.name, this.arguments);
}

/// A validated chat response. Anything outside the contract fails closed with
/// a [FormatException] so a malformed reply is never shown as an answer.
class ChatReply {
  final String status;
  final List<ToolCall> toolCalls;
  final String? answer;
  final List<String> cards;
  final List<Json> history;
  final AssistAccess? allowance;
  const ChatReply._(
    this.status,
    this.toolCalls,
    this.answer,
    this.cards,
    this.history,
    this.allowance,
  );

  bool get done => status == 'answer';

  static ChatReply parse(Json json, ChatTurn turn) {
    final status = json['status'];
    if (json['conversation_id'] != turn.conversationId ||
        json['turn_id'] != turn.turnId ||
        json['step'] != turn.step ||
        (status != 'answer' && status != 'tool_calls') ||
        json['history'] is! List) {
      throw const FormatException('Unexpected chat reply');
    }
    final history = [
      for (final s in json['history'] as List)
        if (s is Map<String, dynamic>)
          s
        else
          throw const FormatException('Bad history'),
    ];
    AssistAccess? allowance;
    try {
      if (json['allowance'] case final Json a) {
        allowance = AssistAccess.fromJson(a);
      }
    } catch (_) {
      allowance = null;
    }
    if (status == 'answer') {
      final answer = json['answer'];
      final cards = json['cards'] ?? const [];
      if (answer is! String ||
          answer.trim().isEmpty ||
          answer.length > 4000 ||
          cards is! List ||
          cards.any((c) => c is! String)) {
        throw const FormatException('Bad answer');
      }
      return ChatReply._(
        'answer',
        const [],
        answer.trim(),
        cards.cast<String>(),
        history,
        allowance,
      );
    }
    final calls = json['tool_calls'];
    if (calls is! List || calls.isEmpty || calls.length > 8) {
      throw const FormatException('Bad tool calls');
    }
    final ids = <String>{};
    return ChatReply._(
      'tool_calls',
      [
        for (final c in calls)
          if (c is Map &&
              c['call_id'] is String &&
              (c['call_id'] as String).isNotEmpty &&
              ids.add(c['call_id'] as String) &&
              c['name'] is String &&
              (c['arguments'] ?? const {}) is Map)
            ToolCall(
              c['call_id'] as String,
              c['name'] as String,
              Map<String, dynamic>.from(c['arguments'] as Map? ?? const {}),
            )
          else
            throw const FormatException('Bad tool call'),
      ],
      null,
      const [],
      history,
      allowance,
    );
  }
}

/// Drop whole oldest turns (cut only before a `user_input` step) until the
/// history fits the contract bounds. Steps are never edited.
List<Json> boundChatHistory(
  List<Json> history, {
  int maxSteps = ChatTurn.maxHistorySteps,
  int maxBytes = ChatTurn.maxHistoryBytes,
}) {
  var start = 0;
  int size(int from) => utf8.encode(jsonEncode(history.sublist(from))).length;
  while (start < history.length &&
      (history.length - start > maxSteps || size(start) > maxBytes)) {
    var next = start + 1;
    while (next < history.length && history[next]['type'] != 'user_input') {
      next++;
    }
    start = next;
  }
  return history.sublist(start);
}

class AssistAdd {
  final String id, mention, unit;
  final double quantity;
  final String? customerName;

  /// Other ways the shop may have written the item, from the model.
  final List<String> names;
  const AssistAdd(
    this.id,
    this.mention,
    this.unit,
    this.quantity, {
    this.customerName,
    this.names = const [],
  });

  /// Search hints only, so an unusable one is dropped instead of refused.
  static List<String> readNames(Object? raw) => [
    if (raw is List)
      for (final n in raw.whereType<String>().take(4))
        if (n.trim().isNotEmpty && n.length <= 60) n.trim(),
  ];

  static List<AssistAdd> parse(
    Json response, {
    required String session,
    required String task,
    required String turn,
    required String cart,
    required String revision,
    required int after,
  }) {
    final event = (response['events'] as List).single as Json;
    if (event['v'] != 1 ||
        event['type'] != 'draft.proposed' ||
        event['session_id'] != session ||
        event['task_id'] != task ||
        event['turn_id'] != turn ||
        event['cart_id'] != cart ||
        event['base_revision'] != revision ||
        event['seq'] != after + 1 ||
        event['event_id'] is! String) {
      throw const FormatException('Unexpected proposal');
    }
    final customer = event['payload']['customer_name'] as String?;
    if (customer != null &&
        (customer.runes.length > 80 ||
            !RegExp(
              r"^[\p{L}][\p{L}\p{M} .’'-]*$",
              unicode: true,
            ).hasMatch(customer))) {
      throw const FormatException('Invalid customer');
    }
    final operations = event['payload']['operations'] as List;
    if (operations.isEmpty || operations.length > 10) {
      throw const FormatException('Unexpected size');
    }
    final ids = <String>{};
    return operations.map((row) {
      final id = row['op_id'] as String;
      final mention = (row['mention'] as String).trim();
      final quantity = saleQuantityValue(row['quantity'] as String);
      if (row['op'] != 'add' ||
          quantity == null ||
          mention.isEmpty ||
          mention.length > 100 ||
          !RegExp(r'^[a-zA-Z0-9_.:-]{1,128}$').hasMatch(id) ||
          !{'kg', 'pack', 'pc', 'catalog'}.contains(row['unit']) ||
          !RegExp(
            r'^[0-9]{1,6}(\.[0-9]{1,3})?$',
          ).hasMatch(row['quantity'] as String) ||
          !ids.add(id)) {
        throw const FormatException('Invalid addition');
      }
      return AssistAdd(
        id,
        mention,
        row['unit'] as String,
        quantity,
        customerName: customer,
        names: readNames(row['names']),
      );
    }).toList();
  }

  static Json ack(
    String turn,
    String revision,
    Map<String, String> results,
  ) => {
    'event_id': const Uuid().v4(),
    'turn_id': turn,
    'type': 'draft.ack',
    'payload': {
      'revision': revision,
      'results': [
        for (final e in results.entries) {'op_id': e.key, 'status': e.value},
      ],
    },
  };

  bool sameUnit(Product p) =>
      unit == 'catalog' || _unit(p.unit ?? '') == _unit(unit);

  /// Never convert pack sizes or substitute another unit on our own. The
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

String _unit(String raw) => switch (raw.trim().toLowerCase()) {
  'kg' || 'kgs' || 'kilo' || 'kilogram' || 'किलो' => 'kg',
  'g' || 'gm' || 'gram' || 'ग्राम' => 'g',
  'l' || 'ltr' || 'litre' || 'liter' || 'लीटर' => 'l',
  '' || 'pc' || 'pcs' || 'piece' || 'pieces' || 'unit' || 'nos' => 'pcs',
  'packs' || 'pack' || 'packet' => 'pack',
  final value => value,
};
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

/// The remote cart handle stays stable even for an initially empty local cart.
/// Never derive it from a device database row id.
class AssistSession {
  final String cartId = const Uuid().v4();
  final String openKey = const Uuid().v4();
  String? localCart;
  String revision;
  late String serverRevision = revision;
  final String actor, shop, device;
  DateTime? expiresAt;

  AssistSession(
    this.localCart,
    this.revision,
    this.actor,
    this.shop,
    this.device,
  );

  bool reusable(String? cart, String user, String shopId, String deviceId) =>
      cart == localCart &&
      actor == user &&
      shop == shopId &&
      device == deviceId &&
      !(expiresAt?.isBefore(DateTime.now()) ?? false);

  String? session, task;
  int seq = 0;
  Json? pendingAck;

  /// Proposed items the merchant left out of a chat draft.
  final skipped = <String>{};
  String? _lastText, _turn;
  bool get started => session != null;

  Future<void> flush(AssistClient client) async {
    if (client.actor != actor || client.shop != shop) {
      throw StateError('Assist session scope changed');
    }
    final pending = pendingAck;
    if (pending != null) {
      await client.acknowledge(session!, pending);
      serverRevision = pending['payload']['revision'] as String;
      pendingAck = null;
    }
  }

  Future<void> ensureOpen(
    AssistClient client,
    String locale, {
    bool voice = false,
  }) async {
    await flush(client);
    if (!started) {
      final opened = await client.open(
        locale,
        cartId,
        serverRevision,
        openKey,
        voice: voice,
      );
      final id = opened['session_id'] as String;
      task = opened['task_id'] as String;
      expiresAt = DateTime.parse(opened['expires_at'] as String);
      session = id;
    }
  }

  Json beginVoiceTurn() {
    _lastText = null;
    _turn = const Uuid().v4();
    return {
      'type': 'turn.start',
      'turn_id': _turn,
      'base_revision': revision,
      // The phone speaks for itself, and only when the merchant wants it to.
      'reply': false,
      if (serverRevision != revision) 'previous_revision': serverRevision,
    };
  }

  Future<List<AssistAdd>> propose(
    AssistClient client,
    String locale,
    String text,
  ) async {
    await ensureOpen(client, locale);
    if (_lastText != text) {
      _lastText = text;
      _turn = const Uuid().v4();
    }
    final response = await client.turn(
      session!,
      text,
      _turn!,
      revision,
      serverRevision,
    );
    return parseTurn(response);
  }

  List<AssistAdd> parseTurn(Json response) {
    return AssistAdd.parse(
      response,
      session: session!,
      task: task!,
      turn: _turn!,
      cart: cartId,
      revision: revision,
      after: seq,
    );
  }

  void settle(String? cart, String nextRevision, Map<String, String> results) {
    pendingAck = AssistAdd.ack(_turn!, nextRevision, {
      for (final id in skipped) id: 'needs_choice',
      ...results,
    });
    skipped.clear();
    revision = nextRevision;
    localCart = cart;
    seq++;
    _lastText = null;
  }
}
