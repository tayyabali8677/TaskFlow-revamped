/// Monthly statements (S-68) and the audit view.
///
/// A statement for a past month must be traceable against a real bank
/// statement months later. Two bases are offered, and the rule for each is
/// exact:
///
/// ### `current` (default)
///
/// The rows that count **now** (neither voided nor superseded) and whose date
/// is in the month. This is the same set `Ledger.statement` uses, so the
/// closing balance equals `Ledger.balanceAsOf(account, month end)`. A row that
/// replaced an earlier one is flagged [StatementLine.isCorrection] (the
/// "edited" indicator); its earlier versions, and voided rows, are listed in
/// [Statement.audit] instead of the lines.
///
/// ### `asRecorded` (pass `asOfRecorded`)
///
/// The statement as it would have read at the instant `asOfRecorded` (unix
/// milliseconds), for example the end of that month. A row is included when
///
/// 1. it was recorded at or before that instant (`recordedAt[id]`, a missing
///    id counts as recorded from the beginning), and
/// 2. it was not voided at or before that instant (`voidedAt`), and
/// 3. it was not superseded by a row recorded at or before that instant.
///
/// Rows still included but corrected afterwards carry
/// [StatementLine.correctedLater] and the id of the row that replaced them;
/// rows still included but voided afterwards carry [StatementLine.voidedLater].
/// So a discrepancy against the bank's statement for that month is always
/// explained by a flagged line or an audit entry.
///
/// In both bases the opening balance is the account's opening balance plus
/// every included row dated before the month, so lines, opening and closing
/// always reconcile.
library;

import '../sync/uuid.dart';
import '../value_objects/local_date.dart';
import '../value_objects/local_month.dart';
import '../value_objects/money.dart';
import 'category_flow.dart';
import 'ledger.dart';
import 'ledger_record.dart';

enum AuditReason {
  /// Replaced by a later correction.
  superseded,

  /// Marked void.
  voided,

  /// Recorded after the as-recorded instant (as-recorded basis only).
  recordedLater,
}

/// One line of a statement.
final class StatementLine {
  const StatementLine({
    required this.date,
    required this.change,
    required this.balance,
    required this.recordId,
    required this.kind,
    this.note,
    this.categoryId,
    this.isCorrection = false,
    this.isReversal = false,
    this.correctedLater = false,
    this.voidedLater = false,
    this.supersededById,
  });

  final LocalDate date;
  final Money change;

  /// The account balance after this line.
  final Money balance;
  final String recordId;
  final LedgerRecordKind kind;
  final String? note;
  final String? categoryId;

  /// This row replaced an earlier one (show the "edited" indicator).
  final bool isCorrection;

  /// This row reverses another.
  final bool isReversal;

  /// As-recorded basis: a correction was recorded after the instant.
  final bool correctedLater;

  /// As-recorded basis: the row was voided after the instant.
  final bool voidedLater;

  /// The row that replaced this one, when [correctedLater].
  final String? supersededById;
}

/// A row left out of a statement, with why.
final class AuditLine {
  const AuditLine({
    required this.recordId,
    required this.kind,
    required this.date,
    required this.change,
    required this.reason,
    this.note,
    this.supersededById,
    this.voidReason,
    this.voidedAt,
  });

  final String recordId;
  final LedgerRecordKind kind;
  final LocalDate date;

  /// What the row would have added to the account had it counted.
  final Money change;
  final AuditReason reason;
  final String? note;
  final String? supersededById;
  final String? voidReason;
  final int? voidedAt;
}

final class Statement {
  const Statement({
    required this.accountId,
    required this.month,
    required this.opening,
    required this.lines,
    required this.closing,
    required this.moneyIn,
    required this.moneyOut,
    required this.expenseByCategory,
    required this.incomeByCategory,
    required this.audit,
    this.asOfRecorded,
  });

  final String accountId;
  final LocalMonth month;
  final Money opening;
  final List<StatementLine> lines;
  final Money closing;

  /// Sum of the positive line changes.
  final Money moneyIn;

  /// Sum of the negative line changes, as a positive magnitude.
  final Money moneyOut;

  /// Net spending per category from the transactions on this statement
  /// (refunds net off). Uncategorised is keyed by the empty string.
  final Map<String, Money> expenseByCategory;

