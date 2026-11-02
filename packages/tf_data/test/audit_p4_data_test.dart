/// Adversarial audit of the P4 data layer. Each group names the defect it
/// proves; the tests that guard behaviour that already held are marked
/// "holds".
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture f;
  late TaskFlowDatabase db;
  late HabitRepository habits;
  late MilestoneRepository milestones;
  late ProjectRepository projects;
  late TaskRepository tasks;
  late GratitudeRepository gratitude;
  late GoalRepository goals;
  late TombstoneService tombstones;
  final d = LocalDate(2026, 11, 2);

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    f = Fixture(openTestDatabase());
    db = f.db;
    await f.installDevice();
    tombstones = TombstoneService(db, f.sync);
    habits = HabitRepository(db, f.sync, tombstones);
    milestones = MilestoneRepository(db, f.sync, tombstones);
    projects = ProjectRepository(db, f.sync, tombstones);
    tasks = TaskRepository(db, f.sync, tombstones);
    gratitude = GratitudeRepository(db, f.sync, tombstones);
    goals = GoalRepository(db, f.sync, tombstones);
  });

  tearDown(() => db.close());

  group('milestone links follow the task\'s project', () {
    test('moving a task to another project drops the milestone link', () async {
      final p1 = (await projects.create(name: 'A')).id;
      final p2 = (await projects.create(name: 'B')).id;
      final m = await milestones.create(projectId: p1, name: 'M');
      final task = await tasks.create(projectId: p1, title: 'T');
      await milestones.linkTask(m.id, task.id);

      await tasks.update(task.id, projectId: Value(p2));

      expect((await tasks.find(task.id))!.milestoneId, isNull);
      final view = (await milestones.viewsForProject(p1, d)).single;
      expect(view.taskCount, 0,
          reason: 'a task of project B counted in a milestone of project A');
      expect(await milestones.tasksOf(m.id), isEmpty);
    });

    test(
        'taking a task out of its project drops the link; same project '
        'edits keep it', () async {
      final p1 = (await projects.create(name: 'A')).id;
      final m = await milestones.create(projectId: p1, name: 'M');
      final task = await tasks.create(projectId: p1, title: 'T');
      await milestones.linkTask(m.id, task.id);

      await tasks.update(task.id, title: const Value('T2'));
      await tasks.update(task.id, projectId: Value(p1));
      expect((await tasks.find(task.id))!.milestoneId, m.id,
          reason: 'an edit that keeps the project keeps the milestone');

      await tasks.update(task.id, projectId: const Value(null));
      expect((await tasks.find(task.id))!.milestoneId, isNull);
    });

    test('a bulk move drops the link too', () async {
      final p1 = (await projects.create(name: 'A')).id;
      final p2 = (await projects.create(name: 'B')).id;
      final m = await milestones.create(projectId: p1, name: 'M');
      final task = await tasks.create(projectId: p1, title: 'T');
      await milestones.linkTask(m.id, task.id);

      final r = await tasks.bulkUpdate(
        {task.id},
        TaskPatch(projectId: Value(p2)),
      );
      expect(r.failed, isEmpty);
      expect((await tasks.find(task.id))!.milestoneId, isNull);
    });
  });

  group('milestone completeness ignores recurrence template hosts', () {
    test('a hidden host never holds the milestone below 100%', () async {
      final p = (await projects.create(name: 'A')).id;
      final m = await milestones.create(projectId: p, name: 'M');
      final done = await tasks.create(projectId: p, title: 'real');
      final host = await tasks.create(projectId: p, title: 'host');
      await milestones.linkTask(m.id, done.id);
      await milestones.linkTask(m.id, host.id);
      await tasks.complete(done.id);
      // The task became a recurrence template host (hidden from every list).
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE tasks SET is_template = 1 WHERE id = ?', [host.id]));

      final view = (await milestones.viewsForProject(p, d)).single;
      expect(view.taskCount, 1);
      expect(view.completeness, 1.0);
      expect((await milestones.tasksOf(m.id)).map((t) => t.id), [done.id]);
    });

    test('deleting the milestone still unlinks a template host', () async {
      final p = (await projects.create(name: 'A')).id;
      final m = await milestones.create(projectId: p, name: 'M');
      final host = await tasks.create(projectId: p, title: 'host');
      await milestones.linkTask(m.id, host.id);
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE tasks SET is_template = 1 WHERE id = ?', [host.id]));

      await milestones.delete(m.id);

      final row = await db.customSelect(
          'SELECT milestone_id FROM tasks WHERE id = ?',
          variables: [Variable<String>(host.id)]).getSingle();
      expect(row.read<String?>('milestone_id'), isNull,
          reason: 'no task may keep naming a deleted milestone');
    });
  });

  group('holds: undo and restore', () {
    test(
        'restoring a deleted habit leaves a day un-completed earlier '
        'un-completed', () async {
      final h = await habits.create(name: 'H', startDate: d.addDays(-5));
      await habits.complete(h.id, d.addDays(-1));
      await habits.complete(h.id, d.addDays(-2));
      await habits.uncomplete(h.id, d.addDays(-1));
      final del = await habits.delete(h.id);
      await habits.restore(h.id, expectedHlc: del.deleteHlc!);
      final rows = await habits.completionsBetween(h.id, d.addDays(-5), d);
      expect(rows.map((r) => r.date), [d.addDays(-2)]);
    });

    test('a habit stacked after a deleted habit reads as following nothing',
        () async {
      final a = await habits.create(name: 'A', startDate: d);
      await habits.create(name: 'B', startDate: d, stackAfterHabitId: a.id);
      final del = await habits.delete(a.id);
      expect((await habits.listWithToday(d)).single.stackAfterHabitId, isNull);
      await habits.restore(a.id, expectedHlc: del.deleteHlc!);
      expect((await habits.listWithToday(d)).last.stackAfterHabitId, a.id);
    });
  });

  group('holds: calendar edges', () {
    test('quarters roll over the year and leap days', () {
      expect(quarterOf(LocalDate(2026, 12, 31)), '2026-Q4');
      expect(quarterOf(LocalDate(2028, 2, 29)), '2028-Q1');
      expect(nextQuarter('2026-Q4'), '2027-Q1');
      expect(nextQuarter('2026-Q1'), '2026-Q2');
    });

    test(
        'a goal copied from Q4 lands in Q1 of the next year with progress '
        'reset', () async {
      final g = await goals.create(title: 'G', quarter: '2026-Q4');
      await goals.addKeyResult(g.id, title: 'k', target: 10, current: 12);
      final copy = await goals.duplicateToNextQuarter(g.id);
      expect(copy.quarter, '2027-Q1');
      final kr = (await goals.keyResultsOf(copy.id)).single;
      expect(kr.currentValue, 0);
      expect(GoalProgress.of(await goals.keyResultsOf(g.id)).fraction, 1.0,
          reason: 'over target counts as exactly done');
    });

    test('sleep across midnight and equal times', () {
      expect(sleepDurationMinutes('23:30', '07:00'), 450);
      expect(sleepDurationMinutes('00:30', '08:30'), 480);
    });
  });

  group('gratitude search', () {
    test('finds an accented capital with a lower case query', () async {
      await gratitude.setEntry(d, 0, 'École was fun');
      await gratitude.setEntry(d, 1, 'Tea');
      final hits = await gratitude.search('école');
      expect(hits.map((e) => e.body), ['École was fun']);
      expect((await gratitude.search('ÉCOLE')).length, 1);
      expect((await gratitude.search('TEA')).length, 1);
    });

    test('a percent or underscore in the query is literal', () async {
      await gratitude.setEntry(d, 0, '100% sure');
      await gratitude.setEntry(d, 1, '1000 steps');
      await gratitude.setEntry(d, 2, 'a_b');
      expect(
          (await gratitude.search('100%')).map((e) => e.body), ['100% sure']);
      expect((await gratitude.search('a_b')).map((e) => e.body), ['a_b']);
      expect(await gratitude.search('x_y'), isEmpty);
    });
  });
}
