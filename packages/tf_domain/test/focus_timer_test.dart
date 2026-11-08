import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const int sec = 1000;
const int min = 60 * sec;
const int hour = 60 * min;

/// 2026-03-01 10:00 UTC.
final int t0 = DateTime.utc(2026, 3, 1, 10).millisecondsSinceEpoch;

/// Local date for a device at UTC+5 (Pakistan), the owner's zone.
LocalDate utcPlus5(int ms) =>
    LocalDate.fromEpochDay((ms + 5 * hour) ~/ (24 * hour));

FocusTimer fresh([FocusSettings s = FocusSettings.classic]) =>
    FocusTimer.idle(settings: s, dateOf: utcPlus5);

void main() {
  group('settings', () {
    test('presets from the old app', () {
      expect(FocusSettings.classic.workMinutes, 25);
      expect(FocusSettings.classic.shortBreakMinutes, 5);
      expect(FocusSettings.classic.longBreakMinutes, 15);
      expect(FocusSettings.classic.longBreakEvery, 4);
      expect(FocusSettings.short.workMinutes, 15);
      expect(FocusSettings.deep.longBreakMinutes, 20);
      expect(FocusSettings.ninety.workMinutes, 90);
      expect(FocusSettings.classic.durationMsFor(FocusPhase.work), 25 * min);
    });

    test('fromJson clamps garbage to usable values', () {
      final s = FocusSettings.fromJson({
        'work_minutes': 0,
        'short_break_minutes': 'x',
        'long_break_minutes': 99999,
        'long_break_every': -2,
        'auto_advance': 'yes',
      });
      expect(s, FocusSettings.classic);
      expect(FocusSettings.fromJson(null), FocusSettings.classic);
      expect(FocusSettings.fromJson(7), FocusSettings.classic);
    });

    test('json round trip', () {
      const s = FocusSettings(
        workMinutes: 50,
        shortBreakMinutes: 7,
        longBreakMinutes: 21,
        longBreakEvery: 3,
        autoAdvance: false,
      );
      expect(FocusSettings.fromJson(s.toJson()), s);
    });
  });

  group('start, pause, resume, stop', () {
    test('idle timer reports nothing', () {
      final t = fresh();
      expect(t.isIdle, isTrue);
      expect(t.remainingMs(t0), 0);
      expect(t.progress(t0), 0);
      expect(t.tick(t0 + hour).events, isEmpty);
    });

    test('start begins a work phase and announces its end', () {
      final step = fresh().start(t0, taskId: 'task-1', taskTitle: 'Write');
      final t = step.timer;
      expect(t.status, FocusStatus.running);
      expect(t.phase, FocusPhase.work);
      expect(t.taskId, 'task-1');
      expect(t.phaseEndsAtMs, t0 + 25 * min);
      expect(t.remainingMs(t0), 25 * min);
      expect(t.remainingMs(t0 + 10 * min), 15 * min);
      expect(t.elapsedMs(t0 + 10 * min), 10 * min);
      expect(t.progress(t0 + 10 * min), closeTo(0.4, 1e-9));
      final started = step.events.single as FocusPhaseStarted;
      expect(started.phase, FocusPhase.work);
      expect(started.endsAtMs, t0 + 25 * min);
    });

    test('a task is optional', () {
      final t = fresh().start(t0).timer;
      expect(t.taskId, isNull);
      expect(t.taskTitle, isNull);
    });

    test('remaining time comes from the end instant, not from ticks', () {
      var t = fresh().start(t0).timer;
      // No ticks at all for 20 minutes.
      expect(t.remainingMs(t0 + 20 * min), 5 * min);
      t = t.tick(t0 + 20 * min).timer;
      expect(t.remainingMs(t0 + 20 * min), 5 * min);
      // Many redundant ticks change nothing.
      for (var i = 0; i < 50; i++) {
        t = t.tick(t0 + 20 * min).timer;
      }
      expect(t.remainingMs(t0 + 20 * min), 5 * min);
    });

    test('pause freezes the remaining time; resume moves the end', () {
      var t = fresh().start(t0).timer;
      t = t.pause(t0 + 10 * min).timer;
      expect(t.status, FocusStatus.paused);
      expect(t.remainingMs(t0 + 10 * min), 15 * min);
      expect(t.remainingMs(t0 + 5 * hour), 15 * min);
      // Ticking while paused changes nothing and ends nothing.
      final ticked = t.tick(t0 + 5 * hour);
      expect(ticked.events, isEmpty);
      expect(ticked.timer, t);

      final resumed = t.resume(t0 + 3 * hour).timer;
      expect(resumed.status, FocusStatus.running);
      expect(resumed.phaseEndsAtMs, t0 + 3 * hour + 15 * min);
      expect(resumed.remainingMs(t0 + 3 * hour + 5 * min), 10 * min);
    });

    test('pause and resume are no-ops in the wrong state', () {
      final idle = fresh();
      expect(idle.pause(t0).timer, idle);
      expect(idle.resume(t0).timer, idle);
      final running = fresh().start(t0).timer;
      expect(running.resume(t0 + min).timer.status, FocusStatus.running);
      final paused = running.pause(t0 + min).timer;
      expect(paused.pause(t0 + 2 * min).timer, paused);
    });

    test('elapsed time excludes the time spent paused', () {
      var t = fresh().start(t0).timer;
      t = t.pause(t0 + 5 * min).timer;
      t = t.resume(t0 + 60 * min).timer;
      expect(t.elapsedMs(t0 + 65 * min), 10 * min);
    });

    test('stop records the partial phase as not completed', () {
      final step = fresh()
          .start(t0, taskId: 'a', taskTitle: 'A')
          .timer
          .stop(t0 + 7 * min + 30 * sec);
      expect(step.timer.isIdle, isTrue);
      final r = step.records.single;
      expect(r.completed, isFalse);
      expect(r.kind, FocusPhase.work);
      expect(r.plannedSeconds, 25 * 60);
      expect(r.actualSeconds, 7 * 60 + 30);
      expect(r.taskId, 'a');
      expect(r.taskTitle, 'A');
      expect(r.startedAtMs, t0);
      expect(r.endedAtMs, t0 + 7 * min + 30 * sec);
      expect(
        (step.events.single as FocusPhaseEnded).reason,
        FocusEndReason.stopped,
      );
    });

    test('stopping within the first second records nothing', () {
      final step = fresh().start(t0).timer.stop(t0 + 400);
      expect(step.records, isEmpty);
      expect(step.timer.isIdle, isTrue);
    });

    test('stop while paused uses the paused elapsed time', () {
      var t = fresh().start(t0).timer;
      t = t.pause(t0 + 10 * min).timer;
      final step = t.stop(t0 + 5 * hour);
      expect(step.records.single.actualSeconds, 600);
    });

    test('stop on an idle timer does nothing', () {
      final step = fresh().stop(t0);
      expect(step.events, isEmpty);
    });

    test('starting while active throws unless replace is set', () {
      final t = fresh().start(t0, taskId: 'a').timer;
      expect(
        () => t.start(t0 + min, taskId: 'b'),
        throwsA(isA<FocusAlreadyActive>()),
      );
      final step = t.start(t0 + 5 * min, taskId: 'b', replace: true);
      expect(step.timer.taskId, 'b');
      expect(step.timer.phaseStartedAtMs, t0 + 5 * min);
      final ended = step.events.whereType<FocusPhaseEnded>().single;
      expect(ended.record.taskId, 'a');
      expect(ended.record.actualSeconds, 300);
      expect(ended.reason, FocusEndReason.stopped);
      expect(step.events.last, isA<FocusPhaseStarted>());
    });

    test('a stopped timer starts a fresh set', () {
      var t = fresh().start(t0).timer;
      t = t.tick(t0 + 25 * min).timer; // work done, short break running
      expect(t.cycleIndex, 1);
      t = t.stop(t0 + 26 * min).timer;
      t = t.start(t0 + 30 * min).timer;
      expect(t.cycleIndex, 0);
    });
  });

  group('phase completion and the cycle', () {
    test('work completes into a short break and records the session', () {
      final step = fresh().start(t0, taskId: 'a').timer.tick(t0 + 25 * min);
      expect(step.records.length, 1);
      final r = step.records.single;
      expect(r.completed, isTrue);
      expect(r.actualSeconds, 25 * 60);
      expect(r.endedAtMs, t0 + 25 * min);
      expect(step.timer.phase, FocusPhase.shortBreak);
      expect(step.timer.status, FocusStatus.running);
      expect(step.timer.phaseStartedAtMs, t0 + 25 * min);
      expect(step.timer.phaseEndsAtMs, t0 + 30 * min);
      expect(
        step.events.whereType<FocusPhaseStarted>().single.phase,
        FocusPhase.shortBreak,
      );
    });

    test('the phase ends exactly at its end instant, not before', () {
      final t = fresh().start(t0).timer;
      expect(t.tick(t0 + 25 * min - 1).events, isEmpty);
      expect(t.tick(t0 + 25 * min).records.length, 1);
    });

    test('a break completes back into work', () {
      var t = fresh().start(t0).timer;
      t = t.tick(t0 + 30 * min).timer;
      expect(t.phase, FocusPhase.work);
      expect(t.cycleIndex, 1);
    });

    test('every fourth work session earns a long break', () {
      var t = fresh().start(t0).timer;
      final phases = <FocusPhase>[];
      var now = t0;
      for (var i = 0; i < 8; i++) {
        now = t.phaseEndsAtMs;
        t = t.tick(now).timer;
        phases.add(t.phase);
      }
      expect(phases, [
        FocusPhase.shortBreak,
        FocusPhase.work,
        FocusPhase.shortBreak,
        FocusPhase.work,
        FocusPhase.shortBreak,
        FocusPhase.work,
        FocusPhase.longBreak, // after the 4th work session
        FocusPhase.work,
      ]);
      expect(
        t.cycleIndex,
        0,
        reason: 'finishing the long break resets the set',
      );
    });

    test('longBreakEvery is honoured', () {
      var t = fresh(const FocusSettings(longBreakEvery: 2)).start(t0).timer;
      t = t.tick(t.phaseEndsAtMs).timer; // work 1 -> short
      t = t.tick(t.phaseEndsAtMs).timer; // short -> work
      t = t.tick(t.phaseEndsAtMs).timer; // work 2 -> long
      expect(t.phase, FocusPhase.longBreak);
      expect(t.phaseEndsAtMs - t.phaseStartedAtMs, 15 * min);
    });

    test('skip from work goes to a break without counting the session', () {
      final t = fresh().start(t0, taskId: 'a').timer;
      final step = t.skip(t0 + 10 * min);
      expect(step.timer.phase, FocusPhase.shortBreak);
      expect(step.timer.cycleIndex, 0);
      final ended = step.events.whereType<FocusPhaseEnded>().single;
      expect(ended.reason, FocusEndReason.skipped);
      expect(ended.record.completed, isFalse);
      expect(ended.record.actualSeconds, 600);
      expect(step.timer.phaseStartedAtMs, t0 + 10 * min);
    });

    test('skip from a break returns to work', () {
      final t = fresh().start(t0).timer.tick(t0 + 25 * min).timer;
      final step = t.skip(t0 + 27 * min);
      expect(step.timer.phase, FocusPhase.work);
      expect(step.timer.cycleIndex, 1);
    });

    test('skip while paused starts the next phase running', () {
      final t = fresh().start(t0).timer.pause(t0 + 5 * min).timer;
      final step = t.skip(t0 + 9 * min);
      expect(step.timer.status, FocusStatus.running);
      expect(step.timer.phase, FocusPhase.shortBreak);
    });

    test('skipping the long break starts a new set', () {
      var t = fresh(const FocusSettings(longBreakEvery: 1)).start(t0).timer;
      t = t.tick(t.phaseEndsAtMs).timer;
      expect(t.phase, FocusPhase.longBreak);
      t = t.skip(t.phaseStartedAtMs + min).timer;
      expect(t.phase, FocusPhase.work);
      expect(t.cycleIndex, 0);
    });

    test('skip on idle does nothing', () {
      expect(fresh().skip(t0).events, isEmpty);
    });

    test('changing settings affects the next phase, not the one running', () {
      var t = fresh().start(t0).timer;
      t = t.withSettings(
        const FocusSettings(workMinutes: 50, shortBreakMinutes: 9),
      );
      expect(t.remainingMs(t0), 25 * min);
      t = t.tick(t0 + 25 * min).timer;
      expect(t.phaseEndsAtMs - t.phaseStartedAtMs, 9 * min);
    });
  });

  group('over-run (auto-advance off)', () {
    const manual = FocusSettings(autoAdvance: false);

    test('a finished phase waits at zero', () {
      final step = fresh(manual)
          .start(t0, taskId: 'a')
          .timer
          .tick(t0 + 28 * min);
      expect(step.timer.status, FocusStatus.overrun);
      expect(step.timer.phase, FocusPhase.work);
      expect(step.timer.remainingMs(t0 + 28 * min), 0);
      expect(step.timer.overrunMs(t0 + 28 * min), 3 * min);
      expect(step.records.single.completed, isTrue);
      expect(step.records.single.endedAtMs, t0 + 25 * min);
      final over = step.events.whereType<FocusOverrunStarted>().single;
      expect(over.sinceMs, t0 + 25 * min);
      expect(step.timer.nextPhase, FocusPhase.shortBreak);
    });

    test('further ticks do not repeat the record', () {
      final t = fresh(manual).start(t0).timer.tick(t0 + 26 * min).timer;
      final again = t.tick(t0 + 99 * min);
      expect(again.events, isEmpty);
      expect(again.timer, t);
      expect(again.timer.overrunMs(t0 + 99 * min), 74 * min);
    });

    test('advance starts the next phase from now', () {
      final t = fresh(manual).start(t0).timer.tick(t0 + 26 * min).timer;
      final step = t.advance(t0 + 40 * min);
      expect(step.timer.status, FocusStatus.running);
      expect(step.timer.phase, FocusPhase.shortBreak);
      expect(step.timer.phaseStartedAtMs, t0 + 40 * min);
      expect(step.timer.phaseEndsAtMs, t0 + 45 * min);
    });

    test('skip from overrun is advance', () {
      final t = fresh(manual).start(t0).timer.tick(t0 + 26 * min).timer;
      expect(t.skip(t0 + 30 * min).timer, t.advance(t0 + 30 * min).timer);
    });

    test('stop from overrun records nothing new', () {
      final t = fresh(manual).start(t0).timer.tick(t0 + 26 * min).timer;
      final step = t.stop(t0 + 27 * min);
      expect(step.records, isEmpty);
      expect(step.timer.isIdle, isTrue);
    });

    test('pause and resume are ignored in overrun', () {
      final t = fresh(manual).start(t0).timer.tick(t0 + 26 * min).timer;
      expect(t.pause(t0 + 27 * min).timer, t);
      expect(t.resume(t0 + 27 * min).timer, t);
    });

    test('the long break still arrives on schedule', () {
      var t = fresh(const FocusSettings(autoAdvance: false, longBreakEvery: 2))
          .start(t0)
          .timer;
      var now = t0;
      for (var i = 0; i < 3; i++) {
        now = t.phaseEndsAtMs + min;
        t = t.tick(now).timer;
        t = t.advance(now).timer;
      }
      // work, short, work (the 2nd) ended and was advanced into the long one.
      expect(t.phase, FocusPhase.longBreak);
    });
  });

  group('midnight', () {
    // 18:30 UTC is 23:30 at UTC+5; 25 minutes later it is 23:55; 40 later is
    // 00:10 on the next local day.
    final lateEvening = DateTime.utc(2026, 3, 1, 18, 30).millisecondsSinceEpoch;

    test('a session counts for the date it started', () {
      final t = fresh(const FocusSettings(workMinutes: 90))
          .start(lateEvening)
          .timer;
      final done = t.tick(lateEvening + 90 * min);
      final r = done.records.single;
      expect(r.localDate, LocalDate(2026, 3, 1));
      expect(utcPlus5(r.endedAtMs), LocalDate(2026, 3, 2));
    });

    test('the next session after midnight counts for the new day', () {
      final t = fresh().start(lateEvening + 40 * min).timer;
      expect(
        t.tick(lateEvening + 65 * min).records.single.localDate,
        LocalDate(2026, 3, 2),
      );
    });

    test('a partial session stopped after midnight keeps its start date', () {
      final t = fresh(const FocusSettings(workMinutes: 90))
          .start(lateEvening)
          .timer;
      final r = t.stop(lateEvening + 60 * min).records.single;
      expect(r.localDate, LocalDate(2026, 3, 1));
    });

    test('focusMinutesByDate groups work by start date', () {
      var t = fresh(const FocusSettings(workMinutes: 90))
          .start(lateEvening)
          .timer;
      final all = <FocusRecord>[];
      final a = t.tick(lateEvening + 95 * min);
      all.addAll(a.records);
      t = a.timer;
      final b = t.tick(lateEvening + 200 * min);
      all.addAll(b.records);
      final byDate = focusMinutesByDate(all);
      expect(byDate[LocalDate(2026, 3, 1)], 90);
      expect(byDate[LocalDate(2026, 3, 2)], 90);
      // Breaks do not count.
      expect(all.any((r) => r.kind != FocusPhase.work), isTrue);
    });

    test('focusMinutesByDate counts partial work and ignores breaks', () {
      final t = fresh().start(t0).timer;
      final partial = t.stop(t0 + 12 * min + 40 * sec).records;
      expect(focusMinutesByDate(partial), {utcPlus5(t0): 12});
      expect(focusMinutesByDate(const []), isEmpty);
    });
  });

  group('restore', () {
    test('an idle timer restores idle and not recovered', () {
      final r = FocusTimer.restore(fresh(), t0);
      expect(r.recovered, isFalse);
      expect(r.timer.isIdle, isTrue);
      expect(r.events, isEmpty);
    });

    test('mid-phase: still running with the right remaining time', () {
      final saved = fresh().start(t0, taskId: 'a').timer;
      final r = FocusTimer.restore(saved, t0 + 10 * min);
      expect(r.recovered, isTrue);
      expect(r.phasesCompleted, 0);
      expect(r.events, isEmpty);
      expect(r.awayMs, 10 * min);
      expect(r.timer.status, FocusStatus.running);
      expect(r.timer.remainingMs(t0 + 10 * min), 15 * min);
    });

    test('exactly at the end of the phase it completes', () {
      final saved = fresh().start(t0, taskId: 'a').timer;
      final r = FocusTimer.restore(saved, t0 + 25 * min);
      expect(r.phasesCompleted, 1);
      expect(r.records.single.completed, isTrue);
      expect(r.timer.phase, FocusPhase.shortBreak);
      expect(r.timer.remainingMs(t0 + 25 * min), 5 * min);
    });

    test('one millisecond before the end it has not completed', () {
      final saved = fresh().start(t0).timer;
      final r = FocusTimer.restore(saved, t0 + 25 * min - 1);
      expect(r.phasesCompleted, 0);
      expect(r.timer.remainingMs(t0 + 25 * min - 1), 1);
    });

    test('many phases later: every phase is reported in order', () {
      final saved = fresh().start(t0, taskId: 'a').timer;
      // work 25, short 5, work 25, short 5, work 25, short 5 = 90 min, then
      // 7 minutes into the 4th work session.
      final now = t0 + 97 * min;
      final r = FocusTimer.restore(saved, now);
      expect(r.recovered, isTrue);
      expect(r.phasesCompleted, 6);
      expect(r.records.map((x) => x.kind).toList(), [
        FocusPhase.work,
        FocusPhase.shortBreak,
        FocusPhase.work,
        FocusPhase.shortBreak,
        FocusPhase.work,
        FocusPhase.shortBreak,
      ]);
      expect(r.records.every((x) => x.completed), isTrue);
      expect(r.timer.phase, FocusPhase.work);
      expect(r.timer.cycleIndex, 3);
      expect(r.timer.remainingMs(now), 18 * min);
      // Each recorded phase starts where the previous ended.
      for (var i = 1; i < r.records.length; i++) {
        expect(r.records[i].startedAtMs, r.records[i - 1].endedAtMs);
      }
    });

    test('hours later reaches the long break at the right place', () {
      final saved = fresh().start(t0).timer;
      // 4 work + 3 short breaks = 100 + 15 = 115 min, then long break 15.
      final r = FocusTimer.restore(saved, t0 + 120 * min);
      expect(r.timer.phase, FocusPhase.longBreak);
      expect(r.timer.remainingMs(t0 + 120 * min), 10 * min);
      expect(r.phasesCompleted, 7);
    });

    test('with auto-advance off it lands in overrun after one phase', () {
      final saved = fresh(const FocusSettings(autoAdvance: false))
          .start(t0)
          .timer;
      final r = FocusTimer.restore(saved, t0 + 8 * hour);
      expect(r.phasesCompleted, 1);
      expect(r.timer.status, FocusStatus.overrun);
      expect(r.timer.overrunMs(t0 + 8 * hour), 8 * hour - 25 * min);
    });

    test('a paused timer stays paused however long the app was away', () {
      final saved = fresh().start(t0).timer.pause(t0 + 10 * min).timer;
      final r = FocusTimer.restore(saved, t0 + 3 * 24 * hour);
      expect(r.recovered, isTrue);
      expect(r.phasesCompleted, 0);
      expect(r.timer.status, FocusStatus.paused);
      expect(r.timer.remainingMs(t0 + 3 * 24 * hour), 15 * min);
    });

    test('restoring twice yields the same record ids (idempotent)', () {
      final saved = fresh().start(t0, taskId: 'a').timer;
      final a = FocusTimer.restore(saved, t0 + 97 * min);
      final b = FocusTimer.restore(saved, t0 + 97 * min);
      final c = FocusTimer.restore(saved, t0 + 98 * min);
      expect(a.records.map((r) => r.id), b.records.map((r) => r.id));
      expect(
        c.records.map((r) => r.id).toList(),
        a.records.map((r) => r.id).toList(),
        reason: 'a later restore of the same saved state repeats the ids',
      );
      expect(a.records.map((r) => r.id).toSet().length, a.records.length);
    });

    test('restoring the restored state does not report phases again', () {
      final saved = fresh().start(t0).timer;
      final first = FocusTimer.restore(saved, t0 + 97 * min);
      expect(first.phasesCompleted, 6);
      final second = FocusTimer.restore(first.timer, t0 + 97 * min);
      expect(second.records, isEmpty);
      expect(second.timer, first.timer);
    });

    test('survives a JSON round trip through persistence', () {
      final saved = fresh().start(t0, taskId: 'a', taskTitle: 'A').timer;
      final json = saved.toJson();
      final loaded = FocusTimer.fromJson(json, dateOf: utcPlus5);
      expect(loaded, saved);
      final direct = FocusTimer.restore(saved, t0 + 97 * min);
      final viaJson = FocusTimer.restore(loaded, t0 + 97 * min);
      expect(viaJson.timer, direct.timer);
      expect(viaJson.records, direct.records);
    });

    test('settle limit reports hasMore and continues on the next tick', () {
      final saved = fresh(
        const FocusSettings(
          workMinutes: 1,
          shortBreakMinutes: 1,
          longBreakMinutes: 1,
        ),
      ).start(t0).timer;
      final now = t0 + 5000 * min;
      final r = FocusTimer.restore(saved, now);
      expect(r.hasMore, isTrue);
      expect(r.records.length, FocusTimer.maxPhasesPerSettle);
      final second = r.timer.tick(now);
      expect(second.records.length, FocusTimer.maxPhasesPerSettle);
      expect(second.hasMore, isTrue);
      final last = second.timer.tick(now);
      expect(last.records.length, 5000 - 2 * FocusTimer.maxPhasesPerSettle);
      expect(last.hasMore, isFalse);
      expect(last.timer.remainingMs(now), greaterThan(0));
    });
  });

  group('clock moves backwards', () {
    test('a running phase is not extended', () {
      var t = fresh().start(t0).timer;
      t = t.tick(t0 + 10 * min).timer;
      expect(t.remainingMs(t0 + 10 * min), 15 * min);
      // An hour is lost from the wall clock.
      final back = t0 + 10 * min - hour;
      final step = t.tick(back);
      expect(step.events, isEmpty);
      expect(step.timer.remainingMs(back), 15 * min);
      // And time keeps counting down from there.
      expect(step.timer.remainingMs(back + 5 * min), 10 * min);
      expect(step.timer.tick(back + 15 * min).records.length, 1);
    });

    test('remaining never exceeds the phase length even before a tick', () {
      final t = fresh().start(t0).timer;
      expect(t.remainingMs(t0 - 2 * hour), 25 * min);
    });

    test('restore with a clock earlier than the saved one rebases', () {
      final saved = fresh().start(t0).timer.tick(t0 + 20 * min).timer;
      final now = t0 + 20 * min - 2 * hour;
      final r = FocusTimer.restore(saved, now);
      expect(r.awayMs, 0);
      expect(r.timer.remainingMs(now), 5 * min);
      expect(r.events, isEmpty);
    });

    test('a pause is unaffected by a clock regression', () {
      final t = fresh().start(t0).timer.pause(t0 + 10 * min).timer;
      final step = t.tick(t0 - 5 * hour);
      expect(step.timer.remainingMs(t0 - 5 * hour), 15 * min);
    });
  });

  group('persistence is defensive', () {
    test('non-maps and empty maps give idle', () {
      expect(FocusTimer.fromJson(null).isIdle, isTrue);
      expect(FocusTimer.fromJson('x').isIdle, isTrue);
      expect(FocusTimer.fromJson(<String, Object?>{}).isIdle, isTrue);
    });

    test('a running row with a missing field gives idle', () {
      final json = fresh().start(t0).timer.toJson()..remove('phase_ends_at');
      expect(FocusTimer.fromJson(json).isIdle, isTrue);
    });

    test('unknown status or phase gives idle', () {
      final good = fresh().start(t0).timer.toJson();
      expect(FocusTimer.fromJson({...good, 'status': 'zzz'}).isIdle, isTrue);
      expect(FocusTimer.fromJson({...good, 'phase': 'zzz'}).isIdle, isTrue);
    });

    test('nonsense numbers give idle', () {
      final good = fresh().start(t0).timer.toJson();
      expect(
        FocusTimer.fromJson({...good, 'phase_planned_ms': 0}).isIdle,
        isTrue,
      );
      expect(FocusTimer.fromJson({...good, 'cycle_index': -1}).isIdle, isTrue);
      expect(
        FocusTimer.fromJson({...good, 'phase_ends_at': 'soon'}).isIdle,
        isTrue,
      );
      final paused = fresh().start(t0).timer.pause(t0 + min).timer.toJson();
      expect(
        FocusTimer.fromJson({...paused, 'paused_remaining_ms': 99 * hour})
            .isIdle,
        isTrue,
      );
    });

    test('an idle row keeps its saved settings', () {
      const s = FocusSettings(workMinutes: 40);
      final t = FocusTimer.fromJson(
        const FocusTimer.idle(settings: s).toJson(),
      );
      expect(t.isIdle, isTrue);
      expect(t.settings.workMinutes, 40);
    });

    test('record ids are deterministic', () {
      expect(FocusRecord.idFor(5, 'abc', FocusPhase.work), '5|abc|work');
      expect(FocusRecord.idFor(5, null, FocusPhase.longBreak), '5||long_break');
    });

    test('phase and status db values round trip', () {
      for (final p in FocusPhase.values) {
        expect(FocusPhase.tryFromDb(p.dbValue), p);
      }
      for (final s in FocusStatus.values) {
        expect(FocusStatus.tryFromDb(s.dbValue), s);
      }
      expect(FocusPhase.tryFromDb('x'), isNull);
      expect(FocusStatus.tryFromDb(null), isNull);
    });
  });
}
