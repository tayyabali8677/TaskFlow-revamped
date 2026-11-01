/// P1-T20: when the reconciler runs (start, writes, midnight, resume, clock
/// and zone changes). Fake timers, a spy instead of the real reconciler.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/reminders/reminder_triggers.dart';

void main() {
  late StreamController<void> writes;
  late int runs;
  late DateTime clock;
  late ReminderTriggers triggers;

  tearDown(() => writes.close());

  setUp(() {
    writes = StreamController<void>.broadcast();
    runs = 0;
    clock = DateTime(2026, 11, 1, 23, 50);
  });

  ReminderTriggers make() => triggers = ReminderTriggers(
        reconcile: () async => runs++,
        changes: writes.stream,
        now: () => clock,
      );

  Future<void> tickFor(WidgetTester tester, Duration d) async {
    // Advance fake time and the injected wall clock together.
    var left = d;
    while (left > Duration.zero) {
      final step =
          left > const Duration(minutes: 1) ? const Duration(minutes: 1) : left;
      clock = clock.add(step);
      await tester.pump(step);
      left -= step;
    }
  }

  testWidgets('start reconciles once; writes are debounced into one pass',
      (tester) async {
    make().start();
    await tester.pump();
    expect(runs, 1);

    for (var i = 0; i < 5; i++) {
      writes.add(null);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(runs, 1, reason: 'still within the debounce window');
    await tester.pump(const Duration(milliseconds: 600));
    expect(runs, 2);
    triggers.dispose();
  });

  testWidgets('midnight rollover re-plans, and arms the next midnight',
      (tester) async {
    make().start();
    await tester.pump();
    runs = 0;

    await tickFor(tester, const Duration(minutes: 11)); // past 00:00
    expect(runs, 1);
    await tickFor(tester, const Duration(hours: 24));
    expect(runs, 2);
    triggers.dispose();
  });

  testWidgets('resume re-plans', (tester) async {
    make().start();
    await tester.pump();
    runs = 0;
    triggers.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(runs, 1);
    triggers.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump();
    expect(runs, 1);
    triggers.dispose();
  });

  testWidgets('a clock jump re-plans; ordinary ticks do not', (tester) async {
    clock = DateTime(2026, 11, 1, 12);
    make().start();
    await tester.pump();
    runs = 0;

    await tickFor(tester, const Duration(minutes: 5));
    expect(runs, 0);

    // The user sets the clock back an hour.
    clock = clock.subtract(const Duration(hours: 1));
    await tester.pump(const Duration(minutes: 1));
    expect(runs, 1);
    triggers.dispose();
  });

  testWidgets('dispose stops everything', (tester) async {
    make().start();
    await tester.pump();
    triggers.dispose();
    runs = 0;
    writes.add(null);
    await tester.pump(const Duration(minutes: 5));
    expect(runs, 0);
  });
}
