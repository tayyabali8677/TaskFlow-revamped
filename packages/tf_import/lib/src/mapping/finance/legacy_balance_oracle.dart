/// A pure re-implementation of the old app's `recalcBalance`, used to prove the
/// imported ledger reproduces what the old app would show after a recompute.
///
/// Source of truth: `/home/user/taskflow/src/lib/db/finance.ts`, function
/// `recalcBalance` (commit 9c4a4803f805e98ef63353880359c604f45e1165). The loop
/// body is copied statement for statement, including its quirks:
///
/// * Everything is an IEEE-754 double (`double` in Dart is the same type), with
///   no rounding anywhere. `a += b` here is bit-identical to JavaScript.
/// * Order matters for double rounding, so it is preserved: first every
///   transaction of the account (in the order given), then every transfer of
///   the whole file (in the order given). Real exports list rows in primary
///   key order (`toArray()`), which is also Dexie's order for
///   `where('accountId').equals(id)`, so "the order the export lists them" is
///   the order the old app summed in.
/// * `type === 'income' ? +amount : -amount`: anything that is not exactly
///   `'income'` is subtracted, including a missing or misspelt type.
/// * A transfer moves `amount` out of `fromAccountId` and into `toAccountId`.
///   Its `charges` are taken ONLY from `chargesAccountId`, never defaulted to
///   the sending account, and only when `charges` is truthy (not 0, not NaN,
///   not missing). A transfer from an account to itself nets to ~zero.
/// * Records whose account does not exist (the old `deleteAccount` does not
///   cascade) are simply never visited.
/// * A missing numeric field is `undefined` in JS, and arithmetic with it
///   gives `NaN`. The oracle reproduces that as `double.nan` instead of
///   guessing a default, so a damaged record is visible in the result.
///
/// The oracle never touches the stored `balance`: that is a cache which
/// `contributeToGoal` is known to corrupt (plan P4-P6 section 7.1 item 3).
library;

import 'package:tf_domain/tf_domain.dart';

import '../../legacy/v2/legacy_models.dart';
import 'money_convert.dart';

/// One account's recomputed balance.
final class OracleBalance {
  const OracleBalance({
    required this.accountId,
    required this.balance,
    required this.rounded,
  });

  final String accountId;

  /// The old app's balance, as a raw double (may be NaN or infinite when the
  /// data is damaged).
  final double balance;

  /// [balance] rounded ONCE, at the end, to minor units (half away from zero),
  /// or the rejection when it is NaN, infinite or out of range.
  final MoneyConversion rounded;

  /// Minor units, or null when [rounded] is a rejection.
  int? get minor => rounded.minor;
}

/// The old app's balance arithmetic over legacy records.
abstract final class LegacyBalanceOracle {
  /// `recalcBalance` for one account, verbatim.
  ///
  /// [transactions] and [transfers] are the WHOLE export collections, in
  /// export order; filtering to the account happens here exactly as the old
  /// query does.
  static double recalcBalance(
    LegacyFinanceAccount account,
    List<LegacyFinanceTransaction> transactions,
    List<LegacyFinanceTransfer> transfers,
  ) {
    final accountId = account.id;
    // db.financeTransactions.where('accountId').equals(accountId)
    final txns = transactions.where((t) => t.accountId == accountId);

    double balance = _js(account.baseBalance);
    for (final t in txns) {
      balance += t.type == 'income' ? _js(t.amount) : -_js(t.amount);
    }
    for (final tr in transfers) {
      if (tr.fromAccountId == accountId) balance -= _js(tr.amount);
      if (tr.toAccountId == accountId) balance += _js(tr.amount);
      // Transfer charges deducted from chargesAccountId, not from/to accounts
      if (tr.chargesAccountId == accountId && _truthy(tr.charges)) {
        balance -= _js(tr.charges);
      }
    }
    return balance;
  }

  /// [recalcBalance] for every account, keyed by legacy account id (a later
  /// account with a repeated id replaces the earlier one, like Dexie `put`).
  static Map<String, OracleBalance> recalcAll({
    required List<LegacyFinanceAccount> accounts,
    required List<LegacyFinanceTransaction> transactions,
    required List<LegacyFinanceTransfer> transfers,
    Currency currency = Currency.pkr,
  }) {
    final out = <String, OracleBalance>{};
    for (final account in accounts) {
      final balance = recalcBalance(account, transactions, transfers);
      out[account.id] = OracleBalance(
        accountId: account.id,
        balance: balance,
        rounded: legacyNumberToMinorRounded(balance, currency: currency),
      );
    }
    return out;
  }

  /// JS `undefined` / `null` in arithmetic is NaN.
  static double _js(num? v) => v == null ? double.nan : v.toDouble();

  /// JS truthiness of a number: false for 0, -0, NaN and undefined.
  static bool _truthy(num? v) => v != null && v != 0 && !v.isNaN;
}
