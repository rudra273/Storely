import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/services/ai/assist.dart';
import 'package:storely/services/ai/assist_voice.dart';
import 'package:storely/models/product.dart';

class _Client implements AssistClient {
  @override
  final actor = 'actor';
  @override
  final shop = 'shop';
  @override
  Future<Json> open(
    String locale,
    String cart,
    String revision,
    String key, {
    bool voice = false,
  }) async {
    expect(voice, isTrue);
    return {
      'session_id': 's',
      'task_id': 't',
      'expires_at': '2099-01-01T00:00:00Z',
    };
  }

  @override
  Future<Json> ticket(String session) async => {'ticket': 'synthetic'};
  @override
  Future<Json> acknowledge(String session, Json body) async {
    expect(body['payload']['revision'], '1');
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Socket extends Stream<dynamic> implements WebSocket {
  final incoming = StreamController<dynamic>();
  final outgoing = <dynamic>[];
  @override
  StreamSubscription<dynamic> listen(
    void Function(dynamic)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => incoming.stream.listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
  @override
  void add(dynamic value) {
    outgoing.add(value is String ? jsonDecode(value) : value);
  }

  @override
  Future<void> close([int? code, String? reason]) => incoming.close();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const audio = AssistVoice.audio;
  final pcm = Uint8List(1280)..fillRange(0, 1280, 12);

  test('voice transport is secure and never sends query credentials', () {
    expect(
      liveUri(
        Uri.parse('https://api.example:444/?key=something'),
        'store',
      ).toString(),
      'wss://api.example:444/v1/shops/store/ai/live',
    );
    expect(
      () => liveUri(Uri.parse('http://api.example'), 'store'),
      throwsStateError,
    );
  });
  test('endpoint bounds and quiet stop', () {
    final window = SpeechWindow();
    expect(window.add(pcm), isFalse);
    for (int i = 0; i < 29; i++) {
      expect(window.add(Uint8List(1280)), isFalse);
    }
    expect(window.add(Uint8List(1280)), isTrue);
    final quiet = SpeechWindow();
    for (int i = 0; i < 249; i++) {
      expect(quiet.add(Uint8List(1280)), isFalse);
    }
    expect(quiet.add(Uint8List(1280)), isTrue);
    expect(quiet.heard, isFalse);
    expect(() => quiet.add(Uint8List(3)), throwsFormatException);
    final long = SpeechWindow();
    for (int i = 0; i < 724; i++) {
      expect(long.add(pcm), isFalse);
    }
    expect(long.warning, isTrue);
    expect(long.add(pcm), isTrue);
  });
  test('only a whole normalized name and matching unit are exact', () {
    const add = AssistAdd('op', 'चावल', 'kg', 1);
    for (final name in ['Basmati Rice', 'rcie', 'rice 500g']) {
      expect(
        add.exact(Product(id: 1, name: name, unit: 'kg', quantity: 5)),
        isFalse,
      );
    }
    expect(
      add.exact(Product(id: 1, name: 'Rice', unit: 'kg', quantity: 5)),
      isTrue,
    );
    expect(
      add.exact(Product(id: 1, name: 'Rice', unit: 'pack', quantity: 5)),
      isFalse,
    );
  });
  tearDown(() => messenger.setMockMethodCallHandler(audio, null));
  test('permission denial does not open a socket or start capture', () async {
    messenger.setMockMethodCallHandler(audio, (call) async => false);
    final errors = <Object>[];
    final session = AssistSession(null, '0', 'actor', 'shop', 'phone');
    final voice = AssistVoice(
      _Client(),
      session,
      () async {},
      (_) async => false,
      () {},
      errors.add,
      connect: (_) async => throw StateError('No permission'),
    );
    await voice.run('hi');
    expect(errors.single, isA<VoicePermissionDenied>());
    expect(voice.stopped, isTrue);
    expect(session.started, isFalse);
  });
  test(
    'native focus loss during silent capture closes without a turn',
    () async {
      final wire = _Socket();
      final native = <String>[];
      messenger.setMockMethodCallHandler(audio, (call) async {
        native.add(call.method);
        return call.method == 'permission' ? true : null;
      });
      final failures = <Object>[];
      final session = AssistSession(null, '0', 'actor', 'shop', 'phone');
      final voice = AssistVoice(
        _Client(),
        session,
        () async {},
        (_) async => throw StateError('No edit expected'),
        () {},
        failures.add,
        connect: (_) async => wire,
      );
      final done = voice.run('hi');
      wire.incoming.add('{"type":"session.ready"}');
      await Future<void>.delayed(const Duration(milliseconds: 15));
      expect(voice.stage, VoiceStage.listening);
      await messenger.handlePlatformMessage(
        audio.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('stopped'),
        ),
        (_) {},
      );
      await done;
      expect(voice.stopped, isTrue);
      expect(native.last, 'stop');
      expect(wire.outgoing.single['type'], 'auth');
      expect(failures.single, isA<StateError>());
    },
  );

  test(
    'auth, partial, end, proposal, ack, playback and resume use a single session',
    () async {
      final native = <String>[];
      messenger.setMockMethodCallHandler(audio, (call) async {
        native.add(call.method);
        return switch (call.method) {
          'permission' || 'drained' => true,
          _ => null,
        };
      });
      final wire = _Socket();
      final errors = <Object>[];
      final session = AssistSession(null, '0', 'actor', 'shop', 'phone');
      var edits = 0;
      final client = _Client();
      final voice = AssistVoice(
        client,
        session,
        () async {},
        (ops) async {
          edits++;
          session.settle('cart', '1', {ops.single.id: 'applied'});
          await session.flush(client);
          return true;
        },
        () {},
        errors.add,
        connect: (_) async => wire,
      );
      final work = voice.run('hinglish');
      Future<void> spin() =>
          Future<void>.delayed(const Duration(milliseconds: 15));
      await spin();
      expect(wire.outgoing.single, {
        'type': 'auth',
        'ticket': 'synthetic',
        'session_id': 's',
      });
      wire.incoming.add('{"type":"session.ready"}');
      await spin();
      Future<void> sendPcm(Uint8List chunk) => messenger.handlePlatformMessage(
        audio.name,
        const StandardMethodCodec().encodeMethodCall(MethodCall('pcm', chunk)),
        (_) {},
      );
      for (var i = 0; i < 12; i++) {
        await sendPcm(Uint8List(1280));
      }
      voice.finish();
      expect(wire.outgoing, hasLength(1));
      await sendPcm(pcm);
      final bytes = wire.outgoing.whereType<Uint8List>().fold<int>(
        0,
        (sum, frame) => sum + frame.length,
      );
      expect(bytes, 9600 + pcm.length);
      final start = wire.outgoing[1];
      expect(start['type'], 'turn.start');
      wire.incoming.add('{"type":"input.partial","text":"चावल"}');
      await spin();
      expect(edits, 0);
      expect(voice.transcript, 'चावल');
      await messenger.handlePlatformMessage(
        audio.name,
        const StandardMethodCodec().encodeMethodCall(MethodCall('pcm', pcm)),
        (_) {},
      );
      voice.finish();
      expect(wire.outgoing.last, {'type': 'turn.end'});
      wire.incoming.add(
        jsonEncode({
          'type': 'turn.result',
          'events': [
            {
              'type': 'draft.proposed',
              'event_id': 'e',
              'task_id': 't',
              'session_id': 's',
              'cart_id': session.cartId,
              'turn_id': start['turn_id'],
              'base_revision': '0',
              'seq': 1,
              'v': 1,
              'payload': {
                'operations': [
                  {
                    'op_id': 'op',
                    'op': 'add',
                    'mention': 'rice',
                    'quantity': '1',
                    'unit': 'kg',
                  },
                ],
              },
            },
          ],
        }),
      );
      wire.incoming.add(pcm);
      wire.incoming.add('{"type":"turn.complete"}');
      await spin();
      expect(errors, isEmpty);
      expect(edits, 1);
      expect(
        native,
        containsAllInOrder([
          'start',
          'pauseMic',
          'play',
          'drained',
          'stop',
          'start',
        ]),
      );
      expect(voice.stage, VoiceStage.listening);
      expect(wire.outgoing.last, {'type': 'turn.end'});
      for (var i = 0; i < 250; i++) {
        await sendPcm(Uint8List(1280));
      }
      expect(wire.outgoing.last, {'type': 'turn.end'});
      expect(session.revision, '1');
      await work;
      expect(voice.stopped, isTrue);
    },
  );
}
