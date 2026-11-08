import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
const pkr = Currency.pkr;
Money rs(int rupees) => Money.of(rupees, 0, pkr);

const bank = 'acc-bank';
const wallet = 'acc-wallet';

SavingsContribution contrib(
  String id,
  int rupees, {
  String goal = 'g1',
  String? account = bank,
  ContributionKind kind = ContributionKind.contribution,
  String date = '2026-03-05',
}) => SavingsContribution(
  id: id,
  goalId: goal,
  amount: rs(rupees),
  kind: kind,
  date: d(date),
  accountId: account,
);

DebtRepayment repay(
  String id,
  int rupees, {
  String debt = 'd1',
  String? account = bank,
  String date = '2026-03-05',
}) => DebtRepayment(
  id: id,
  debtId: debt,
  amount: rs(rupees),
  date: d(date),
  accountId: account,
);

Debt debt(
  String id,
  int rupees, {
  DebtDirection direction = DebtDirection.lent,
  bool settled = false,
  Currency currency = pkr,
}) => Debt(
  id: id,
  direction: direction,
  originalAmount: Money.of(rupees, 0, currency),
  date: d('2026-01-01'),
  person: 'Sam',
  markedSettled: settled,
);

Ledger ledger({
  List<SavingsContribution> contributions = const [],
  List<DebtRepayment> repayments = const [],
  List<Debt> debts = const [],
}) => Ledger(
  accounts: [
    AccountOpening(accountId: bank, openingBalance: rs(10000)),
    AccountOpening(accountId: wallet, openingBalance: rs(500)),
  ],
  contributions: contributions,
  repayments: repayments,
  debts: debts,
);

