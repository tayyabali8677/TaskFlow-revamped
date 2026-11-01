/// Tests for setTagsForTask and subtask reorder/toggle/progress.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';
import 'support/org_helpers.dart';

void main() {
  late Fixture f;
  late TaskTagRepository links;
  late TagRepository tags;
  late SubtaskRepository subtasks;
  late String task;

  setUp(() async {
    f = Fixture(openTestDatabase());
    await f.installDevice();
    links = TaskTagRepository(f.db, f.sync, tombstonesFor(f));
    tags = TagRepository(f.db, f.sync, tombstonesFor(f));
    subtasks = SubtaskRepository(f.db, f.sync, tombstonesFor(f));
    task = await insertTask(f);
  });
  tearDown(() => f.db.close());

  group('setTagsForTask', () {
    test('writes only the diff and leaves unchanged memberships alone',
        () async {
      final a = (await tags.create(name: 'a')).id;
      final b = (await tags.create(name: 'b')).id;
      final c = (await tags.create(name: 'c')).id;
      final keep = await links.add(taskId: task, tagId: a);
      await links.add(taskId: task, tagId: b);

      final result = await links.setTagsForTask(task, {a, c});

      expect(result.added, 1);
      expect(result.removed, 1);
      expect(result.unchanged, 1);
      expect((await links.tagIdsForTask(task))..sort(), [a, c]..sort());
      final kept = (await links.find(keep.id))!;
      expect(kept.hlc, keep.hlc, reason: 'untouched row keeps its clock');
    });

    test('is idempotent and a same-set call writes nothing', () async {
      final a = (await tags.create(name: 'a')).id;
      await links.setTagsForTask(task, {a});
      final before = f.sync.lastIssued;
      final r = await links.setTagsForTask(task, {a});
      expect(r.changed, isFalse);
      expect(f.sync.lastIssued, before);
    });

    test('empty set removes everything; tags and task survive', () async {
      final a = (await tags.create(name: 'a')).id;
      final b = (await tags.create(name: 'b')).id;
      await links.setTagsForTask(task, {a, b});
      final r = await links.setTagsForTask(task, {});
      expect(r.removed, 2);
      expect(await links.tagIdsForTask(task), isEmpty);
      expect(await f.isLive('tags', a), isTrue);
      expect(await f.isLive('tasks', task), isTrue);
    });

    test('re-adding after removal makes a fresh live row, no duplicates',
        () async {
      final a = (await tags.create(name: 'a')).id;
      await links.setTagsForTask(task, {a});
      await links.setTagsForTask(task, {});
      await links.setTagsForTask(task, {a});
      expect(await links.tagIdsForTask(task), [a]);
    });

    test('validates inputs before writing anything', () async {
      final a = (await tags.create(name: 'a')).id;
      final dead = (await tags.create(name: 'dead')).id;
      await tags.delete(dead);
      await expectLater(
        links.setTagsForTask(task, {a, dead}),
        throwsArgumentError,
      );
      expect(await links.tagIdsForTask(task), isEmpty);
      await expectLater(links.setTagsForTask('nope', {a}), throwsArgumentError);
    });

    test('watchTagsForTask re-emits on add and on soft delete', () async {
      final a = (await tags.create(name: 'a')).id;
      final seen = <List<String>>[];
      final sub = links
          .watchTagsForTask(task)
          .listen((r) => seen.add([for (final t in r) t.name]));
      await pumpEventQueue();
      await links.setTagsForTask(task, {a});
      await pumpEventQueue();
      await tags.delete(a);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [
        <String>[],
        ['a'],
        <String>[]
      ]);
    });
  });

  group('subtasks', () {
    test('toggle flips done and back', () async {
      final s = await subtasks.create(taskId: task, title: 's');
      expect((await subtasks.toggle(s.id)).done, isTrue);
      expect((await subtasks.toggle(s.id)).done, isFalse);
      await expectLater(subtasks.toggle('nope'), throwsStateError);
    });

    test('reorder applies the order, skips unchanged rows, validates',
        () async {
      final a = await subtasks.create(taskId: task, title: 'a', position: 0);
      final b = await subtasks.create(taskId: task, title: 'b', position: 1);
      final c = await subtasks.create(taskId: task, title: 'c', position: 2);

      await subtasks.reorder(task, [c.id, a.id, b.id]);
      expect((await subtasks.listForTask(task)).map((s) => s.id),
          [c.id, a.id, b.id]);

      final hlc = (await subtasks.find(c.id))!.hlc;
      await subtasks.reorder(task, [c.id, a.id, b.id]);
      expect((await subtasks.find(c.id))!.hlc, hlc);

      final otherTask = await insertTask(f);
      final foreign = await subtasks.create(taskId: otherTask, title: 'f');
      await expectLater(
        subtasks.reorder(task, [foreign.id]),
        throwsArgumentError,
      );
      await expectLater(
        subtasks.reorder(task, [a.id, a.id]),
        throwsArgumentError,
      );
    });

    test('progress counts live subtasks only and is reactive', () async {
      final a = await subtasks.create(taskId: task, title: 'a');
      final b = await subtasks.create(taskId: task, title: 'b');
      final gone = await subtasks.create(taskId: task, title: 'gone');
      await subtasks.toggle(a.id);
      await subtasks.toggle(gone.id);
      await subtasks.delete(gone.id);

      expect(await subtasks.progress(task),
          const SubtaskProgress(done: 1, total: 2));
      expect((await subtasks.progress(task)).fraction, 0.5);
      expect(
        await subtasks.progress(await insertTask(f)),
        const SubtaskProgress(done: 0, total: 0),
      );

      final seen = <SubtaskProgress>[];
      final sub = subtasks.watchProgress(task).listen(seen.add);
      await pumpEventQueue();
      await subtasks.toggle(b.id);
      await pumpEventQueue();
      await subtasks.delete(b.id);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [
        const SubtaskProgress(done: 1, total: 2),
        const SubtaskProgress(done: 2, total: 2),
        const SubtaskProgress(done: 1, total: 1),
      ]);

      final bulk = await subtasks.progressForTasks([task, 'x']);
      expect(bulk, {task: const SubtaskProgress(done: 1, total: 1)});
    });

    test('watchForTask re-emits on soft delete', () async {
      final a = await subtasks.create(taskId: task, title: 'a');
      final seen = <int>[];
      final sub = subtasks.watchForTask(task).listen((l) => seen.add(l.length));
      await pumpEventQueue();
      await subtasks.delete(a.id);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [1, 0]);
    });
  });
}
