/// The analytics reader (S-77): plain records from the stored rows, the local
/// day and hour of a completion, tracked time read once, scheduled habit days.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

FocusRecord work(
  String id, {
  required LocalDate on,
  required DateTime at,
  int seconds = 1500,
  String? taskId,
  FocusPhase kind = FocusPhase.work,
}) =>
    FocusRecord(
      id: id,
      kind: kind,
      taskId: taskId,
      taskTitle: null,
      startedAtMs: at.millisecondsSinceEpoch,
      endedAtMs: at.millisecondsSinceEpoch + seconds * 1000,
      plannedSeconds: 1500,
      actualSeconds: seconds,
      completed: true,
      localDate: on,
    );

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late TaskRepository tasks;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    db = fixture.db;
    tombstones = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, tombstones);
  });
  tearDown(() => db.close());

  test('a completion keeps the local day and hour it happened at', () async {
    fixture.clock.millis = DateTime(2026, 3, 3, 23, 30).millisecondsSinceEpoch;
    final t = await tasks.create(title: 'late', priority: Priority.high);
    await tasks.setStatus(t.id, TaskStatus.completed);
    final open = await tasks.create(title: 'open');

    final read = await AnalyticsReader(db).tasks();
    final done = read.firstWhere((x) => x.id == t.id);
    expect(done.completedOn, LocalDate(2026, 3, 3));
    expect(done.completedHour, 23);
    expect(done.createdOn, LocalDate(2026, 3, 3));
    expect(done.priority, Priority.high);
    final notDone = read.firstWhere((x) => x.id == open.id);
    expect(notDone.completedOn, isNull);
    expect(notDone.completedHour, isNull);
  });

  test('deleted tasks are not read', () async {
    final gone = await tasks.create(title: 'gone');
    await tasks.delete(gone.id);
    await tasks.create(title: 'kept');
    final read = await AnalyticsReader(db).tasks();
    expect(read, hasLength(1));
  });

  test('the zone is one injectable place', () async {
    fixture.clock.millis =
        DateTime.utc(2026, 3, 3, 23, 30).millisecondsSinceEpoch;
    final t = await tasks.create(title: 'x');
    await tasks.setStatus(t.id, TaskStatus.completed);
    // Pretend the device is 5 hours ahead of UTC.
    final read = await AnalyticsReader(
      db,
      toLocal: (ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
          .add(const Duration(hours: 5)),
    ).tasks();
    expect(read.single.completedOn, LocalDate(2026, 3, 4));
    expect(read.single.completedHour, 4);
  });

  test('tracked time is read once: sessions and time are the same rows',
      () async {
    final projects = ProjectRepository(db, fixture.sync, tombstones);
    final p = await projects.create(name: 'Work');
    final t = await tasks.create(title: 'task', projectId: p.id);
    final sessions = FocusSessionRepository(db, fixture.sync, tombstones);
    await sessions.append(work('a',
        on: LocalDate(2026, 3, 3),
        at: DateTime(2026, 3, 3, 9, 15),
        taskId: t.id));
    await sessions.append(work('b',
        on: LocalDate(2026, 3, 3), at: DateTime(2026, 3, 3, 14), seconds: 600));
    await sessions.append(work('brk',
        on: LocalDate(2026, 3, 3),
        at: DateTime(2026, 3, 3, 10),
        kind: FocusPhase.shortBreak));

    final focus = await AnalyticsReader(db).focus();
    expect(focus.sessions.map((s) => s.minutes).toList()..sort(), [10, 25]);
    expect(
      focus.sessions.fold<int>(0, (a, s) => a + s.minutes),
      focus.time.fold<int>(0, (a, s) => a + s.minutes),
    );
    expect(focus.sessions.where((s) => s.startHour == 9), hasLength(1));
    expect(focus.time.where((s) => s.projectId == p.id), hasLength(1));
    expect(focus.time.where((s) => s.projectId == null), hasLength(1));

    final read = await AnalyticsReader(db).tasks();
    expect(read.firstWhere((x) => x.id == t.id).loggedMinutes, 25);
  });

  test('names of projects, areas and habits, live rows only', () async {
    final projects = ProjectRepository(db, fixture.sync, tombstones);
    final keep = await projects.create(name: 'Keep');
    final drop = await projects.create(name: 'Drop');
    await projects.delete(drop.id);
    final reader = AnalyticsReader(db);
    expect(await reader.names('project'), {keep.id: 'Keep'});
    expect(await reader.names('area'), isEmpty);
    expect(await reader.names('habit'), isEmpty);
    expect(() => reader.names('nope'), throwsArgumentError);
  });

  test('moods in range', () async {
    final moods = MoodRepository(db, fixture.sync, tombstones);
    await moods.log(LocalDate(2026, 3, 1), 4);
    await moods.log(LocalDate(2026, 3, 9), 2);
    final read = await AnalyticsReader(db)
        .moods(LocalDate(2026, 3, 1), LocalDate(2026, 3, 5));
    expect(read.single.mood, 4);
  });

  test('habit days: only scheduled days that are over or done; skips marked',
      () async {
    final habits = HabitRepository(db, fixture.sync, tombstones);
    // Monday, Wednesday, Friday.
    final h = await habits.create(
      name: 'Run',
      startDate: LocalDate(2026, 3, 1),
      scheduleDays: '135',
    );
    await habits.complete(h.id, LocalDate(2026, 3, 2)); // Monday, done
    await habits.skip(h.id, LocalDate(2026, 3, 4)); // Wednesday, skipped
    // Friday 6th is "today": not over and not done, so not a row.
    final days = await AnalyticsReader(db).habitDays(
      LocalDate(2026, 3, 1),
      LocalDate(2026, 3, 8),
      today: LocalDate(2026, 3, 6),
    );
    final byDate = {for (final d in days) d.date: d};
    expect(byDate.keys.toSet(), {LocalDate(2026, 3, 2), LocalDate(2026, 3, 4)});
    expect(byDate[LocalDate(2026, 3, 2)]!.done, isTrue);
    expect(byDate[LocalDate(2026, 3, 4)]!.skipped, isTrue);
  });

  test('goals carry their quarter window and key results', () async {
    final goals = GoalRepository(db, fixture.sync, tombstones);
    final g = await goals.create(title: 'Ship', quarter: '2026-Q4');
    await goals.addKeyResult(g.id, title: 'kr', target: 10, current: 4);
    final abandoned = await goals.create(title: 'Old', quarter: '2026-Q4');
    await goals.abandon(abandoned.id);
    final read = await AnalyticsReader(db).goals();
    expect(read, hasLength(1));
    expect(read.single.start, LocalDate(2026, 10, 1));
    expect(read.single.end, LocalDate(2026, 12, 31));
    expect(read.single.keyResults.single, (current: 4.0, target: 10.0));
  });

  group('completion days (the year heatmap)', () {
    // A device 5 hours ahead of UTC (Pakistan time).
    DateTime pkt(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
        .add(const Duration(hours: 5));

    Future<void> doneAt(DateTime utc, {String title = 't'}) async {
      fixture.clock.millis = utc.millisecondsSinceEpoch;
      final t = await tasks.create(title: title);
      await tasks.setStatus(t.id, TaskStatus.completed);
    }

    test('tasks count on their local day, not the UTC day', () async {
      // 22:30 UTC on the 3rd is 03:30 on the 4th in Pakistan.
      await doneAt(DateTime.utc(2026, 3, 3, 22, 30));
      await doneAt(DateTime.utc(2026, 3, 4, 10));
      // 18:59 UTC is 23:59 local, still the 4th; 19:00 UTC is the 5th.
      await doneAt(DateTime.utc(2026, 3, 4, 18, 59));
      await doneAt(DateTime.utc(2026, 3, 4, 19));
      final r = await AnalyticsReader(db, toLocal: pkt)
          .completionDays(LocalDate(2026, 3, 1), LocalDate(2026, 3, 31));
      expect(r.tasks, {LocalDate(2026, 3, 4): 3, LocalDate(2026, 3, 5): 1});
    });

    test('the same instants in UTC land on other days', () async {
      await doneAt(DateTime.utc(2026, 3, 3, 22, 30));
      final r = await AnalyticsReader(
        db,
        toLocal: (ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
      ).completionDays(LocalDate(2026, 3, 1), LocalDate(2026, 3, 31));
      expect(r.tasks, {LocalDate(2026, 3, 3): 1});
    });

    test('the range is applied to the local day at both ends', () async {
      await doneAt(DateTime.utc(2026, 2, 28, 20)); // 1 March, 01:00 local
      await doneAt(DateTime.utc(2026, 3, 31, 20)); // 1 April, 01:00 local
      final r = await AnalyticsReader(db, toLocal: pkt)
          .completionDays(LocalDate(2026, 3, 1), LocalDate(2026, 3, 31));
      expect(r.tasks, {LocalDate(2026, 3, 1): 1});
    });

    test('open, deleted and template tasks do not count', () async {
      fixture.clock.millis =
          DateTime.utc(2026, 3, 3, 10).millisecondsSinceEpoch;
      await tasks.create(title: 'open');
      final gone = await tasks.create(title: 'gone');
      await tasks.setStatus(gone.id, TaskStatus.completed);
      await tasks.delete(gone.id);
      final kept = await tasks.create(title: 'kept');
      await tasks.setStatus(kept.id, TaskStatus.completed);
      final r = await AnalyticsReader(db, toLocal: pkt)
          .completionDays(LocalDate(2026, 3, 1), LocalDate(2026, 3, 31));
      expect(r.tasks, {LocalDate(2026, 3, 3): 1});
    });

    test('habit completions count per stored day, live habits only', () async {
      final habits = HabitRepository(db, fixture.sync, tombstones);
      final a =
          await habits.create(name: 'Run', startDate: LocalDate(2026, 3, 1));
      final b =
          await habits.create(name: 'Read', startDate: LocalDate(2026, 3, 1));
      final c =
          await habits.create(name: 'Old', startDate: LocalDate(2026, 3, 1));
      await habits.complete(a.id, LocalDate(2026, 3, 2));
      await habits.complete(b.id, LocalDate(2026, 3, 2));
      await habits.complete(a.id, LocalDate(2026, 3, 3));
      await habits.complete(c.id, LocalDate(2026, 3, 3));
      await habits.complete(a.id, LocalDate(2026, 4, 1)); // out of range
      await habits.archive(b.id); // history stays
      await habits.delete(c.id); // gone with the habit
      final r = await AnalyticsReader(db, toLocal: pkt)
          .completionDays(LocalDate(2026, 3, 1), LocalDate(2026, 3, 31));
      expect(r.habits, {LocalDate(2026, 3, 2): 2, LocalDate(2026, 3, 3): 1});
    });

    test('the heatmap total equals the sum of the days', () async {
      for (var i = 0; i < 6; i++) {
        await doneAt(DateTime.utc(2026, 5, 1 + i, 21), title: 'x$i');
      }
      final reader = AnalyticsReader(db, toLocal: pkt);
      final r = await reader.completionDays(
          LocalDate(2026, 1, 1), LocalDate(2026, 12, 31));
      final map = CompletionHeatmap.build(
        from: LocalDate(2026, 1, 1),
        to: LocalDate(2026, 12, 31),
        tasks: r.tasks,
        habits: r.habits,
      );
      expect(map.total, 6);
      expect(map.countOn(LocalDate(2026, 5, 2)), 1,
          reason: '21:00 UTC is 02:00 the next day in Pakistan');
    });
  });

  group('focus minutes per day (the heatmap focus metric, P16)', () {
    DateTime pkt(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
        .add(const Duration(hours: 5));

    test('work phases count on their stored local day, rounded per session',
        () async {
      final sessions = FocusSessionRepository(db, fixture.sync, tombstones);
      // Started 20:00 UTC on the 3rd: the device stamped the 4th (Pakistan).
      await sessions.append(work('a',
          on: LocalDate(2026, 3, 4),
          at: DateTime.utc(2026, 3, 3, 20),
          seconds: 1500));
      // 89 seconds round to 1 minute, 29 to none (as on the Focus screen).
      await sessions.append(work('b',
          on: LocalDate(2026, 3, 4),
          at: DateTime.utc(2026, 3, 4, 6),
          seconds: 89));
      await sessions.append(work('c',
          on: LocalDate(2026, 3, 5),
          at: DateTime.utc(2026, 3, 5, 6),
          seconds: 29));
      await sessions.append(work('brk',
          on: LocalDate(2026, 3, 4),
          at: DateTime.utc(2026, 3, 4, 7),
          kind: FocusPhase.shortBreak));
      await sessions.append(work('out',
          on: LocalDate(2026, 4, 1), at: DateTime.utc(2026, 4, 1, 6)));
      await sessions.append(work('gone',
          on: LocalDate(2026, 3, 6), at: DateTime.utc(2026, 3, 6, 6)));
      await db.customStatement(
        "UPDATE focus_sessions SET deleted_at = 1, hlc = hlc || 'z' "
        'WHERE started_at = ?',
        [DateTime.utc(2026, 3, 6, 6).millisecondsSinceEpoch],
      );
      final reader = AnalyticsReader(db, toLocal: pkt);
      final r = await reader.focusMinutesByDay(
          LocalDate(2026, 3, 1), LocalDate(2026, 3, 31));
      expect(r, {LocalDate(2026, 3, 4): 26});
      // The same total as the analytics focus rows of that month.
      final focus = await reader.focus();
      expect(
        focus.sessions
            .where((s) => s.date.month == 3)
            .fold<int>(0, (a, s) => a + s.minutes),
        26,
      );
    });

    test('an unreadable stored day falls back to the zone-pinned start',
        () async {
      final sessions = FocusSessionRepository(db, fixture.sync, tombstones);
      await sessions.append(work('x',
          on: LocalDate(2026, 3, 3), at: DateTime.utc(2026, 3, 3, 20)));
      await db.customStatement(
        "UPDATE focus_sessions SET local_date = 'bad', hlc = hlc || 'z'",
      );
      final r = await AnalyticsReader(db, toLocal: pkt)
          .focusMinutesByDay(LocalDate(2026, 3, 1), LocalDate(2026, 3, 31));
      expect(r, {LocalDate(2026, 3, 4): 25},
          reason: '20:00 UTC is 01:00 the next day at +5');
    });
  });
}
