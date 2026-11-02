/// P1-T24: importer v2 (mapping version 2) and re-run semantics.
library;

import 'dart:convert';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_import/tf_import.dart';

import '../support/db_support.dart';

const _t1 = '00000000-0000-4000-8000-000000000a01';
const _t2 = '00000000-0000-4000-8000-000000000a02';
const _t3 = '00000000-0000-4000-8000-000000000a03';
const _rec = '00000000-0000-4000-8000-000000000b01';
const _sub = '00000000-0000-4000-8000-000000000c01';

Map<String, Object?> fixture() => {
      'version': 2,
      'exportedAt': '2026-10-30T10:00:00.000Z',
      'settings': <String, Object?>{},
      'tasks': [
        {
          'id': _t1,
          'name': 'Pay rent',
          'description': 'desc',
          'notes': 'n',
          'status': 'not_started',
          'priority': 'high',
          'category': 'home',
          'assignee': 'me',
          'dueDate': '2026-11-20',
          'startDate': '2026-11-15',
          'tags': ['Money', 'monthly'],
          'timeLogged': 12,
          'timeEstimate': 45,
          'scheduledFor': null,
          'isPinned': true,
          'reminderAt': '2027-01-05T04:00:00.000Z',
          'blockedBy': <String>[],
          'sectionId': 's1',
          'createdAt': '2026-09-01T08:00:00.000Z',
          'updatedAt': '2026-10-01T08:00:00.000Z',
        },
        {
          'id': _t2,
          'name': 'Call mum',
          'description': '',
          'notes': '',
          'status': 'pending',
          'priority': 'medium',
          'category': '',
          'assignee': '',
          'dueDate': '',
          'tags': ['money'],
          'timeLogged': 0,
          'timeEstimate': 0,
          'scheduledFor': null,
          'createdAt': '2026-09-02T08:00:00.000Z',
          'updatedAt': '2026-10-02T08:00:00.000Z',
        },
        {
          'id': _t3,
          'name': 'Dated but filed long ago',
          'description': '',
          'notes': '',
          'status': 'not_started',
          'priority': 'low',
          'category': '',
          'assignee': '',
          'dueDate': '2026-12-01',
          'tags': <String>[],
          'timeLogged': 0,
          'timeEstimate': 0,
          'scheduledFor': null,
          'createdAt': '2026-01-01T08:00:00.000Z',
          'updatedAt': '2026-01-01T08:00:00.000Z',
        },
      ],
      'subtasks': [
        {
          'id': _sub,
          'taskId': _t1,
          'name': 'Find card',
          'isDone': false,
          'sortOrder': 0,
          'createdAt': '2026-09-01T08:00:00.000Z',
          'updatedAt': '2026-10-01T08:00:00.000Z',
        },
      ],
      'recurringTasks': [
        {
          'id': _rec,
          'name': 'Water plants',
          'frequency': 'weekly',
          'interval': 1,
          'firstDate': '2026-10-01',
          'category': 'home',
          'priority': 'low',
          'assignee': 'me',
          'isActive': false,
          'autoAdvance': true,
          'createdAt': '2026-09-01T08:00:00.000Z',
          'updatedAt': '2026-10-01T08:00:00.000Z',
        },
      ],
      'taskSchedule': [
        for (final d in ['2026-10-08', '2026-10-15'])
          {
            'id': '00000000-0000-4000-8000-000000000d${d.substring(8)}',
            'recurringId': _rec,
            'occurrenceDate': d,
            'status': 'completed',
            'overridePriority': null,
            'overrideAssignee': null,
            'overrideDate': null,
            'notes': '',
            'createdAt': '2026-10-01T08:00:00.000Z',
            'updatedAt': '2026-10-16T08:00:00.000Z',
          },
      ],
      'badges': [],
    };

