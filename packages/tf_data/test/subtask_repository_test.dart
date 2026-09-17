/// Tests for `lib/src/repository/subtask_repository.dart`.
library;

import 'package:drift/drift.dart' hide isNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late SubtaskRepository repo;
  late String taskId;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    repo = SubtaskRepository(
      fixture.db,
      fixture.sync,
      TombstoneService(fixture.db, fixture.sync),
    );
    taskId = await fixture.insert('tasks', {
      'task_number': 'A-1',
      'title': 'Parent',
      'status': TaskStatus.notStarted.dbValue,
      'priority': Priority.medium.dbValue,
      'position': 0,
    });
  });

  tearDown(() => fixture.db.close());

  test('create stamps the tracking columns, defaults to not done', () async {
    final subtask = await repo.create(taskId: taskId, title: 'Step one');
    expect(subtask.hlc, fixture.sync.lastIssued.toString());
    expect(subtask.done, isFalse);
  });

  test('rejects a blank title', () async {
    expect(
      () => repo.create(taskId: taskId, title: '  '),
      throwsArgumentError,
    );
  });

  test('listForTask returns only that task\'s live subtasks, in order',
      () async {
    final otherTaskId = await fixture.insert('tasks', {
      'task_number': 'A-2',
      'title': 'Other',
      'status': TaskStatus.notStarted.dbValue,
      'priority': Priority.medium.dbValue,
      'position': 0,
    });
    final second =
        await repo.create(taskId: taskId, title: 'Second', position: 2);
    final first =
        await repo.create(taskId: taskId, title: 'First', position: 1);
    final gone = await repo.create(taskId: taskId, title: 'Gone', position: 3);
    await repo.delete(gone.id);
    await repo.create(taskId: otherTaskId, title: 'Elsewhere');

    final result = await repo.listForTask(taskId);

    expect(result.map((r) => r.id), [first.id, second.id]);
  });

  test('update can mark done', () async {
    final subtask = await repo.create(taskId: taskId, title: 'Step one');
    final updated = await repo.update(subtask.id, done: const Value(true));
    expect(updated.done, isTrue);
  });

  test('delete tombstones exactly the one subtask, nothing cascades from it',
      () async {
    final subtask = await repo.create(taskId: taskId, title: 'Step one');
    final counts = await repo.delete(subtask.id);
    expect(counts.byTable, {'subtasks': 1});
  });
}
