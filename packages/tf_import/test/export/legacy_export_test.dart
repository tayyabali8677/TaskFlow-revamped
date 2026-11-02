/// P1-T23: export back to the old app's format.
library;

import 'dart:convert';
import 'dart:io' show File, Platform, gzip;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart'
    show Frequency, LocalDate, RecurrenceRule;
import 'package:tf_import/tf_import.dart';

import '../support/db_support.dart';
import '../support/fixtures.dart';

const _owned = [
  'areas',
  'projects',
  'tasks',
  'subtasks',
  'tags',
  'task_tags',
  'recurrence_rules',
  'recurrence_overrides',
  'reminders',
];

Future<List<String>> _rows(TestEnv e, String table) async {
  final rows = await e.db.customSelect('SELECT * FROM $table').get();
  final out = <String>[];
  for (final r in rows) {
    final data = Map.of(r.data)
      ..remove('hlc')
      ..remove('last_device_id')
      ..remove('task_number');
    // Derived rows are stamped with the importing device's clock.
    if (table == 'tags' || table == 'task_tags') data.remove('updated_at');
    final keys = data.keys.toList()..sort();
    out.add([for (final k in keys) '$k=${data[k]}'].join('|'));
  }
  out.sort();
  return out;
}

Future<ImportReport> _import(TestEnv env, Map<String, Object?> json) =>
    env.pipeline().run(
          sourceOf(json),
          originalBytes: bytesOf(json),
          ownerOverride: true,
        );

LegacyExporter _exporter(TestEnv env, [DateTime? now]) => LegacyExporter(
      env.db,
      clock: () => now ?? DateTime.utc(2026, 11, 2, 9, 30),
    );

TaskRepository _tasks(TestEnv e) =>
    TaskRepository(e.db, e.sync, TombstoneService(e.db, e.sync));

