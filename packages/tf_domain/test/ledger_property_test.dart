// ignore_for_file: prefer_const_constructors
/// Seeded property tests for the ledger invariants in
/// `docs/specs/04-SYNC-READINESS.md` section 6.1.
///
/// Every test is deterministic: a fixed list of seeds, each driving its own
/// `Random`. A failure names the seed, so it can be replayed exactly.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const pkr = Currency.pkr;
final accountIds = ['a0', 'a1', 'a2', 'a3'];
final seeds = List<int>.generate(40, (i) => i);

LocalDate day(Random rng) =>
    LocalDate(2026, 1, 1).addDays(rng.nextInt(120)); // Jan to end of April

Money amt(Random rng) => Money(rng.nextInt(500000) + 1, pkr);

class World {
  World(
    this.openings,
    this.entries,
    this.transfers,
    this.contributions,
    this.repayments,
    this.debts,
  );

  final List<AccountOpening> openings;
  final List<LedgerEntry> entries;
  final List<Transfer> transfers;
  final List<SavingsContribution> contributions;
  final List<DebtRepayment> repayments;
  final List<Debt> debts;

  Ledger ledger() => Ledger(
    accounts: openings,
    entries: entries,
    transfers: transfers,
    contributions: contributions,
    repayments: repayments,
    debts: debts,
  );

  /// Same records in a random order.
  Ledger shuffled(Random rng) => Ledger(
    accounts: [...openings]..shuffle(rng),
    entries: [...entries]..shuffle(rng),
    transfers: [...transfers]..shuffle(rng),
    contributions: [...contributions]..shuffle(rng),
    repayments: [...repayments]..shuffle(rng),
    debts: [...debts]..shuffle(rng),
  );

  /// The expected balance, computed without using [Ledger].
  int expected(String account) {
    var total = openings
        .firstWhere((o) => o.accountId == account)
        .openingBalance
        .minorUnits;
    for (final e in entries) {
      if (!e.countsTowardBalance || e.accountId != account) continue;
      total += e.type == EntryType.income
          ? e.amount.minorUnits
          : -e.amount.minorUnits;
    }
    for (final t in transfers) {
      if (!t.countsTowardBalance) continue;
      if (t.fromAccountId == account) total -= t.amount.minorUnits;
      if (t.toAccountId == account) total += t.amount.minorUnits;
      if (t.charges != null &&
          (t.chargesAccountId ?? t.fromAccountId) == account) {
        total -= t.charges!.minorUnits;
      }
    }
    for (final c in contributions) {
      if (!c.countsTowardBalance || c.accountId != account) continue;
      total += c.kind == ContributionKind.contribution
          ? -c.amount.minorUnits
          : c.amount.minorUnits;
    }
    for (final r in repayments) {
      if (!r.countsTowardBalance || r.accountId != account) continue;
      final lent =
          debts.firstWhere((d) => d.id == r.debtId).direction ==
          DebtDirection.lent;
      final paid = r.kind == RepaymentKind.payment
          ? r.amount.minorUnits
          : -r.amount.minorUnits;
      total += lent ? paid : -paid;
    }
    return total;
  }

  /// Net money that crossed the boundary of the tracked accounts.
  int externalFlow() {
    var flow = 0;
    for (final e in entries) {
      if (!e.countsTowardBalance) continue;
      flow += e.type == EntryType.income
          ? e.amount.minorUnits
          : -e.amount.minorUnits;
    }
    for (final t in transfers) {
      if (!t.countsTowardBalance) continue;
      flow -= t.charges?.minorUnits ?? 0;
    }
    for (final c in contributions) {
      if (!c.countsTowardBalance || c.accountId == null) continue;
      flow += c.kind == ContributionKind.contribution
          ? -c.amount.minorUnits
          : c.amount.minorUnits;
    }
    for (final r in repayments) {
      if (!r.countsTowardBalance || r.accountId == null) continue;
      final lent =
          debts.firstWhere((d) => d.id == r.debtId).direction ==
          DebtDirection.lent;
      final paid = r.kind == RepaymentKind.payment
          ? r.amount.minorUnits
          : -r.amount.minorUnits;
      flow += lent ? paid : -paid;
    }
    return flow;
  }
}

