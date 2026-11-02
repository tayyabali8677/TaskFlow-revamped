/// Backup and restore of the schema v6 tables (P4): habits and their history,
/// routine, wellness, goals, milestones, rituals and reviews all travel in a
/// backup, tombstones included, and a restore rebuilds their sync clocks.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

BackupService _svc(TaskFlowDatabase db) =>
    BackupService(db, appVersion: 't', now: () => DateTime.utc(2026, 11, 2));

const _p4Tables = [
  'habit_challenges',
  'routine_items',
  'routine_logs',
  'mood_logs',
  'sleep_logs',
  'gratitude_entries',
  'wellness_days',
  'goals',
  'key_results',
  'goal_links',
  'milestones',
  'ritual_logs',
  'weekly_reviews',
];

/// Turns a current backup into the shape a v5 build wrote.
Uint8List _asV5(Uint8List bytes) {
  final doc =
      jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>;
  doc['schemaVersion'] = 5;
  final tables = doc['tables']! as Map<String, Object?>;
  final counts = doc['counts']! as Map<String, Object?>;
  for (final t in _p4Tables) {
    tables.remove(t);
    counts.remove(t);
  }
  for (final row in tables['habits']! as List<Object?>) {
    (row! as Map<String, Object?>)
      ..remove('description')
      ..remove('reminder_time')
      ..remove('position')
      ..remove('stack_after_habit_id');
  }
  for (final row in tables['tasks']! as List<Object?>) {
    (row! as Map<String, Object?>).remove('milestone_id');
  }
  doc['sha256'] = crypto.sha256
      .convert(utf8.encode(canonicalJson(doc['tables'])))
      .toString();
  return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));
}

