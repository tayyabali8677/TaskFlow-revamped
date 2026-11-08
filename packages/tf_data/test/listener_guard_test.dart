/// The write listeners (awards, automations, activity log) can fail without
/// costing the person their write: a throwing listener is rolled back on its
/// own, recorded, and the write stands. Also the awarder wired to the habit,
/// focus and goal paths, and the measured badge facts.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

/// Throws from every callback, after writing a row (to prove the half-done
/// work of a failing listener is undone with it).
final class _Throwing implements TaskWriteListener {
  _Throwing(this.db, [this.error]);

  final TaskFlowDatabase db;
  final Object? error;
  int calls = 0;

  Future<void> _boom() async {
    calls++;
    throw error ?? StateError('listener failed');
  }

  @override
  Future<void> onTaskCreated(TaskRow task) => _boom();
  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) => _boom();
  @override
  Future<void> onTaskDeleted(TaskRow task) => _boom();
  @override
  Future<void> onTaskRestored(TaskRow task) => _boom();
}

final class _Counting implements TaskWriteListener {
  int created = 0;
  int changed = 0;

  @override
  Future<void> onTaskCreated(TaskRow task) async => created++;
  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) async => changed++;
  @override
  Future<void> onTaskDeleted(TaskRow task) async {}
  @override
  Future<void> onTaskRestored(TaskRow task) async {}
}

/// Writes an activity row and then throws.
final class _WritesThenThrows implements TaskWriteListener {
  _WritesThenThrows(this.activity);
  final ActivityRepository activity;

  @override
  Future<void> onTaskCreated(TaskRow task) async {
    await activity.record(
      action: ActivityAction.created,
      entityType: 'task',
      entityId: task.id,
      entityName: task.title,
    );
    throw StateError('after the write');
  }

  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) async {}
  @override
  Future<void> onTaskDeleted(TaskRow task) async {}
  @override
  Future<void> onTaskRestored(TaskRow task) async {}
}

