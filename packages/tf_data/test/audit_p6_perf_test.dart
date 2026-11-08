/// P6 audit: 20 000 ledger rows. The queries behind balances, statements and
/// the per-write checks must use an index, and a single-record write must not
/// cost a scan of the whole ledger.
library;

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

const pkr = Currency.pkr;
Money rs(int minor) => Money(minor, pkr);

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late AccountRepository accounts;
  late TransactionRepository txs;
  late List<AccountRow> accs;

  setUp(() async {
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    final tomb = TombstoneService(db, f.sync);
    accounts = AccountRepository(db, f.sync, tomb);
    txs = TransactionRepository(db, f.sync);
    accs = [
      for (var i = 0; i < 5; i++)
        await accounts.create(
            name: 'A$i', kind: 'bank', openingBalance: rs(1000)),
    ];
    // 20 000 rows, a tenth of them corrections / reversals / voids.
    await db.withCaptureSuspended(() async {
      await db.transaction(() async {
        for (var i = 0; i < 20000; i++) {
          final a = accs[i % accs.length].id;
          final month = 1 + (i ~/ 1700) % 12;
          final day = 1 + i % 28;
          final date = '2026-${month.toString().padLeft(2, '0')}-'
              '${day.toString().padLeft(2, '0')}';
          final id = 'p${i.toString().padLeft(6, '0')}';
          final extra = i % 10 == 0
              ? (i % 20 == 0
                  ? ", NULL, NULL, 1700000000000, 'x'"
                  : ", NULL, 'p${(i + 1).toString().padLeft(6, '0')}', NULL, NULL")
              : ', NULL, NULL, NULL, NULL';
          await db.customStatement(
            'INSERT INTO transactions (id, hlc, updated_at, last_device_id, '
            'account_id, entry_type, amount_minor, currency, date, '
            'supersedes_id, superseded_by_id, voided_at, void_reason) '
            "VALUES ('$id', '0000000001700000000000-0000-aaaa', 1, 'd', '$a', "
            "'${i % 3 == 0 ? 'income' : 'expense'}', ${100 + i % 900}, 'PKR', "
            "'$date'$extra)",
          );
        }
      });
    });
  });
  tearDown(() => db.close());

  Future<String> plan(String sql, [List<Object?> args = const []]) async {
    final rows = await db.customSelect('EXPLAIN QUERY PLAN $sql', variables: [
      for (final a in args)
        a is int ? Variable<int>(a) : Variable<String>('$a'),
    ]).get();
    return rows.map((r) => r.read<String>('detail')).join(' | ');
  }

  test('the statement query for one account and a date range uses an index',
      () async {
    final p = await plan(
        'SELECT * FROM transactions WHERE deleted_at IS NULL AND '
        'superseded_by_id IS NULL AND voided_at IS NULL AND account_id = ? '
        "AND date >= '2026-03-01' AND date <= '2026-03-31' "
        'ORDER BY date DESC, id DESC',
        [accs.first.id]);
    expect(p, contains('USING INDEX'), reason: p);
    expect(p, isNot(contains('SCAN transactions')), reason: p);
  });

  test('"is this record reversed" uses the reverses_id index', () async {
    final p = await plan(
        'SELECT id FROM transactions WHERE reverses_id = ? AND '
        'deleted_at IS NULL AND superseded_by_id IS NULL AND voided_at IS NULL',
        ['x']);
    expect(p, contains('idx_transactions_reverses_id'), reason: p);
  });

  test('the fork-rule scan reads corrections only, through an index', () async {
    // effectiveSuperseders: runs before EVERY correct / reverse / void.
    final p = await plan(
        'SELECT id, supersedes_id, superseded_by_id FROM transactions '
        'WHERE deleted_at IS NULL AND (supersedes_id IS NOT NULL OR '
        'superseded_by_id IS NOT NULL)');
    expect(p, isNot(contains('SCAN transactions')), reason: p);
  });

  test('one reversal at 20 000 rows costs well under a ledger scan', () async {
    final sw = Stopwatch()..start();
    await txs.reverse('p000001', on: LocalDate(2026, 6, 1));
    sw.stop();
    // ignore: avoid_print
    print('reverse at 20k rows: ${sw.elapsedMilliseconds} ms');
    // A full snapshot of 20k rows into domain objects takes far longer than
    // an indexed lookup; 150 ms is generous for a single reversal.
    expect(sw.elapsedMilliseconds, lessThan(150),
        reason: 'reverse took ${sw.elapsedMilliseconds} ms');
  });

  test('one account balance at 20 000 rows stays interactive', () async {
    final model = LedgerReadModel(db);
    final sw = Stopwatch()..start();
    final r = await model.balanceOf(accs.first.id);
    sw.stop();
    expect(r, isA<Balance>());
    // ignore: avoid_print
    print('balanceOf at 20k rows: ${sw.elapsedMilliseconds} ms');
    expect(sw.elapsedMilliseconds, lessThan(1500),
        reason: 'balanceOf took ${sw.elapsedMilliseconds} ms');
  });
}
