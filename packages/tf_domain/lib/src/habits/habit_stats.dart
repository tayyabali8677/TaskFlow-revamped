/// Habit statistics: rates, heatmap cells, best weekday, challenges, stacks.
///
/// Everything here is **derived** from a habit's schedule, completions and
/// skips and is never stored (`docs/specs/04-SYNC-READINESS.md` class 3).
/// Streaks themselves live in `streak.dart`; this file is the rest of the S-36
/// and S-37 numbers.
///
/// ### One definition of "eligible day"
///
/// A day counts toward a rate when it is
///
/// - a scheduled day, and
/// - on or after the habit's start date, and
/// - not skipped (a deliberate pause is neither credit nor penalty), and
/// - already over, or already done. Today, not yet done, is not over, which is
///   the same "the day is not over" reading the streak anchor rule uses.
///
/// A completion on an unscheduled day is real and counts in
/// [HabitHistory.totalCompletions], but it never inflates a rate: the rate is
/// "of the days you meant to do it, how many did you", so it stays in 0..1.
///
/// Rates are `completed / eligible` kept as integer pairs. [PeriodStats.rate]
/// is a `double` for display only; habits are not money, and no decision is
/// taken on it.
library;

import '../time/week_math.dart';
import '../value_objects/local_date.dart';
import '../value_objects/local_moment.dart';
import 'habit_schedule.dart';
import 'streak.dart';

/// What one calendar day looks like for a habit.
enum HabitDayState {
  /// Completed (on any day, scheduled or not).
  done,

  /// Deliberately skipped on a scheduled day.
  skipped,

  /// Scheduled, in the past, neither done nor skipped.
  missed,

  /// Not a scheduled day, or before the habit started.
  notScheduled,

  /// Scheduled today (not over yet) or later, and not yet done.
  future,
}

/// One cell of a heatmap or week strip.
final class HabitDayCell {
  const HabitDayCell(this.date, this.state);

  final LocalDate date;
  final HabitDayState state;

  @override
  bool operator ==(Object other) =>
      other is HabitDayCell && other.date == date && other.state == state;

  @override
  int get hashCode => Object.hash(date, state);

  @override
  String toString() => 'HabitDayCell($date ${state.name})';
}

/// Counts for one window of days.
final class PeriodStats {
  const PeriodStats({
    required this.start,
    required this.end,
    required this.eligible,
    required this.completed,
    required this.skipped,
  });

  final LocalDate start;
  final LocalDate end;

  /// Days that count toward the rate (see the library comment).
  final int eligible;

  /// Eligible days that were done.
  final int completed;

  /// Scheduled days in the window that were skipped.
  final int skipped;

  /// Display-only ratio in 0..1. Zero when nothing was eligible.
  double get rate => eligible == 0 ? 0 : completed / eligible;

  bool get hasData => eligible > 0;

  @override
  bool operator ==(Object other) =>
      other is PeriodStats &&
      other.start == start &&
      other.end == end &&
      other.eligible == eligible &&
      other.completed == completed &&
      other.skipped == skipped;

  @override
  int get hashCode => Object.hash(start, end, eligible, completed, skipped);

  @override
  String toString() =>
      'PeriodStats($start..$end $completed/$eligible, skipped $skipped)';
}

/// The weekday a habit is best kept on.
final class BestWeekday {
  const BestWeekday({
    required this.weekday,
    required this.completed,
    required this.eligible,
  });

  /// ISO weekday, Monday 1 to Sunday 7.
  final int weekday;
  final int completed;
  final int eligible;
}

/// A habit's history, with the statistics derived from it.
final class HabitHistory {
  HabitHistory({
    required this.schedule,
    required Set<LocalDate> completions,
    Set<LocalDate> skips = const {},
    this.startedOn,
  }) : completions = Set.unmodifiable(completions),
       skips = Set.unmodifiable(skips);

