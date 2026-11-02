/// The Drift store and the P3 time tables (schema v5): blocks on tasks, focus
/// sessions and energy zones as they arrive from another device.
library;

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import 'support/drift_store_harness.dart';

String c(int ms, {int counter = 0, String dev = devA}) =>
    contractClock(ms, counter: counter, dev: dev);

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

  group('blocks on tasks', () {
    test(
        'the adapter replicates scheduled_start_minute and classifies the '
        'new tables', () {
      expect(
          s.adapter.dataColumns('tasks'), contains('scheduled_start_minute'));
      final focus = s.adapter.schema.enabled('focus_sessions');
      expect(focus.syncClass.name, 'appendOnly');
      expect(focus.immutableColumns, contains('actual_seconds'));
      expect(focus.parents, isEmpty);
      expect(s.adapter.schema.enabled('energy_zones').parents, isEmpty);
      expect(s.adapter.syncs('focus_timer_state'), isFalse);
    });

    test('a title edit and a reschedule from two devices both survive',
        () async {
      final base = k.task('t1', c(1));
      await s.applyBatch([base], nowMs: 5);
      final renamed = contractEdit(base, 'title', 'renamed', c(4), prev: c(1));
      final moved = contractEdit(
        contractEdit(base, 'scheduled_date', '2026-11-03', c(5, dev: 'b' * 16),
            prev: c(1)),
        'scheduled_start_minute',
        540,
        c(5, dev: 'b' * 16),
        prev: c(1),
      );
      await s.applyBatch([renamed], nowMs: 5);
      await s.applyBatch([moved], nowMs: 5);
      expect(await cell("SELECT title FROM tasks WHERE id = 't1'"), 'renamed');
      expect(await cell("SELECT scheduled_date FROM tasks WHERE id = 't1'"),
          '2026-11-03');
      expect(
          await cell(
              "SELECT scheduled_start_minute FROM tasks WHERE id = 't1'"),
          540);
      expect(await h.db.foreignKeyViolations(), isEmpty);
    });

    test('an impossible start time is parked, not stored', () async {
      final bad = contractEdit(
          k.task('t1', c(1)), 'scheduled_start_minute', 5000, c(2),
          prev: c(1));
      await s.applyBatch([bad], nowMs: 5);
      expect(await h.db.customSelect('SELECT 1 FROM tasks').get(), isEmpty);
      expect(await s.readParked(), hasLength(1));
    });
  });

  group('focus sessions', () {
    test('arrive, read back through the repository, and need no task',
        () async {
      await s.applyBatch(
        [k.focusSession('f1', c(2), taskId: 'ghost-task')],
        nowMs: 5,
      );
      expect(await s.readParked(), isEmpty,
          reason: 'there is no parent to wait for');
      final repo = FocusSessionRepository(
        h.db,
        h.sync,
        TombstoneService(h.db, h.sync),
      );
      final row = (await repo.find('f1'))!;
      expect(row.taskId, 'ghost-task');
      expect(row.taskTitleSnapshot, 'snapshot');
      expect(row.completed, isTrue);
      expect(await h.db.foreignKeyViolations(), isEmpty);
    });

    test('a task tombstone does not touch its sessions', () async {
      final task = k.task('t1', c(1));
      final session = k.focusSession('f1', c(2), taskId: 't1');
      await s.applyBatch([task, session], nowMs: 5);
      await s.applyBatch([contractDelete(task, c(6))], nowMs: 5);
      expect(await cell("SELECT deleted_at FROM tasks WHERE id = 't1'"),
          isNotNull);
      expect(
          await cell("SELECT deleted_at FROM focus_sessions WHERE id = 'f1'"),
          isNull);
    });

    test(
        'a measured value is immutable: a later remote change is refused '
        'and recorded', () async {
      final base = k.focusSession('f1', c(2));
      await s.applyBatch([base], nowMs: 5);
      final report = await s.applyBatch(
        [contractEdit(base, 'actual_seconds', 1, c(9), prev: c(2))],
        nowMs: 5,
      );
      expect(
          await cell(
              "SELECT actual_seconds FROM focus_sessions WHERE id = 'f1'"),
          1500);
      expect(
        report.anomalies.map((a) => (a.kind, a.table, a.column)),
        [(AnomalyKind.immutableChanged, 'focus_sessions', 'actual_seconds')],
      );
    });

    test('a delete from another device is applied; applying twice is a no-op',
        () async {
      final base = k.focusSession('f1', c(2));
      await s.applyBatch([base], nowMs: 5);
      final gone = contractDelete(base, c(7));
      await s.applyBatch([gone], nowMs: 5);
      await s.applyBatch([gone, base], nowMs: 5);
      expect(
          await cell(
              "SELECT COUNT(*) FROM focus_sessions WHERE deleted_at IS NULL"),
          0);
      expect(await cell('SELECT COUNT(*) FROM focus_sessions'), 1);
    });

    test(
        'the same session from two devices is two rows (ids include the '
        'device)', () async {
      await s.applyBatch([
        k.focusSession('f-a', c(2)),
        k.focusSession('f-b', c(2, dev: 'b' * 16), dev: 'b' * 16),
      ], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM focus_sessions'), 2);
    });

    test('an impossible session is parked, not stored', () async {
      final bad = contractEdit(
          k.focusSession('f1', c(1)), 'planned_seconds', -5, c(2),
          prev: c(1));
      await s.applyBatch([bad], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM focus_sessions'), 0);
      expect(await s.readParked(), hasLength(1));
    });
  });

  group('energy zones', () {
    test('different fields of one zone edited on two devices both survive',
        () async {
      final base = k.energyZone('z1', c(1));
      await s.applyBatch([base], nowMs: 5);
      await s.applyBatch([
        contractEdit(base, 'end_minute', 780, c(4), prev: c(1)),
        contractEdit(base, 'level', 'good', c(5, dev: 'b' * 16), prev: c(1)),
      ], nowMs: 5);
      expect(await cell("SELECT end_minute FROM energy_zones WHERE id = 'z1'"),
          780);
      expect(
          await cell("SELECT level FROM energy_zones WHERE id = 'z1'"), 'good');
    });

    test('a merge that overlaps two zones is repaired when the profile is read',
        () async {
      await s.applyBatch([
        k.energyZone('z1', c(1), start: 360, end: 720),
        k.energyZone('z2', c(1), start: 720, end: 1000, level: 'low'),
      ], nowMs: 5);
      // Another device moved z2's start back into z1.
      await s.applyBatch([
        contractEdit(
            k.energyZone('z2', c(1), start: 720, end: 1000, level: 'low'),
            'start_minute',
            600,
            c(5),
            prev: c(1)),
      ], nowMs: 5);
      final repo = EnergyZoneRepository(
        h.db,
        h.sync,
        TombstoneService(h.db, h.sync),
      );
      final profile = await repo.profile();
      expect(profile.map((z) => (z.startMinute, z.endMinute)),
          [(360, 720), (720, 1000)]);
    });

    test('a zone with an impossible range is parked', () async {
      await s.applyBatch(
        [k.energyZone('z1', c(1), start: 500, end: 100)],
        nowMs: 5,
      );
      expect(await cell('SELECT COUNT(*) FROM energy_zones'), 0);
      expect(await s.readParked(), hasLength(1));
    });

    test('applied remote rows are not echoed into the outbox', () async {
      await s.applyBatch(
        [k.energyZone('z1', c(1)), k.focusSession('f1', c(1))],
        nowMs: 5,
      );
      expect(await s.outboxLength(), 0);
      final n = await h.db
          .customSelect(
            "SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table IN "
            "('energy_zones', 'focus_sessions')",
          )
          .getSingle();
      expect(
          n.read<int>('n'),
          (await h.db.trackedColumns('energy_zones')).length +
              (await h.db.trackedColumns('focus_sessions')).length);
    });
  });

  test(
      'a tombstoned session past retention is purged when its writer has '
      'been acknowledged', () async {
    final base = k.focusSession('f1', c(2));
    await s.applyBatch([base, contractDelete(base, c(7))], nowMs: 5);
    final removed = await TombstoneCollector(h.db).purge(
      now: DateTime.utc(2026, 11, 2),
    );
    expect(removed['focus_sessions'], 1);
    expect(await cell('SELECT COUNT(*) FROM focus_sessions'), 0);
    expect(
      await h.db.customSelect(
        'SELECT 1 FROM sync_field_clock WHERE entity_table = ? ',
        variables: [const Variable<String>('focus_sessions')],
      ).get(),
      isEmpty,
    );
  });
}
