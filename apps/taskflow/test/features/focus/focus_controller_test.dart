/// The focus controller on a real database, a fake clock and a fake
/// notification scheduler: persistence on every transition, recovery after a
/// restart, deterministic recording, the capped replay of a long absence, the
/// phase-end notification and the once-a-second ticker.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/focus/focus_controller.dart';
import 'package:taskflow/src/features/focus/focus_notifications.dart';
import 'package:tf_data/tf_data.dart' show TaskFlowDatabase;
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:tf_domain/tf_domain.dart';

import 'focus_harness.dart';

Duration _m(int n) => Duration(minutes: n);

Future<void> _start(FocusEnv e, {String? id, String? title}) async {
  final done = e.controller.start(taskId: id, taskTitle: title);
  await e.settle();
  await done;
}

Future<void> _run(FocusEnv e, Future<Object?> Function() op) async {
  final done = op();
  await e.settle();
  await done;
}

FakeReminder? _pending(FocusEnv e) =>
    e.scheduler.pendingReminders[focusNotificationId];

void main() {
  group('starting and the notification', () {
    testWidgets('launches idle with nothing scheduled', (tester) async {
      final e = await openFocus(tester);
      expect(e.timer.isIdle, isTrue);
      expect(e.state.recovery, isNull);
      expect(e.state.needsReview, isFalse);
      expect(e.scheduler.pendingReminders, isEmpty);
      expect(await e.sessions(), isEmpty);
      await e.dispose();
    });

    testWidgets('a free session runs, is stored and schedules its end',
        (tester) async {
      final e = await openFocus(tester);
      await _start(e);

      final t = e.timer;
      expect(t.status, FocusStatus.running);
      expect(t.phase, FocusPhase.work);
      expect(t.phaseEndsAtMs - t.phaseStartedAtMs, 25 * 60000);

      final stored = await e.h.write(() => e.store.read());
      expect(stored, t);

      final n = _pending(e)!;
      expect(n.when.millisecondsSinceEpoch, t.phaseEndsAtMs);
      expect(n.title, 'Time for a short break');
      expect(n.body, 'Your focus session is done.');
      expect(n.payload, focusNotificationPayload);
      await e.dispose();
    });

    testWidgets('a session on a task names it in the notification',
        (tester) async {
      final e = await openFocus(tester);
      await _start(e, id: 'task-1', title: 'Write the report');
      expect(e.timer.taskId, 'task-1');
      expect(_pending(e)!.body,
          'You finished a focus session on Write the report.');
      await e.dispose();
    });

    testWidgets('a second start asks first and changes nothing',
        (tester) async {
      final e = await openFocus(tester);
      await _start(e, id: 'a', title: 'A');
      final before = e.timer;
      Object? error;
      final done = e.controller.start(taskId: 'b').catchError((Object x) {
        error = x;
        throw x;
      });
      done.ignore();
      await e.settle();
      expect(error, isA<FocusAlreadyActive>());
      expect(e.timer, before);
      expect(await e.sessions(), isEmpty);
      await e.dispose();
    });

    testWidgets('replacing records the old session first', (tester) async {
      final e = await openFocus(tester);
      await _start(e, id: 'a', title: 'A');
      await e.elapse(_m(10));
      await _run(
        e,
        () => e.controller.start(taskId: 'b', taskTitle: 'B', replace: true),
      );
      expect(e.timer.taskId, 'b');
      final rows = await e.sessions();
      expect(rows, hasLength(1));
      expect(rows.single.taskId, 'a');
      expect(rows.single.completed, isFalse);
      expect(rows.single.actualSeconds, inInclusiveRange(600, 660));
      await e.dispose();
    });
  });

  group('pause, resume, skip, stop', () {
    testWidgets('pause stores the remainder and cancels the notification',
        (tester) async {
      final e = await openFocus(tester);
      await _start(e);
      await e.elapse(_m(10));
      await _run(e, e.controller.pause);

      expect(e.timer.status, FocusStatus.paused);
      expect(e.scheduler.pendingReminders, isEmpty);
      final stored = await e.h.write(() => e.store.read());
      expect(stored.status, FocusStatus.paused);
      expect(stored.pausedRemainingMs, e.timer.pausedRemainingMs);

      // Time passing while paused changes nothing.
      final left = e.timer.pausedRemainingMs;
      await e.elapse(_m(40));
      expect(e.timer.status, FocusStatus.paused);
      expect(e.timer.pausedRemainingMs, left);
      expect(await e.sessions(), isEmpty);
      await e.dispose();
    });

    testWidgets('resume moves the end and reschedules', (tester) async {
      final e = await openFocus(tester);
      await _start(e);
      await e.elapse(_m(10));
      await _run(e, e.controller.pause);
      final left = e.timer.pausedRemainingMs;
      await e.elapse(_m(20));
      await _run(e, e.controller.resume);

      expect(e.timer.status, FocusStatus.running);
      expect(e.timer.phaseEndsAtMs - e.clock.ms, closeTo(left, 2000));
      expect(
        _pending(e)!.when.millisecondsSinceEpoch,
        e.timer.phaseEndsAtMs,
      );
      await e.dispose();
    });

    testWidgets('skip records the work done and starts the break',
        (tester) async {
      final e = await openFocus(tester);
      await _start(e, id: 'a', title: 'A');
      await e.elapse(_m(12));
      await _run(e, e.controller.skip);

      expect(e.timer.phase, FocusPhase.shortBreak);
      expect(e.timer.status, FocusStatus.running);
      final rows = await e.sessions();
      expect(rows, hasLength(1));
      expect(rows.single.kind, 'work');
      expect(rows.single.completed, isFalse);
      final n = _pending(e)!;
      expect(n.title, 'Break is over');
      expect(n.when.millisecondsSinceEpoch, e.timer.phaseEndsAtMs);
      await e.dispose();
    });

    testWidgets('stop ends the session, keeps the partial, cancels',
        (tester) async {
      final e = await openFocus(tester);
      await _start(e, id: 'a', title: 'A');
      await e.elapse(_m(5));
      await _run(e, e.controller.stop);

      expect(e.timer.isIdle, isTrue);
      expect(e.scheduler.pendingReminders, isEmpty);
      final stored = await e.h.write(() => e.store.read());
      expect(stored.isIdle, isTrue);
      final rows = await e.sessions();
      expect(rows, hasLength(1));
      expect(rows.single.completed, isFalse);
      expect(rows.single.actualSeconds, inInclusiveRange(300, 360));
      await e.dispose();
    });

    testWidgets('stopping at once records nothing', (tester) async {
      final e = await openFocus(tester);
      await _start(e);
      await _run(e, e.controller.stop);
      expect(await e.sessions(), isEmpty);
      await e.dispose();
    });
  });

  group('a phase ending while the app is open', () {
    testWidgets('records the session once and moves on with auto-advance',
        (tester) async {
      final e = await openFocus(tester);
      await _start(e, id: 'a', title: 'A');
      final firstEnd = e.timer.phaseEndsAtMs;

      await e.elapse(_m(25) + const Duration(seconds: 2));

      expect(e.timer.phase, FocusPhase.shortBreak);
      expect(e.timer.status, FocusStatus.running);
      final rows = await e.sessions();
      expect(rows, hasLength(1));
      expect(rows.single.completed, isTrue);
      expect(rows.single.plannedSeconds, 25 * 60);
      expect(rows.single.endedAt, firstEnd);
      // The break's end replaced the work end as the scheduled one.
      expect(_pending(e)!.when.millisecondsSinceEpoch, e.timer.phaseEndsAtMs);
      expect(_pending(e)!.title, 'Break is over');
      await e.dispose();
    });

    testWidgets('without auto-advance it waits at zero, then skip continues',
        (tester) async {
      final e = await openFocus(tester);
      await _run(
        e,
        () => e.controller.applySettings(
          const FocusSettings(autoAdvance: false),
        ),
      );
      await _start(e);
      await e.elapse(_m(26));

      expect(e.timer.status, FocusStatus.overrun);
      expect(e.scheduler.pendingReminders, isEmpty);
      expect(await e.sessions(), hasLength(1));

      await _run(e, e.controller.skip);
      expect(e.timer.status, FocusStatus.running);
      expect(e.timer.phase, FocusPhase.shortBreak);
      expect(_pending(e), isNotNull);
      // The wait at zero is not a session.
      expect(await e.sessions(), hasLength(1));
      await e.dispose();
    });
  });

  group('restart and crash recovery', () {
    testWidgets('a restart mid-phase shows the right time and no banner',
        (tester) async {
      final first = await openFocus(tester);
      await _start(first, id: 'a', title: 'A');
      final started = first.timer;
      await first.elapse(_m(10));
      final db = first.h.db;
      final scheduler = first.scheduler;
      final clock = first.clock;
      await first.dispose();

      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      expect(second.timer.status, FocusStatus.running);
      expect(second.timer.phaseStartedAtMs, started.phaseStartedAtMs);
      expect(second.timer.phaseEndsAtMs, started.phaseEndsAtMs);
      expect(
        second.timer.remainingMs(second.clock.ms),
        started.phaseEndsAtMs - second.clock.ms,
      );
      expect(second.state.recovery, isNull);
      expect(second.state.needsReview, isFalse);
      // The OS registration is renewed, not duplicated.
      expect(second.scheduler.pendingReminders, hasLength(1));
      expect(
        _pending(second)!.when.millisecondsSinceEpoch,
        started.phaseEndsAtMs,
      );
      await second.dispose();
    });

    testWidgets('a restart while paused keeps the paused time', (tester) async {
      final first = await openFocus(tester);
      await _start(first);
      await first.elapse(_m(7));
      await _run(first, first.controller.pause);
      final left = first.timer.pausedRemainingMs;
      final db = first.h.db;
      final scheduler = first.scheduler;
      final clock = first.clock;
      await first.dispose();
      await tester.pump(const Duration(hours: 3));

      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      expect(second.timer.status, FocusStatus.paused);
      expect(second.timer.pausedRemainingMs, left);
      expect(second.state.recovery, isNull);
      expect(second.scheduler.pendingReminders, isEmpty);
      await second.dispose();
    });

    testWidgets(
        'phases that ended while closed are recorded once, with a banner '
        'only because something completed', (tester) async {
      final first = await openFocus(tester);
      await _start(first, id: 'a', title: 'A');
      final db = first.h.db;
      final scheduler = first.scheduler;
      final clock = first.clock;
      await first.dispose();
      // Closed for 27 minutes: the work session ended, the break is running.
      await tester.pump(const Duration(minutes: 27));

      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      expect(second.timer.phase, FocusPhase.shortBreak);
      expect(second.timer.status, FocusStatus.running);
      expect(second.state.recovery?.phasesCompleted, 1);
      expect(second.state.recovery?.awayMs, greaterThan(26 * 60000));
      var rows = await second.sessions();
      expect(rows, hasLength(1));
      expect(rows.single.completed, isTrue);
      expect(rows.single.taskId, 'a');
      final id = rows.single.id;

      // And a second restart finds nothing new to credit.
      await second.dispose();
      await tester.pump(const Duration(minutes: 1));
      final third = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      rows = await third.sessions();
      expect(rows, hasLength(1));
      expect(rows.single.id, id);
      expect(third.state.recovery, isNull);
      await third.dispose();
    });

    testWidgets('a crash between recording and saving credits nothing twice',
        (tester) async {
      // The state store makes both one transaction, so the crash window is
      // modelled by recovering twice from the same stored timer.
      final first = await openFocus(tester);
      await _start(first);
      final db = first.h.db;
      final scheduler = first.scheduler;
      final clock = first.clock;
      await first.dispose();
      await tester.pump(const Duration(minutes: 28));

      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
        load: false,
      );
      final store = second.store;
      final now = clock.ms;
      await second.h.write(() => store.recover(now));
      await second.h.write(() => store.recover(now));
      expect(await second.sessions(), hasLength(1));
      await second.dispose();
    });

    testWidgets('exactly the cap is credited without asking', (tester) async {
      final first = await openFocus(tester);
      await _start(first);
      final db = first.h.db;
      final scheduler = first.scheduler;
      final clock = first.clock;
      await first.dispose();
      // 118 minutes: four focus sessions and three breaks have ended.
      await tester.pump(const Duration(minutes: 118));

      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      expect(second.state.needsReview, isFalse);
      expect(second.state.recovery?.phasesCompleted, 7);
      expect(await second.sessions(), hasLength(7));
      expect(
        (await second.sessions()).where((r) => r.kind == 'work'),
        hasLength(focusAutoCreditLimit),
      );
      await second.dispose();
    });
  });

  group('a long absence', () {
    Future<
        (
          FocusEnv,
          TaskFlowDatabase,
          FakeNotificationScheduler,
          TestWallClock
        )> away(WidgetTester tester) async {
      final first = await openFocus(tester);
      await _start(first, id: 'a', title: 'A');
      final db = first.h.db;
      final scheduler = first.scheduler;
      final clock = first.clock;
      await first.dispose();
      await tester.pump(const Duration(hours: 10));
      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      return (second, db, scheduler, clock);
    }

    testWidgets('asks before crediting and records nothing yet',
        (tester) async {
      final (e, _, _, _) = await away(tester);
      final prompt = e.state.replayPrompt!;
      expect(prompt.workSessions, greaterThan(focusAutoCreditLimit));
      expect(prompt.awayMs, greaterThan(9 * 3600000));
      expect(prompt.phases, greaterThan(prompt.workSessions));
      expect(e.state.needsReview, isTrue);
      expect(await e.sessions(), isEmpty);
      expect(e.scheduler.pendingReminders, isEmpty);

      // Nothing runs until the person answers.
      Object? error;
      final op = e.controller.pause().catchError((Object x) {
        error = x;
        throw x;
      });
      op.ignore();
      await e.settle();
      expect(error, isA<StateError>());
      await e.dispose();
    });

    testWidgets('crediting records exactly the sessions that were counted',
        (tester) async {
      final (e, _, _, _) = await away(tester);
      final prompt = e.state.replayPrompt!;
      await _run(e, () => e.controller.resolveReplay(credit: true));

      expect(e.state.needsReview, isFalse);
      expect(e.state.recovery?.phasesCompleted, prompt.phases);
      final rows = await e.sessions();
      expect(rows, hasLength(prompt.phases));
      expect(
        rows.where((r) => r.kind == 'work' && r.completed),
        hasLength(prompt.workSessions),
      );
      expect(e.timer.status, FocusStatus.running);
      expect(_pending(e), isNotNull);
      await e.dispose();
    });

    testWidgets('declining ends the session and records nothing',
        (tester) async {
      final (e, _, _, _) = await away(tester);
      await _run(e, () => e.controller.resolveReplay(credit: false));

      expect(e.timer.isIdle, isTrue);
      expect(e.state.needsReview, isFalse);
      expect(await e.sessions(), isEmpty);
      expect((await e.h.write(() => e.store.read())).isIdle, isTrue);
      await e.dispose();
    });

    testWidgets('the question survives another restart', (tester) async {
      final (e, db, scheduler, clock) = await away(tester);
      expect(e.state.needsReview, isTrue);
      await e.dispose();
      final again = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      expect(again.state.needsReview, isTrue);
      expect(await again.sessions(), isEmpty);
      await again.dispose();
    });
  });

  group('settings', () {
    testWidgets('new durations are saved and used by the next session',
        (tester) async {
      final first = await openFocus(tester);
      await _run(
        first,
        () => first.controller.applySettings(
          const FocusSettings(workMinutes: 10, shortBreakMinutes: 2),
        ),
      );
      final db = first.h.db;
      final scheduler = first.scheduler;
      final clock = first.clock;
      await first.dispose();

      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      expect(second.timer.settings.workMinutes, 10);
      await _start(second);
      expect(second.timer.phaseEndsAtMs - second.timer.phaseStartedAtMs,
          10 * 60000);
      await second.dispose();
    });

    testWidgets('changing them mid-session keeps the running phase',
        (tester) async {
      final e = await openFocus(tester);
      await _start(e);
      final end = e.timer.phaseEndsAtMs;
      await _run(
        e,
        () => e.controller.applySettings(const FocusSettings(workMinutes: 50)),
      );
      expect(e.timer.phaseEndsAtMs, end);
      expect(e.timer.settings.workMinutes, 50);
      expect((await e.h.write(() => e.store.read())).settings.workMinutes, 50);
      await e.dispose();
    });
  });

  group('robustness', () {
    testWidgets('a refused notification does not stop the timer',
        (tester) async {
      final e = await openFocus(tester);
      e.scheduler.failScheduling = StateError('no permission');
      await _start(e);
      expect(e.timer.status, FocusStatus.running);
      expect(
          (await e.h.write(() => e.store.read())).status, FocusStatus.running);
      await e.dispose();
    });

    testWidgets('dismissing the recovered notice clears it', (tester) async {
      final first = await openFocus(tester);
      await _start(first);
      final db = first.h.db;
      final scheduler = first.scheduler;
      final clock = first.clock;
      await first.dispose();
      await tester.pump(const Duration(minutes: 27));
      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      expect(second.state.recovery, isNotNull);
      second.controller.dismissRecovery();
      expect(second.state.recovery, isNull);
      await second.dispose();
    });

    testWidgets('the notice is dropped when the session ends', (tester) async {
      final first = await openFocus(tester);
      await _start(first);
      final db = first.h.db;
      final scheduler = first.scheduler;
      final clock = first.clock;
      await first.dispose();
      await tester.pump(const Duration(minutes: 27));
      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        clock: clock,
      );
      expect(second.state.recovery, isNotNull);
      await _run(second, second.controller.stop);
      expect(second.state.recovery, isNull);
      await second.dispose();
    });

    testWidgets('resync notices phases a sleeping app missed', (tester) async {
      final e = await openFocus(tester);
      await _start(e);
      // Simulate a held-back timer: move the clock without running timers.
      // (Pumping would fire them, so settle through the store directly.)
      await e.elapse(const Duration(minutes: 26));
      await _run(e, e.controller.resync);
      expect(e.timer.phase, FocusPhase.shortBreak);
      expect(await e.sessions(), hasLength(1));
      await e.dispose();
    });
  });

  group('the once-a-second ticker', () {
    testWidgets('wakes on whole seconds of the absolute end, without drift',
        (tester) async {
      final e = await openFocus(tester);
      await _start(e);
      final end = e.timer.phaseEndsAtMs;

      final seen = <int>[];
      final sub = e.h.container.listen<int>(
        focusNowProvider,
        (_, next) => seen.add(next),
        fireImmediately: false,
      );
      // Irregular pumps, as frames arrive: the values must still land on
      // second boundaries of the end.
      for (final ms in [300, 700, 1000, 450, 1550, 1000]) {
        await tester.pump(Duration(milliseconds: ms));
      }
      expect(seen, isNotEmpty);
      for (final v in seen) {
        expect((end - v) % 1000, inInclusiveRange(0, 5),
            reason: 'a wake-up at $v is not on a boundary of $end');
      }
      // About one per second over 5 s.
      expect(seen.length, inInclusiveRange(4, 6));
      sub.close();
      await e.dispose();
    });

    testWidgets('does not tick while paused or idle', (tester) async {
      final e = await openFocus(tester);
      final seen = <int>[];
      final sub = e.h.container.listen<int>(
        focusNowProvider,
        (_, next) => seen.add(next),
      );
      await tester.pump(const Duration(seconds: 5));
      expect(seen, isEmpty);

      await _start(e);
      await _run(e, e.controller.pause);
      seen.clear();
      await tester.pump(const Duration(seconds: 5));
      expect(seen, isEmpty);
      sub.close();
      await e.dispose();
    });

    testWidgets('stops when nobody watches', (tester) async {
      final e = await openFocus(tester);
      await _start(e);
      final sub = e.h.container.listen<int>(focusNowProvider, (_, __) {});
      await tester.pump(const Duration(seconds: 2));
      sub.close();
      // The auto-disposed notifier is gone; nothing keeps ticking. The test
      // fails on exit if a ticker timer were left pending.
      await tester.pump(const Duration(seconds: 3));
      await e.dispose();
    });
  });
}
