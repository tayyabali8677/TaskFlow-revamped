/// Savings goals as the screens read them: each goal with its derived
/// progress. What is saved is the sum of the live contributions of the ledger
/// (`SavingsProgress`), never a stored figure.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// A goal row with its derived progress.
final class GoalItem {
  const GoalItem({required this.row, required this.progress});

  final SavingsGoalRow row;
  final SavingsProgress progress;

  String get id => row.id;
  bool get archived => row.archived;

  /// The person marked it achieved (reaching the target does not).
  bool get markedAchieved => row.achievedAt != null;
  Money get target => Money(row.targetMinor, row.currency);
  Currency get currency => row.currency;

  /// Open: not archived and not marked achieved.
  bool get isActive => !archived && !markedAchieved;
}

/// The domain goal of a stored row.
SavingsGoal domainGoal(SavingsGoalRow r) => SavingsGoal(
      id: r.id,
      name: r.name,
      target: Money(r.targetMinor, r.currency),
      targetDate: r.targetDate,
    );

/// Every goal with its progress as of [today], in the stored order.
List<GoalItem> buildGoalItems({
  required List<SavingsGoalRow> goals,
  required Ledger ledger,
  required LocalDate today,
}) {
  final all = ledger.allContributions;
  return [
    for (final g in goals)
      GoalItem(
        row: g,
        progress: SavingsProgress.of(domainGoal(g), all, today),
      ),
  ];
}

/// Which goals the screen lists.
enum GoalFilter { open, achieved, archived, all }

/// [items] narrowed by [filter]. Archived goals appear only under
/// [GoalFilter.archived] and [GoalFilter.all]; a goal the person marked
/// achieved leaves "open".
List<GoalItem> filterGoals(Iterable<GoalItem> items, GoalFilter filter) => [
      for (final i in items)
        if (switch (filter) {
          GoalFilter.open => i.isActive,
          GoalFilter.achieved => !i.archived && i.markedAchieved,
          GoalFilter.archived => i.archived,
          GoalFilter.all => true,
        })
          i,
    ];

/// The change a contribution makes to the account it names: money leaves the
/// account on a contribution and comes back on a withdrawal.
Money accountChangeOf(ContributionKind kind, Money amount) =>
    kind == ContributionKind.contribution ? -amount : amount;

/// The change a contribution makes to what is saved toward the goal.
Money goalChangeOf(ContributionKind kind, Money amount) =>
    kind == ContributionKind.contribution ? amount : -amount;

/// What a contribution, withdrawal or correction would do, shown before it is
/// saved so both sides are confirmed: the account and the goal.
final class ContributionPreview {
  const ContributionPreview({
    required this.kind,
    required this.amount,
    required this.goalAfter,
    this.accountChange,
    this.accountAfter,
  });

  final ContributionKind kind;
  final Money amount;

  /// Null when no account is named: only the goal changes.
  final Money? accountChange;
  final Money? accountAfter;
  final Money goalAfter;

  Money get goalChange => goalChangeOf(kind, amount);

  /// The account ends below zero (allowed, warned about: decision D-15).
  bool get belowZero => accountAfter?.isNegative ?? false;

  /// A withdrawal takes out more than the goal holds (allowed: decision (h);
  /// the account is credited in full).
  bool get overWithdraws => goalAfter.isNegative;
}

/// The preview of [kind] [amount]. [savedBefore] and [accountBalanceBefore]
/// are the figures without the record being corrected, if any (so a
/// correction previews the new total, not the old one twice). A null
/// [accountBalanceBefore] means no account is named.
ContributionPreview previewContribution({
  required ContributionKind kind,
  required Money amount,
  required Money savedBefore,
  Money? accountBalanceBefore,
}) {
  final change =
      accountBalanceBefore == null ? null : accountChangeOf(kind, amount);
  return ContributionPreview(
    kind: kind,
    amount: amount,
    goalAfter: savedBefore + goalChangeOf(kind, amount),
    accountChange: change,
    accountAfter: change == null ? null : accountBalanceBefore! + change,
  );
}

/// One row of a goal's history, with what the screen marks on it.
final class ContributionItem {
  const ContributionItem({
    required this.row,
    required this.accountName,
    required this.isReversal,
    required this.isReversed,
    required this.isCorrection,
  });

  final SavingsContributionRow row;
  final String? accountName;

  /// It undoes another row (a transfer that bounced).
  final bool isReversal;

  /// Another live row undoes it.
  final bool isReversed;

  /// It replaces an earlier version.
  final bool isCorrection;

  ContributionKind get kind =>
      ContributionKind.values.firstWhere((k) => k.dbValue == row.kind);
  Money get amount => Money(row.amountMinor, row.currency);
}

/// Decorates [rows] (the ones that count, newest first) with their marks.
List<ContributionItem> buildContributionItems({
  required List<SavingsContributionRow> rows,
  required Map<String, String> accountNames,
}) {
  final reversed = {
    for (final r in rows)
      if (r.reversesId != null) r.reversesId!,
  };
  return [
    for (final r in rows)
      ContributionItem(
        row: r,
        accountName: r.accountId == null ? null : accountNames[r.accountId],
        isReversal: r.reversesId != null,
        isReversed: reversed.contains(r.id),
        isCorrection: r.supersedesId != null,
      ),
  ];
}
