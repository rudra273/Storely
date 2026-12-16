import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/services/sync/sync_coordinator.dart';

void main() {
  test(
    'edits during upload coalesce without losing an explicit decision',
    () async {
      final c = SyncCoordinator();
      final started = Completer<void>();
      final unblock = Completer<void>();
      final jobs = <String>[];
      final run = c.request(() async {
        started.complete();
        await unblock.future;
        jobs.add('first');
      });
      await started.future;
      for (var i = 0; i < 10; i++) {
        expect(
          c.request(() async {
            jobs.add('background');
          }),
          same(run),
        );
      }
      c.request(() async {
        jobs.add('choice');
      }, explicit: true);
      c.request(() async {
        jobs.add('timer');
      });
      unblock.complete();
      await run;
      expect(jobs, ['first', 'choice']);
      expect(c.running, isNull);
    },
  );
  test('a failed pass does not discard the queued pass', () async {
    final c = SyncCoordinator();
    var retried = false;
    await expectLater(
      c.request(() async {
        c.request(() async {
          retried = true;
        });
        throw StateError('failed');
      }),
      throwsStateError,
    );
    expect(retried, isTrue);
    expect(c.running, isNull);
  });
}
