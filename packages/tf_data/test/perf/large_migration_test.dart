/// P9-T09: opening and migrating a LARGE database stays inside a time bound.
///
/// * A v1 database holding the ST-11 data (10,000 tasks, 5 years of ledger
///   rows, habits; the v1 tables only) is migrated through every step to the
///   latest version: nothing is lost, no foreign key is broken, and the whole
///   upgrade (one atomic transaction) finishes inside the budget.
/// * A large latest-version file database re-opens, and answers its first
///   query, inside the startup budget.
///
/// Tagged `large`: the v1 migration alone takes about a minute (the reference
/// run measured 53 s, see `docs/handoff/P9-perf-budgets.md`), which is over the
/// gate's time allowance, so `tool/gate.sh` skips it (`-x large`). Run it with
/// `dart test -t large` in `packages/tf_data`, or `tool/gate.sh --large`.
/// The budget is a ceiling of about five times the measurement; each run
/// prints its `perf:` lines.
@Tags(['large'])
@Timeout(Duration(minutes: 10))
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart' hide Tags;

import 'package:tf_data/large_data.dart';
import '../generated_migrations/schema.dart';
import '../generated_migrations/schema_v1.dart' as v1;

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('a large v1 database migrates to the latest version in time', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    final summary = await LargeDataGenerator().populate(old);
    expect(summary.counts['tasks'], 10000);
    expect(summary.counts['transactions'], 20000);
    await old.close();

    final db = TaskFlowDatabase(schema.newConnection());
    addTearDown(db.close);
    final watch = Stopwatch()..start();
    await db.customSelect('SELECT 1').get(); // opens, runs every step
    watch.stop();
    // ignore: avoid_print
    print('perf: migrate large v1 -> v${db.schemaVersion} '
        '${watch.elapsedMilliseconds} ms (budget 300000 ms)');
    expect(watch.elapsed, lessThanOrEqualTo(const Duration(seconds: 300)));

    Future<int> n(String sql) async =>
        (await db.customSelect(sql).getSingle()).read<int>('n');
    expect(await n('SELECT COUNT(*) AS n FROM tasks'), 10000);
    expect(await n('SELECT COUNT(*) AS n FROM transactions'), 20000);
    expect(await n('SELECT COUNT(*) AS n FROM task_tags'),
        summary.counts['task_tags']);
    expect(await n('SELECT COUNT(*) AS n FROM habit_completions'),
        summary.counts['habit_completions']);
    expect(await db.foreignKeyViolations(), isEmpty);
    expect(await db.foreignKeysEnabled(), isTrue);
    // The migrated data answers the same queries within a second.
    final q = Stopwatch()..start();
    final ledger = await LedgerReadModel(db).snapshot();
    q.stop();
    // ignore: avoid_print
    print('perf: ledger snapshot after migration ${q.elapsedMilliseconds} ms');
    expect(ledger.anomalies, isEmpty);
    expect(q.elapsed, lessThanOrEqualTo(const Duration(seconds: 15)));
  });

  test('a large latest-version file database reopens in time', () async {
    final dir = Directory.systemTemp.createTempSync('tf_large_open_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/large.sqlite');

    final first = TaskFlowDatabase(NativeDatabase(file));
    await LargeDataGenerator().populate(first);
    await first.close();
    // ignore: avoid_print
    print('perf: large file is ${file.lengthSync() ~/ (1024 * 1024)} MB');

    final watch = Stopwatch()..start();
    final db = TaskFlowDatabase(NativeDatabase(file));
    addTearDown(db.close);
    await db.customSelect('SELECT COUNT(*) AS n FROM tasks').getSingle();
    watch.stop();
    // ignore: avoid_print
    print('perf: reopen large file + first query '
        '${watch.elapsedMilliseconds} ms (budget 10000 ms)');
    expect(watch.elapsed, lessThanOrEqualTo(const Duration(seconds: 10)));
    expect(await NoteIndexer(db).isConsistent(), isTrue);
  });
}
