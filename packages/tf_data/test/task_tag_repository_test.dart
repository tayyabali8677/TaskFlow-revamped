/// Tests for `lib/src/repository/task_tag_repository.dart`.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskTagRepository repo;
  late String taskId;
  late String tagId;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    repo = TaskTagRepository(
      fixture.db,
      fixture.sync,
      TombstoneService(fixture.db, fixture.sync),
    );
    taskId = await fixture.insert('tasks', {
      'task_number': 'A-1',
      'title': 'A task',
      'status': TaskStatus.notStarted.dbValue,
      'priority': Priority.medium.dbValue,
      'position': 0,
    });
    tagId = await fixture.insert('tags', {'name': 'urgent'});
  });

  tearDown(() => fixture.db.close());

  test('add stamps the tracking columns and links the pair', () async {
    final link = await repo.add(taskId: taskId, tagId: tagId);
    expect(link.hlc, fixture.sync.lastIssued.toString());
    expect(link.taskId, taskId);
    expect(link.tagId, tagId);
  });

  test(
      'adding an already-tagged pair returns the existing row, not a duplicate',
      () async {
    final first = await repo.add(taskId: taskId, tagId: tagId);
    final second = await repo.add(taskId: taskId, tagId: tagId);
    expect(second.id, first.id);
    expect(await repo.tagIdsForTask(taskId), [tagId]);
  });

  test('remove tombstones the membership row, not the task or the tag',
      () async {
    await repo.add(taskId: taskId, tagId: tagId);
    await repo.remove(taskId: taskId, tagId: tagId);

    expect(await repo.tagIdsForTask(taskId), isEmpty);
    expect(await fixture.isLive('tasks', taskId), isTrue);
    expect(await fixture.isLive('tags', tagId), isTrue);
  });

  test('removing a pair that was never tagged is a no-op, not an error',
      () async {
    await repo.remove(taskId: taskId, tagId: tagId);
    expect(await repo.tagIdsForTask(taskId), isEmpty);
  });

  test('after remove, adding the same pair again revives the one pair row',
      () async {
    final first = await repo.add(taskId: taskId, tagId: tagId);
    await repo.remove(taskId: taskId, tagId: tagId);
    final second = await repo.add(taskId: taskId, tagId: tagId);

    // P2 D5: the id is per pair, so the tombstone is revived, not duplicated.
    expect(second.id, first.id);
    expect(second.deletedAt, isNull);
    expect(await repo.tagIdsForTask(taskId), [tagId]);
  });

  test('tagIdsForTask and taskIdsForTag are each other\'s inverse', () async {
    final otherTag = await fixture.insert('tags', {'name': 'later'});
    await repo.add(taskId: taskId, tagId: tagId);
    await repo.add(taskId: taskId, tagId: otherTag);

    expect(
      (await repo.tagIdsForTask(taskId))..sort(),
      [tagId, otherTag]..sort(),
    );
    expect(await repo.taskIdsForTag(tagId), [taskId]);
  });
}
