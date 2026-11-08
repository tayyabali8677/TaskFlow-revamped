/// P6 audit: ways to change a stored ledger fact that the guard triggers and
/// the repositories could miss.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

const pkr = Currency.pkr;
Money rs(int minor) => Money(minor, pkr);
final d1 = LocalDate(2026, 3, 1);

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late AccountRepository accounts;
  late TransactionRepository txs;
  late TransferRepository transfers;
  late SavingsRepository savings;
  late DebtRepository debts;

  setUp(() async {
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    final tomb = TombstoneService(db, f.sync);
    accounts = AccountRepository(db, f.sync, tomb);
    txs = TransactionRepository(db, f.sync);
    transfers = TransferRepository(db, f.sync);
    savings = SavingsRepository(db, f.sync, tomb);
    debts = DebtRepository(db, f.sync, tomb);
  });
  tearDown(() => db.close());

  Future<String> sel(String sql) async =>
      '${(await db.customSelect(sql).getSingle()).data.values.first}';

  Future<Object?> attempt(String sql) async {
    try {
      await db.customStatement(sql);
    } catch (e) {
      return e;
    }
    return null;
  }

  group('INSERT OR REPLACE over an existing ledger row', () {
    test('transactions: amount cannot be rewritten by REPLACE', () async {
      final a = await accounts.create(
          name: 'Cash', kind: 'cash', openingBalance: rs(0));
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(500), date: d1);
      final failure = await attempt(
        'INSERT OR REPLACE INTO transactions '
        '(id, hlc, updated_at, last_device_id, account_id, entry_type, '
        'amount_minor, currency, date) '
        'SELECT id, hlc, updated_at, last_device_id, account_id, entry_type, '
        "999999, currency, date FROM transactions WHERE id = '${t.id}'",
      );
      expect(failure, isNotNull, reason: 'REPLACE rewrote a ledger fact');
      expect(await sel('SELECT amount_minor FROM transactions'), '500');
    });

    test('REPLACE cannot erase the void of a row', () async {
      final a = await accounts.create(
          name: 'Cash', kind: 'cash', openingBalance: rs(0));
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(500), date: d1);
      await txs.voidRecord(t.id);
      final failure = await attempt(
        'INSERT OR REPLACE INTO transactions '
        '(id, hlc, updated_at, last_device_id, account_id, entry_type, '
        'amount_minor, currency, date) '
        'SELECT id, hlc, updated_at, last_device_id, account_id, entry_type, '
        "amount_minor, currency, date FROM transactions WHERE id = '${t.id}'",
      );
      expect(
          failure != null ||
              await sel('SELECT voided_at IS NOT NULL FROM transactions') ==
                  '1',
          isTrue,
          reason: 'REPLACE brought a voided row back to life');
    });

    for (final table in [
      'transfers',
      'savings_contributions',
      'debt_repayments'
    ]) {
      test('$table: a REPLACE with a different amount is refused', () async {
        final a = await accounts.create(
            name: 'A', kind: 'cash', openingBalance: rs(0));
        final b = await accounts.create(
            name: 'B', kind: 'cash', openingBalance: rs(0));
        switch (table) {
          case 'transfers':
            await transfers.create(
                fromAccountId: a.id,
                toAccountId: b.id,
                amount: rs(500),
                date: d1);
          case 'savings_contributions':
            final g = await savings.createGoal(name: 'G', target: rs(9999));
            await savings.contribute(g.id,
                amount: rs(500), date: d1, accountId: a.id);
          default:
            final d = await debts.create(
                direction: DebtDirection.lent, original: rs(9999), date: d1);
            await debts.addRepayment(d.id,
                amount: rs(500), date: d1, accountId: a.id);
        }
        final cols = (await db.customSelect('PRAGMA table_info($table)').get())
            .map((r) => r.read<String>('name'))
            .toList();
        final list = cols.join(', ');
        final sub = cols.map((c) => c == 'amount_minor' ? '777' : c).join(', ');
        final failure = await attempt(
            'INSERT OR REPLACE INTO $table ($list) SELECT $sub FROM $table');
        expect(failure, isNotNull, reason: 'REPLACE rewrote a $table fact');
        expect(await sel('SELECT amount_minor FROM $table'), '500');
      });
    }
  });

  group('other raw writes', () {
    test('changing the primary key of a ledger row is refused', () async {
      final a = await accounts.create(
          name: 'Cash', kind: 'cash', openingBalance: rs(0));
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(500), date: d1);
      final r = await txs.reverse(t.id, on: d1);
      final failure = await attempt(
          "UPDATE transactions SET id = 'moved' WHERE id = '${t.id}'");
      expect(failure, isNotNull,
          reason: 'the original ${t.id} was renamed; its reversal ${r.id} '
              'now points at nothing');
    });

    test('physical DELETE of a ledger row is refused', () async {
      final a = await accounts.create(
          name: 'Cash', kind: 'cash', openingBalance: rs(0));
      await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(500), date: d1);
      expect(await attempt('DELETE FROM transactions'), isNotNull);
    });

    test('the tombstone service cannot delete a ledger row', () async {
      final a = await accounts.create(
          name: 'Cash', kind: 'cash', openingBalance: rs(0));
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(500), date: d1);
      final svc = TombstoneService(db, f.sync);
      await expectLater(
          svc.softDelete('transactions', t.id), throwsA(anything));
    });

    test('the opening balance of an account with history is locked in SQL',
        () async {
      final a = await accounts.create(
          name: 'Cash', kind: 'cash', openingBalance: rs(1000));
      await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(500), date: d1);
      final failure =
          await attempt('UPDATE accounts SET opening_balance_minor = 5');
      expect(failure, isNotNull,
          reason: 'opening balance of an account with history was rewritten');
    });
  });
}
