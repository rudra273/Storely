import 'dart:async';

/// A new trigger while a pass is in progress needs another pass. Coalesce a
/// burst, but never overwrite a user's explicit first-sync choice with a timer.
class SyncCoordinator {
  Future<void>? _running;
  Future<void>? get running => _running;
  Future<void> Function()? _pending;
  bool _explicit = false;

  Future<void> request(Future<void> Function() work, {bool explicit = false}) {
    if (!_explicit || explicit) {
      _pending = work;
      _explicit = explicit;
    }
    return _running ??= Future.microtask(_drain);
  }

  Future<void> _drain() async {
    Object? failure;
    StackTrace? trace;
    try {
      while (_pending != null) {
        final job = _pending!;
        _pending = null;
        _explicit = false;
        try {
          await job();
        } catch (error, stack) {
          failure ??= error;
          trace ??= stack;
        }
      }
    } finally {
      _running = null;
    }
    if (failure != null) Error.throwWithStackTrace(failure, trace!);
  }
}