/// A random world where records have already been corrected, reversed and
/// voided at random.
World makeWorld(Random rng, {bool lifecycle = true}) {
  var n = 0;
  String id(String p) => '$p${n++}';

  final openings = [
    for (final a in accountIds)
      AccountOpening(
        accountId: a,
        openingBalance: Money(rng.nextInt(2000000) - 500000, pkr),
      ),
  ];
  String acc() => accountIds[rng.nextInt(accountIds.length)];

  final debts = [
    for (var i = 0; i < 3; i++)
      Debt(
        id: 'debt$i',
        direction: DebtDirection.values[rng.nextInt(2)],
        originalAmount: Money(rng.nextInt(1000000) + 100000, pkr),
        date: LocalDate(2025, 12, 1),
      ),
  ];

  var entries = <LedgerEntry>[];
  var transfers = <Transfer>[];
  var contributions = <SavingsContribution>[];
  var repayments = <DebtRepayment>[];

  for (var i = 0; i < 25; i++) {
    entries.add(
      LedgerEntry(
        id: id('e'),
        amount: amt(rng),
        type: EntryType.values[rng.nextInt(2)],
        accountId: acc(),
        date: day(rng),
        categoryId: 'c${rng.nextInt(4)}',
      ),
    );
  }
  for (var i = 0; i < 12; i++) {
    final from = acc();
    var to = acc();
    if (to == from) to = accountIds[(accountIds.indexOf(from) + 1) % 4];
    final fee = rng.nextInt(3) == 0 ? Money(rng.nextInt(5000) + 1, pkr) : null;
    transfers.add(
      Transfer(
        id: id('t'),
        amount: amt(rng),
        fromAccountId: from,
        toAccountId: to,
        date: day(rng),
        charges: fee,
        chargesAccountId: fee != null && rng.nextBool() ? acc() : null,
      ),
    );
  }
  for (var i = 0; i < 12; i++) {
    contributions.add(
      SavingsContribution(
        id: id('c'),
        goalId: 'goal${rng.nextInt(3)}',
        amount: amt(rng),
        kind: ContributionKind.values[rng.nextInt(2)],
        date: day(rng),
        accountId: rng.nextInt(4) == 0 ? null : acc(),
      ),
    );
  }
  for (var i = 0; i < 12; i++) {
    repayments.add(
      DebtRepayment(
        id: id('r'),
        debtId: debts[rng.nextInt(3)].id,
        amount: amt(rng),
        date: day(rng),
        accountId: rng.nextInt(4) == 0 ? null : acc(),
      ),
    );
  }

  if (lifecycle) {
    // Random corrections (sometimes chained), reversals and voids.
    T pick<T>(List<T> list) => list[rng.nextInt(list.length)];
    for (var i = 0; i < 10; i++) {
      final live = entries
          .where((e) => e.countsTowardBalance && !e.isReversal)
          .toList();
      if (live.isEmpty) break;
      final e = pick(live);
      switch (rng.nextInt(3)) {
        case 0:
          final (o, r) = e.correct(newId: id('e'), amount: amt(rng));
          entries = [for (final x in entries) x.id == e.id ? o : x, r];
        case 1:
          entries = [...entries, e.reverse(newId: id('e'), on: day(rng))];
        case 2:
          entries = [
            for (final x in entries) x.id == e.id ? e.voidRecord(at: 1) : x,
          ];
      }
    }
    for (var i = 0; i < 6; i++) {
      final live = transfers
          .where((t) => t.countsTowardBalance && !t.isReversal)
          .toList();
      if (live.isEmpty) break;
      final t = pick(live);
      switch (rng.nextInt(3)) {
        case 0:
          final (o, r) = t.correct(newId: id('t'), amount: amt(rng));
          transfers = [for (final x in transfers) x.id == t.id ? o : x, r];
        case 1:
          transfers = [...transfers, t.reverse(newId: id('t'), on: day(rng))];
        case 2:
          transfers = [
            for (final x in transfers) x.id == t.id ? t.voidRecord(at: 1) : x,
          ];
      }
    }
    for (var i = 0; i < 6; i++) {
      final live = contributions
          .where((c) => c.countsTowardBalance && !c.isReversal)
          .toList();
      if (live.isEmpty) break;
      final c = pick(live);
      switch (rng.nextInt(3)) {
        case 0:
          final (o, r) = c.correct(newId: id('c'), amount: amt(rng));
          contributions = [
            for (final x in contributions) x.id == c.id ? o : x,
            r,
          ];
        case 1:
          contributions = [
            ...contributions,
            c.reverse(newId: id('c'), on: day(rng)),
          ];
        case 2:
          contributions = [
            for (final x in contributions)
              x.id == c.id ? c.voidRecord(at: 1) : x,
          ];
      }
    }
    for (var i = 0; i < 6; i++) {
      final live = repayments
          .where((r) => r.countsTowardBalance && !r.isReversal)
          .toList();
      if (live.isEmpty) break;
      final r = pick(live);
      switch (rng.nextInt(3)) {
        case 0:
          final (o, n2) = r.correct(newId: id('r'), amount: amt(rng));
          repayments = [for (final x in repayments) x.id == r.id ? o : x, n2];
        case 1:
          repayments = [...repayments, r.reverse(newId: id('r'), on: day(rng))];
        case 2:
          repayments = [
            for (final x in repayments) x.id == r.id ? r.voidRecord(at: 1) : x,
          ];
      }
    }
  }
  return World(openings, entries, transfers, contributions, repayments, debts);
}

