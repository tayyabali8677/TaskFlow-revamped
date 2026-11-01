/// Backup and restore (P0-T25). The headline claim, from ROADMAP P0 exit:
/// "backup restore is identical".
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';
import 'support/random_db.dart';

final _now = DateTime.utc(2026, 11, 1, 12);

BackupService serviceFor(TaskFlowDatabase db, {void Function(String)? hook}) =>
    BackupService(
      db,
      appVersion: '0.1.0+1',
      now: () => _now,
      onTableRestored: hook,
    );

/// Rewrites a backup's JSON, optionally fixing the checksum so only the
/// intended defect is present.
Uint8List tamper(
  Uint8List bytes,
  void Function(Map<String, Object?> doc) edit, {
  bool fixSha = true,
}) {
  final doc =
      jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>;
  edit(doc);
  if (fixSha) {
    doc['sha256'] = crypto.sha256
        .convert(utf8.encode(canonicalJson(doc['tables'])))
        .toString();
  }
  return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));
}

Future<String> snapshot(TaskFlowDatabase db) async =>
    canonicalJson(await db.dumpAll());

void main() {
  late TaskFlowDatabase source;
  late TaskFlowDatabase target;

  setUp(() async {
    source = openTestDatabase();
    target = openTestDatabase();
    await Fixture(source).installDevice();
    await Fixture(target).installDevice();
    await Fixture(source).seedTree();
    await fillRandomly(source, Random(7));
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  group('round trip', () {
    test('restore into a fresh database is identical', () async {
      final bytes = await serviceFor(source).createBackup();
      await serviceFor(target).restore(bytes);

      expect(await snapshot(target), await snapshot(source));
      expect(await target.foreignKeyViolations(), isEmpty);
    });

    test('every backed-up table has rows, tombstones included', () async {
      final dump = await source.dumpAll();
      for (final e in dump.entries) {
        expect(e.value, isNotEmpty, reason: '${e.key} was not exercised');
      }
      final tombstoned = [
        for (final e in dump.entries)
          for (final r in e.value)
            if (r['deleted_at'] != null) r,
      ];
      expect(tombstoned, isNotEmpty);

      await serviceFor(target).restore(await serviceFor(source).createBackup());
      final back = await target.dumpAll();
      for (final e in dump.entries) {
        expect(
          back[e.key]!.where((r) => r['deleted_at'] != null).length,
          e.value.where((r) => r['deleted_at'] != null).length,
          reason: '${e.key} tombstones',
        );
      }
    });

    test('restore over a non-empty database leaves exactly the backup',
        () async {
      await fillRandomly(target, Random(99));
      expect(await snapshot(target), isNot(await snapshot(source)));

      await serviceFor(target).restore(await serviceFor(source).createBackup());
      expect(await snapshot(target), await snapshot(source));
    });

    test('device identity stays with the restoring install', () async {
      final before = await target.customSelect('SELECT * FROM device').get();
      final bytes = await serviceFor(source).createBackup();
      final manifest = await serviceFor(target).inspect(bytes);
      await serviceFor(target).restore(bytes);

      final after = await target.customSelect('SELECT * FROM device').get();
      expect(after.map((r) => r.data), before.map((r) => r.data));
      expect(manifest.deviceId, isNot(after.single.read<String>('id')));
      expect(
        (await target.dumpAll()).keys,
        isNot(anyOf(contains('device'), contains('device_preferences'))),
      );
    });

    test('a second backup of the restored database is byte-identical',
        () async {
      final first = await serviceFor(source).createBackup();
      await serviceFor(target).restore(first);
      // The deviceId header differs by install, so compare the table payload.
      expect(
        (await serviceFor(target)
                .inspect(await serviceFor(target).createBackup()))
            .sha256,
        (await serviceFor(source).inspect(first)).sha256,
      );
    });
  });

  group('format', () {
    test('manifest reports versions, date, device and counts', () async {
      final m = await serviceFor(source)
          .inspect(await serviceFor(source).createBackup());
      expect(m.formatVersion, backupFormatVersion);
      expect(m.schemaVersion, source.schemaVersion);
      expect(m.appVersion, '0.1.0+1');
      expect(m.createdAt, _now);
      expect(m.deviceId, isNotNull);
      expect(m.counts.keys.toSet(), backupTablesInInsertOrder().toSet());
      expect(m.totalRows, greaterThan(50));
    });

    test('deterministic for identical state apart from createdAt', () async {
      final a = await serviceFor(source).createBackup();
      final b = await serviceFor(source).createBackup();
      expect(a, b);

      final later = BackupService(
        source,
        appVersion: '0.1.0+1',
        now: () => _now.add(const Duration(days: 1)),
      );
      final c = await later.createBackup();
      expect(c, isNot(a));
      expect(
        (await serviceFor(source).inspect(c)).sha256,
        (await serviceFor(source).inspect(a)).sha256,
      );
    });

    test('registry coverage: every non-device table is in the file', () async {
      final expected = [
        for (final s in schemaTables)
          if (!backupExcludedTables.contains(s.name)) s.name,
      ]..sort();
      final m = await serviceFor(source)
          .inspect(await serviceFor(source).createBackup());
      expect(m.counts.keys.toList()..sort(), expected);
    });

    test('every schema version below current has a migration step', () {
      for (var v = 1; v < source.schemaVersion; v++) {
        expect(backupMigrations, contains(v), reason: 'v$v -> v${v + 1}');
      }
    });

    test('inspect writes nothing', () async {
      final before = await snapshot(target);
      await serviceFor(target).inspect(await serviceFor(source).createBackup());
      expect(await snapshot(target), before);
    });
  });

  group('older and newer versions', () {
    test('a v1 backup (no import ledger) migrates and restores', () async {
      final bytes = await serviceFor(source).createBackup();
      final v1 = tamper(bytes, (doc) {
        doc['schemaVersion'] = 1;
        (doc['tables']! as Map<String, Object?>)
          ..remove('import_runs')
          ..remove('import_records');
        (doc['counts']! as Map<String, Object?>)
          ..remove('import_runs')
          ..remove('import_records');
      });
      await fillRandomly(target, Random(3));
      await serviceFor(target).restore(v1);

      final dump = await target.dumpAll();
      expect(dump['import_runs'], isEmpty);
      expect(dump['import_records'], isEmpty);
      expect(dump['tasks'], (await source.dumpAll())['tasks']);
    });

    test('a newer schema is refused and the database untouched', () async {
      final bytes = await serviceFor(source).createBackup();
      await fillRandomly(target, Random(5));
      final before = await snapshot(target);

      final future = tamper(bytes, (d) => d['schemaVersion'] = 99);
      await expectLater(
        serviceFor(target).restore(future),
        throwsA(
          isA<BackupException>()
              .having((e) => e.kind, 'kind', BackupErrorKind.newerVersion)
              .having((e) => e.message, 'message', contains('newer version')),
        ),
      );
      expect(await snapshot(target), before);
    });

    test('a newer envelope format is refused', () async {
      final future = tamper(
        await serviceFor(source).createBackup(),
        (d) => d['formatVersion'] = backupFormatVersion + 1,
      );
      await expectLater(
        serviceFor(target).inspect(future),
        throwsA(
          isA<BackupException>()
              .having((e) => e.kind, 'kind', BackupErrorKind.newerVersion),
        ),
      );
    });
  });

  group('corruption leaves the database untouched', () {
    Future<void> expectRefused(
      Uint8List bytes,
      BackupErrorKind kind,
    ) async {
      await fillRandomly(target, Random(11));
      final before = await snapshot(target);
      await expectLater(
        serviceFor(target).restore(bytes),
        throwsA(isA<BackupException>().having((e) => e.kind, 'kind', kind)),
      );
      expect(await snapshot(target), before);
    }

    test('not gzip', () async {
      await expectRefused(
        Uint8List.fromList(utf8.encode('hello')),
        BackupErrorKind.corrupt,
      );
    });

    test('empty file',
        () => expectRefused(Uint8List(0), BackupErrorKind.corrupt));

    test('truncated gzip', () async {
      final bytes = await serviceFor(source).createBackup();
      await expectRefused(
        Uint8List.sublistView(bytes, 0, bytes.length ~/ 2),
        BackupErrorKind.corrupt,
      );
    });

    test('a flipped byte in the middle', () async {
      final bytes = Uint8List.fromList(await serviceFor(source).createBackup());
      bytes[bytes.length ~/ 2] ^= 0xff;
      await fillRandomly(target, Random(12));
      final before = await snapshot(target);
      await expectLater(
        serviceFor(target).restore(bytes),
        throwsA(isA<BackupException>()),
      );
      expect(await snapshot(target), before);
    });

    test('valid gzip, JSON that is not an object', () async {
      await expectRefused(
        Uint8List.fromList(gzip.encode(utf8.encode('[1,2]'))),
        BackupErrorKind.corrupt,
      );
    });

    test('wrong format marker', () async {
      await expectRefused(
        tamper(await serviceFor(source).createBackup(),
            (d) => d['format'] = 'something-else'),
        BackupErrorKind.notABackup,
      );
    });

    test('edited content with a stale checksum', () async {
      await expectRefused(
        tamper(
          await serviceFor(source).createBackup(),
          (d) {
            final rows = (d['tables']! as Map<String, Object?>)['tasks']!
                as List<Object?>;
            (rows.first! as Map<String, Object?>)['title'] = 'edited';
          },
          fixSha: false,
        ),
        BackupErrorKind.checksumMismatch,
      );
    });

    test('counts that disagree with the rows', () async {
      await expectRefused(
        tamper(await serviceFor(source).createBackup(),
            (d) => (d['counts']! as Map<String, Object?>)['tasks'] = 1),
        BackupErrorKind.inconsistent,
      );
    });

    test('a missing table', () async {
      await expectRefused(
        tamper(await serviceFor(source).createBackup(), (d) {
          (d['tables']! as Map<String, Object?>).remove('tags');
          (d['counts']! as Map<String, Object?>).remove('tags');
        }),
        BackupErrorKind.inconsistent,
      );
    });

    test('an unknown column', () async {
      await expectRefused(
        tamper(await serviceFor(source).createBackup(), (d) {
          final rows =
              (d['tables']! as Map<String, Object?>)['tags']! as List<Object?>;
          (rows.first! as Map<String, Object?>)['surprise'] = 1;
        }),
        BackupErrorKind.inconsistent,
      );
    });

    test('a dangling reference is caught by the database, rolled back',
        () async {
      await expectRefused(
        tamper(await serviceFor(source).createBackup(), (d) {
          final rows = (d['tables']! as Map<String, Object?>)['subtasks']!
              as List<Object?>;
          (rows.first! as Map<String, Object?>)['task_id'] = 'no-such-task';
        }),
        BackupErrorKind.rejectedByDatabase,
      );
    });
  });

  test('a failure part-way through restore rolls everything back', () async {
    await fillRandomly(target, Random(21));
    final before = await snapshot(target);
    final bytes = await serviceFor(source).createBackup();

    final failing = serviceFor(target, hook: (table) {
      if (table == 'tasks') throw StateError('disk went away');
    });
    await expectLater(failing.restore(bytes), throwsA(isA<StateError>()));
    expect(await snapshot(target), before);
    expect(await target.foreignKeyViolations(), isEmpty);
  });

  test('restore notifies Drift watchers', () async {
    final stream = target.select(target.tags).watch();
    final emissions = <int>[];
    final sub = stream.listen((rows) => emissions.add(rows.length));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await serviceFor(target).restore(await serviceFor(source).createBackup());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await sub.cancel();
    expect(emissions.last, (await source.dumpAll())['tags']!.length);
  });

  test('20,000 tasks back up and restore within budget', () async {
    final big = openTestDatabase();
    addTearDown(big.close);
    await big.customStatement(
      "INSERT INTO areas (id, hlc, updated_at, last_device_id, name, position, archived) "
      "VALUES ('a', '00018bcfe568-0000-abcdef0123456789', 1, 'd', 'A', 0, 0)",
    );
    await big.customStatement(
      "INSERT INTO projects (id, hlc, updated_at, last_device_id, area_id, name, position, archived) "
      "VALUES ('p', '00018bcfe568-0000-abcdef0123456789', 1, 'd', 'a', 'P', 0, 0)",
    );
    final cols = await big.columnsOf('tasks');
    await big.batch((b) {
      for (var i = 0; i < 20000; i++) {
        b.customStatement(
          'INSERT INTO tasks (${cols.map((c) => c.name).join(',')}) VALUES (${List.filled(cols.length, '?').join(',')})',
          [
            for (final c in cols)
              switch (c.name) {
                'id' => 't$i',
                'hlc' => '00018bcfe568-0000-abcdef0123456789',
                'updated_at' => i,
                'last_device_id' => 'd',
                'project_id' => 'p',
                'task_number' => 'T-$i',
                'title' => 'Task number $i with some text',
                'status' => 'todo',
                'priority' => 'low',
                'position' => i,
                'is_someday' ||
                'is_pinned' ||
                'is_archived' ||
                'is_template' =>
                  0,
                _ => null,
              },
          ],
        );
      }
    });
    expect((await big.dumpAll())['tasks'], hasLength(20000));

    final fresh = openTestDatabase();
    addTearDown(fresh.close);
    final sw = Stopwatch()..start();
    final bytes = await BackupService(big, appVersion: 't').createBackup();
    await BackupService(fresh, appVersion: 't').restore(bytes);
    sw.stop();

    expect(sw.elapsed, lessThan(const Duration(seconds: 60)));
    expect(await snapshot(fresh), await snapshot(big));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
