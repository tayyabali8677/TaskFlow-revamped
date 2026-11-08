/// Streak calculation.
///
/// A streak is **derived, never stored**. The old app kept `habit.streak` and
/// `habit.longestStreak` as columns and updated them on completion, which
/// meant the number could disagree with the completions that produced it, and
/// a schema version existed purely to add an index so `orderBy('streak')`
/// would stop throwing. Sync makes stored counters worse still: two devices
/// each applying a delta to the same total silently lose one. See
/// `docs/specs/04-SYNC-READINESS.md` class 3.
///
/// ### The rule, stated once
///
/// Walk backwards from today through **scheduled days only**. For each:
///
/// - completed: count it, keep walking
/// - skipped: do not count it, but keep walking; a skip is a deliberate pause
/// - today, not yet done: do not count it, keep walking. The day is not over
/// - missed: spend a shield if one is left, otherwise stop
///
/// That single rule produces the old app's "the streak must start today or
/// yesterday" behaviour for a daily habit, and also behaves correctly for a
/// Monday/Wednesday/Friday habit on a Sunday, which the old rule did not.
library;

import '../value_objects/local_date.dart';
import 'habit_schedule.dart';

/// The outcome of a streak calculation.
final class StreakResult {
  const StreakResult({
    required this.current,
    required this.longest,
    required this.shieldsUsed,
    required this.isDueToday,
    required this.isCompletedToday,
    this.lastCompleted,
  });

  /// Consecutive scheduled days met, counting back from today.
  final int current;

  /// The best run in the habit's whole history.
  ///
  /// Computed **without** spending shields. Shields are a present-tense
  /// resource the user chooses to spend, not something that retroactively
  /// rewrites history. Skips are honoured, because a skip was a decision made
  /// at the time.
  final int longest;

  /// How many shields the current streak consumed.
  final int shieldsUsed;

  /// Whether the habit is scheduled for today.
  final bool isDueToday;

  final bool isCompletedToday;

  /// The most recent completion, on any day.
  final LocalDate? lastCompleted;

  /// Due today and not done yet, with a streak worth protecting.
  ///
  /// The "don't break your streak" prompt reads this. Whether to show it at
  /// 8pm or 9pm is presentation; the domain only says the streak is exposed.
  bool get isAtRisk => isDueToday && !isCompletedToday && current > 0;

  bool get hasStreak => current > 0;

  /// True when the current run is also the best ever.
  bool get isPersonalBest => current > 0 && current >= longest;

  @override
  bool operator ==(Object other) =>
      other is StreakResult &&
      other.current == current &&
      other.longest == longest &&
      other.shieldsUsed == shieldsUsed &&
      other.isDueToday == isDueToday &&
      other.isCompletedToday == isCompletedToday &&
      other.lastCompleted == lastCompleted;

  @override
  int get hashCode => Object.hash(
    current,
    longest,
    shieldsUsed,
    isDueToday,
    isCompletedToday,
    lastCompleted,
  );

  @override
  String toString() =>
      'StreakResult(current: $current, longest: $longest, '
      'shieldsUsed: $shieldsUsed)';
}

/// Computes streaks from completion history.
final class StreakCalculator {
  const StreakCalculator({
    required this.schedule,
    required this.completions,
    this.skips = const {},
    this.startedOn,
  });

  final HabitSchedule schedule;

  /// Days the habit was completed. A set, so duplicates cannot inflate a
  /// streak; the old implementation had to deduplicate defensively because
  /// nothing stopped two rows for the same day. The schema now enforces
  /// `UNIQUE(habit_id, date)`.
  final Set<LocalDate> completions;

  /// Days deliberately skipped. A skip pauses the streak without breaking it.
  final Set<LocalDate> skips;

  /// When the habit began. Nothing before this counts as a miss, so a habit
  /// created on Wednesday is not retroactively guilty about Monday.
  final LocalDate? startedOn;

  /// How far back to look when the habit has no history. Bounds the walk so a
  /// habit with no completions cannot loop indefinitely.
  static const int _maxLookBackDays = 3660; // about ten years