  /// Net income per category.
  final Map<String, Money> incomeByCategory;

  /// Rows dated in the month that were left out, with the reason.
  final List<AuditLine> audit;

  /// Non-null for an as-recorded statement.
  final int? asOfRecorded;

  bool get isAsRecorded => asOfRecorded != null;

  bool get hasLaterCorrections =>
      lines.any((l) => l.correctedLater || l.voidedLater);
}

/// One account's month set against the month before it (S-68 "compare
/// months"), on one basis. Both statements are built the same way, so every
/// difference is the difference of two reconciled statements.
final class StatementComparison {
  const StatementComparison({required this.before, required this.after});

  /// The month before [after].
  final Statement before;
  final Statement after;

  Money get closingChange => after.closing - before.closing;
  Money get moneyInChange => after.moneyIn - before.moneyIn;
  Money get moneyOutChange => after.moneyOut - before.moneyOut;

  /// Spending per category in both months, biggest change first (ties by
  /// id); a category with spending in either month is listed.
  List<({String categoryId, Money before, Money after})> get categories {
    final zero = Money.zero(after.opening.currency);
    final ids = {
      ...before.expenseByCategory.keys,
      ...after.expenseByCategory.keys,
    };
    final out = [
      for (final id in ids)
        (
          categoryId: id,
          before: before.expenseByCategory[id] ?? zero,
          after: after.expenseByCategory[id] ?? zero,
        ),
    ]..sort((x, y) {
        final byDelta =
            (y.after - y.before).abs.compareTo((x.after - x.before).abs);
        return byDelta != 0 ? byDelta : x.categoryId.compareTo(y.categoryId);
      });
    return out;
  }
}

/// One account's month in brief, for the "totals by account" view.
final class AccountMonthTotals {
  const AccountMonthTotals({
    required this.accountId,
    required this.opening,
    required this.closing,
    required this.moneyIn,
    required this.moneyOut,
  });

  final String accountId;
  final Money opening;
  final Money closing;
  final Money moneyIn;
  final Money moneyOut;
}

