/// Derived balances.
///
/// A balance is `openingBalance + sum(live records)`, computed on demand and
/// **never stored**. That single choice removes the class of bug that produced
/// the old app's worst failure, where a stored `account.balance` and the
/// transactions behind it were two sources of truth that drifted apart.
///
/// It also makes sync tractable. An append-only ledger merges by union; two
/// devices that each add an entry converge. Two devices that each adjust a
/// stored total lose one adjustment, silently. See
/// `docs/specs/04-SYNC-READINESS.md` class 3.
library;

import '../value_objects/local_date.dart';
import '../value_objects/money.dart';
import 'category_flow.dart';
import 'debt_repayment.dart';
import 'ledger_record.dart';
import 'savings_contribution.dart';

/// An account's opening position.
final class AccountOpening {
  const AccountOpening({required this.accountId, required this.openingBalance});

  final String accountId;

  /// What the account held before any recorded transaction. Set once when the
  /// account is created; it is not a running total.
  final Money openingBalance;

  Currency get currency => openingBalance.currency;
}

/// A running balance at one point in a statement.
final class LedgerLine {
  const LedgerLine({
    required this.date,
    required this.change,
    required this.balance,
    required this.recordId,
    this.description,
  });

  final LocalDate date;
  final Money change;

  /// The account balance immediately after this line.
  final Money balance;

  final String recordId;
  final String? description;

  @override
  String toString() =>
      'LedgerLine($date ${change.format()} -> ${balance.format()})';
}

/// Which kind of record produced a movement.
enum LedgerRecordKind { entry, transfer, contribution, repayment }

/// One movement on one account, whatever record produced it.
final class AccountMovement {
  const AccountMovement({
    required this.date,
    required this.change,
    required this.recordId,
    required this.kind,
    required this.record,
    this.note,
    this.categoryId,
  });

  final LocalDate date;

  /// The effect on the account: positive adds to the balance.
  final Money change;
  final String recordId;
  final LedgerRecordKind kind;
  final String? note;

  /// Only for [LedgerRecordKind.entry].
  final String? categoryId;

  /// The underlying record, for its lifecycle.
  final LedgerLifecycle record;

  /// Whether the record counts toward balances.
  bool get isLive => record.countsTowardBalance;
}

/// Everything that has happened to a set of accounts.
///
/// Four kinds of record move money (`docs/specs/04-SYNC-READINESS.md`
/// section 6.1): transactions ([LedgerEntry]), [Transfer]s,
/// [SavingsContribution]s and [DebtRepayment]s. A balance is the opening
/// balance plus the sum of the effects of the live ones, and **nothing
/// depends on the order the records are given in**: the fold is integer
/// addition, which is commutative and exact.
///
/// A repayment's effect on an account depends on which way its debt went, so a
/// repayment that names an account needs its [Debt] in [debts]; the
/// constructor refuses to build a ledger that would otherwise have to guess.
final class Ledger {
  Ledger({
    required Iterable<AccountOpening> accounts,
    Iterable<LedgerEntry> entries = const [],
    Iterable<Transfer> transfers = const [],
    Iterable<SavingsContribution> contributions = const [],
    Iterable<DebtRepayment> repayments = const [],
    Iterable<Debt> debts = const [],
  }) : _openings = {for (final a in accounts) a.accountId: a},
       _entries = List.unmodifiable(entries),
       _transfers = List.unmodifiable(transfers),
       _contributions = List.unmodifiable(contributions),
       _repayments = List.unmodifiable(repayments),
       _debts = {for (final d in debts) d.id: d} {
    for (final r in _repayments) {
      if (r.accountId != null && !_debts.containsKey(r.debtId)) {
        throw ArgumentError.value(
          r.debtId,
          'debts',
          'repayment ${r.id} moves account ${r.accountId} but its debt is '
              'unknown, so the direction of the money cannot be known',
        );
      }
    }
  }

  final Map<String, AccountOpening> _openings;
  final List<LedgerEntry> _entries;
  final List<Transfer> _transfers;
  final List<SavingsContribution> _contributions;
  final List<DebtRepayment> _repayments;
  final Map<String, Debt> _debts;

  /// Every contribution, including voided and superseded ones.
  List<SavingsContribution> get allContributions => _contributions;

  /// Every repayment, including voided and superseded ones.
  List<DebtRepayment> get allRepayments => _repayments;

  /// Contributions that count.
  List<SavingsContribution> get liveContributions => _contributions
      .where((c) => c.countsTowardBalance)
      .toList(growable: false);

