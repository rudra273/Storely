import 'dart:async';
import 'dart:convert';
import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/http_client_factory.dart';
import 'assist.dart';

enum VoiceStage { connecting, listening, processing, replying, stopped }

/// Only the ticket travels in the first frame. Never use the sync socket,
/// credentials in URLs, or the default platform WebSocket cookie jar.
Uri liveUri(Uri origin, String shop) {
  if (origin.scheme != 'https' ||
      origin.host.isEmpty ||
      origin.userInfo.isNotEmpty ||
      shop.isEmpty ||
      shop.contains('/') ||
      shop == '..' ||
      shop == '.') {
    throw StateError('Secure Storely origin required');
  }
  return Uri(
    scheme: 'wss',
    host: origin.host,
    port: origin.hasPort ? origin.port : null,
    pathSegments: ['v1', 'shops', shop, 'ai', 'live'],
  );
}

/// Decides when speech starts and ends in 16 kHz PCM.
///
/// The limit follows the room: the quiet fifth of the last two seconds is the
/// background, so a soft voice is heard in a quiet shop and a fan or street noise
/// does not hold the turn open. Silence times out without sending a request.
class SpeechWindow {
  /// One loud knock is not speech; about 120 ms in a row is.
  static const _onset = 3840;
  static const _end = 38400, _silence = 320000;

  /// Frames heard before the first decision, and kept to know the room.
  static const _settle = 6, _memory = 50;
  int bytes = 0;
  int quiet = 0;
  int _run = 0;
  final _levels = Queue<double>();
  bool heard = false;
  bool get warning => bytes >= 25 * 32000;
  bool add(Uint8List pcm) {
    if (pcm.isEmpty || pcm.length > 8192 || pcm.length.isOdd) {
      throw const FormatException('Invalid PCM');
    }
    bytes += pcm.length;
    final samples = ByteData.sublistView(pcm);
    var energy = 0;
    for (int i = 0; i < pcm.length; i += 2) {
      final v = samples.getInt16(i, Endian.little);
      energy += v * v;
    }
    final level = math.sqrt(energy / (pcm.length ~/ 2));
    // Microphones start with a moment of digital silence. It is not the room.
    if (level >= 3 || _levels.isNotEmpty || bytes > 15 * 1280) {
      _levels.addLast(level);
    }
    if (_levels.length > _memory) _levels.removeFirst();
    final room = _levels.isEmpty
        ? 0.0
        : (_levels.toList()..sort())[_levels.length ~/ 5];
    final limit = heard ? math.max(110, room * 1.5) : math.max(130, room * 1.9);
    if (level > limit && (heard || _levels.length > _settle)) {
      _run += pcm.length;
      if (heard || _run >= _onset) {
        heard = true;
        quiet = 0;
      }
    } else {
      _run = 0;
      quiet += pcm.length;
    }
    return bytes >= 29 * 32000 || quiet >= (heard ? _end : _silence);
  }
}

/// Nobody was heard before listening timed out.
class NoSpeechHeard implements Exception {
  const NoSpeechHeard();
}

class VoicePermissionDenied implements Exception {}

class AssistVoice {
  static const audio = MethodChannel('storely/assist/audio');
  final AssistClient client;
  final AssistSession session;
  final Future<void> Function() check;
  final Future<bool> Function(List<AssistAdd>) resolve;
  final void Function() changed;
  final void Function(Object) failed;
  AssistVoice(
    this.client,
    this.session,
    this.check,
    this.resolve,
    this.changed,
    this.failed, {
    this.connect = _connect,
  });

  /// Loudness from 0 to 1, for the microphone animation.
  final level = ValueNotifier<double>(0);
  final Future<WebSocket> Function(AssistClient) connect;

