/// P6 audit: money rules of the repositories that a random history is unlikely
/// to hit on purpose.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

const pkr = Currency.pkr;
Money rs(int minor) => Money(minor, pkr);
final d1 = LocalDate(2026, 3, 1);
final d2 = LocalDate(2026, 3, 2);

Matcher violates(LedgerRule rule) => throwsA(
      isA<LedgerRuleViolation>().having((e) => e.rule, 'rule', rule),
    );

void main() {
  tombstoneAudit();
  late TaskFlowDatabase db;
  late Fixture f;
  late AccountRepository accounts;
  late TransactionRepository txs;
  late TransferRepository transfers;
  late SavingsRepository savings;
  late DebtRepository debts;
  late BudgetRepository budgets;
  late FinanceCategoryRepository categories;
  late LedgerReadModel ledger;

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
    budgets = BudgetRepository(db, f.sync, tomb);
    categories = FinanceCategoryRepository(db, f.sync, tomb);
    ledger = LedgerReadModel(db);
  });
  tearDown(() => db.close());

  Future<AccountRow> acct([int opening = 0, String name = 'A']) =>
      accounts.create(name: name, kind: 'bank', openingBalance: rs(opening));
  Future<int> bal(String id) async =>
      ((await ledger.balanceOf(id)) as Balance).money.minorUnits;

  group('integer range', () {
    const big = 1 << 62; // 4.6e18: two of them wrap a 64-bit sum
    test('an amount beyond 2^53-1 is refused everywhere it enters', () async {
      final a = await acct();
      final b = await acct(0, 'B');
      final cat = await categories.create(name: 'Food', kind: 'expense');
      final goal = await savings.createGoal(name: 'G', target: rs(1000));
      final debt = await debts.create(
          direction: DebtDirection.lent, original: rs(1000), date: d1);
      final tx = await txs.create(
          accountId: a.id, type: EntryType.income, amount: rs(100), date: d1);
      final tr = (await transfers.create(
              fromAccountId: a.id, toAccountId: b.id, amount: rs(10), date: d1))
          .row;

      Future<void> refused(Future<Object?> Function() op, String what) =>
          expectLater(op(), violates(LedgerRule.invalid), reason: what);

      await refused(
          () => txs.create(
              accountId: a.id,
              type: EntryType.income,
              amount: rs(big),
              date: d1),
          'transaction');
      await refused(() => txs.correct(tx.id, amount: rs(big)), 'tx correct');
      await refused(
          () => transfers.create(
              fromAccountId: a.id,
              toAccountId: b.id,
              amount: rs(big),
              date: d1),
          'transfer');
      await refused(
          () => transfers.create(
              fromAccountId: a.id,
              toAccountId: b.id,
              amount: rs(5),
              fee: rs(big),
              date: d1),
          'fee');
      await refused(
          () => transfers.correct(tr.id, amount: rs(big)), 'transfer correct');
      await refused(
          () => savings.createGoal(name: 'H', target: rs(big)), 'goal target');
      await refused(
          () => savings.contribute(goal.id, amount: rs(big), date: d1),
          'contribution');
      await refused(
          () => debts.create(
              direction: DebtDirection.lent, original: rs(big), date: d1),
          'debt');
      await refused(
          () => debts.addRepayment(debt.id,
              amount: rs(big), date: d1, allowOverpayment: true),
          'repayment');
      await refused(
          () => budgets.setLimit(
              categoryId: cat.id, month: LocalMonth(2026, 3), limit: rs(big)),
          'budget');
      await refused(
          () =>
              accounts.create(name: 'X', kind: 'cash', openingBalance: rs(big)),
          'opening');
      await refused(
          () => accounts.create(
              name: 'Y', kind: 'cash', openingBalance: rs(-big)),
          'negative opening');
    });

    test('two incomes of the largest safe amount add up exactly', () async {
      final a = await acct();
      const max = Money.maxMinorUnits;
      await txs.create(
          accountId: a.id, type: EntryType.income, amount: rs(max), date: d1);
      await txs.create(
          accountId: a.id, type: EntryType.income, amount: rs(max), date: d1);
      expect(await bal(a.id), 2 * max);
    });
  });

  group('transfer correction', () {
    test('a negative fee on a correction is a typed refusal', () async {
      final a = await acct(1000);
      final b = await acct(0, 'B');
      final t = (await transfers.create(
              fromAccountId: a.id,
              toAccountId: b.id,
              amount: rs(100),
              fee: rs(5),
              date: d1))
          .row;
      await expectLater(
          transfers.correct(t.id, fee: rs(-5)), violates(LedgerRule.invalid));
      // Nothing was written: the original still stands and counts once.
      expect(await bal(a.id), 1000 - 100 - 5);
    });

    test('dropping the fee in a correction returns the fee to the account',
        () async {
      final a = await acct(1000);
      final b = await acct(0, 'B');
      final t = (await transfers.create(
              fromAccountId: a.id,
              toAccountId: b.id,
              amount: rs(100),
              fee: rs(5),
              date: d1))
          .row;
      await transfers.correct(t.id, fee: rs(0));
      expect(await bal(a.id), 900);
      expect(await bal(b.id), 100);
    });

    test('a reversal never takes the fee twice and never returns it', () async {
      final a = await acct(1000);
      final b = await acct(0, 'B');
      final t = (await transfers.create(
              fromAccountId: a.id,
              toAccountId: b.id,
              amount: rs(100),
              fee: rs(5),
              feeAccountId: b.id,
              date: d1))
          .row;
      await transfers.reverse(t.id, on: d2);
      expect(await bal(a.id), 1000);
      expect(await bal(b.id), -5);
    });
  });

  group('refund bookkeeping', () {
    test('reversal of a reversal, of a voided or a corrected record', () async {
      final a = await acct(1000);
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      final r = await txs.reverse(t.id, on: d2);
      await expectLater(
          txs.reverse(r.id, on: d2), violates(LedgerRule.reversalOfReversal));
      await expectLater(
          txs.reverse(t.id, on: d2), violates(LedgerRule.alreadyReversed));
      // Correcting the reversal keeps it the one live reversal.
      final r2 = await txs.correct(r.id, amount: rs(40));
      await expectLater(
          txs.reverse(t.id, on: d2), violates(LedgerRule.alreadyReversed));
      await expectLater(
          txs.reverse(r2.id, on: d2), violates(LedgerRule.reversalOfReversal));
      expect(await bal(a.id), 1000 - 100 + 40);
      // Voiding the live reversal frees the original for a new refund, and
      // un-voiding the old one afterwards would count two.
      await txs.voidRecord(r2.id);
      expect(await bal(a.id), 900);
      final r3 = await txs.reverse(t.id, on: d2);
      await expectLater(
          txs.unvoid(r2.id), violates(LedgerRule.alreadyReversed));
      expect(await bal(a.id), 1000);
      expect(r3.reversesId, t.id);
    });

    test('void of an original with a live reversal, and of a corrected one',
        () async {
      final a = await acct(1000);
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      await txs.reverse(t.id, on: d2);
      await expectLater(
          txs.voidRecord(t.id), violates(LedgerRule.hasLiveReversal));
      await expectLater(txs.correct(t.id, amount: rs(5)),
          violates(LedgerRule.hasLiveReversal));
      expect(await bal(a.id), 1000);
    });
  });

  group('currency mixing', () {
    test('every link between records checks the currency', () async {
      final usd = await accounts.create(
          name: 'USD',
          kind: 'bank',
          openingBalance: const Money(0, Currency.usd));
      final p = await acct(1000);
      final goal = await savings.createGoal(name: 'G', target: rs(1000));
      final debt = await debts.create(
          direction: DebtDirection.borrowed, original: rs(1000), date: d1);
      await expectLater(
          savings.contribute(goal.id,
              amount: rs(10), date: d1, accountId: usd.id),
          violates(LedgerRule.currencyMismatch));
      await expectLater(
          savings.contribute(goal.id,
              amount: const Money(10, Currency.usd), date: d1),
          violates(LedgerRule.currencyMismatch));
      await expectLater(
          debts.addRepayment(debt.id,
              amount: rs(10), date: d1, accountId: usd.id),
          violates(LedgerRule.currencyMismatch));
      await expectLater(
          transfers.create(
              fromAccountId: p.id,
              toAccountId: usd.id,
              amount: rs(10),
              date: d1),
          violates(LedgerRule.currencyMismatch));
      final tx = await txs.create(
          accountId: p.id, type: EntryType.expense, amount: rs(10), date: d1);
      await expectLater(txs.correct(tx.id, accountId: usd.id),
          violates(LedgerRule.currencyMismatch));
      await expectLater(accounts.setCurrency(p.id, Currency.usd),
          violates(LedgerRule.accountInUse));
    });
  });
}

void tombstoneAudit() {
  group('a ledger row tombstoned by another device', () {
    late TaskFlowDatabase db;
    late Fixture f;
    setUp(() async {
      db = openTestDatabase();
      f = Fixture(db);
      await f.installDevice();
    });
    tearDown(() => db.close());

    test('is reported as an anomaly, not silently dropped from the totals',
        () async {
      final tomb = TombstoneService(db, f.sync);
      final accounts = AccountRepository(db, f.sync, tomb);
      final txs = TransactionRepository(db, f.sync);
      final a = await accounts.create(
          name: 'A', kind: 'bank', openingBalance: rs(1000));
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(300), date: d1);
      // What a sync apply does: the guards are inert while it runs.
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE transactions SET deleted_at = 1 WHERE id = ?', [t.id]));
      final snap = await LedgerReadModel(db).snapshot();
      expect(snap.isComplete, isFalse,
          reason: 'the balance ${snap.ledger.balanceOf(a.id).format()} is '
              'missing a transaction and says nothing');
      expect(snap.anomalies.single.recordId, t.id);
    });
  });
}