  final HabitSchedule schedule;
  final Set<LocalDate> completions;
  final Set<LocalDate> skips;
  final LocalDate? startedOn;

  /// Every completion ever recorded, including on unscheduled days.
  int get totalCompletions => completions.length;

  /// Number of skipped days on scheduled days.
  int get totalSkips => skips.where(_isLive).length;

  /// The state of [date] as seen on [today].
  ///
  /// A completion always wins: if it happened, it is shown, even on a day the
  /// schedule did not ask for or before the recorded start date.
  HabitDayState stateOn(LocalDate date, LocalDate today) {
    if (completions.contains(date)) return HabitDayState.done;
    if (!_isLive(date)) return HabitDayState.notScheduled;
    if (skips.contains(date)) return HabitDayState.skipped;
    if (date >= today) return HabitDayState.future;
    return HabitDayState.missed;
  }

  /// Every day of [year], for the S-37 year heatmap.
  List<HabitDayCell> yearHeatmap(int year, LocalDate today) {
    final first = LocalDate(year, 1, 1);
    final last = LocalDate(year, 12, 31);
    return _cells(first, last, today);
  }

  /// The [days] days ending on [today], oldest first, for the S-36 strip.
  List<HabitDayCell> weekStrip(LocalDate today, {int days = 7}) {
    if (days < 1) {
      throw ArgumentError.value(days, 'days', 'must be >= 1');
    }
    return _cells(today.addDays(1 - days), today, today);
  }

  /// Counts for [from]..[to] inclusive, as seen on [today].
  PeriodStats periodStats(LocalDate from, LocalDate to, LocalDate today) {
    var eligible = 0;
    var completed = 0;
    var skipped = 0;
    var date = from;
    while (date <= to) {
      if (_isLive(date)) {
        if (skips.contains(date) && !completions.contains(date)) {
          skipped++;
        } else if (completions.contains(date)) {
          eligible++;
          completed++;
        } else if (date < today) {
          eligible++;
        }
      }
      date = date.addDays(1);
    }
    return PeriodStats(
      start: from,
      end: to,
      eligible: eligible,
      completed: completed,
      skipped: skipped,
    );
  }

  /// The last [weeks] weeks, oldest first, the final one being the week that
  /// contains [today]. ISO weeks start on Monday unless [weekStart] says
  /// otherwise. The current week stops counting at today.
  List<PeriodStats> weeklyRates(
    LocalDate today, {
    int weeks = 12,
    WeekStart weekStart = WeekStart.monday,
  }) {
    if (weeks < 1) throw ArgumentError.value(weeks, 'weeks', 'must be >= 1');
    final thisWeek = startOfWeek(today, weekStart: weekStart);
    return [
      for (var i = weeks - 1; i >= 0; i--)
        periodStats(
          thisWeek.addDays(-7 * i),
          thisWeek.addDays(-7 * i + 6),
          today,
        ),
    ];
  }

  /// The last [months] calendar months, oldest first, the final one being the
  /// month that contains [today].
  List<PeriodStats> monthlyRates(LocalDate today, {int months = 12}) {
    if (months < 1) {
      throw ArgumentError.value(months, 'months', 'must be >= 1');
    }
    final thisMonth = today.startOfMonth;
    return [
      for (var i = months - 1; i >= 0; i--)
        periodStats(
          thisMonth.addMonths(-i),
          thisMonth.addMonths(-i).endOfMonth,
          today,
        ),
    ];
  }

