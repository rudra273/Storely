import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../api/api_client.dart';
import '../api/http_client_factory.dart';
import '../app_log.dart';
import 'ai_messages.dart';
import 'biller.dart';
import 'biller_timing.dart';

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

/// One open connection to the Biller server.
abstract interface class BillerSocket {
  /// Text messages. Closes when the connection is lost.
  Stream<Object?> get messages;
  void send(String message);
  void sound(Uint8List pcm);
  Future<void> close();
}

class _WebSocketBiller implements BillerSocket {
  final WebSocket _socket;
  _WebSocketBiller(this._socket);
  @override
  Stream<Object?> get messages => _socket;
  @override
  void send(String message) => _socket.add(message);
  @override
  void sound(Uint8List pcm) => _socket.add(pcm);
  @override
  Future<void> close() => _socket.close();
}

/// How New Bill reaches the Biller server. Tests play a script here.
Future<BillerSocket> Function(AiClient client) openBillerSocket =
    _openWebSocket;

Future<BillerSocket> _openWebSocket(AiClient client) async {
  final transport = createApiTransport()
    ..connectionTimeout = const Duration(seconds: 10);
  try {
    final socket = await WebSocket.connect(
      liveUri(client.api.baseUrl, client.shop).toString(),
      customClient: transport,
      compression: CompressionOptions.compressionOff,
    );
    // A lost network is noticed even when nobody is speaking.
    socket.pingInterval = const Duration(seconds: 8);
    return _WebSocketBiller(socket);
  } finally {
    transport.close(force: true);
  }
}

/// The phone's microphone: 16 kHz mono PCM, never written to storage.
abstract interface class BillerMic {
  /// Asks for the permission when it was not given yet.
  Future<bool> permission();
  Future<void> start(void Function(Uint8List) sound, void Function() lost);
  Future<void> stop();
}

class PhoneMic implements BillerMic {
  static const channel = MethodChannel('storely/assist/audio');
  const PhoneMic();

  @override
  Future<bool> permission() async =>
      await channel.invokeMethod<bool>('permission') ?? false;

  @override
  Future<void> start(
    void Function(Uint8List) sound,
    void Function() lost,
  ) async {
    channel.setMethodCallHandler((call) async {
      if (call.method == 'pcm') sound(call.arguments as Uint8List);
      if (call.method == 'stopped') lost();
    });
    await channel.invokeMethod<void>('start');
  }

  @override
  Future<void> stop() async {
    channel.setMethodCallHandler(null);
    await channel.invokeMethod<void>('stop');
  }

  /// The short sound when an item went on the bill.
  static Future<void> chime() async {
    try {
      await channel.invokeMethod<void>('chime');
    } catch (_) {
      // The item on screen is enough.
    }
  }
}

enum BillerPhase { connecting, listening, reconnecting, stopping, off }

/// Why the mic is off.
enum BillerEnd {
  user,
  silence,
  limit,
  access,
  replaced,

  /// The connection could not be restored.
  offline,
  permission,

  /// A phone call or another app took the microphone.
  interrupted,
  failed,
}

typedef BillerStop = ({BillerEnd end, String? code});

/// The live session of Storely Biller. The mic stays open for the whole bill;
/// nothing the bill does ever pauses it.
class BillerLive extends ChangeNotifier {
  final BillerItems items;
  final Future<BillerTicket> Function(String requestKey) ticket;
  final Future<BillerSocket> Function() connect;
  final BillerMic mic;

  /// Seconds left today, sent once near the end.
  final void Function(int seconds)? onWarning;

  /// Waits before each try to reconnect.
  final List<Duration> retry;

  BillerLive({
    required this.items,
    required this.ticket,
    required this.connect,
    this.mic = const PhoneMic(),
    this.onWarning,
    this.retry = const [
      Duration(milliseconds: 300),
      Duration(seconds: 2),
      Duration(seconds: 5),
    ],
  });

  static const _early = 8 * 32000;
  static const _toReady = Duration(seconds: 10);
  static const _window = Duration(seconds: 30);

  /// A connection this long was a good one, so the next loss starts afresh.
  static const _good = Duration(seconds: 10);
  static const _lastWords = Duration(seconds: 5);

  BillerPhase phase = BillerPhase.connecting;

  /// The AI is busy with what was just said.
  bool working = false;
  Timer? _thinking;

  /// Runs from the last words until a tool call answers them. Debug builds only.
  Timer? _unanswered;

  /// Loudness from 0 to 1, for the microphone animation.
  final level = ValueNotifier<double>(0);

  /// For timing only: since the last loud sound, and since the last words.
  final _sinceSound = Stopwatch(), _sinceWords = Stopwatch();
  double _loudest = 0;

  final _held = Queue<Uint8List>();
  int _heldBytes = 0;
  bool _hold = true, _ready = false, _wasReady = false, _disposed = false;
  BillerSocket? _socket;
  Completer<BillerStop?>? _connection;
  final _cancel = Completer<BillerStop>();
  Timer? _limit;

