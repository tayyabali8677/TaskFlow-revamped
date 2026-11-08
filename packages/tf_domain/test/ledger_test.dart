import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
const pkr = Currency.pkr;
Money rs(int rupees) => Money.of(rupees, 0, pkr);

const wallet = 'acc-wallet';
const bank = 'acc-bank';
const savings = 'acc-savings';

AccountOpening opening(String id, int rupees) =>
    AccountOpening(accountId: id, openingBalance: rs(rupees));

LedgerEntry expense(
  String id,
  int rupees, {
  String account = wallet,
  String date = '2026-03-10',
  String? category,
  String? note,
}) => LedgerEntry(
  id: id,
  amount: rs(rupees),
  type: EntryType.expense,
  accountId: account,
  date: d(date),
  categoryId: category,
  description: note,
);

LedgerEntry income(
  String id,
  int rupees, {
  String account = bank,
  String date = '2026-03-01',
  String? category,
}) => LedgerEntry(
  id: id,
  amount: rs(rupees),
  type: EntryType.income,
  accountId: account,
  date: d(date),
  categoryId: category,
);

Ledger ledgerWith({
  List<LedgerEntry> entries = const [],
  List<Transfer> transfers = const [],
}) => Ledger(
  accounts: [opening(wallet, 5000), opening(bank, 50000), opening(savings, 0)],
  entries: entries,
  transfers: transfers,
);

