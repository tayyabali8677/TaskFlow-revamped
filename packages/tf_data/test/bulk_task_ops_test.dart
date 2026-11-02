/// Tests for the P1-T09/T14 additions: bulk delete and restore, bulk restore of
/// field values, bulk tag change, the all-tags stream, and tombstone restore.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TaskRepository tasks;
  late TaskTagRepository links;
  late TagRepository tags;
  late SubtaskRepository subtasks;

  setUp(() async {
    db = openTestDatabase();
    fixture = Fixture(db);
    await fixture.installDevice();
    final tomb = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, tomb);
    links = TaskTagRepository(db, fixture.sync, tomb);
    tags = TagRepository(db, fixture.sync, tomb);
    subtasks = SubtaskRepository(db, fixture.sync, tomb);
  });
  tearDown(() => db.close());

  Future<void> failOnUpdateOf(String id) => db.customStatement(
        "CREATE TRIGGER boom BEFORE UPDATE ON tasks WHEN NEW.id = '$id' "
        "BEGIN SELECT RAISE(ABORT, 'injected'); END",
      );

  group('bulkDelete and restoreDeleted', () {
    test('deletes every task with its subtasks and restore brings them back',
        () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      await subtasks.create(taskId: a.id, title: 'sub');
      final counts = await tasks.bulkDeleteCounts({a.id, b.id});
      expect(counts.byTable['tasks'], 2);
      expect(counts.byTable['subtasks'], 1);

      final result = await tasks.bulkDelete({a.id, b.id});
      expect(result.isComplete, isTrue);
      expect(result.updated, hasLength(2));
      expect(await tasks.find(a.id), isNull);
      expect(await subtasks.watchForTask(a.id).first, isEmpty);

      await tasks.restoreDeleted(result.deleteHlcs);
      expect(await tasks.find(a.id), isNotNull);
      expect(await tasks.find(b.id), isNotNull);
      expect(await subtasks.watchForTask(a.id).first, hasLength(1));
    });

    test('restore leaves a subtask that was deleted earlier on its own',
        () async {
      final a = await tasks.create(title: 'A');
      final keep = await subtasks.create(taskId: a.id, title: 'keep');
      final gone = await subtasks.create(taskId: a.id, title: 'gone');
      await TombstoneService(db, fixture.sync).softDelete('subtasks', gone.id);
      fixture.clock.advance(const Duration(seconds: 5));
      final del = await tasks.bulkDelete({a.id});
      fixture.clock.advance(const Duration(seconds: 5));
      await tasks.restoreDeleted(del.deleteHlcs);
      final live = await subtasks.watchForTask(a.id).first;
      expect([for (final s in live) s.id], [keep.id]);
    });

    test('restore is refused, all or nothing, when a task changed since',
        () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      final del = await tasks.bulkDelete({a.id, b.id});
      expect(del.deleteHlcs.keys.toSet(), {a.id, b.id});
      await expectLater(
        tasks.restoreDeleted({
          a.id: del.deleteHlcs[a.id]!,
          b.id: 'not-the-delete-stamp',
        }),
        throwsA(isA<RestoreRefused>()),
      );
      expect(await tasks.find(a.id), isNull);
      expect(await tasks.find(b.id), isNull);
    });

    test('an unknown id is reported and the rest still deleted', () async {
      final a = await tasks.create(title: 'A');
      final result = await tasks.bulkDelete({a.id, 'nope'});
      expect(result.updated, [a.id]);
      expect(result.failed.single.reason, BulkFailureReason.notFound);
    });

    test('a failing write rolls the whole batch back', () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      final result = await tasks.bulkDelete(
        {a.id, b.id},
        onBeforeWrite: (id) {
          if (id == b.id) throw StateError('injected');
        },
      );
      expect(result.updated, isEmpty);
      expect(result.failed, hasLength(2));
      expect(
        result.failed.every((f) => f.reason == BulkFailureReason.rolledBack),
        isTrue,
      );
      expect(await tasks.find(a.id), isNotNull);
      expect(await tasks.find(b.id), isNotNull);
    });
  });

  group('bulkRestore', () {
    test('puts each task back to its own previous values', () async {
      final a = await tasks.create(title: 'A', priority: Priority.low);
      final b = await tasks.create(title: 'B', priority: Priority.high);
      await tasks.bulkUpdate(
        {a.id, b.id},
        const TaskPatch(priority: Value(Priority.veryHigh)),
      );
      final result = await tasks.bulkRestore({
        a.id: const TaskPatch(priority: Value(Priority.low)),
        b.id: const TaskPatch(priority: Value(Priority.high)),
      });
      expect(result.isComplete, isTrue);
      expect((await tasks.find(a.id))!.priority, Priority.low);
      expect((await tasks.find(b.id))!.priority, Priority.high);
    });

    test('is all or nothing when one write fails', () async {
      final a = await tasks.create(title: 'A', priority: Priority.low);
      final b = await tasks.create(title: 'B', priority: Priority.low);
      await failOnUpdateOf(b.id);
      final result = await tasks.bulkRestore({
        a.id: const TaskPatch(priority: Value(Priority.high)),
        b.id: const TaskPatch(priority: Value(Priority.high)),
      });
      expect(result.updated, isEmpty);
      expect((await tasks.find(a.id))!.priority, Priority.low);
    });
  });

  group('guarded per-row undo', () {
    test('bulkUpdate returns previous rows and stamps from inside the write',
        () async {
      final a = await tasks.create(title: 'A', priority: Priority.low);
      final b = await tasks.create(title: 'B', priority: Priority.high);
      final r = await tasks.bulkUpdate(
        {a.id, b.id},
        const TaskPatch(priority: Value(Priority.veryHigh)),
        onBeforeWrite: (_) {},
      );
      expect(r.previous[a.id]!.priority, Priority.low);
      expect(r.previous[b.id]!.priority, Priority.high);
      expect(r.hlcs[a.id], (await tasks.find(a.id))!.hlc);
      expect(r.hlcs[b.id], (await tasks.find(b.id))!.hlc);
    });

    test('bulkRestore with expectedHlcs reverts matching rows, skips changed',
        () async {
      final a = await tasks.create(title: 'A', priority: Priority.low);
      final b = await tasks.create(title: 'B', priority: Priority.low);
      final c = await tasks.create(title: 'C', priority: Priority.low);
      final r = await tasks.bulkUpdate(
        {a.id, b.id, c.id},
        const TaskPatch(priority: Value(Priority.high)),
      );
      fixture.clock.advance(const Duration(seconds: 1));
      await tasks.update(b.id, priority: const Value(Priority.veryHigh));
      final undo = await tasks.bulkRestore(
        {
          for (final id in r.updated)
            id: const TaskPatch(priority: Value(Priority.low)),
        },
        expectedHlcs: r.hlcs,
      );
      expect(undo.updated, unorderedEquals([a.id, c.id]));
      expect(undo.skipped, [b.id]);
      expect((await tasks.find(a.id))!.priority, Priority.low);
      expect((await tasks.find(c.id))!.priority, Priority.low);
      expect((await tasks.find(b.id))!.priority, Priority.veryHigh);
    });

    test('bulkRestore skips a row deleted since', () async {
      final a = await tasks.create(title: 'A', priority: Priority.low);
      final r = await tasks.bulkUpdate(
        {a.id},
        const TaskPatch(priority: Value(Priority.high)),
      );
      await tasks.delete(a.id);
      final undo = await tasks.bulkRestore(
        {a.id: const TaskPatch(priority: Value(Priority.low))},
        expectedHlcs: r.hlcs,
      );
      expect(undo.updated, isEmpty);
      expect(undo.skipped, [a.id]);
    });

    test('restoreDeletedEach revives matching rows, skips the changed one',
        () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      final c = await tasks.create(title: 'C');
      await subtasks.create(taskId: a.id, title: 'sub');
      final del = await tasks.bulkDelete({a.id, b.id, c.id});
      // b is restored and deleted again elsewhere: its root stamp moved.
      fixture.clock.advance(const Duration(seconds: 1));
      await tasks.restoreDeleted({b.id: del.deleteHlcs[b.id]!});
      fixture.clock.advance(const Duration(seconds: 1));
      await tasks.delete(b.id);

      final r = await tasks.restoreDeletedEach(del.deleteHlcs);
      expect(r.updated, unorderedEquals([a.id, c.id]));
      expect(r.skipped, [b.id]);
      expect(await tasks.find(a.id), isNotNull);
      expect(await tasks.find(c.id), isNotNull);
      expect(await tasks.find(b.id), isNull);
      expect(await subtasks.watchForTask(a.id).first, hasLength(1));
    });

    test('a second restoreDeletedEach changes nothing and skips everything',
        () async {
      final a = await tasks.create(title: 'A');
      final del = await tasks.bulkDelete({a.id});
      await tasks.restoreDeletedEach(del.deleteHlcs);
      final before = await tasks.find(a.id);
      final again = await tasks.restoreDeletedEach(del.deleteHlcs);
      expect(again.updated, isEmpty);
      expect(again.skipped, [a.id]);
      expect(await tasks.find(a.id), before);
    });

    test('restoreTagsGuarded reverts matching tasks, skips an edited one',
        () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      final t = await tags.create(name: 'x');
      final u = await tags.create(name: 'y');
      await links.bulkChangeTag({a.id, b.id}, t.id, add: true);
      await links.add(taskId: b.id, tagId: u.id);
      final r = await links.restoreTagsGuarded(
        {a.id: <String>{}, b.id: <String>{}},
        {
          a.id: {t.id},
          b.id: {t.id}
        },
      );
      expect(r.updated, [a.id]);
      expect(r.skipped, [b.id]);
      expect(await links.tagIdsForTask(a.id), isEmpty);
      expect(await links.tagIdsForTask(b.id), unorderedEquals([t.id, u.id]));
    });
  });

  group('bulkUpdate failure leaves rows identical', () {
    for (final which in ['second', 'last']) {
      test('injected at the $which id', () async {
        final rows = [
          for (final t in ['A', 'B', 'C', 'D']) await tasks.create(title: t),
        ];
        final ids = {for (final r in rows) r.id};
        final order = ids.toList()..sort();
        final failAt = which == 'second' ? order[1] : order.last;
        final before = {for (final id in ids) id: await tasks.find(id)};
        fixture.clock.advance(const Duration(seconds: 3));
        final r = await tasks.bulkUpdate(
          ids,
          const TaskPatch(priority: Value(Priority.high)),
          onBeforeWrite: (id) {
            if (id == failAt) throw StateError('injected');
          },
        );
        expect(r.updated, isEmpty);
        expect(r.failed, hasLength(4));
        for (final id in ids) {
          final now = (await tasks.find(id))!;
          expect(now, before[id]);
          expect(now.hlc, before[id]!.hlc);
          expect(now.updatedAt, before[id]!.updatedAt);
        }
      });
    }
  });

  group('bulkUpdate expectedHlcs', () {
    test('writes when the hlc still matches and returns the new stamp',
        () async {
      final a = await tasks.create(title: 'A');
      final r = await tasks.bulkUpdate(
        {a.id},
        const TaskPatch(notes: PatchValue('n')),
        expectedHlcs: {a.id: a.hlc},
      );
      expect(r.isComplete, isTrue);
      expect((await tasks.find(a.id))!.notes, 'n');
      expect((await tasks.find(a.id))!.hlc, r.hlcs[a.id]);
    });

    test('throws TaskChangedElsewhere and writes nothing on a mismatch',
        () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      final moved = await tasks.update(b.id, title: const Value('B2'));
      await expectLater(
        tasks.bulkUpdate(
          {a.id, b.id},
          const TaskPatch(notes: PatchValue('mine')),
          expectedHlcs: {a.id: a.hlc, b.id: b.hlc},
        ),
        throwsA(
          isA<TaskChangedElsewhere>()
              .having((e) => e.id, 'id', b.id)
              .having((e) => e.actualHlc, 'actual', moved.hlc),
        ),
      );
      // The earlier id in the batch was rolled back too.
      expect((await tasks.find(a.id))!.notes, isNull);
      expect((await tasks.find(b.id))!.notes, isNull);
      expect((await tasks.find(b.id))!.title, 'B2');
    });

    test('an edit racing in before the transaction is caught', () async {
      final a = await tasks.create(title: 'A');
      tasks.debugBeforeBulkUpdate = () async {
        await tasks.update(a.id, notes: const Value('theirs'));
      };
      await expectLater(
        tasks.bulkUpdate(
          {a.id},
          const TaskPatch(notes: PatchValue('mine')),
          expectedHlcs: {a.id: a.hlc},
        ),
        throwsA(isA<TaskChangedElsewhere>()),
      );
      expect((await tasks.find(a.id))!.notes, 'theirs');
    });

    test('a deleted task is still reported as notFound', () async {
      final a = await tasks.create(title: 'A');
      await tasks.delete(a.id);
      final r = await tasks.bulkUpdate(
        {a.id},
        const TaskPatch(notes: PatchValue('x')),
        expectedHlcs: {a.id: a.hlc},
      );
      expect(r.updated, isEmpty);
      expect(r.failed.single.reason, BulkFailureReason.notFound);
    });
  });

  group('tags in bulk', () {
    test('add and remove one tag across tasks, writing only differences',
        () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      final t = await tags.create(name: 'urgent');
      await links.add(taskId: a.id, tagId: t.id);

      final added = await links.bulkChangeTag({a.id, b.id}, t.id, add: true);
      expect(added.isComplete, isTrue);
      expect(await links.taskIdsForTag(t.id), unorderedEquals([a.id, b.id]));

      final removed = await links.bulkChangeTag({a.id, b.id}, t.id, add: false);
      expect(removed.updated, hasLength(2));
      expect(await links.taskIdsForTag(t.id), isEmpty);
    });

    test('an unknown tag fails every id and writes nothing', () async {
      final a = await tasks.create(title: 'A');
      final result = await links.bulkChangeTag({a.id}, 'missing', add: true);
      expect(result.updated, isEmpty);
      expect(result.failed.single.reason, BulkFailureReason.rolledBack);
    });

    test('restoreTags undoes a change in one transaction', () async {
      final a = await tasks.create(title: 'A');
      final t = await tags.create(name: 'x');
      await links.bulkChangeTag({a.id}, t.id, add: true);
      await links.restoreTags({a.id: <String>{}});
      expect(await links.tagIdsForTask(a.id), isEmpty);
    });

    test('watchTagsByTask maps tasks to alphabetical live tags', () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      final z = await tags.create(name: 'zeta');
      final y = await tags.create(name: 'alpha');
      await links.add(taskId: a.id, tagId: z.id);
      await links.add(taskId: a.id, tagId: y.id);
      final map = await links.watchTagsByTask().first;
      expect([for (final t in map[a.id]!) t.name], ['alpha', 'zeta']);
      expect(map.containsKey(b.id), isFalse);
    });
  });
}