void main() {
  late TestEnv env;
  setUp(() async => env = await TestEnv.open());
  tearDown(() => env.close());

  Future<ImportReport> run([Map<String, Object?>? json]) {
    final j = json ?? fixture();
    return env.pipeline().run(sourceOf(j), originalBytes: bytesOf(j));
  }

  Future<Map<String, Object?>> legacyJson(String table, String id) async {
    final text = await env.value<String>(table, id, 'legacy_json');
    return jsonDecode(text!) as Map<String, Object?>;
  }

  test('counts match and nothing is lost: v3 columns are filled', () async {
    final r = await run();
    expect(r.status, ImportRunStatus.completed);
    expect(await env.count('tasks'), 4); // 3 + 1 template host
    expect(await env.count('tags'), 2);
    expect(await env.count('task_tags'), 3);
    expect(await env.count('recurrence_overrides'), 2);
    expect(await env.count('reminders'), 1);

    expect(await env.value<String>('tasks', _t1, 'category'), 'home');
    expect(await env.value<String>('tasks', _t1, 'start_date'), '2026-11-15');
    expect(await env.value<int>('tasks', _t1, 'estimate_minutes'), 45);
    expect(await env.value<int>('tasks', _t1, 'is_pinned'), 1);
    expect(await env.value<int>('tasks', _t2, 'estimate_minutes'), isNull);
    expect(await env.value<int>('tasks', _t1, 'is_template'), 0);
  });

  test('legacy_json carries createdAt, category and the unmapped fields',
      () async {
    await run();
    final j = await legacyJson('tasks', _t1);
    expect(j['createdAt'], '2026-09-01T08:00:00.000Z');
    expect(j['category'], 'home');
    expect(j['assignee'], 'me');
    expect(j['sectionId'], 's1');
    expect(j['timeLogged'], 12);
    expect(j['description'], 'desc');
    expect(j['notes'], 'n');
    expect(j['updatedAt'], '2026-10-01T08:00:00.000Z');
    expect(j.containsKey('name'), isFalse);
    expect(j.containsKey('dueDate'), isFalse);
  });

  test('dated unfiled imported tasks are NOT mistaken for new in the Inbox',
      () async {
    await run();
    final repo =
        TaskRepository(env.db, env.sync, TombstoneService(env.db, env.sync));
    final now = DateTime.utc(2026, 11, 1);
    final row = await (env.db.select(env.db.tasks)
          ..where((t) => t.id.equals(_t3)))
        .getSingle();
    expect(taskCreatedAt(row, now: now), DateTime.utc(2026, 1, 1, 8));
    expect(repo, isNotNull);
  });

  test('hosts are templates; paused rule from isActive=false; rule json',
      () async {
    await run();
    final hosts = await env.db
        .customSelect('SELECT id FROM tasks WHERE is_template = 1')
        .get();
    expect(hosts, hasLength(1));
    final rules = await env.db
        .customSelect('SELECT id, paused_at, legacy_json FROM recurrence_rules')
        .get();
    expect(rules.single.read<int?>('paused_at'), isNotNull);
    final j = jsonDecode(rules.single.read<String>('legacy_json')) as Map;
    expect(j['autoAdvance'], true);
    expect(j['assignee'], 'me');
    expect(j['category'], 'home');
  });

  test('reminderAt becomes an absolute reminder on the owner wall clock',
      () async {
    await run();
    final r = await env.db
        .customSelect('SELECT remind_date, remind_minute, mode FROM reminders')
        .getSingle();
    expect(r.read<String>('mode'), 'absolute');
    // 04:00Z is 09:00 in Asia/Karachi (UTC+5).
    expect(r.read<String>('remind_date'), '2027-01-05');
    expect(r.read<int>('remind_minute'), 9 * 60);
  });

  test('a second import creates zero rows and rewrites nothing', () async {
    await run();
    final before = await env.dump();
    final second = await run();
    expect(second.tables.every((t) => t.counts.writes == 0), isTrue,
        reason: second.toSummaryText());
    expect(await env.dump(), before);
  });

  group('reapply on mapping version bump', () {
    Future<void> pretendOldMapping() async {
      // What a v1 import left behind: no v3 columns, ledger at version 1.
      await env.db.customStatement(
          "UPDATE tasks SET category = NULL, estimate_minutes = NULL, "
          "is_pinned = 0, start_date = NULL, legacy_json = NULL");
      await env.db
          .customStatement('UPDATE import_records SET mapping_version = 1');
    }

    test('applies the fix to untouched rows', () async {
      await run();
      await pretendOldMapping();
      final report = await run();
      expect(report.status, ImportRunStatus.completed);
      final tasks = report.tables.singleWhere((t) => t.table == 'tasks');
      expect(tasks.counts.reapplied, greaterThanOrEqualTo(3));
      expect(await env.value<String>('tasks', _t1, 'category'), 'home');
      expect(await env.value<int>('tasks', _t1, 'estimate_minutes'), 45);
      expect(await legacyJson('tasks', _t3), contains('createdAt'));
      // And it settles: the next run changes nothing.
      final third = await run();
      expect(third.tables.every((t) => t.counts.writes == 0), isTrue);
    });

    test('never overwrites a row edited in TaskFlow; reports it', () async {
      await run();
      await pretendOldMapping();
      final repo =
          TaskRepository(env.db, env.sync, TombstoneService(env.db, env.sync));
      await repo.update(_t1, title: const Value('Pay rent (edited here)'));
      final report = await run();
      expect(await env.value<String>('tasks', _t1, 'title'),
          'Pay rent (edited here)');
      expect(await env.value<String>('tasks', _t1, 'estimate_minutes'), isNull,
          reason: 'edited row is held back');
      expect(await env.value<String>('tasks', _t2, 'legacy_json'), isNotNull);
      final tasks = report.tables.singleWhere((t) => t.table == 'tasks');
      expect(tasks.counts.conflictSkipped, 1);
      expect(report.notes.join(), contains('NOT applied'));
    });

    test('an edited row only gets legacy_json and category backfilled',
        () async {
      await run();
      await env.db.customStatement('UPDATE tasks SET legacy_json = NULL, '
          'category = NULL, estimate_minutes = NULL');
      await env.db
          .customStatement('UPDATE import_records SET mapping_version = 1');
      final repo =
          TaskRepository(env.db, env.sync, TombstoneService(env.db, env.sync));
      env.clock.millis += 300000;
      await repo.update(_t1, title: const Value('Pay rent (edited here)'));
      final hlcEdited = await env.value<String>('tasks', _t1, 'hlc');
      final updatedEdited = await env.value<int>('tasks', _t1, 'updated_at');

      await run();
      final lj = await legacyJson('tasks', _t1);
      expect(lj['sectionId'], 's1');
      expect(lj['blockedBy'], isEmpty);
      expect(await env.value<String>('tasks', _t1, 'category'), 'home');
      // Nothing the user owns moved.
      expect(await env.value<String>('tasks', _t1, 'title'),
          'Pay rent (edited here)');
      expect(await env.value<int>('tasks', _t1, 'estimate_minutes'), isNull);
      expect(await env.value<int>('tasks', _t1, 'updated_at'), updatedEdited);
      expect(await env.value<String>('tasks', _t1, 'hlc'), isNot(hlcEdited),
          reason: 'legacy_json is replicated, so it is stamped');

      // A value that is there is never overwritten.
      await env.db.customStatement(
          "UPDATE tasks SET legacy_json = '{\"keep\":1}', category = 'mine' "
          'WHERE id = ?',
          [_t1]);
      await run();
      expect(await legacyJson('tasks', _t1), {'keep': 1});
      expect(await env.value<String>('tasks', _t1, 'category'), 'mine');
    });

    test('a deleted row is not revived', () async {
      await run();
      await pretendOldMapping();
      final tomb = TombstoneService(env.db, env.sync);
      await tomb.softDelete('tasks', _t2);
      await run();
      expect(await env.count('tasks'), 3);
    });

    test('rows at the current version are left alone', () async {
      await run();
      await env.db
          .customStatement("UPDATE tasks SET category = 'changed-by-hand'");
      final report = await run();
      expect(report.tables.every((t) => t.counts.writes == 0), isTrue);
    });
  });

  test('dueDate empty string imports as null', () async {
    await run();
    expect(await env.value<String>('tasks', _t2, 'due_date'), isNull);
  });

  test('mappingChangedSince is scoped by collection and version', () {
    expect(mappingChangedSince(1, 'tasks'), isTrue);
    expect(mappingChangedSince(2, 'tasks'), isFalse);
    expect(mappingChangedSince(1, 'transactions'), isFalse);
    expect(mappingChangedSince(0, 'habits'), isFalse);
  });
}
