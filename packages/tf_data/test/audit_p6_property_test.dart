/// P6 audit: the read model against an independent fold over random histories.
///
/// A history is a seeded random sequence of repository calls (create, correct,
/// reverse, void, unvoid of all four ledger record kinds, with fees, goals and
/// debts in both directions). After every few steps each account balance from
/// `LedgerReadModel` is compared with a plain SQL fold of the live rows written
/// here from the schema alone (a row counts when it is not deleted, voided or
/// corrected), and with the figures the other repositories report (goal
/// progress, debt position).
library;

import 'dart:math';

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

const pkr = Currency.pkr;
Money rs(int minor) => Money(minor, pkr);

void main() {
  for (final seed in [1, 2, 3, 7, 11, 42, 99, 2026]) {
    test('read model equals the SQL fold, seed $seed', () async {
      final db = openTestDatabase();
      addTearDown(db.close);
      final f = Fixture(db);
      await f.installDevice();
      final tomb = TombstoneService(db, f.sync);
      final accounts = AccountRepository(db, f.sync, tomb);
      final txs = TransactionRepository(db, f.sync);
      final transfers = TransferRepository(db, f.sync);
      final savings = SavingsRepository(db, f.sync, tomb);
      final debts = DebtRepository(db, f.sync, tomb);
      final model = LedgerReadModel(db);
      final rnd = Random(seed);

      final accs = [
        await accounts.create(
            name: 'A', kind: 'cash', openingBalance: rs(10000)),
        await accounts.create(
            name: 'B', kind: 'bank', openingBalance: rs(-2500)),
        await accounts.create(name: 'C', kind: 'wallet', openingBalance: rs(0)),
      ];
      final goals = [
        await savings.createGoal(name: 'G1', target: rs(1000000)),
        await savings.createGoal(name: 'G2', target: rs(500000)),
      ];
      final lent = await debts.create(
          direction: DebtDirection.lent,
          original: rs(900000),
          date: LocalDate(2026, 1, 1));
      final borrowed = await debts.create(
          direction: DebtDirection.borrowed,
          original: rs(900000),
          date: LocalDate(2026, 1, 1));

      String pickAccount() => accs[rnd.nextInt(accs.length)].id;
      LocalDate day() =>
          LocalDate(2026, 1 + rnd.nextInt(12), 1 + rnd.nextInt(28));
      Money amt() => rs(1 + rnd.nextInt(5000));
      Future<List<String>> ids(String table) async => [
            for (final r in await db
                .customSelect('SELECT id FROM $table ORDER BY id')
                .get())
              r.read<String>('id'),
          ];
      T pick<T>(List<T> l) => l[rnd.nextInt(l.length)];

      Future<void> step() async {
        final op = rnd.nextInt(24);
        try {
          switch (op) {
            case 0 || 1 || 2:
              await txs.create(
                  accountId: pickAccount(),
                  type: rnd.nextBool() ? EntryType.income : EntryType.expense,
                  amount: amt(),
                  date: day());
            case 3:
              final l = await ids('transactions');
              if (l.isNotEmpty) await txs.correct(pick(l), amount: amt());
            case 4:
              final l = await ids('transactions');
              if (l.isNotEmpty) await txs.reverse(pick(l), on: day());
            case 5:
              final l = await ids('transactions');
              if (l.isNotEmpty) await txs.voidRecord(pick(l));
            case 6:
              final l = await ids('transactions');
              if (l.isNotEmpty) await txs.unvoid(pick(l));
            case 7 || 8:
              final from = pickAccount();
              var to = pickAccount();
              while (to == from) {
                to = pickAccount();
              }
              final withFee = rnd.nextBool();
              await transfers.create(
                  fromAccountId: from,
                  toAccountId: to,
                  amount: amt(),
                  date: day(),
                  fee: withFee ? rs(1 + rnd.nextInt(50)) : null,
                  feeAccountId: withFee && rnd.nextBool() ? to : null);
            case 9:
              final l = await ids('transfers');
              if (l.isNotEmpty) {
                await transfers.correct(pick(l),
                    amount: amt(),
                    fee: rnd.nextBool() ? rs(rnd.nextInt(40)) : null);
              }
            case 10:
              final l = await ids('transfers');
              if (l.isNotEmpty) await transfers.reverse(pick(l), on: day());
            case 11:
              final l = await ids('transfers');
              if (l.isNotEmpty) await transfers.voidRecord(pick(l));
            case 12:
              final l = await ids('transfers');
              if (l.isNotEmpty) await transfers.unvoid(pick(l));
            case 13 || 14:
              final g = pick(goals).id;
              final acct = rnd.nextBool() ? pickAccount() : null;
              if (rnd.nextInt(4) == 0) {
                await savings.withdraw(g,
                    amount: amt(), date: day(), accountId: acct);
              } else {
                await savings.contribute(g,
                    amount: amt(), date: day(), accountId: acct);
              }
            case 15:
              final l = await ids('savings_contributions');
              if (l.isNotEmpty) await savings.correct(pick(l), amount: amt());
            case 16:
              final l = await ids('savings_contributions');
              if (l.isNotEmpty) await savings.reverse(pick(l), on: day());
            case 17:
              final l = await ids('savings_contributions');
              if (l.isNotEmpty) {
                await (rnd.nextBool()
                    ? savings.voidRecord(pick(l))
                    : savings.unvoid(pick(l)));
              }
            case 18 || 19:
              await debts.addRepayment(pick([lent, borrowed]).id,
                  amount: amt(),
                  date: day(),
                  accountId: rnd.nextBool() ? pickAccount() : null,
                  allowOverpayment: true);
            case 20:
              final l = await ids('debt_repayments');
              if (l.isNotEmpty) {
                await debts.correct(pick(l),
                    amount: amt(), allowOverpayment: true);
              }
            case 21:
              final l = await ids('debt_repayments');
              if (l.isNotEmpty) await debts.reverse(pick(l), on: day());
            case 22:
              final l = await ids('debt_repayments');
              if (l.isNotEmpty) await debts.voidRecord(pick(l));
            default:
              final l = await ids('debt_repayments');
              if (l.isNotEmpty) {
                await debts.unvoid(pick(l), allowOverpayment: true);
              }
          }
        } on LedgerRuleViolation {
          // A refused operation writes nothing; the oracle below will notice
          // if it did.
        }
      }

      Future<int> fold(String sql, String id) async => (await db
              .customSelect(sql, variables: [Variable<String>(id)]).getSingle())
          .read<int>('v');

      Future<void> compare(int step) async {
        final snap = await model.snapshot();
        expect(snap.anomalies, isEmpty, reason: 'seed $seed step $step');
        for (final a in accs) {
          final opening = await fold(
              'SELECT opening_balance_minor AS v FROM accounts WHERE id = ?1',
              a.id);
          const live = 'deleted_at IS NULL AND voided_at IS NULL '
              'AND superseded_by_id IS NULL';
          final tx = await fold(
              "SELECT COALESCE(SUM(CASE entry_type WHEN 'income' THEN "
              'amount_minor ELSE -amount_minor END), 0) AS v '
              'FROM transactions WHERE account_id = ?1 AND $live',
              a.id);
          final trIn = await fold(
              'SELECT COALESCE(SUM(amount_minor), 0) AS v FROM transfers '
              'WHERE to_account_id = ?1 AND $live',
              a.id);
          final trOut = await fold(
              'SELECT COALESCE(SUM(amount_minor), 0) AS v FROM transfers '
              'WHERE from_account_id = ?1 AND $live',
              a.id);
          final fees = await fold(
              'SELECT COALESCE(SUM(fee_minor), 0) AS v FROM transfers '
              'WHERE COALESCE(fee_account_id, from_account_id) = ?1 AND $live',
              a.id);
          final sav = await fold(
              "SELECT COALESCE(SUM(CASE kind WHEN 'contribution' THEN "
              '-amount_minor ELSE amount_minor END), 0) AS v '
              'FROM savings_contributions WHERE account_id = ?1 AND $live',
              a.id);
          // lent: a payment brings money in; borrowed: sends it out; a
          // reversal is the opposite.
          final rep = await fold(
              'SELECT COALESCE(SUM((CASE r.kind WHEN \'payment\' THEN 1 ELSE -1 END) '
              '* (CASE d.direction WHEN \'lent\' THEN 1 ELSE -1 END) '
              '* r.amount_minor), 0) AS v '
              'FROM debt_repayments r JOIN debts d ON d.id = r.debt_id '
              'WHERE r.account_id = ?1 AND r.deleted_at IS NULL '
              'AND r.voided_at IS NULL AND r.superseded_by_id IS NULL',
              a.id);
          final want = opening + tx + trIn - trOut - fees + sav + rep;
          expect(snap.ledger.balanceOf(a.id).minorUnits, want,
              reason: 'seed $seed step $step account ${a.name}');
        }
        // Goal and debt figures agree with the same fold.
        for (final g in goals) {
          final saved = await fold(
              "SELECT COALESCE(SUM(CASE kind WHEN 'contribution' THEN "
              'amount_minor ELSE -amount_minor END), 0) AS v '
              'FROM savings_contributions WHERE goal_id = ?1 AND '
              'deleted_at IS NULL AND voided_at IS NULL AND '
              'superseded_by_id IS NULL',
              g.id);
          final p = await savings.progress(g.id, LocalDate(2026, 12, 31));
          expect(p.saved.minorUnits, saved,
              reason: 'seed $seed step $step goal ${g.name}');
        }
        for (final d in [lent, borrowed]) {
          final paid = await fold(
              "SELECT COALESCE(SUM(CASE kind WHEN 'payment' THEN "
              'amount_minor ELSE -amount_minor END), 0) AS v '
              'FROM debt_repayments WHERE debt_id = ?1 AND '
              'deleted_at IS NULL AND voided_at IS NULL AND '
              'superseded_by_id IS NULL',
              d.id);
          final pos = await debts.position(d.id);
          expect(pos.paid.minorUnits, paid,
              reason: 'seed $seed step $step debt ${d.direction}');
        }
      }

      for (var i = 0; i < 160; i++) {
        await step();
        if (i % 8 == 7) await compare(i);
      }
      await compare(999);
    });
  }
}