void main() {
  late TaskFlowDatabase source;
  late TaskFlowDatabase target;
  late Fixture sf;

  final day = LocalDate(2026, 11, 2);

  Future<Object?> one(TaskFlowDatabase db, String sql) async =>
      (await db.customSelect(sql).getSingle()).data.values.first;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    source = openTestDatabase();
    target = openTestDatabase();
    sf = Fixture(source);
    await sf.installDevice();
    await Fixture(target).installDevice();
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  /// Writes through the real repositories, deleted rows included.
  Future<void> seedLife() async {
    final t = TombstoneService(source, sf.sync);
    final habits = HabitRepository(source, sf.sync, t);
    final routine = RoutineRepository(source, sf.sync, t);
    final goals = GoalRepository(source, sf.sync, t);
    final milestones = MilestoneRepository(source, sf.sync, t);
    final rituals = RitualRepository(source, sf.sync, t);
    final tasks = TaskRepository(source, sf.sync, t);
    final reviews = WeeklyReviewRepository(source, sf.sync, t, tasks);

    final read = await habits.create(
        name: 'Read', startDate: LocalDate(2026, 1, 1), reminderTime: '07:30');
    final run = await habits.create(
        name: 'Run',
        startDate: LocalDate(2026, 1, 1),
        stackAfterHabitId: read.id);
    await habits.complete(read.id, day);
    await habits.complete(read.id, day.addDays(1));
    await habits.uncomplete(read.id, day.addDays(1));
    await habits.skip(run.id, day, reason: 'rest');
    await habits.createChallenge(
        habitId: read.id,
        title: '7',
        targetDays: 7,
        startDate: day,
        endDate: day.addDays(7));
    final gone =
        await habits.create(name: 'Gone', startDate: LocalDate(2026, 1, 1));
    await habits.complete(gone.id, day);
    await habits.delete(gone.id);

    final water =
        await routine.createItem(name: 'Water', kind: 'counter', target: 8);
    await routine.setValue(water.id, day, 5);

    await MoodRepository(source, sf.sync, t).log(day, 4, note: 'ok');
    await SleepRepository(source, sf.sync, t)
        .log(day, bedtime: '23:30', wakeTime: '07:00', quality: 4);
    await GratitudeRepository(source, sf.sync, t).setEntry(day, 0, 'coffee');
    await WellnessDayRepository(source, sf.sync, t).setWater(day, 3);

    final project =
        await ProjectRepository(source, sf.sync, t).create(name: 'Launch');
    final task = await tasks.create(projectId: project.id, title: 'Ship');
    final goal = await goals.create(title: 'Ship', quarter: '2026-Q4');
    await goals.addKeyResult(goal.id, title: 'Users', target: 10, current: 4);
    await goals.link(goal.id, 'task', task.id);
    final ms = await milestones.create(
        projectId: project.id, name: 'Beta', dueDate: day.addDays(30));
    await milestones.linkTask(ms.id, task.id);

    await rituals.start('morning', day);
    await rituals.saveDraft('morning', day,
        intention: const Value('focus'), step: const Value(2));
    await reviews.start(LocalDate(2026, 11, 2));
    await reviews.saveDraft(LocalDate(2026, 11, 2),
        reflection: const Value('fine'));
  }

  test('every P4 table is in a backup and the registry derives the list', () {
    final tables = backupTablesInInsertOrder();
    expect(tables, containsAll([..._p4Tables, 'habits', 'habit_completions']));
    for (final t in _p4Tables) {
      expect(backupExcludedTables, isNot(contains(t)));
    }
  });

  test('a restore is identical, tombstones and links included', () async {
    await seedLife();
    final bytes = await _svc(source).createBackup();
    await _svc(target).restore(bytes);
    expect(canonicalJson(await target.dumpAll()),
        canonicalJson(await source.dumpAll()));
    expect(await one(target, 'SELECT COUNT(*) FROM habits'), 3);
    expect(
        await one(
            target, 'SELECT COUNT(*) FROM habits WHERE deleted_at IS NULL'),
        2);
    expect(await one(target, 'SELECT COUNT(*) FROM habit_completions'), 3);
    expect(
        await one(target,
            'SELECT COUNT(*) FROM habit_completions WHERE deleted_at IS NULL'),
        1,
        reason: 'one live, one un-completed, one deleted with its habit');
    expect(await one(target, 'SELECT COUNT(*) FROM goal_links'), 1);
    expect(
        await one(
            target,
            'SELECT COUNT(*) FROM tasks '
            'WHERE milestone_id IS NOT NULL'),
        1);
    expect(await target.foreignKeyViolations(), isEmpty);
  });

  test('a restore rebuilds the sync clocks and queue of every P4 table',
      () async {
    await seedLife();
    await _svc(target).restore(await _svc(source).createBackup());
    for (final t in [
      ..._p4Tables,
      'habits',
      'habit_completions',
      'habit_skips'
    ]) {
      final rows = await target.customSelect('SELECT id, hlc FROM $t').get();
      if (rows.isEmpty) continue; // habit_challenges etc. all seeded; skips too
      for (final r in rows) {
        final clocks = await target.customSelect(
          'SELECT hlc FROM sync_field_clock WHERE entity_table = ? '
          'AND row_id = ?',
          variables: [
            Variable<String>(t),
            Variable<String>(r.read<String>('id')),
          ],
        ).get();
        expect(clocks, hasLength((await target.trackedColumns(t)).length),
            reason: t);
        for (final c in clocks) {
          expect(c.read<String>('hlc'), r.read<String>('hlc'), reason: t);
        }
      }
      expect(
        await one(target,
            "SELECT COUNT(*) FROM sync_outbox WHERE entity_table = '$t'"),
        rows.length,
        reason: '$t: the restored content is queued once',
      );
    }
    for (final t in _p4Tables) {
      expect(await one(target, 'SELECT COUNT(*) FROM $t'), greaterThan(0),
          reason: 'the seed reached $t');
    }
  });

  test(
      'a restored database still captures new writes and guards unstamped '
      'ones', () async {
    await seedLife();
    await _svc(target).restore(await _svc(source).createBackup());
    final sync = SyncContext(
      deviceId: DeviceId.generate(),
      wallClock: () => 1900000000000,
      last: await target.maxHlc(),
    );
    final habits =
        HabitRepository(target, sync, TombstoneService(target, sync));
    final h = (await habits.list()).first;
    await habits.update(h.id, name: const Value('Renamed'));
    expect(
        await one(
            target,
            "SELECT hlc FROM sync_field_clock WHERE entity_table = 'habits' "
            "AND row_id = '${h.id}' AND column_name = 'name'"),
        sync.lastIssued.toString());
    await expectLater(
      target.customStatement("UPDATE habits SET name = 'x'"),
      throwsA(anything),
    );
  });

  test('a v5 backup restores: no P4 rows, new columns defaulted', () async {
    await seedLife();
    final v5 = _asV5(await _svc(source).createBackup());
    expect((await _svc(target).inspect(v5)).schemaVersion, 5);
    await _svc(target).restore(v5);
    for (final t in _p4Tables) {
      expect(await one(target, 'SELECT COUNT(*) FROM $t'), 0, reason: t);
    }
    expect(await one(target, 'SELECT COUNT(*) FROM habits'), 3);
    expect(
        await one(target, 'SELECT COUNT(*) FROM habits WHERE position = 0'), 3);
    expect(
        await one(target,
            'SELECT COUNT(*) FROM habits WHERE stack_after_habit_id IS NOT NULL'),
        0);
    expect(
        await one(
            target,
            'SELECT COUNT(*) FROM tasks '
            'WHERE milestone_id IS NOT NULL'),
        0);
    expect(await target.foreignKeyViolations(), isEmpty);
  });
}