  /// Runs until the mic is off, and says why. Call once.
  Future<BillerStop> run() async {
    BillerStop stop;
    try {
      stop = await _run();
    } catch (error, stack) {
      AppLog.error('Voice billing', error.runtimeType, stack);
      stop = (end: BillerEnd.failed, code: null);
    }
    _limit?.cancel();
    await _micOff();
    await items.settled;
    _show(BillerPhase.off);
    return stop;
  }

  Future<BillerStop> _run() async {
    if (!await mic.permission()) return (end: BillerEnd.permission, code: null);
    if (_cancel.isCompleted) return _cancel.future;
    var timing = BillerTiming();
    await mic.start(_sound, () => _end(BillerEnd.interrupted));
    timing.step('mic');
    var tries = 0;
    final gap = Stopwatch();
    while (true) {
      final left = gap.isRunning ? _window - gap.elapsed : _toReady;
      final good = Stopwatch();
      BillerStop? stop;
      Object? failure;
      try {
        stop = await Future.any([
          _connect(left < _toReady ? left : _toReady, good, timing),
          _cancel.future,
        ]);
      } on FormatException {
        rethrow;
      } on ApiException catch (error) {
        // Refused, not lost: asking again cannot help.
        if (error.status >= 400 && error.status < 500) {
          return (end: BillerEnd.failed, code: error.code);
        }
        failure = error;
      } catch (error) {
        failure = error;
      }
      if (stop != null) return stop;
      if (phase == BillerPhase.stopping) {
        return (end: BillerEnd.user, code: null);
      }
      if (failure != null && !_wasReady) {
        return (
          end: BillerEnd.offline,
          code: failure is ApiException ? failure.code : null,
        );
      }
      if (good.elapsed >= _good) {
        tries = 0;
        gap
          ..stop()
          ..reset();
      }
      gap.start();
      if (tries >= retry.length || gap.elapsed >= _window) {
        return (end: BillerEnd.offline, code: null);
      }
      // A connection never replays old sound.
      _hold = false;
      _clear();
      _show(BillerPhase.reconnecting);
      final cancelled = await Future.any([
        Future<BillerStop?>.delayed(retry[tries++]),
        _cancel.future,
      ]);
      if (cancelled != null) return cancelled;
      timing = BillerTiming();
    }
  }

  /// One connection. Null when it was lost and may be opened again.
  Future<BillerStop?> _connect(
    Duration most,
    Stopwatch good,
    BillerTiming timing,
  ) async {
    // The bill sent below must include what the last connection asked for.
    await items.settled;
    if (_cancel.isCompleted) return null;
    final grant = await ticket(const Uuid().v4()).timeout(most);
    timing.step('ticket');
    if (_cancel.isCompleted) return null;
    final opening = connect();
    final BillerSocket socket;
    try {
      socket = await opening.timeout(most);
    } on TimeoutException {
      unawaited(opening.then((s) => s.close()).catchError((Object _) {}));
      rethrow;
    }
    if (_cancel.isCompleted) {
      unawaited(socket.close());
      return null;
    }
    timing.step('socket');
    final done = _connection = Completer<BillerStop?>();
    void finish(BillerStop? stop) {
      if (!done.isCompleted) done.complete(stop);
    }

    _socket = socket;
    final early = <Json>[];
    void send(Json message) => socket.send(jsonEncode(message));
    socket.send(
      jsonEncode({
        'type': 'auth',
        'v': 3,
        'session_id': grant.sessionId,
        'ticket': grant.ticket,
      }),
    );
    final link = items.open((m) => _ready ? send(m) : early.add(m));
    send(items.state);
    final timer = Timer(most, () => finish(null));
    final listening = socket.messages.listen(
      (message) {
        if (done.isCompleted) return;
        try {
          final frame = _read(message);
          switch (frame) {
            case {'type': 'session.ready', 'seconds_left': final int _}
                when !_ready:
              timer.cancel();
              good.start();
              _ready = _wasReady = true;
              early.forEach(send);
              _held.forEach(socket.sound);
              _clear();
              _hold = false;
              _show(BillerPhase.listening);
              timing
                ..step('AI ready')
                ..log('connect');
            case {'type': 'transcript', 'text': final String _}:
              // Never shown; the bill is what the merchant watches.
              _sinceWords
                ..reset()
                ..start();
              _expectAction();
              _heard();
            case {'type': 'tool.call', 'seq': final int seq}
                when seq > 0 && _ready:
              _unanswered?.cancel();
              link.receive(
                seq,
                ToolCall.parse(frame, billerTools),
                _callTiming(),
              );
              _work(true);
              unawaited(items.settled.then((_) => _work(false)));
            case {'type': 'limit.warning', 'seconds_left': final int seconds}:
              onWarning?.call(seconds);
            case {'type': 'session.ended', 'reason': final String reason}:
              finish(_ended(reason, frame['code']));
            default:
              throw const FormatException('Unexpected voice message');
          }
        } catch (error, stack) {
          if (!done.isCompleted) done.completeError(error, stack);
        }
      },
      onError: (Object _) => finish(null),
      onDone: () => finish(null),
      cancelOnError: true,
    );
    try {
      return await done.future;
    } finally {
      good.stop();
      timer.cancel();
      if (_unanswered?.isActive ?? false) _noAction();
      _unanswered?.cancel();
      _ready = false;
      _socket = null;
      _connection = null;
      _work(false);
      link.close();
      unawaited(listening.cancel());
      unawaited(socket.close().catchError((Object _) {}));
    }
  }