void main() {
  group('balance is derived', () {
    test('opening plus live records, never a stored total', () {
      final ledger = ledgerWith(
        entries: [
          expense('e1', 500),
          expense('e2', 300),
          income('i1', 2000, account: wallet),
        ],
      );
      // 5000 - 500 - 300 + 2000
      expect(ledger.balanceOf(wallet), rs(6200));
    });

    test('an account with no records keeps its opening balance', () {
      expect(ledgerWith().balanceOf(bank), rs(50000));
    });

    test('an unknown account throws rather than reading as zero', () {
      // A plausible-looking zero is worse than an error. This is the
      // "never show a false zero" rule from spec 01, S-58.
      expect(() => ledgerWith().balanceOf('nope'), throwsArgumentError);
    });

    test('matches a hand-computed fixture including every record kind', () {
      final original = expense('e1', 1000);
      final (superseded, correction) = original.correct(
        newId: 'e1b',
        amount: rs(1200),
      );
      final voided = expense('e2', 400).voidRecord(at: 1, reason: 'duplicate');
      final real = expense('e3', 250);
      final reversal = real.reverse(newId: 'e3r', on: d('2026-03-12'));

      final ledger = ledgerWith(
        entries: [
          superseded, // excluded, superseded
          correction, // -1200
          voided, //     excluded, voided
          real, //       -250
          reversal, //   +250
          income('i1', 3000, account: wallet), // +3000
        ],
      );

      // 5000 - 1200 - 250 + 250 + 3000 = 6800
      expect(ledger.balanceOf(wallet), rs(6800));
    });
  });

  group('correction', () {
    test('supersedes rather than mutating', () {
      final original = expense('e1', 1000);
      final (superseded, correction) = original.correct(
        newId: 'e1b',
        amount: rs(1200),
      );

      expect(superseded.id, 'e1', reason: 'same record, now marked');
      expect(
        superseded.amount,
        rs(1000),
        reason: 'the original amount is kept',
      );
      expect(superseded.supersededById, 'e1b');
      expect(superseded.countsTowardBalance, isFalse);

      expect(correction.amount, rs(1200));
      expect(correction.supersedesId, 'e1');
      expect(correction.countsTowardBalance, isTrue);
    });

    test('only the current version counts toward the balance', () {
      final original = expense('e1', 1000);
      final (superseded, correction) = original.correct(
        newId: 'e1b',
        amount: rs(1200),
      );
      final ledger = ledgerWith(entries: [superseded, correction]);

      expect(ledger.balanceOf(wallet), rs(3800), reason: '5000 - 1200');
    });

    test('a chain of any depth resolves to the last version', () {
      var entries = <LedgerEntry>[];
      var current = expense('e1', 100);
      entries.add(current);

      for (var i = 2; i <= 6; i++) {
        final (superseded, next) = current.correct(
          newId: 'e$i',
          amount: rs(100 * i),
        );
        entries = [
          ...entries.where((e) => e.id != superseded.id),
          superseded,
          next,
        ];
        current = next;
      }

      final ledger = ledgerWith(entries: entries);
      expect(ledger.currentVersionOf('e1')!.id, 'e6');
      expect(ledger.currentVersionOf('e1')!.amount, rs(600));
      expect(ledger.balanceOf(wallet), rs(4400), reason: '5000 - 600');
    });

    test('history keeps every version, oldest first', () {
      final original = expense('e1', 1000, note: 'Groceries');
      final (superseded, correction) = original.correct(
        newId: 'e1b',
        amount: rs(1200),
      );
      final ledger = ledgerWith(entries: [superseded, correction]);

      final history = ledger.historyOf('e1');
      expect(history.map((e) => e.id), ['e1', 'e1b']);
      expect(
        history.first.amount,
        rs(1000),
        reason: 'the original is retained, not destroyed',
      );
    });

    test('history is the same whichever version you ask about', () {
      final original = expense('e1', 1000);
      final (superseded, correction) = original.correct(
        newId: 'e1b',
        amount: rs(1200),
      );
      final ledger = ledgerWith(entries: [superseded, correction]);

      expect(
        ledger.historyOf('e1').map((e) => e.id),
        ledger.historyOf('e1b').map((e) => e.id),
      );
    });

    test('correcting an already-corrected record is refused', () {
      // Forces the chain to stay linear. Branching corrections would make
      // "which version counts" ambiguous.
      final original = expense('e1', 1000);
      final (superseded, _) = original.correct(newId: 'e1b', amount: rs(1200));

      expect(
        () => superseded.correct(newId: 'e1c', amount: rs(1300)),
        throwsStateError,
      );
    });

    test('correcting a voided record is refused', () {
      final voided = expense('e1', 1000).voidRecord(at: 1);
      expect(
        () => voided.correct(newId: 'e1b', amount: rs(1200)),
        throwsStateError,
      );
    });

    test('an unchanged field carries through', () {
      final original = expense('e1', 1000, category: 'food', note: 'Lunch');
      final (_, correction) = original.correct(newId: 'e1b', amount: rs(1100));

      expect(correction.categoryId, 'food');
      expect(correction.description, 'Lunch');
      expect(correction.accountId, wallet);
      expect(correction.date, d('2026-03-10'));
    });
  });

  group('reversal', () {
    test('both entries stay live and net to zero', () {
      // The event really happened and was then undone. Using a correction
      // here would falsify history.
      final original = expense('e1', 500);
      final reversal = original.reverse(newId: 'e1r', on: d('2026-03-15'));
      final ledger = ledgerWith(entries: [original, reversal]);

      expect(original.countsTowardBalance, isTrue);
      expect(reversal.countsTowardBalance, isTrue);
      expect(
        ledger.balanceOf(wallet),
        rs(5000),
        reason: 'back where it started',
      );
    });

    test('flips the direction', () {
      final spend = expense('e1', 500);
      final refund = spend.reverse(newId: 'e1r', on: d('2026-03-15'));
      expect(refund.type, EntryType.income);

      final earn = income('i1', 500);
      expect(
        earn.reverse(newId: 'i1r', on: d('2026-03-15')).type,
        EntryType.expense,
      );
    });

    test('keeps its own date, not the original one', () {
      // A refund on the 15th happened on the 15th.
      final original = expense('e1', 500, date: '2026-03-01');
      final reversal = original.reverse(newId: 'e1r', on: d('2026-03-15'));
      expect(reversal.date, d('2026-03-15'));
    });

    test('is not a correction', () {
      final original = expense('e1', 500);
      final reversal = original.reverse(newId: 'e1r', on: d('2026-03-15'));

      expect(
        original.isSuperseded,
        isFalse,
        reason: 'the original still counts',
      );
      expect(reversal.isCorrection, isFalse);
      expect(reversal.isReversal, isTrue);
      expect(reversal.reversesId, 'e1');
    });

    test('the ledger can find it', () {
      final original = expense('e1', 500);
      final reversal = original.reverse(newId: 'e1r', on: d('2026-03-15'));
      final ledger = ledgerWith(entries: [original, reversal]);

      expect(ledger.isReversed('e1'), isTrue);
      expect(ledger.reversalOf('e1')!.id, 'e1r');
      expect(ledger.isReversed('e1r'), isFalse);
    });

    test('reversing a voided record is refused', () {
      final voided = expense('e1', 500).voidRecord(at: 1);
      expect(
        () => voided.reverse(newId: 'e1r', on: d('2026-03-15')),
        throwsStateError,
      );
    });
  });

  group('void', () {
    test('excludes from the balance', () {
      final voided = expense('e1', 500).voidRecord(at: 1, reason: 'duplicate');
      final ledger = ledgerWith(entries: [voided]);

      expect(voided.countsTowardBalance, isFalse);
      expect(ledger.balanceOf(wallet), rs(5000));
    });

    test('retains the record for the audit view', () {
      // Reconciling against a real bank statement months later needs to see
      // what was voided and when. This is why void is not a delete.
      final voided = expense(
        'e1',
        500,
      ).voidRecord(at: 1699999999, reason: 'dupe');
      final ledger = ledgerWith(entries: [voided]);

      expect(ledger.allEntries.length, 1);
      expect(ledger.excludedEntries.map((e) => e.id), ['e1']);
      expect(ledger.excludedEntries.first.voidReason, 'dupe');
      expect(ledger.excludedEntries.first.voidedAt, 1699999999);
      expect(ledger.liveEntries, isEmpty);
    });

    test('is reversible until garbage collection', () {
      final voided = expense('e1', 500).voidRecord(at: 1);
      final restored = voided.unvoid();

      expect(restored.isVoided, isFalse);
      expect(restored.countsTowardBalance, isTrue);
      expect(ledgerWith(entries: [restored]).balanceOf(wallet), rs(4500));
    });

    test('voiding twice is idempotent', () {
      final once = expense('e1', 500).voidRecord(at: 1, reason: 'first');
      final twice = once.voidRecord(at: 2, reason: 'second');

      expect(identical(once, twice), isTrue);
      expect(twice.voidedAt, 1, reason: 'the first void stands');
    });

    test('a voided correction does not resurrect the original', () {
      // The original stays superseded, so nothing counts. currentVersionOf
      // reports that honestly rather than silently falling back.
      final original = expense('e1', 1000);
      final (superseded, correction) = original.correct(
        newId: 'e1b',
        amount: rs(1200),
      );
      final voidedCorrection = correction.voidRecord(at: 1);

      final ledger = ledgerWith(entries: [superseded, voidedCorrection]);
      expect(ledger.balanceOf(wallet), rs(5000));
      expect(ledger.currentVersionOf('e1'), isNull);
    });
  });

  group('field tiers', () {
    test('recategorising creates no new record', () {
      // Bulk recategorising a year of groceries must not write 200
      // supersession rows. Category is classification, not a money fact.
      final original = expense('e1', 500, category: 'misc');
      final recategorised = original.reclassify('food');

      expect(recategorised.id, 'e1', reason: 'same record');
      expect(recategorised.categoryId, 'food');
      expect(recategorised.supersedesId, isNull);
      expect(recategorised.supersededById, isNull);
      expect(recategorised.amount, original.amount);
    });

    test('annotating creates no new record', () {
      final annotated = expense('e1', 500).annotate('Lunch with Ali');

      expect(annotated.id, 'e1');
      expect(annotated.description, 'Lunch with Ali');
      expect(annotated.supersededById, isNull);
    });

    test('clearing a category or description works', () {
      final entry = expense('e1', 500, category: 'food', note: 'Lunch');
      expect(entry.reclassify(null).categoryId, isNull);
      expect(entry.annotate(null).description, isNull);
    });

    test('neither affects the balance', () {
      final entry = expense('e1', 500);
      final fiddled = entry.reclassify('food').annotate('note');

      expect(ledgerWith(entries: [fiddled]).balanceOf(wallet), rs(4500));
    });
  });

  group('transfers', () {
    test('move money between two accounts', () {
      final transfer = Transfer(
        id: 't1',
        amount: rs(10000),
        fromAccountId: bank,
        toAccountId: savings,
        date: d('2026-03-05'),
      );
      final ledger = ledgerWith(transfers: [transfer]);

      expect(ledger.balanceOf(bank), rs(40000));
      expect(ledger.balanceOf(savings), rs(10000));
    });

    test('a fee is charged separately, not folded into the amount', () {
      // Hiding a fee inside the transferred amount makes it invisible in
      // spending analysis. The old app kept it separate and that was right.
      final transfer = Transfer(
        id: 't1',
        amount: rs(10000),
        fromAccountId: bank,
        toAccountId: savings,
        date: d('2026-03-05'),
        charges: rs(50),
      );
      final ledger = ledgerWith(transfers: [transfer]);

      expect(ledger.balanceOf(bank), rs(39950), reason: '50000 - 10000 - 50');
      expect(
        ledger.balanceOf(savings),
        rs(10000),
        reason: 'the receiver gets the full amount',
      );
    });

    test('the fee can fall on a third account', () {
      final transfer = Transfer(
        id: 't1',
        amount: rs(10000),
        fromAccountId: bank,
        toAccountId: savings,
        date: d('2026-03-05'),
        charges: rs(50),
        chargesAccountId: wallet,
      );
      final ledger = ledgerWith(transfers: [transfer]);

      expect(ledger.balanceOf(bank), rs(40000));
      expect(ledger.balanceOf(wallet), rs(4950));
      expect(transfer.effectiveChargesAccountId, wallet);
    });

    test('the fee defaults to the sending account', () {
      final transfer = Transfer(
        id: 't1',
        amount: rs(100),
        fromAccountId: bank,
        toAccountId: savings,
        date: d('2026-03-05'),
        charges: rs(10),
      );
      expect(transfer.effectiveChargesAccountId, bank);
    });

    test('a voided transfer moves nothing', () {
      final transfer = Transfer(
        id: 't1',
        amount: rs(10000),
        fromAccountId: bank,
        toAccountId: savings,
        date: d('2026-03-05'),
      ).voidRecord(at: 1, reason: 'entered twice');

      final ledger = ledgerWith(transfers: [transfer]);
      expect(ledger.balanceOf(bank), rs(50000));
      expect(ledger.balanceOf(savings), rs(0));
    });

    test('a correction supersedes the original', () {
      final original = Transfer(
        id: 't1',
        amount: rs(10000),
        fromAccountId: bank,
        toAccountId: savings,
        date: d('2026-03-05'),
      );
      final (superseded, correction) = original.correct(
        newId: 't1b',
        amount: rs(12000),
      );
      final ledger = ledgerWith(transfers: [superseded, correction]);

      expect(ledger.balanceOf(bank), rs(38000));
      expect(ledger.balanceOf(savings), rs(12000));
    });

    test('a reversal sends it back', () {
      final original = Transfer(
        id: 't1',
        amount: rs(10000),
        fromAccountId: bank,
        toAccountId: savings,
        date: d('2026-03-05'),
      );
      final reversal = original.reverse(newId: 't1r', on: d('2026-03-06'));
      final ledger = ledgerWith(transfers: [original, reversal]);

      expect(reversal.fromAccountId, savings);
      expect(reversal.toAccountId, bank);
      expect(ledger.balanceOf(bank), rs(50000));
      expect(ledger.balanceOf(savings), rs(0));
    });

    test('a transfer to and from the same account nets to nothing', () {
      final transfer = Transfer(
        id: 't1',
        amount: rs(500),
        fromAccountId: wallet,
        toAccountId: wallet,
        date: d('2026-03-05'),
      );
      expect(ledgerWith(transfers: [transfer]).balanceOf(wallet), rs(5000));
    });
  });

  group('balance as of a date', () {
    test('ignores anything later', () {
      final ledger = ledgerWith(
        entries: [
          expense('e1', 500, date: '2026-03-01'),
          expense('e2', 300, date: '2026-03-20'),
        ],
      );

      expect(ledger.balanceAsOf(wallet, d('2026-03-10')), rs(4500));
      expect(ledger.balanceAsOf(wallet, d('2026-03-31')), rs(4200));
    });

    test('includes the day itself', () {
      final ledger = ledgerWith(
        entries: [expense('e1', 500, date: '2026-03-10')],
      );
      expect(ledger.balanceAsOf(wallet, d('2026-03-10')), rs(4500));
      expect(ledger.balanceAsOf(wallet, d('2026-03-09')), rs(5000));
    });

    test('accounts for transfers too', () {
      final ledger = ledgerWith(
        transfers: [
          Transfer(
            id: 't1',
            amount: rs(1000),
            fromAccountId: bank,
            toAccountId: wallet,
            date: d('2026-03-15'),
          ),
        ],
      );
      expect(ledger.balanceAsOf(wallet, d('2026-03-14')), rs(5000));
      expect(ledger.balanceAsOf(wallet, d('2026-03-15')), rs(6000));
    });
  });

  group('statement', () {
    test('opens, runs and closes so the arithmetic reconciles', () {
      final ledger = ledgerWith(
        entries: [
          expense('e0', 1000, date: '2026-02-20'),
          expense('e1', 500, date: '2026-03-05', note: 'Fuel'),
          income('i1', 2000, account: wallet, date: '2026-03-10'),
          expense('e2', 300, date: '2026-03-15'),
          expense('e3', 100, date: '2026-04-02'),
        ],
      );

      final s = ledger.statement(
        wallet,
        from: d('2026-03-01'),
        to: d('2026-03-31'),
      );

      expect(s.opening, rs(4000), reason: '5000 - 1000 before the window');
      expect(s.lines.length, 3);
      expect(s.lines.map((l) => l.balance), [rs(3500), rs(5500), rs(5200)]);
      expect(s.closing, rs(5200));
      expect(s.closing, ledger.balanceAsOf(wallet, d('2026-03-31')));
    });

    test('excludes voided and superseded records', () {
      final original = expense('e1', 1000, date: '2026-03-05');
      final (superseded, correction) = original.correct(
        newId: 'e1b',
        amount: rs(1200),
      );
      final voided = expense('e2', 400, date: '2026-03-06').voidRecord(at: 1);

      final ledger = ledgerWith(entries: [superseded, correction, voided]);
      final s = ledger.statement(
        wallet,
        from: d('2026-03-01'),
        to: d('2026-03-31'),
      );

      expect(s.lines.length, 1);
      expect(s.lines.single.recordId, 'e1b');
      expect(s.closing, rs(3800));
    });

    test('includes transfer effects', () {
      final ledger = ledgerWith(
        transfers: [
          Transfer(
            id: 't1',
            amount: rs(1000),
            fromAccountId: wallet,
            toAccountId: bank,
            date: d('2026-03-10'),
            charges: rs(25),
          ),
        ],
      );
      final s = ledger.statement(
        wallet,
        from: d('2026-03-01'),
        to: d('2026-03-31'),
      );

      expect(s.lines.length, 1);
      expect(s.lines.single.change, rs(-1025), reason: 'amount plus the fee');
      expect(s.closing, rs(3975));
    });

    test('is empty but still reconciles when nothing happened', () {
      final ledger = ledgerWith(
        entries: [expense('e1', 500, date: '2026-01-05')],
      );
      final s = ledger.statement(
        wallet,
        from: d('2026-03-01'),
        to: d('2026-03-31'),
      );

      expect(s.lines, isEmpty);
      expect(s.opening, rs(4500));
      expect(s.closing, s.opening);
    });
  });

  group('analytics', () {
    test('sums spend per category', () {
      final ledger = ledgerWith(
        entries: [
          expense('e1', 500, category: 'food'),
          expense('e2', 300, category: 'food'),
          expense('e3', 200, category: 'transport'),
          income('i1', 5000, account: wallet, category: 'salary'),
        ],
      );

      final spend = ledger.spendByCategory(
        d('2026-03-01'),
        d('2026-03-31'),
        pkr,
      );
      expect(spend['food'], rs(800));
      expect(spend['transport'], rs(200));
      expect(
        spend.containsKey('salary'),
        isFalse,
        reason: 'income is not spend',
      );
    });

    test('keeps uncategorised spend rather than dropping it', () {
      // Dropping it would make the category totals disagree with the overall
      // expense total, which is the kind of thing nobody notices for months.
      final ledger = ledgerWith(
        entries: [
          expense('e1', 500, category: 'food'),
          expense('e2', 300),
        ],
      );

      final spend = ledger.spendByCategory(
        d('2026-03-01'),
        d('2026-03-31'),
        pkr,
      );
      expect(spend[''], rs(300));

      final total = spend.values.sum(pkr);
      final totals = ledger.totals(d('2026-03-01'), d('2026-03-31'), pkr);
      expect(total, totals.expense);
    });

    test('excludes voided and superseded records', () {
      final voided = expense('e1', 500, category: 'food').voidRecord(at: 1);
      final ledger = ledgerWith(
        entries: [
          voided,
          expense('e2', 300, category: 'food'),
        ],
      );

      expect(
        ledger.spendByCategory(d('2026-03-01'), d('2026-03-31'), pkr)['food'],
        rs(300),
      );
    });

    test('totals income, expense and net', () {
      final ledger = ledgerWith(
        entries: [
          income('i1', 5000, account: wallet, date: '2026-03-01'),
          expense('e1', 1200, date: '2026-03-05'),
          expense('e2', 800, date: '2026-03-06'),
        ],
      );

      final t = ledger.totals(d('2026-03-01'), d('2026-03-31'), pkr);
      expect(t.income, rs(5000));
      expect(t.expense, rs(2000));
      expect(t.net, rs(3000));
    });
  });

  group('net worth', () {
    test('sums every account', () {
      final ledger = ledgerWith(entries: [expense('e1', 1000)]);
      // 4000 + 50000 + 0
      expect(ledger.netWorth(pkr), rs(54000));
    });

    test('refuses to total across currencies without a rate', () {
      final mixed = Ledger(
        accounts: [
          opening(wallet, 5000),
          AccountOpening(
            accountId: 'usd-acc',
            openingBalance: Money.of(100, 0, Currency.usd),
          ),
        ],
      );
      expect(() => mixed.netWorth(pkr), throwsArgumentError);
    });
  });

  group('apply', () {
    test('replaces records by id and leaves the original ledger alone', () {
      final original = expense('e1', 1000);
      final ledger = ledgerWith(entries: [original]);

      final (superseded, correction) = original.correct(
        newId: 'e1b',
        amount: rs(1200),
      );
      final updated = ledger.apply(entries: [superseded, correction]);

      expect(ledger.balanceOf(wallet), rs(4000), reason: 'unchanged');
      expect(updated.balanceOf(wallet), rs(3800));
      expect(updated.allEntries.length, 2);
    });

    test('a void applies the same way', () {
      final entry = expense('e1', 1000);
      final ledger = ledgerWith(entries: [entry]);
      final updated = ledger.apply(entries: [entry.voidRecord(at: 1)]);

      expect(updated.balanceOf(wallet), rs(5000));
      expect(updated.allEntries.length, 1, reason: 'replaced, not appended');
    });
  });

  group('no mutation path exists', () {
    test('every money-bearing change produces a new record', () {
      // The guard for the rule this whole module rests on. If someone later
      // adds a setter for amount, account or date, this test is where it
      // should be caught.
      final original = expense('e1', 1000);

      final (superseded, correction) = original.correct(
        newId: 'e1b',
        amount: rs(1200),
      );
      expect(correction.id, isNot(original.id));
      expect(
        superseded.amount,
        original.amount,
        reason: 'the original amount survives the correction',
      );

      final reversal = original.reverse(newId: 'e1r', on: d('2026-03-15'));
      expect(reversal.id, isNot(original.id));

      final voided = original.voidRecord(at: 1);
      expect(
        voided.amount,
        original.amount,
        reason: 'voiding does not alter the amount, only whether it counts',
      );
    });
  });
}
