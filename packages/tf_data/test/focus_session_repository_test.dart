/// Tests for the focus session repository (P3-T03): an append-only history of
/// finished phases that outlives its task and merges by union.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late FocusSessionRepository sessions;
  late TaskRepository tasks;

  final d1 = LocalDate(2026, 11, 1);
  final d2 = LocalDate(2026, 11, 2);
  final d3 = LocalDate(2026, 11, 3);

  FocusRecord record({
    int start = 1000,
    int seconds = 1500,
    String? taskId,
    String? title,
    FocusPhase kind = FocusPhase.work,
    bool completed = true,
    LocalDate? date,
  }) =>
      FocusRecord(
        id: FocusRecord.idFor(start, taskId, kind),
        kind: kind,
        taskId: taskId,
        taskTitle: title,
        startedAtMs: start,
        endedAtMs: start + seconds * 1000,
        plannedSeconds: seconds,
        actualSeconds: completed ? seconds : seconds ~/ 2,
        completed: completed,
        localDate: date ?? d2,
      );

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    final tombstones = TombstoneService(db, fixture.sync);
    sessions = FocusSessionRepository(db, fixture.sync, tombstones);
    tasks = TaskRepository(db, fixture.sync, tombstones);
  });

  tearDown(() => db.close());

  group('append', () {
    test('stores every field of the record', () async {
      final t = await tasks.create(title: 'Deep work');
      final row = await sessions.append(
        record(start: 5000, taskId: t.id, title: 'Deep work'),
        soundUsed: 'rain',
      );
      expect(row.taskId, t.id);
      expect(row.taskTitleSnapshot, 'Deep work');
      expect(row.kind, 'work');
      expect(row.startedAt, 5000);
      expect(row.endedAt, 5000 + 1500 * 1000);
      expect(row.plannedSeconds, 1500);
      expect(row.actualSeconds, 1500);
      expect(row.completed, isTrue);
      expect(row.localDate, d2);
      expect(row.soundUsed, 'rain');
      expect(row.deletedAt, isNull);
      expect(row.lastDeviceId, fixture.device.toString());
    });

    test('is idempotent per record: a replay adds no row and no write',
        () async {
      final first = await sessions.append(record());
      final hlc = first.hlc;
      final again = await sessions.append(record());
      final n = (await db
              .customSelect('SELECT COUNT(*) AS n FROM focus_sessions')
              .getSingle())
          .read<int>('n');
      expect(n, 1);
      expect(again.id, first.id);
      expect(again.hlc, hlc, reason: 'no second stamp, no second clock');
    });

    test('the id is deterministic per device and record', () async {
      final a = await sessions.append(record(start: 1));
      final b = await sessions.append(record(start: 2));
      expect(a.id, isNot(b.id));
      expect(FocusSessionRepository.idFor(fixture.device, record(start: 1).id),
          a.id);

      // A second install computes another id for the same record text.
      final other = DeviceId.generate();
      expect(FocusSessionRepository.idFor(other, record(start: 1).id),
          isNot(a.id));
      // And the same one every time on one install.
      expect(
        FocusSessionRepository.idFor(fixture.device, record(start: 1).id),
        FocusSessionRepository.idFor(fixture.device, record(start: 1).id),
      );
    });

    test('appendAll keeps order, is one transaction and skips replays',
        () async {
      await sessions.append(record(start: 10));
      final rows = await sessions.appendAll([
        record(start: 10),
        record(start: 20),
        record(start: 30, kind: FocusPhase.shortBreak),
      ]);
      expect(rows.map((r) => r.startedAt), [10, 20, 30]);
      expect(
        (await db
                .customSelect('SELECT COUNT(*) AS n FROM focus_sessions')
                .getSingle())
            .read<int>('n'),
        3,
      );
    });

    test('a deleted session is not revived by a replay', () async {
      final row = await sessions.append(record());
      await sessions.delete(row.id);
      await sessions.append(record());
      expect(await sessions.find(row.id), isNull);
      expect(await fixture.read<int>('focus_sessions', row.id, 'deleted_at'),
          isNotNull);
    });

    test('stamps like every repository and is captured for sync', () async {
      final row = await sessions.append(record());
      final clocks = await db.customSelect(
        "SELECT column_name, hlc FROM sync_field_clock WHERE entity_table = "
        "'focus_sessions' AND row_id = ?",
        variables: [Variable<String>(row.id)],
      ).get();
      expect(clocks.map((c) => c.read<String>('hlc')).toSet(), {row.hlc});
      expect(clocks,
          hasLength((await db.trackedColumns('focus_sessions')).length));
      final queued = await db.customSelect(
        "SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = "
        "'focus_sessions' AND row_id = ?",
        variables: [Variable<String>(row.id)],
      ).getSingle();
      expect(queued.read<int>('n'), 1);
    });

    test('rejects an impossible record', () async {
      await expectLater(
        sessions.append(FocusRecord(
          id: 'x',
          kind: FocusPhase.work,
          taskId: null,
          taskTitle: null,
          startedAtMs: 10,
          endedAtMs: 5,
          plannedSeconds: 60,
          actualSeconds: 0,
          completed: false,
          localDate: d2,
        )),
        throwsArgumentError,
      );
      expect(
          (await db
                  .customSelect('SELECT COUNT(*) AS n FROM focus_sessions')
                  .getSingle())
              .read<int>('n'),
          0);
    });
  });

  group('history outlives its task', () {
    test('deleting a task neither blocks nor erases its sessions', () async {
      final t = await tasks.create(title: 'Gone soon');
      final s = await sessions.append(
        record(taskId: t.id, title: 'Gone soon'),
      );
      await tasks.delete(t.id);
      final row = (await sessions.find(s.id))!;
      expect(row.taskId, t.id);
      expect(row.taskTitleSnapshot, 'Gone soon');
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('a session for a task id that never existed is accepted', () async {
      final s = await sessions.append(record(taskId: 'ghost', title: 'Ghost'));
      expect(s.taskId, 'ghost');
    });
  });

  group('reading', () {
    test('watchRange: by local date, oldest start first, live only', () async {
      await sessions.append(record(start: 300, date: d2));
      await sessions.append(record(start: 100, date: d2));
      await sessions.append(record(start: 50, date: d1));
      await sessions.append(record(start: 900, date: d3));
      final gone = await sessions.append(record(start: 400, date: d2));
      await sessions.delete(gone.id);

      final rows = await sessions.watchRange(d2, d2).first;
      expect(rows.map((r) => r.startedAt), [100, 300]);
      final all = await sessions.watchRange(d1, d3).first;
      expect(all.map((r) => r.startedAt), [50, 100, 300, 900]);
    });

    test('watchRange re-emits on append and on delete', () async {
      final seen = <int>[];
      final sub = sessions.watchRange(d2, d2).listen((r) => seen.add(r.length));
      await pumpEventQueue();
      final s = await sessions.append(record());
      await pumpEventQueue();
      await sessions.delete(s.id);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [0, 1, 0]);
    });

    test('totalsByDay counts work phases only; breaks are tracked apart',
        () async {
      await sessions.append(record(start: 1, seconds: 1500, date: d1));
      await sessions.append(record(start: 2, seconds: 1500, date: d1));
      await sessions.append(record(
          start: 3, seconds: 300, kind: FocusPhase.shortBreak, date: d1));
      await sessions
          .append(record(start: 4, seconds: 1500, completed: false, date: d1));
      await sessions.append(record(start: 5, seconds: 600, date: d2));
      final gone =
          await sessions.append(record(start: 6, seconds: 600, date: d2));
      await sessions.delete(gone.id);

      final totals = await sessions.totalsByDay(d1, d3);
      expect(totals.keys.toSet(), {d1, d2});
      final t1 = totals[d1]!;
      expect(t1.workSeconds, 1500 + 1500 + 750,
          reason: 'actual seconds of every work phase, finished early or not');
      expect(t1.completedWorkSessions, 2);
      expect(t1.breakSeconds, 300);
      expect(totals[d2]!.workSeconds, 600);
      expect(totals[d2]!.completedWorkSessions, 1);
    });

    test('a session counts for the day it started on', () async {
      // Started 23:50, ran past midnight: the record carries the start date.
      await sessions.append(record(start: 7, seconds: 1500, date: d1));
      final totals = await sessions.totalsByDay(d1, d2);
      expect(totals[d1]!.workSeconds, 1500);
      expect(totals.containsKey(d2), isFalse);
    });

    test('timeLoggedSeconds is derived from the task\'s work sessions',
        () async {
      await sessions.append(record(start: 1, taskId: 't', seconds: 600));
      await sessions.append(record(start: 2, taskId: 't', seconds: 900));
      await sessions.append(record(
          start: 3, taskId: 't', seconds: 300, kind: FocusPhase.shortBreak));
      await sessions.append(record(start: 4, taskId: 'other', seconds: 100));
      expect(await sessions.timeLoggedSeconds('t'), 1500);
      expect(await sessions.timeLoggedSeconds('none'), 0);
    });

    test('streak: consecutive days with a completed work session', () async {
      Future<void> day(LocalDate d, {bool done = true}) => sessions
          .append(record(start: d.epochDay, date: d, completed: done))
          .then((_) {});
      await day(LocalDate(2026, 10, 29));
      // 30th missing
      await day(LocalDate(2026, 10, 31));
      await day(d1);
      await day(d2);
      expect(await sessions.streak(today: d2), 3);
      // Today without a session yet keeps yesterday's streak alive.
      expect(await sessions.streak(today: d3), 3);
      // Two days without one breaks it.
      expect(await sessions.streak(today: LocalDate(2026, 11, 4)), 0);
    });

    test('a day with only unfinished or break sessions does not count',
        () async {
      await sessions.append(record(start: 1, date: d1, completed: false));
      await sessions
          .append(record(start: 2, date: d1, kind: FocusPhase.shortBreak));
      expect(await sessions.streak(today: d1), 0);
    });
  });

  group('delete and undo', () {
    test('delete tombstones through the tombstone service', () async {
      final s = await sessions.append(record());
      final counts = await sessions.delete(s.id);
      expect(counts.byTable, {'focus_sessions': 1});
      expect(counts.deleteHlc, isNotNull);
      expect(await sessions.find(s.id), isNull);
      expect(await fixture.exists('focus_sessions', s.id), isTrue);
    });

    test('restore brings it back with the delete clock as the guard', () async {
      final s = await sessions.append(record());
      final counts = await sessions.delete(s.id);
      await sessions.restore(s.id, expectedHlc: counts.deleteHlc!);
      final row = (await sessions.find(s.id))!;
      expect(row.deletedAt, isNull);
      expect(row.hlc.compareTo(counts.deleteHlc!), greaterThan(0));
    });

    test('a stale undo is refused after a second delete', () async {
      final s = await sessions.append(record());
      final first = await sessions.delete(s.id);
      await sessions.restore(s.id, expectedHlc: first.deleteHlc!);
      await sessions.delete(s.id);
      await expectLater(
        sessions.restore(s.id, expectedHlc: first.deleteHlc!),
        throwsA(isA<RestoreRefused>()),
      );
      expect(await sessions.find(s.id), isNull);
    });

    test('restoring a live session is a StateError', () async {
      final s = await sessions.append(record());
      await expectLater(
        sessions.restore(s.id, expectedHlc: s.hlc),
        throwsStateError,
      );
    });

    test('deleting twice is harmless', () async {
      final s = await sessions.append(record());
      await sessions.delete(s.id);
      final again = await sessions.delete(s.id);
      expect(again.total, 0);
    });
  });
}