void main() {
  group('contribution record', () {
    test('contributing lowers the account and raises the goal', () {
      final c = contrib('c1', 1000);
      expect(c.goalEffect, rs(1000));
      expect(c.accountEffect, rs(-1000));
    });

    test('withdrawing raises the account and lowers the goal', () {
      final c = contrib('c1', 400, kind: ContributionKind.withdrawal);
      expect(c.goalEffect, rs(-400));
      expect(c.accountEffect, rs(400));
    });

    test('rejects a negative magnitude', () {
      expect(() => contrib('c', -1), throwsArgumentError);
    });

    test('correct supersedes, keeping the original untouched', () {
      final original = contrib('c1', 1000);
      final (superseded, replacement) = original.correct(
        newId: 'c2',
        amount: rs(1200),
      );
      expect(superseded.supersededById, 'c2');
      expect(superseded.amount, rs(1000));
      expect(replacement.supersedesId, 'c1');
      expect(replacement.amount, rs(1200));
      expect(replacement.goalId, 'g1');
      expect(replacement.accountId, bank);
    });

    test('correct can detach or change the account', () {
      final original = contrib('c1', 100);
      expect(
        original.correct(newId: 'x', clearAccount: true).$2.accountId,
        isNull,
      );
      expect(
        original.correct(newId: 'x', accountId: wallet).$2.accountId,
        wallet,
      );
    });

    test('a voided or already corrected record cannot be corrected', () {
      final original = contrib('c1', 100);
      expect(
        () => original.voidRecord(at: 1).correct(newId: 'x'),
        throwsStateError,
      );
      final (superseded, _) = original.correct(newId: 'c2', amount: rs(5));
      expect(() => superseded.correct(newId: 'c3'), throwsStateError);
    });

    test('reverse flips the kind and links back; both count', () {
      final original = contrib('c1', 1000);
      final reversal = original.reverse(newId: 'c1r', on: d('2026-03-09'));
      expect(reversal.kind, ContributionKind.withdrawal);
      expect(reversal.reversesId, 'c1');
      expect(reversal.isSuperseded, isFalse);
      expect(original.isSuperseded, isFalse, reason: 'not a correction');
      expect(original.goalEffect + reversal.goalEffect, rs(0));
      expect(original.accountEffect + reversal.accountEffect, rs(0));
    });

    test('a reversal of a withdrawal is a contribution', () {
      final w = contrib('w', 10, kind: ContributionKind.withdrawal);
      expect(
        w.reverse(newId: 'r', on: d('2026-03-09')).kind,
        ContributionKind.contribution,
      );
    });

    test('reversing a voided record is refused', () {
      expect(
        () => contrib(
          'c',
          1,
        ).voidRecord(at: 1).reverse(newId: 'r', on: d('2026-03-09')),
        throwsStateError,
      );
    });

    test('void excludes; unvoid restores; void is idempotent', () {
      final c = contrib('c1', 1);
      final v = c.voidRecord(at: 5, reason: 'dup');
      expect(v.countsTowardBalance, isFalse);
      expect(v.voidReason, 'dup');
      expect(identical(v.voidRecord(at: 9), v), isTrue);
      expect(v.unvoid().countsTowardBalance, isTrue);
      expect(v.unvoid(), c);
    });

    test('annotating changes only the note', () {
      final c = contrib('c1', 1).annotate('rent fund');
      expect(c.note, 'rent fund');
      expect(c.amount, rs(1));
      expect(c.supersedesId, isNull);
    });

    test('db values round trip', () {
      for (final k in ContributionKind.values) {
        expect(ContributionKind.fromDb(k.dbValue), k);
      }
      expect(() => ContributionKind.fromDb('x'), throwsArgumentError);
    });
  });

  group('repayment record', () {
    test('lent: a payment brings money in', () {
      final r = repay('r1', 300);
      expect(r.paidEffect, rs(300));
      expect(r.accountEffect(DebtDirection.lent), rs(300));
      expect(r.accountEffect(DebtDirection.borrowed), rs(-300));
    });

    test('reverse flips the kind; both count; nets to zero', () {
      final r = repay('r1', 300);
      final back = r.reverse(newId: 'r1r', on: d('2026-03-10'));
      expect(back.kind, RepaymentKind.reversal);
      expect(back.paidEffect, rs(-300));
      for (final dir in DebtDirection.values) {
        expect(r.accountEffect(dir) + back.accountEffect(dir), rs(0));
      }
      expect(r.isSuperseded, isFalse);
    });

    test('correct, void, annotate follow the same rules', () {
      final r = repay('r1', 300);
      final (old, fresh) = r.correct(newId: 'r2', amount: rs(350));
      expect(old.isSuperseded, isTrue);
      expect(fresh.kind, RepaymentKind.payment);
      expect(() => old.correct(newId: 'r3'), throwsStateError);
      expect(r.voidRecord(at: 1).unvoid(), r);
      expect(() => r.voidRecord(at: 1).correct(newId: 'x'), throwsStateError);
      expect(r.annotate('cash').note, 'cash');
      expect(() => repay('r', -1), throwsArgumentError);
    });

    test('db values round trip', () {
      for (final k in RepaymentKind.values) {
        expect(RepaymentKind.fromDb(k.dbValue), k);
      }
      for (final k in DebtDirection.values) {
        expect(DebtDirection.fromDb(k.dbValue), k);
      }
      expect(() => RepaymentKind.fromDb('x'), throwsArgumentError);
      expect(() => DebtDirection.fromDb('x'), throwsArgumentError);
    });
  });

  group('ledger with contributions', () {
    test('a contribution is one record that moves the account', () {
      final l = ledger(contributions: [contrib('c1', 1000)]);
      expect(l.balanceOf(bank), rs(9000));
      expect(l.balanceOf(wallet), rs(500));
    });

    test('a withdrawal returns money to the account', () {
      final l = ledger(
        contributions: [
          contrib('c1', 1000),
          contrib('c2', 250, kind: ContributionKind.withdrawal),
        ],
      );
      expect(l.balanceOf(bank), rs(9250));
    });

    test('a contribution without an account moves no balance', () {
      final l = ledger(contributions: [contrib('c1', 1000, account: null)]);
      expect(l.balanceOf(bank), rs(10000));
      expect(l.contributionsFor('g1'), hasLength(1));
    });

    test('voided, superseded and reversed behave as for entries', () {
      final c = contrib('c1', 1000);
      var l = ledger(contributions: [c]);
      expect(
        l.apply(contributions: [c.voidRecord(at: 1)]).balanceOf(bank),
        rs(10000),
      );

      final (old, fresh) = c.correct(newId: 'c2', amount: rs(1500));
      l = l.apply(contributions: [old, fresh]);
      expect(l.balanceOf(bank), rs(8500));

      final reversal = fresh.reverse(newId: 'c2r', on: d('2026-03-20'));
      l = l.apply(contributions: [reversal]);
      expect(l.balanceOf(bank), rs(10000));
      expect(l.allContributions, hasLength(3));
      expect(l.liveContributions, hasLength(2));
    });

    test('balance as of a date and statements include them', () {
      final l = ledger(
        contributions: [
          contrib('c1', 1000, date: '2026-03-05'),
          contrib('c2', 200, date: '2026-03-15'),
        ],
      );
      expect(l.balanceAsOf(bank, d('2026-03-10')), rs(9000));
      expect(l.balanceAsOf(bank, d('2026-03-15')), rs(8800));
      final s = l.statement(bank, from: d('2026-03-01'), to: d('2026-03-31'));
      expect(s.opening, rs(10000));
      expect(s.lines.map((x) => x.change), [rs(-1000), rs(-200)]);
      expect(s.closing, rs(8800));
    });

    test('history and current version follow the chain', () {
      final c = contrib('c1', 1000);
      final (o1, r1) = c.correct(newId: 'c2', amount: rs(1100));
      final (o2, r2) = r1.correct(newId: 'c3', amount: rs(1200));
      final l = ledger(contributions: [o1, o2, r2]);
      expect(l.historyOfContribution('c2').map((x) => x.id), [
        'c1',
        'c2',
        'c3',
      ]);
      expect(l.currentContributionOf('c1')!.id, 'c3');
      expect(l.currentContributionOf('c3')!.amount, rs(1200));
      expect(l.historyOfContribution('nope'), isEmpty);
      expect(
        ledger(contributions: [c.voidRecord(at: 1)])
            .currentContributionOf('c1'),
        isNull,
      );
    });

    test('mixing a USD contribution into a PKR account is refused', () {
      final bad = SavingsContribution(
        id: 'x',
        goalId: 'g',
        amount: Money.of(1, 0, Currency.usd),
        kind: ContributionKind.contribution,
        date: d('2026-03-05'),
        accountId: bank,
      );
      expect(
        () => ledger(contributions: [bad]).balanceOf(bank),
        throwsArgumentError,
      );
    });
  });

  group('ledger with repayments', () {
    test('lent: a repayment brings money into the account', () {
      final l = ledger(
        debts: [debt('d1', 2000)],
        repayments: [repay('r1', 500)],
      );
      expect(l.balanceOf(bank), rs(10500));
    });

    test('borrowed: a repayment sends money out', () {
      final l = ledger(
        debts: [debt('d1', 2000, direction: DebtDirection.borrowed)],
        repayments: [repay('r1', 500)],
      );
      expect(l.balanceOf(bank), rs(9500));
    });

    test('a repayment with no account moves nothing and needs no debt', () {
      final l = ledger(repayments: [repay('r1', 500, account: null)]);
      expect(l.balanceOf(bank), rs(10000));
    });

    test('an account-linked repayment with an unknown debt is refused', () {
      expect(() => ledger(repayments: [repay('r1', 500)]), throwsArgumentError);
    });

    test('a reversed repayment nets to zero on the account', () {
      final r = repay('r1', 500);
      final l = ledger(
        debts: [debt('d1', 2000)],
        repayments: [
          r,
          r.reverse(newId: 'r1r', on: d('2026-03-12')),
        ],
      );
      expect(l.balanceOf(bank), rs(10000));
    });

    test('history of a repayment, and live-only lookup', () {
      final r = repay('r1', 500);
      final (o, n) = r.correct(newId: 'r2', amount: rs(450));
      final l = ledger(debts: [debt('d1', 2000)], repayments: [o, n]);
      expect(l.historyOfRepayment('r1').map((x) => x.id), ['r1', 'r2']);
      expect(l.repaymentsFor('d1').map((x) => x.id), ['r2']);
      expect(l.liveRepayments, hasLength(1));
      expect(l.currentRepaymentOf('r1')!.amount, rs(450));
    });

    test('apply can add a debt together with its repayment', () {
      final l = ledger().apply(
        debts: [debt('d1', 2000)],
        repayments: [repay('r1', 100)],
      );
      expect(l.balanceOf(bank), rs(10100));
    });

    test('transfer history and current version', () {
      final t = Transfer(
        id: 't1',
        amount: rs(100),
        fromAccountId: bank,
        toAccountId: wallet,
        date: d('2026-03-05'),
      );
      final (o, n) = t.correct(newId: 't2', amount: rs(150));
      final l = Ledger(
        accounts: [
          AccountOpening(accountId: bank, openingBalance: rs(1000)),
          AccountOpening(accountId: wallet, openingBalance: rs(0)),
        ],
        transfers: [o, n],
      );
      expect(l.historyOfTransfer('t2').map((x) => x.id), ['t1', 't2']);
      expect(l.currentTransferOf('t1')!.id, 't2');
      expect(l.balanceOf(wallet), rs(150));
    });
  });

  group('SavingsProgress', () {
    final goal = SavingsGoal(
      id: 'g1',
      name: 'Laptop',
      target: rs(1000),
      targetDate: d('2026-06-15'),
    );
    final today = d('2026-03-15');

    SavingsProgress progress(
      List<SavingsContribution> cs, {
      SavingsGoal? g,
      LocalDate? now,
    }) => SavingsProgress.of(g ?? goal, cs, now ?? today);

    test('saved is the sum of live contributions for this goal only', () {
      final p = progress([
        contrib('a', 300),
        contrib('b', 100, kind: ContributionKind.withdrawal),
        contrib('other', 999, goal: 'g2'),
        contrib('gone', 500).voidRecord(at: 1),
      ]);
      expect(p.saved, rs(200));
      expect(p.remaining, rs(800));
      expect(p.percent, 20);
      expect(p.isAchieved, isFalse);
    });

    test('a superseded contribution is replaced by its correction', () {
      final a = contrib('a', 300);
      final (o, n) = a.correct(newId: 'a2', amount: rs(400));
      expect(progress([o, n]).saved, rs(400));
    });

    test('a reversal cancels its original', () {
      final a = contrib('a', 300);
      final p = progress([a, a.reverse(newId: 'ar', on: d('2026-03-06'))]);
      expect(p.saved, rs(0));
      expect(p.percent, 0);
    });

    test('percent rounds down so 99.9 percent is not 100', () {
      const g = SavingsGoal(id: 'g1', name: 'x', target: Money(100000, pkr));
      expect(progress([contrib('a', 999)], g: g).percent, 99);
      expect(progress([contrib('a', 1000)], g: g).percent, 100);
    });

    test('achieved at the target and beyond; percent is uncapped, bar is', () {
      final p = progress([contrib('a', 1200)]);
      expect(p.isAchieved, isTrue);
      expect(p.percent, 120);
      expect(p.barPercent, 100);
      expect(p.remaining, rs(0));
      expect(p.requiredMonthly, isNull);
      expect(p.isOverdue, isFalse);
    });

    test('over-withdrawn is flagged and reads 0 percent', () {
      final p = progress([
        contrib('a', 100),
        contrib('w', 300, kind: ContributionKind.withdrawal),
      ]);
      expect(p.isOverWithdrawn, isTrue);
      expect(p.saved, rs(-200));
      expect(p.percent, 0);
      expect(p.remaining, rs(1200));
    });

    test('required monthly rounds up so it always reaches the target', () {
      // 2026-03-15 to 2026-06-15 = 3 whole months. 800 / 3 = 266.67 -> up.
      final p = progress([contrib('a', 200)]);
      expect(p.monthsRemaining, 3);
      expect(p.requiredMonthly, const Money(26667, pkr));
      expect(p.requiredMonthly! * 3 >= p.remaining, isTrue);
      expect(p.daysRemaining, 92);
    });

    test('a leftover part of a month counts as another month', () {
      final p = progress(
        [],
        g: SavingsGoal(
          id: 'g1',
          name: 'x',
          target: rs(100),
          targetDate: d('2026-06-16'),
        ),
      );
      expect(p.monthsRemaining, 4);
      expect(p.requiredMonthly, rs(25));
    });

    test('month counting clamps at month ends', () {
      final p = progress(
        [],
        now: d('2026-01-31'),
        g: SavingsGoal(
          id: 'g1',
          name: 'x',
          target: rs(100),
          targetDate: d('2026-02-28'),
        ),
      );
      expect(p.monthsRemaining, 1);
      expect(p.requiredMonthly, rs(100));
    });

    test('no target date: no schedule figures', () {
      final p = progress(
        [],
        g: SavingsGoal(id: 'g1', name: 'x', target: rs(100)),
      );
      expect(p.daysRemaining, isNull);
      expect(p.requiredMonthly, isNull);
      expect(p.isOverdue, isFalse);
    });

    test('due today or past: the whole remainder is due now', () {
      final todayGoal = SavingsGoal(
        id: 'g1',
        name: 'x',
        target: rs(100),
        targetDate: today,
      );
      final onDay = progress([contrib('a', 40)], g: todayGoal);
      expect(onDay.monthsRemaining, 0);
      expect(onDay.requiredMonthly, rs(60));
      expect(onDay.daysRemaining, 0);
      expect(onDay.isOverdue, isFalse);

      final past = progress(
        [contrib('a', 40)],
        g: SavingsGoal(
          id: 'g1',
          name: 'x',
          target: rs(100),
          targetDate: d('2026-03-01'),
        ),
      );
      expect(past.isOverdue, isTrue);
      expect(past.daysRemaining, -14);
      expect(past.requiredMonthly, rs(60));
    });

    test('an achieved goal is never overdue', () {
      final p = progress(
        [contrib('a', 100)],
        g: SavingsGoal(
          id: 'g1',
          name: 'x',
          target: rs(100),
          targetDate: d('2026-03-01'),
        ),
      );
      expect(p.isOverdue, isFalse);
    });

    test('a zero target is never reported achieved or divided by', () {
      final p = progress([
        contrib('a', 5),
      ], g: SavingsGoal(id: 'g1', name: 'x', target: rs(0)));
      expect(p.isAchieved, isFalse);
      expect(p.percent, 0);
    });
  });

  group('DebtPosition', () {
    final lent = debt('d1', 1000);

    DebtPosition position(List<DebtRepayment> rs_, {Debt? d_}) =>
        DebtPosition.of(d_ ?? lent, rs_);

    test('remaining is original minus live repayments', () {
      final p = position([repay('a', 300), repay('b', 200)]);
      expect(p.paid, rs(500));
      expect(p.remaining, rs(500));
      expect(p.percentPaid, 50);
      expect(p.isSettled, isFalse);
      expect(p.repaymentCount, 2);
    });

    test('voiding a repayment recomputes remaining from the survivors', () {
      final a = repay('a', 300);
      final b = repay('b', 200);
      expect(position([a, b.voidRecord(at: 1)]).remaining, rs(700));
      expect(position([a, b.voidRecord(at: 1).unvoid()]).remaining, rs(500));
    });

    test('a correction replaces the original amount', () {
      final a = repay('a', 300);
      final (o, n) = a.correct(newId: 'a2', amount: rs(400));
      expect(position([o, n]).remaining, rs(600));
    });

    test('a bounced repayment adds the debt back', () {
      final a = repay('a', 300);
      final p = position([a, a.reverse(newId: 'ar', on: d('2026-03-08'))]);
      expect(p.remaining, rs(1000));
      expect(p.repaymentCount, 2);
    });

    test('remaining never goes negative; the excess is an overpayment', () {
      final p = position([repay('a', 700), repay('b', 500)]);
      expect(p.remaining, rs(0));
      expect(p.overpayment, rs(200));
      expect(p.hasOverpayment, isTrue);
      expect(p.isSettled, isTrue);
      expect(p.percentPaid, 100);
    });

    test('99.9 percent paid is not shown as 100', () {
      final big = debt('d2', 1000);
      final p = DebtPosition.of(big, [
        DebtRepayment(
          id: 'a',
          debtId: 'd2',
          amount: const Money(99999, pkr),
          date: d('2026-03-01'),
        ),
      ]);
      expect(p.percentPaid, 99);
      expect(p.isSettled, isFalse);
    });

    test('marked settled counts as settled with money outstanding', () {
      final p = position([
        repay('a', 100),
      ], d_: debt('d1', 1000, settled: true));
      expect(p.isSettled, isTrue);
      expect(p.remaining, rs(900));
    });

    test('ignores other debts\' repayments', () {
      final p = position([repay('a', 100), repay('x', 900, debt: 'd9')]);
      expect(p.paid, rs(100));
    });

    test('timeline is ordered with remaining after each step', () {
      final p = position([
        repay('late', 100, date: '2026-03-20'),
        repay('early', 300, date: '2026-03-01'),
        repay('tie-b', 50, date: '2026-03-10'),
        repay('tie-a', 50, date: '2026-03-10'),
      ]);
      expect(p.timeline.map((s) => s.repayment.id), [
        'early',
        'tie-a',
        'tie-b',
        'late',
      ]);
      expect(p.timeline.map((s) => s.remainingAfter), [
        rs(700),
        rs(650),
        rs(600),
        rs(500),
      ]);
      expect(p.lastRepaymentDate, d('2026-03-20'));
      expect(position([]).lastRepaymentDate, isNull);
    });

    test('check says whether a repayment fits', () {
      final p = position([repay('a', 700)]);
      expect(p.check(rs(300)).fits, isTrue);
      expect(p.check(rs(300)).overpaidBy, rs(0));
      final over = p.check(rs(450));
      expect(over.fits, isFalse);
      expect(over.overpaidBy, rs(150));
    });

    test('no repayments: nothing paid, nothing settled', () {
      final p = position([]);
      expect(p.remaining, rs(1000));
      expect(p.percentPaid, 0);
      expect(p.isSettled, isFalse);
    });
  });

  group('DebtTotals', () {
    test('owed to me, owed by me and the net, per currency', () {
      final positions = [
        DebtPosition.of(debt('a', 1000), [repay('r', 400, debt: 'a')]),
        DebtPosition.of(debt('b', 300, direction: DebtDirection.borrowed), []),
        DebtPosition.of(debt('c', 500), [repay('r2', 500, debt: 'c')]),
        DebtPosition.of(debt('d', 700, settled: true), []),
        DebtPosition.of(debt('u', 50, currency: Currency.usd), []),
      ];
      final totals = DebtTotals.byCurrency(positions);
      expect(totals[pkr]!.owedToMe, rs(600));
      expect(totals[pkr]!.iOwe, rs(300));
      expect(totals[pkr]!.net, rs(300));
      expect(totals[Currency.usd]!.owedToMe, Money.of(50, 0, Currency.usd));
      expect(totals.keys.toSet(), {pkr, Currency.usd});
      expect(DebtTotals.byCurrency(const []), isEmpty);
    });
  });
}
