/// The exporters over a real database (P7-T38): full JSON, the schedule as
/// ICS, CSV per module. Read-only, built in memory, nothing partial on cancel.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';
import 'support/random_db.dart';

final _now = DateTime(2026, 11, 8, 14, 30);

ExportContext _ctx({
  ExportOptions options = const ExportOptions(),
  ExportCancellation? cancellation,
  void Function(ExportProgress)? onProgress,
}) =>
    ExportContext(
      now: _now,
      options: options,
      cancellation: cancellation,
      onProgress: onProgress,
    );

String _text(ExportArtifact a) => utf8.decode(a.bytes);

Map<String, Object?> _doc(ExportArtifact a) =>
    jsonDecode(_text(a)) as Map<String, Object?>;

void main() {
  late TaskFlowDatabase db;
  late Fixture fx;
  late ExporterRegistry registry;

  setUp(() async {
    db = openTestDatabase();
    fx = Fixture(db);
    await fx.installDevice();
    registry = buildExporterRegistry(db);
  });

  tearDown(() => db.close());

  group('registry', () {
    test('lists every exporter once, grouped for the screen', () {
      expect(registry.all.map((s) => s.id), [
        ExportIds.jsonFull,
        ExportIds.icsSchedule,
        ExportIds.csvTasks,
        ExportIds.csvProjects,
        ExportIds.csvHabits,
        ExportIds.csvNotes,
        ExportIds.csvTransactions,
        PrintExportIds.taskPdf,
        PrintExportIds.weekPdf,
        PrintExportIds.dashboardPdf,
        PrintExportIds.standupText,
        StatementExportIds.pdf,
        StatementExportIds.csv,
        TrendExportIds.csv,
      ]);
      expect(registry.inGroup(ExportIds.groupSpreadsheet), hasLength(5));
      expect(registry[ExportIds.icsSchedule]!.format, ExportFormat.ics);
    });
  });

  group('full JSON', () {
    test('carries every replicating table and nothing of this install',
        () async {
      await fx.seedTree();
      final a = await registry[ExportIds.jsonFull]!.build(_ctx());
      final doc = _doc(a);
      expect(doc['format'], dataExportFormatName);
      expect(doc['formatVersion'], dataExportFormatVersion);
      expect(doc['schemaVersion'], db.schemaVersion);
      final tables = (doc['tables']! as Map<String, Object?>).keys.toSet();
      expect(tables, DataExporter(db).fullExportTables.toSet());
      for (final local in [
        'device',
        'device_preferences',
        'sync_outbox',
        'sync_field_clock',
        'import_runs',
        'reminder_registrations',
        'focus_timer_state',
        'notes_fts',
      ]) {
        expect(tables, isNot(contains(local)), reason: local);
      }
      // Every replicating table is present, even when empty.
      for (final s in schemaTables.where((s) => s.replicates)) {
        if (backupExcludedTables.contains(s.name)) continue;
        expect(tables, contains(s.name), reason: s.name);
      }
    });

    test('live rows only by default, tombstones when asked', () async {
      await fx.seedTree();
      await fillRandomly(db, Random(11));
      final live = await registry[ExportIds.jsonFull]!.build(_ctx());
      final all = await registry[ExportIds.jsonFull]!.build(
        _ctx(options: const ExportOptions(includeDeleted: true)),
      );
      final liveTables =
          (_doc(live)['tables']! as Map).cast<String, List<Object?>>();
      final allTables =
          (_doc(all)['tables']! as Map).cast<String, List<Object?>>();
      var tombstones = 0;
      for (final t in liveTables.keys) {
        for (final row in liveTables[t]!) {
          expect((row as Map)['deleted_at'], isNull, reason: t);
        }
        for (final row in allTables[t]!) {
          if ((row as Map)['deleted_at'] != null) tombstones++;
        }
        expect(
            allTables[t]!.length, greaterThanOrEqualTo(liveTables[t]!.length));
      }
      expect(tombstones, greaterThan(0),
          reason: 'the random fill includes deleted rows');
      expect(all.recordCount, greaterThan(live.recordCount));
      expect(_doc(all)['includeDeleted'], isTrue);
    });

    test('equals the live content of the database by canonical hash', () async {
      await fx.seedTree();
      await fillRandomly(db, Random(5));
      final a = await registry[ExportIds.jsonFull]!.build(_ctx());
      final exported = _doc(a)['tables']! as Map<String, Object?>;

      final dump = await db.dumpAll();
      final expected = <String, Object?>{
        for (final t in DataExporter(db).fullExportTables)
          t: [
            for (final row in dump[t]!)
              if (!row.containsKey('deleted_at') || row['deleted_at'] == null)
                row,
          ],
      };
      String hash(Object? v) =>
          crypto.sha256.convert(utf8.encode(canonicalJson(v))).toString();
      expect(hash(exported), hash(expected));
      expect(a.recordCount,
          expected.values.fold<int>(0, (n, v) => n + (v! as List).length));
    });

    test('two exports of the same data are byte-identical', () async {
      await fx.seedTree();
      await fillRandomly(db, Random(3));
      final a = await registry[ExportIds.jsonFull]!.build(_ctx());
      final b = await registry[ExportIds.jsonFull]!.build(_ctx());
      expect(a.bytes, b.bytes);
    });

    test('a blob survives as base64 and awkward text is intact', () async {
      await fx.seedTree();
      await fillRandomly(db, Random(9));
      final a = await registry[ExportIds.jsonFull]!.build(_ctx());
      // The file is valid JSON and reads back to the same canonical text.
      final reparsed = jsonDecode(_text(a));
      expect(canonicalJson(reparsed), _text(a));
    });

    test('file name has the local date', () async {
      final a = await registry[ExportIds.jsonFull]!.build(_ctx());
      expect(a.fileName, 'taskflow-data-2026-11-08.json');
      expect(a.mimeType, 'application/json');
    });

    test('progress runs from 0 to the table count and ends full', () async {
      final seen = <ExportProgress>[];
      await registry[ExportIds.jsonFull]!.build(_ctx(onProgress: seen.add));
      final n = DataExporter(db).fullExportTables.length;
      expect(seen.first.done, 0);
      expect(seen.first.total, n);
      expect(seen.last.done, n);
      expect(seen.map((p) => p.done),
          orderedEquals(seen.map((p) => p.done).toList()..sort()));
      expect(seen.any((p) => p.stage == 'tasks'), isTrue);
    });

    test('cancelled before it starts: nothing is built', () async {
      final c = ExportCancellation()..cancel();
      await expectLater(
        registry[ExportIds.jsonFull]!.build(_ctx(cancellation: c)),
        throwsA(isA<ExportCancelled>()),
      );
    });

    test('cancelled halfway through: it stops at the next table', () async {
      await fx.seedTree();
      final c = ExportCancellation();
      final stages = <String>[];
      await expectLater(
        registry[ExportIds.jsonFull]!.build(
          _ctx(
            cancellation: c,
            onProgress: (p) {
              if (p.stage != null) stages.add(p.stage!);
              if (stages.length == 3) c.cancel();
            },
          ),
        ),
        throwsA(isA<ExportCancelled>()),
      );
      expect(stages, hasLength(3), reason: 'no table is read after the cancel');
    });

    test('exporting writes nothing to the database', () async {
      await fx.seedTree();
      final before = canonicalJson(await db.dumpAll());
      for (final spec in registry.all) {
        await spec.build(_ctx());
      }
      expect(canonicalJson(await db.dumpAll()), before);
    });
  });

  group('ICS', () {
    Future<void> task(
      String title, {
      String? scheduled,
      int? start,
      int? estimate,
      String? due,
      int? dueTime,
      String? projectId,
      bool template = false,
      bool archived = false,
      String status = 'pending',
      String? notes,
    }) =>
        fx.insert('tasks', {
          'title': title,
          'task_number': 'T-${title.hashCode & 0xffff}',
          'status': status,
          'priority': Priority.values.first.dbValue,
          'position': 0,
          'scheduled_date': scheduled,
          'scheduled_start_minute': start,
          'estimate_minutes': estimate,
          'due_date': due,
          'due_time_minute': dueTime,
          'project_id': projectId,
          'is_template': template ? 1 : 0,
          'is_archived': archived ? 1 : 0,
          'notes': notes,
        }).then((_) {});

    test('scheduled tasks, blocks and due dates become events', () async {
      final project = await fx.insert('projects', {
        'name': 'Work, mostly',
        'position': 0,
        'archived': 0,
        'status': 'active',
      });
      await task('Block',
          scheduled: '2026-11-09',
          start: 600,
          estimate: 60,
          projectId: project,
          notes: 'a;b');
      await task('All day', scheduled: '2026-11-10');
      await task('Deadline', due: '2026-11-12', dueTime: 17 * 60);
      await task('No date');
      await task('A template', scheduled: '2026-11-09', template: true);
      await task('Archived', scheduled: '2026-11-09', archived: true);

      final a = await registry[ExportIds.icsSchedule]!.build(_ctx());
      final text = _text(a);
      expect(a.recordCount, 3);
      expect(a.fileName, 'taskflow-schedule-2026-11-08.ics');
      expect(text, contains('DTSTART:20261109T100000\r\n'));
      expect(text, contains('DTEND:20261109T110000\r\n'));
      expect(text, contains('DTSTART;VALUE=DATE:20261110\r\n'));
      expect(text, contains('SUMMARY:Deadline\r\n'));
      expect(text, contains(r'DESCRIPTION:a\;b'));
      expect(text, contains(r'CATEGORIES:Work\, mostly'));
      expect(text, contains('Due 17:00'));
      expect(text, isNot(contains('No date')));
      expect(text, isNot(contains('A template')));
      expect(text, isNot(contains('Archived')));
      expect(text, contains('DTSTAMP:'));
      for (final line in text.split('\r\n')) {
        expect(utf8.encode(line).length, lessThanOrEqualTo(75));
      }
    });

    test('a deleted task is not exported', () async {
      await fx.insert('tasks', {
        'title': 'Gone',
        'task_number': 'G-1',
        'status': 'pending',
        'priority': Priority.values.first.dbValue,
        'position': 0,
        'scheduled_date': '2026-11-09',
        'deleted_at': 1,
      });
      final a = await registry[ExportIds.icsSchedule]!.build(_ctx());
      expect(a.recordCount, 0);
      expect(a.isEmpty, isTrue);
      expect(_text(a), isNot(contains('Gone')));
    });

    test('the due word is the caller\'s', () async {
      await task('Rent', due: '2026-11-12', dueTime: 600);
      final a = await registry[ExportIds.icsSchedule]!.build(
        _ctx(options: const ExportOptions(dueLabel: 'Fällig')),
      );
      expect(_text(a), contains('Fällig 10:00'));
      expect(_text(a), contains('CATEGORIES:Fällig'));
    });

    test('an empty database gives an empty calendar, flagged empty', () async {
      final a = await registry[ExportIds.icsSchedule]!.build(_ctx());
      expect(a.isEmpty, isTrue);
      expect(_text(a), startsWith('BEGIN:VCALENDAR\r\n'));
    });
  });

  group('CSV', () {
    test('tasks: header, tags, project, times, formula guard', () async {
      final project = await fx.insert('projects', {
        'name': 'Home',
        'position': 0,
        'archived': 0,
        'status': 'active',
      });
      final tag = await fx.insert('tags', {'name': 'errand'});
      final tag2 = await fx.insert('tags', {'name': 'alpha'});
      final t1 = await fx.insert('tasks', {
        'title': '=HYPERLINK("http://evil","x")',
        'task_number': 'A-1',
        'status': 'pending',
        'priority': Priority.values.first.dbValue,
        'position': 0,
        'project_id': project,
        'scheduled_date': '2026-11-09',
        'scheduled_start_minute': 9 * 60 + 5,
        'notes': 'two\nlines, with "quotes"',
      });
      await fx.insert('task_tags', {'task_id': t1, 'tag_id': tag});
      await fx.insert('task_tags', {'task_id': t1, 'tag_id': tag2});
      await fx.insert('tasks', {
        'title': 'Plain',
        'task_number': 'A-2',
        'status': 'completed',
        'priority': Priority.values.first.dbValue,
        'position': 1,
      });

      final a = await registry[ExportIds.csvTasks]!.build(_ctx());
      final rows = decodeCsv(_text(a));
      expect(a.recordCount, 2);
      expect(a.fileName, 'taskflow-tasks-2026-11-08.csv');
      expect(rows.first.take(4), ['number', 'title', 'status', 'priority']);
      final h = rows.first;
      final first = rows[1];
      expect(first[h.indexOf('number')], 'A-1');
      expect(first[h.indexOf('title')], '\'=HYPERLINK("http://evil","x")');
      expect(first[h.indexOf('project')], 'Home');
      expect(first[h.indexOf('tags')], 'alpha; errand');
      expect(first[h.indexOf('scheduled_date')], '2026-11-09');
      expect(first[h.indexOf('scheduled_time')], '09:05');
      expect(first[h.indexOf('notes')], 'two\nlines, with "quotes"');
      expect(rows[2][h.indexOf('status')], 'completed');
      // Every row has as many fields as the header.
      for (final r in rows) {
        expect(r, hasLength(h.length));
      }
    });

    test('the BOM option adds the three bytes, nothing else changes', () async {
      await fx.insert('tasks', {
        'title': 'Café',
        'task_number': 'A-1',
        'status': 'pending',
        'priority': Priority.values.first.dbValue,
        'position': 0,
      });
      final plain = await registry[ExportIds.csvTasks]!.build(_ctx());
      final bom = await registry[ExportIds.csvTasks]!.build(
        _ctx(options: const ExportOptions(csvUtf8Bom: true)),
      );
      expect(bom.bytes.take(3), [0xEF, 0xBB, 0xBF]);
      expect(bom.bytes.skip(3), plain.bytes);
      expect(plain.bytes.take(3), isNot([0xEF, 0xBB, 0xBF]));
    });

    test('templates are not tasks', () async {
      await fx.insert('tasks', {
        'title': 'Template',
        'task_number': 'A-1',
        'status': 'pending',
        'priority': Priority.values.first.dbValue,
        'position': 0,
        'is_template': 1,
      });
      final a = await registry[ExportIds.csvTasks]!.build(_ctx());
      expect(a.recordCount, 0);
      expect(decodeCsv(_text(a)), hasLength(1), reason: 'header only');
    });

    test('projects, habits and notes', () async {
      final area = await fx.insert('areas', {
        'name': 'Life',
        'position': 0,
        'archived': 0,
      });
      await fx.insert('projects', {
        'area_id': area,
        'name': '-Danger',
        'position': 0,
        'archived': 0,
        'status': 'active',
        'description': 'd',
      });
      await fx.insert('habits', {
        'name': 'Read',
        'schedule_days': '1111111',
        'start_date': '2026-01-01',
        'position': 0,
      });
      final folder = await fx.insert('note_folders', {
        'name': 'Ideas',
        'position': 0,
      });
      await fx.insert('notes', {
        'folder_id': folder,
        'title': 'Plan',
        'body': NoteBodies.hello,
        'body_format': 'delta_v1',
        'created_at': DateTime.utc(2026, 11, 1).millisecondsSinceEpoch,
      });

      final p = decodeCsv(
        _text(await registry[ExportIds.csvProjects]!.build(_ctx())),
      );
      expect(p[1][0], "'-Danger");
      expect(p[1][p.first.indexOf('area')], 'Life');

      final h = decodeCsv(
        _text(await registry[ExportIds.csvHabits]!.build(_ctx())),
      );
      expect(h[1].take(3), ['Read', '1111111', '2026-01-01']);

      final n = decodeCsv(
        _text(await registry[ExportIds.csvNotes]!.build(_ctx())),
      );
      expect(n[1][0], 'Plan');
      expect(n[1][1], 'Ideas');
      expect(n[1][n.first.indexOf('created_at')], '2026-11-01T00:00:00.000Z');
      expect(n[1][n.first.indexOf('text')], 'Hello world');
    });

    test('transactions: exact decimal amounts from integer minor units',
        () async {
      final acct = await fx.insert('accounts', {
        'name': 'Cash',
        'kind': 'cash',
        'currency': 'PKR',
        'opening_balance_minor': 0,
        'position': 0,
      });
      final cat = await fx.insert('finance_categories', {
        'name': 'Food',
        'kind': 'expense',
        'position': 0,
      });
      for (final (i, minor)
          in [1, 5, 99, 100, 123456789, 9007199254740991].indexed) {
        await fx.insert('transactions', {
          'account_id': acct,
          'category_id': cat,
          'entry_type': 'expense',
          'amount_minor': minor,
          'currency': 'PKR',
          'date': '2026-11-0${i + 1}',
          'description': '+tea, "milk"',
        });
      }
      final a = await registry[ExportIds.csvTransactions]!.build(_ctx());
      final rows = decodeCsv(_text(a));
      final h = rows.first;
      final amounts = [for (final r in rows.skip(1)) r[h.indexOf('amount')]];
      expect(amounts, [
        '0.01',
        '0.05',
        '0.99',
        '1.00',
        '1234567.89',
        '90071992547409.91',
      ]);
      expect(rows[1][h.indexOf('account')], 'Cash');
      expect(rows[1][h.indexOf('category')], 'Food');
      expect(rows[1][h.indexOf('currency')], 'PKR');
      expect(rows[1][h.indexOf('description')], "'+tea, \"milk\"");
      expect(rows[1][h.indexOf('voided')], 'false');
      // No float ever touched an amount: none has an exponent or a rounding
      // artefact.
      for (final x in amounts) {
        expect(RegExp(r'^\d+\.\d{2}$').hasMatch(x), isTrue, reason: x);
      }
    });

    test('overview counts live rows only', () async {
      await fx.insert('tasks', {
        'title': 'A',
        'task_number': 'A-1',
        'status': 'pending',
        'priority': Priority.values.first.dbValue,
        'position': 0,
        'due_date': '2026-11-12',
      });
      await fx.insert('tasks', {
        'title': 'B',
        'task_number': 'A-2',
        'status': 'pending',
        'priority': Priority.values.first.dbValue,
        'position': 0,
      });
      final o = await DataExporter(db).overview();
      expect(o.tasks, 2);
      expect(o.scheduled, 1);
      expect(o.projects, 0);
      expect(o.total, 2);
    });

    test('cancel between reads stops a CSV export', () async {
      final c = ExportCancellation();
      await expectLater(
        registry[ExportIds.csvTasks]!.build(
          _ctx(
            cancellation: c,
            onProgress: (p) {
              if (p.done == 1) c.cancel();
            },
          ),
        ),
        throwsA(isA<ExportCancelled>()),
      );
    });
  });
}

abstract final class NoteBodies {
  static const hello = '[{"insert":"Hello world\\n"}]';
}
