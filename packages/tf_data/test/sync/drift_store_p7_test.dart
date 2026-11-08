/// The Drift store and the P7 tables (schema v9): rows as they arrive from
/// another device, class by class.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import 'support/drift_store_harness.dart';

String c(int ms, {int counter = 0, String dev = devA}) =>
    contractClock(ms, counter: counter, dev: dev);

const devB = 'bbbbbbbbbbbbbbbb';

RowState row(
  String table,
  String id,
  String at,
  Map<String, Object?> values, {
  String dev = devA,
}) =>
    RowState(
      table: table,
      id: id,
      fields: {for (final e in values.entries) e.key: FieldValue(e.value, at)},
      deletedAt: FieldValue(null, at),
      updatedAt: 1000,
      lastDeviceId: dev,
    );

RowState vote(String taskId, String voter, String at, {String dev = devA}) =>
    row('task_votes', taskVoteId(taskId, voter), at,
        {'task_id': taskId, 'voter_id': voter},
        dev: dev);

RowState award(String source, String at,
        {int xp = 10, int atMs = 100, String dev = devA}) =>
    row(
        'xp_events',
        AwardRecord(
          kind: AwardKind.habitComplete,
          sourceKind: 'habit',
          sourceId: source,
          occurredOn: LocalDate(2026, 11, 3),
          occurredAtMs: atMs,
        ).id.toString(),
        at,
        {
          'kind': 'habit_complete',
          'source_kind': 'habit',
          'source_id': source,
          'direction': 'grant',
          'ordinal': 0,
          'xp': xp,
          'stat': null,
          'stat_xp': 0,
          'occurred_on': '2026-11-03',
          'occurred_at_ms': atMs,
        },
        dev: dev);

