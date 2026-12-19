import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../api/api_client.dart';

/// The socket only wakes the HTTP reader. Always compare the initial head
/// on reconnect so a missed notification cannot strand the local replica.
class LiveSync {
  WebSocket? _socket;
  Timer? _retry;
  int _epoch = 0;
  (ApiClient, String, String)? _scope;

  void stop() {
    _epoch++;
    _scope = null;
    _retry?.cancel();
    unawaited(_socket?.close());
    _socket = null;
  }

  void watch(
    ApiClient api,
    String shop,
    String user,
    Future<void> Function(String generation, int revision) notify, {
    void Function()? onDisconnected,
  }) {
    final scope = (api, shop, user);
    if (_scope == scope) return;
    stop();
    _scope = scope;
    final epoch = _epoch;
    var delay = 2;
    Future<void> connect() async {
      if (epoch != _epoch || api.user?.id != user) return;
      WebSocket? active;
      try {
        active = await api.openChangeSocket(shop, user);
        if (epoch != _epoch || api.user?.id != user) return;
        _socket = active;
        await for (final frame in active) {
          if (epoch != _epoch || api.user?.id != user) return;
          if (frame is! String || frame.length > 512) break;
          final head = jsonDecode(frame) as Map;
          final generation = head['generation'] as String;
          final revision = head['revision'] as int;
          if (generation.isEmpty || revision < 0) break;
          delay = 2;
          await notify(generation, revision);
        }
      } catch (_) {
        // Notifications are advisory. The regular sync timer remains active
        // on old deployments, disconnections and expired access tokens.
      } finally {
        unawaited(active?.close());
        if (epoch == _epoch && api.user?.id == user) {
          _socket = null;
          if (active != null) onDisconnected?.call();
          _retry = Timer(
            Duration(seconds: delay + Random().nextInt(delay)),
            connect,
          );
          delay = min(90, delay * 2);
        }
      }
    }

    unawaited(connect());
  }
}
