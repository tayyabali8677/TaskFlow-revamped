/// P3-T09: the board's repository support: a guarded move to another status
/// (with an optional place in the column) in one transaction, its guarded
/// undo, the recently-closed stream behind the Done and Cancelled columns, and
/// the category a captured task carries.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TaskRepository tasks;
  late TaskSaveCoordinator coordinator;

  setUp(() async {
    db = openTestDatabase();
    fixture = Fixture(db);
    await fixture.installDevice();
    final tomb = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, tomb);
    final subtasks = SubtaskRepository(db, fixture.sync, tomb);
    final links = TaskTagRepository(db, fixture.sync, tomb);
    final reminders = ReminderRepository(db, fixture.sync, tomb);
    coordinator = TaskSaveCoordinator(
      db,
      tasks,
      subtasks,
      links,
      reminders,
      tags: TagRepository(db, fixture.sync, tomb),
      projects: ProjectRepository(db, fixture.sync, tomb),
    );
  });
  tearDown(() => db.close());

  group('moveTo', () {
    test('changes the status and stamps completed_at when completing',
        () async {
      final t = await tasks.create(title: 'A');
      final move = await tasks.moveTo(t.id, status: TaskStatus.completed);
      expect(move.previous.status, TaskStatus.notStarted);
      expect(move.current.status, TaskStatus.completed);
      expect(move.current.completedAt, isNotNull);
      expect((await tasks.find(t.id))!.hlc, move.current.hlc);
    });

    test('moving out of completed clears completed_at', () async {
      final t = await tasks.create(title: 'A');
      await tasks.complete(t.id);
      final move = await tasks.moveTo(t.id, status: TaskStatus.inProgress);
      expect(move.current.status, TaskStatus.inProgress);
      expect(move.current.completedAt, isNull);
    });

    test('status and place are one write: a failure rolls both back', () async {
      final a = await tasks.create(title: 'A', position: 1000);
      final b = await tasks.create(title: 'B', position: 2000);
      await db.customStatement(
        "CREATE TRIGGER boom BEFORE UPDATE ON tasks WHEN NEW.id = '${b.id}' "
        "AND NEW.position <> OLD.position "
        "BEGIN SELECT RAISE(ABORT, 'injected'); END",
      );
      await expectLater(
        tasks.moveTo(b.id, status: TaskStatus.inProgress, beforeId: a.id),
        throwsA(anything),
      );
      final after = (await tasks.find(b.id))!;
      expect(after.status, TaskStatus.notStarted);
      expect(after.hlc, b.hlc);
    });

    test('lands before or after a neighbour of the same project', () async {
      final a = await tasks.create(title: 'A', position: 1000);
      final b = await tasks.create(title: 'B', position: 2000);
      final c = await tasks.create(title: 'C', position: 3000);
      await tasks.moveTo(c.id, status: TaskStatus.inProgress, beforeId: a.id);
      final order = (await tasks.listForProject(null)).map((t) => t.title);
      expect(order.toList(), ['C', 'A', 'B']);
      await tasks.moveTo(c.id, afterId: b.id);
      final order2 = (await tasks.listForProject(null)).map((t) => t.title);
      expect(order2.toList(), ['A', 'B', 'C']);
    });

    test('a status that is already the status writes nothing', () async {
      final t = await tasks.create(title: 'A');
      final move = await tasks.moveTo(t.id, status: TaskStatus.notStarted);
      expect(move.changed, isFalse);
      expect((await tasks.find(t.id))!.hlc, t.hlc);
    });

    test('expectedHlc: a task edited since is refused and left alone',
        () async {
      final t = await tasks.create(title: 'A');
      await tasks.update(t.id, title: const Value('A2'));
      await expectLater(
        tasks.moveTo(t.id, status: TaskStatus.completed, expectedHlc: t.hlc),
        throwsA(isA<TaskChangedElsewhere>()),
      );
      expect((await tasks.find(t.id))!.status, TaskStatus.notStarted);
    });

    test('a deleted task is a StateError, never revived', () async {
      final t = await tasks.create(title: 'A');
      await tasks.bulkDelete({t.id});
      await expectLater(
        tasks.moveTo(t.id, status: TaskStatus.completed),
        throwsA(isA<StateError>()),
      );
      expect(await tasks.find(t.id), isNull);
    });
  });

  group('undoMove', () {
    test('puts back status, completed_at and position', () async {
      final a = await tasks.create(title: 'A', position: 1000);
      final b = await tasks.create(title: 'B', position: 2000);
      final move = await tasks.moveTo(b.id,
          status: TaskStatus.completed, beforeId: a.id);
      expect(await tasks.undoMove(move), isTrue);
      final back = (await tasks.find(b.id))!;
      expect(back.status, TaskStatus.notStarted);
      expect(back.completedAt, isNull);
      expect(back.position, 2000);
    });

    test('refuses when the task changed since (returns false)', () async {
      final t = await tasks.create(title: 'A');
      final move = await tasks.moveTo(t.id, status: TaskStatus.completed);
      await tasks.update(t.id, title: const Value('edited'));
      expect(await tasks.undoMove(move), isFalse);
      expect((await tasks.find(t.id))!.status, TaskStatus.completed);
    });

    test('refuses when the task is gone', () async {
      final t = await tasks.create(title: 'A');
      final move = await tasks.moveTo(t.id, status: TaskStatus.completed);
      await tasks.bulkDelete({t.id});
      expect(await tasks.undoMove(move), isFalse);
    });

    test('restores a previously completed time exactly', () async {
      final t = await tasks.create(title: 'A');
      await tasks.complete(t.id);
      final before = (await tasks.find(t.id))!;
      final move = await tasks.moveTo(t.id, status: TaskStatus.onHold);
      expect(await tasks.undoMove(move), isTrue);
      final back = (await tasks.find(t.id))!;
      expect(back.status, TaskStatus.completed);
      expect(back.completedAt, before.completedAt);
    });
  });

  group('watchRecentlyClosed', () {
    test('lists closed tasks since the cut-off, newest first', () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      final open = await tasks.create(title: 'open');
      await tasks.complete(a.id);
      await tasks.moveTo(b.id, status: TaskStatus.cancelled);
      final rows = await tasks.watchRecentlyClosed(sinceMillis: 0).first;
      expect({for (final r in rows) r.title}, {'A', 'B'});
      expect(rows.any((r) => r.id == open.id), isFalse);
    });

    test('leaves out older, deleted and archived tasks', () async {
      final old = await tasks.create(title: 'old');
      await tasks.complete(old.id);
      final gone = await tasks.create(title: 'gone');
      await tasks.complete(gone.id);
      await tasks.bulkDelete({gone.id});
      final archived = await tasks.create(title: 'archived');
      await tasks.complete(archived.id);
      await tasks.update(archived.id, isArchived: const Value(true));
      final future = DateTime.now().millisecondsSinceEpoch + 10 * 86400000;
      expect(
          await tasks.watchRecentlyClosed(sinceMillis: future).first, isEmpty);
      final rows = await tasks.watchRecentlyClosed(sinceMillis: 0).first;
      expect(rows.map((r) => r.title), ['old']);
    });

    test('applies the filter and the limit', () async {
      final a = await tasks.create(title: 'Alpha', priority: Priority.high);
      final b = await tasks.create(title: 'Beta', priority: Priority.low);
      await tasks.complete(a.id);
      await tasks.complete(b.id);
      final high = await tasks
          .watchRecentlyClosed(
            sinceMillis: 0,
            filter: const TaskFilter(priorities: {Priority.high}),
          )
          .first;
      expect(high.map((r) => r.title), ['Alpha']);
      final text = await tasks
          .watchRecentlyClosed(
              sinceMillis: 0, filter: const TaskFilter(text: 'bet'))
          .first;
      expect(text.map((r) => r.title), ['Beta']);
      final one =
          await tasks.watchRecentlyClosed(sinceMillis: 0, limit: 1).first;
      expect(one, hasLength(1));
    });

    test('re-emits when a task is completed', () async {
      final t = await tasks.create(title: 'A');
      final emissions = <int>[];
      final sub = tasks
          .watchRecentlyClosed(sinceMillis: 0)
          .listen((rows) => emissions.add(rows.length));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tasks.complete(t.id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(emissions.first, 0);
      expect(emissions.last, 1);
    });
  });

  group('capture category', () {
    test('the coordinator creates the task with its category', () async {
      final bundle = await coordinator.create(
        const TaskDraft(title: 'Draft', category: 'work'),
      );
      expect(bundle.task.category, 'work');
    });

    test('a blank category is stored as none', () async {
      final bundle = await coordinator.create(
        const TaskDraft(title: 'Draft', category: '  '),
      );
      expect(bundle.task.category, isNull);
    });
  });
}