  static Json _read(Object? message) {
    if (message is! String || message.length > 64000) {
      throw const FormatException('Unexpected voice message');
    }
    final frame = jsonDecode(message);
    return frame is Json
        ? frame
        : throw const FormatException('Unexpected voice message');
  }

  /// Null for `provider_lost`, which is the one end that reconnects.
  static BillerStop? _ended(String reason, Object? code) => switch (reason) {
    'provider_lost' => null,
    'user' => (end: BillerEnd.user, code: null),
    'silence' => (end: BillerEnd.silence, code: null),
    'limit' => (end: BillerEnd.limit, code: null),
    'access_changed' => (end: BillerEnd.access, code: null),
    'replaced' => (end: BillerEnd.replaced, code: null),
    'error' => (end: BillerEnd.failed, code: code as String?),
    _ => throw const FormatException('Unexpected end of voice session'),
  };

  /// How long the AI took. Shop noise, or talking on, makes 'after sound' too
  /// short; 'after words' counts from the last transcript.
  BillerTiming _callTiming() => BillerTiming()
    ..add('after sound', _passed(_sinceSound))
    ..add('after words', _passed(_sinceWords));

  /// The AI may hear an item and do nothing. Without this the log shows no
  /// trace of it. Talk that is not about the bill is logged too.
  void _expectAction() {
    if (!kDebugMode) return;
    _unanswered?.cancel();
    _unanswered = Timer(const Duration(seconds: 4), _noAction);
  }

  void _noAction() => _callTiming().log('heard words, no action');

  static int? _passed(Stopwatch since) =>
      since.isRunning ? since.elapsedMilliseconds : null;

  void _sound(Uint8List pcm) {
    if (pcm.length < 2 || pcm.length > 8192 || pcm.length.isOdd) return;
    final data = ByteData.sublistView(pcm);
    var peak = 0;
    for (var i = 0; i + 1 < pcm.length; i += 8) {
      final v = data.getInt16(i, Endian.little).abs();
      if (v > peak) peak = v;
    }
    if (kDebugMode) {
      _loudest = math.max(_loudest * .999, peak.toDouble());
      if (peak > math.max(800, _loudest / 4)) {
        _sinceSound
          ..reset()
          ..start();
      }
    }
    if (!_disposed) level.value = (peak / 9000).clamp(0.0, 1.0);
    if (_ready) {
      _socket?.sound(pcm);
    } else if (_hold) {
      _held.addLast(pcm);
      _heldBytes += pcm.length;
      while (_heldBytes > _early) {
        _heldBytes -= _held.removeFirst().length;
      }
    }
  }

  void _clear() {
    _held.clear();
    _heldBytes = 0;
  }

  /// Words arrive while the merchant speaks. After a short pause the AI is at
  /// work, until it changes the bill or turns out to have nothing to do.
  void _heard() {
    _work(false);
    _thinking = Timer(const Duration(milliseconds: 400), () {
      _work(true);
      _thinking = Timer(const Duration(seconds: 3), () => _work(false));
    });
  }

  void _work(bool on) {
    _thinking?.cancel();
    if (_disposed || working == on) return;
    working = on;
    notifyListeners();
  }

  void _show(BillerPhase next) {
    if (_disposed || phase == next) return;
    phase = next;
    notifyListeners();
  }

  bool _micStopped = false;
  Future<void> _micOff() async {
    if (_micStopped) return;
    _micStopped = true;
    if (!_disposed) level.value = 0;
    try {
      await mic.stop();
    } catch (error, stack) {
      AppLog.error('Voice billing mic', error.runtimeType, stack);
    }
  }

  void _end(BillerEnd end) {
    if (!_cancel.isCompleted) _cancel.complete((end: end, code: null));
    final done = _connection;
    if (done != null && !done.isCompleted) {
      done.complete((end: end, code: null));
    }
  }

  /// Turns the mic off. Items already spoken may still arrive for a moment.
  void stop() {
    if (phase == BillerPhase.stopping || phase == BillerPhase.off) return;
    unawaited(_micOff());
    if (!_ready) return _end(BillerEnd.user);
    _show(BillerPhase.stopping);
    _socket!.send(jsonEncode(const {'type': 'mic.stop'}));
    _limit = Timer(_lastWords, () => _end(BillerEnd.user));
  }

  /// Ends at once, for example when the app leaves the screen.
  void abort() => _end(BillerEnd.user);

  @override
  void dispose() {
    _disposed = true;
    _thinking?.cancel();
    abort();
    unawaited(_micOff());
    level.dispose();
    super.dispose();
  }
}