final class _ThrowingProgress implements ProgressListener {
  @override
  Future<void> onHabitCompleted(String habitId, LocalDate date) =>
      throw StateError('habit');
  @override
  Future<void> onHabitUncompleted(String habitId, LocalDate date) =>
      throw StateError('habit');
  @override
  Future<void> onFocusLogged(String sessionId, int workMinutes) =>
      throw StateError('focus');
  @override
  Future<void> onFocusRemoved(String sessionId) => throw StateError('focus');
  @override
  Future<void> onKeyResultProgressed(String keyResultId, String stepId) =>
      throw StateError('goal');
}

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late ListenerFailureLog log;
  late ListenerGuard guard;
  late DateTime now;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    now = DateTime(2026, 11, 3, 10);
    fixture.clock.millis = now.millisecondsSinceEpoch;
    tombstones = TombstoneService(db, fixture.sync);
    log = ListenerFailureLog();
    guard = ListenerGuard(db, log: log);
  });

  tearDown(() => db.close());

  Future<int> count(String sql) async =>
      (await db.customSelect(sql).getSingle()).read<int>('n');

  group('a throwing task listener', () {
    test('create still stores the task and the failure is recorded', () async {
      final tasks = TaskRepository(db, fixture.sync, tombstones,
          listener: _Throwing(db), guard: guard);
      final t = await tasks.create(title: 'Write');
      expect((await tasks.find(t.id))?.title, 'Write');
      expect(log.failures, hasLength(1));
      expect(log.failures.single.source, contains('onTaskCreated'));
      expect(log.failures.single.error, isA<StateError>());
    });

    test('works without a guard handed in (the repository makes one)',
        () async {
      final tasks =
          TaskRepository(db, fixture.sync, tombstones, listener: _Throwing(db));
      final t = await tasks.create(title: 'Write');
      expect(await tasks.find(t.id), isNotNull);
    });

    test('update, complete, delete and restore all stand', () async {
      final plain = TaskRepository(db, fixture.sync, tombstones);
      final t = await plain.create(title: 'Write');
      final tasks = TaskRepository(db, fixture.sync, tombstones,
          listener: _Throwing(db), guard: guard);
      await tasks.update(t.id, title: const Value('Write more'));
      await tasks.setStatus(t.id, TaskStatus.completed);
      expect((await tasks.find(t.id))!.status, TaskStatus.completed);
      final result = await tasks.bulkDelete({t.id});
      expect(await tasks.find(t.id), isNull);
      await tasks.restoreDeleted(result.deleteHlcs);
      expect(await tasks.find(t.id), isNotNull);
      final again = await tasks.bulkDelete({t.id});
      final restored = await tasks.restoreDeletedEach(again.deleteHlcs);
      // A StateError from a listener must not read as "restore refused".
      expect(restored.updated, [t.id]);
      expect(restored.skipped, isEmpty);
      expect(log.failures.length, greaterThanOrEqualTo(6));
    });

    test('half-done work of the failing listener is undone with it', () async {
      final activity = ActivityRepository(db, fixture.sync);
      final tasks = TaskRepository(db, fixture.sync, tombstones,
          listener: _WritesThenThrows(activity), guard: guard);
      final t = await tasks.create(title: 'Write');
      expect(await tasks.find(t.id), isNotNull);
      expect(await count('SELECT COUNT(*) n FROM activity_log'), 0);
      expect(log.failures, hasLength(1));
    });

    test('an Error (not only an Exception) is recorded too', () async {
      final tasks = TaskRepository(db, fixture.sync, tombstones,
          listener: _Throwing(db, ArgumentError('bad')), guard: guard);
      await tasks.create(title: 'Write');
      expect(log.failures.single.error, isA<ArgumentError>());
    });

    test('a failure inside an outer transaction leaves that transaction usable',
        () async {
      final tasks = TaskRepository(db, fixture.sync, tombstones,
          listener: _Throwing(db), guard: guard);
      final ids = await db.transaction(() async {
        final a = await tasks.create(title: 'A');
        final b = await tasks.create(title: 'B');
        return [a.id, b.id];
      });
      expect(await count('SELECT COUNT(*) n FROM tasks'), 2);
      expect(ids, hasLength(2));
    });

    test('the log is bounded and streams each failure', () async {
      final seen = <ListenerFailure>[];
      final sub = log.stream.listen(seen.add);
      final small = ListenerFailureLog(capacity: 3);
      final g = ListenerGuard(db, log: small);
      for (var i = 0; i < 5; i++) {
        await g.run('probe $i', () async => throw StateError('$i'));
      }
      expect(small.failures, hasLength(3));
      expect(small.failures.first.source, 'probe 2');
      expect(small.total, 5);
      await g.run('ok', () async {});
      expect(small.total, 5);
      final tasks = TaskRepository(db, fixture.sync, tombstones,
          listener: _Throwing(db), guard: guard);
      await tasks.create(title: 'x');
      await Future<void>.delayed(Duration.zero);
      expect(seen, hasLength(1));
      await sub.cancel();
    });
  });

  group('CompositeTaskListener with a guard', () {
    test('one failing member does not stop the next', () async {
      final counting = _Counting();
      final tasks = TaskRepository(
        db,
        fixture.sync,
        tombstones,
        listener: CompositeTaskListener(
          [_Throwing(db), counting],
          guard: guard,
        ),
      );
      final t = await tasks.create(title: 'x');
      await tasks.setStatus(t.id, TaskStatus.completed);
      expect(counting.created, 1);
      expect(counting.changed, 1);
      expect(log.failures, hasLength(2));
    });

    test('without a guard the members run in order as before', () async {
      final a = _Counting();
      final b = _Counting();
      final tasks = TaskRepository(db, fixture.sync, tombstones,
          listener: CompositeTaskListener([a, b]));
      await tasks.create(title: 'x');
      expect([a.created, b.created], [1, 1]);
    });
  });

  group('the awarder on the habit, focus and goal paths', () {
    late RpgAwardRepository awards;
    late RpgAwarder awarder;
    final d = LocalDate(2026, 11, 3);

    setUp(() {
      awards = RpgAwardRepository(db, fixture.sync);
      awarder = RpgAwarder(db, awards, now: () => now, guard: guard);
    });

    tearDown(() => awarder.dispose());

    test('completing a habit awards 5 XP and 3 discipline once', () async {
      final habits = HabitRepository(db, fixture.sync, tombstones,
          progress: awarder, guard: guard);
      final h =
          await habits.create(name: 'Read', startDate: LocalDate(2026, 1, 1));
      final outcomes = <AwardOutcome>[];
      final sub = awarder.outcomes.listen(outcomes.add);
      await habits.complete(h.id, d);
      await habits.complete(h.id, d); // idempotent: no second award
      var ledger = await awards.ledger();
      expect(ledger.countEffective(AwardKind.habitComplete), 1);
      expect(ledger.statXp(RpgStat.discipline), 3);
      await Future<void>.delayed(Duration.zero);
      expect(outcomes, hasLength(1));
      await habits.uncomplete(h.id, d);
      ledger = await awards.ledger();
      expect(ledger.countEffective(AwardKind.habitComplete), 0);
      await habits.complete(h.id, d);
      expect(
        (await awards.ledger()).countEffective(AwardKind.habitComplete),
        1,
      );
      await sub.cancel();
    });

    test('a throwing habit hook keeps the completion', () async {
      final habits = HabitRepository(db, fixture.sync, tombstones,
          progress: _ThrowingProgress(), guard: guard);
      final h =
          await habits.create(name: 'Read', startDate: LocalDate(2026, 1, 1));
      await habits.complete(h.id, d);
      expect(await count('SELECT COUNT(*) n FROM habit_completions'), 1);
      await habits.uncomplete(h.id, d);
      expect(
        await count(
            'SELECT COUNT(*) n FROM habit_completions WHERE deleted_at IS NULL'),
        0,
      );
      expect(log.failures, hasLength(2));
    });

    FocusRecord focus(String id, {int minutes = 25, int start = 1000}) =>
        FocusRecord(
          taskId: null,
          taskTitle: null,
          id: id,
          kind: FocusPhase.work,
          startedAtMs: start,
          endedAtMs: start + minutes * 60000,
          plannedSeconds: minutes * 60,
          actualSeconds: minutes * 60,
          completed: true,
          localDate: d,
        );

    test('a finished focus phase awards 5 XP and focus stat XP; delete revokes',
        () async {
      final sessions = FocusSessionRepository(db, fixture.sync, tombstones,
          progress: awarder, guard: guard);
      final row = await sessions.append(focus('a'));
      await sessions.append(focus('a')); // same record: no second award
      var ledger = await awards.ledger();
      expect(ledger.totalXp, 5);
      expect(ledger.statXp(RpgStat.focus), 5);
      final counts = await sessions.delete(row.id);
      ledger = await awards.ledger();
      expect(ledger.totalXp, 0);
      await sessions.restore(row.id, expectedHlc: counts.deleteHlc!);
      expect((await awards.ledger()).totalXp, 5);
    });

    test('breaks and unfinished phases award nothing', () async {
      final sessions = FocusSessionRepository(db, fixture.sync, tombstones,
          progress: awarder, guard: guard);
      await sessions.append(FocusRecord(
        taskId: null,
        taskTitle: null,
        id: 'b',
        kind: FocusPhase.shortBreak,
        startedAtMs: 1,
        endedAtMs: 300001,
        plannedSeconds: 300,
        actualSeconds: 300,
        completed: true,
        localDate: d,
      ));
      await sessions.append(FocusRecord(
        taskId: null,
        taskTitle: null,
        id: 'c',
        kind: FocusPhase.work,
        startedAtMs: 5000,
        endedAtMs: 65000,
        plannedSeconds: 1500,
        actualSeconds: 60,
        completed: false,
        localDate: d,
      ));
      expect((await awards.ledger()).totalXp, 0);
    });

    test('the one-hour bonus counts the whole day, not one session', () async {
      final sessions = FocusSessionRepository(db, fixture.sync, tombstones,
          progress: awarder, guard: guard);
      await sessions.append(focus('a', minutes: 30, start: 1000));
      expect((await awards.ledger()).totalXp, 5);
      await sessions.append(focus('b', minutes: 30, start: 5000000));
      // 5 + 5 for two sessions, +20 for crossing the hour.
      expect((await awards.ledger()).totalXp, 30);
    });

    test('a throwing focus hook keeps the session', () async {
      final sessions = FocusSessionRepository(db, fixture.sync, tombstones,
          progress: _ThrowingProgress(), guard: guard);
      final row = await sessions.append(focus('a'));
      await sessions.delete(row.id);
      expect(await count('SELECT COUNT(*) n FROM focus_sessions'), 1);
      expect(log.failures, hasLength(2));
    });

    test('key result progress awards 20 XP once per step, upwards only',
        () async {
      final goals = GoalRepository(db, fixture.sync, tombstones,
          progress: awarder, guard: guard);
      final g = await goals.create(title: 'Ship', quarter: '2026-Q4');
      final kr = await goals.addKeyResult(g.id, title: 'Pages', target: 100);
      await goals.setProgress(kr.id, 10);
      await goals.setProgress(kr.id, 10); // nothing changed
      await goals.setProgress(kr.id, 5); // a step back is not progress
      await goals.setProgress(kr.id, 20);
      final ledger = await awards.ledger();
      expect(ledger.countEffective(AwardKind.goalKrProgress), 2);
    });

    test('a throwing goal hook keeps the progress', () async {
      final goals = GoalRepository(db, fixture.sync, tombstones,
          progress: _ThrowingProgress(), guard: guard);
      final g = await goals.create(title: 'Ship', quarter: '2026-Q4');
      final kr = await goals.addKeyResult(g.id, title: 'Pages', target: 100);
      await goals.setProgress(kr.id, 10);
      expect((await goals.findKeyResult(kr.id))!.currentValue, 10);
      expect(log.failures, hasLength(1));
    });

    test('a program check-in survives a failing award', () async {
      final failing = RpgAwarder(
        db,
        awards,
        now: () => now,
        guard: guard,
        extraFacts: (_) async => throw StateError('facts'),
      );
      final programs =
          RpgProgramRepository(db, fixture.sync, tombstones, awarder: failing);
      final p = await programs.start(startDate: d);
      final result = await programs.checkIn(p.id, today: d);
      expect(result.recorded, isTrue);
      expect(await programs.daysOf(p.id), hasLength(1));
      // The award itself is still written; only the extra facts were lost.
      expect((await awards.ledger()).totalXp, greaterThan(0));
      expect(log.failures, isNotEmpty);
      await failing.dispose();
    });

    test('a task completion still celebrates once, from a local write only',
        () async {
      final tasks = TaskRepository(db, fixture.sync, tombstones,
          listener: CompositeTaskListener([awarder], guard: guard));
      final outcomes = <AwardOutcome>[];
      final sub = awarder.outcomes.listen(outcomes.add);
      final t = await tasks.create(title: 'x');
      await tasks.setStatus(t.id, TaskStatus.completed);
      await Future<void>.delayed(Duration.zero);
      expect(outcomes, hasLength(1));
      await sub.cancel();
    });
  });

  group('BadgeFactsReader', () {
    test('measures what the awarder cannot count cheaply', () async {
      final awards = RpgAwardRepository(db, fixture.sync);
      final reader = BadgeFactsReader(db, awards);
      final tasks = TaskRepository(db, fixture.sync, tombstones);
      // A task completed at 23:15 and one at 06:30 local time.
      final late = await tasks.create(title: 'late');
      final early = await tasks.create(title: 'early');
      final lateAt = DateTime(2026, 11, 3, 23, 15);
      final earlyAt = DateTime(2026, 11, 4, 6, 30);
      fixture.clock.millis = lateAt.millisecondsSinceEpoch;
      await tasks.setStatus(late.id, TaskStatus.completed);
      fixture.clock.millis = earlyAt.millisecondsSinceEpoch;
      await tasks.setStatus(early.id, TaskStatus.completed);
      final facts = await reader.measure(const BadgeFacts());
      expect(facts.nightCompletions, 1);
      expect(facts.earlyCompletions, 1);
      expect(facts.tasksCompleted, 0, reason: 'cheap counts are left alone');
    });

    test('goals achieved, habit challenges completed, longest streak',
        () async {
      final awards = RpgAwardRepository(db, fixture.sync);
      final reader = BadgeFactsReader(db, awards);
      final goals = GoalRepository(db, fixture.sync, tombstones);
      final g = await goals.create(title: 'Ship', quarter: '2026-Q4');
      await goals.markAchieved(g.id);
      final awarder = RpgAwarder(db, awards, now: () => now);
      for (final day in [1, 2, 3, 9]) {
        now = DateTime(2026, 11, day, 10);
        await awarder.habitCompleted('h', LocalDate(2026, 11, day));
      }
      final facts = await reader.measure(const BadgeFacts());
      expect(facts.goalsCompleted, 1);
      expect(facts.longestStreak, 3);
      await awarder.dispose();
    });

    test('best focus day and a comeback after a break', () async {
      final awards = RpgAwardRepository(db, fixture.sync);
      final reader = BadgeFactsReader(db, awards);
      final sessions = FocusSessionRepository(db, fixture.sync, tombstones);
      FocusRecord rec(String id, int minutes, LocalDate day, int start) =>
          FocusRecord(
            taskId: null,
            taskTitle: null,
            id: id,
            kind: FocusPhase.work,
            startedAtMs: start,
            endedAtMs: start + minutes * 60000,
            plannedSeconds: minutes * 60,
            actualSeconds: minutes * 60,
            completed: true,
            localDate: day,
          );
      await sessions.append(rec('a', 40, LocalDate(2026, 11, 1), 1000));
      await sessions.append(rec('b', 50, LocalDate(2026, 11, 1), 9000000));
      await sessions.append(rec('c', 20, LocalDate(2026, 11, 2), 99000000));
      final awarder = RpgAwarder(db, awards, now: () => now);
      now = DateTime(2026, 11, 1, 10);
      await awarder.habitCompleted('h', LocalDate(2026, 11, 1));
      now = DateTime(2026, 11, 9, 10);
      await awarder.habitCompleted('h', LocalDate(2026, 11, 9));
      final facts = await reader.measure(const BadgeFacts());
      expect(facts.bestFocusDayMinutes, 90);
      // Active on the 1st, nothing for 7 days, back on the 9th.
      expect(facts.longestBreakResumedDays, 7);
      await awarder.dispose();
    });

    test('a failing measure is survived by the awarder', () async {
      final awards = RpgAwardRepository(db, fixture.sync);
      final awarder = RpgAwarder(
        db,
        awards,
        now: () => now,
        guard: guard,
        extraFacts: (_) async => throw StateError('nope'),
      );
      final out = await awarder.habitCompleted('h', LocalDate(2026, 11, 3));
      expect(out.records, isNotEmpty);
      expect(log.failures.single.source, contains('badge facts'));
      await awarder.dispose();
    });
  });
}
