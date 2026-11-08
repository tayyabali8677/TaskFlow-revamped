/// Backup and restore of the schema v9 tables (P7): every new table travels in
/// a backup, tombstones included, the award record restores intact (and its
/// guards are back afterwards), and a v8 backup restores into v9.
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
    BackupService(db, appVersion: 't', now: () => DateTime.utc(2026, 11, 8));

const _p7Tables = [
  'custom_field_defs',
  'custom_field_values',
  'assignees',
  'task_votes',
  'task_relations',
  'sprints',
  'sprint_tasks',
  'whiteboards',
  'whiteboard_elements',
  'xp_events',
  'badges',
  'rpg_cards',
  'rpg_profiles',
  'rpg_programs',
  'rpg_program_days',
  'automation_rules',
  'automation_logs',
  'scheduled_triggers',
  'activity_log',
  'subjects',
  'assignments',
  'exams',
  'study_logs',
  'dashboard_widgets',
];

/// Turns a current backup into the shape a v8 build wrote: the twenty-four
/// tables are absent and `tasks` lacks the two new columns.
Uint8List _asV8(Uint8List bytes) {
  final doc =
      jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>;
  doc['schemaVersion'] = 8;
  final tables = doc['tables']! as Map<String, Object?>;
  final counts = doc['counts']! as Map<String, Object?>;
  for (final t in _p7Tables) {
    tables.remove(t);
    counts.remove(t);
  }
  for (final r in (tables['tasks']! as List).cast<Map<String, Object?>>()) {
    r
      ..remove('assignee_id')
      ..remove('story_points');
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

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    sf = Fixture(openTestDatabase());
    source = sf.db;
    await sf.installDevice();
    target = openTestDatabase();
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  Future<int> one(TaskFlowDatabase db, String sql) async =>
      (await db.customSelect(sql).getSingle()).data.values.first! as int;

  /// A little of everything, with a tombstone in each family that has them.
  Future<void> seed() async {
    final t = TombstoneService(source, sf.sync);
    final awards = RpgAwardRepository(source, sf.sync);
    final awarder =
        RpgAwarder(source, awards, now: () => DateTime(2026, 11, 3, 10));
    final tasks = TaskRepository(source, sf.sync, t, listener: awarder);
    final a = await tasks.create(title: 'a', dueDate: LocalDate(2026, 11, 3));
    final b = await tasks.create(title: 'b');
    await tasks.complete(a.id);

    final fields = CustomFieldRepository(source, sf.sync, t);
    final f = await fields.createField(name: 'Effort', fieldType: 'number');
    await fields.setValue(a.id, f.id, '5');
    await fields.setValue(b.id, f.id, '8');
    await fields.clearValue(b.id, f.id);

    final people = AssigneeRepository(source, sf.sync, t);
    final p = await people.create(name: 'Ana');
    await people.assign(a.id, p.id);

    final votes = VoteRepository(source, sf.sync, t);
    await votes.add(a.id);
    await votes.add(a.id, voterId: 'old');
    await votes.remove(a.id, voterId: 'old');

    await TaskRelationRepository(source, sf.sync, t)
        .add(a.id, b.id, 'blocked_by');

    final sprints = SprintRepository(source, sf.sync, t);
    final s = await sprints.create(
        name: 'S1',
        startDate: LocalDate(2026, 11, 2),
        endDate: LocalDate(2026, 11, 15));
    await sprints.addTask(s.id, a.id);
    await sprints.setStoryPoints(a.id, 5);

    final wb = WhiteboardRepository(source, sf.sync, t);
    final board = await wb.createBoard(title: 'Plan');
    final e1 = await wb.addElement(
        boardId: board.id, kind: 'sticky', content: 'hello', x: 1.5);
    final e2 = await wb.addElement(boardId: board.id, kind: 'rectangle');
    await wb.deleteElement(e2.id);
    expect(e1.id, isNotEmpty);

    await awards.saveProfile(displayName: const Value('Hero'));
    final programs = RpgProgramRepository(source, sf.sync, t, awarder: awarder);
    final prog = await programs.start(startDate: LocalDate(2026, 11, 3));
    await programs.checkIn(prog.id, today: LocalDate(2026, 11, 3), note: 'n');

    final autoRules = AutomationRuleRepository(source, sf.sync, t);
    await autoRules.create(
        name: 'r',
        trigger: const TaskCreatedTrigger(),
        actions: [const ChangePriorityAction(Priority.high)]);
    await AutomationLogRepository(source, sf.sync).append([
      AutomationLogEntry(
        ruleId: 'r1',
        ruleName: 'r',
        eventKey: 'e',
        actionIndex: 0,
        status: RunStatus.success,
        message: 'ok',
        atMs: 1,
        occurredOn: LocalDate(2026, 11, 3),
      ),
    ]);
    await ScheduledTriggerRepository(
            source, sf.sync, t, MemoryPreferenceStore())
        .create(name: 'stand', minuteOfDay: 540);
    await ActivityRepository(source, sf.sync).record(
        action: ActivityAction.created,
        entityType: 'task',
        entityId: a.id,
        entityName: 'a');

    final subj = await SubjectRepository(source, sf.sync, t)
        .create(name: 'Anatomy', creditsTenths: 30);
    await AssignmentRepository(source, sf.sync, t)
        .create(subjectId: subj.id, title: 'HW');
    await ExamRepository(source, sf.sync, t)
        .create(subjectId: subj.id, examDate: LocalDate(2026, 12, 1));
    await StudyLogRepository(source, sf.sync, t)
        .add(subjectId: subj.id, minutes: 30, onDate: LocalDate(2026, 11, 3));
    await DashboardWidgetRepository(source, sf.sync, t)
        .add(kind: 'today_tasks');
  }

  test('every P7 table is in a backup, parents before children', () {
    final tables = backupTablesInInsertOrder();
    expect(tables, containsAll(_p7Tables));
    for (final pair in [
      ['tasks', 'custom_field_values'],
      ['custom_field_defs', 'custom_field_values'],
      ['tasks', 'task_votes'],
      ['tasks', 'task_relations'],
      ['sprints', 'sprint_tasks'],
      ['whiteboards', 'whiteboard_elements'],
      ['rpg_programs', 'rpg_program_days'],
    ]) {
      expect(tables.indexOf(pair[0]), lessThan(tables.indexOf(pair[1])),
          reason: '${pair[0]} before ${pair[1]}');
    }
  });

  test('a restore is identical, tombstones included', () async {
    await seed();
    for (final t in _p7Tables) {
      expect(await one(source, 'SELECT COUNT(*) FROM $t'), greaterThan(0),
          reason: '$t was seeded');
    }
    await _svc(target).restore(await _svc(source).createBackup());
    expect(canonicalJson(await target.dumpAll()),
        canonicalJson(await source.dumpAll()));
    expect(
        await one(target,
            'SELECT COUNT(*) FROM task_votes WHERE deleted_at IS NOT NULL'),
        1,
        reason: 'a removed vote stays a tombstone');
    expect(
        await one(target,
            'SELECT COUNT(*) FROM whiteboard_elements WHERE deleted_at IS NOT NULL'),
        1);
    expect(await target.foreignKeyViolations(), isEmpty);
  });

  test('the award record restores intact and every figure is the same',
      () async {
    await seed();
    await _svc(target).restore(await _svc(source).createBackup());
    final a = await RpgAwardRepository(source, sf.sync).ledger();
    final b = await RpgAwardRepository(target, Fixture(target).sync).ledger();
    expect(b.totalXp, a.totalXp);
    expect(b.level, a.level);
    expect(b.statTotals, a.statTotals);
    expect(b.records.map((r) => r.id.toString()),
        a.records.map((r) => r.id.toString()));
  });

  test('a restore rebuilds the sync clocks and queue of every P7 table',
      () async {
    await seed();
    await _svc(target).restore(await _svc(source).createBackup());
    for (final t in _p7Tables) {
      final rows = await target.customSelect('SELECT id FROM $t').get();
      expect(rows, isNotEmpty, reason: t);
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
      }
      expect(
          await one(target,
              "SELECT COUNT(*) FROM sync_outbox WHERE entity_table = '$t'"),
          rows.length,
          reason: '$t: the restored content is queued once');
    }
  });

  test('the guards are back after a restore: a restored award is immutable',
      () async {
    await seed();
    await _svc(target).restore(await _svc(source).createBackup());
    await expectLater(
      target.customStatement('UPDATE xp_events SET xp = 1'),
      throwsA(predicate((e) => '$e'.contains('tf_append'))),
    );
    await expectLater(
      target.customStatement('UPDATE badges SET deleted_at = 1'),
      throwsA(predicate((e) => '$e'.contains('tf_append'))),
    );
  });

  test('a v8 backup restores into v9: tasks keep their rows, new tables empty',
      () async {
    await seed();
    final v8 = _asV8(await _svc(source).createBackup());
    await _svc(target).restore(v8);
    expect(await one(target, 'SELECT COUNT(*) FROM tasks'), 2);
    expect(
        await one(
            target,
            'SELECT COUNT(*) FROM tasks WHERE assignee_id IS NULL AND '
            'story_points IS NULL'),
        2);
    for (final t in _p7Tables) {
      expect(await one(target, 'SELECT COUNT(*) FROM $t'), 0, reason: t);
    }
    expect(await target.foreignKeyViolations(), isEmpty);
  });

  test('a backup whose award breaks a rule is refused whole', () async {
    await seed();
    final doc =
        jsonDecode(utf8.decode(gzip.decode(await _svc(source).createBackup())))
            as Map<String, Object?>;
    final tables = doc['tables']! as Map<String, Object?>;
    ((tables['xp_events']! as List).first as Map<String, Object?>)['xp'] = -5;
    doc['sha256'] = crypto.sha256
        .convert(utf8.encode(canonicalJson(doc['tables'])))
        .toString();
    final bad = Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));
    final before = canonicalJson(await target.dumpAll());
    await expectLater(_svc(target).restore(bad), throwsA(anything));
    expect(canonicalJson(await target.dumpAll()), before,
        reason: 'the database is untouched');
  });
}
