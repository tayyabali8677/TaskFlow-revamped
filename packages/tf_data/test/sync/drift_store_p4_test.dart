/// The Drift store and the P4 tables (schema v6): habits and their history,
/// wellness logs, goals, milestones and rituals as they arrive from another
/// device.
library;

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import 'support/drift_store_harness.dart';

String c(int ms, {int counter = 0, String dev = devA}) =>
    contractClock(ms, counter: counter, dev: dev);

const devB = 'bbbbbbbbbbbbbbbb';

void main() {
  late DriftHarness h;
  late RealRows k;
  late DriftReplicaStore s;

  setUp(() async {
    h = await DriftHarness.open();
    k = h.realRows;
    s = h.store;
  });
  tearDown(() => h.dispose());

  Future<Object?> cell(String sql) async =>
      (await h.db.customSelect(sql).getSingle()).data.values.first;

  group('descriptors', () {
    test(
        'every P4 table is replicated with the class, key and parents the '
        'registry declares', () {
      for (final spec in syncEnabledTables) {
        final d = s.adapter.schema.enabled(spec.name);
        expect(d.syncClass, spec.syncClass, reason: spec.name);
        expect(d.naturalKey, spec.naturalKey, reason: spec.name);
        expect(d.longTextColumns, spec.longTextColumns, reason: spec.name);
        expect(d.immutableColumns, spec.immutableColumns, reason: spec.name);
      }
      final completions = s.adapter.schema.enabled('habit_completions');
      expect(completions.parents, ['habits']);
      expect(completions.cascadeFrom, {'habit_id': 'habits'});
      expect(s.adapter.schema.enabled('milestones').parents, ['projects']);
      expect(s.adapter.schema.enabled('goal_links').cascadeFrom,
          {'goal_id': 'goals'});
      expect(s.adapter.schema.enabled('tasks').parents,
          isNot(contains('milestones')),
          reason: 'the milestone link is a soft reference');
      expect(s.adapter.dataColumns('tasks'), contains('milestone_id'));
      expect(s.adapter.dataColumns('habits'), contains('stack_after_habit_id'));
    });

    test('derived values are not on the wire', () {
      for (final t in [
        'habits',
        'habit_challenges',
        'goals',
        'milestones',
        'sleep_logs',
        'weekly_reviews',
      ]) {
        final cols = s.adapter.dataColumns(t);
        for (final bad in [
          'streak',
          'longest_streak',
          'progress',
          'days_completed',
          'days_remaining',
          'is_missed',
          'duration_minutes',
          'completion_rate',
        ]) {
          expect(cols, isNot(contains(bad)), reason: '$t.$bad');
        }
      }
    });
  });

  group('habits and their history', () {
    test('the same day completed on two devices is one row, with no anomaly',
        () async {
      await s.applyBatch([k.habit('h1', c(1))], nowMs: 5);
      final a = k.completion('h1', '2026-11-02', c(2), recordedAt: 1000);
      final b = k.completion('h1', '2026-11-02', c(3, dev: devB),
          recordedAt: 2000, dev: devB);
      expect(a.id, b.id, reason: 'the id is derived from habit and date');
      final report = await s.applyBatch([a, b], nowMs: 5);
      expect(report.anomalies, isEmpty,
          reason: 'recorded_at is display only and merges; the key columns '
              'are what is immutable');
      expect(await cell('SELECT COUNT(*) FROM habit_completions'), 1);
      expect(await cell('SELECT recorded_at FROM habit_completions'), 2000);
    });

    test('changing the key of a completion is refused and recorded', () async {
      final base = k.completion('h1', '2026-11-02', c(2));
      await s.applyBatch([k.habit('h1', c(1)), base], nowMs: 5);
      final report = await s.applyBatch(
        [contractEdit(base, 'date', '2026-11-03', c(9), prev: c(2))],
        nowMs: 5,
      );
      expect(await cell('SELECT date FROM habit_completions'), '2026-11-02');
      expect(
        report.anomalies.map((a) => (a.kind, a.table, a.column)),
        [(AnomalyKind.immutableChanged, 'habit_completions', 'date')],
      );
    });

    test('a completion that arrives before its habit waits, then lands',
        () async {
      final early = k.completion('h1', '2026-11-02', c(2));
      final first = await s.applyBatch([early], nowMs: 5);
      expect(first.parked.single.reason, ParkReason.missingParent);
      expect(await cell('SELECT COUNT(*) FROM habit_completions'), 0);
      await s.applyBatch([k.habit('h1', c(1))], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM habit_completions'), 1);
      expect(await s.readParked(), isEmpty);
      expect(await h.db.foreignKeyViolations(), isEmpty);
    });

    test(
        'a habit deleted elsewhere takes a completion that arrives later '
        'with it', () async {
      final habit = k.habit('h1', c(1));
      await s.applyBatch([habit, contractDelete(habit, c(6))], nowMs: 5);
      await s.applyBatch(
          [k.completion('h1', '2026-11-02', c(4, dev: devB), dev: devB)],
          nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM habit_completions'), 1);
      expect(
          await cell('SELECT COUNT(*) FROM habit_completions '
              'WHERE deleted_at IS NULL'),
          0,
          reason: 'applied already tombstoned: the habit is not resurrected '
              'and neither is its history');
    });

    test(
        'an un-completed day is a tombstone on the same row and completing '
        'again revives it', () async {
      final done = k.completion('h1', '2026-11-02', c(2));
      await s.applyBatch([k.habit('h1', c(1)), done], nowMs: 5);
      await s.applyBatch([contractDelete(done, c(5))], nowMs: 5);
      expect(
          await cell('SELECT COUNT(*) FROM habit_completions '
              'WHERE deleted_at IS NULL'),
          0);
      final again = contractEdit(
        contractDelete(done, c(5)),
        'recorded_at',
        3000,
        c(8),
        prev: c(5),
      );
      // The revive is an explicit write of deleted_at = null above the
      // tombstone's clock.
      final revived = RowState(
        table: again.table,
        id: again.id,
        fields: again.fields,
        deletedAt: FieldValue(null, c(8)),
        updatedAt: again.updatedAt,
        lastDeviceId: again.lastDeviceId,
      );
      await s.applyBatch([revived], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM habit_completions'), 1);
      expect(
          await cell('SELECT COUNT(*) FROM habit_completions '
              'WHERE deleted_at IS NULL'),
          1);
    });

    test(
        'stacking a habit on one that has not arrived does not fail the '
        'batch', () async {
      final habit = k.habit('h2', c(2));
      await s.applyBatch([
        contractEdit(habit, 'stack_after_habit_id', 'h-not-here', c(3),
            prev: c(2)),
      ], nowMs: 5);
      expect(
          await cell('SELECT stack_after_habit_id FROM habits'), 'h-not-here');
      expect(await s.readParked(), isEmpty);
    });
  });

  group('wellness', () {
    test(
        'two moods for one day with different notes: one row, the losing '
        'note is kept', () async {
      final a = k.mood('2026-11-02', c(2), level: 2, note: 'rough');
      final b = k.mood('2026-11-02', c(3, dev: devB),
          level: 4, note: 'better', dev: devB);
      expect(a.id, b.id);
      await s.applyBatch([a], nowMs: 5);
      final report = await s.applyBatch([b], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM mood_logs'), 1);
      expect(await cell('SELECT level FROM mood_logs'), 4);
      expect(await cell('SELECT note FROM mood_logs'), 'better');
      expect(
        (await s.readConflicts()).map((x) => '${x.column}=${x.lostValue}'),
        ['note=rough'],
      );
      expect(report.conflicts, hasLength(1));
    });

    test(
        'an impossible mood level, quarter or ritual kind is parked, not '
        'stored', () async {
      final bad = <RowState>[
        k.mood('2026-11-02', c(1), level: 9),
        k.goal('g-bad', c(1), quarter: '2026Q4'),
        k.ritual('noon', '2026-11-02', c(1)),
      ];
      for (final r in bad) {
        await s.applyBatch([r], nowMs: 5);
      }
      expect(await cell('SELECT COUNT(*) FROM mood_logs'), 0);
      expect(await cell('SELECT COUNT(*) FROM goals'), 0);
      expect(await cell('SELECT COUNT(*) FROM ritual_logs'), 0);
      expect(await s.readParked(), hasLength(3));
    });

    test(
        'a second row for the same day under another id is parked, not '
        'allowed to break the one-per-day rule', () async {
      await s.applyBatch([k.mood('2026-11-02', c(1))], nowMs: 5);
      final stray =
          k.mood('2026-11-02', c(2, dev: devB), id: 'stray-id', dev: devB);
      await s.applyBatch([stray], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM mood_logs'), 1);
      expect(await s.readParked(), hasLength(1));
      expect((await s.readParked()).single.reason, ParkReason.constraint);
    });
  });

  group('goals, milestones and rituals', () {
    test('different fields of a goal edited on two devices both survive',
        () async {
      final base = k.goal('g1', c(1));
      await s.applyBatch([base], nowMs: 5);
      await s.applyBatch([
        contractEdit(base, 'title', 'Launch', c(4), prev: c(1)),
        contractEdit(base, 'quarter', '2026-Q3', c(5, dev: devB), prev: c(1)),
      ], nowMs: 5);
      expect(await cell("SELECT title FROM goals WHERE id = 'g1'"), 'Launch');
      expect(
          await cell("SELECT quarter FROM goals WHERE id = 'g1'"), '2026-Q3');
    });

    test('a key result waits for its goal; deleting the goal tombstones it',
        () async {
      final goal = k.goal('g1', c(1));
      final kr = k.keyResult('kr1', 'g1', c(2));
      expect((await s.applyBatch([kr], nowMs: 5)).parked, hasLength(1));
      await s.applyBatch([goal], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM key_results'), 1);
      expect(await cell('SELECT current_value FROM key_results'), 2.0);
      await s.applyBatch([contractDelete(goal, c(8))], nowMs: 5);
      expect(
          await cell('SELECT COUNT(*) FROM key_results '
              'WHERE deleted_at IS NULL'),
          0);
    });

    test('linking one target from two devices is one membership', () async {
      await s.applyBatch([k.goal('g1', c(1))], nowMs: 5);
      final a = k.goalLink('g1', 't1', c(2));
      final b = k.goalLink('g1', 't1', c(3, dev: devB));
      expect(a.id, b.id);
      final report = await s.applyBatch([a, b], nowMs: 5);
      expect(report.anomalies, isEmpty);
      expect(await cell('SELECT COUNT(*) FROM goal_links'), 1);
    });

    test('a task can name a milestone that has not arrived yet', () async {
      final task = k.task('t1', c(1));
      await s.applyBatch([
        contractEdit(task, 'milestone_id', 'ms-not-here', c(3), prev: c(1)),
      ], nowMs: 5);
      expect(await cell('SELECT milestone_id FROM tasks'), 'ms-not-here');
      expect(await s.readParked(), isEmpty);
      final repo = MilestoneRepository(
        h.db,
        h.sync,
        TombstoneService(h.db, h.sync),
      );
      expect(await repo.milestoneOfTask('t1'), isNull,
          reason: 'a link to a milestone we do not hold reads as no link');
    });

    test('a milestone waits for its project and follows its tombstone',
        () async {
      final project = k.project('p1', c(1));
      final ms = k.milestone('ms1', 'p1', c(2));
      expect((await s.applyBatch([ms], nowMs: 5)).parked, hasLength(1));
      await s.applyBatch([project], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM milestones'), 1);
      await s.applyBatch([contractDelete(project, c(9))], nowMs: 5);
      expect(
          await cell('SELECT COUNT(*) FROM milestones '
              'WHERE deleted_at IS NULL'),
          0);
    });

    test('concurrent ritual text edits keep the loser recoverable', () async {
      final base = k.ritual('morning', '2026-11-02', c(1), intention: 'base');
      await s.applyBatch([base], nowMs: 5);
      await s.applyBatch([
        contractEdit(base, 'intention', 'from a', c(4), prev: c(1)),
        contractEdit(base, 'intention', 'from b', c(5, dev: devB), prev: c(1)),
      ], nowMs: 5);
      expect(await cell('SELECT intention FROM ritual_logs'), 'from b');
      expect(
        (await s.readConflicts()).map((x) => x.lostValue),
        ['from a'],
      );
    });
  });

  test('applied remote P4 rows are not echoed into the outbox', () async {
    await s.applyBatch([
      k.habit('h1', c(1)),
      k.completion('h1', '2026-11-02', c(2)),
      k.mood('2026-11-02', c(2)),
      k.goal('g1', c(1)),
      k.keyResult('kr1', 'g1', c(2)),
    ], nowMs: 5);
    expect(await s.outboxLength(), 0);
    final n = await h.db
        .customSelect(
          "SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table IN "
          "('habits', 'habit_completions', 'mood_logs', 'goals', "
          "'key_results')",
        )
        .getSingle();
    var expected = 0;
    for (final t in [
      'habits',
      'habit_completions',
      'mood_logs',
      'goals',
      'key_results',
    ]) {
      expected += (await h.db.trackedColumns(t)).length;
    }
    expect(n.read<int>('n'), expected);
  });

  test(
      'a tombstoned habit and its history are purged child first once '
      'past retention', () async {
    final habit = k.habit('h1', c(1));
    final done = k.completion('h1', '2026-11-02', c(2));
    await s.applyBatch([
      habit,
      done,
      contractDelete(done, c(7)),
      contractDelete(habit, c(7)),
    ], nowMs: 5);
    final removed = await TombstoneCollector(h.db).purge(
      now: DateTime.utc(2026, 11, 2),
    );
    expect(removed['habit_completions'], 1);
    expect(removed['habits'], 1);
    expect(await cell('SELECT COUNT(*) FROM habits'), 0);
    expect(
      await h.db.customSelect(
        'SELECT 1 FROM sync_field_clock WHERE entity_table = ?',
        variables: [const Variable<String>('habit_completions')],
      ).get(),
      isEmpty,
    );
  });

  test('a tombstoned milestone still named by a task is purged anyway',
      () async {
    final project = k.project('p1', c(1));
    final ms = k.milestone('ms1', 'p1', c(2));
    final task = k.task('t1', c(1), projectId: 'p1');
    await s.applyBatch([
      project,
      ms,
      task,
      contractEdit(task, 'milestone_id', 'ms1', c(3), prev: c(1)),
      contractDelete(ms, c(7)),
    ], nowMs: 5);
    final removed = await TombstoneCollector(h.db).purge(
      now: DateTime.utc(2026, 11, 2),
    );
    expect(removed['milestones'], 1,
        reason: 'a soft reference does not block the garbage collector');
    expect(await cell('SELECT COUNT(*) FROM milestones'), 0);
    expect(await cell("SELECT milestone_id FROM tasks WHERE id = 't1'"), 'ms1');
  });
}
