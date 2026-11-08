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
