/// Tests for `lib/src/repository/task_repository.dart`, written from
/// `docs/specs/04-SYNC-READINESS.md` sections 4.3, 5 and 11 and from the
/// repository's own contract, not from reading its implementation.
library;

import 'package:drift/drift.dart' hide isNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskRepository repo;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    repo = TaskRepository(
      fixture.db,
      fixture.sync,
      TombstoneService(fixture.db, fixture.sync),
    );
  });

  tearDown(() => fixture.db.close());

  group('create', () {
    test('stamps all four tracking columns', () async {
      final task = await repo.create(title: 'Audit the old app');

      expect(task.hlc, fixture.sync.lastIssued.toString());
      expect(task.updatedAt, fixture.clock.millis);
      expect(task.lastDeviceId, fixture.device.toString());
      expect(task.deletedAt, isNull);
    });

    test('rejects a blank title', () async {
      expect(() => repo.create(title: ''), throwsArgumentError);
      expect(() => repo.create(title: '   '), throwsArgumentError);
    });

    test('defaults status to not started and priority to medium', () async {
      final task = await repo.create(title: 'Untitled');
      expect(task.status, TaskStatus.notStarted);
      expect(task.priority, Priority.medium);
    });

    test('honours the fields it is given', () async {
      final due = LocalDate(2026, 4, 1);
      final task = await repo.create(
        title: 'Ship the release',
        notes: 'Coordinate with marketing',
        status: TaskStatus.inProgress,
        priority: Priority.high,
        dueDate: due,
        position: 3,
      );

      expect(task.notes, 'Coordinate with marketing');
      expect(task.status, TaskStatus.inProgress);
      expect(task.priority, Priority.high);
      expect(task.dueDate, due);
      expect(task.position, 3);
    });

    group('task numbering (section 4.3)', () {
      test('allocates sequential numbers sharing one device prefix', () async {
        final a = await repo.create(title: 'One');
        final b = await repo.create(title: 'Two');
        final c = await repo.create(title: 'Three');

        final prefix = a.taskNumber.split('-').first;
        expect(b.taskNumber.split('-').first, prefix);
        expect(c.taskNumber.split('-').first, prefix);

        final numbers = [a, b, c]
            .map((t) => int.parse(t.taskNumber.split('-').last))
            .toList();
        expect(numbers, [numbers[0], numbers[0] + 1, numbers[0] + 2]);
      });

      test('two offline devices never collide, because their prefixes differ',
          () async {
        // Simulates two installs writing to what would, after sync, become
        // one merged table: two Fixtures sharing nothing, each allocating
        // its own next number with no coordination between them.
        // Random device ids collide on the prefix about 1 time in 64, so pick
        // a second device whose prefix differs. The collision itself is the
        // known gap in the skipped test below.
        String prefixOf(DeviceId id) =>
            id.hlcDiscriminator.substring(0, 2).toUpperCase();
        var otherDevice = DeviceId.generate();
        while (prefixOf(otherDevice) == prefixOf(fixture.device)) {
          otherDevice = DeviceId.generate();
        }
        final other = Fixture(fixture.db, device: otherDevice);
        final otherRepo = TaskRepository(
          other.db,
          other.sync,
          TombstoneService(other.db, other.sync),
        );

        final mine = await repo.create(title: 'Mine');
        final theirs = await otherRepo.create(title: 'Theirs');

        expect(mine.taskNumber, isNot(theirs.taskNumber));
        expect(
          mine.taskNumber.split('-').first,
          isNot(theirs.taskNumber.split('-').first),
        );
      });

      test(
        'two devices whose prefixes collide still get different numbers',
        () async {
          // Two separate installs, each with its own database, whose device
          // ids share a prefix: both issue number 1 under the same prefix.
          final other = Fixture(openTestDatabase(), device: fixture.device);
          addTearDown(other.db.close);
          await other.installDevice();
          final otherRepo = TaskRepository(
            other.db,
            other.sync,
            TombstoneService(other.db, other.sync),
          );

          final mine = await repo.create(title: 'Mine');
          final theirs = await otherRepo.create(title: 'Theirs');

          expect(mine.taskNumber, isNot(theirs.taskNumber));
        },
        skip: 'Known gap, resolved in P2: a device prefix is 6 random bits '
            '(64 values), so two real devices collide about 1 time in 64 and '
            'can issue the same number. See docs/handoff/DECISIONS.md '
            '"Task number prefix collisions".',
      );

      test('numbering resumes correctly after tasks already exist', () async {
        final first = await repo.create(title: 'First');
        final firstN = int.parse(first.taskNumber.split('-').last);

        final second = await repo.create(title: 'Second');
        expect(
          int.parse(second.taskNumber.split('-').last),
          firstN + 1,
        );
      });
    });
  });

  group('find', () {
    test('returns null for a task that was never created', () async {
      expect(await repo.find(Uuid.v7().toString()), isNull);
    });

    test('returns null for a tombstoned task', () async {
      final task = await repo.create(title: 'Temporary');
      await repo.delete(task.id);

      expect(await repo.find(task.id), isNull);
    });
  });

  group('listForProject', () {
    test('null returns tasks with no project, not every task', () async {
      final projectId = await fixture.insert('projects', {
        'name': 'Rewrite',
        'position': 0,
        'archived': 0,
      });
      await repo.create(title: 'Has a project', projectId: projectId);
      final orphan = await repo.create(title: 'No project');

      final result = await repo.listForProject(null);

      expect(result.map((t) => t.id), [orphan.id]);
    });

    test('a project id returns only that project\'s tasks, in position order',
        () async {
      final projectId = await fixture.insert('projects', {
        'name': 'Rewrite',
        'position': 0,
        'archived': 0,
      });
      final other = await fixture.insert('projects', {
        'name': 'Other',
        'position': 1,
        'archived': 0,
      });
      final second = await repo.create(
        title: 'Second',
        projectId: projectId,
        position: 2,
      );
      final first = await repo.create(
        title: 'First',
        projectId: projectId,
        position: 1,
      );
      await repo.create(title: 'Elsewhere', projectId: other);

      final result = await repo.listForProject(projectId);

      expect(result.map((t) => t.id), [first.id, second.id]);
    });

    test('excludes tombstoned tasks', () async {
      final projectId = await fixture.insert('projects', {
        'name': 'Rewrite',
        'position': 0,
        'archived': 0,
      });
      final kept = await repo.create(title: 'Kept', projectId: projectId);
      final gone = await repo.create(title: 'Gone', projectId: projectId);
      await repo.delete(gone.id);

      final result = await repo.listForProject(projectId);

      expect(result.map((t) => t.id), [kept.id]);
    });
  });

  group('update', () {
    test('re-stamps the tracking columns and advances the clock', () async {
      final task = await repo.create(title: 'Original');
      final hlcBefore = Hlc.parse(task.hlc);

      fixture.clock.advance(const Duration(minutes: 5));
      final updated = await repo.update(task.id, title: const Value('Edited'));

      expect(Hlc.parse(updated.hlc) > hlcBefore, isTrue);
      expect(updated.updatedAt, fixture.clock.millis);
      expect(updated.lastDeviceId, fixture.device.toString());
    });

    test('changes only the fields provided, leaving the rest intact', () async {
      final task = await repo.create(
        title: 'Original',
        notes: 'Keep me',
        priority: Priority.high,
      );

      final updated = await repo.update(task.id, title: const Value('Renamed'));

      expect(updated.title, 'Renamed');
      expect(updated.notes, 'Keep me');
      expect(updated.priority, Priority.high);
    });

    test('an explicit null clears a nullable field, absent leaves it',
        () async {
      final task = await repo.create(title: 'Original', notes: 'Some notes');

      final untouched = await repo.update(task.id, title: const Value('T2'));
      expect(untouched.notes, 'Some notes');

      final cleared = await repo.update(task.id, notes: const Value(null));
      expect(cleared.notes, isNull);
    });

    test('rejects a blank title the same way create does', () async {
      final task = await repo.create(title: 'Original');
      expect(
        () => repo.update(task.id, title: const Value('   ')),
        throwsArgumentError,
      );
    });

    test('throws for a task that does not exist', () async {
      expect(
        () => repo.update(Uuid.v7().toString(), title: const Value('X')),
        throwsStateError,
      );
    });

    test('throws for a tombstoned task rather than reviving it', () async {
      final task = await repo.create(title: 'Original');
      await repo.delete(task.id);

      expect(
        () => repo.update(task.id, title: const Value('Revived?')),
        throwsStateError,
      );
      expect(await repo.find(task.id), isNull);
    });
  });

  group('delete', () {
    test('soft-deletes through TombstoneService, never a hard delete',
        () async {
      final task = await repo.create(title: 'Goes away');

      final counts = await repo.delete(task.id);

      expect(counts.byTable['tasks'], 1);
      expect(await fixture.exists('tasks', task.id), isTrue);
      expect(await fixture.isLive('tasks', task.id), isFalse);
    });

    test('cascades to subtasks, per the declared dependency graph', () async {
      final task = await repo.create(title: 'Parent');
      final subtaskId = await fixture.insert('subtasks', {
        'task_id': task.id,
        'title': 'Child',
        'done': 0,
        'position': 0,
      });

      await repo.delete(task.id);

      expect(await fixture.isLive('subtasks', subtaskId), isFalse);
    });
  });

  group('watch', () {
    final today = LocalDate(2026, 11, 1);

    // Drift streams deliver on timers, so poll the latest emission instead of
    // assuming a single event-queue turn.
    Future<void> until<T>(List<T> seen, bool Function(T latest) ok) async {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (seen.isEmpty || !ok(seen.last)) {
        if (DateTime.now().isAfter(deadline)) {
          fail('stream never reached the expected state; saw $seen');
        }
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    test('watchDueOrOverdue emits now and again after a write', () async {
      final first = await repo.create(title: 'one', dueDate: today);
      final seen = <List<String>>[];
      final sub = repo
          .watchDueOrOverdue(today)
          .listen((rows) => seen.add(rows.map((r) => r.id).toList()));
      addTearDown(sub.cancel);

      await until(seen, (l) => l.length == 1);
      expect(seen.last, [first.id]);

      final second = await repo.create(title: 'two', dueDate: today);
      await until(seen, (l) => l.length == 2);
      expect(seen.last, unorderedEquals([first.id, second.id]));

      await repo.setStatus(first.id, TaskStatus.completed);
      await until(seen, (l) => l.length == 1 && l.single == second.id);

      await repo.delete(second.id);
      await until(seen, (l) => l.isEmpty);
    });

    test('watchDueOrOverdue matches listDueOrOverdue ordering', () async {
      await repo.create(
        title: 'late',
        dueDate: LocalDate(2026, 10, 1),
        priority: Priority.low,
      );
      await repo.create(title: 'hi', dueDate: today, priority: Priority.high);
      await repo.create(title: 'lo', dueDate: today, priority: Priority.low);

      final watched = await repo.watchDueOrOverdue(today).first;
      final listed = await repo.listDueOrOverdue(today);

      expect(watched.map((r) => r.id), listed.map((r) => r.id));
    });

    test('watchCompletedSince counts only recent, due, live completions',
        () async {
      final since = fixture.clock.millis;
      final done = await repo.create(title: 'done', dueDate: today);
      await repo.setStatus(done.id, TaskStatus.completed);
      final future = await repo.create(
        title: 'future done',
        dueDate: LocalDate(2026, 11, 9),
      );
      await repo.setStatus(future.id, TaskStatus.completed);
      final gone = await repo.create(title: 'gone', dueDate: today);
      await repo.setStatus(gone.id, TaskStatus.completed);
      await repo.delete(gone.id);
      await repo.create(title: 'open', dueDate: today);

      expect(
        await repo
            .watchCompletedSince(dueOnOrBefore: today, sinceMillis: since)
            .first,
        1,
      );
      expect(
        await repo
            .watchCompletedSince(
              dueOnOrBefore: today,
              sinceMillis: fixture.clock.millis + 1,
            )
            .first,
        0,
      );
    });

    test('watchHasAnyTask ignores tombstones and tracks creation', () async {
      final seen = <bool>[];
      final sub = repo.watchHasAnyTask().listen(seen.add);
      addTearDown(sub.cancel);
      await until(seen, (v) => !v);

      final task = await repo.create(title: 'first');
      await until(seen, (v) => v);

      await repo.delete(task.id);
      await until(seen, (v) => !v);
    });
  });

  group('listDueOrOverdue', () {
    final today = LocalDate(2026, 11, 1);

    test('includes overdue and due-today, excludes future and undated',
        () async {
      final overdue = await repo.create(
        title: 'overdue',
        dueDate: LocalDate(2026, 10, 31),
      );
      final dueToday = await repo.create(title: 'today', dueDate: today);
      await repo.create(title: 'tomorrow', dueDate: LocalDate(2026, 11, 2));
      await repo.create(title: 'no date');

      final result = await repo.listDueOrOverdue(today);

      expect(
        result.map((t) => t.id),
        unorderedEquals([overdue.id, dueToday.id]),
      );
    });

    test('excludes completed and cancelled', () async {
      final open = await repo.create(title: 'open', dueDate: today);
      await repo.create(
        title: 'done',
        dueDate: today,
        status: TaskStatus.completed,
      );
      await repo.create(
        title: 'cancelled',
        dueDate: today,
        status: TaskStatus.cancelled,
      );
      final held = await repo.create(
        title: 'on hold',
        dueDate: today,
        status: TaskStatus.onHold,
      );

      final result = await repo.listDueOrOverdue(today);

      expect(result.map((t) => t.id), unorderedEquals([open.id, held.id]));
    });

    test('excludes tombstoned tasks', () async {
      final gone = await repo.create(title: 'gone', dueDate: today);
      final kept = await repo.create(title: 'kept', dueDate: today);
      await repo.delete(gone.id);

      final result = await repo.listDueOrOverdue(today);

      expect(result.map((t) => t.id), [kept.id]);
    });

    test('orders by due date, then priority rank, then position', () async {
      final b = await repo.create(
        title: 'b: today, high',
        dueDate: today,
        priority: Priority.high,
        position: 5,
      );
      final a = await repo.create(
        title: 'a: older',
        dueDate: LocalDate(2026, 10, 1),
        priority: Priority.veryLow,
      );
      final c = await repo.create(
        title: 'c: today, medium, pos 1',
        dueDate: today,
        priority: Priority.medium,
        position: 1,
      );
      final d = await repo.create(
        title: 'd: today, medium, pos 2',
        dueDate: today,
        priority: Priority.medium,
        position: 2,
      );

      final result = await repo.listDueOrOverdue(today);

      expect(result.map((t) => t.id), [a.id, b.id, c.id, d.id]);
    });

    test('compares calendar dates across month and year boundaries', () async {
      final dec = await repo.create(
        title: 'december',
        dueDate: LocalDate(2025, 12, 31),
      );
      await repo.create(title: 'next year', dueDate: LocalDate(2027, 1, 1));

      final result = await repo.listDueOrOverdue(LocalDate(2026, 1, 1));

      expect(result.map((t) => t.id), [dec.id]);
    });
  });

  group('setStatus', () {
    test('completing sets completedAt to now, reopening clears it', () async {
      final task = await repo.create(title: 'Do it');

      final done = await repo.setStatus(task.id, TaskStatus.completed);
      expect(done.status, TaskStatus.completed);
      expect(done.completedAt, fixture.clock.millis);

      final reopened = await repo.setStatus(task.id, TaskStatus.inProgress);
      expect(reopened.status, TaskStatus.inProgress);
      expect(reopened.completedAt, isNull);
    });

    test('throws for a missing task', () async {
      expect(
        () => repo.setStatus(Uuid.v7().toString(), TaskStatus.completed),
        throwsStateError,
      );
    });
  });
}
