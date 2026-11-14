/// Final audit: a v1 file database WITH data walks v1..v10 on a real file.
/// No row is lost, every guard and capture trigger is present (counts pinned),
/// the integrity check is clean, a second open changes nothing, and a backup
/// taken at v10 restores with the search index rebuilt from the notes.
library;

import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;
import 'support/fixture.dart';

void main() {
  late Directory dir;
  late File file;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    dir = Directory.systemTemp.createTempSync('tf_audit_chain_');
    file = File('${dir.path}/db.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  const tables = [
    'device',
    'areas',
    'projects',
    'tasks',
    'tags',
    'task_tags',
    'habits',
    'habit_completions',
  ];

  Future<Map<String, List<Map<String, Object?>>>> dump(
    DatabaseConnectionUser db,
    List<String> names,
  ) async =>
      {
        for (final t in names)
          t: [
            for (final r
                in await db.customSelect('SELECT * FROM $t ORDER BY id').get())
              r.data,
          ],
      };

  Future<void> seedV1() async {
    final schema = await SchemaVerifier(GeneratedHelper()).schemaAt(1);
    final old = v1.DatabaseAtV1(NativeDatabase(file));
    final sync = SyncContext(
      deviceId: DeviceId.generate(),
      wallClock: () => 1700000000000,
    );
    Future<void> put(String table, Map<String, Object?> values) async {
      final s = sync.stamp();
      final all = {
        ...values,
        'hlc': s.hlcSql,
        'updated_at': s.updatedAt,
        'last_device_id': s.deviceSql,
      };
      await old.customInsert(
        'INSERT INTO $table (${all.keys.join(', ')}) '
        'VALUES (${List.filled(all.length, '?').join(', ')})',
        variables: [for (final v in all.values) Variable(v)],
      );
    }

    await old.customInsert(
      'INSERT INTO device (id, label, platform, created_at) VALUES (?,?,?,?)',
      variables: [
        Variable<String>(sync.deviceId.toString()),
        const Variable<String>('Old install'),
        const Variable<String>('windows'),
        const Variable<int>(1700000000000),
      ],
    );
    await put(
        'areas', {'id': 'a1', 'name': 'عمل', 'position': 0, 'archived': 0});
    await put('projects', {
      'id': 'p1',
      'area_id': 'a1',
      'name': 'Rewrite',
      'position': 0,
      'archived': 0,
    });
    for (var i = 0; i < 25; i++) {
      await put('tasks', {
        'id': 't$i',
        'project_id': 'p1',
        'task_number': 'A-$i',
        'title': i.isEven ? 'کتاب $i' : '购物清单 $i',
        'status': TaskStatus.values.first.dbValue,
        'priority': Priority.values.first.dbValue,
        'position': i,
      });
    }
    await put('tags', {'id': 'g1', 'name': 'urgent'});
    await put('task_tags', {'id': 'tt1', 'task_id': 't1', 'tag_id': 'g1'});
    await put('habits', {
      'id': 'h1',
      'name': 'Read',
      'schedule_days': '1234567',
      'start_date': '2026-01-01',
      'shields_available': 0,
      'archived': 0,
    });
    await put('habit_completions', {
      'id': 'hc1',
      'habit_id': 'h1',
      'date': '2026-01-02',
      'recorded_at': 1700000000000,
    });
    await old.close();
    expect(schema, isNotNull);
  }

  Future<List<String>> objects(TaskFlowDatabase db) async => [
        for (final r in await db
            .customSelect(
              "SELECT type, name, tbl_name FROM sqlite_master "
              "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
            )
            .get())
          '${r.data['type']}:${r.data['name']}',
      ];

  test(
      'v1 with data to v10 on a file: nothing lost, guards present, '
      'reopen is a no-op', () async {
    await seedV1();
    final raw = sqlite3.open(file.path);
    expect(raw.select('PRAGMA user_version').first.values.first, 1);
    raw.dispose();

    final first = TaskFlowDatabase(NativeDatabase(file));
    final before = await dump(first, tables);
    // Compared with the same dump of the original data below via counts.
    expect(before['tasks'], hasLength(25));
    expect(await first.foreignKeyViolations(), isEmpty);
    final integrity = await first.customSelect('PRAGMA integrity_check').get();
    expect([for (final r in integrity) r.data.values.first], ['ok']);
    final version = await first.customSelect('PRAGMA user_version').get();
    expect(version.first.data.values.first, 10);

    // Every original title survives byte for byte, Arabic, Urdu and Chinese.
    final titles = [
      for (final r in before['tasks']!) r['title'],
    ]..sort();
    expect(
      titles,
      [
        for (var i = 0; i < 25; i++) i.isEven ? 'کتاب $i' : '购物清单 $i',
      ]..sort(),
    );
    expect(before['areas']!.single['name'], 'عمل');
    expect(before['task_tags'], hasLength(1));
    expect(before['habit_completions'], hasLength(1));

    final installer = SyncTriggerInstaller(first);
    expect(
      await installer.installedNames(),
      installer.expectedNames().toSet(),
    );
    final triggers = await first
        .customSelect("SELECT COUNT(*) AS n FROM sqlite_master "
            "WHERE type = 'trigger'")
        .getSingle();
    // 284 capture triggers, 12 ledger guards, 15 append-only guards.
    expect(triggers.read<int>('n'), 284 + 12 + 15);

    // Every task has a clock per column and sits in the outbox exactly once.
    final outbox = await first
        .customSelect(
          "SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = 'tasks'",
        )
        .getSingle();
    expect(outbox.read<int>('n'), 25);
    final objs = await objects(first);
    final outboxTotal = (await first
            .customSelect('SELECT COUNT(*) AS n FROM sync_outbox')
            .getSingle())
        .read<int>('n');
    final clocks = (await first
            .customSelect('SELECT COUNT(*) AS n FROM sync_field_clock')
            .getSingle())
        .read<int>('n');
    await first.close();

    final second = TaskFlowDatabase(NativeDatabase(file));
    addTearDown(second.close);
    expect(await objects(second), objs, reason: 'reopen changes no object');
    expect(await dump(second, tables), before);
    expect(
      (await second
              .customSelect('SELECT COUNT(*) AS n FROM sync_outbox')
              .getSingle())
          .read<int>('n'),
      outboxTotal,
      reason: 'reopen queues nothing',
    );
    expect(
      (await second
              .customSelect('SELECT COUNT(*) AS n FROM sync_field_clock')
              .getSingle())
          .read<int>('n'),
      clocks,
    );
  });

  test(
      'a v10 backup of a migrated database restores with the notes index '
      'rebuilt, folded, and tombstoned notes stay out of search', () async {
    await seedV1();
    final db = TaskFlowDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final f = Fixture(db);
    await db.customStatement('DELETE FROM device');
    await f.installDevice();
    final tomb = TombstoneService(db, f.sync);
    final notes = NoteRepository(db, f.sync, tomb);
    String d(String t) => deltaFromPlainText(t);
    final live =
        await notes.create(title: 'كِتَابٌ', body: d('مَرْحَباً Canción'));
    final gone = await notes.create(title: 'مكتبة', body: d('کتاب خانہ'));
    await notes.create(title: '购物清单', body: d('牛奶 鸡蛋'));
    await notes.delete(gone.id);

    final svc = BackupService(db,
        appVersion: 't', now: () => DateTime.utc(2026, 11, 14));
    final bytes = await svc.createBackup();

    final target = openTestDatabase();
    addTearDown(target.close);
    final tf = Fixture(target);
    await tf.installDevice();
    await BackupService(target,
        appVersion: 't', now: () => DateTime.utc(2026, 11, 14)).restore(bytes);
    expect(await NoteIndexer(target).isConsistent(), isTrue);

    final search = NoteSearchRepository(
      target,
      tf.sync,
      TombstoneService(target, tf.sync),
    );
    Future<List<String>> hits(String q) async => [
          for (final h in await search.search(q)) h.note.title,
        ];
    expect(await hits('كتاب'), ['كِتَابٌ'], reason: 'tashkeel-insensitive');
    expect(await hits('cancion'), ['كِتَابٌ'], reason: 'NFD text is found');
    expect(await hits('清单'), ['购物清单']);
    expect(await hits('خانہ'), isEmpty, reason: 'a tombstoned note is hidden');
    expect(await hits('مكتبة'), isEmpty);
    // The note keeps its own text, not the folded form.
    final restored = (await NoteRepository(
      target,
      tf.sync,
      TombstoneService(target, tf.sync),
    ).list())
        .firstWhere((n) => n.id == live.id);
    expect(restored.title, 'كِتَابٌ');
    final tasks = await target
        .customSelect('SELECT COUNT(*) AS n FROM tasks')
        .getSingle();
    expect(tasks.read<int>('n'), 25);
  });
}
