/// Why `BackupController.restore` "hangs" when it is called inside one
/// `tester.runAsync` block of a widget test, while the same code finishes at
/// once in a plain `test` (`test/e2e/data_lifecycle_test.dart`).
///
/// `runAsync` runs its callback in a child of the FakeAsync zone whose timers
/// and microtasks go to the real event loop. Anything a Riverpod provider
/// creates from a callback that belongs to the fake zone (the widget tree
/// subscribed to Drift streams there, and a write wakes those listeners)
/// is a future whose continuation sits in FakeAsync's microtask queue. That
/// queue only drains when the test body itself yields to the framework, that
/// is when `runAsync` returns or on `pump`. A controller method that writes
/// and then awaits a provider future inside ONE `runAsync` block therefore
/// waits for a queue that cannot drain until that very block ends: a deadlock
/// that exists only in the harness. `restore` writes (safety backup, then the
/// preference bookkeeping) and then awaits providers, so it shows it; reading
/// the same providers after leaving `runAsync` does not.
///
/// The app has a single zone, so there is no such queue. The real-zone
/// end-to-end test drives this same controller against a file-backed database
/// on a background isolate and finishes in about a second. See
/// `docs/handoff/DECISIONS.md` ("restore hang").
///
/// If this test starts failing after a Flutter or Riverpod upgrade, the
/// harness no longer has the quirk, and the `unawaited(...)` plus `settle`
/// driving in `data_backup/*_test.dart` can become a plain
/// `tester.runAsync(controller.restore)`.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';

import '../features/settings/data_backup/harness.dart';

void main() {
  testWidgets(
      'a provider await after a write, inside one runAsync block, '
      'waits for the fake zone', (tester) async {
    final h = DataHarness(tester);
    await h.start();

    Future<Object?> raceProviderRead() => Future.any<Object?>([
          h.container.read(backupServiceProvider.future),
          Future<Object?>.delayed(
            const Duration(milliseconds: 500),
            () => 'stalled',
          ),
        ]);

    final inside = await tester.runAsync(() async {
      final before = await raceProviderRead();
      await h.tasks.create(title: 'Alpha');
      final after = await raceProviderRead();
      return (before, after);
    });
    expect(inside!.$1, isNot('stalled'), reason: 'before any write');
    expect(inside.$2, 'stalled', reason: 'after a write, same block');

    // Back in the test body the framework drains the fake queue: no stall.
    final later = await tester.runAsync(raceProviderRead);
    expect(later, isNot('stalled'));
  });
}
