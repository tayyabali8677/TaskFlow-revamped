/// Derived progress of a savings goal. Nothing here is stored.
library;

import '../value_objects/local_date.dart';
import '../value_objects/money.dart';
import 'savings_contribution.dart';

/// A savings goal's facts. The saved amount is not one of them.
final class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.target,
    this.targetDate,
  });

  final String id;
  final String name;
  final Money target;
  final LocalDate? targetDate;
}

/// Where a goal stands on a given day.
final class SavingsProgress {
  const SavingsProgress._({
    required this.goal,
    required this.saved,
    required this.remaining,
    required this.percent,
    required this.isAchieved,
    required this.isOverWithdrawn,
    required this.daysRemaining,
    required this.monthsRemaining,
    required this.requiredMonthly,
    required this.isOverdue,
  });

  /// Computes progress from [contributions] (those for other goals, voided
  /// or superseded are ignored) as of [today].
  ///
  /// Rules:
  ///
  /// - `saved` = sum of live contributions minus live withdrawals.
  /// - `remaining` = target - saved, never below zero.
  /// - `percent` = saved / target, rounded **down** to a whole percent, so a
  ///   goal never reads 100% before it is reached. Not capped: 120 means
  ///   overshoot. Negative saved reads 0.
  /// - `daysRemaining` = days from [today] to the target date (negative when
  ///   past); null without a target date.
  /// - `monthsRemaining` = whole calendar months from [today] to the target
  ///   date, plus one if there are days left over (so 1 January to 15 March
  ///   is 3). Zero when the target date is today or past.
  /// - `requiredMonthly` = remaining / monthsRemaining **rounded up**
  ///   ([RoundingMode.ceil]), so paying it every month is always enough to
  ///   reach the target. With no months left it is the whole remaining
  ///   amount, due now. Null when achieved or when there is no target date.
  factory SavingsProgress.of(
    SavingsGoal goal,
    Iterable<SavingsContribution> contributions,
    LocalDate today,
  ) {
    final currency = goal.target.currency;
    var saved = Money.zero(currency);
    for (final c in contributions) {
      if (c.goalId != goal.id || !c.countsTowardBalance) continue;
      saved += c.goalEffect;
    }

    final target = goal.target;
    final achieved = target.isPositive && saved >= target;
    final remaining = saved >= target ? Money.zero(currency) : target - saved;
    final percent = !target.isPositive || saved.isNegative
        ? 0
        : saved.percentOf(target, mode: RoundingMode.towardZero);

    final date = goal.targetDate;
    int? days;
    var months = 0;
    Money? monthly;
    var overdue = false;
    if (date != null) {
      days = today.daysUntil(date);
      overdue = days < 0 && !achieved;
      months = _monthsBetween(today, date);
      if (!achieved) {
        monthly = months == 0
            ? remaining
            : remaining.multiplyRatio(1, months, mode: RoundingMode.ceil);
      }
    }

    return SavingsProgress._(
      goal: goal,
      saved: saved,
      remaining: remaining,
      percent: percent,
      isAchieved: achieved,
      isOverWithdrawn: saved.isNegative,
      daysRemaining: days,
      monthsRemaining: months,
      requiredMonthly: monthly,
      isOverdue: overdue,
    );
  }

  final SavingsGoal goal;
  final Money saved;
  final Money remaining;
  final int percent;
  final bool isAchieved;

  /// More was withdrawn than contributed: a data problem the UI should flag
  /// rather than render as a negative goal.
  final bool isOverWithdrawn;
  final int? daysRemaining;
  final int monthsRemaining;
  final Money? requiredMonthly;
  final bool isOverdue;

  /// For a progress bar: [percent] limited to 0..100.
  int get barPercent => percent > 100 ? 100 : percent;

  static int _monthsBetween(LocalDate from, LocalDate to) {
    if (to <= from) return 0;
    var whole = 0;
    while (from.addMonths(whole + 1) <= to) {
      whole++;
    }
    return from.addMonths(whole) < to ? whole + 1 : whole;
  }
}
