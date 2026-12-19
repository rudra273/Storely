import 'package:uuid/uuid.dart';
import '../../models/product.dart';
import '../../models/sale_quantity.dart';
import '../api/api_client.dart';

typedef Json = Map<String, dynamic>;

class AssistAccess {
  final Set<String> features;
  final int? remaining;
  final bool voice;
  final DateTime reset;
  AssistAccess.fromJson(Json json)
    : voice =
          (json['modes'] as List).contains('voice') &&
          json['contract_version'] == 1 &&
          json['reason'] == null,
      features = (json['features'] as List).cast<String>().toSet(),
      remaining = json['remaining'] as int?,
      reset = DateTime.parse(json['reset_at'] as String).toUtc() {
    if (json['contract_version'] != 1 ||
        !(json['modes'] as List).contains('text') ||
        json['reason'] != null) {
      features.clear();
    }
  }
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
}

class AssistAdd {
  final String id, mention, unit;
  final double quantity;
  const AssistAdd(this.id, this.mention, this.unit, this.quantity);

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
          !{'kg', 'pack', 'pc'}.contains(row['unit']) ||
          !RegExp(
            r'^[0-9]{1,6}(\.[0-9]{1,3})?$',
          ).hasMatch(row['quantity'] as String) ||
          !ids.add(id)) {
        throw const FormatException('Invalid addition');
      }
      return AssistAdd(id, mention, row['unit'] as String, quantity);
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

  bool exact(Product p) =>
      _unit(p.unit ?? '') == _unit(unit) &&
      (_name(p.name) == _name(mention) ||
          [
            p.productCode,
            p.barcode,
          ].any((id) => id?.toLowerCase() == mention.toLowerCase()));

  /// Never convert pack sizes or substitute another unit. A match still needs
  /// a merchant selection, even when it is the only fuzzy hit.
  List<Product> candidates(Iterable<Product> products) {
    final query = _name(mention);
    if (query.isEmpty) return [];
    final requested = _unit(unit);
    final ranked = <({Product product, int rank})>[];
    for (final p in products) {
      if (p.id == null || _unit(p.unit ?? '') != requested) continue;
      final identifier = [p.barcode, p.productCode].any(
        (s) =>
            s != null &&
            s.isNotEmpty &&
            s.toLowerCase() == mention.toLowerCase(),
      );
      final name = _name(p.name);
      final words = name.split(' ');
      final rank = identifier
          ? 0
          : name == query
          ? 1
          : words.contains(query) || name.contains(' $query ')
          ? 2
          : words.any((w) => _typo(w, query))
          ? 3
          : 4;
      if (rank < 4) ranked.add((product: p, rank: rank));
    }
    ranked.sort((a, b) => a.rank.compareTo(b.rank));
    return [
      for (final r in ranked)
        if (ranked.first.rank != 0 || r.rank == 0) r.product,
    ];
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
String _name(String raw) => raw
    .toLowerCase()
    .trim()
    .split(RegExp(r'[\s,./_-]+'))
    .map(
      (s) => switch (s) {
        'चावल' || 'chawal' || 'chaval' => 'rice',
        'दूध' || 'dudh' || 'doodh' => 'milk',
        'चीनी' || 'chini' => 'sugar',
        'आटा' || 'aata' => 'atta',
        _ => s,
      },
    )
    .join(' ');

bool _typo(String a, String b) {
  if (b.length < 4 ||
      b.contains(RegExp(r'\d')) ||
      a.contains(RegExp(r'\d')) ||
      (a.length - b.length).abs() > 1) {
    return false;
  }
  if (a.length > b.length) {
    final t = a;
    a = b;
    b = t;
  }
  var i = 0;
  while (i < a.length && a[i] == b[i]) {
    i++;
  }
  if (a.length != b.length) return a.substring(i) == b.substring(i + 1);
  if (i == a.length) return true;
  return a.substring(i + 1) == b.substring(i + 1) ||
      (i + 1 < a.length &&
          a[i] == b[i + 1] &&
          a[i + 1] == b[i] &&
          a.substring(i + 2) == b.substring(i + 2));
}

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
    pendingAck = AssistAdd.ack(_turn!, nextRevision, results);
    revision = nextRevision;
    localCart = cart;
    seq++;
    _lastText = null;
  }
}