void main() {
  late DriftHarness h;
  late DriftReplicaStore s;

  setUp(() async {
    h = await DriftHarness.open();
    s = h.store;
  });
  tearDown(() => h.dispose());

  Future<Object?> cell(String sql) async =>
      (await h.db.customSelect(sql).getSingle()).data.values.first;

  group('descriptors', () {
    test(
        'every P7 table is replicated with the class, key and parents the '
        'registry declares', () {
      for (final spec in syncEnabledTables) {
        final d = s.adapter.schema.enabled(spec.name);
        expect(d.syncClass, spec.syncClass, reason: spec.name);
        expect(d.naturalKey, spec.naturalKey, reason: spec.name);
        expect(d.longTextColumns, spec.longTextColumns, reason: spec.name);
        expect(d.immutableColumns, spec.immutableColumns, reason: spec.name);
      }
      expect(s.adapter.schema.enabled('task_votes').parents, ['tasks']);
      expect(s.adapter.schema.enabled('task_relations').cascadeFrom,
          {'from_task_id': 'tasks', 'to_task_id': 'tasks'});
      expect(s.adapter.schema.enabled('sprint_tasks').cascadeFrom,
          {'sprint_id': 'sprints', 'task_id': 'tasks'});
      expect(s.adapter.schema.enabled('whiteboard_elements').parents,
          ['whiteboards']);
      expect(s.adapter.schema.enabled('assignments').cascadeFrom, isEmpty,
          reason: 'the subject link is a soft reference: nothing cascades');
      expect(s.adapter.dataColumns('tasks'),
          containsAll(['assignee_id', 'story_points']));
    });

    test('derived values are not on the wire', () {
      for (final t in [
        'task_votes',
        'xp_events',
        'rpg_profiles',
        'rpg_programs',
        'automation_rules',
        'subjects',
        'sprints',
      ]) {
        final cols = s.adapter.dataColumns(t);
        for (final bad in [
          'count',
          'vote_count',
          'total_xp',
          'level',
          'streak',
          'lives',
          'rank',
          'run_count',
          'gpa',
          'progress',
        ]) {
          expect(cols, isNot(contains(bad)), reason: '$t.$bad');
        }
      }
    });
  });

  group('votes (Class 5, count derived)', () {
    test('a stale add cannot revive a vote that was removed', () async {
      final added = vote('t1', 'v1', c(2));
      await s.applyBatch([h.realRows.task('t1', c(1)), added], nowMs: 5);
      await s.applyBatch([contractDelete(added, c(6))], nowMs: 5);
      expect(
          await cell(
              'SELECT COUNT(*) FROM task_votes WHERE deleted_at IS NULL'),
          0);
      // The same add arrives again from a device that never saw the removal.
      await s.applyBatch([added], nowMs: 5);
      expect(
          await cell(
              'SELECT COUNT(*) FROM task_votes WHERE deleted_at IS NULL'),
          0,
          reason: 'the add is older than the tombstone');
    });

    test('the same vote from two devices is one row; counts agree', () async {
      await s.applyBatch([h.realRows.task('t1', c(1))], nowMs: 5);
      final a = vote('t1', 'v1', c(2));
      final b = vote('t1', 'v1', c(3, dev: devB), dev: devB);
      expect(a.id, b.id);
      await s.applyBatch([a, b], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM task_votes'), 1);
      await s.applyBatch([vote('t1', 'v2', c(4))], nowMs: 5);
      final votes =
          VoteRepository(h.db, h.sync, TombstoneService(h.db, h.sync));
      expect(await votes.countFor('t1'), 2);
    });

    test('a vote that arrives before its task waits, then lands', () async {
      final first = await s.applyBatch([vote('t1', 'v1', c(2))], nowMs: 5);
      expect(first.parked.single.reason, ParkReason.missingParent);
      await s.applyBatch([h.realRows.task('t1', c(1))], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM task_votes'), 1);
      expect(await s.readParked(), isEmpty);
      expect(await h.db.foreignKeyViolations(), isEmpty);
    });

    test('a vote for a task deleted elsewhere is applied already tombstoned',
        () async {
      final t = h.realRows.task('t1', c(1));
      await s.applyBatch([t, contractDelete(t, c(6))], nowMs: 5);
      await s
          .applyBatch([vote('t1', 'v1', c(4, dev: devB), dev: devB)], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM task_votes'), 1);
      expect(
          await cell(
              'SELECT COUNT(*) FROM task_votes WHERE deleted_at IS NULL'),
          0);
    });
  });

  group('awards (Class 2)', () {
    test(
        'the same event on two devices at different instants is one row, no '
        'anomaly', () async {
      final a = award('h1', c(2), atMs: 100);
      final b = award('h1', c(3, dev: devB), atMs: 200, dev: devB);
      expect(a.id, b.id);
      final report = await s.applyBatch([a, b], nowMs: 5);
      expect(report.anomalies, isEmpty);
      expect(await cell('SELECT COUNT(*) FROM xp_events'), 1);
      expect(await cell('SELECT occurred_at_ms FROM xp_events'), 200,
          reason: 'the later write wins every field');
    });

    test('changing the identity of an award is refused and recorded', () async {
      final base = award('h1', c(2));
      await s.applyBatch([base], nowMs: 5);
      final report = await s.applyBatch(
        [contractEdit(base, 'source_id', 'other', c(9), prev: c(2))],
        nowMs: 5,
      );
      expect(await cell('SELECT source_id FROM xp_events'), 'h1');
      expect(report.anomalies.map((a) => (a.kind, a.table, a.column)),
          [(AnomalyKind.immutableChanged, 'xp_events', 'source_id')]);
    });

    test(
        'a remote award is stored although the local guards would refuse a '
        'write: apply switches them off', () async {
      final base = award('h1', c(2));
      await s.applyBatch([base], nowMs: 5);
      await s.applyBatch([contractEdit(base, 'xp', 99, c(5), prev: c(2))],
          nowMs: 5);
      expect(await cell('SELECT xp FROM xp_events'), 99);
      // And the guards are back on afterwards.
      await expectLater(
        h.db.customStatement('UPDATE xp_events SET xp = 1'),
        throwsA(predicate((e) => '$e'.contains('tf_append'))),
      );
    });

    test('the fold of the stored rows is the same whatever the arrival order',
        () async {
      final rows = [
        award('a', c(2)),
        award('b', c(3), xp: 15),
        award('c', c(4)),
      ];
      await s.applyBatch(rows, nowMs: 5);
      final awards = RpgAwardRepository(h.db, h.sync);
      final first = (await awards.ledger()).totalXp;
      final other = await DriftHarness.open();
      addTearDown(other.dispose);
      await other.store.applyBatch(rows.reversed.toList(), nowMs: 5);
      final second =
          (await RpgAwardRepository(other.db, other.sync).ledger()).totalXp;
      expect(first, second);
      expect(first, 35);
    });
  });

  group('classes 1 and 4', () {
    test(
        'a move and a text edit of one whiteboard element both survive; the '
        'losing text is kept', () async {
      final board =
          row('whiteboards', 'b1', c(1), {'title': 'p', 'project_id': null});
      final el = row('whiteboard_elements', 'e1', c(1), {
        'whiteboard_id': 'b1',
        'kind': 'sticky',
        'x': 1.0,
        'y': 1.0,
        'w': 0.0,
        'h': 0.0,
        'rotation': 0.0,
        'z_index': 'V',
        'style_json': '{}',
        'content': 'first',
        'ref_kind': null,
        'ref_id': null,
        'points_json': null,
        'group_id': null,
        'from_element_id': null,
        'to_element_id': null,
      });
      await s.applyBatch([board, el], nowMs: 5);
      await s.applyBatch([
        contractEdit(el, 'x', 90.0, c(4), prev: c(1)),
        contractEdit(el, 'content', 'second', c(5, dev: devB),
            prev: c(1), dev: devB),
      ], nowMs: 5);
      expect(await cell('SELECT x FROM whiteboard_elements'), 90.0);
      expect(await cell('SELECT content FROM whiteboard_elements'), 'second');
    });

    test('the profile is one row; two devices merge per field', () async {
      final id = rpgProfileId();
      final a = contractEdit(
          row('rpg_profiles', id, c(1), {'display_name': '', 'avatar': null}),
          'display_name',
          'Hero',
          c(4),
          prev: c(1));
      final b = contractEdit(
          row('rpg_profiles', id, c(2, dev: devB),
              {'display_name': '', 'avatar': null},
              dev: devB),
          'avatar',
          'cat',
          c(3, dev: devB),
          prev: c(2, dev: devB),
          dev: devB);
      await s.applyBatch([a, b], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM rpg_profiles'), 1);
      expect(await cell('SELECT avatar FROM rpg_profiles'), 'cat');
      expect(await cell('SELECT display_name FROM rpg_profiles'), 'Hero');
    });

    test('a second profile row under another id is parked, never stored',
        () async {
      await s.applyBatch([
        row('rpg_profiles', rpgProfileId(), c(1),
            {'display_name': 'x', 'avatar': null})
      ], nowMs: 5);
      await s.applyBatch([
        row('rpg_profiles', 'stray', c(2),
            {'display_name': 'y', 'avatar': null})
      ], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM rpg_profiles'), 1);
      expect((await s.readParked()).single.reason, ParkReason.constraint);
    });

    test(
        'the same program day from two devices is one row; the note loser is '
        'kept', () async {
      final prog = row('rpg_programs', 'p1', c(1),
          {'title': 'x', 'start_date': '2026-11-03', 'archived_at': null});
      final a =
          row('rpg_program_days', programDayId('p1', 1).toString(), c(2), {
        'program_id': 'p1',
        'day': 1,
        'date': '2026-11-03',
        'note': 'mine',
      });
      final b = row(
          'rpg_program_days',
          programDayId('p1', 1).toString(),
          c(3, dev: devB),
          {
            'program_id': 'p1',
            'day': 1,
            'date': '2026-11-03',
            'note': 'yours',
          },
          dev: devB);
      await s.applyBatch([prog, a], nowMs: 5);
      await s.applyBatch([b], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM rpg_program_days'), 1);
      expect(await cell('SELECT note FROM rpg_program_days'), 'yours');
      expect((await s.readConflicts()).map((x) => '${x.column}=${x.lostValue}'),
          ['note=mine']);
    });

    test('an impossible value is parked, not stored', () async {
      final bad = <RowState>[
        row('subjects', 's1', c(1), {
          'name': 'x',
          'colour': null,
          'icon': null,
          'teacher': null,
          'credits_tenths': 5000,
          'semester': null,
          'letter_grade': null,
          'target_grade': null,
          'archived': 0,
          'position': 0,
        }),
        row('sprints', 'sp1', c(1), {
          'name': 'x',
          'goal': null,
          'start_date': '2026-02-01',
          'end_date': '2026-01-01',
          'status': 'planned',
          'completed_at': null,
        }),
      ];
      for (final r in bad) {
        await s.applyBatch([r], nowMs: 5);
      }
      expect(await cell('SELECT COUNT(*) FROM subjects'), 0);
      expect(await cell('SELECT COUNT(*) FROM sprints'), 0);
      expect(await s.readParked(), hasLength(2));
    });

    test(
        'soft references never fail a batch: an assignee, a subject and a '
        'task link that have not arrived', () async {
      final report = await s.applyBatch([
        contractEdit(
            h.realRows.task('t1', c(1)), 'assignee_id', 'not-here-yet', c(2),
            prev: c(1)),
        row('assignments', 'a1', c(1), {
          'subject_id': 'subject-not-here',
          'title': 'HW',
          'assignment_type': 'homework',
          'due_date': null,
          'status': 'todo',
          'grade_bp': null,
          'weight_bp': 0,
          'task_id': 'task-not-here',
        }),
      ], nowMs: 5);
      expect(report.parked, isEmpty);
      expect(await cell('SELECT assignee_id FROM tasks'), 'not-here-yet');
      expect(await cell('SELECT COUNT(*) FROM assignments'), 1);
      expect(await h.db.foreignKeyViolations(), isEmpty);
    });

    test('a sprint membership under another id for the same pair is parked',
        () async {
      await s.applyBatch([
        h.realRows.task('t1', c(1)),
        row('sprints', 'sp1', c(1), {
          'name': 'x',
          'goal': null,
          'start_date': '2026-01-01',
          'end_date': '2026-01-14',
          'status': 'planned',
          'completed_at': null,
        }),
        row('sprint_tasks', sprintTaskId('sp1', 't1'), c(2),
            {'sprint_id': 'sp1', 'task_id': 't1'}),
      ], nowMs: 5);
      await s.applyBatch([
        row('sprint_tasks', 'stray', c(3, dev: devB),
            {'sprint_id': 'sp1', 'task_id': 't1'},
            dev: devB),
      ], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM sprint_tasks'), 1);
      expect((await s.readParked()).single.reason, ParkReason.constraint);
    });
  });
}