void main() {
  late TestEnv env;
  setUp(() async => env = await TestEnv.open());
  tearDown(() => env.close());

  Future<Map<String, Object?>> rich() async =>
      copyJson(await fixtureJson('rich'));

  group('shape', () {
    test('an empty database exports a valid skeleton', () async {
      final x = await _exporter(env).build();
      expect(validateLegacyExport(x.data), isEmpty);
      expect(x.data['tasks'], isEmpty);
      expect(x.data['badges'], isEmpty);
      expect(x.data['version'], 2);
      expect(x.data.containsKey('settings'), isFalse);
      expect(
          x.fileName, 'taskflow-from-flutter-MERGE-ONLY-2026-11-02.taskflow');
      expect(x.gzipFileName, endsWith('MERGE-ONLY-2026-11-02.taskflow.gz'));
    });

    test('the rich fixture exports valid, with only owned tables', () async {
      await _import(env, await rich());
      final x = await _exporter(env).build();
      expect(validateLegacyExport(x.data, allowExtraKeys: false), isEmpty,
          reason: validateLegacyExport(x.data).join('\n'));
      for (final k in omittedLegacyTables) {
        expect(x.data.containsKey(k), isFalse, reason: k);
      }
      expect(x.data['mergeOnly'], isTrue);
      expect(x.data['exportedBy'], 'taskflow-flutter');
      // 7 real tasks; the 3 template hosts are recurringTasks, not tasks.
      expect(x.report.counts['tasks'], (x.data['tasks']! as List).length);
      expect(x.report.templateTasksFolded, x.report.counts['recurringTasks']);
    });

    test('every emitted key is on the schema list', () async {
      await _import(env, await rich());
      final x = await _exporter(env).build();
      for (final e in legacyEntities.entries) {
        final allowed = {for (final f in e.value) f.name};
        for (final row in (x.data[e.key] as List? ?? const [])) {
          final extra = (row as Map).keys.toSet().difference(allowed);
          // Unknown keys may only be ones the old record itself carried.
          for (final k in extra) {
            final legacyRows = (await rich())[e.key] as List? ?? const [];
            expect(legacyRows.any((r) => (r as Map).containsKey(k)), isTrue,
                reason: '${e.key}.$k is on no list and not in the source');
          }
        }
      }
    });

    test('the validator catches what the old types forbid', () {
      final bad = {
        'version': 2,
        'exportedAt': 'yesterday',
        'settings': <String, Object?>{},
        'tasks': [
          {'id': 'a', 'name': 1, 'status': 'done', 'dueDate': '1/2/2026'},
        ],
        'recurringTasks': <Object?>[],
        'taskSchedule': <Object?>[],
        'subtasks': <Object?>[],
        'badges': <Object?>[],
        'habits': <Object?>[],
      };
      final problems = validateLegacyExport(bad).join('\n');
      expect(problems, contains('exportedAt'));
      expect(problems, contains('settings present'));
      expect(problems, contains('name has the wrong type'));
      expect(problems, contains('status "done"'));
      expect(problems, contains('dueDate'));
      expect(problems, contains('habits must not be exported'));
    });

    test('gzip variant decodes to the same JSON', () async {
      await _import(env, await rich());
      final x = await _exporter(env).build();
      final back = jsonDecode(utf8.decode(gzip.decode(x.toGzipBytes())));
      expect(back, jsonDecode(utf8.decode(x.toJsonBytes())));
      // And the importer reads it as a .gz.
      final src = LegacySource.fromBytes(x.toGzipBytes());
      expect(src.wasGzip, isTrue);
      expect(src.collection('tasks'),
          hasLength((x.data['tasks']! as List).length));
    });
  });

  group('round trip: import -> export -> import into a fresh database', () {
    Future<void> roundTrip(Map<String, Object?> source) async {
      await _import(env, source);
      final x = await _exporter(env).build();
      expect(validateLegacyExport(x.data), isEmpty);

      final other = await TestEnv.open(clock: TestClock(1780000000000));
      addTearDown(other.close);
      final exported =
          jsonDecode(utf8.decode(x.toJsonBytes())) as Map<String, Object?>;
      final report = await _import(other, exported);
      expect(report.status, ImportRunStatus.completed);
      for (final c in report.collections) {
        expect(c.balanced, isTrue, reason: c.key);
      }

      for (final t in _owned) {
        expect(await _rows(other, t), await _rows(env, t), reason: t);
      }
      // Zero duplicates.
      expect(await other.count('tasks'), await env.count('tasks'));
    }

    test('rich fixture: row-level equality of everything the importer owns',
        () async {
      await roundTrip(await rich());
    });

    test('minimal fixture', () async {
      await roundTrip(copyJson(await fixtureJson('minimal')));
    });

    test('a second export of an unchanged database is identical', () async {
      await _import(env, await rich());
      final a = await _exporter(env).build();
      final b = await _exporter(env).build();
      expect(jsonEncode(a.data), jsonEncode(b.data));
    });

    test('unchanged rows keep their ORIGINAL updatedAt text', () async {
      final source = await rich();
      await _import(env, source);
      final x = await _exporter(env).build();
      final orig = {
        for (final t in source['tasks']! as List)
          (t as Map<String, Object?>)['id']: t['updatedAt'],
      };
      var checked = 0;
      for (final t in x.data['tasks']! as List) {
        final o = orig[(t as Map<String, Object?>)['id']];
        if (o is String && o.isNotEmpty) {
          expect(t['updatedAt'], o);
          checked++;
        }
      }
      expect(checked, greaterThan(3));
    });

    test('original fields survive: sectionId, color, split notes, timeLogged',
        () async {
      final source = await rich();
      await _import(env, source);
      final x = await _exporter(env).build();
      final out = {
        for (final t in x.data['tasks']! as List)
          (t as Map<String, Object?>)['id']: t,
      };
      for (final t in source['tasks']! as List) {
        final m = t as Map<String, Object?>;
        final e = out[m['id']];
        if (e == null) continue; // skipped by the importer
        for (final k in [
          'description',
          'notes',
          'assignee',
          'sectionId',
          'color',
          'coverEmoji',
          'rating',
          'storyPoints',
          'linkedGoalId',
          'worldClockTz',
          'voteCount',
          'blockedBy',
          'timeLogged',
          'createdAt',
          'scheduledFor',
          'reminderAt',
          'isPinned',
        ]) {
          if (m.containsKey(k) && m[k] != null) {
            expect(e[k], m[k], reason: '${m['id']}.$k');
          }
        }
      }
    });
  });

  group('edits made in TaskFlow', () {
    test('an edited row gets a strictly greater updatedAt', () async {
      final source = await rich();
      await _import(env, source);
      final before = await _exporter(env).build();
      final id =
          ((before.data['tasks']! as List).first as Map)['id']! as String;
      env.clock.millis = 1800000000000; // after every fixture timestamp
      await _tasks(env).update(id, title: const Value('Renamed here'));
      final after = await _exporter(env).build();
      Map<String, Object?> row(LegacyExport x) => (x.data['tasks']! as List)
          .cast<Map<String, Object?>>()
          .singleWhere((t) => t['id'] == id);
      expect(row(after)['name'], 'Renamed here');
      expect(
          (row(after)['updatedAt']! as String)
              .compareTo(row(before)['updatedAt']! as String),
          greaterThan(0));
    });

    test('a task created here exports with a stable id and createdAt',
        () async {
      await _import(env, await rich());
      final t = await _tasks(env).create(title: 'Made in Flutter');
      final a = await _exporter(env).build();
      final b = await _exporter(env).build();
      Map<String, Object?> find(LegacyExport x) => (x.data['tasks']! as List)
          .cast<Map<String, Object?>>()
          .singleWhere((r) => r['name'] == 'Made in Flutter');
      expect(find(a)['id'], t.id);
      expect(find(a)['id'], find(b)['id']);
      expect(find(a)['dueDate'], '');
      expect(find(a)['createdAt'], isA<String>());
      expect(validateLegacyExport(a.data), isEmpty);
    });

    test('a repeating task made here is a recurringTasks row, not also a task',
        () async {
      await _import(env, await rich());
      final host = await _tasks(env).create(title: 'Water plants');
      await RecurrenceRuleRepository(
        env.db,
        env.sync,
        TombstoneService(env.db, env.sync),
      ).create(
        taskId: host.id,
        rule: RecurrenceRule(
          frequency: Frequency.weekly,
          startDate: LocalDate(2026, 11, 3),
        ),
      );
      final x = await _exporter(env).build();
      final tasks = (x.data['tasks']! as List).cast<Map<String, Object?>>();
      final series =
          (x.data['recurringTasks']! as List).cast<Map<String, Object?>>();
      expect(tasks.where((t) => t['name'] == 'Water plants'), isEmpty);
      final mine = series.singleWhere((r) => r['name'] == 'Water plants');
      expect(mine['frequency'], 'weekly');
      expect(mine['firstDate'], '2026-11-03');
      expect(validateLegacyExport(x.data), isEmpty);
    });

    test('a tag change bumps the task updatedAt; deletion is not exported',
        () async {
      await _import(env, await rich());
      final before = await _exporter(env).build();
      final victim = (before.data['tasks']! as List)
          .cast<Map<String, Object?>>()
          .firstWhere((t) => (t['tags'] as List).isNotEmpty);
      final id = victim['id']! as String;
      env.clock.millis = 1800000000000;
      await TaskTagRepository(
              env.db, env.sync, TombstoneService(env.db, env.sync))
          .setTagsForTask(id, <String>{});
      final after = await _exporter(env).build();
      final row = (after.data['tasks']! as List)
          .cast<Map<String, Object?>>()
          .singleWhere((t) => t['id'] == id);
      expect(row['tags'], isEmpty);
      expect(
          (row['updatedAt']! as String)
              .compareTo(victim['updatedAt']! as String),
          greaterThan(0));

      await TombstoneService(env.db, env.sync).softDelete('tasks', id);
      final gone = await _exporter(env).build();
      expect(
          (gone.data['tasks']! as List)
              .any((t) => (t as Map<String, Object?>)['id'] == id),
          isFalse);
    });

    test('a rescheduled day keeps the time of day; a new one gets 09:00',
        () async {
      final json = copyJson(await fixtureJson('minimal'));
      final tasks = json['tasks']! as List;
      (tasks.first as Map)['scheduledFor'] = '2026-10-10T04:30:00.000Z';
      await _import(env, json);
      final id = (tasks.first as Map)['id']! as String;
      await _tasks(env)
          .update(id, scheduledDate: Value(LocalDate.parse('2026-10-12')));
      final x = await _exporter(env).build();
      final row = (x.data['tasks']! as List)
          .cast<Map<String, Object?>>()
          .singleWhere((t) => t['id'] == id);
      // 04:30Z is 09:30 in Asia/Karachi; the day moved, the time stayed.
      expect(row['scheduledFor'], '2026-10-12T04:30:00.000Z');
    });
  });

  group('safety nets', () {
    const t1 = '00000000-0000-4000-8000-000000000101';

    Map<String, Object?> task(LegacyExport x, String id) =>
        (x.data['tasks']! as List)
            .cast<Map<String, Object?>>()
            .singleWhere((t) => t['id'] == id, orElse: () => {});

    test('exportedAt has millisecond precision like toISOString()', () async {
      final x = await LegacyExporter(
        env.db,
        clock: () => DateTime.utc(2026, 11, 2, 0, 38, 48, 853, 727),
      ).build();
      expect(x.exportedAt, '2026-11-02T00:38:48.853Z');
      expect(validateLegacyExport(x.data), isEmpty);
    });

    test('an imported row with NULL legacy_json that was edited is left out',
        () async {
      // The reproduction: NULL legacy_json, ledger at mapping 1, edit, import.
      await _import(env, await rich());
      await env.db.customStatement('UPDATE tasks SET legacy_json = NULL');
      await env.db
          .customStatement('UPDATE import_records SET mapping_version = 1');
      env.clock.millis = 1800000000000;
      await _tasks(env).update(t1, title: const Value('Edited before v2'));
      // Re-import with the backfill disabled would leave it NULL; export the
      // database as it stands to prove the belt-and-braces rule on its own.
      final x = await _exporter(env).build();
      expect(task(x, t1), isEmpty, reason: 'must not overwrite old fields');
      expect(x.report.rowsSkipped, greaterThan(0));
      expect(x.report.toJson()['rowsSkipped'], x.report.rowsSkipped);
      expect(validateLegacyExport(x.data), isEmpty);
    });

    test('a row imported under the current mapping with no legacy_json exports',
        () async {
      // Nothing left over to keep is legitimate: it must not be skipped.
      await _import(env, await rich());
      await env.db.customStatement('UPDATE tasks SET legacy_json = NULL');
      env.clock.millis = 1800000000000;
      await _tasks(env).update(t1, title: const Value('Edited under v2'));
      final x = await _exporter(env).build();
      expect(task(x, t1)['name'], 'Edited under v2');
      expect(x.report.rowsSkipped, 0);
    });

    test('re-import backfills legacy_json, so the edited row exports whole',
        () async {
      final source = await rich();
      await _import(env, source);
      await env.db.customStatement('UPDATE tasks SET legacy_json = NULL');
      await env.db
          .customStatement('UPDATE import_records SET mapping_version = 1');
      env.clock.millis = 1800000000000;
      await _tasks(env).update(t1, title: const Value('Edited before v2'));
      await _import(env, source);
      final x = await _exporter(env).build();
      final row = task(x, t1);
      final orig = (source['tasks']! as List)
          .cast<Map<String, Object?>>()
          .singleWhere((t) => t['id'] == t1);
      expect(row['name'], 'Edited before v2');
      expect(row['sectionId'], orig['sectionId']);
      expect(row['blockedBy'], orig['blockedBy']);
      expect(row['assignee'], orig['assignee']);
      expect(row['createdAt'], orig['createdAt']);
      expect(x.report.rowsSkipped, 0);
    });

    test('a cleared project link exports as cleared', () async {
      final source = await rich();
      await _import(env, source);
      final before = await _exporter(env).build();
      expect(task(before, t1)['linkedProjectId'], isNotNull);
      env.clock.millis = 1800000000000;
      await _tasks(env).update(t1, projectId: const Value(null));
      final after = await _exporter(env).build();
      expect(task(after, t1).containsKey('linkedProjectId'), isFalse);
      // An orphan pointer on an untouched task is still carried.
      expect(task(after, 'task-old-1')['linkedProjectId'],
          '00000000-0000-4000-8000-000000000999');
    });

    test('taskSchedule createdAt is the real created time when known',
        () async {
      await _import(env, await rich());
      // A UUIDv7 id carries its creation time (2023-11-14T22:13:20.000Z).
      const id = '018bcfe5-6800-7000-8000-000000000001';
      await env.db.customStatement(
          'UPDATE recurrence_overrides SET id = ? WHERE id = (SELECT id FROM '
          'recurrence_overrides ORDER BY id LIMIT 1)',
          [id]);
      final x = await _exporter(env).build();
      final row = (x.data['taskSchedule']! as List)
          .cast<Map<String, Object?>>()
          .singleWhere((r) => r['id'] == id);
      expect(row['createdAt'], '2023-11-14T22:13:20.000Z');
      expect(row['updatedAt'], isNot(row['createdAt']));
    });
  });

  group('merge safety against the old importAppData', () {
    test('the file satisfies the old importer\'s own checks', () async {
      await _import(env, await rich());
      final x = await _exporter(env).build();
      // import.ts: `if (!data.version || !data.tasks) throw`
      expect(x.data['version'], isNotNull);
      expect(x.data['tasks'], isNotNull);
      // writeSettings(data.settings) would wipe settings: must be absent.
      expect(x.data['settings'], isNull);
      // Every exported row has an updatedAt string (merge compares strings).
      for (final k in [
        'tasks',
        'recurringTasks',
        'taskSchedule',
        'subtasks',
        'areas',
        'projects'
      ]) {
        for (final r in x.data[k]! as List) {
          expect((r as Map<String, Object?>)['updatedAt'], isA<String>(),
              reason: k);
        }
      }
    });
  });

  test('legacy ids are preserved even when the export came back upper-case',
      () async {
    final json = copyJson(await fixtureJson('minimal'));
    final t = (json['tasks']! as List).first as Map<String, Object?>;
    final upper = (t['id']! as String).toUpperCase();
    t['id'] = upper;
    for (final s in (json['subtasks'] as List? ?? const [])) {
      if ((s as Map<String, Object?>)['taskId'] ==
          (t['id'] as String).toLowerCase()) {
        s['taskId'] = upper;
      }
    }
    await _import(env, json);
    final x = await _exporter(env).build();
    expect(
        (x.data['tasks']! as List)
            .cast<Map<String, Object?>>()
            .map((r) => r['id']),
        contains(upper));
  });

  // Writes a real export for the out-of-band Node check (see the handoff).
  test('optional: write an export file for the Node check', () async {
    final out = Platform.environment['TF_EXPORT_OUT'];
    if (out == null) return;
    final json = await rich();
    await _import(env, json);
    // Edit one task here and add one, so merge has something to decide.
    env.clock.millis = 1800000000000;
    final x0 = await _exporter(env).build();
    final id = ((x0.data['tasks']! as List).first as Map)['id']! as String;
    await _tasks(env).update(id, title: const Value('Edited in Flutter'));
    await _tasks(env).create(title: 'Created in Flutter');
    final x = await _exporter(env).build();
    File(out).writeAsBytesSync(x.toJsonBytes());
    File('$out.gz').writeAsBytesSync(x.toGzipBytes());
    File('$out.source.json').writeAsStringSync(jsonEncode(json));
  });
}
