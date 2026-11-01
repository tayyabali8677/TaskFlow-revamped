/// The dry run reconciles balances (apply inside a transaction that always
/// rolls back), so a MISMATCH is known before the owner confirms anything.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart' show ImportLedger;
import 'package:tf_import/tf_import.dart';

import '../support/db_support.dart';

String _uid(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Map<String, Object?> _source({
  required List<Map<String, Object?>> accounts,
  List<Map<String, Object?>> transactions = const [],
  List<Map<String, Object?>> tasks = const [],
}) =>
    {
      'version': 2,
      'exportedAt': '2026-10-31T10:00:00.000Z',
      'tasks': tasks,
      'recurringTasks': <Object?>[],
      'taskSchedule': <Object?>[],
      'subtasks': <Object?>[],
      'badges': <Object?>[],
      'financeAccounts': accounts,
      'financeTransactions': transactions,
      'financeTransfers': <Object?>[],
    };

Map<String, Object?> _acct(int n, num base, num stored) => {
      'id': _uid(n),
      'name': 'Account $n',
      'type': 'cash',
      'baseBalance': base,
      'balance': stored,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    };

Map<String, Object?> _txn(int n, int account, num amount) => {
      'id': _uid(1000 + n),
      'accountId': _uid(account),
      'amount': amount,
      'type': 'expense',
      'date': '2026-02-01',
      'createdAt': '2026-02-01T00:00:00.000Z',
      'updatedAt': '2026-02-01T00:00:00.000Z',
    };

void main() {
  late TestEnv env;

  setUp(() async => env = await TestEnv.open());
  tearDown(() => env.close());

  test('a MISMATCH is on the plan before anything is committed', () async {
    final json = _source(
      accounts: [_acct(3, 100, 100)],
      transactions: [_txn(3, 3, 10.005)],
    );
    final archive = InMemorySourceArchive();
    final before = await env.dump(exclude: const []);

    final plan = await env.pipeline(archive: archive).dryRun(sourceOf(json));

    expect(plan.blocksRun, isTrue);
    expect(plan.finance!.blocking.single.status,
        AccountReconciliationStatus.mismatch);
    // Row-level equality over every table, run history included.
    expect(await env.dump(exclude: const []), before);
    expect(await ImportLedger(env.db).count(), 0);
    expect(await env.count('accounts'), 0);
    expect(await archive.contains(sourceOf(json).sha256), isFalse);
  });

  test('a clean file reconciles to MATCH and does not block', () async {
    final json = _source(
      accounts: [_acct(1, 100, 90)],
      transactions: [_txn(1, 1, 10)],
    );
    final before = await env.dump(exclude: const []);
    final plan = await env.pipeline().dryRun(sourceOf(json));
    expect(plan.blocksRun, isFalse);
    expect(plan.finance!.accounts.single.status,
        AccountReconciliationStatus.match);
    expect(await env.dump(exclude: const []), before);
    // The real run agrees with what the dry run promised.
    final report = await env.pipeline().run(sourceOf(json));
    expect(report.status, ImportRunStatus.completed);
  });

  test('the run still blocks on its own (defence in depth)', () async {
    final json = _source(
      accounts: [_acct(3, 100, 100)],
      transactions: [_txn(3, 3, 10.005)],
    );
    final report = await env.pipeline().run(sourceOf(json));
    expect(report.status, ImportRunStatus.blocked);
  });

  test('an unchanged re-import: dry run is clean and plans no writes',
      () async {
    final json = _source(
      accounts: [_acct(1, 100, 90)],
      transactions: [_txn(1, 1, 10)],
    );
    await env.pipeline().run(sourceOf(json));
    final plan = await env.pipeline().dryRun(sourceOf(json));
    expect(plan.writesAnything, isFalse);
    expect(plan.blocksRun, isFalse);
  });

  test('no finance in the file: no reconciliation, nothing blocks', () async {
    final plan = await env.pipeline().dryRun(sourceOf(_source(accounts: [])));
    expect(plan.finance, isNull);
    expect(plan.blocksRun, isFalse);
  });

  test('cancel during a dry run leaves the database untouched', () async {
    final json = _source(accounts: [_acct(1, 100, 90)]);
    final token = CancelToken();
    final before = await env.dump(exclude: const []);
    await expectLater(
      env.pipeline().dryRun(
        sourceOf(json),
        cancel: token,
        progress: (p) {
          if (p.phase == ImportPhase.planning) token.cancel();
        },
      ),
      throwsA(isA<ImportCancelled>()),
    );
    expect(await env.dump(exclude: const []), before);
  });

  test('20,000 tasks: the dry run is bounded and writes nothing', () async {
    final tasks = <Map<String, Object?>>[
      for (var i = 0; i < 20000; i++)
        {
          'id': '00000000-0000-4000-9000-${i.toString().padLeft(12, '0')}',
          'name': 'Generated task $i',
          'description': '',
          'status': 'not_started',
          'priority': 'medium',
          'dueDate': '2026-11-10',
          'tags': <String>[],
          'notes': '',
          'createdAt': '2026-10-02T08:00:00.000Z',
          'updatedAt': '2026-10-02T09:00:00.000Z',
          'taskNumber': i + 1,
        },
    ];
    final json = _source(accounts: [], tasks: tasks);
    final watch = Stopwatch()..start();
    final plan = await env.pipeline().dryRun(sourceOf(json));
    watch.stop();
    expect(plan.writesAnything, isTrue);
    expect(await env.count('tasks'), 0);
    expect(watch.elapsed, lessThan(const Duration(seconds: 90)));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
