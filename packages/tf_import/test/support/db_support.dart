/// An in-memory tf_data database with a provisioned device, for pipeline tests.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Variable, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_import/tf_import.dart';

import 'fixtures.dart';

/// A controllable wall clock.
final class TestClock {
  TestClock([this.millis = 1790000000000]);

  int millis;

  int call() => millis += 1; // strictly increasing, deterministic
}

/// One device's database and sync context.
final class TestEnv {
  TestEnv._(this.db, this.sync, this.clock);

  final TaskFlowDatabase db;
  final SyncContext sync;
  final TestClock clock;

  static Future<TestEnv> open({TestClock? clock}) async {
    // Several in-memory databases per test file are deliberate.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = TaskFlowDatabase(NativeDatabase.memory());
    final c = clock ?? TestClock();
    final device = await DeviceProvisioning(db, wallClock: c.call)
        .ensureDevice(platform: 'windows', label: 'Test');
    return TestEnv._(
      db,
      SyncContext(deviceId: device, wallClock: c.call),
      c,
    );
  }

  ImportPipeline pipeline({
    SourceArchive? archive,
    int progressEvery = 200,
    ImportMappingOptions mapping = const ImportMappingOptions(),
  }) =>
      ImportPipeline(
        db: db,
        sync: sync,
        archive: archive,
        progressEvery: progressEvery,
        mapping: mapping,
      );

  Future<void> close() => db.close();

  /// Every table's rows as canonical text. Run history (`import_runs`) is
  /// excluded by default: each run records itself.
  Future<String> dump({
    Iterable<String> exclude = const ['import_runs'],
  }) {
    final writer = ImportWriter(db, sync);
    final names = [
      for (final s in schemaTables)
        if (!exclude.contains(s.name)) s.name,
    ];
    return writer.canonicalDump(tables: names);
  }

  Future<int> count(String table, {bool live = true}) async {
    final where =
        live && specFor(table).replicates ? ' WHERE deleted_at IS NULL' : '';
    final row = await db
        .customSelect('SELECT COUNT(*) AS n FROM $table$where')
        .getSingle();
    return row.read<int>('n');
  }

  Future<T?> value<T extends Object>(
    String table,
    String id,
    String column,
  ) async {
    final rows = await db.customSelect(
      'SELECT $column AS v FROM $table WHERE id = ?',
      variables: [Variable.withString(id)],
    ).get();
    return rows.isEmpty ? null : rows.single.read<T?>('v');
  }
}

/// A source built from JSON.
LegacySource sourceOf(Map<String, Object?> json) =>
    LegacySource.fromBytes(plainPretty(json));

Uint8List bytesOf(Map<String, Object?> json) => plainPretty(json);

/// Deep copy through JSON, so a test can mutate the fixture safely.
Map<String, Object?> copyJson(Map<String, Object?> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, Object?>;

/// Raw SQL that edits rows behind the repositories' back (test setup that
/// pretends an older import, or a hand edit). Capture is suspended so the
/// sync guard that rejects unstamped writes does not fire.
extension RawEdit on TaskFlowDatabase {
  Future<void> rawEdit(String sql, [List<Object?> args = const []]) =>
      withCaptureSuspended(() => customStatement(sql, args));
}
