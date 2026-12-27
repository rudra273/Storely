import 'package:flutter/foundation.dart';

import '../app_log.dart';

/// How long each step of voice billing takes, in the log of debug builds only.
/// Holds step names and milliseconds, never what was said or any item.
class BillerTiming {
  final _watch = Stopwatch()..start();
  final _steps = <String>[];
  int _last = 0;

  /// The time since the step before.
  void step(String name) {
    if (!kDebugMode) return;
    final now = _watch.elapsedMilliseconds;
    add(name, now - _last);
    _last = now;
  }

  /// A time measured elsewhere, or beside the other steps.
  void add(String name, int? ms) {
    if (kDebugMode && ms != null) _steps.add('$name $ms');
  }

  void log(String what) {
    if (!kDebugMode) return;
    AppLog.info(
      'Biller $what (ms): ${[..._steps, 'total ${_watch.elapsedMilliseconds}'].join(', ')}',
    );
  }
}
