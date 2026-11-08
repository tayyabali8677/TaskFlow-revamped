/// Audit: a sync requested while the maintenance job holds the scheduler is
/// remembered and runs afterwards, not dropped until the next five minute tick.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/sync/sync_scheduler.dart';

void main() {
  testWidgets('a local write during maintenance still causes a sync soon',
      (tester) async {
    final writes = StreamController<int>.broadcast();
    addTearDown(writes.close);
    var syncs = 0;
    final hold = Completer<void>();
    final s = SyncScheduler(
      runSync: () async => syncs++,
      runMaintenance: () => hold.future,
      localWrites: () => writes.stream,
    )..setEnabled(true);

    await tester.pump(const Duration(seconds: 3));
    expect(syncs, 1); // start-up run; maintenance is now holding the scheduler

    writes.add(1);
    await tester.pump(const Duration(seconds: 4)); // debounce fires, is held
    expect(syncs, 1);

    hold.complete();
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(seconds: 4));
    expect(syncs, 2, reason: 'the write made during maintenance was forgotten');
    s.dispose();
  });
}
