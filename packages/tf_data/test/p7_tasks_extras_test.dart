/// Schema step A (P7-T05): custom fields, assignees, votes, relations, sprints
/// and story points, on real SQLite.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late TaskRepository tasks;
  late CustomFieldRepository fields;
  late AssigneeRepository people;
  late VoteRepository votes;
  late TaskRelationRepository relations;
  late SprintRepository sprints;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    tombstones = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, tombstones);
    fields = CustomFieldRepository(db, fixture.sync, tombstones);
    people = AssigneeRepository(db, fixture.sync, tombstones);
    votes = VoteRepository(db, fixture.sync, tombstones);
    relations = TaskRelationRepository(db, fixture.sync, tombstones);
    sprints = SprintRepository(db, fixture.sync, tombstones);
  });

  tearDown(() => db.close());

  Future<String> task([String title = 'T']) async =>
      (await tasks.create(title: title)).id;

  Future<int> clockCount(String table, String id) async =>
      (await db.customSelect(
              'SELECT COUNT(*) n FROM sync_field_clock WHERE entity_table = ? '
              'AND row_id = ?',
              variables: [
            Variable<String>(table),
            Variable<String>(id)
          ]).getSingle())
          .read<int>('n');

  group('custom fields', () {
    test('a field has a kind from the list and a position', () async {
      final a = await fields.createField(name: ' Effort ', fieldType: 'number');
      final b = await fields.createField(name: 'Where', fieldType: 'location');
      expect(a.name, 'Effort');
      expect([a.position, b.position], [0, 1]);
      expect(
          (await fields.listFields()).map((f) => f.name), ['Effort', 'Where']);
      expect(() => fields.createField(name: 'x', fieldType: 'colour'),
          throwsArgumentError);
      expect(() => fields.createField(name: ' ', fieldType: 'text'),
          throwsArgumentError);
      for (final t in customFieldTypes) {
        await fields.createField(name: 'f-$t', fieldType: t);
      }
    });

    test('the type of a field is fixed; other parts edit', () async {
      final f = await fields.createField(name: 'A', fieldType: 'select');
      final u = await fields.updateField(f.id,
          name: const Value('B'), optionsJson: const Value('["x","y"]'));
      expect(u.fieldType, 'select');
      expect(u.name, 'B');
      expect(u.optionsJson, '["x","y"]');
    });

    test('a value is one row per task and field with a deterministic id',
        () async {
      final t = await task();
      final f = await fields.createField(name: 'Effort', fieldType: 'number');
      final v = await fields.setValue(t, f.id, '5');
      expect(v.id, customFieldValueId(t, f.id));
      expect((await fields.valueOf(t, f.id))!.valueJson, '5');
      expect(await fields.usageCount(f.id), 1);
      expect((await fields.valuesOfTask(t)).keys, [f.id]);
    });

    test('setting the same value writes nothing; a new one is a field edit',
        () async {
      final t = await task();
      final f = await fields.createField(name: 'E', fieldType: 'number');
      final first = await fields.setValue(t, f.id, '5');
      final again = await fields.setValue(t, f.id, '5');
      expect(again.hlc, first.hlc, reason: 'no clock bump');
      final changed = await fields.setValue(t, f.id, '8');
      expect(changed.hlc.compareTo(first.hlc), greaterThan(0));
      expect(changed.valueJson, '8');
    });

    test('clearing tombstones, setting again revives the same row', () async {
      final t = await task();
      final f = await fields.createField(name: 'E', fieldType: 'text');
      final v = await fields.setValue(t, f.id, '"a"');
      final cleared = await fields.clearValue(t, f.id);
      expect(cleared, isNotNull);
      expect(await fields.valueOf(t, f.id), isNull);
      expect(await fields.clearValue(t, f.id), isNull,
          reason: 'nothing to clear');
      final back = await fields.setValue(t, f.id, '"b"');
      expect(back.id, v.id);
      expect(back.deletedAt, isNull);
      expect(back.valueJson, '"b"');
    });

    test('undo of a clear is guarded by the clock', () async {
      final t = await task();
      final f = await fields.createField(name: 'E', fieldType: 'text');
      await fields.setValue(t, f.id, '"a"');
      final cleared = (await fields.clearValue(t, f.id))!;
      await fields.restoreValue(t, f.id, expectedHlc: cleared.deleteHlc!);
      expect((await fields.valueOf(t, f.id))!.valueJson, '"a"');
      final again = (await fields.clearValue(t, f.id))!;
      await fields.setValue(t, f.id, '"z"'); // revives, moves the clock
      await expectLater(
        () => fields.restoreValue(t, f.id, expectedHlc: again.deleteHlc!),
        throwsA(isA<StateError>()),
      );
    });

    test('deleting a field tombstones its values and says how many', () async {
      final f = await fields.createField(name: 'E', fieldType: 'text');
      final a = await task('a');
      final b = await task('b');
      await fields.setValue(a, f.id, '"1"');
      await fields.setValue(b, f.id, '"2"');
      final counts = await fields.deleteFieldCounts(f.id);
      expect(counts.byTable['custom_field_values'], 2);
      final done = await fields.deleteField(f.id);
      expect(done.byTable['custom_field_values'], 2);
      expect(await fields.findField(f.id), isNull);
      expect(await fields.valuesOfTask(a), isEmpty);
      await fields.restoreField(f.id, expectedHlc: done.deleteHlc!);
      expect((await fields.valuesOfTask(a)).keys, [f.id]);
    });

    test('deleting a task tombstones its values, not the field', () async {
      final f = await fields.createField(name: 'E', fieldType: 'text');
      final a = await task('a');
      await fields.setValue(a, f.id, '"1"');
      await tasks.delete(a);
      expect(await fields.usageCount(f.id), 0);
      expect(await fields.findField(f.id), isNotNull);
    });

    test('a value for a missing task or deleted field is refused', () async {
      final f = await fields.createField(name: 'E', fieldType: 'text');
      expect(() => fields.setValue('nope', f.id, '1'), throwsArgumentError);
      final t = await task();
      await fields.deleteField(f.id);
      expect(() => fields.setValue(t, f.id, '1'), throwsArgumentError);
    });

    test('a filter by value finds the tasks', () async {
      final f = await fields.createField(name: 'S', fieldType: 'select');
      final a = await task('a');
      final b = await task('b');
      await fields.setValue(a, f.id, '"x"');
      await fields.setValue(b, f.id, '"y"');
      expect(await fields.taskIdsWithValue(f.id, '"x"'), {a});
    });

    test('the database refuses a second live value for a pair', () async {
      final f = await fields.createField(name: 'E', fieldType: 'text');
      final t = await task();
      await fields.setValue(t, f.id, '"a"');
      await expectLater(
        () => fixture.insert('custom_field_values',
            {'task_id': t, 'field_id': f.id, 'value_json': '"b"'}),
        throwsA(anything),
      );
    });
  });

  group('assignees', () {
    test('create, list in order, update', () async {
      final a = await people.create(name: 'Ana', avatar: 'A');
      await people.create(name: 'Bo');
      expect((await people.list()).map((p) => p.name), ['Ana', 'Bo']);
      final u = await people.update(a.id, name: const Value('Anna'));
      expect(u.name, 'Anna');
      expect(() => people.create(name: ' '), throwsArgumentError);
    });

    test('assign writes the task field once and undoes by the clock', () async {
      final p = await people.create(name: 'Ana');
      final t = await task();
      final change = (await people.assign(t, p.id))!;
      expect(change.previousAssigneeId, isNull);
      expect((await people.assigneeOf(t))!.id, p.id);
      expect(await people.assign(t, p.id), isNull, reason: 'unchanged');
      expect(await people.undoAssign(change), isTrue);
      expect(await people.assigneeOf(t), isNull);
      // A later edit by someone else makes the undo decline.
      final again = (await people.assign(t, p.id))!;
      await tasks.update(t, title: const Value('renamed'));
      expect(await people.undoAssign(again), isFalse);
      expect((await people.assigneeOf(t))!.id, p.id);
    });

    test('an assignee that does not exist is refused', () async {
      final t = await task();
      expect(() => people.assign(t, 'ghost'), throwsArgumentError);
      expect(() => people.assign('ghost', null), throwsStateError);
    });

    test('deleting an assignee keeps the tasks, unassigns them, undo relinks',
        () async {
      final p = await people.create(name: 'Ana');
      final a = await task('a');
      final b = await task('b');
      final c = await task('c');
      await people.assign(a, p.id);
      await people.assign(b, p.id);
      expect(await people.deleteCount(p.id), 2);
      final deletion = await people.delete(p.id);
      expect(await tasks.find(a), isNotNull);
      expect((await tasks.find(a))!.assigneeId, isNull);
      // c was edited after the delete: it must not be touched by the undo.
      await tasks.update(b, title: const Value('edited'));
      final relinked = await people.restore(p.id, deletion);
      expect(relinked, [a]);
      expect((await tasks.find(a))!.assigneeId, p.id);
      expect((await tasks.find(b))!.assigneeId, isNull);
      expect((await tasks.find(c))!.assigneeId, isNull);
    });

    test('a task whose assignee was deleted elsewhere reads as unassigned',
        () async {
      final p = await people.create(name: 'Ana');
      final t = await task();
      await people.assign(t, p.id);
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE assignees SET deleted_at = 1 WHERE id = ?', [p.id]));
      expect(await people.assigneeOf(t), isNull);
    });

    test('task counts per assignee', () async {
      final p = await people.create(name: 'Ana');
      final q = await people.create(name: 'Bo');
      final a = await task('a');
      await people.assign(a, p.id);
      expect(await people.taskCounts(), {p.id: 1, q.id: 0});
    });
  });

  group('votes', () {
    test('adding twice is one vote; the count is derived', () async {
      final t = await task();
      expect(await votes.add(t), isNotNull);
      expect(await votes.add(t), isNull);
      expect(await votes.countFor(t), 1);
      expect(await votes.hasVoted(t), isTrue);
      expect(await votes.add(t, voterId: 'imported-voter'), isNotNull);
      expect(await votes.countFor(t), 2);
      expect(await votes.counts(), {t: 2});
    });

    test('no column stores a count', () async {
      final cols =
          await db.customSelect("PRAGMA table_info('task_votes')").get();
      expect([for (final c in cols) c.read<String>('name')],
          isNot(contains('count')));
      expect([
        for (final c
            in await db.customSelect("PRAGMA table_info('tasks')").get())
          c.read<String>('name')
      ], isNot(contains('vote_count')));
    });

    test('remove tombstones; adding again revives the same row', () async {
      final t = await task();
      final first = (await votes.add(t))!;
      final removed = (await votes.remove(t))!;
      expect(removed.added, isFalse);
      expect(await votes.countFor(t), 0);
      expect(await votes.remove(t), isNull);
      final id = taskVoteId(t, votes.ownVoterId);
      final again = (await votes.add(t))!;
      expect(again.hlc.compareTo(removed.hlc), greaterThan(0));
      expect(
          (await db.customSelect(
                  'SELECT COUNT(*) n FROM task_votes WHERE id = ?',
                  variables: [Variable<String>(id)]).getSingle())
              .read<int>('n'),
          1);
      expect(first.voterId, votes.ownVoterId);
    });

    test('toggle and undo produce reversing rows, never a mutation', () async {
      final t = await task();
      final c1 = await votes.toggle(t);
      expect(c1.added, isTrue);
      expect(await votes.countFor(t), 1);
      expect(await votes.undo(c1), isTrue);
      expect(await votes.countFor(t), 0);
      final c2 = await votes.toggle(t);
      expect(c2.added, isTrue);
      final c3 = await votes.toggle(t);
      expect(c3.added, isFalse);
      expect(await votes.undo(c3), isTrue);
      expect(await votes.countFor(t), 1);
      // c2's clock is no longer the row's: its undo declines.
      expect(await votes.undo(c2), isFalse);
    });

    test('deleting a task tombstones its votes', () async {
      final t = await task();
      await votes.add(t);
      await tasks.delete(t);
      expect(await votes.counts(), isEmpty);
      expect(
          (await db
                  .customSelect(
                      'SELECT COUNT(*) n FROM task_votes WHERE deleted_at IS NULL')
                  .getSingle())
              .read<int>('n'),
          0);
    });

    test('a vote on a missing task is refused', () async {
      expect(() => votes.add('nope'), throwsArgumentError);
    });

    test('voters are listed', () async {
      final t = await task();
      await votes.add(t, voterId: 'b');
      await votes.add(t, voterId: 'a');
      expect(await votes.votersOf(t), ['a', 'b']);
    });
  });

  group('relations', () {
    test('symmetric kinds are stored once with the smaller id first', () async {
      final a = await task('a');
      final b = await task('b');
      final r1 = await relations.add(a, b, 'related');
      final r2 = await relations.add(b, a, 'related');
      expect(r2.id, r1.id);
      expect(r1.fromTaskId.compareTo(r1.toTaskId), lessThan(0));
      expect((await relations.relationsOf(a)).length, 1);
      expect((await relations.relationsOf(b)).single.otherTaskId, a);
    });

    test('directed kinds keep their direction', () async {
      final a = await task('a');
      final b = await task('b');
      final r = await relations.add(a, b, 'blocked_by');
      expect(r.fromTaskId, a);
      expect((await relations.relationsOf(a)).single.outgoing, isTrue);
      expect((await relations.relationsOf(b)).single.outgoing, isFalse);
      final back = await relations.add(b, a, 'parent_of');
      expect(back.id, isNot(r.id));
    });

    test('refusals: itself, unknown kind, missing task, a cycle', () async {
      final a = await task('a');
      final b = await task('b');
      final c = await task('c');
      Matcher refused(RelationRefusal why) => throwsA(
          isA<RelationRefused>().having((e) => e.reason, 'reason', why));
      expect(() => relations.add(a, a, 'related'),
          refused(RelationRefusal.sameTask));
      expect(() => relations.add(a, b, 'friends'),
          refused(RelationRefusal.unknownKind));
      expect(() => relations.add(a, 'ghost', 'related'),
          refused(RelationRefusal.taskMissing));
      await relations.add(a, b, 'blocked_by');
      await relations.add(b, c, 'blocked_by');
      expect(() => relations.add(c, a, 'blocked_by'),
          refused(RelationRefusal.wouldCycle));
      await relations.add(c, a, 'related'); // a different kind is fine
    });

    test('remove tombstones and re-adding revives the same row', () async {
      final a = await task('a');
      final b = await task('b');
      final r = await relations.add(a, b, 'duplicate');
      final removed = (await relations.remove(b, a, 'duplicate'))!;
      expect(await relations.relationsOf(a), isEmpty);
      final back = await relations.add(a, b, 'duplicate');
      expect(back.id, r.id);
      expect(back.deletedAt, isNull);
      expect(removed.deleteHlc, isNotNull);
    });

    test('deleting either task tombstones the relation; undo revives it',
        () async {
      final a = await task('a');
      final b = await task('b');
      await relations.add(a, b, 'blocked_by');
      final counts = await tasks.delete(b);
      expect(counts.byTable['task_relations'], 1);
      expect(await relations.relationsOf(a), isEmpty);
      await tasks.restoreDeleted({b: counts.deleteHlc!});
      expect((await relations.relationsOf(a)).length, 1);
    });

    test('open blockers and the dependency graph', () async {
      final a = await task('a');
      final b = await task('b');
      final c = await task('c');
      await relations.add(a, b, 'blocked_by');
      await relations.add(a, c, 'blocked_by');
      await tasks.complete(c);
      expect((await relations.openBlockersOf(a)).map((t) => t.id), [b]);
      expect((await relations.dependencyEdges()).length, 2);
    });

    test('the database refuses a symmetric pair stored the wrong way round',
        () async {
      final a = await task('a');
      final b = await task('b');
      final hi = a.compareTo(b) > 0 ? a : b;
      final lo = hi == a ? b : a;
      await expectLater(
        () => fixture.insert('task_relations',
            {'from_task_id': hi, 'to_task_id': lo, 'kind': 'related'}),
        throwsA(anything),
      );
    });
  });

  group('sprints and story points', () {
    final start = LocalDate(2026, 11, 2);
    final end = LocalDate(2026, 11, 15);

    Future<SprintRow> sprint([String name = 'S1', String status = 'planned']) =>
        sprints.create(
            name: name, startDate: start, endDate: end, status: status);

    test('create validates the dates and the status', () async {
      expect(() => sprints.create(name: ' ', startDate: start, endDate: end),
          throwsArgumentError);
      expect(() => sprints.create(name: 'x', startDate: end, endDate: start),
          throwsArgumentError);
      expect(
          () => sprints.create(
              name: 'x', startDate: start, endDate: end, status: 'completed'),
          throwsArgumentError);
      expect((await sprint()).status, 'planned');
    });

    test('status moves planned -> active -> completed -> active', () async {
      final s = await sprint();
      await expectLater(() => sprints.complete(s.id), throwsStateError);
      expect((await sprints.start(s.id)).status, 'active');
      final done = await sprints.complete(s.id);
      expect(done.status, 'completed');
      expect(done.completedAt, isNotNull);
      final reopened = await sprints.reopen(s.id);
      expect(reopened.status, 'active');
      expect(reopened.completedAt, isNull);
      await expectLater(() => sprints.start(s.id), throwsStateError);
    });

    test('reopen is refused while another sprint is active (P7-U8)', () async {
      final a = await sprint('A', 'active');
      await sprints.complete(a.id);
      final b = await sprint('B', 'active'); // started after A was completed
      await expectLater(
          () => sprints.reopen(a.id), throwsA(isA<SprintAlreadyActive>()));
      expect((await sprints.find(a.id))!.status, 'completed');
      expect((await sprints.find(a.id))!.completedAt, isNotNull);
      // Once B is done, A can come back.
      await sprints.complete(b.id);
      expect((await sprints.reopen(a.id)).status, 'active');
      // A is active again, so B cannot be reopened.
      await expectLater(
          () => sprints.reopen(b.id), throwsA(isA<SprintAlreadyActive>()));
    });

    test('completing runs the award hook in the same transaction', () async {
      final seen = <String>[];
      final withHook = SprintRepository(db, fixture.sync, tombstones,
          onCompleted: (s) async {
        seen.add(s.id);
      });
      final s =
          await withHook.create(name: 'x', startDate: start, endDate: end);
      await withHook.start(s.id);
      await withHook.complete(s.id);
      expect(seen, [s.id]);
    });

    test('a task is in one open sprint: adding moves it, undo puts it back',
        () async {
      final s1 = await sprint('one');
      final s2 = await sprint('two');
      final t = await task();
      final m1 = await sprints.addTask(s1.id, t);
      expect(m1.addedHlc, isNotNull);
      expect((await sprints.tasksOf(s1.id)).map((x) => x.id), [t]);
      final again = await sprints.addTask(s1.id, t);
      expect(again.changedAnything, isFalse);
      final m2 = await sprints.addTask(s2.id, t);
      expect(m2.removed.keys, [s1.id]);
      expect(await sprints.tasksOf(s1.id), isEmpty);
      expect((await sprints.sprintOfTask(t))!.id, s2.id);
      expect(await sprints.undoAddTask(m2), isTrue);
      expect((await sprints.sprintOfTask(t))!.id, s1.id);
      expect(await sprints.tasksOf(s2.id), isEmpty);
    });

    test('a completed sprint keeps its tasks and refuses new ones', () async {
      final s = await sprint();
      final t = await task();
      await sprints.addTask(s.id, t);
      await sprints.start(s.id);
      await sprints.complete(s.id);
      final late = await task('late');
      await expectLater(() => sprints.addTask(s.id, late), throwsStateError);
      final other = await sprint('next');
      final move = await sprints.addTask(other.id, t);
      expect(move.removed, isEmpty, reason: 'history is not removed');
      expect((await sprints.sprintOfTask(t))!.id, other.id);
    });

    test('stats are derived from the live tasks and their points', () async {
      final s = await sprint();
      final a = await task('a');
      final b = await task('b');
      final c = await task('c');
      for (final t in [a, b, c]) {
        await sprints.addTask(s.id, t);
      }
      await sprints.setStoryPoints(a, 5);
      await sprints.setStoryPoints(b, 3);
      await tasks.complete(a);
      await tasks.delete(c);
      final st = await sprints.statsOf(s.id);
      expect(
          [st.taskCount, st.doneCount, st.points, st.donePoints], [2, 1, 8, 5]);
      expect(st.completeness, 0.5);
    });

    test('story points: range, unchanged writes nothing, clear', () async {
      final t = await task();
      expect(() => sprints.setStoryPoints(t, -1), throwsArgumentError);
      expect(() => sprints.setStoryPoints(t, 1001), throwsArgumentError);
      final first = (await sprints.setStoryPoints(t, 8))!;
      expect(first.previous, isNull);
      expect(await sprints.setStoryPoints(t, 8), isNull);
      final cleared = (await sprints.setStoryPoints(t, null))!;
      expect(cleared.previous, 8);
      expect((await tasks.find(t))!.storyPoints, isNull);
    });

    test('deleting a sprint tombstones memberships and keeps the tasks',
        () async {
      final s = await sprint();
      final t = await task();
      await sprints.addTask(s.id, t);
      final done = await sprints.delete(s.id);
      expect(done.byTable['sprint_tasks'], 1);
      expect(await tasks.find(t), isNotNull);
      await sprints.restore(s.id, expectedHlc: done.deleteHlc!);
      expect((await sprints.tasksOf(s.id)).length, 1);
    });

    test('removing and restoring a task from a sprint', () async {
      final s = await sprint();
      final t = await task();
      await sprints.addTask(s.id, t);
      final removed = (await sprints.removeTask(s.id, t))!;
      expect(await sprints.tasksOf(s.id), isEmpty);
      await sprints.restoreTask(s.id, t, expectedHlc: removed.deleteHlc!);
      expect((await sprints.tasksOf(s.id)).length, 1);
    });
  });

  group('sync capture of the new tables', () {
    test('every write of a new row queues it and writes one clock per column',
        () async {
      final f = await fields.createField(name: 'E', fieldType: 'text');
      final t = await task();
      final v = await fields.setValue(t, f.id, '"a"');
      final queued =
          await db.customSelect("SELECT entity_table t FROM sync_outbox").get();
      expect(queued.map((r) => r.read<String>('t')),
          containsAll(['custom_field_defs', 'custom_field_values', 'tasks']));
      expect(await clockCount('custom_field_values', v.id), 4,
          reason: 'task_id, field_id, value_json, deleted_at');
    });

    test('assigning writes a clock for tasks.assignee_id', () async {
      final p = await people.create(name: 'Ana');
      final t = await task();
      await people.assign(t, p.id);
      final clocks = await db.customSelect(
          'SELECT column_name c FROM sync_field_clock WHERE entity_table = '
          "'tasks' AND row_id = ?",
          variables: [Variable<String>(t)]).get();
      expect(clocks.map((r) => r.read<String>('c')),
          containsAll(['assignee_id', 'story_points']));
    });
  });
}