  /// The weekday with the best completion rate over the whole history, or
  /// null when nothing was ever completed.
  ///
  /// Ties on rate go to the weekday with more completions, then to the
  /// earlier weekday, so the answer is stable.
  BestWeekday? bestWeekday(LocalDate today) {
    final first = _firstDay();
    if (first == null || completions.isEmpty) return null;

    final eligible = List<int>.filled(8, 0);
    final done = List<int>.filled(8, 0);
    var date = first;
    while (date <= today) {
      if (_isLive(date) && !skips.contains(date)) {
        if (completions.contains(date)) {
          eligible[date.weekday]++;
          done[date.weekday]++;
        } else if (date < today) {
          eligible[date.weekday]++;
        }
      }
      date = date.addDays(1);
    }

    int? best;
    for (var w = 1; w <= 7; w++) {
      if (eligible[w] == 0 || done[w] == 0) continue;
      if (best == null) {
        best = w;
        continue;
      }
      // Compare done[w]/eligible[w] with done[best]/eligible[best] without
      // division.
      final lhs = done[w] * eligible[best];
      final rhs = done[best] * eligible[w];
      if (lhs > rhs || (lhs == rhs && done[w] > done[best])) best = w;
    }
    if (best == null) return null;
    return BestWeekday(
      weekday: best,
      completed: done[best],
      eligible: eligible[best],
    );
  }

  /// Whether the habit is exposed to losing its streak right now.
  ///
  /// True when it is due today, not done, not skipped, has a streak to lose,
  /// and [now] is at or after [reminderMinute] (minutes after midnight). With
  /// no reminder time the habit is at risk for the whole day, matching
  /// [StreakResult.isAtRisk].
  bool isAtRisk(LocalMoment now, {int? reminderMinute}) {
    if (reminderMinute != null &&
        (reminderMinute < 0 || reminderMinute >= minutesPerDay)) {
      throw ArgumentError.value(
        reminderMinute,
        'reminderMinute',
        'not 0..1439',
      );
    }
    final today = now.date;
    if (!schedule.isScheduledOn(today)) return false;
    if (completions.contains(today) || skips.contains(today)) return false;
    if (reminderMinute != null && now.minute < reminderMinute) return false;
    final streak = StreakCalculator(
      schedule: schedule,
      completions: completions,
      skips: skips,
      startedOn: startedOn,
    ).calculate(today: today);
    return streak.current > 0;
  }

  // ── internals ───────────────────────────────────────────────────────────

  /// A scheduled day on or after the start date.
  bool _isLive(LocalDate date) =>
      schedule.isScheduledOn(date) && (startedOn == null || date >= startedOn!);

  LocalDate? _firstDay() {
    final candidates = <LocalDate>[
      if (startedOn != null) startedOn!,
      if (completions.isNotEmpty) completions.reduce((a, b) => a < b ? a : b),
    ];
    if (candidates.isEmpty) return null;
    return candidates.reduce((a, b) => a < b ? a : b);
  }

  List<HabitDayCell> _cells(LocalDate from, LocalDate to, LocalDate today) {
    final cells = <HabitDayCell>[];
    var date = from;
    while (date <= to) {
      cells.add(HabitDayCell(date, stateOn(date, today)));
      date = date.addDays(1);
    }
    return List.unmodifiable(cells);
  }
}

// ── challenges ────────────────────────────────────────────────────────────

enum ChallengeStatus { active, completed, failed }

/// A time-boxed commitment on a habit (S-38).
final class HabitChallenge {
  HabitChallenge({
    required this.startDate,
    required this.endDate,
    required this.targetDays,
  }) {
    if (endDate < startDate) {
      throw ArgumentError.value(endDate, 'endDate', 'before startDate');
    }
    if (targetDays < 1) {
      throw ArgumentError.value(targetDays, 'targetDays', 'must be >= 1');
    }
  }

  final LocalDate startDate;
  final LocalDate endDate;

  /// How many completions finish the challenge.
  final int targetDays;
}

