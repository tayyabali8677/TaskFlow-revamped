/// When sync runs: on start, on resume, a few seconds after local writes (one
/// run for a burst), every five minutes, and never when sync is not set up.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/sync/sync_scheduler.dart';

void main() {
  late StreamController<int> writes;
  late int syncs;
  late int maintenances;
  late int subscriptions;
  Completer<void>? hold;

  SyncScheduler make() => SyncScheduler(
        runSync: () async {
          syncs++;
          if (hold != null) await hold!.future;
        },
        runMaintenance: () async => maintenances++,
        localWrites: () {
          subscriptions++;
          return writes.stream;
        },
      );

  setUp(() {
    writes = StreamController<int>.broadcast();
    syncs = 0;
    maintenances = 0;
    subscriptions = 0;
    hold = null;
  });

  tearDown(() => writes.close());

  testWidgets('not enabled: no work, no subscription, nothing runs',
      (tester) async {
    {
      final s = make();
      writes.add(3);
      await tester.pump();
      s.onResume();
      await tester.pump(const Duration(hours: 3));
      expect(s.hasWork, isFalse);
      expect(subscriptions, 0);
      expect(syncs, 0);
      expect(maintenances, 0);
      // Switching off again leaves nothing behind either.
      s.setEnabled(false);
      expect(s.hasWork, isFalse);
    }
  });

  testWidgets('turning on syncs and does maintenance after the start-up delay',
      (tester) async {
    {
      final s = make()..setEnabled(true);
      expect(s.hasWork, isTrue);
      expect(syncs, 0);
      await tester.pump(const Duration(seconds: 3));
      expect(syncs, 1);
      expect(maintenances, 1);
      s.dispose();
    }
  });

  testWidgets('a burst of writes is one run, 3 seconds after the last',
      (tester) async {
    {
      final s = make()..setEnabled(true);
      await tester.pump(const Duration(seconds: 3));
      syncs = 0;
      writes.add(1);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      writes.add(2);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      writes.add(3);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(syncs, 0, reason: 'each write restarts the wait');
      await tester.pump(const Duration(seconds: 2));
      expect(syncs, 1);
      s.dispose();
    }
  });

  testWidgets(
      'an empty queue (after a run published everything) schedules nothing',
      (tester) async {
    {
      final s = make()..setEnabled(true);
      await tester.pump(const Duration(seconds: 3));
      syncs = 0;
      writes.add(0);
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));
      expect(syncs, 0);
      s.dispose();
    }
  });

  testWidgets('every five minutes while open', (tester) async {
    {
      final s = make()..setEnabled(true);
      await tester.pump(const Duration(seconds: 3));
      syncs = 0;
      await tester.pump(const Duration(minutes: 5));
      expect(syncs, 1);
      await tester.pump(const Duration(minutes: 5));
      expect(syncs, 2);
      s.dispose();
    }
  });

  testWidgets('maintenance is tried every hour', (tester) async {
    {
      final s = make()..setEnabled(true);
      await tester.pump(const Duration(seconds: 3));
      maintenances = 0;
      await tester.pump(const Duration(hours: 2, minutes: 1));
      expect(maintenances, 2);
      s.dispose();
    }
  });

  testWidgets('resume syncs; resume while not enabled does not',
      (tester) async {
    {
      final s = make();
      s.onResume();
      await tester.pump();
      expect(syncs, 0);
      s.setEnabled(true);
      await tester.pump(const Duration(seconds: 3));
      syncs = 0;
      s.onResume();
      await tester.pump();
      expect(syncs, 1);
      s.dispose();
    }
  });

  testWidgets('a write during a run is picked up by one more run, not a pile',
      (tester) async {
    {
      final s = make()..setEnabled(true);
      hold = Completer<void>();
      await tester.pump(const Duration(seconds: 3));
      expect(syncs, 1);
      // Running. Resume and timer ticks while running only note "again".
      s.onResume();
      s.onResume();
      await tester.pump();
      expect(syncs, 1);
      final done = hold!;
      hold = null;
      done.complete();
      await tester.pump(const Duration(seconds: 4));
      expect(syncs, 2);
      s.dispose();
    }
  });

  testWidgets('turning off stops everything, including a pending debounce',
      (tester) async {
    {
      final s = make()..setEnabled(true);
      await tester.pump(const Duration(seconds: 3));
      syncs = 0;
      writes.add(1);
      await tester.pump();
      s.setEnabled(false);
      expect(s.hasWork, isFalse);
      await tester.pump(const Duration(hours: 1));
      expect(syncs, 0);
      expect(writes.hasListener, isFalse);
    }
  });
}