  /// Repayments that count.
  List<DebtRepayment> get liveRepayments =>
      _repayments.where((r) => r.countsTowardBalance).toList(growable: false);

  /// Live contributions to one goal.
  List<SavingsContribution> contributionsFor(String goalId) => _contributions
      .where((c) => c.goalId == goalId && c.countsTowardBalance)
      .toList(growable: false);

  /// Live repayments against one debt.
  List<DebtRepayment> repaymentsFor(String debtId) => _repayments
      .where((r) => r.debtId == debtId && r.countsTowardBalance)
      .toList(growable: false);

  /// Every effect on [accountId], in no particular order.
  ///
  /// Live records only unless [includeExcluded], which also returns the
  /// superseded and voided ones (see [AccountMovement.isLive]) for the
  /// statement audit view. An excluded record's [AccountMovement.change] is
  /// what it would have contributed had it counted.
  List<AccountMovement> movementsOf(
    String accountId, {
    bool includeExcluded = false,
  }) {
    final opening = _openings[accountId];
    if (opening == null) {
      throw ArgumentError.value(accountId, 'accountId', 'unknown account');
    }
    final currency = opening.currency;
    final out = <AccountMovement>[];
    bool keep(LedgerLifecycle r) => includeExcluded || r.countsTowardBalance;

    for (final e in _entries) {
      if (!keep(e) || e.accountId != accountId) continue;
      out.add(
        AccountMovement(
          date: e.date,
          change: e.signedAmount,
          recordId: e.id,
          kind: LedgerRecordKind.entry,
          note: e.description,
          categoryId: e.categoryId,
          record: e,
        ),
      );
    }
    for (final t in _transfers) {
      if (!keep(t)) continue;
      final effect = t.effectOn(accountId, currency);
      if (effect.isZero) continue;
      out.add(
        AccountMovement(
          date: t.date,
          change: effect,
          recordId: t.id,
          kind: LedgerRecordKind.transfer,
          note: t.description,
          record: t,
        ),
      );
    }
    for (final c in _contributions) {
      if (!keep(c) || c.accountId != accountId) continue;
      out.add(
        AccountMovement(
          date: c.date,
          change: c.accountEffect,
          recordId: c.id,
          kind: LedgerRecordKind.contribution,
          note: c.note,
          record: c,
        ),
      );
    }
    for (final r in _repayments) {
      if (!keep(r) || r.accountId != accountId) continue;
      out.add(
        AccountMovement(
          date: r.date,
          change: r.accountEffect(_debts[r.debtId]!.direction),
          recordId: r.id,
          kind: LedgerRecordKind.repayment,
          note: r.note,
          record: r,
        ),
      );
    }
    return out;
  }

  List<AccountMovement> _movements(String accountId, Currency currency) =>
      movementsOf(accountId);

  /// Every entry, including voided and superseded ones. The audit view.
  List<LedgerEntry> get allEntries => _entries;

  /// Every transfer, including voided and superseded ones.
  List<Transfer> get allTransfers => _transfers;

  /// The ids of the accounts this ledger knows, in the order given.
  List<String> get accountIds => List.unmodifiable(_openings.keys);

  /// The opening position of [accountId], or null if unknown.
  AccountOpening? openingOf(String accountId) => _openings[accountId];

  /// Entries that count toward balances: not voided, not superseded.
  List<LedgerEntry> get liveEntries =>
      _entries.where((e) => e.countsTowardBalance).toList(growable: false);

  /// Transfers that count toward balances.
  List<Transfer> get liveTransfers =>
      _transfers.where((t) => t.countsTowardBalance).toList(growable: false);

  /// Records excluded from totals but retained for inspection.
  ///
  /// This is what a statement's audit view shows. A balance that disagrees
  /// with a real bank statement is traced by looking here.
  List<LedgerEntry> get excludedEntries =>
      _entries.where((e) => !e.countsTowardBalance).toList(growable: false);

  /// The balance of [accountId] as of now.
  ///
  /// Throws if the account is unknown, rather than returning zero. A silent
  /// zero balance is worse than an error: it looks like a real answer.
  Money balanceOf(String accountId) {
    final opening = _openings[accountId];
    if (opening == null) {
      throw ArgumentError.value(
        accountId,
        'accountId',
        'unknown account. A balance for an account that does not exist would '
            'render as a plausible zero, which is worse than failing',
      );
    }

    var balance = opening.openingBalance;
    for (final m in _movements(accountId, opening.currency)) {
      balance += m.change;
    }
    return balance;
  }

