import 'dart:async';
import 'dart:convert';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data' show Endian;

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

/// Conservative endpointing in 16 kHz PCM. Quiet rooms time out without
/// submitting a blank request. The manual end button works in busy shops.
class SpeechWindow {
  int bytes = 0;
  int quiet = 0;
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
    if (energy > 450 * 450 * pcm.length ~/ 2) {
      heard = true;
      quiet = 0;
    } else {
      quiet += pcm.length;
    }
    return bytes >= 29 * 32000 || quiet >= (heard ? 38400 : 320000);
  }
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
  bool muted = false;
  bool get stopped => stage == VoiceStage.stopped;
  SpeechWindow _speech = SpeechWindow();
  // Keep the last 300 ms locally so silence never reserves a trial, while the
  // beginning of a quiet word survives the onset threshold.
  final _preRoll = Queue<Uint8List>();
  int _buffered = 0;
  void _clearBuffer() {
    _preRoll.clear();
    _buffered = 0;
  }

  void _capture(Uint8List frame) {
    final warned = warning;
    final active = _speech.heard;
    final done = _speech.add(frame);
    if (_speech.heard) {
      if (!active) {
        _socket!.add(jsonEncode(session.beginVoiceTurn()));
        for (final prior in _preRoll) {
          _socket!.add(prior);
        }
        _clearBuffer();
      }
      _socket!.add(frame);
    } else {
      _preRoll.addLast(frame);
      _buffered += frame.length;
      while (_buffered > 9600) {
        final first = _preRoll.removeFirst();
        final excess = _buffered - 9600;
        if (first.length > excess) {
          _preRoll.addFirst(Uint8List.sublistView(first, excess));
          _buffered = 9600;
        } else {
          _buffered -= first.length;
        }
      }
    }
    if (warning != warned) changed();
    if (done) {
      if (_speech.heard) {
        finish();
      } else {
        stop();
        changed();
      }
    }
  }

  bool get warning => _speech.warning;
  int _replyBytes = 0;
  bool _result = false;
  bool _native = false;
  bool _cancelled = false;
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
        if (message is List<int>) {
          _replyBytes += message.length;
          if (stage != VoiceStage.replying ||
              _replyBytes > 480000 ||
              message.length > 8192 ||
              message.isEmpty ||
              message.length.isOdd) {
            throw const FormatException('Unexpected reply');
          }
          if (!muted && !_cancelled) {
            await _audio('play', Uint8List.fromList(message));
          }
          continue;
        }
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
            while (!stopped &&
                !muted &&
                !_cancelled &&
                await audio.invokeMethod<bool>('drained') != true) {
              await Future<void>.delayed(const Duration(milliseconds: 50));
            }
            if (stopped) return;
            await _audio('stop');
            if (stopped) return;
            await _listen();
          case 'task.error':
            final code = frame['code'] as String;
            throw ApiException(
              code == 'ai_invalid_task' ? 422 : 503,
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
    _replyBytes = 0;
    _result = false;
    _cancelled = false;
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
    if (stage != VoiceStage.listening || !_speech.heard) return;
    stage = VoiceStage.processing;
    _limit(35);
    unawaited(_audio('pauseMic'));
    _socket!.add(jsonEncode({'type': 'turn.end'}));
    changed();
  }

  void interrupt() {
    if (stage != VoiceStage.replying) return;
    _cancelled = true;
    unawaited(_audio('flush'));
    changed();
  }

  void toggleMute() {
    muted = !muted;
    if (muted) {
      interrupt();
    }
    changed();
  }
}
