import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart' hide AccountReconciliation;
import 'package:tf_import/tf_import.dart';

import '../support/fixtures.dart';

// ─── builders ──────────────────────────────────────────────────────────────

String uid(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

LegacyFinanceAccount acct(
  int n, {
  Object? base = 0,
  Object? stored,
  String type = 'cash',
}) =>
    LegacyFinanceAccount.fromJson({
      'id': uid(n),
      'name': 'Account $n',
      'type': type,
      'baseBalance': base,
      if (stored != null) 'balance': stored,
      'createdAt': '2026-01-01T00:00:00.000Z',
      'updatedAt': '2026-01-01T00:00:00.000Z',
    });

LegacyFinanceTransaction txn(
  int n,
  int account,
  Object? amount, {
  String type = 'expense',
  String date = '2026-02-01',
  int? category,
}) =>
    LegacyFinanceTransaction.fromJson({
      'id': uid(1000 + n),
      'accountId': uid(account),
      'amount': amount,
      'type': type,
      'date': date,
      'categoryId': category == null ? null : uid(category),
      'tags': <String>[],
      'createdAt': '2026-02-01T00:00:00.000Z',
      'updatedAt': '2026-02-01T00:00:00.000Z',
    });

LegacyFinanceTransfer xfer(
  int n,
  int from,
  int to,
  Object? amount, {
  Object? charges,
  int? chargesAccount,
  String date = '2026-02-02',
}) =>
    LegacyFinanceTransfer.fromJson({
      'id': uid(2000 + n),
      'fromAccountId': uid(from),
      'toAccountId': uid(to),
      'amount': amount,
      if (charges != null) 'charges': charges,
      if (chargesAccount != null) 'chargesAccountId': uid(chargesAccount),
      'date': date,
      'createdAt': '2026-02-02T00:00:00.000Z',
    });

FinanceMappingResult map(
  List<LegacyFinanceAccount> a,
  List<LegacyFinanceTransaction> t,
  List<LegacyFinanceTransfer> x, {
  List<LegacyFinanceCategory> categories = const [],
  FinanceMappingOptions options = const FinanceMappingOptions(),
}) =>
    mapFinance(
      accounts: a,
      categories: categories,
      transactions: t,
      transfers: x,
      options: options,
    );

FinanceReconciliation recon(
  List<LegacyFinanceAccount> a,
  List<LegacyFinanceTransaction> t,
  List<LegacyFinanceTransfer> x, {
  FinanceMappingOptions options = const FinanceMappingOptions(),
}) =>
    reconcileFinance(
      accounts: a,
      transactions: t,
      transfers: x,
      plan: map(a, t, x, options: options),
    );

Map<String, AccountReconciliation> byLegacy(FinanceReconciliation r) =>
    {for (final a in r.accounts) a.legacyAccountId: a};

void main() {
  group('oracle replicates recalcBalance', () {
    double bal(
      LegacyFinanceAccount a,
      List<LegacyFinanceTransaction> t,
      List<LegacyFinanceTransfer> x,
    ) =>
        LegacyBalanceOracle.recalcBalance(a, t, x);

    test('income adds, expense subtracts, base is the start', () {
      final a = acct(1, base: 100);
      expect(
        bal(a, [txn(1, 1, 50, type: 'income'), txn(2, 1, 30)], []),
        120,
      );
    });

    test('anything that is not "income" is subtracted (JS quirk)', () {
      final a = acct(1, base: 100);
      final t = LegacyFinanceTransaction.fromJson({
        'id': uid(9),
        'accountId': uid(1),
        'amount': 10,
        'type': 'bogus',
      });
      expect(bal(a, [t], []), 90);
    });

    test('transfer: out of from, into to', () {
      final a = acct(1, base: 500);
      final b = acct(2, base: 0);
      final x = [xfer(1, 1, 2, 120)];
      expect(bal(a, [], x), 380);
      expect(bal(b, [], x), 120);
    });

    test('charges are taken only from chargesAccountId', () {
      final a = acct(1, base: 500);
      final b = acct(2, base: 0);
      final c = acct(3, base: 50);
      // Charge on the receiver.
      final onTo = [xfer(1, 1, 2, 100, charges: 2.5, chargesAccount: 2)];
      expect(bal(a, [], onTo), 400);
      expect(bal(b, [], onTo), 97.5);
      // Charge on a third account.
      final onThird = [xfer(1, 1, 2, 100, charges: 2.5, chargesAccount: 3)];
      expect(bal(a, [], onThird), 400);
      expect(bal(b, [], onThird), 100);
      expect(bal(c, [], onThird), 47.5);
      // Charge with no chargesAccountId charges nobody.
      final nobody = [xfer(1, 1, 2, 100, charges: 2.5)];
      expect(bal(a, [], nobody), 400);
      expect(bal(b, [], nobody), 100);
    });

    test('0.1 + 0.2 is reproduced as a raw double, rounded once', () {
      final a = acct(1, base: 0.1);
      final t = [txn(1, 1, 0.2, type: 'income')];
      expect(bal(a, t, []), 0.1 + 0.2); // 0.30000000000000004
      final r = LegacyBalanceOracle.recalcAll(
        accounts: [a],
        transactions: t,
        transfers: [],
      );
      expect(r[uid(1)]!.minor, 30);
    });

    test('missing numbers give NaN, reported as a rejection', () {
      final a = acct(1, base: 10);
      final t = LegacyFinanceTransaction.fromJson(
          {'id': uid(9), 'accountId': uid(1), 'type': 'income'});
      final r = LegacyBalanceOracle.recalcAll(
        accounts: [a],
        transactions: [t],
        transfers: [],
      );
      expect(r[uid(1)]!.balance.isNaN, isTrue);
      expect(r[uid(1)]!.minor, isNull);
      expect(r[uid(1)]!.rounded.rejection, MoneyRejection.notANumber);
    });

    test('records of a deleted account touch nobody', () {
      final a = acct(1, base: 10);
      expect(bal(a, [txn(1, 99, 5)], [xfer(1, 98, 99, 5)]), 10);
    });
  });

  group('mapper: accounts, categories', () {
    test('kinds, opening, position, currency', () {
      final plan = map([
        acct(2, base: -250.75, type: 'digital'),
        acct(1, base: 1000),
      ], [], []);
      final byName = {for (final r in plan.accounts) r.values['name']: r};
      final cash = byName['Account 1']!.values;
      final wallet = byName['Account 2']!.values;
      expect(cash['kind'], 'cash');
      expect(wallet['kind'], 'wallet');
      expect(cash['openingBalanceMinor'], 100000);
      expect(wallet['openingBalanceMinor'], -25075);
      expect(cash['currency'], Currency.pkr);
      expect(plan.accounts.first.id, uid(2)); // legacy UUIDs are reused
      expect(plan.counters['financeAccounts']!.balanced, isTrue);
    });

    test('missing baseBalance skips the account and orphans its rows', () {
      final plan = map(
        [acct(1, base: null), acct(2, base: 5)],
        [txn(1, 1, 10)],
        [],
      );
      expect(plan.accounts.map((r) => r.legacyId), [uid(2)]);
      expect(plan.counters['financeAccounts']!.skippedInvalid, 1);
      expect(plan.counters['financeTransactions']!.skippedOrphans, 1);
      expect(plan.warnings.map((w) => w.code),
          containsAll(['missing_base_balance', 'orphan_account']));
    });

    test('NaN and Infinity base balance are rejected, not thrown', () {
      final plan = map(
        [acct(1, base: double.nan), acct(2, base: double.infinity)],
        [],
        [],
      );
      expect(plan.accounts, isEmpty);
      expect(plan.warnings.map((w) => w.code),
          ['not_a_number', 'infinite_amount']);
    });

    test('category kind and unknown category handling', () {
      final cat = LegacyFinanceCategory.fromJson(
          {'id': uid(10), 'name': 'Food', 'type': 'expense', 'color': '#f00'});
      final bad = LegacyFinanceCategory.fromJson(
          {'id': uid(11), 'name': 'Odd', 'type': 'transfer'});
      final plan = map(
        [acct(1)],
        [txn(1, 1, 5, category: 10), txn(2, 1, 5, category: 77)],
        [],
        categories: [cat, bad],
      );
      expect(plan.categories.single.values['kind'], 'expense');
      expect(plan.counters['financeCategories']!.skippedInvalid, 1);
      expect(plan.transactions[0].values['categoryId'], uid(10));
      expect(plan.transactions[1].values['categoryId'], isNull);
      expect(plan.warnings.map((w) => w.code), contains('unknown_category'));
    });
  });

  group('mapper: transactions', () {
    test('0.1+0.2 becomes 30 minor; 19.99 becomes 1999', () {
      final plan = map([
        acct(1)
      ], [
        txn(1, 1, 0.1 + 0.2),
        txn(2, 1, 19.99),
      ], []);
      expect(plan.transactions.map((r) => r.values['amountMinor']), [30, 1999]);
    });

    test('sub-minor amount is skipped with a warning and named in skippedMoney',
        () {
      final plan = map([acct(1)], [txn(1, 1, 10.005)], []);
      expect(plan.transactions, isEmpty);
      expect(plan.counters['financeTransactions']!.skippedInvalid, 1);
      expect(plan.warnings.single.code, 'sub_minor_precision');
      expect(plan.skippedMoney.single.affectedLegacyAccountIds, [uid(1)]);
    });

    test('lenient policy rounds and warns instead', () {
      final plan = map(
        [acct(1)],
        [txn(1, 1, 10.005)],
        [],
        options: const FinanceMappingOptions(
            subMinorPolicy: SubMinorPolicy.roundHalfAwayFromZero),
      );
      expect(plan.transactions.single.values['amountMinor'], 1001);
      expect(plan.warnings.single.code, 'sub_minor_rounded');
    });

    test('negative, NaN, infinite, huge and missing amounts are rejected', () {
      final plan = map([
        acct(1)
      ], [
        txn(1, 1, -5),
        txn(2, 1, double.nan),
        txn(3, 1, double.infinity),
        txn(4, 1, 1e21),
        txn(5, 1, null),
      ], []);
      expect(plan.transactions, isEmpty);
      expect(plan.warnings.map((w) => w.code), [
        'negative_amount',
        'not_a_number',
        'infinite_amount',
        'amount_out_of_range',
        'missing_amount',
      ]);
      expect(plan.counters['financeTransactions']!.balanced, isTrue);
    });

    test('zero amount is left out with a warning and blocks nothing', () {
      final plan = map([acct(1)], [txn(1, 1, 0)], []);
      expect(plan.transactions, isEmpty);
      expect(plan.warnings.single.code, 'zero_amount');
      expect(plan.skippedMoney, isEmpty);
    });

    test('bad type, bad date, orphan account', () {
      final plan = map([
        acct(1)
      ], [
        txn(1, 1, 5, type: 'refund'),
        txn(2, 1, 5, date: '2026-13-40'),
        txn(3, 99, 5),
        txn(4, 1, 5, date: '2026-03-05T10:00:00.000Z'),
      ], []);
      expect(plan.transactions.single.values['date'], LocalDate(2026, 3, 5));
      expect(plan.warnings.map((w) => w.code), [
        'unknown_transaction_type',
        'invalid_date',
        'orphan_account',
        'date_truncated',
      ]);
    });

    test('non-uuid id is derived; id with pipe is invalid', () {
      final t1 = LegacyFinanceTransaction.fromJson({
        'id': 'csv-1',
        'accountId': uid(1),
        'amount': 1,
        'type': 'income',
        'date': '2026-01-01',
      });
      final t2 = LegacyFinanceTransaction.fromJson({
        'id': 'a|b',
        'accountId': uid(1),
        'amount': 1,
        'type': 'income',
        'date': '2026-01-01',
      });
      final plan = map([acct(1)], [t1, t2], []);
      expect(plan.transactions.single.id,
          legacyId('financeTransactions', 'csv-1').toString());
      expect(plan.warnings.single.code, 'invalid_id');
    });

    test('duplicate ids collapse; conflicting duplicates are flagged', () {
      final a = txn(1, 1, 5);
      final same = txn(1, 1, 5);
      final other = txn(1, 1, 6);
      final plan = map([acct(1)], [a, same, other], []);
      expect(plan.transactions, hasLength(1));
      expect(plan.counters['financeTransactions']!.collapsedDuplicates, 2);
      expect(plan.warnings.map((w) => w.code), ['conflicting_duplicate']);
      expect(plan.counters['financeTransactions']!.balanced, isTrue);
    });

    test('tags and receipts are counted as losses', () {
      final t = LegacyFinanceTransaction.fromJson({
        'id': uid(5),
        'accountId': uid(1),
        'amount': 1,
        'type': 'income',
        'date': '2026-01-01',
        'tags': ['x'],
        'receiptImage': 'data:image/png;base64,AAAA',
      });
      final plan = map([acct(1)], [t], []);
      expect(plan.lossCounts['financeTransactions.tags'], 1);
      expect(plan.lossCounts['financeTransactions.receiptImage'], 1);
    });
  });

  group('mapper: transfers', () {
    test('fee maps to feeMinor and an explicit feeAccountId', () {
      final plan = map([
        acct(1),
        acct(2),
        acct(3)
      ], [], [
        xfer(1, 1, 2, 100, charges: 2.5, chargesAccount: 2),
        xfer(2, 1, 2, 100, charges: 2.5, chargesAccount: 3),
      ]);
      expect(plan.transfers[0].values['feeMinor'], 250);
      expect(plan.transfers[0].values['feeAccountId'], uid(2));
      expect(plan.transfers[1].values['feeAccountId'], uid(3));
      expect(plan.transfers[0].dependsOn, contains(RowRef('accounts', uid(2))));
    });

    test('charges with no chargesAccountId are dropped and reported', () {
      final plan =
          map([acct(1), acct(2)], [], [xfer(1, 1, 2, 100, charges: 5)]);
      expect(plan.transfers.single.values['feeMinor'], 0);
      expect(plan.transfers.single.values['feeAccountId'], isNull);
      expect(plan.warnings.single.code, 'dropped_charge');
    });

    test('charges naming an unknown account are dropped and reported', () {
      final plan = map([acct(1), acct(2)], [],
          [xfer(1, 1, 2, 100, charges: 5, chargesAccount: 99)]);
      expect(plan.transfers.single.values['feeMinor'], 0);
      expect(plan.warnings.single.code, 'dropped_charge');
    });

    test('self transfer and orphan transfer are skipped and listed', () {
      final plan = map([acct(1), acct(2)], [],
          [xfer(1, 1, 1, 5), xfer(2, 1, 99, 5), xfer(3, 1, 2, -5)]);
      expect(plan.transfers, isEmpty);
      expect(plan.warnings.map((w) => w.code),
          ['self_transfer', 'orphan_account', 'negative_amount']);
      expect(plan.skippedMoney, hasLength(3));
      expect(plan.counters['financeTransfers']!.balanced, isTrue);
    });

    test('negative or NaN charges reject the whole transfer', () {
      final plan = map([
        acct(1),
        acct(2)
      ], [], [
        xfer(1, 1, 2, 5, charges: -1, chargesAccount: 1),
        xfer(2, 1, 2, 5, charges: double.nan, chargesAccount: 1),
        xfer(3, 1, 2, 5, charges: 1.005, chargesAccount: 1),
      ]);
      expect(plan.transfers, isEmpty);
      expect(plan.warnings.map((w) => w.code),
          ['negative_amount', 'not_a_number', 'sub_minor_precision']);
    });
  });

  group('rich fixture', () {
    test('plan and reconciliation', () async {
      final data = LegacyDataset.parse(
          LegacySource.fromBytes(await fixtureBytes('rich')));
      final plan = mapFinanceDataset(data);
      for (final c in plan.counters.values) {
        expect(c.balanced, isTrue);
      }
      expect(plan.accounts, hasLength(3));
      // 10.005 and -5 skipped; the rest mapped.
      expect(plan.counters['financeTransactions']!.skippedInvalid, 2);
      expect(plan.counters['financeTransfers']!.skippedInvalid, 1); // self

      final rec = reconcileFinance(
        accounts: data.financeAccounts,
        transactions: data.financeTransactions,
        transfers: data.financeTransfers,
        plan: plan,
      );
      final wallet = byLegacy(rec)[uid(501)]!;
      // The fixture's txn 4 (10.005) was skipped on wallet 501: a real,
      // explained, blocking mismatch.
      expect(wallet.status, AccountReconciliationStatus.mismatch);
      expect(wallet.skippedRecordIds, isNotEmpty);
      final floatAcct = byLegacy(rec)[uid(503)]!;
      expect(floatAcct.recomputedMinor, 40);
      expect(floatAcct.tfMinor, 40);
      // Stored 0.30000000000000004 is the old cache; recomputed is 0.4.
      expect(floatAcct.storedMinor, 30);
      expect(floatAcct.status, AccountReconciliationStatus.drift);
      expect(rec.clean, isFalse);
    });

    test('plan is deterministic: twice gives identical JSON', () async {
      final data = LegacyDataset.parse(
          LegacySource.fromBytes(await fixtureBytes('rich')));
      expect(mapFinanceDataset(data).toJson().toString(),
          mapFinanceDataset(data).toJson().toString());
    });
  });

  group('reconciliation statuses', () {
    test('match when stored agrees', () {
      final a = acct(1, base: 100, stored: 90);
      final r = recon([a], [txn(1, 1, 10)], []);
      expect(r.accounts.single.status, AccountReconciliationStatus.match);
      expect(r.clean, isTrue);
    });

    test('drift when stored is stale but the ledger matches recomputed', () {
      // contributeToGoal wrote balance directly; recalc would give 90.
      final a = acct(1, base: 100, stored: 40);
      final r = recon([a], [txn(1, 1, 10)], []);
      final line = r.accounts.single;
      expect(line.status, AccountReconciliationStatus.drift);
      expect(line.blocking, isFalse);
      expect(line.storedMinor, 4000);
      expect(line.recomputedMinor, 9000);
      expect(line.tfMinor, 9000);
      expect(line.deltaStoredVsTf, 5000);
      expect(line.deltaRecomputedVsTf, 0);
    });

    test('mismatch lists the skipped records that explain it', () {
      final a = acct(1, base: 100);
      final r = recon([a], [txn(1, 1, 10), txn(2, 1, 10.005)], []);
      final line = r.accounts.single;
      expect(line.status, AccountReconciliationStatus.mismatch);
      expect(line.blocking, isTrue);
      expect(line.skippedRecordIds, ['financeTransactions/${uid(1002)}']);
      expect(r.clean, isFalse);
    });

    test('tf balances can be supplied (the pipeline passes stored rows)', () {
      final a = acct(1, base: 100);
      final t = [txn(1, 1, 10)];
      final plan = map([a], t, []);
      final r = reconcileFinance(
        accounts: [a],
        transactions: t,
        transfers: [],
        plan: plan,
        tfBalanceMinorByAccountId: {uid(1): 1},
      );
      expect(r.accounts.single.tfMinor, 1);
      expect(r.accounts.single.status, AccountReconciliationStatus.floatDrift);
    });

    test('huge balances: the double sum loses a paisa and it is reported', () {
      // 9e13 has a double ulp of 0.0156, so subtracting 0.01 is rounded to
      // 0.015625 by the old app's arithmetic. The integer ledger is exact.
      final a = acct(1, base: 90000000000000.0);
      final r = recon([a], [txn(1, 1, 0.01)], []);
      final line = r.accounts.single;
      expect(line.tfMinor, 9000000000000000 - 1);
      expect(line.recomputedMinor, isNot(line.tfMinor));
      expect(line.status, AccountReconciliationStatus.floatDrift);
      expect(line.blocking, isTrue);
    });

    test('NaN oracle (damaged record) is a blocking mismatch', () {
      final a = acct(1, base: 10);
      final broken = LegacyFinanceTransaction.fromJson({
        'id': uid(9),
        'accountId': uid(1),
        'type': 'income',
        'date': '2026-01-01',
      });
      final r = recon([a], [broken], []);
      expect(r.accounts.single.recomputedMinor, isNull);
      expect(r.accounts.single.status, AccountReconciliationStatus.mismatch);
    });
  });

  group('property: oracle and mapped ledger agree to the paisa', () {
    // Amounts are generated as integer paisa and held as the doubles the old
    // app would hold (paisa / 100). Sums stay far below the range where a
    // double loses a paisa, so any disagreement is a real bug.
    test('2,000 random books with transfers and fees on any side', () {
      final rnd = Random(20261101);
      for (var trial = 0; trial < 2000; trial++) {
        final accountCount = 2 + rnd.nextInt(4);
        final accounts = [
          for (var i = 1; i <= accountCount; i++)
            acct(i, base: _randomMajor(rnd, allowNegative: true)),
        ];
        final txns = [
          for (var i = 0; i < rnd.nextInt(30); i++)
            txn(
              i,
              1 + rnd.nextInt(accountCount),
              _randomMajor(rnd),
              type: rnd.nextBool() ? 'income' : 'expense',
            ),
        ];
        final transfers = <LegacyFinanceTransfer>[];
        for (var i = 0; i < rnd.nextInt(15); i++) {
          final from = 1 + rnd.nextInt(accountCount);
          var to = 1 + rnd.nextInt(accountCount);
          if (to == from) to = to % accountCount + 1;
          final withFee = rnd.nextInt(3) != 0;
          final chargesAccount = switch (rnd.nextInt(4)) {
            0 => from,
            1 => to,
            2 => 1 + rnd.nextInt(accountCount), // possibly a third account
            _ => null, // fee with no account: charges nobody
          };
          transfers.add(xfer(
            i,
            from,
            to,
            _randomMajor(rnd),
            charges: withFee ? _randomMajor(rnd, max: 500) : null,
            chargesAccount: chargesAccount,
          ));
        }

        final rec = recon(accounts, txns, transfers);
        for (final line in rec.accounts) {
          expect(line.tfMinor, line.recomputedMinor,
              reason: 'trial $trial account ${line.legacyAccountId}');
          expect(line.status, AccountReconciliationStatus.match);
        }
        expect(rec.accounts, hasLength(accountCount));
      }
    });

    test('many small doubles: 10,000 cents-sized rows still agree', () {
      final rnd = Random(3);
      final txns = [
        for (var i = 0; i < 10000; i++)
          txn(i, 1, (1 + rnd.nextInt(99)) / 100.0,
              type: i.isEven ? 'income' : 'expense'),
      ];
      final rec = recon([acct(1, base: 0.1)], txns, []);
      expect(rec.accounts.single.status, AccountReconciliationStatus.match);
    });

    test('ledger built from the plan equals the oracle with negatives', () {
      final a = acct(1, base: -1234.56);
      final b = acct(2, base: 0.07);
      final t = [
        txn(1, 1, 0.1, type: 'income'),
        txn(2, 1, 0.2, type: 'income'),
        txn(3, 2, 99999999.99, type: 'expense'),
      ];
      final x = [xfer(1, 1, 2, 0.3, charges: 0.01, chargesAccount: 2)];
      final plan = map([a, b], t, x);
      final ledger = ledgerFromPlan(plan);
      expect(ledger.balanceOf(uid(1)).minorUnits, -123456 + 10 + 20 - 30);
      expect(ledger.balanceOf(uid(2)).minorUnits, 7 - 9999999999 + 30 - 1);
    });
  });
}

/// A random amount, as the double the old app would hold for it.
double _randomMajor(Random rnd,
    {int max = 5000000, bool allowNegative = false}) {
  final paisa = rnd.nextInt(max * 100);
  final sign = allowNegative && rnd.nextInt(4) == 0 ? -1 : 1;
  return sign * paisa / 100.0;
}
