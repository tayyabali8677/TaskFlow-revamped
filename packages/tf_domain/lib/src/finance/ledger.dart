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
import 'ledger_record.dart';

/// An account's opening position.
final class AccountOpening {
  const AccountOpening({
    required this.accountId,
    required this.openingBalance,
  });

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

/// Everything that has happened to a set of accounts.
final class Ledger {
  Ledger({
    required Iterable<AccountOpening> accounts,
    Iterable<LedgerEntry> entries = const [],
    Iterable<Transfer> transfers = const [],
  })  : _openings = {for (final a in accounts) a.accountId: a},
        _entries = List.unmodifiable(entries),
        _transfers = List.unmodifiable(transfers);

  final Map<String, AccountOpening> _openings;
  final List<LedgerEntry> _entries;
  final List<Transfer> _transfers;

  /// Every entry, including voided and superseded ones. The audit view.
  List<LedgerEntry> get allEntries => _entries;

  /// Every transfer, including voided and superseded ones.
  List<Transfer> get allTransfers => _transfers;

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

    final currency = opening.currency;
    var balance = opening.openingBalance;

    for (final entry in _entries) {
      if (!entry.countsTowardBalance) continue;
      if (entry.accountId != accountId) continue;
      balance += entry.signedAmount;
    }

    for (final transfer in _transfers) {
      if (!transfer.countsTowardBalance) continue;
      balance += transfer.effectOn(accountId, currency);
    }

    return balance;
  }

  /// The balance of [accountId] at the end of [asOf].
  Money balanceAsOf(String accountId, LocalDate asOf) {
    final opening = _openings[accountId];
    if (opening == null) {
      throw ArgumentError.value(accountId, 'accountId', 'unknown account');
    }

    final currency = opening.currency;
    var balance = opening.openingBalance;

    for (final entry in _entries) {
      if (!entry.countsTowardBalance) continue;
      if (entry.accountId != accountId) continue;
      if (entry.date > asOf) continue;
      balance += entry.signedAmount;
    }

    for (final transfer in _transfers) {
      if (!transfer.countsTowardBalance) continue;
      if (transfer.date > asOf) continue;
      balance += transfer.effectOn(accountId, currency);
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

    final movements =
        <({LocalDate date, Money change, String id, String? note})>[];

    for (final entry in _entries) {
      if (!entry.countsTowardBalance) continue;
      if (entry.accountId != accountId) continue;
      if (entry.date < from || entry.date > to) continue;
      movements.add((
        date: entry.date,
        change: entry.signedAmount,
        id: entry.id,
        note: entry.description,
      ));
    }

    for (final transfer in _transfers) {
      if (!transfer.countsTowardBalance) continue;
      if (transfer.date < from || transfer.date > to) continue;
      final effect = transfer.effectOn(accountId, currency);
      if (effect.isZero) continue;
      movements.add((
        date: transfer.date,
        change: effect,
        id: transfer.id,
        note: transfer.description,
      ));
    }

    movements.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });

    var running = opening;
    final lines = <LedgerLine>[];
    for (final movement in movements) {
      running += movement.change;
      lines.add(LedgerLine(
        date: movement.date,
        change: movement.change,
        balance: running,
        recordId: movement.id,
        description: movement.note,
      ));
    }

    return (
      opening: opening,
      lines: List.unmodifiable(lines),
      closing: running
    );
  }

  /// Total spent per category over [from]..[to].
  ///
  /// Only expenses, only live records. Uncategorised spending is keyed by the
  /// empty string rather than dropped, so the totals still add up.
  Map<String, Money> spendByCategory(
    LocalDate from,
    LocalDate to,
    Currency currency,
  ) {
    final totals = <String, Money>{};
    for (final entry in _entries) {
      if (!entry.countsTowardBalance) continue;
      if (entry.type != EntryType.expense) continue;
      if (entry.date < from || entry.date > to) continue;

      final key = entry.categoryId ?? '';
      totals[key] = (totals[key] ?? Money.zero(currency)) + entry.amount;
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
      if (!entry.countsTowardBalance) continue;
      if (entry.date < from || entry.date > to) continue;
      if (entry.type == EntryType.income) {
        income += entry.amount;
      } else {
        expense += entry.amount;
      }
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

  /// The entry reversing [id], if one exists.
  LedgerEntry? reversalOf(String id) {
    for (final entry in _entries) {
      if (entry.reversesId == id) return entry;
    }
    return null;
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
  }) {
    final entryById = {for (final e in _entries) e.id: e};
    for (final entry in entries) {
      entryById[entry.id] = entry;
    }

    final transferById = {for (final t in _transfers) t.id: t};
    for (final transfer in transfers) {
      transferById[transfer.id] = transfer;
    }

    return Ledger(
      accounts: _openings.values,
      entries: entryById.values,
      transfers: transferById.values,
    );
  }
}
