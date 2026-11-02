/// Tests for the milestone repository (P4-T11): derived state and
/// completeness, the task link as a field of the task, and a delete that keeps
/// the tasks and puts exactly them back on undo.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late MilestoneRepository milestones;
  late ProjectRepository projects;
  late TaskRepository tasks;
  late TombstoneService tombstones;

  final today = LocalDate(2026, 11, 2);

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    final t = tombstones = TombstoneService(db, fixture.sync);
    milestones = MilestoneRepository(db, fixture.sync, t);
    projects = ProjectRepository(db, fixture.sync, t);
    tasks = TaskRepository(db, fixture.sync, t);
  });

  tearDown(() => db.close());

  Future<String> project([String name = 'P']) async =>
      (await projects.create(name: name)).id;

  Future<String> task(String projectId, [String title = 'T']) async =>
      (await tasks.create(projectId: projectId, title: title)).id;

  Future<void> setStatus(String taskId, String status) =>
      db.withCaptureSuspended(() => db.customStatement(
          'UPDATE tasks SET status = ? WHERE id = ?', [status, taskId]));

  group('state', () {
    test(
        'derive: completed wins, a passed date is missed, otherwise the '
        "user's own status", () {
      MilestoneState d(String s, LocalDate? due) =>
          MilestoneState.derive(storedStatus: s, dueDate: due, today: today);
      expect(d('completed', LocalDate(2020, 1, 1)), MilestoneState.completed);
      expect(d('upcoming', LocalDate(2026, 11, 1)), MilestoneState.missed);
      expect(d('in_progress', LocalDate(2026, 11, 1)), MilestoneState.missed);
      expect(d('upcoming', today), MilestoneState.upcoming,
          reason: 'due today is not yet missed');
      expect(
          d('in_progress', LocalDate(2026, 12, 1)), MilestoneState.inProgress);
      expect(d('upcoming', null), MilestoneState.upcoming);
      expect(d('missed', null), MilestoneState.upcoming,
          reason: 'a stored missed is not trusted; it is derived');
    });
  });

  group('milestones', () {
    test('create stamps and queues; the project must be live; validation',
        () async {
      final p = await project();
      final m = await milestones.create(
          projectId: p, name: 'Beta', dueDate: LocalDate(2026, 12, 1));
      expect(m.status, 'upcoming');
      expect(m.position, 0);
      expect(m.lastDeviceId, fixture.device.toString());
      expect((await milestones.create(projectId: p, name: 'GA')).position, 1);
      await expectLater(
          milestones.create(projectId: 'nope', name: 'x'), throwsStateError);
      expect(() => milestones.create(projectId: p, name: ' '),
          throwsArgumentError);
    });

    test('update, complete, reopen; missed cannot be set; no-op unstamped',
        () async {
      final p = await project();
      final m = await milestones.create(projectId: p, name: 'Beta');
      expect((await milestones.update(m.id, name: const Value('Beta'))).hlc,
          m.hlc);
      expect((await milestones.complete(m.id)).status, 'completed');
      expect((await milestones.reopen(m.id)).status, 'in_progress');
      expect(() => milestones.update(m.id, status: const Value('missed')),
          throwsArgumentError);
      final due = await milestones.update(m.id,
          dueDate: Value(LocalDate(2027, 1, 1)), description: const Value('d'));
      expect(due.dueDate, LocalDate(2027, 1, 1));
      final cleared = await milestones.update(m.id, dueDate: const Value(null));
      expect(cleared.dueDate, isNull);
    });

    test('reorder and the project and cross-project lists', () async {
      final p = await project();
      final q = await project('Q');
      final a = await milestones.create(
          projectId: p, name: 'A', dueDate: LocalDate(2026, 12, 5));
      final b = await milestones.create(
          projectId: p, name: 'B', dueDate: LocalDate(2026, 12, 1));
      final c = await milestones.create(projectId: q, name: 'C');
      await milestones.reorder([b.id, a.id]);
      expect([for (final m in await milestones.listForProject(p)) m.name],
          ['B', 'A']);
      expect(
          [for (final m in await milestones.listAll()) m.name], ['B', 'A', 'C'],
          reason: 'soonest due first, undated last');
      expect(() => milestones.reorder([a.id, a.id]), throwsArgumentError);
      expect(c.id, isNotEmpty);
    });
  });

  group('tasks', () {
    test(
        'linking is a field of the task; the task must be in the same '
        'project', () async {
      final p = await project();
      final q = await project('Q');
      final m = await milestones.create(projectId: p, name: 'Beta');
      final t = await task(p);
      final foreign = await task(q);
      final before = (await tasks.find(t))!.hlc;
      await milestones.linkTask(m.id, t);
      expect((await tasks.find(t))!.hlc.compareTo(before), greaterThan(0));
      expect((await milestones.milestoneOfTask(t))!.id, m.id);
      final linked = (await tasks.find(t))!.hlc;
      await milestones.linkTask(m.id, t);
      expect((await tasks.find(t))!.hlc, linked, reason: 'already linked');
      expect(() => milestones.linkTask(m.id, foreign), throwsArgumentError);
      await expectLater(milestones.linkTask(m.id, 'nope'), throwsStateError);
      expect(await milestones.unlinkTask(t), isTrue);
      expect(await milestones.unlinkTask(t), isFalse);
      expect(await milestones.milestoneOfTask(t), isNull);
    });

    test(
        'completeness counts completed over non-cancelled linked tasks; '
        'no tasks is 0 not 100', () async {
      final p = await project();
      final m = await milestones.create(
          projectId: p, name: 'Beta', dueDate: LocalDate(2026, 11, 10));
      var view = (await milestones.viewsForProject(p, today)).single;
      expect(view.completeness, 0);
      expect(view.hasTasks, isFalse);
      expect(view.daysRemaining, 8);
      final a = await task(p, 'a');
      final b = await task(p, 'b');
      final c = await task(p, 'c');
      final d = await task(p, 'd');
      for (final id in [a, b, c, d]) {
        await milestones.linkTask(m.id, id);
      }
      await setStatus(a, 'completed');
      await setStatus(d, 'cancelled');
      view = (await milestones.viewsForProject(p, today)).single;
      expect(view.taskCount, 3);
      expect(view.doneCount, 1);
      expect(view.completeness, closeTo(1 / 3, 1e-9));
      expect(view.state, MilestoneState.upcoming);
      final late =
          (await milestones.viewsForProject(p, LocalDate(2026, 11, 20))).single;
      expect(late.state, MilestoneState.missed);
      expect(late.daysRemaining, -10);
      expect(await milestones.viewsAll(today), hasLength(1));
    });
  });

  group('delete', () {
    test(
        'deleting a milestone keeps its tasks, unlinked, in one '
        'transaction', () async {
      final p = await project();
      final m = await milestones.create(projectId: p, name: 'Beta');
      final a = await task(p, 'a');
      final b = await task(p, 'b');
      await milestones.linkTask(m.id, a);
      await milestones.linkTask(m.id, b);
      final del = await milestones.delete(m.id);
      expect(del.counts.byTable, {'milestones': 1});
      expect(del.unlinkedTaskHlcs.keys.toSet(), {a, b});
      expect(await milestones.find(m.id), isNull);
      expect((await tasks.find(a))!.milestoneId, isNull);
      expect(await tasks.find(a), isNotNull, reason: 'the task is kept');
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('restore relinks only the tasks still as the delete left them',
        () async {
      final p = await project();
      final m = await milestones.create(projectId: p, name: 'Beta');
      final a = await task(p, 'a');
      final b = await task(p, 'b');
      await milestones.linkTask(m.id, a);
      await milestones.linkTask(m.id, b);
      final del = await milestones.delete(m.id);
      await tasks.update(b, title: const Value('edited since'));
      await milestones.restore(m.id, from: del);
      expect(await milestones.find(m.id), isNotNull);
      expect((await tasks.find(a))!.milestoneId, m.id);
      expect((await tasks.find(b))!.milestoneId, isNull,
          reason: 'edited since the delete: left alone');
    });

    test(
        'an injected failure leaves the milestone and its links as they '
        'were', () async {
      final p = await project();
      final m = await milestones.create(projectId: p, name: 'Beta');
      final a = await task(p, 'a');
      await milestones.linkTask(m.id, a);
      await db.customStatement(
        'CREATE TRIGGER fail_ms BEFORE UPDATE ON milestones '
        "BEGIN SELECT RAISE(ABORT, 'injected failure'); END",
      );
      await expectLater(milestones.delete(m.id), throwsA(anything));
      await db.customStatement('DROP TRIGGER fail_ms');
      expect(await milestones.find(m.id), isNotNull);
      expect((await tasks.find(a))!.milestoneId, m.id,
          reason: 'the unlink rolled back with the failed delete');
    });

    test(
        'deleting the project takes its milestones; restoring it brings '
        'back the milestones and the tasks linked to them', () async {
      final p = await project();
      final m = await milestones.create(projectId: p, name: 'Beta');
      final a = await task(p, 'a');
      await milestones.linkTask(m.id, a);
      final del = await projects.delete(p);
      expect(await milestones.find(m.id), isNull);
      expect(await tasks.find(a), isNull);
      await tombstones.restore('projects', p, expectedHlc: del.deleteHlc!);
      expect(await milestones.find(m.id), isNotNull);
      expect((await tasks.find(a))!.milestoneId, m.id,
          reason: 'the milestone is revived before the task that points at it');
    });
  });
}