void main() {
  group('balance equals the fold of the ledger', () {
    for (final seed in seeds) {
      test('seed $seed: matches an independent computation', () {
        final world = makeWorld(Random(seed));
        final ledger = world.ledger();
        for (final a in accountIds) {
          expect(
            ledger.balanceOf(a).minorUnits,
            world.expected(a),
            reason: 'account $a, seed $seed',
          );
        }
      });

      test('seed $seed: regardless of the order records arrive in', () {
        final world = makeWorld(Random(seed));
        final base = world.ledger();
        final rng = Random(seed + 1000);
        for (var round = 0; round < 5; round++) {
          final shuffled = world.shuffled(rng);
          for (final a in accountIds) {
            expect(
              shuffled.balanceOf(a),
              base.balanceOf(a),
              reason: 'account $a, round $round, seed $seed',
            );
          }
          expect(shuffled.netWorth(pkr), base.netWorth(pkr));
        }
      });

      test('seed $seed: net worth moves only by what crossed the boundary', () {
        final world = makeWorld(Random(seed));
        final openingTotal = world.openings.fold<int>(
          0,
          (a, o) => a + o.openingBalance.minorUnits,
        );
        expect(
          world.ledger().netWorth(pkr).minorUnits,
          openingTotal + world.externalFlow(),
          reason: 'transfers between tracked accounts must net to zero',
        );
      });
    }
  });

  group('statements reconcile', () {
    for (final seed in seeds) {
      test('seed $seed', () {
        final rng = Random(seed + 77);
        final ledger = makeWorld(Random(seed)).ledger();
        final from = LocalDate(2026, 1, 1).addDays(rng.nextInt(60));
        final to = from.addDays(rng.nextInt(60));
        for (final a in accountIds) {
          final s = ledger.statement(a, from: from, to: to);
          expect(s.opening, ledger.balanceAsOf(a, from.addDays(-1)));
          expect(s.closing, ledger.balanceAsOf(a, to));
          final sum = s.lines.fold<Money>(
            Money.zero(pkr),
            (t, l) => t + l.change,
          );
          expect(s.opening + sum, s.closing);
          var running = s.opening;
          for (final line in s.lines) {
            running += line.change;
            expect(line.balance, running);
          }
        }
        // Balance as of the end of time is the balance.
        for (final a in accountIds) {
          expect(
            ledger.balanceAsOf(a, LocalDate(2100, 1, 1)),
            ledger.balanceOf(a),
          );
        }
      });
    }
  });

  group('reversal cancels the original', () {
    for (final seed in seeds) {
      test(
        'seed $seed: a transaction and its reversal net to exactly zero',
        () {
          final rng = Random(seed + 9);
          final world = makeWorld(rng, lifecycle: false);
          final base = world.ledger();
          final e = world.entries[rng.nextInt(world.entries.length)];
          final c =
              world.contributions[rng.nextInt(world.contributions.length)];
          final r = world.repayments[rng.nextInt(world.repayments.length)];
          final after = base.apply(
            entries: [e.reverse(newId: 'x1', on: day(rng))],
            contributions: [c.reverse(newId: 'x2', on: day(rng))],
            repayments: [r.reverse(newId: 'x3', on: day(rng))],
          );
          final without = Ledger(
            accounts: world.openings,
            entries: world.entries.where((x) => x.id != e.id),
            transfers: world.transfers,
            contributions: world.contributions.where((x) => x.id != c.id),
            repayments: world.repayments.where((x) => x.id != r.id),
            debts: world.debts,
          );
          for (final a in accountIds) {
            expect(
              after.balanceOf(a),
              without.balanceOf(a),
              reason: 'account $a, seed $seed',
            );
          }
          // Both records remain visible in the audit lists.
          expect(after.allEntries.length, base.allEntries.length + 1);
          expect(after.liveEntries.length, base.liveEntries.length + 1);
        },
      );

      test(
        'seed $seed: a reversed transfer returns the principal, not the fee',
        () {
          final rng = Random(seed + 17);
          final from = accountIds[rng.nextInt(4)];
          final to =
              accountIds[(accountIds.indexOf(from) + 1 + rng.nextInt(3)) % 4];
          final fee = Money(rng.nextInt(9000) + 1, pkr);
          final t = Transfer(
            id: 't',
            amount: amt(rng),
            fromAccountId: from,
            toAccountId: to,
            date: day(rng),
            charges: fee,
          );
          final openings = [
            for (final a in accountIds)
              AccountOpening(accountId: a, openingBalance: Money(1000, pkr)),
          ];
          final both = Ledger(
            accounts: openings,
            transfers: [
              t,
              t.reverse(newId: 'tr', on: day(rng)),
            ],
          );
          // The bank kept the fee even though the transfer bounced.
          expect(both.balanceOf(from), Money(1000, pkr) - fee);
          expect(both.balanceOf(to), Money(1000, pkr));
        },
      );

      test('seed $seed: a transfer with no fee reverses to nothing', () {
        final rng = Random(seed + 13);
        final from = accountIds[rng.nextInt(4)];
        final to =
            accountIds[(accountIds.indexOf(from) + 1 + rng.nextInt(3)) % 4];
        final t = Transfer(
          id: 't',
          amount: amt(rng),
          fromAccountId: from,
          toAccountId: to,
          date: day(rng),
        );
        final openings = [
          for (final a in accountIds)
            AccountOpening(accountId: a, openingBalance: Money(1000, pkr)),
        ];
        final both = Ledger(
          accounts: openings,
          transfers: [
            t,
            t.reverse(newId: 'tr', on: day(rng)),
          ],
        );
        for (final a in accountIds) {
          expect(both.balanceOf(a), Money(1000, pkr));
        }
      });
    }
  });

  group('void is removal; correction is replacement', () {
    for (final seed in seeds) {
      test('seed $seed', () {
        final rng = Random(seed + 21);
        final world = makeWorld(rng, lifecycle: false);
        final base = world.ledger();

        // Void one of each.
        final e = world.entries[rng.nextInt(world.entries.length)];
        final t = world.transfers[rng.nextInt(world.transfers.length)];
        final c = world.contributions[rng.nextInt(world.contributions.length)];
        final r = world.repayments[rng.nextInt(world.repayments.length)];
        final voided = base.apply(
          entries: [e.voidRecord(at: 1)],
          transfers: [t.voidRecord(at: 1)],
          contributions: [c.voidRecord(at: 1)],
          repayments: [r.voidRecord(at: 1)],
        );
        final removed = Ledger(
          accounts: world.openings,
          entries: world.entries.where((x) => x.id != e.id),
          transfers: world.transfers.where((x) => x.id != t.id),
          contributions: world.contributions.where((x) => x.id != c.id),
          repayments: world.repayments.where((x) => x.id != r.id),
          debts: world.debts,
        );
        for (final a in accountIds) {
          expect(voided.balanceOf(a), removed.balanceOf(a));
        }
        expect(
          voided.allEntries.length,
          base.allEntries.length,
          reason: 'voided rows stay for the audit view',
        );

        // Unvoid restores the original exactly.
        final restored = voided.apply(
          entries: [e.voidRecord(at: 1).unvoid()],
          transfers: [t.voidRecord(at: 1).unvoid()],
          contributions: [c.voidRecord(at: 1).unvoid()],
          repayments: [r.voidRecord(at: 1).unvoid()],
        );
        for (final a in accountIds) {
          expect(restored.balanceOf(a), base.balanceOf(a));
        }

        // A correction chain of depth 1..5 equals only the last version.
        final depth = 1 + rng.nextInt(5);
        var current = e;
        final chain = <LedgerEntry>[];
        for (var i = 0; i < depth; i++) {
          final (o, n) = current.correct(newId: 'ver$i', amount: amt(rng));
          chain.add(o);
          current = n;
        }
        chain.add(current);
        final corrected = Ledger(
          accounts: world.openings,
          entries: [...world.entries.where((x) => x.id != e.id), ...chain],
          transfers: world.transfers,
          contributions: world.contributions,
          repayments: world.repayments,
          debts: world.debts,
        );
        final plain = Ledger(
          accounts: world.openings,
          entries: [
            ...world.entries.where((x) => x.id != e.id),
            LedgerEntry(
              id: 'plain',
              amount: current.amount,
              type: current.type,
              accountId: current.accountId,
              date: current.date,
            ),
          ],
          transfers: world.transfers,
          contributions: world.contributions,
          repayments: world.repayments,
          debts: world.debts,
        );
        for (final a in accountIds) {
          expect(corrected.balanceOf(a), plain.balanceOf(a));
        }
        expect(corrected.currentVersionOf(e.id)!.id, current.id);
        expect(corrected.historyOf(current.id), hasLength(depth + 1));
      });
    }
  });

  group('apply', () {
    for (final seed in seeds.take(15)) {
      test('seed $seed: is idempotent and order independent', () {
        final rng = Random(seed + 33);
        final world = makeWorld(rng);
        final base = Ledger(accounts: world.openings, debts: world.debts);

        final once = base.apply(
          entries: world.entries,
          transfers: world.transfers,
          contributions: world.contributions,
          repayments: world.repayments,
        );
        final twice = once.apply(
          entries: world.entries,
          transfers: world.transfers,
          contributions: world.contributions,
          repayments: world.repayments,
        );
        final reordered = base.apply(
          entries: [...world.entries]..shuffle(rng),
          transfers: [...world.transfers]..shuffle(rng),
          contributions: [...world.contributions]..shuffle(rng),
          repayments: [...world.repayments]..shuffle(rng),
        );
        for (final a in accountIds) {
          expect(once.balanceOf(a), world.ledger().balanceOf(a));
          expect(twice.balanceOf(a), once.balanceOf(a));
          expect(reordered.balanceOf(a), once.balanceOf(a));
        }
        expect(twice.allEntries.length, once.allEntries.length);
      });
    }
  });

  group('derived calculators agree with the ledger', () {
    for (final seed in seeds.take(20)) {
      test('seed $seed: saved and remaining are folds over live records', () {
        final world = makeWorld(Random(seed));
        final ledger = world.ledger();
        for (var g = 0; g < 3; g++) {
          final goal = SavingsGoal(
            id: 'goal$g',
            name: 'g',
            target: Money(5000000, pkr),
          );
          final progress = SavingsProgress.of(
            goal,
            ledger.allContributions,
            LocalDate(2026, 5, 1),
          );
          var saved = 0;
          for (final c in world.contributions) {
            if (c.goalId != goal.id || !c.countsTowardBalance) continue;
            saved += c.kind == ContributionKind.contribution
                ? c.amount.minorUnits
                : -c.amount.minorUnits;
          }
          expect(progress.saved.minorUnits, saved);
          expect(
            progress.saved,
            ledger
                .contributionsFor(goal.id)
                .fold<Money>(Money.zero(pkr), (t, c) => t + c.goalEffect),
          );
        }
        for (final debt in world.debts) {
          final position = DebtPosition.of(debt, ledger.allRepayments);
          var paid = 0;
          for (final r in world.repayments) {
            if (r.debtId != debt.id || !r.countsTowardBalance) continue;
            paid += r.kind == RepaymentKind.payment
                ? r.amount.minorUnits
                : -r.amount.minorUnits;
          }
          expect(position.paid.minorUnits, paid);
          final remaining = debt.originalAmount.minorUnits - paid;
          expect(position.remaining.minorUnits, remaining < 0 ? 0 : remaining);
          expect(position.remaining.isNegative, isFalse);
          // Order independence of the derived value too.
          final shuffled = [...ledger.allRepayments]..shuffle(Random(seed));
          expect(DebtPosition.of(debt, shuffled).remaining, position.remaining);
        }
      });
    }
  });
}