/// Progress of a [HabitChallenge], derived from the habit's history.
///
/// Rules, in order:
///
/// 1. Completions inside the window count toward [completed].
/// 2. The challenge is **completed** on the day the [HabitChallenge.targetDays]
///    th completion lands, unless a scheduled, un-skipped day on or before
///    that day was missed.
/// 3. A scheduled, un-skipped day inside the window that is already over and
///    was not done makes it **failed**. Skips never fail a challenge.
/// 4. Past the end date without reaching the target is **failed**.
/// 5. Otherwise **active**.
final class ChallengeProgress {
  const ChallengeProgress._({
    required this.status,
    required this.completed,
    required this.remaining,
    required this.daysRemaining,
    required this.missedDays,
  });

  factory ChallengeProgress.of(
    HabitHistory history,
    HabitChallenge challenge,
    LocalDate today,
  ) {
    final done = <LocalDate>[
      for (final d in history.completions)
        if (d.isBetween(challenge.startDate, challenge.endDate)) d,
    ]..sort();
    final completed = done.length;
    final reachedOn = completed >= challenge.targetDays
        ? done[challenge.targetDays - 1]
        : null;

    // Misses are judged up to the day the target was reached, or up to
    // yesterday (and the end date) when it has not been.
    var lastJudged = challenge.endDate;
    final yesterday = today.addDays(-1);
    if (yesterday < lastJudged) lastJudged = yesterday;
    if (reachedOn != null && reachedOn < lastJudged) lastJudged = reachedOn;

    final missed = <LocalDate>[];
    var date = challenge.startDate;
    while (date <= lastJudged) {
      if (history.stateOn(date, today) == HabitDayState.missed) {
        missed.add(date);
      }
      date = date.addDays(1);
    }

    final ChallengeStatus status;
    if (missed.isNotEmpty) {
      status = ChallengeStatus.failed;
    } else if (reachedOn != null) {
      status = ChallengeStatus.completed;
    } else if (today > challenge.endDate) {
      status = ChallengeStatus.failed;
    } else {
      status = ChallengeStatus.active;
    }

    final windowFrom = today < challenge.startDate
        ? challenge.startDate
        : today;
    final daysLeft = today > challenge.endDate
        ? 0
        : windowFrom.daysUntil(challenge.endDate) + 1;

    return ChallengeProgress._(
      status: status,
      completed: completed,
      remaining: completed >= challenge.targetDays
          ? 0
          : challenge.targetDays - completed,
      daysRemaining: daysLeft,
      missedDays: List.unmodifiable(missed),
    );
  }

  final ChallengeStatus status;
  final int completed;

  /// Completions still needed, never negative.
  final int remaining;

  /// Days left in the window, counting today when today is inside it.
  final int daysRemaining;

  /// The scheduled days that failed the challenge, oldest first.
  final List<LocalDate> missedDays;
}

// ── stacking ──────────────────────────────────────────────────────────────

/// Habit stacking: "habit B after habit A". [afterOf] maps a habit id to the
/// id of the habit it follows. Each habit follows at most one other, so the
/// structure is a set of chains and a cycle is the only way it can be wrong.
///
/// Returns the ids of one cycle in follow order, or null when there is none.
List<String>? findStackCycle(Map<String, String> afterOf) {
  final settled = <String>{};
  for (final start in afterOf.keys.toList()..sort()) {
    if (settled.contains(start)) continue;
    final path = <String>[];
    final index = <String, int>{};
    String? node = start;
    while (node != null && !settled.contains(node)) {
      final seenAt = index[node];
      if (seenAt != null) return path.sublist(seenAt);
      index[node] = path.length;
      path.add(node);
      node = afterOf[node];
    }
    settled.addAll(path);
  }
  return null;
}

/// Whether making [habitId] follow [afterId] would close a cycle. A habit
/// cannot follow itself.
bool wouldCreateStackCycle(
  Map<String, String> afterOf, {
  required String habitId,
  required String afterId,
}) {
  var node = afterId;
  final seen = <String>{};
  while (true) {
    if (node == habitId) return true;
    if (!seen.add(node)) return true; // an existing cycle upstream
    final next = afterOf[node];
    if (next == null) return false;
    node = next;
  }
}
