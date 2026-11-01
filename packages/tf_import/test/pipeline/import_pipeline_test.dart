/// The P0 exit criterion in synthetic form (plan P0-T22 acceptance 1 to 9):
/// matching counts, re-import creates zero duplicates, all-or-nothing.
library;

import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_import/tf_import.dart';

import '../support/db_support.dart';
import '../support/fixtures.dart';

const _task1 = '00000000-0000-4000-8000-000000000101';
const _txn1 = '00000000-0000-4000-8000-000000000521';
const _acct1 = '00000000-0000-4000-8000-000000000501';

/// Tables the importer fills (13 mapped plus tags, task_tags and the host
/// tasks that live in `tasks`).
const _filled = [
  'areas',
  'projects',
  'tasks',
  'subtasks',
  'tags',
  'task_tags',
  'recurrence_rules',
  'recurrence_overrides',
  'habits',
  'habit_completions',
  'habit_skips',
  'accounts',
  'finance_categories',
  'transactions',
  'transfers',
];

Future<Map<String, Object?>> rich() async =>
    copyJson(await fixtureJson('rich'));

Map<String, Object?> byId(Map<String, Object?> json, String key, String id) =>
    (json[key]! as List<Object?>)
        .cast<Map<String, Object?>>()
        .singleWhere((r) => r['id'] == id);

/// Import with the owner override: the rich fixture deliberately contains
/// money records that cannot be imported (negative, sub-minor), which is a
/// blocking reconciliation result by design.
Future<ImportReport> importRich(
  TestEnv env,
  Map<String, Object?> json, {
  ProgressSink? progress,
  CancelToken? cancel,
  SourceArchive? archive,
}) =>
    env.pipeline(archive: archive).run(
          sourceOf(json),
          originalBytes: bytesOf(json),
          progress: progress,
          cancel: cancel,
          ownerOverride: true,
          today: _today,
        );

final _today = LocalDate.parse('2026-11-01');

TaskRepository _tasks(TestEnv e) => TaskRepository(
      e.db,
      e.sync,
      TombstoneService(e.db, e.sync),
    );

