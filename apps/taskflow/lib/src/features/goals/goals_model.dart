/// What the Goals screen shows (S-29), derived from goals, key results and
/// links on each read. Progress is never stored: it is the mean of the key
/// results' clamped fractions, computed by the repository's `GoalProgress`.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// A task, habit or project a goal is served by, resolved to a name. A link
/// whose target is deleted resolves to nothing and is left out.
final class GoalLinkItem {
  const GoalLinkItem({
    required this.type,
    required this.id,
    required this.name,
    this.done = false,
  });

  /// `task`, `habit` or `project`.
  final String type;
  final String id;
  final String name;

  /// A completed task or an archived or completed project reads as done.
  final bool done;
}

/// One goal with everything its card needs.
final class GoalCardModel {
  const GoalCardModel({
    required this.goal,
    required this.progress,
    required this.keyResults,
    required this.links,
  });

  final GoalRow goal;
  final GoalProgress progress;
  final List<KeyResultRow> keyResults;
  final List<GoalLinkItem> links;

  bool get isActive => goal.status == 'active';

  /// Progress as a whole percent, 0 to 100.
  int get percent => (progress.fraction * 100).round();

  int count(String type) => links.where((l) => l.type == type).length;

  List<GoalLinkItem> ofType(String type) => [
        for (final l in links)
          if (l.type == type) l
      ];
}

/// The goals of one quarter, and which other quarters have goals.
final class GoalsBoard {
  const GoalsBoard({
    required this.quarter,
    required this.goals,
    required this.otherQuarters,
  });

  final String quarter;
  final List<GoalCardModel> goals;

  /// Goals per other quarter, so an empty quarter can say that earlier ones
  /// have goals (SI S-29).
  final Map<String, int> otherQuarters;

  bool get isEmpty => goals.isEmpty;

  /// The latest earlier quarter that has goals, or null.
  String? get latestEarlier {
    final earlier = [
      for (final q in otherQuarters.keys)
        if (q.compareTo(quarter) < 0) q,
    ]..sort();
    return earlier.isEmpty ? null : earlier.last;
  }

  /// Every quarter the selector offers: two either side of [current], the
  /// shown one, and each quarter that has goals; sorted.
  List<String> selectorQuarters(String current) =>
      quarterOptions(current, {quarter, ...otherQuarters.keys});

  /// Reads the board of [quarter] through [resolve].
  static Future<GoalsBoard> load(
    GoalRepository repo,
    String quarter,
    Future<GoalLinkItem?> Function(GoalLinkRow link) resolve,
  ) async {
    final all = await repo.list();
    final other = <String, int>{};
    for (final g in all) {
      if (g.quarter != quarter) other[g.quarter] = (other[g.quarter] ?? 0) + 1;
    }
    final cards = <GoalCardModel>[];
    for (final g in all) {
      if (g.quarter != quarter) continue;
      cards.add(await loadCard(repo, g, resolve));
    }
    return GoalsBoard(quarter: quarter, goals: cards, otherQuarters: other);
  }

  /// One goal's card.
  static Future<GoalCardModel> loadCard(
    GoalRepository repo,
    GoalRow goal,
    Future<GoalLinkItem?> Function(GoalLinkRow link) resolve,
  ) async {
    final krs = await repo.keyResultsOf(goal.id);
    final links = <GoalLinkItem>[];
    for (final l in await repo.linksOf(goal.id)) {
      final item = await resolve(l);
      if (item != null) links.add(item);
    }
    return GoalCardModel(
      goal: goal,
      progress: GoalProgress.of(krs),
      keyResults: krs,
      links: links,
    );
  }
}

/// The quarter strings a selector offers: two before and two after [current],
/// plus [extra], sorted and without repeats.
List<String> quarterOptions(String current, Iterable<String> extra) {
  final out = <String>{...extra, current};
  var back = current;
  var forward = current;
  for (var i = 0; i < 2; i++) {
    back = previousQuarter(back);
    forward = nextQuarter(forward);
    out
      ..add(back)
      ..add(forward);
  }
  return out.toList()..sort();
}

/// The quarter before [quarter] (`2027-Q1` -> `2026-Q4`).
String previousQuarter(String quarter) {
  if (!isQuarter(quarter)) {
    throw ArgumentError.value(quarter, 'quarter', 'must be YYYY-Qn');
  }
  final year = int.parse(quarter.substring(0, 4));
  final n = int.parse(quarter.substring(6));
  return n == 1
      ? '${(year - 1).toString().padLeft(4, '0')}-Q4'
      : '${quarter.substring(0, 6)}${n - 1}';
}

/// The year of a `YYYY-Qn` string.
int quarterYear(String quarter) => int.parse(quarter.substring(0, 4));

/// The number (1 to 4) of a `YYYY-Qn` string.
int quarterNumber(String quarter) => int.parse(quarter.substring(6));

/// How much one tap of a key result's stepper changes it, from its target:
/// a target of 20 or less moves by 1, up to 100 by 5, up to 1000 by 10, and
/// beyond that by a hundredth of the target rounded to a power of ten.
double keyResultStep(double target) {
  if (target <= 20) return 1;
  if (target <= 100) return 5;
  if (target <= 1000) return 10;
  var step = 100.0;
  while (target / step > 100) {
    step *= 10;
  }
  return step;
}

/// A key result's fraction for display, 0 to 1 (the repository's rule).
double keyResultProgress(KeyResultRow kr) =>
    keyResultFraction(kr.currentValue, kr.targetValue);

/// Whether the weekly check-in banner is due: it is the current quarter, there
/// is an active goal with a key result to update, and the last check-in was
/// not in the week of [today] (Monday to Sunday).
bool checkInDue({
  required LocalDate today,
  required LocalDate? lastCheckIn,
  required bool isCurrentQuarter,
  required Iterable<GoalCardModel> goals,
}) {
  if (!isCurrentQuarter) return false;
  if (!goals.any((g) => g.isActive && g.keyResults.isNotEmpty)) return false;
  final monday = today.addDays(1 - today.weekday);
  return lastCheckIn == null || lastCheckIn < monday;
}