  /// Calculates the streak as of [today].
  StreakResult calculate({required LocalDate today, int availableShields = 0}) {
    if (availableShields < 0) {
      throw ArgumentError.value(
        availableShields,
        'availableShields',
        'cannot be negative',
      );
    }

    final isDueToday = schedule.isScheduledOn(today);
    final isCompletedToday = completions.contains(today);

    var current = 0;
    var shieldsLeft = availableShields;
    var shieldsUsed = 0;

    final floor = _walkFloor(today);
    var date = schedule.scheduledOnOrBefore(today);

    while (date >= floor) {
      if (completions.contains(date)) {
        current++;
      } else if (skips.contains(date)) {
        // A deliberate pause. Neither credit nor penalty.
      } else if (date == today) {
        // The day is not over. Not a miss yet.
      } else if (shieldsLeft > 0) {
        shieldsLeft--;
        shieldsUsed++;
      } else {
        break;
      }

      final previous = _previousScheduled(date);
      if (previous == null) break;
      date = previous;
    }

    return StreakResult(
      current: current,
      longest: _longestRun(today),
      shieldsUsed: shieldsUsed,
      isDueToday: isDueToday,
      isCompletedToday: isCompletedToday,
      lastCompleted: _lastCompleted(),
    );
  }

  /// The best run ever, ignoring shields.
  int longestStreak({required LocalDate today}) => _longestRun(today);

  /// Completions divided by scheduled days in [from]..[to] inclusive.
  ///
  /// Skipped days are removed from the denominator: a deliberate pause should
  /// not read as a failure. Days before [startedOn] are excluded too.
  double completionRate(LocalDate from, LocalDate to) {
    final scheduled = schedule
        .scheduledBetween(from, to)
        .where((d) => startedOn == null || d >= startedOn!)
        .where((d) => !skips.contains(d))
        .toList();

    if (scheduled.isEmpty) return 0;
    final done = scheduled.where(completions.contains).length;
    return done / scheduled.length;
  }

  /// Scheduled days in the window that were neither completed nor skipped.
  List<LocalDate> missedBetween(LocalDate from, LocalDate to) => schedule
      .scheduledBetween(from, to)
      .where((d) => startedOn == null || d >= startedOn!)
      .where((d) => !completions.contains(d) && !skips.contains(d))
      .toList(growable: false);

  // ── internals ───────────────────────────────────────────────────────────

  LocalDate _walkFloor(LocalDate today) {
    final earliestCompletion = completions.isEmpty
        ? null
        : completions.reduce((a, b) => a < b ? a : b);

    final candidates = <LocalDate>[
      if (startedOn != null) startedOn!,
      if (earliestCompletion != null) earliestCompletion,
    ];

    if (candidates.isEmpty) return today.addDays(-_maxLookBackDays);

    final earliest = candidates.reduce((a, b) => a < b ? a : b);
    final bound = today.addDays(-_maxLookBackDays);
    return earliest > bound ? earliest : bound;
  }

  LocalDate? _previousScheduled(LocalDate date) {
    var candidate = date.addDays(-1);
    for (var i = 0; i < 7; i++) {
      if (schedule.isScheduledOn(candidate)) return candidate;
      candidate = candidate.addDays(-1);
    }
    return null;
  }

  LocalDate? _lastCompleted() {
    if (completions.isEmpty) return null;
    return completions.reduce((a, b) => a > b ? a : b);
  }

  /// Walks the whole history forward, tracking the longest unbroken run.
  ///
  /// Today counts as "not over yet" here too, so a habit not yet done today
  /// does not have its current run cut short in the longest calculation.
  int _longestRun(LocalDate today) {
    if (completions.isEmpty) return 0;

    final start = _walkFloor(today);
    var best = 0;
    var run = 0;

    for (final date in schedule.scheduledBetween(start, today)) {
      if (completions.contains(date)) {
        run++;
        if (run > best) best = run;
      } else if (skips.contains(date) || date == today) {
        // Neither extends nor breaks.
      } else {
        run = 0;
      }
    }
    return best;
  }
}