abstract final class StatementBuilder {
  /// Builds the statement of [accountId] for [month]. See the library comment
  /// for the two bases.
  static Statement build(
    Ledger ledger, {
    required String accountId,
    required LocalMonth month,
    int? asOfRecorded,
    Map<String, int> recordedAt = const {},
  }) {
    final opening = ledger.openingOf(accountId);
    if (opening == null) {
      throw ArgumentError.value(accountId, 'accountId', 'unknown account');
    }
    final currency = opening.currency;

    int recorded(String id) => recordedAt[id] ?? 0;

    bool included(AccountMovement m) {
      final at = asOfRecorded;
      if (at == null) return m.isLive;
      if (recorded(m.recordId) > at) return false;
      final voided = m.record.voidedAt;
      if (voided != null && voided <= at) return false;
      final by = m.record.supersededById;
      if (by != null && recorded(by) <= at) return false;
      return true;
    }

    final all = ledger.movementsOf(accountId, includeExcluded: true);
    final start = month.start;
    var openingBalance = opening.openingBalance;
    final inMonth = <AccountMovement>[];
    final audit = <AuditLine>[];

    for (final m in all) {
      if (included(m)) {
        if (m.date < start) {
          openingBalance += m.change;
        } else if (m.date <= month.end) {
          inMonth.add(m);
        }
      } else if (month.contains(m.date)) {
        audit.add(_auditLine(m, recorded, asOfRecorded));
      }
    }

    inMonth.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.recordId.compareTo(b.recordId);
    });
    audit.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.recordId.compareTo(b.recordId);
    });

    var running = openingBalance;
    var moneyIn = Money.zero(currency);
    var moneyOut = Money.zero(currency);
    final expense = <String, Money>{};
    final income = <String, Money>{};
    final lines = <StatementLine>[];

    for (final m in inMonth) {
      running += m.change;
      if (m.change.isPositive) moneyIn += m.change;
      if (m.change.isNegative) moneyOut += m.change.abs;

      final record = m.record;
      final entry = record is LedgerEntry ? record : null;
      if (entry != null) {
        final key = entry.categoryId ?? '';
        final spend = CategoryFlow.spendingIgnoringLifecycle(entry);
        if (!spend.isZero) {
          expense[key] = (expense[key] ?? Money.zero(currency)) + spend;
        }
        final earned = CategoryFlow.incomeIgnoringLifecycle(entry);
        if (!earned.isZero) {
          income[key] = (income[key] ?? Money.zero(currency)) + earned;
        }
      }

      final later = asOfRecorded != null;
      lines.add(StatementLine(
        date: m.date,
        change: m.change,
        balance: running,
        recordId: m.recordId,
        kind: m.kind,
        note: m.note,
        categoryId: m.categoryId,
        isCorrection: record.isCorrection,
        isReversal: record.isReversal,
        correctedLater: later && record.isSuperseded,
        voidedLater: later && record.isVoided,
        supersededById: later ? record.supersededById : null,
      ));
    }

    return Statement(
      accountId: accountId,
      month: month,
      opening: openingBalance,
      lines: List.unmodifiable(lines),
      closing: running,
      moneyIn: moneyIn,
      moneyOut: moneyOut,
      expenseByCategory: Map.unmodifiable(expense),
      incomeByCategory: Map.unmodifiable(income),
      audit: List.unmodifiable(audit),
      asOfRecorded: asOfRecorded,
    );
  }

  /// [month] of [accountId] set against the month before, on the current
  /// basis, or, with [asOfRecorded], each month as recorded at the instant
  /// that function gives for it (its own month end), with [recordedAt].
  static StatementComparison compareWithPrevious(
    Ledger ledger, {
    required String accountId,
    required LocalMonth month,
    int Function(LocalMonth month)? asOfRecorded,
    Map<String, int> recordedAt = const {},
  }) {
    Statement of(LocalMonth m) => build(
          ledger,
          accountId: accountId,
          month: m,
          asOfRecorded: asOfRecorded?.call(m),
          recordedAt: recordedAt,
        );
    return StatementComparison(
      before: of(month.plusMonths(-1)),
      after: of(month),
    );
  }

  /// The last millisecond of [month] on the device's clock: the instant the
  /// as-recorded basis reads a month at (the statement as it stood when the
  /// month closed, in the zone the device is in now).
  static int monthEndMillis(LocalMonth month) =>
      DateTime(month.year, month.month + 1).millisecondsSinceEpoch - 1;

  /// When each record of [ledger] was recorded, for the as-recorded basis:
  /// the millisecond in its time-ordered (v7) id. Ledger rows are append-only
  /// and a correction is a new row with a new id, so the id's time is when
  /// that version was entered. A row whose id is not v7 (imported from the
  /// old app) is absent, which [build] reads as recorded from the beginning.
  static Map<String, int> recordedAtFromIds(Ledger ledger) {
    final out = <String, int>{};
    for (final account in ledger.accountIds) {
      for (final m in ledger.movementsOf(account, includeExcluded: true)) {
        final at = Uuid.v7Millis(m.recordId);
        if (at != null) out[m.recordId] = at;
      }
    }
    return out;
  }

  /// Opening, closing and movement for every account in [month], on the
  /// current basis. Accounts are in ledger order.
  static List<AccountMonthTotals> accountTotals(
    Ledger ledger,
    LocalMonth month,
  ) =>
      [
        for (final id in ledger.accountIds)
          () {
            final s = build(ledger, accountId: id, month: month);
            return AccountMonthTotals(
              accountId: id,
              opening: s.opening,
              closing: s.closing,
              moneyIn: s.moneyIn,
              moneyOut: s.moneyOut,
            );
          }(),
      ];

  static AuditLine _auditLine(
    AccountMovement m,
    int Function(String) recorded,
    int? asOf,
  ) {
    final record = m.record;
    final AuditReason reason;
    if (record.isVoided && (asOf == null || record.voidedAt! <= asOf)) {
      reason = AuditReason.voided;
    } else if (record.isSuperseded &&
        (asOf == null || recorded(record.supersededById!) <= asOf)) {
      reason = AuditReason.superseded;
    } else {
      reason = AuditReason.recordedLater;
    }
    return AuditLine(
      recordId: m.recordId,
      kind: m.kind,
      date: m.date,
      change: m.change,
      reason: reason,
      note: m.note,
      supersededById: record.supersededById,
      voidReason: record.voidReason,
      voidedAt: record.voidedAt,
    );
  }
}
