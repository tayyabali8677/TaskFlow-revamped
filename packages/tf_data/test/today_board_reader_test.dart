/// The Today dashboard's read-only queries (P12-T02): the day's schedule, the
/// mini calendar's markers and project progress, live.
library;

import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TaskRepository tasks;
  late ProjectRepository projects;
  late SchedulingRepository scheduling;
  late FocusSessionRepository sessions;
  late TodayBoardReader reader;

  final day = LocalDate(2026, 11, 15);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    final tombstones = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, tombstones);
    projects = ProjectRepository(db, fixture.sync, tombstones);
    scheduling = SchedulingRepository(db, fixture.sync);
    sessions = FocusSessionRepository(db, fixture.sync, tombstones);
    reader = TodayBoardReader(db, scheduling);
  });

  tearDown(() => db.close());

  int at(int h, int m) =>
      DateTime(day.year, day.month, day.day, h, m).millisecondsSinceEpoch;

  group('schedule', () {
    test('due times, blocks and focus phases, by start', () async {
      await tasks.create(title: 'Call', dueDate: day, dueTimeMinute: 14 * 60);
      final block = await tasks.create(title: 'Write', estimateMinutes: 90);
      await scheduling.scheduleBlock(block.id, date: day, startMinute: 9 * 60);
      await sessions.append(FocusRecord(
        id: FocusRecord.idFor(at(11, 0), null, FocusPhase.work),
        kind: FocusPhase.work,
        taskId: null,
        taskTitle: null,
        startedAtMs: at(11, 0),
        endedAtMs: at(11, 25),
        plannedSeconds: 1500,
        actualSeconds: 1500,
        completed: true,
        localDate: day,
      ));
      // Not today, untimed, or a break: none of these show.
      await tasks.create(
          title: 'Tomorrow', dueDate: day.addDays(1), dueTimeMinute: 600);
      await tasks.create(title: 'Untimed', dueDate: day);

      final list = await reader.schedule(day);
      expect(list.map((e) => e.kind), [
        TodayScheduleKind.block,
        TodayScheduleKind.focus,
        TodayScheduleKind.dueAt,
      ]);
      expect(list[0].title, 'Write');
      expect(list[0].startMinute, 540);
      expect(list[0].endMinute, 630);
      expect(list[1].startMinute, 660);
      expect(list[1].endMinute, 685);
      expect(list[1].done, isTrue);
      expect(list[2].title, 'Call');
      expect(list[2].endMinute, isNull);
    });

    test('a block without an estimate gets the default length', () async {
      final t = await tasks.create(title: 'Short');
      await scheduling.scheduleBlock(t.id, date: day, startMinute: 600);
      final e = (await reader.schedule(day)).single;
      expect(e.endMinute, 600 + todayDefaultBlockMinutes);
    });

    test('a task both due at a time and planned shows once, as its block',
        () async {
      final t = await tasks.create(
          title: 'Both', dueDate: day, dueTimeMinute: 17 * 60);
      await scheduling.scheduleBlock(t.id, date: day, startMinute: 8 * 60);
      final list = await reader.schedule(day);
      expect(list, hasLength(1));
      expect(list.single.kind, TodayScheduleKind.block);
    });

    test('deleted and cancelled tasks never show; completed ones are done',
        () async {
      final gone =
          await tasks.create(title: 'Gone', dueDate: day, dueTimeMinute: 60);
      await tasks.delete(gone.id);
      final cancelled = await tasks.create(
          title: 'Cancelled', dueDate: day, dueTimeMinute: 60);
      await tasks.setStatus(cancelled.id, TaskStatus.cancelled);
      final done =
          await tasks.create(title: 'Done', dueDate: day, dueTimeMinute: 120);
      await tasks.setStatus(done.id, TaskStatus.completed);
      final list = await reader.schedule(day);
      expect(list.map((e) => e.title), ['Done']);
      expect(list.single.done, isTrue);
    });

    test('live: a new timed task arrives without a re-subscribe', () async {
      final seen = <int>[];
      final sub = reader.watchSchedule(day).listen((l) => seen.add(l.length));
      await pumpEventQueue();
      await tasks.create(title: 'New', dueDate: day, dueTimeMinute: 300);
      await pumpEventQueue();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(seen.first, 0);
      expect(seen.last, 1);
    });
  });

  group('month markers', () {
    test('counts open items per day and flags high priority', () async {
      await tasks.create(title: 'A', dueDate: day);
      await tasks.create(title: 'B', dueDate: day, priority: Priority.high);
      await tasks.create(title: 'C', dueDate: day.addDays(3));
      final done = await tasks.create(title: 'D', dueDate: day.addDays(4));
      await tasks.setStatus(done.id, TaskStatus.completed);
      final markers = await reader.monthMarkers(
        LocalDate(2026, 11, 1),
        LocalDate(2026, 11, 30),
      );
      expect(markers[day], const TodayDayMarker(count: 2, hasHigh: true));
      expect(
        markers[day.addDays(3)],
        const TodayDayMarker(count: 1, hasHigh: false),
      );
      expect(markers.containsKey(day.addDays(4)), isFalse);
    });

    test('live, and does not share a stream with the schedule watch', () async {
      final markers = <int>[];
      final schedule = <int>[];
      final a = reader
          .watchMonthMarkers(LocalDate(2026, 11, 1), LocalDate(2026, 11, 30))
          .listen((m) => markers.add(m.length));
      final b = reader.watchSchedule(day).listen((l) => schedule.add(l.length));
      await pumpEventQueue();
      await tasks.create(title: 'X', dueDate: day.addDays(2));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await a.cancel();
      await b.cancel();
      expect(markers.last, 1);
      expect(schedule.last, 0);
    });
  });

  group('projects', () {
    test('active projects with open work, in order, with counts', () async {
      final p1 = await projects.create(name: 'Launch', position: 1);
      final p2 = await projects.create(name: 'Garden', position: 0);
      final paused = await projects.create(
          name: 'Paused', status: ProjectStatus.paused, position: 2);
      final empty = await projects.create(name: 'Empty', position: 3);
      for (var i = 0; i < 3; i++) {
        await tasks.create(title: 'L$i', projectId: p1.id);
      }
      final finished = await tasks.create(title: 'L done', projectId: p1.id);
      await tasks.setStatus(finished.id, TaskStatus.completed);
      await tasks.create(title: 'G', projectId: p2.id);
      await tasks.create(title: 'P', projectId: paused.id);
      expect(empty.id, isNotEmpty);

      final list = await reader.projectProgress();
      expect(list.map((p) => p.name), ['Garden', 'Launch']);
      final launch = list.last;
      expect(launch.open, 3);
      expect(launch.done, 1);
      expect(launch.total, 4);
      expect(launch.percent, 25);
    });

    test('limit caps the list and the watch is live', () async {
      for (var i = 0; i < 4; i++) {
        final p = await projects.create(name: 'P$i', position: i);
        await tasks.create(title: 'T$i', projectId: p.id);
      }
      expect(await reader.projectProgress(limit: 2), hasLength(2));
      final seen = <int>[];
      final sub = reader
          .watchProjectProgress(limit: 10)
          .listen((l) => seen.add(l.length));
      await pumpEventQueue();
      final p = await projects.create(name: 'P9', position: 9);
      await tasks.create(title: 'T9', projectId: p.id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(seen.last, 5);
    });
  });

  test('no two trigger watches in tf_data share their SQL text', () {
    // Drift shares a stream between watches with the same SQL text, keeping
    // the first one's tables: every `SELECT 1 AS name` trigger must be unique.
    final names = <String, String>{};
    final dupes = <String>[];
    final pattern = RegExp(r"SELECT 1 AS (watch_\w+)");
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      for (final m in pattern.allMatches(f.readAsStringSync())) {
        final name = m.group(1)!;
        final before = names[name];
        if (before != null) dupes.add('$name in $before and ${f.path}');
        names[name] = f.path;
      }
    }
    expect(names, contains('watch_today_board_schedule'));
    expect(names, contains('watch_today_board_month_markers'));
    expect(dupes, isEmpty);
  });
}
