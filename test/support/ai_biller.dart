import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/ai/ai_messages.dart' show BillerTicket;
import 'package:storely/services/ai/biller.dart';
import 'package:storely/services/ai/biller_live.dart';

import 'ai_contract.dart';

const _ticket = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';

/// A connection the test plays the server on.
class ScriptSocket implements BillerSocket {
  final _in = StreamController<Object?>();
  final _sent = StreamController<Json>();
  late final sent = StreamIterator(_sent.stream);
  final sounds = <Uint8List>[];
  bool closed = false;

  void serve(Json message) {
    expect(messageProblem('live_from_server', message), isNull);
    _in.add(jsonEncode(message));
  }

  void raw(Object? message) => _in.add(message);
  void lose() => _in.close();

  /// The next message of the phone, checked against the contract.
  Future<Json> next() async {
    expect(await sent.moveNext().timeout(const Duration(seconds: 2)), isTrue);
    final message = sent.current;
    expect(messageProblem('live_from_client', message), isNull);
    return message;
  }

  @override
  Stream<Object?> get messages => _in.stream;
  @override
  void send(String message) {
    if (!closed) _sent.add(jsonDecode(message) as Json);
  }

  @override
  void sound(Uint8List pcm) => sounds.add(pcm);
  @override
  Future<void> close() async => closed = true;
}

class FakeMic implements BillerMic {
  bool allowed = true;
  void Function(Uint8List)? sound;
  void Function()? lost;
  int stops = 0;
  @override
  Future<bool> permission() async => allowed;
  @override
  Future<void> start(
    void Function(Uint8List) sound,
    void Function() lost,
  ) async {
    this.sound = sound;
    this.lost = lost;
  }

  @override
  Future<void> stop() async {
    sound = null;
    stops++;
  }
}

/// Hands out connections in order. [refuse] makes the next tickets fail.
class ScriptServer {
  final sockets = <ScriptSocket>[];
  final _opened = StreamController<ScriptSocket>();
  late final opened = StreamIterator(_opened.stream);
  final keys = <String>[];
  final refuse = <Object>[];

  Future<BillerTicket> ticket(String key) async {
    keys.add(key);
    if (refuse.isNotEmpty) throw refuse.removeAt(0);
    return BillerTicket('s${sockets.length + 1}', _ticket, 240);
  }

  Future<BillerSocket> connect() async {
    final socket = ScriptSocket();
    sockets.add(socket);
    _opened.add(socket);
    return socket;
  }

  Future<ScriptSocket> next() async {
    expect(await opened.moveNext().timeout(const Duration(seconds: 2)), isTrue);
    return opened.current;
  }

  /// Plays the start of a connection up to `session.ready`.
  Future<(ScriptSocket, Json)> ready() async {
    final socket = await next();
    expect((await socket.next())['type'], 'auth');
    final state = await socket.next();
    expect(state['type'], 'bill.state');
    socket.serve({'type': 'session.ready', 'seconds_left': 240});
    return (socket, state);
  }
}

/// A bill in memory.
class MemoryBill implements BillerHost {
  final List<Product> products;
  MemoryBill(this.products);

  final lines = <int, int>{};
  final events = <String>[];
  Json saved = const {};
  bool failSave = false;

  /// Lookups wait here when the test decides which finishes first.
  List<Completer<void>>? gates;
  Object? customerError;
  late BillerItems items;

  Product named(String name) => products.singleWhere((p) => p.name == name);

  @override
  Future<List<Product>> catalog() async {
    if (gates case final gates?) {
      final gate = Completer<void>();
      gates.add(gate);
      await gate.future;
    }
    return products;
  }

  @override
  Future<void> prepare(Iterable<int> productIds) async {}

  @override
  bool change(int productId, int delta) {
    final next = (lines[productId] ?? 0) + delta;
    if (next > 1000000000) return false;
    if (next <= 0) {
      lines.remove(productId);
    } else {
      lines[productId] = next;
    }
    return true;
  }

  @override
  int? lineQuantity(int productId) => lines[productId];

  @override
  Future<void> save() async {
    await Future<void>.delayed(Duration.zero);
    if (failSave) throw StateError('disk full');
    saved = jsonDecode(jsonEncode(items.toJson())) as Json;
    events.add('save');
  }

  @override
  Future<void> customer(String name) async {
    events.add('customer $name');
    if (customerError case final error?) throw error;
  }

  @override
  void added() => events.add('added');
  @override
  void corrected(String callId, VoiceItem before, VoiceItem? after) =>
      events.add('corrected $callId');
  @override
  void refused({required bool locked}) =>
      events.add(locked ? 'refused locked' : 'refused unknown');

  List<List<String>> get shown => [
    for (final line in lines.entries)
      [
        products.singleWhere((p) => p.id == line.key).name,
        (line.value / 1000).toString().replaceFirst(RegExp(r'\.0$'), ''),
      ],
  ];
}