  /// The balance of [accountId] at the end of [asOf].
  Money balanceAsOf(String accountId, LocalDate asOf) {
    final opening = _openings[accountId];
    if (opening == null) {
      throw ArgumentError.value(accountId, 'accountId', 'unknown account');
    }

    var balance = opening.openingBalance;
    for (final m in _movements(accountId, opening.currency)) {
      if (m.date > asOf) continue;
      balance += m.change;
    }
    return balance;
  }

  /// The total across every account, for a net-worth figure.
  ///
  /// Requires every account to share [currency]; mixing currencies in one
  /// total needs an exchange rate, and there is no implicit one.
  Money netWorth(Currency currency) {
    var total = Money.zero(currency);
    for (final accountId in _openings.keys) {
      final balance = balanceOf(accountId);
      if (balance.currency != currency) {
        throw ArgumentError(
          'Account $accountId is in ${balance.currency.code}, not '
          '${currency.code}. Convert explicitly before totalling.',
        );
      }
      total += balance;
    }
    return total;
  }

  /// A statement for [accountId] over [from]..[to], with a running balance.
  ///
  /// Lines are ordered by date. The opening figure is the balance at the end
  /// of the day before [from], so the statement reconciles.
  ({Money opening, List<LedgerLine> lines, Money closing}) statement(
    String accountId, {
    required LocalDate from,
    required LocalDate to,
  }) {
    final account = _openings[accountId];
    if (account == null) {
      throw ArgumentError.value(accountId, 'accountId', 'unknown account');
    }

    final currency = account.currency;
    final opening = balanceAsOf(accountId, from.addDays(-1));

    final movements = [
      for (final m in _movements(accountId, currency))
        if (m.date >= from && m.date <= to) m,
    ];

    movements.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.recordId.compareTo(b.recordId);
    });

    var running = opening;
    final lines = <LedgerLine>[];
    for (final movement in movements) {
      running += movement.change;
      lines.add(
        LedgerLine(
          date: movement.date,
          change: movement.change,
          balance: running,
          recordId: movement.recordId,
          description: movement.note,
        ),
      );
    }

    return (
      opening: opening,
      lines: List.unmodifiable(lines),
      closing: running,
    );
  }

  /// Total spent per category over [from]..[to].
  ///
  /// Only live records, refunds netting off (see [CategoryFlow]). Uncategorised
  /// spending is keyed by the empty string rather than dropped, so the totals
  /// still add up.
  Map<String, Money> spendByCategory(
    LocalDate from,
    LocalDate to,
    Currency currency,
  ) {
    final totals = <String, Money>{};
    for (final entry in _entries) {
      if (entry.date < from || entry.date > to) continue;
      // CategoryFlow nets refunds and ignores voided or superseded records,
      // the same rule budgets and analytics use.
      final spend = CategoryFlow.spending(entry);
      if (spend.isZero) continue;

      final key = entry.categoryId ?? '';
      totals[key] = (totals[key] ?? Money.zero(currency)) + spend;
    }
    return Map.unmodifiable(totals);
  }

  /// Income and expense totals over [from]..[to].
  ({Money income, Money expense, Money net}) totals(
    LocalDate from,
    LocalDate to,
    Currency currency,
  ) {
    var income = Money.zero(currency);
    var expense = Money.zero(currency);

    for (final entry in _entries) {
      if (entry.date < from || entry.date > to) continue;
      income += CategoryFlow.income(entry);
      expense += CategoryFlow.spending(entry);
    }

    return (income: income, expense: expense, net: income - expense);
  }

  /// Follows a correction chain from [id] to the record that currently counts.
  ///
  /// Returns null if every version was voided.
  LedgerEntry? currentVersionOf(String id) {
    var entry = _entryById(id);
    final seen = <String>{};

    while (entry != null && entry.isSuperseded) {
      if (!seen.add(entry.id)) {
        throw StateError('Correction chain loops at ${entry.id}');
      }
      entry = _entryById(entry.supersededById!);
    }

    if (entry == null || entry.isVoided) return null;
    return entry;
  }

  /// Every version of a record, oldest first.
  ///
  /// This is the history a corrected row exposes, so a user who edits an
  /// amount can see the original was kept rather than destroyed.
  List<LedgerEntry> historyOf(String id) {
    var entry = _entryById(id);
    if (entry == null) return const [];

    // Walk back to the original.
    final seen = <String>{};
    while (entry!.isCorrection) {
      if (!seen.add(entry.id)) break;
      final previous = _entryById(entry.supersedesId!);
      if (previous == null) break;
      entry = previous;
    }

    // Then forward, collecting.
    final chain = <LedgerEntry>[entry];
    seen.clear();
    while (entry!.isSuperseded) {
      if (!seen.add(entry.id)) break;
      final next = _entryById(entry.supersededById!);
      if (next == null) break;
      chain.add(next);
      entry = next;
    }

    return List.unmodifiable(chain);
  }

  /// The live entry reversing [id], if one exists. A reversal that was itself
  /// voided, or replaced by a correction, does not count: the replacement
  /// (which keeps the link) is returned instead.
  LedgerEntry? reversalOf(String id) {
    for (final entry in _entries) {
      if (entry.reversesId == id && entry.countsTowardBalance) return entry;
    }
    return null;
  }

  /// Net worth per currency. There is no conversion between currencies, so
  /// the dashboard groups by currency first (decision D-17).
  Map<Currency, Money> netWorthByCurrency() {
    final totals = <Currency, Money>{};
    for (final accountId in _openings.keys) {
      final balance = balanceOf(accountId);
      final currency = balance.currency;
      totals[currency] = (totals[currency] ?? Money.zero(currency)) + balance;
    }
    return Map.unmodifiable(totals);
  }

  /// Whether [id] has been reversed.
  bool isReversed(String id) => reversalOf(id) != null;

  LedgerEntry? _entryById(String id) {
    for (final entry in _entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  /// Returns a new ledger with [records] applied, replacing any record that
  /// shares an id.
  ///
  /// Used to apply the pair a correction produces, or a void.
  Ledger apply({
    Iterable<LedgerEntry> entries = const [],
    Iterable<Transfer> transfers = const [],
    Iterable<SavingsContribution> contributions = const [],
    Iterable<DebtRepayment> repayments = const [],
    Iterable<Debt> debts = const [],
  }) {
    final entryById = {for (final e in _entries) e.id: e};
    for (final entry in entries) {
      entryById[entry.id] = entry;
    }

    final transferById = {for (final t in _transfers) t.id: t};
    for (final transfer in transfers) {
      transferById[transfer.id] = transfer;
    }

    final contributionById = {for (final c in _contributions) c.id: c};
    for (final c in contributions) {
      contributionById[c.id] = c;
    }

    final repaymentById = {for (final r in _repayments) r.id: r};
    for (final r in repayments) {
      repaymentById[r.id] = r;
    }

    final debtById = {..._debts};
    for (final d in debts) {
      debtById[d.id] = d;
    }

    return Ledger(
      accounts: _openings.values,
      entries: entryById.values,
      transfers: transferById.values,
      contributions: contributionById.values,
      repayments: repaymentById.values,
      debts: debtById.values,
    );
  }

  /// Every version of a transfer, oldest first.
  List<Transfer> historyOfTransfer(String id) => _chain(_transfers, id);

  /// Every version of a contribution, oldest first.
  List<SavingsContribution> historyOfContribution(String id) =>
      _chain(_contributions, id);

  /// Every version of a repayment, oldest first (S-66 history).
  List<DebtRepayment> historyOfRepayment(String id) => _chain(_repayments, id);

  /// The record currently standing for [id] after following its correction
  /// chain, or null if that version was voided.
  Transfer? currentTransferOf(String id) => _current(_transfers, id);

  SavingsContribution? currentContributionOf(String id) =>
      _current(_contributions, id);

  DebtRepayment? currentRepaymentOf(String id) => _current(_repayments, id);

  static List<T> _chain<T extends LedgerLifecycle>(List<T> all, String id) {
    final byId = {for (final r in all) r.id: r};
    var record = byId[id];
    if (record == null) return const [];
    final seen = <String>{};
    while (record!.isCorrection) {
      if (!seen.add(record.id)) break;
      final previous = byId[record.supersedesId!];
      if (previous == null) break;
      record = previous;
    }
    final chain = <T>[record];
    seen.clear();
    while (record!.isSuperseded) {
      if (!seen.add(record.id)) break;
      final next = byId[record.supersededById!];
      if (next == null) break;
      chain.add(next);
      record = next;
    }
    return List.unmodifiable(chain);
  }

  static T? _current<T extends LedgerLifecycle>(List<T> all, String id) {
    final byId = {for (final r in all) r.id: r};
    var record = byId[id];
    final seen = <String>{};
    while (record != null && record.isSuperseded) {
      if (!seen.add(record.id)) {
        throw StateError('Correction chain loops at ${record.id}');
      }
      record = byId[record.supersededById!];
    }
    if (record == null || record.isVoided) return null;
    return record;
  }
}
