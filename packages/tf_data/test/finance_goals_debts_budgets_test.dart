/// Budgets, savings goals with their contributions, and debts with their
/// repayments (P6-T05) over schema v8.
///
/// The ledger rules of `finance_ledger_test.dart` hold for contributions and
/// repayments too (a second live reversal is refused, a record with a live
/// reversal cannot be voided or corrected, a reversal of a reversal is
/// refused, a voided record cannot be corrected), and a repayment needs its
/// debt.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

const pkr = Currency.pkr;
Money rs(int minor) => Money(minor, pkr);
final d1 = LocalDate(2026, 3, 1);
final d2 = LocalDate(2026, 3, 2);
final d3 = LocalDate(2026, 3, 3);
final m3 = LocalMonth(2026, 3);
final m4 = LocalMonth(2026, 4);
final m6 = LocalMonth(2026, 6);

Matcher violates(LedgerRule rule) => throwsA(
      isA<LedgerRuleViolation>().having((e) => e.rule, 'rule', rule),
    );

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late TombstoneService tombstones;
  late AccountRepository accounts;
  late FinanceCategoryRepository categories;
  late TransactionRepository txs;
  late BudgetRepository budgets;
  late SavingsRepository savings;
  late DebtRepository debts;
  late LedgerReadModel ledger;

  setUp(() async {
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    tombstones = TombstoneService(db, f.sync);
    accounts = AccountRepository(db, f.sync, tombstones);
    categories = FinanceCategoryRepository(db, f.sync, tombstones);
    txs = TransactionRepository(db, f.sync);
    budgets = BudgetRepository(db, f.sync, tombstones);
    savings = SavingsRepository(db, f.sync, tombstones);
    debts = DebtRepository(db, f.sync, tombstones);
    ledger = LedgerReadModel(db);
  });
  tearDown(() => db.close());

  Future<AccountRow> cash([int opening = 100000, String name = 'Cash']) =>
      accounts.create(name: name, kind: 'cash', openingBalance: rs(opening));

  Future<Money> balance(String accountId) async =>
      ((await ledger.balanceOf(accountId)) as Balance).money;

  Future<Object?> one(String sql) async =>
      (await db.customSelect(sql).getSingle()).data.values.first;

  Future<List<Map<String, Object?>>> moneyColumns(String table) async => [
        for (final r
            in await db.customSelect('SELECT * FROM $table ORDER BY id').get())
          {
            'id': r.data['id'],
            for (final c in ledgerImmutableColumns[table]!) c: r.data[c],
          },
      ];

  Future<void> boom(String table, String column) => db.customStatement(
      'CREATE TEMP TRIGGER boom BEFORE UPDATE OF $column ON $table '
      "BEGIN SELECT RAISE(ABORT, 'injected failure'); END");

  // ───────────────────────────────────────────────────────────────── budgets

  group('budgets', () {
    late FinanceCategoryRow food;
    late FinanceCategoryRow fun;
    setUp(() async {
      food = await categories.create(name: 'Food', kind: 'expense');
      fun = await categories.create(name: 'Fun', kind: 'expense');
    });

    test('setLimit upserts by the deterministic id and keeps one live row',
        () async {
      final a = await budgets.setLimit(
          categoryId: food.id, month: m3, limit: rs(50000));
      expect(a.id, budgetId(food.id, '2026-03').toString());
      expect(a.alertThresholdPct, 80);
      final b = await budgets.setLimit(
          categoryId: food.id,
          month: m3,
          limit: rs(60000),
          thresholdPercent: 90);
      expect(b.id, a.id);
      expect(b.limitMinor, 60000);
      expect(b.alertThresholdPct, 90);
      expect(b.hlc.compareTo(a.hlc), greaterThan(0));
      expect(await one('SELECT COUNT(*) FROM budgets'), 1);
      // The threshold survives a later limit change.
      final c = await budgets.setLimit(
          categoryId: food.id, month: m3, limit: rs(70000));
      expect(c.alertThresholdPct, 90);
    });

    test('two devices derive the same row for the same category and month',
        () async {
      final other = openTestDatabase();
      addTearDown(other.close);
      final of = Fixture(other);
      await of.installDevice();
      final ot = TombstoneService(other, of.sync);
      final oc = FinanceCategoryRepository(other, of.sync, ot);
      // Same category id on both (a built-in default).
      await categories.ensureDefaults();
      await oc.ensureDefaults();
      final groceries = builtinFinanceCategoryId('Groceries', 'expense');
      final here = await budgets.setLimit(
          categoryId: groceries, month: m3, limit: rs(1000));
      final there = await BudgetRepository(other, of.sync, ot)
          .setLimit(categoryId: groceries, month: m3, limit: rs(2000));
      expect(here.id, there.id);
    });

    test('remove tombstones; setting again revives the same row', () async {
      final a = await budgets.setLimit(
          categoryId: food.id, month: m3, limit: rs(100));
      await budgets.remove(food.id, m3);
      expect(await budgets.find(food.id, m3), isNull);
      await budgets.remove(food.id, m3); // idempotent
      final b = await budgets.setLimit(
          categoryId: food.id, month: m3, limit: rs(200));
      expect(b.id, a.id);
      expect(b.deletedAt, isNull);
      expect(await one('SELECT COUNT(*) FROM budgets'), 1);
    });

    test('refuses a non-positive limit, a bad threshold, an unknown category',
        () async {
      await expectLater(
          budgets.setLimit(categoryId: food.id, month: m3, limit: rs(0)),
          violates(LedgerRule.invalid));
      await expectLater(
          budgets.setLimit(
              categoryId: food.id,
              month: m3,
              limit: rs(5),
              thresholdPercent: 0),
          throwsArgumentError);
      await expectLater(
          budgets.setLimit(
              categoryId: food.id,
              month: m3,
              limit: rs(5),
              thresholdPercent: 101),
          throwsArgumentError);
      await expectLater(
          budgets.setLimit(categoryId: 'ghost', month: m3, limit: rs(5)),
          violates(LedgerRule.unknownCategory));
      expect(await one('SELECT COUNT(*) FROM budgets'), 0);
    });

    test('copyForward writes only the missing rows, in one clock reading',
        () async {
      await budgets.setLimit(categoryId: food.id, month: m3, limit: rs(500));
      await budgets.setLimit(
          categoryId: fun.id, month: m3, limit: rs(300), thresholdPercent: 70);
      await budgets.setLimit(categoryId: fun.id, month: m4, limit: rs(999));
      expect(await budgets.copyForward(m3, m4), 1);
      expect((await budgets.find(food.id, m4))!.limitMinor, 500);
      expect((await budgets.find(fun.id, m4))!.limitMinor, 999,
          reason: 'an existing row is not overwritten');
      expect(await budgets.copyForward(m3, m4), 0);
      await budgets.remove(food.id, m4);
      expect(await budgets.copyForward(m3, m4), 1,
          reason: 'a removed row is revived');
      expect(
          await one('SELECT COUNT(*) FROM budgets WHERE period_month = '
              "'2026-04'"),
          2);
      await expectLater(budgets.copyForward(m3, m3), throwsArgumentError);
    });

    test('a month without a row inherits the latest earlier one (derived)',
        () async {
      await budgets.setLimit(categoryId: food.id, month: m3, limit: rs(500));
      final e = await budgets.effective(food.id, m6);
      expect(e!.limit, rs(500));
      expect(e.isInherited, isTrue);
      expect(e.inheritedFrom, m3);
      expect(await budgets.effective(food.id, LocalMonth(2026, 2)), isNull);
      expect((await budgets.history(food.id)).map((b) => b.periodMonth),
          ['2026-03']);
    });

    test('budget status reads the ledger: spent is derived, never stored',
        () async {
      final a = await cash();
      await budgets.setLimit(categoryId: food.id, month: m3, limit: rs(1000));
      await txs.create(
          accountId: a.id,
          type: EntryType.expense,
          amount: rs(850),
          date: d1,
          categoryId: food.id);
      final voided = await txs.create(
          accountId: a.id,
          type: EntryType.expense,
          amount: rs(400),
          date: d1,
          categoryId: food.id);
      await txs.voidRecord(voided.id);
      final s = await ledger.snapshot();
      expect(s.ledger.spendByCategory(d1, LocalDate(2026, 3, 31), pkr)[food.id],
          rs(850));
      expect(
          await db
              .customSelect('PRAGMA table_info(budgets)')
              .get()
              .then((r) => r.map((c) => c.read<String>('name')).toList()),
          isNot(contains('spent_minor')));
    });

    test('deleting a category takes its budgets; undo brings them back',
        () async {
      await budgets.setLimit(categoryId: fun.id, month: m3, limit: rs(500));
      final counts = await categories.delete(fun.id);
      expect(counts.byTable['budgets'], 1);
      expect(await budgets.find(fun.id, m3), isNull);
      await categories.restore(fun.id, expectedHlc: counts.deleteHlc!);
      expect(await budgets.find(fun.id, m3), isNotNull);
    });
  });

  // ───────────────────────────────────────────────────────── savings goals

  group('savings goals', () {
    test(
        'create, update, achieved flag, archive; the currency locks with '
        'contributions', () async {
      final g = await savings.createGoal(
          name: ' Car ',
          target: rs(1000000),
          emoji: '🚗',
          targetDate: LocalDate(2027, 1, 1));
      expect(g.name, 'Car');
      expect(g.targetDate, LocalDate(2027, 1, 1));
      final u = await savings.updateGoal(g.id,
          name: const Value('New car'),
          target: rs(2000000),
          archived: const Value(true));
      expect(u.name, 'New car');
      expect(u.targetMinor, 2000000);
      expect(u.archived, isTrue);
      expect(await savings.goals(includeArchived: false), isEmpty);
      expect((await savings.markAchieved(g.id)).achievedAt, isNotNull);
      expect((await savings.markAchieved(g.id, achieved: false)).achievedAt,
          isNull);
      await savings.updateGoal(g.id, target: const Money(5, Currency.usd));
      await savings.updateGoal(g.id, target: rs(5000));
      await savings.contribute(g.id, amount: rs(100), date: d1);
      await expectLater(
          savings.updateGoal(g.id, target: const Money(5, Currency.usd)),
          violates(LedgerRule.currencyMismatch));
      await expectLater(
          savings.createGoal(name: ' ', target: rs(5)), throwsArgumentError);
      await expectLater(savings.createGoal(name: 'x', target: rs(0)),
          violates(LedgerRule.invalid));
    });

    test('contribution_updates_balance_and_progress_in_one_row', () async {
      final a = await cash(100000);
      final g = await savings.createGoal(name: 'Trip', target: rs(50000));
      final w = await savings.contribute(g.id,
          amount: rs(12000), date: d1, accountId: a.id, note: 'first');
      expect(w.warnings, isEmpty);
      // ONE row is both the goal fact and the account effect.
      expect(await one('SELECT COUNT(*) FROM savings_contributions'), 1);
      expect(await one('SELECT COUNT(*) FROM transactions'), 0);
      expect(await one('SELECT COUNT(*) FROM transfers'), 0);
      expect(await balance(a.id), rs(88000));
      final p = await savings.progress(g.id, d1);
      expect(p.saved, rs(12000));
      expect(p.percent, 24);
      expect(p.remaining, rs(38000));
      // The account balance and the goal can never disagree: both come from
      // the same row, so voiding it moves both.
      await savings.voidRecord(w.row.id);
      expect(await balance(a.id), rs(100000));
      expect((await savings.progress(g.id, d1)).saved, rs(0));
    });

    test(
        'a withdrawal puts the money back; an accountless contribution '
        'moves no account', () async {
      final a = await cash(1000);
      final g = await savings.createGoal(name: 'Trip', target: rs(5000));
      await savings.contribute(g.id,
          amount: rs(600), date: d1, accountId: a.id);
      await savings.withdraw(g.id,
          amount: rs(200), date: d2, accountId: a.id, note: 'bought a bag');
      await savings.contribute(g.id, amount: rs(100), date: d3);
      expect(await balance(a.id), rs(1000 - 600 + 200));
      expect((await savings.progress(g.id, d3)).saved, rs(600 - 200 + 100));
      final over = await savings.withdraw(g.id, amount: rs(5000), date: d3);
      expect(over.warnings, isEmpty);
      expect((await savings.progress(g.id, d3)).isOverWithdrawn, isTrue);
    });

    test('spending an account below zero is a warning, not an error', () async {
      final a = await cash(100);
      final g = await savings.createGoal(name: 'Trip', target: rs(5000));
      final w = await savings.contribute(g.id,
          amount: rs(250), date: d1, accountId: a.id);
      expect(w.warnings.single.accountId, a.id);
      expect(w.warnings.single.balanceAfter, rs(-150));
      expect(await balance(a.id), rs(-150));
    });

    test('refuses a missing goal or account, a zero amount, another currency',
        () async {
      final a = await cash();
      final usd = await accounts.create(
          name: 'USD',
          kind: 'bank',
          openingBalance: const Money(0, Currency.usd));
      final g = await savings.createGoal(name: 'Trip', target: rs(5000));
      await expectLater(savings.contribute('ghost', amount: rs(5), date: d1),
          violates(LedgerRule.unknownGoal));
      await expectLater(savings.contribute(g.id, amount: rs(0), date: d1),
          violates(LedgerRule.invalid));
      await expectLater(
          savings.contribute(g.id,
              amount: const Money(5, Currency.usd), date: d1),
          violates(LedgerRule.currencyMismatch));
      await expectLater(
          savings.contribute(g.id, amount: rs(5), date: d1, accountId: usd.id),
          violates(LedgerRule.currencyMismatch));
      await expectLater(
          savings.contribute(g.id, amount: rs(5), date: d1, accountId: 'ghost'),
          violates(LedgerRule.unknownAccount));
      expect(await one('SELECT COUNT(*) FROM savings_contributions'), 0);
      expect(await balance(a.id), rs(100000));
    });

    test('correct, reverse, void, unvoid follow the ledger rules', () async {
      final a = await cash(1000);
      final g = await savings.createGoal(name: 'Trip', target: rs(5000));
      final c0 = await savings.contribute(g.id,
          amount: rs(300), date: d1, accountId: a.id);
      final c = await savings.correct(c0.row.id, amount: rs(350));
      expect(c.row.supersedesId, c0.row.id);
      expect((await savings.findContribution(c0.row.id))!.supersededById,
          c.row.id);
      expect(await balance(a.id), rs(650));
      expect((await savings.progress(g.id, d1)).saved, rs(350));
      await expectLater(savings.correct(c0.row.id, amount: rs(1)),
          violates(LedgerRule.superseded));
      await expectLater(
          savings.correct(c.row.id), violates(LedgerRule.noChange));
      await expectLater(
          savings.voidRecord(c0.row.id), violates(LedgerRule.superseded));

      final r = await savings.reverse(c.row.id, on: d2);
      expect(r.kind, 'withdrawal');
      expect(await balance(a.id), rs(1000));
      expect((await savings.progress(g.id, d2)).saved, rs(0));
      await expectLater(savings.reverse(c.row.id, on: d3),
          violates(LedgerRule.alreadyReversed));
      await expectLater(savings.reverse(r.id, on: d3),
          violates(LedgerRule.reversalOfReversal));
      await expectLater(
          savings.voidRecord(c.row.id), violates(LedgerRule.hasLiveReversal));
      await expectLater(savings.correct(c.row.id, amount: rs(1)),
          violates(LedgerRule.hasLiveReversal));

      await savings.voidRecord(r.id, reason: 'it did go through');
      expect(await balance(a.id), rs(650));
      await savings.voidRecord(c.row.id);
      await expectLater(
          savings.unvoid(r.id), violates(LedgerRule.reversalOrphan));
      await expectLater(savings.correct(c.row.id, amount: rs(1)),
          violates(LedgerRule.voided));
      await expectLater(
          savings.reverse(c.row.id, on: d3), violates(LedgerRule.voided));
      final back = await savings.unvoid(c.row.id);
      expect(back.voidedAt, isNull);
      expect(await balance(a.id), rs(650));
      expect((await savings.audit(g.id)).map((x) => x.id),
          unorderedEquals([c0.row.id, r.id]));
      expect((await savings.contributions(g.id)).map((x) => x.id), [c.row.id]);
    });

    test('a note edit is an annotation: no new row, current rows only',
        () async {
      final g = await savings.createGoal(name: 'Trip', target: rs(5000));
      final c0 = await savings.contribute(g.id, amount: rs(5), date: d1);
      final u = await savings.updateNote(c0.row.id, 'salary bonus');
      expect(u.note, 'salary bonus');
      expect(await one('SELECT COUNT(*) FROM savings_contributions'), 1);
      await savings.correct(c0.row.id, amount: rs(6));
      await expectLater(
          savings.updateNote(c0.row.id, 'x'), violates(LedgerRule.notCurrent));
    });

    test('delete: a goal with contributions is refused, an empty one can go',
        () async {
      final g = await savings.createGoal(name: 'Trip', target: rs(5000));
      final empty = await savings.createGoal(name: 'Empty', target: rs(5));
      final c = await savings.contribute(g.id, amount: rs(5), date: d1);
      await expectLater(
          savings.deleteGoal(g.id), throwsA(isA<DeleteRestrictedException>()));
      await savings.voidRecord(c.row.id);
      await expectLater(
          savings.deleteGoal(g.id), throwsA(isA<DeleteRestrictedException>()),
          reason: 'a voided row still names the goal');
      final counts = await savings.deleteGoal(empty.id);
      expect(await savings.findGoal(empty.id), isNull);
      await savings.restoreGoal(empty.id, expectedHlc: counts.deleteHlc!);
      expect(await savings.findGoal(empty.id), isNotNull);
    });

    test('ledger_never_mutated: no operation changes a stored money column',
        () async {
      final a = await cash(5000);
      final g = await savings.createGoal(name: 'Trip', target: rs(50000));
      final c1 = await savings.contribute(g.id,
          amount: rs(100), date: d1, accountId: a.id);
      final c2 = await savings.contribute(g.id, amount: rs(40), date: d1);
      final c3 = await savings.withdraw(g.id,
          amount: rs(7), date: d2, accountId: a.id);
      final snapshot = await moneyColumns('savings_contributions');
      final c = await savings.correct(c1.row.id, amount: rs(120));
      await savings.reverse(c2.row.id, on: d2);
      await savings.voidRecord(c3.row.id, reason: 'x');
      await savings.unvoid(c3.row.id);
      await savings.updateNote(c.row.id, 'n');
      final after = await moneyColumns('savings_contributions');
      for (final row in snapshot) {
        expect(after.firstWhere((x) => x['id'] == row['id']), row);
      }
      expect(after, hasLength(snapshot.length + 2));
    });

    test('a correction that fails on its second write leaves zero rows',
        () async {
      final g = await savings.createGoal(name: 'Trip', target: rs(5000));
      final c = await savings.contribute(g.id, amount: rs(5), date: d1);
      final before = canonicalJson(await db.dumpAll());
      await boom('savings_contributions', 'superseded_by_id');
      await expectLater(
          savings.correct(c.row.id, amount: rs(6)), throwsA(anything));
      expect(canonicalJson(await db.dumpAll()), before);
    });

    test('a concurrent correction keeps both rows; the pointed-at one counts',
        () async {
      final a = await cash(1000);
      final g = await savings.createGoal(name: 'Trip', target: rs(5000));
      final c0 = await savings.contribute(g.id,
          amount: rs(100), date: d1, accountId: a.id);
      Future<String> replacement(int amount) =>
          f.insert('savings_contributions', {
            'goal_id': g.id,
            'account_id': a.id,
            'kind': 'contribution',
            'amount_minor': amount,
            'currency': 'PKR',
            'date': '2026-03-01',
            'supersedes_id': c0.row.id,
          });
      final loser = await replacement(150);
      final winner = await replacement(200);
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE savings_contributions SET superseded_by_id = ? WHERE id = ?',
          [winner, c0.row.id]));
      expect(await balance(a.id), rs(800));
      expect((await savings.progress(g.id, d1)).saved, rs(200));
      expect((await savings.contributions(g.id)).map((x) => x.id), [winner]);
      expect((await savings.audit(g.id)).map((x) => x.id).toSet(),
          {c0.row.id, loser});
      await expectLater(savings.correct(loser, amount: rs(1)),
          violates(LedgerRule.superseded));
    });
  });

  // ──────────────────────────────────────────────────────────────── debts

  group('debts', () {
    test('create, update, settle flag; creating a debt moves no account',
        () async {
      final a = await cash(1000);
      final d = await debts.create(
          direction: DebtDirection.lent,
          original: rs(5000),
          date: d1,
          person: 'Sam',
          description: 'rent');
      expect(await balance(a.id), rs(1000));
      final u = await debts.update(d.id,
          person: const Value('Samira'), original: rs(6000));
      expect(u.person, 'Samira');
      expect(u.originalMinor, 6000);
      expect((await debts.settle(d.id)).settledAt, isNotNull);
      expect((await debts.settle(d.id, settled: false)).settledAt, isNull);
      await expectLater(
          debts.create(
              direction: DebtDirection.lent, original: rs(0), date: d1),
          violates(LedgerRule.invalid));
      await expectLater(
          debts.update(d.id, original: const Money(5, Currency.usd)),
          violates(LedgerRule.currencyMismatch));
    });

    test('a repayment needs its debt', () async {
      await expectLater(debts.addRepayment('ghost', amount: rs(5), date: d1),
          violates(LedgerRule.unknownDebt));
      final d = await debts.create(
          direction: DebtDirection.lent, original: rs(100), date: d1);
      final counts = await debts.delete(d.id);
      await expectLater(debts.addRepayment(d.id, amount: rs(5), date: d1),
          violates(LedgerRule.unknownDebt));
      expect(await one('SELECT COUNT(*) FROM debt_repayments'), 0);
      await debts.restore(d.id, expectedHlc: counts.deleteHlc!);
      await debts.addRepayment(d.id, amount: rs(5), date: d1);
      // And the database says the same.
      await expectLater(
          f.insert('debt_repayments', {
            'debt_id': null,
            'kind': 'payment',
            'amount_minor': 5,
            'currency': 'PKR',
            'date': '2026-03-01',
          }),
          throwsA(anything));
    });

    test('lent money comes in, borrowed money goes out, none moves nothing',
        () async {
      final a = await cash(10000);
      final lent = await debts.create(
          direction: DebtDirection.lent, original: rs(3000), date: d1);
      final borrowed = await debts.create(
          direction: DebtDirection.borrowed, original: rs(2000), date: d1);
      await debts.addRepayment(lent.id,
          amount: rs(500), date: d2, accountId: a.id);
      expect(await balance(a.id), rs(10500));
      await debts.addRepayment(borrowed.id,
          amount: rs(800), date: d2, accountId: a.id);
      expect(await balance(a.id), rs(9700));
      await debts.addRepayment(borrowed.id, amount: rs(100), date: d3);
      expect(await balance(a.id), rs(9700));
      expect((await debts.position(lent.id)).remaining, rs(2500));
      expect((await debts.position(borrowed.id)).remaining, rs(1100));
      final totals = (await debts.totals())[pkr]!;
      expect(totals.owedToMe, rs(2500));
      expect(totals.iOwe, rs(1100));
    });

    test(
        'overpayment is a typed refusal unless explicitly allowed, and '
        'remaining is never negative', () async {
      final d = await debts.create(
          direction: DebtDirection.lent, original: rs(1000), date: d1);
      await debts.addRepayment(d.id, amount: rs(900), date: d1);
      await expectLater(
        debts.addRepayment(d.id, amount: rs(250), date: d2),
        throwsA(isA<OverpaymentException>()
            .having((e) => e.remaining, 'remaining', rs(100))
            .having((e) => e.overpaidBy, 'overpaidBy', rs(150))
            .having((e) => e.debtId, 'debt', d.id)),
      );
      expect(await one('SELECT COUNT(*) FROM debt_repayments'), 1);
      final w = await debts.addRepayment(d.id,
          amount: rs(250), date: d2, allowOverpayment: true, note: 'tip');
      expect(w.row.note, allOf(contains('overpayment'), contains('tip')));
      final pos = await debts.position(d.id);
      expect(pos.remaining, rs(0));
      expect(pos.hasOverpayment, isTrue);
      expect(pos.overpayment, rs(150));
      expect(pos.isSettled, isTrue);
    });

    test('void recomputes remaining from the survivors; reversal restores it',
        () async {
      final a = await cash(0);
      final d = await debts.create(
          direction: DebtDirection.lent, original: rs(1000), date: d1);
      final p1 = await debts.addRepayment(d.id,
          amount: rs(300), date: d1, accountId: a.id);
      final p2 = await debts.addRepayment(d.id,
          amount: rs(200), date: d2, accountId: a.id);
      expect((await debts.position(d.id)).remaining, rs(500));
      await debts.voidRecord(p1.row.id, reason: 'typo');
      expect((await debts.position(d.id)).remaining, rs(800));
      expect(await balance(a.id), rs(200));

      // The payment bounced: both rows stay, they net to zero.
      final r = await debts.reverse(p2.row.id, on: d3);
      expect(r.kind, 'reversal');
      expect(r.reversesId, p2.row.id);
      expect((await debts.position(d.id)).remaining, rs(1000));
      expect(await balance(a.id), rs(0));
      expect((await debts.findRepayment(p2.row.id))!.supersededById, isNull);
      expect((await debts.repayments(d.id)).map((x) => x.id).toSet(),
          {p2.row.id, r.id});
    });

    test(
        'the ledger rules: one live reversal, none of a reversal, none for a '
        'voided or corrected one', () async {
      final d = await debts.create(
          direction: DebtDirection.borrowed, original: rs(1000), date: d1);
      final p = await debts.addRepayment(d.id, amount: rs(300), date: d1);
      final r = await debts.reverse(p.row.id, on: d2);
      await expectLater(debts.reverse(p.row.id, on: d3),
          violates(LedgerRule.alreadyReversed));
      await expectLater(
          debts.reverse(r.id, on: d3), violates(LedgerRule.reversalOfReversal));
      await expectLater(
          debts.voidRecord(p.row.id), violates(LedgerRule.hasLiveReversal));
      await expectLater(debts.correct(p.row.id, amount: rs(1)),
          violates(LedgerRule.hasLiveReversal));
      await debts.voidRecord(r.id);
      final again = await debts.reverse(p.row.id, on: d3);
      expect(again.reversesId, p.row.id);
      await expectLater(
          debts.unvoid(r.id), violates(LedgerRule.alreadyReversed));

      final v = await debts.addRepayment(d.id, amount: rs(10), date: d1);
      await debts.voidRecord(v.row.id);
      await expectLater(
          debts.correct(v.row.id, amount: rs(5)), violates(LedgerRule.voided));
      await expectLater(
          debts.reverse(v.row.id, on: d2), violates(LedgerRule.voided));
      final c0 = await debts.addRepayment(d.id, amount: rs(10), date: d1);
      final c = await debts.correct(c0.row.id, amount: rs(20));
      await expectLater(
          debts.reverse(c0.row.id, on: d2), violates(LedgerRule.superseded));
      await expectLater(debts.correct(c0.row.id, amount: rs(2)),
          violates(LedgerRule.superseded));
      expect(c.row.supersedesId, c0.row.id);
      expect((await debts.position(d.id)).paid, rs(20));
    });

    test('a correction may not overpay without the allowance; unvoid neither',
        () async {
      final d = await debts.create(
          direction: DebtDirection.lent, original: rs(1000), date: d1);
      final p1 = await debts.addRepayment(d.id, amount: rs(600), date: d1);
      final p2 = await debts.addRepayment(d.id, amount: rs(300), date: d1);
      await expectLater(
          debts.correct(p2.row.id, amount: rs(500)),
          throwsA(isA<OverpaymentException>()
              .having((e) => e.overpaidBy, 'by', rs(100))));
      final ok = await debts.correct(p2.row.id, amount: rs(400));
      expect(ok.row.amountMinor, 400);
      await debts.voidRecord(p1.row.id);
      await debts.addRepayment(d.id,
          amount: rs(900), date: d2, allowOverpayment: true);
      await expectLater(
          debts.unvoid(p1.row.id), throwsA(isA<OverpaymentException>()));
      final back = await debts.unvoid(p1.row.id, allowOverpayment: true);
      expect(back.voidedAt, isNull);
      expect((await debts.position(d.id)).overpayment, rs(900));
    });

    test(
        'the original cannot drop below what was paid; a debt with '
        'repayments cannot be deleted', () async {
      final d = await debts.create(
          direction: DebtDirection.lent, original: rs(1000), date: d1);
      final p = await debts.addRepayment(d.id, amount: rs(600), date: d1);
      await expectLater(debts.update(d.id, original: rs(500)),
          throwsA(isA<OverpaymentException>()));
      expect((await debts.update(d.id, original: rs(600))).originalMinor, 600);
      await expectLater(
          debts.delete(d.id), throwsA(isA<DeleteRestrictedException>()));
      await debts.voidRecord(p.row.id);
      await expectLater(
          debts.delete(d.id), throwsA(isA<DeleteRestrictedException>()),
          reason: 'a voided repayment still names the debt');
    });

    test('ledger_never_mutated: no operation changes a stored money column',
        () async {
      final a = await cash(5000);
      final d = await debts.create(
          direction: DebtDirection.lent, original: rs(5000), date: d1);
      final r1 = await debts.addRepayment(d.id,
          amount: rs(100), date: d1, accountId: a.id);
      final r2 = await debts.addRepayment(d.id, amount: rs(40), date: d1);
      final r3 = await debts.addRepayment(d.id,
          amount: rs(7), date: d2, accountId: a.id);
      final snapshot = await moneyColumns('debt_repayments');
      final c = await debts.correct(r1.row.id, amount: rs(120));
      await debts.reverse(r2.row.id, on: d2);
      await debts.voidRecord(r3.row.id, reason: 'x');
      await debts.unvoid(r3.row.id);
      await debts.updateNote(c.row.id, 'n');
      final after = await moneyColumns('debt_repayments');
      for (final row in snapshot) {
        expect(after.firstWhere((x) => x['id'] == row['id']), row);
      }
      expect(after, hasLength(snapshot.length + 2));
    });

    test('a correction that fails on its second write leaves zero rows',
        () async {
      final d = await debts.create(
          direction: DebtDirection.lent, original: rs(1000), date: d1);
      final p = await debts.addRepayment(d.id, amount: rs(5), date: d1);
      final before = canonicalJson(await db.dumpAll());
      await boom('debt_repayments', 'superseded_by_id');
      await expectLater(
          debts.correct(p.row.id, amount: rs(6)), throwsA(anything));
      expect(canonicalJson(await db.dumpAll()), before);
    });

    test('totals never mix currencies; remaining equals an independent fold',
        () async {
      final usd = await debts.create(
          direction: DebtDirection.lent,
          original: const Money(500, Currency.usd),
          date: d1);
      final pk = await debts.create(
          direction: DebtDirection.lent, original: rs(900), date: d1);
      await debts.addRepayment(pk.id, amount: rs(100), date: d1);
      final totals = await debts.totals();
      expect(totals[pkr]!.owedToMe, rs(800));
      expect(totals[Currency.usd]!.owedToMe, const Money(500, Currency.usd));
      final r = await one(
          'SELECT d.original_minor - COALESCE((SELECT SUM(CASE kind WHEN '
          "'payment' THEN amount_minor ELSE -amount_minor END) FROM "
          'debt_repayments WHERE debt_id = d.id AND superseded_by_id IS NULL '
          "AND voided_at IS NULL), 0) FROM debts d WHERE d.id = '${pk.id}'");
      expect(r, (await debts.position(pk.id)).remaining.minorUnits);
      expect(usd.id, isNot(pk.id));
    });
  });
}