  static Future<WebSocket> _connect(AssistClient client) async {
    final transport = createApiTransport()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      return await WebSocket.connect(
        liveUri(client.api.baseUrl, client.shop).toString(),
        customClient: transport,
        compression: CompressionOptions.compressionOff,
      ).timeout(const Duration(seconds: 12));
    } finally {
      transport.close(force: true);
    }
  }

  WebSocket? _socket;
  Timer? _timer;
  VoiceStage stage = VoiceStage.connecting;
  String transcript = '';
  bool get heard => _speech.heard;
  bool get stopped => stage == VoiceStage.stopped;
  SpeechWindow _speech = SpeechWindow();
  // Wait locally so silence never reserves a trial. The last second goes along
  // once speech starts, so the first word is whole. The rest is for a merchant
  // who taps finish because the shop is too loud to tell speech apart.
  static const _preRollBytes = 32000, _heldBytes = 8 * 32000;
  final _preRoll = Queue<Uint8List>();
  int _buffered = 0;
  void _clearBuffer() {
    _preRoll.clear();
    _buffered = 0;
  }

  void _trim(int most) {
    while (_buffered > most) {
      final first = _preRoll.removeFirst();
      final excess = _buffered - most;
      if (first.length > excess) {
        _preRoll.addFirst(Uint8List.sublistView(first, excess));
        _buffered = most;
      } else {
        _buffered -= first.length;
      }
    }
  }

  void _begin() {
    _socket!.add(jsonEncode(session.beginVoiceTurn()));
    for (final prior in _preRoll) {
      _socket!.add(prior);
    }
    _clearBuffer();
  }

  void _capture(Uint8List frame) {
    final warned = warning;
    final active = _speech.heard;
    final done = _speech.add(frame);
    final data = ByteData.sublistView(frame);
    var peak = 0;
    for (var i = 0; i + 1 < frame.length; i += 8) {
      final v = data.getInt16(i, Endian.little).abs();
      if (v > peak) peak = v;
    }
    level.value = (peak / 9000).clamp(0.0, 1.0);
    if (_speech.heard) {
      if (!active) {
        _trim(_preRollBytes);
        _begin();
      }
      _socket!.add(frame);
    } else {
      _preRoll.addLast(frame);
      _buffered += frame.length;
      _trim(_heldBytes);
    }
    if (warning != warned) changed();
    if (done) {
      if (_speech.heard) {
        finish();
      } else if (_turns == 0) {
        _fail(const NoSpeechHeard());
      } else {
        // The merchant has finished adding items.
        stop();
        changed();
      }
    }
  }

  int _turns = 0;

  bool get warning => _speech.warning;
  bool _result = false;
  bool _native = false;
  void _limit(int seconds) {
    _timer?.cancel();
    _timer = Timer(
      Duration(seconds: seconds),
      () => _fail(TimeoutException('Voice timeout')),
    );
  }

  void _fail(Object failure) {
    if (stopped) return;
    stop();
    failed(failure);
  }

  Future<void> _audio(String action, [Object? value]) async {
    try {
      await audio.invokeMethod<void>(action, value);
    } catch (e) {
      _fail(e);
    }
  }

  void stop() {
    if (stopped) return;
    stage = VoiceStage.stopped;
    level.value = 0;
    _clearBuffer();
    _timer?.cancel();
    unawaited(_socket?.close());
    if (_native) {
      audio.setMethodCallHandler(null);
      unawaited(_audio('stop'));
      _native = false;
    }
  }

  Future<void> run(String locale) async {
    try {
      await check();
      if (stopped) return;
      if (await audio.invokeMethod<bool>('permission') != true) {
        throw VoicePermissionDenied();
      }
      if (stopped) return;
      await check();
      if (stopped) return;
      _limit(25);
      await session.ensureOpen(client, locale, voice: true);
      if (stopped) return;
      final grant = await client.ticket(session.session!);
      if (stopped) return;
      await check();
      if (stopped) return;
      final socket = await connect(client);
      if (stopped) {
        await socket.close();
        return;
      }
      _socket = socket;
      socket.add(
        jsonEncode({
          'type': 'auth',
          'ticket': grant['ticket'],
          'session_id': session.session,
        }),
      );
      await for (final message in socket) {
        if (stopped) return;
        if (message is! String || message.length > 64000) {
          throw const FormatException('Invalid voice frame');
        }
        final frame = jsonDecode(message) as Json;
        switch (frame['type']) {
          case 'session.ready':
            if (stage != VoiceStage.connecting) {
              throw const FormatException();
            }
            await _listen();
          case 'input.partial':
            if (!_speech.heard ||
                (stage != VoiceStage.listening &&
                    stage != VoiceStage.processing)) {
              throw const FormatException();
            }
            transcript += frame['text'] as String;
            if (transcript.length > 4096) {
              throw const FormatException();
            }
            changed();
          case 'turn.result':
            if (stage != VoiceStage.processing || _result) {
              throw const FormatException();
            }
            _result = true;
            await check();
            if (stopped) return;
            final operations = session.parseTurn(frame);
            _turns++;
            // Choosing between similar items takes as long as it takes.
            _timer?.cancel();
            if (!await resolve(operations) || stopped) {
              stop();
              changed();
              return;
            }
            stage = VoiceStage.replying;
            changed();
            _limit(35);
          case 'turn.complete':
            if (!_result || stage != VoiceStage.replying) {
              throw const FormatException();
            }
            await _audio('stop');
            if (stopped) return;
            await _listen();
          case 'task.error':
            final code = frame['code'] as String;
            throw ApiException(
              switch (code) {
                'ai_invalid_task' => 422,
                'ai_voice_ended' => 408,
                'ai_daily_limit' || 'ai_capacity' || 'ai_throttled' => 429,
                _ => 503,
              },
              code,
              'Voice unavailable',
            );
          default:
            throw const FormatException('Unknown voice frame');
        }
      }
      if (!stopped) {
        throw StateError('Disconnected');
      }
    } catch (e) {
      _fail(e);
    }
  }

  Future<void> _listen() async {
    await check();
    if (stopped) return;
    _result = false;
    _speech = SpeechWindow();
    transcript = '';
    _native = true;
    audio.setMethodCallHandler((call) async {
      if (stopped) return;
      try {
        if (call.method == 'stopped') {
          throw StateError('Audio interrupted');
        }
        if (call.method == 'pcm' && stage == VoiceStage.listening) {
          _capture(call.arguments as Uint8List);
        }
      } catch (e) {
        _fail(e);
      }
    });
    await _audio('start');
    if (stopped) return;
    stage = VoiceStage.listening;
    _limit(30);
    changed();
  }

  void finish() {
    if (stage != VoiceStage.listening) return;
    if (!_speech.heard) {
      // Less than a second cannot hold an item.
      if (_buffered < _preRollBytes) return;
      _speech.heard = true;
      _begin();
    }
    stage = VoiceStage.processing;
    _limit(35);
    unawaited(_audio('pauseMic'));
    _socket!.add(jsonEncode({'type': 'turn.end'}));
    changed();
  }
}