void main() {
  late TestEnv env;

  setUp(() async => env = await TestEnv.open());
  tearDown(() => env.close());

  group('first import into an empty database', () {
    test('completes, and every collection is accounted for', () async {
      final report = await importRich(env, await rich());
      expect(report.status, ImportRunStatus.completed);
      expect(report.applied, isTrue);
      expect(report.balanced, isTrue,
          reason: report.collections
              .where((c) => !c.balanced)
              .map((c) => c.toJson())
              .join('\n'));
      for (final c in report.collections) {
        if (c.deferredToPhase != null) {
          expect(c.counts.total, 0, reason: c.key);
        }
      }
      // read == created + updated + unchanged + collapsed + orphans + invalid
      final tasks = report.collections.singleWhere((c) => c.key == 'tasks');
      expect(tasks.read, 9);
      expect(tasks.counts.created, tasks.mapped);
      expect(tasks.read,
          tasks.counts.created + tasks.skippedInvalid + tasks.skippedOrphans);
    });

    test('live counts equal what the plan said it would store', () async {
      final json = await rich();
      final plan = await env.pipeline().dryRun(sourceOf(json));
      final expected = <String, int>{};
      for (final a in plan.actions) {
        expected[a.row.table] = (expected[a.row.table] ?? 0) + 1;
      }
      final report = await importRich(env, json);
      for (final t in _filled) {
        expect(await env.count(t), expected[t] ?? 0, reason: t);
      }
      for (final t in report.tables) {
        expect(t.live, t.planned, reason: t.table);
        expect(t.importedLive, t.planned, reason: t.table);
        expect(t.otherLive, 0, reason: t.table);
      }
      // Pinned numbers for the rich fixture (7 real tasks + 3 template hosts
      // from 9 task rows, one of which has an unknown status).
      expect(expected['areas'], 2);
      expect(expected['projects'], 3);
      expect(expected['habits'], 4);
      expect(expected['accounts'], 3);
      expect(expected['recurrence_rules'], 3);
    });

    test('the database has no foreign-key violations afterwards', () async {
      await importRich(env, await rich());
      expect(
          await env.db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    });

    test('a dry run reports progress and honours cancel', () async {
      final events = <ImportProgress>[];
      await env.pipeline().dryRun(sourceOf(await rich()), progress: events.add);
      expect(events, isNotEmpty);
      final cancel = CancelToken()..cancel();
      await expectLater(
        env.pipeline().dryRun(sourceOf(await rich()), cancel: cancel),
        throwsA(isA<ImportCancelled>()),
      );
    });

    test('a dry run writes nothing, and matches the real run', () async {
      final json = await rich();
      final before = await env.dump(exclude: const []);
      final plan = await env.pipeline().dryRun(sourceOf(json));
      expect(await env.dump(exclude: const []), before);
      expect(plan.writesAnything, isTrue);
      expect(plan.actions.every((a) => a.action == PlanAction.create), isTrue);

      final report = await importRich(env, json);
      final planned = plan.tableCounts;
      for (final t in report.tables) {
        expect(t.counts.created, planned[t.table]!.created, reason: t.table);
      }
    });

    test('task numbers follow the legacy order', () async {
      await importRich(env, await rich());
      final rows = await env.db
          .customSelect(
              'SELECT id, task_number FROM tasks ORDER BY task_number')
          .get();
      final numbers = [for (final r in rows) r.read<String>('task_number')];
      expect(numbers.toSet().length, numbers.length);
      // The legacy task numbered 1 is allocated first.
      expect(await env.value<String>('tasks', _task1, 'task_number'),
          numbers.first);
    });
  });

  group('re-import is idempotent', () {
    test('the same bytes again change nothing', () async {
      final json = await rich();
      final first = await importRich(env, json);
      final before = await env.dump();
      final ledgerBefore = await ImportLedger(env.db).count();

      final second = await importRich(env, json);
      expect(second.status, ImportRunStatus.completed);
      for (final c in [...second.collections, ...second.derived]) {
        expect(c.counts.created, 0, reason: c.key);
        expect(c.counts.updated, 0, reason: c.key);
        expect(c.counts.corrected, 0, reason: c.key);
        expect(c.counts.adopted, 0, reason: c.key);
        expect(c.counts.skippedDeleted, 0, reason: c.key);
        expect(c.counts.conflictSkipped, 0, reason: c.key);
        expect(c.balanced, isTrue, reason: c.key);
      }
      // Everything first created is now unchanged.
      for (final c in first.collections) {
        final again = second.collections.singleWhere((x) => x.key == c.key);
        expect(again.counts.unchanged, c.counts.created, reason: c.key);
      }
      expect(await env.dump(), before);
      expect(await ImportLedger(env.db).count(), ledgerBefore);
      // The attempt itself is on record.
      expect((await ImportLedger(env.db).listRuns()).length, 2);
    });

    test('the second run needs no override: it writes no money', () async {
      final json = await rich();
      final first = await importRich(env, json);
      final second = await env.pipeline().run(sourceOf(json));
      expect(second.status, ImportRunStatus.completed);
      expect(second.finance!.clean, isFalse); // still reported
      expect(second.notes.join(), contains('still unreconciled since run'));
      expect(second.notes.join(), contains(first.runId));
    });

    test('a changed title updates exactly that row and advances its hlc',
        () async {
      final json = await rich();
      await importRich(env, json);
      final hlcBefore = await env.value<String>('tasks', _task1, 'hlc');

      byId(json, 'tasks', _task1)['name'] = 'Fixture task one, renamed';
      final report = await importRich(env, json);

      final tasks = report.collections.singleWhere((c) => c.key == 'tasks');
      expect(tasks.counts.updated, 1);
      expect(tasks.counts.created, 0);
      expect(await env.value<String>('tasks', _task1, 'title'),
          'Fixture task one, renamed');
      final hlcAfter = await env.value<String>('tasks', _task1, 'hlc');
      expect(hlcAfter!.compareTo(hlcBefore!), greaterThan(0));
      for (final c in report.collections.where((c) => c.key != 'tasks')) {
        expect(c.counts.updated + c.counts.created, 0, reason: c.key);
      }
    });

    test('a task edited in TaskFlow is not overwritten', () async {
      final json = await rich();
      await importRich(env, json);

      await _tasks(env)
          .update(_task1, title: const Value('Edited in TaskFlow'));

      byId(json, 'tasks', _task1)['name'] = 'Changed again in the old app';
      final report = await importRich(env, json);

      final tasks = report.collections.singleWhere((c) => c.key == 'tasks');
      expect(tasks.counts.conflictSkipped, 1);
      expect(tasks.counts.updated, 0);
      expect(await env.value<String>('tasks', _task1, 'title'),
          'Edited in TaskFlow');
    });

    test('every legacy project status lands in status, archived mirrors it',
        () async {
      final json = await rich();
      const p1 = '00000000-0000-4000-8000-000000000011';
      for (final st in ProjectStatus.values) {
        byId(json, 'projects', p1)['status'] = st.dbValue;
        await importRich(env, json);
        expect(await env.value<String>('projects', p1, 'status'), st.dbValue);
        expect(await env.value<int>('projects', p1, 'archived'),
            st == ProjectStatus.archived ? 1 : 0,
            reason: st.dbValue);
      }
    });

    test('a project status changed in TaskFlow survives a re-import', () async {
      final json = await rich();
      const p1 = '00000000-0000-4000-8000-000000000011';
      await importRich(env, json);
      final projects = ProjectRepository(
        env.db,
        env.sync,
        TombstoneService(env.db, env.sync),
      );
      await projects.setStatus(p1, ProjectStatus.paused);

      byId(json, 'projects', p1)['status'] = 'completed';
      await importRich(env, json);

      expect(await env.value<String>('projects', p1, 'status'), 'paused');
    });

    test('a record removed from the source is reported and kept', () async {
      final json = await rich();
      await importRich(env, json);
      final tasksBefore = await env.count('tasks');

      (json['tasks']! as List<Object?>)
          .removeWhere((t) => (t! as Map<String, Object?>)['id'] == _task1);
      final report = await importRich(env, json);

      expect(report.missingFromSource['tasks']!.count, 1);
      expect(report.missingFromSource['tasks']!.sampleIds, [_task1]);
      expect(await env.count('tasks'), tasksBefore);
      expect(await env.value<String>('tasks', _task1, 'title'), isNotNull);
    });

    test(
        'a task deleted in TaskFlow stays deleted, and its children are skipped',
        () async {
      final json = await rich();
      await importRich(env, json);
      await _tasks(env).delete(_task1);

      byId(json, 'tasks', _task1)['name'] = 'Changed in the old app';
      final again = await importRich(env, json);
      final tasks = again.collections.singleWhere((c) => c.key == 'tasks');
      expect(tasks.counts.skippedDeleted, 1);
      expect(tasks.counts.updated, 0);
      expect(tasks.balanced, isTrue);
      expect(await env.value<int>('tasks', _task1, 'deleted_at'), isNotNull);

      // And a fresh database that never imported it still imports children
      // of a deleted parent as skipped, not under a dead task.
      final other = await TestEnv.open();
      addTearDown(other.close);
      await importRich(other, json);
      await _tasks(other).delete(_task1);
      // A new subtask for the deleted task, added to the source.
      (json['subtasks']! as List<Object?>).add({
        'id': '00000000-0000-4000-8000-0000000009a1',
        'taskId': _task1,
        'name': 'late step',
        'isDone': false,
        'sortOrder': 9,
        'createdAt': '2026-10-02T08:00:00.000Z',
      });
      final r2 = await importRich(other, json);
      final subs = r2.collections.singleWhere((c) => c.key == 'subtasks');
      expect(subs.counts.skippedDeleted, greaterThanOrEqualTo(1));
      expect(subs.balanced, isTrue);
    });
  });

  group('planner', () {
    test('a dry run after a change counts exactly the change', () async {
      final json = await rich();
      await importRich(env, json);
      byId(json, 'tasks', _task1)['name'] = 'Dry run rename';
      byId(json, 'financeTransactions', _txn1)['amount'] = 77;
      final before = await env.dump(exclude: const []);

      final plan = await env.pipeline().dryRun(sourceOf(json));
      expect(await env.dump(exclude: const []), before);
      expect(plan.tableCounts['tasks']!.updated, 1);
      expect(plan.tableCounts['transactions']!.corrected, 1);
      expect(plan.tableCounts['transactions']!.updated, 0);
      expect(plan.tableCounts['areas']!.created, 0);
      expect(plan.tableCounts['areas']!.unchanged, 2);
      expect(plan.toJson()['missingFromSource'], 0);
    });

    test('an unrelated row that holds the id is a conflict, not overwritten',
        () async {
      const area = '00000000-0000-4000-8000-000000000001';
      await ImportWriter(env.db, env.sync)
          .upsertArea(id: area, name: 'Mine, made in TaskFlow');
      final report = await importRich(env, await rich());
      final areas = report.collections.singleWhere((c) => c.key == 'areas');
      expect(areas.counts.conflictSkipped, 1);
      expect(areas.counts.created, 1);
      expect(areas.balanced, isTrue);
      expect(await env.value<String>('areas', area, 'name'),
          'Mine, made in TaskFlow');
      expect(await ImportLedger(env.db).find('areas', area), isNull);
    });

    test('rows already deleted under a planned id are skipped, never revived',
        () async {
      const area = '00000000-0000-4000-8000-000000000001';
      final w = ImportWriter(env.db, env.sync);
      await w.upsertArea(id: area, name: 'Gone');
      await env.db.customStatement(
          'UPDATE areas SET deleted_at = 5 WHERE id = ?', [area]);
      final report = await importRich(env, await rich());
      final areas = report.collections.singleWhere((c) => c.key == 'areas');
      expect(areas.counts.skippedDeleted, 1);
      expect(await env.value<int>('areas', area, 'deleted_at'), 5);
    });
  });

  group('all or nothing', () {
    test('a failure on a later row rolls everything back', () async {
      final json = await rich();
      final before = await env.dump();
      // Make the database refuse the first subtask insert, which happens
      // after areas, projects and tasks were already written.
      await env.db.customStatement(
        'CREATE TRIGGER boom BEFORE INSERT ON subtasks '
        "BEGIN SELECT RAISE(ABORT, 'injected failure'); END",
      );
      final report = await importRich(env, json);
      expect(report.status, ImportRunStatus.failed);
      expect(report.applied, isFalse);
      // No raw exception text (it can carry user content) is stored.
      expect(report.failure!.message, isNot(contains('injected failure')));
      expect(report.failure!.message, contains('nothing was saved'));
      final stored = (await ImportLedger(env.db).listRuns()).single.reportJson;
      expect(stored, isNot(contains('injected failure')));

      // Compare everything except the two run-history tables' attempt row.
      await env.db.customStatement('DROP TRIGGER boom');
      expect(await env.dump(exclude: const ['import_runs', 'sqlite_master']),
          before);
      expect(await ImportLedger(env.db).count(), 0);
      expect(await env.count('tasks'), 0);
      final runs = await ImportLedger(env.db).listRuns();
      expect(runs.single.status, 'failed');
    });

    test('a record whose parent is missing is skipped by policy, no exception',
        () async {
      final json = await rich();
      final report = await importRich(env, json);
      final subs = report.collections.singleWhere((c) => c.key == 'subtasks');
      expect(subs.skippedOrphans, 1);
      expect(report.status, ImportRunStatus.completed);
    });

    test('cancelling before commit leaves the database untouched', () async {
      final json = await rich();
      final before = await env.dump();
      final cancel = CancelToken();
      var ticks = 0;
      final report = await importRich(
        env,
        json,
        cancel: cancel,
        progress: (p) {
          if (p.phase == ImportPhase.writing && ++ticks == 1) {
            cancel.cancel();
          }
        },
      );
      expect(report.status, ImportRunStatus.cancelled);
      expect(report.applied, isFalse);
      expect(await env.dump(), before);
      expect(await ImportLedger(env.db).count(), 0);
      expect(
          (await ImportLedger(env.db).listRuns()).single.status, 'cancelled');
    });

    test('cancelling at the very last moment still rolls back', () async {
      final json = await rich();
      final before = await env.dump();
      final cancel = CancelToken();
      final report = await importRich(
        env,
        json,
        cancel: cancel,
        progress: (p) {
          if (p.phase == ImportPhase.committing) cancel.cancel();
        },
      );
      expect(report.status, ImportRunStatus.cancelled);
      expect(await env.dump(), before);
    });

    test('a token cancelled before the run starts does nothing', () async {
      final cancel = CancelToken()..cancel();
      final report = await importRich(env, await rich(), cancel: cancel);
      expect(report.status, ImportRunStatus.cancelled);
      expect(await env.count('tasks'), 0);
    });
  });

  group('ledger policy for money (spec 04 section 6.1)', () {
    test('a changed amount becomes a superseding row, never an edit', () async {
      final json = await rich();
      final first = await importRich(env, json);
      final before = await _row(env, 'transactions', _txn1);
      final original =
          await env.value<int>('transactions', _txn1, 'amount_minor');

      byId(json, 'financeTransactions', _txn1)['amount'] = 25.5;
      final report = await importRich(env, json);

      final tx =
          report.collections.singleWhere((c) => c.key == 'financeTransactions');
      expect(tx.counts.corrected, 1);
      expect(tx.counts.updated, 0);
      expect(tx.balanced, isTrue);

      // The original keeps its amount and points at its replacement.
      expect(await env.value<int>('transactions', _txn1, 'amount_minor'),
          original);
      // Every column of the original except the supersession link and its
      // tracking stamp is exactly as imported.
      final after = await _row(env, 'transactions', _txn1);
      for (final k in before.keys) {
        if (const {'superseded_by_id', 'hlc', 'updated_at', 'last_device_id'}
            .contains(k)) {
          continue;
        }
        expect(after[k], before[k], reason: k);
      }
      final newId =
          (await env.value<String>('transactions', _txn1, 'superseded_by_id'))!;
      expect(await env.value<int>('transactions', newId, 'amount_minor'), 2550);
      expect(await env.value<String>('transactions', newId, 'supersedes_id'),
          _txn1);
      expect(
          newId,
          correctionId(
              'transactions',
              _txn1,
              tx.counts.corrected == 1
                  ? _hashOf(json, 'financeTransactions', _txn1)
                  : ''));

      // The ledger now points at the correction.
      final rec =
          (await ImportLedger(env.db).find('financeTransactions', _txn1))!;
      expect(rec.targetId, newId);

      // A third run with the same source is unchanged: no second correction.
      final third = await importRich(env, json);
      final tx3 =
          third.collections.singleWhere((c) => c.key == 'financeTransactions');
      expect(tx3.counts.corrected + tx3.counts.created + tx3.counts.updated, 0);

      // The balance counts the correction only: 2550 instead of 1999 spent.
      int balance(ImportReport r) => r.finance!.accounts
          .singleWhere((a) => a.legacyAccountId == _acct1)
          .tfMinor;
      expect(balance(third), balance(first) - (2550 - 1999));
    });

    test('a category or description change is an in-place update', () async {
      final json = await rich();
      await importRich(env, json);
      byId(json, 'financeTransactions', _txn1)['description'] = 'new words';
      final report = await importRich(env, json);
      final tx =
          report.collections.singleWhere((c) => c.key == 'financeTransactions');
      expect(tx.counts.updated, 1);
      expect(tx.counts.corrected, 0);
      expect(await env.value<String>('transactions', _txn1, 'description'),
          'new words');
      expect(await env.value<String>('transactions', _txn1, 'superseded_by_id'),
          isNull);
    });

    test('a chain of corrections keeps every row', () async {
      final json = await rich();
      await importRich(env, json);
      for (final amount in [11.0, 12.0, 13.0]) {
        byId(json, 'financeTransactions', _txn1)['amount'] = amount;
        final r = await importRich(env, json);
        expect(r.status, ImportRunStatus.completed);
      }
      final rows = await env.db
          .customSelect(
              'SELECT id, supersedes_id, superseded_by_id FROM transactions '
              'WHERE supersedes_id IS NOT NULL OR superseded_by_id IS NOT NULL')
          .get();
      expect(rows.length, 4); // original + three corrections
      final live = await env.db.customSelect(
          'SELECT COUNT(*) AS n FROM transactions '
          'WHERE superseded_by_id IS NULL AND id IN '
          "(SELECT id FROM transactions WHERE supersedes_id IS NOT NULL "
          'OR id = ?)',
          variables: [Variable.withString(_txn1)]).getSingle();
      expect(live.read<int>('n'), 1);
    });
  });

  group('reconciliation', () {
    Map<String, Object?> financeSource({
      required List<Map<String, Object?>> accounts,
      List<Map<String, Object?>> transactions = const [],
      List<Map<String, Object?>> transfers = const [],
    }) =>
        {
          'version': 2,
          'exportedAt': '2026-10-31T10:00:00.000Z',
          'tasks': <Object?>[],
          'recurringTasks': <Object?>[],
          'taskSchedule': <Object?>[],
          'subtasks': <Object?>[],
          'badges': <Object?>[],
          'financeAccounts': accounts,
          'financeTransactions': transactions,
          'financeTransfers': transfers,
        };

    String uid(int n) =>
        '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

    Map<String, Object?> acct(int n, num base, {num? stored}) => {
          'id': uid(n),
          'name': 'Account $n',
          'type': 'cash',
          'baseBalance': base,
          if (stored != null) 'balance': stored,
          'createdAt': '2026-01-01T00:00:00.000Z',
          'updatedAt': '2026-01-01T00:00:00.000Z',
        };

    Map<String, Object?> txn(int n, int account, num amount,
            {String type = 'expense'}) =>
        {
          'id': uid(1000 + n),
          'accountId': uid(account),
          'amount': amount,
          'type': type,
          'date': '2026-02-01',
          'createdAt': '2026-02-01T00:00:00.000Z',
          'updatedAt': '2026-02-01T00:00:00.000Z',
        };

    test('MATCH, DRIFT and MISMATCH are told apart exactly', () async {
      final json = financeSource(
        accounts: [
          acct(1, 1000, stored: 1000 - 19.99), // consistent
          acct(2, 500, stored: 999), // stale stored balance
          acct(3, 100, stored: 100), // a record will be unimportable
        ],
        transactions: [
          txn(1, 1, 19.99),
          txn(2, 2, 0.0),
          txn(3, 3, 10.005), // sub-minor precision: not imported
        ],
      );
      final report = await env.pipeline().run(
            sourceOf(json),
            ownerOverride: true,
          );
      final lines = {
        for (final a in report.finance!.accounts) a.legacyAccountId: a,
      };
      expect(lines[uid(1)]!.status, AccountReconciliationStatus.match);
      expect(lines[uid(1)]!.tfMinor, 98001);
      expect(lines[uid(2)]!.status, AccountReconciliationStatus.drift);
      expect(lines[uid(2)]!.storedMinor, 99900);
      expect(lines[uid(2)]!.tfMinor, 50000);
      expect(lines[uid(3)]!.status, AccountReconciliationStatus.mismatch);
      expect(lines[uid(3)]!.skippedRecordIds, hasLength(1));
    });

    test('a MISMATCH blocks the commit unless the owner overrides', () async {
      final json = financeSource(
        accounts: [acct(3, 100, stored: 100)],
        transactions: [txn(3, 3, 10.005)],
      );
      final before = await env.dump();
      final blocked = await env.pipeline().run(sourceOf(json));
      expect(blocked.status, ImportRunStatus.blocked);
      expect(blocked.applied, isFalse);
      expect(blocked.finance!.blocking, hasLength(1));
      expect(blocked.failure!.kind, 'reconciliationBlocked');
      expect(await env.dump(), before);
      expect(await ImportLedger(env.db).count(), 0);
      expect(await env.count('accounts'), 0);

      final forced = await env.pipeline().run(
            sourceOf(json),
            ownerOverride: true,
          );
      expect(forced.status, ImportRunStatus.completed);
      expect(forced.finance!.overrideApplied, isTrue);
      expect(await env.count('accounts'), 1);
    });

    test('a clean file commits with no override', () async {
      final json = financeSource(
        accounts: [acct(1, 100, stored: 90)],
        transactions: [txn(1, 1, 10)],
      );
      final report = await env.pipeline().run(sourceOf(json));
      expect(report.status, ImportRunStatus.completed);
      expect(report.finance!.clean, isTrue);
      expect(report.finance!.accounts.single.status,
          AccountReconciliationStatus.match);
    });

    test('balances come from stored rows, in minor units', () async {
      final json = financeSource(
        accounts: [acct(1, 0.1 + 0.2)],
        transactions: [txn(1, 1, 0.3, type: 'income')],
      );
      final report = await env.pipeline().run(sourceOf(json));
      expect(report.finance!.accounts.single.tfMinor, 60);
      expect(report.toJsonString(), isNot(contains('0.6')));
    });
  });

  group('reconciliation gate on runs that write no money', () {
    Map<String, Object?> src(num stored, {num amount = 10.005}) => {
          'version': 2,
          'exportedAt': '2026-10-31T10:00:00.000Z',
          'tasks': <Object?>[],
          'recurringTasks': <Object?>[],
          'taskSchedule': <Object?>[],
          'subtasks': <Object?>[],
          'badges': <Object?>[],
          'financeAccounts': [
            {
              'id': '00000000-0000-4000-8000-000000000001',
              'name': 'A',
              'type': 'cash',
              'baseBalance': 100,
              'balance': stored,
              'createdAt': '2026-01-01T00:00:00.000Z',
              'updatedAt': '2026-01-01T00:00:00.000Z',
            },
          ],
          'financeTransactions': [
            {
              'id': '00000000-0000-4000-8000-000000000011',
              'accountId': '00000000-0000-4000-8000-000000000001',
              'amount': amount,
              'type': 'expense',
              'date': '2026-02-01',
              'createdAt': '2026-02-01T00:00:00.000Z',
              'updatedAt': '2026-02-01T00:00:00.000Z',
            },
          ],
          'tags': <Object?>[],
        };

    Map<String, Object?> withBadTxn(Map<String, Object?> j) {
      (j['financeTransactions']! as List<Object?>).add({
        'id': '00000000-0000-4000-8000-000000000012',
        'accountId': '00000000-0000-4000-8000-000000000001',
        'amount': 10.005,
        'type': 'expense',
        'date': '2026-02-02',
        'createdAt': '2026-02-01T00:00:00.000Z',
        'updatedAt': '2026-02-01T00:00:00.000Z',
      });
      return j;
    }

    Map<String, Object?> withTask(Map<String, Object?> j, String id) {
      (j['tasks']! as List<Object?>).add({
        'id': id,
        'name': 'T',
        'status': 'not_started',
        'priority': 'medium',
        'tags': <String>[],
        'createdAt': '2026-10-02T08:00:00.000Z',
        'updatedAt': '2026-10-02T09:00:00.000Z',
      });
      return j;
    }

    test('an old mismatch does not lock out a no-money run, with a warning',
        () async {
      final first =
          await env.pipeline().run(sourceOf(src(100)), ownerOverride: true);
      final next = withTask(src(100), '00000000-0000-4000-8000-0000000000a1');
      final r = await env.pipeline().run(sourceOf(next));
      expect(r.status, ImportRunStatus.completed);
      expect(
          r.notes.join(),
          contains('still unreconciled since run '
              '${first.runId}'));
      expect(await env.count('tasks'), 1);
    });

    test('an unchanged mismatch re-run commits with the warning', () async {
      await env.pipeline().run(sourceOf(src(100)), ownerOverride: true);
      final r = await env.pipeline().run(sourceOf(src(100)));
      expect(r.status, ImportRunStatus.completed);
      expect(r.notes.join(), contains('still unreconciled'));
    });

    test('a NEW mismatch blocks even when no money row is written', () async {
      // Run 1 is clean: the amount imports.
      final ok = await env.pipeline().run(sourceOf(src(100, amount: 10)));
      expect(ok.status, ImportRunStatus.completed);
      // Run 2: the money record became unimportable (a mismatch), nothing
      // else about money is written, and a task is added.
      final next = withBadTxn(withTask(
          src(100, amount: 10), '00000000-0000-4000-8000-0000000000a2'));
      final before = await env.dump();
      final r = await env.pipeline().run(sourceOf(next));
      expect(r.status, ImportRunStatus.blocked);
      expect(await env.dump(), before);
    });

    test('the owner override commits a new mismatch', () async {
      await env.pipeline().run(sourceOf(src(100, amount: 10)));
      final next = withBadTxn(withTask(
          src(100, amount: 10), '00000000-0000-4000-8000-0000000000a2'));
      final r = await env.pipeline().run(sourceOf(next), ownerOverride: true);
      expect(r.status, ImportRunStatus.completed);
      expect(r.finance!.overrideApplied, isTrue);
    });
  });

  group('report notes', () {
    test('a mapping version change is called out', () async {
      final json = await rich();
      final first = await importRich(env, json);
      await env.db.customStatement(
          'UPDATE import_runs SET mapping_version = 0 WHERE id = ?',
          [first.runId]);
      await env.db
          .customStatement('UPDATE import_records SET mapping_version = 1');
      final second = await importRich(env, json);
      // The mapping fix is applied to the untouched rows (rule: reapply on
      // version bump), and the report says so.
      expect(second.notes.join(),
          contains('Mapping v$mappingVersion was applied to'));
    });

    test('legacy id collisions are counted per collection', () async {
      final json = await rich();
      const lower = 'aaaaaaaa-0000-4000-8000-00000000000a';
      final area =
          copyJson(byId(json, 'areas', '00000000-0000-4000-8000-000000000001'));
      (json['areas']! as List<Object?>).addAll([
        {...area, 'id': lower},
        {...area, 'id': lower.toUpperCase()},
      ]);
      final report = await importRich(env, json);
      expect(report.idCollisions['areas'], 1);
      expect(report.toSummaryText(), contains('collide'));
      expect(ImportReport.fromJsonString(report.toJsonString()).idCollisions,
          {'areas': 1});
    });
  });

  group('two devices, one file (the P2 merge precondition)', () {
    test('identical ids and rows, modulo tracking columns', () async {
      final json = await rich();
      final other = await TestEnv.open(clock: TestClock(1780000000000));
      addTearDown(other.close);
      await importRich(env, json);
      await importRich(other, json);

      for (final t in _filled) {
        final a = await _rowsWithoutTracking(env, t);
        final b = await _rowsWithoutTracking(other, t);
        expect(a, b, reason: t);
      }
    });
  });

  group('tags that already exist', () {
    test('a tag made in TaskFlow is reused and the link follows its id',
        () async {
      final json = await rich();
      // A user tag with the same name as an imported one, different id.
      final userTag = (await TagRepository(
        env.db,
        env.sync,
        TombstoneService(env.db, env.sync),
      ).create(name: 'work'))
          .id;
      final report = await importRich(env, json);
      expect(report.status, ImportRunStatus.completed);

      final tags = report.derived.singleWhere((c) => c.key == 'tags');
      expect(tags.counts.adopted, greaterThanOrEqualTo(1));
      expect(await env.count('tags'), 3); // no duplicate "Work"

      // Links point at the surviving tag.
      final links = await env.db.customSelect(
          'SELECT tag_id FROM task_tags WHERE tag_id = ?',
          variables: [Variable.withString(userTag)]).get();
      expect(links, isNotEmpty);
      expect(
          await env.db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);

      // And a re-run is still a no-op.
      final before = await env.dump();
      await importRich(env, json);
      expect(await env.dump(), before);
    });
  });

  group('source archive', () {
    test('the original bytes are kept, checksummed, and recoverable', () async {
      final json = await rich();
      final archive = InMemorySourceArchive();
      final report = await importRich(env, json, archive: archive);
      expect(report.archive, isNotNull);
      expect(report.archive!.sha256, report.sourceSha256);
      final back = await archive.load(report.sourceSha256);
      expect(back, bytesOf(json));
    });

    test('the file archive keeps a gzip copy beside the run', () async {
      final dir = Directory.systemTemp.createTempSync('tf_pipeline_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final json = await rich();
      final report = await importRich(
        env,
        json,
        archive: DirectorySourceArchive(dir),
      );
      expect(File(report.archive!.location!).existsSync(), isTrue);
      expect(report.archive!.storedBytes, lessThan(report.sourceBytes));
    });

    test('a run with an archive but no bytes is a programming error', () async {
      final json = await rich();
      expect(
        () => env.pipeline(archive: InMemorySourceArchive()).run(
              sourceOf(json),
            ),
        throwsArgumentError,
      );
    });
  });

  group('progress', () {
    test('phases arrive in order and writing reports row counts', () async {
      final events = <ImportProgress>[];
      await importRich(env, await rich(), progress: events.add);
      final phases = [for (final e in events) e.phase];
      expect(phases.first, ImportPhase.planning);
      expect(phases.last, ImportPhase.committing);
      final writing =
          events.where((e) => e.phase == ImportPhase.writing).toList();
      expect(writing.last.done, writing.last.total);
      expect(writing.last.fraction, 1.0);
    });
  });

  group('preflight', () {
    test('counts come from the file, with deferred phases', () async {
      final json = await rich();
      final pre = env.pipeline().preflight(sourceOf(json));
      expect(pre.counts['tasks'], 9);
      expect(pre.importedNow['tasks'], 9);
      expect(pre.deferred['pages'], (1, 'P5'));
      expect(pre.version, 2);
      expect(pre.totalRows, greaterThan(pre.importedRows));
    });
  });

  group('the report', () {
    test('JSON is stable, versioned and round-trips', () async {
      final report = await importRich(env, await rich());
      final text = report.toJsonString();
      final again = ImportReport.fromJsonString(text);
      expect(again.toJsonString(), text);
      expect(report.toJson()['reportVersion'], 1);

      // Keys are sorted at every depth.
      final pretty = report.toJsonString(pretty: true);
      expect(pretty, contains('"reportVersion": 1'));

      // The same input on a second database produces the same report apart
      // from run identity and timing.
      final other = await TestEnv.open();
      addTearDown(other.close);
      final r2 = await importRich(other, await rich());
      Map<String, Object?> strip(ImportReport r) => {
            for (final e in r.toJson().entries)
              if (!const {
                'runId',
                'startedAtMillis',
                'finishedAtMillis',
                'finance',
                'habits',
              }.contains(e.key))
                e.key: e.value,
          };
      expect(strip(r2), strip(report));
    });

    test('the persisted run row holds the same report', () async {
      final report = await importRich(env, await rich());
      final run = (await ImportLedger(env.db).findRun(report.runId))!;
      expect(run.status, 'completed');
      expect(run.sourceSha256, report.sourceSha256);
      expect(run.mappingVersion, report.mappingVersion);
      expect(run.reportJson, report.toJsonString());
    });

    test('the summary is plain language and names every account', () async {
      final report = await importRich(env, await rich());
      final text = report.toSummaryText();
      expect(text, startsWith('Import finished'));
      expect(text, contains('MISMATCH'));
      expect(text, contains('DRIFT'));
      expect(text, contains('0 bytes can be recovered'));
      expect(text, contains('arrives in P7'));
    });

    test('legacy streaks are compared, informationally', () async {
      final report = await importRich(env, await rich());
      expect(report.habits, isNotEmpty);
      for (final h in report.habits) {
        expect(h.tfCurrent, isNotNull);
      }
    });
  });

  group('idempotency property', () {
    test('random edits of the fixture: import twice, second run is a no-op',
        () async {
      final base = await rich();
      final random = Random(20261101);
      for (var trial = 0; trial < 12; trial++) {
        final json = copyJson(base);
        // Drop a random subset of records and rename a random subset.
        for (final key in const [
          'tasks',
          'subtasks',
          'habits',
          'habitCompletions',
          'financeTransactions',
          'projects',
        ]) {
          final list =
              (json[key]! as List<Object?>).cast<Map<String, Object?>>();
          list.removeWhere((_) => random.nextInt(5) == 0);
          for (final r in list) {
            if (random.nextInt(4) == 0 && r.containsKey('name')) {
              r['name'] = '${r['name']} v$trial';
            }
          }
        }
        final e = await TestEnv.open();
        try {
          final first = await importRich(e, json);
          expect(first.status, ImportRunStatus.completed, reason: '$trial');
          expect(first.balanced, isTrue, reason: '$trial');
          final dump = await e.dump();
          final ledger = await ImportLedger(e.db).count();

          final second = await importRich(e, json);
          expect(second.status, ImportRunStatus.completed);
          for (final t in second.tables) {
            expect(t.counts.writes, 0, reason: '$trial ${t.table}');
          }
          expect(await e.dump(), dump, reason: 'trial $trial');
          expect(await ImportLedger(e.db).count(), ledger);

          // Importing the original after the edited one converges back,
          // without duplicates.
          final third = await importRich(e, base);
          expect(third.status, ImportRunStatus.completed);
          expect(await e.db.customSelect('PRAGMA foreign_key_check').get(),
              isEmpty);
        } finally {
          await e.close();
        }
      }
    });
  });

  group('scale', () {
    test('20,000 tasks import within budget and report progress', () async {
      final tasks = <Map<String, Object?>>[];
      for (var i = 0; i < 20000; i++) {
        final n = i.toString().padLeft(12, '0');
        tasks.add({
          'id': '00000000-0000-4000-9000-$n',
          'name': 'Generated task $i',
          'description': '',
          'status': 'not_started',
          'priority': 'medium',
          'dueDate': '2026-11-10',
          'tags': i % 10 == 0 ? <String>['bulk'] : <String>[],
          'notes': '',
          'createdAt': '2026-10-02T08:00:00.000Z',
          'updatedAt': '2026-10-02T09:00:00.000Z',
          'taskNumber': i + 1,
        });
      }
      final json = <String, Object?>{
        'version': 2,
        'exportedAt': '2026-10-31T10:00:00.000Z',
        'tasks': tasks,
        'recurringTasks': <Object?>[],
        'taskSchedule': <Object?>[],
        'subtasks': <Object?>[],
        'badges': <Object?>[],
      };
      var ticks = 0;
      final watch = Stopwatch()..start();
      final report = await env.pipeline().run(
        sourceOf(json),
        progress: (p) {
          if (p.phase == ImportPhase.writing) ticks++;
        },
      );
      watch.stop();
      expect(report.status, ImportRunStatus.completed);
      expect(await env.count('tasks'), 20000);
      expect(ticks, greaterThanOrEqualTo(20));
      // Documented budget: 90 s on CI hardware (typically a few seconds).
      expect(watch.elapsed, lessThan(const Duration(seconds: 90)));

      // And the re-import of the same 20,000 is fast and writes nothing.
      final again = Stopwatch()..start();
      final second = await env.pipeline().run(sourceOf(json));
      again.stop();
      expect(
          second.collections
              .firstWhere((c) => c.key == 'tasks')
              .counts
              .unchanged,
          20000);
      expect(again.elapsed, lessThan(const Duration(seconds: 90)));
    }, timeout: const Timeout(Duration(minutes: 5)));
  });
}

String _hashOf(Map<String, Object?> json, String key, String id) {
  final dataset = LegacyDataset.parse(sourceOf(json));
  final mapped = mapDataset(dataset);
  return mapped.rows
      .singleWhere((r) => r.legacyCollection == key && r.legacyId == id)
      .contentHash;
}

/// Rows of [table] without hlc, last_device_id and updated_at.
Future<List<String>> _rowsWithoutTracking(TestEnv e, String table) async {
  final rows = await e.db.customSelect('SELECT * FROM $table').get();
  final out = <String>[];
  for (final r in rows) {
    final data = Map.of(r.data)
      ..remove('hlc')
      ..remove('last_device_id')
      ..remove('updated_at')
      ..remove('task_number');
    final keys = data.keys.toList()..sort();
    out.add([for (final k in keys) '$k=${data[k]}'].join('|'));
  }
  out.sort();
  return out;
}

Future<Map<String, Object?>> _row(TestEnv e, String table, String id) async {
  final rows = await e.db.customSelect(
    'SELECT * FROM $table WHERE id = ?',
    variables: [Variable.withString(id)],
  ).get();
  return Map.of(rows.single.data);
}
