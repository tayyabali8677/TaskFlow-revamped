/// Adversarial audit: the deterministic `task_tags` id (P2 D5) must hold for
/// rows written after the upgrade, not only for rows the migration renamed.
library;

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late TaskRepository tasks;
  late TagRepository tags;
  late TaskTagRepository taskTags;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    tombstones = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, tombstones);
    tags = TagRepository(db, fixture.sync, tombstones);
    taskTags = TaskTagRepository(db, fixture.sync, tombstones);
  });
  tearDown(() => db.close());

  Future<List<String>> idsOf(String taskId, String tagId) async => [
        for (final r in await db.customSelect(
          'SELECT id FROM task_tags WHERE task_id = ? AND tag_id = ? '
          'ORDER BY id',
          variables: [Variable.withString(taskId), Variable.withString(tagId)],
        ).get())
          r.read<String>('id'),
      ];

  test('add gives the deterministic id, and remove + add reuses the row',
      () async {
    final task = await tasks.create(title: 'T');
    final tag = await tags.create(name: 'x');
    final link = await taskTags.add(taskId: task.id, tagId: tag.id);
    final want = taskTagId(task.id, tag.id).toString();
    expect(link.id, want);

    await taskTags.setTagsForTask(task.id, {});
    await taskTags.setTagsForTask(task.id, {tag.id});
    expect(await idsOf(task.id, tag.id), [want],
        reason: 'one row per pair for ever: re-adding revives it');
    final live = await db.customSelect(
      'SELECT deleted_at FROM task_tags WHERE id = ?',
      variables: [Variable.withString(want)],
    ).getSingle();
    expect(live.read<int?>('deleted_at'), isNull);
  });

  test('a tag merge writes deterministic memberships too', () async {
    final task = await tasks.create(title: 'T');
    final a = await tags.create(name: 'a');
    final b = await tags.create(name: 'b');
    await taskTags.add(taskId: task.id, tagId: a.id);
    await tags.merge(a.id, b.id);
    expect(await idsOf(task.id, b.id), [taskTagId(task.id, b.id).toString()]);
  });
}
