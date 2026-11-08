/// Personal seasons (S-73).
///
/// A season is a 30-day personal window. You compete against your own best
/// previous season, never against other users. This replaces the old app's
/// `RpgSeason` rows (created lazily whenever a screen happened to open, so two
/// devices could start different seasons) with a **calendar that is a pure
/// function of an anchor date**: season n runs from `anchor + (n - 1) * 30`
/// for 30 days, inclusive. Season XP and tasks are folded from the award
/// ledger, so they are never stored or synced as totals.
library;

import '../value_objects/local_date.dart';
import 'award_ledger.dart';
import 'award_record.dart';

/// Days in a season.
const int seasonLengthDays = 30;

/// The rank a finished season earns, lowest first.
enum SeasonRank {
  bronze('Bronze', 0),
  silver('Silver', 0.5),
  gold('Gold', 0.75),
  platinum('Platinum', 1.0),
  diamond('Diamond', 1.2),
  legend('Legend', 1.5);

  const SeasonRank(this.label, this.minRatio);

  final String label;

  /// The least ratio of season XP to rival XP that earns this rank.
  final double minRatio;
}

/// The rank for a ratio of this season's XP to the rival's (the old
/// `rankForRatio`): 1.5 Legend, 1.2 Diamond, 1.0 Platinum, 0.75 Gold, 0.5
/// Silver, otherwise Bronze.
SeasonRank rankForRatio(double ratio) {
  if (ratio >= 1.5) return SeasonRank.legend;
  if (ratio >= 1.2) return SeasonRank.diamond;
  if (ratio >= 1.0) return SeasonRank.platinum;
  if (ratio >= 0.75) return SeasonRank.gold;
  if (ratio >= 0.5) return SeasonRank.silver;
  return SeasonRank.bronze;
}

/// The rank a closed season earns, as the old `closeSeason` decided it.
///
/// With a rival the ratio is `xp / rivalXp`. With no rival, any XP counts as a
/// ratio of 1.2 and none as 0. (See the open question in the T17 report about
/// whether a first season should be able to reach Diamond.)
SeasonRank rankForSeason({required int xp, required int rivalXp}) {
  final ratio = rivalXp > 0 ? xp / rivalXp : (xp > 0 ? 1.2 : 0.0);
  return rankForRatio(ratio);
}

/// A season's identity and window.
final class SeasonWindow {
  const SeasonWindow({
    required this.number,
    required this.start,
    required this.end,
  });

  /// 1-based.
  final int number;

  /// First day.
  final LocalDate start;

  /// Last day, inclusive: `start + 29`.
  final LocalDate end;

  bool contains(LocalDate d) => d.isBetween(start, end);

  @override
  bool operator ==(Object other) =>
      other is SeasonWindow &&
      other.number == number &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(number, start, end);

  @override
  String toString() => 'Season $number ($start..$end)';
}

/// The season calendar for one user, fixed by [anchor] (the first day of
/// season 1).
final class SeasonCalendar {
  const SeasonCalendar(this.anchor);

  /// The first day of season 1. Typically the day of the user's first award.
  final LocalDate anchor;

  /// The anchor implied by [ledger]: the day of its earliest in-force award, or
  /// null for an empty ledger. A function of the set, so every device agrees.
  static LocalDate? anchorFor(AwardLedger ledger) {
    LocalDate? earliest;
    for (final r in ledger.effective) {
      if (r.kind.isMarker) continue;
      if (earliest == null || r.occurredOn.isBefore(earliest)) {
        earliest = r.occurredOn;
      }
    }
    return earliest;
  }

  /// Season [number]'s window.
  SeasonWindow window(int number) {
    if (number < 1) throw ArgumentError.value(number, 'number', 'is 1-based');
    final start = anchor.addDays((number - 1) * seasonLengthDays);
    return SeasonWindow(
      number: number,
      start: start,
      end: start.addDays(seasonLengthDays - 1),
    );
  }

  /// The season [date] falls in, or null for a date before the anchor.
  SeasonWindow? seasonOn(LocalDate date) {
    final offset = anchor.daysUntil(date);
    if (offset < 0) return null;
    return window(offset ~/ seasonLengthDays + 1);
  }
}

/// One season's figures.
final class SeasonSummary {
  const SeasonSummary({
    required this.window,
    required this.xpEarned,
    required this.tasksCompleted,
    required this.rivalXp,
    required this.isActive,
    required this.daysElapsed,
    required this.daysRemaining,
    this.rank,
  });

  final SeasonWindow window;

  /// XP gained inside the window (deductions are not subtracted).
  final int xpEarned;
  final int tasksCompleted;

  /// The best XP of any earlier season. Zero for the first.
  final int rivalXp;
  final bool isActive;

  /// Days of the season that have started, today included, capped at 30.
  final int daysElapsed;

  /// Days left after today. Zero for a closed season.
  final int daysRemaining;

  /// The rank a **closed** season earned. Null while active.
  final SeasonRank? rank;

  /// Whether there is a rival to beat. A first season has none, and the screen
  /// reads that as an open start rather than a missing value.
  bool get hasRival => rivalXp > 0;

  /// XP still needed to pass the rival, never negative.
  int get gap => rivalXp > xpEarned ? rivalXp - xpEarned : 0;

  /// The XP this season is on course to finish with at the current pace:
  /// `xp / daysElapsed * 30`, rounded. For a closed season it is the final XP.
  int get projectedXp {
    if (!isActive) return xpEarned;
    if (daysElapsed <= 0) return 0;
    return (xpEarned * seasonLengthDays / daysElapsed).round();
  }

  /// The rank the projected finish would earn.
  SeasonRank get projectedRank =>
      rankForSeason(xp: projectedXp, rivalXp: rivalXp);
}

/// Folds seasons out of a ledger.
abstract final class SeasonEngine {
  /// The summary of season [number] as seen on [today].
  ///
  /// Throws [ArgumentError] for a season that has not started yet.
  static SeasonSummary summarise(
    AwardLedger ledger,
    SeasonCalendar calendar,
    int number, {
    required LocalDate today,
  }) {
    final w = calendar.window(number);
    if (today.isBefore(w.start)) {
      throw ArgumentError.value(number, 'number', 'has not started on $today');
    }
    final xp = ledger.xpEarnedBetween(w.start, w.end);
    final tasks = ledger.effective
        .where(
          (r) =>
              r.kind == AwardKind.taskComplete &&
              r.occurredOn.isBetween(w.start, w.end),
        )
        .length;
    final rival = _rivalXp(ledger, calendar, number);
    final active = !today.isAfter(w.end);
    final elapsed = active ? w.start.daysUntil(today) + 1 : seasonLengthDays;
    return SeasonSummary(
      window: w,
      xpEarned: xp,
      tasksCompleted: tasks,
      rivalXp: rival,
      isActive: active,
      daysElapsed: elapsed,
      daysRemaining: active ? today.daysUntil(w.end) : 0,
      rank: active ? null : rankForSeason(xp: xp, rivalXp: rival),
    );
  }

  static int _rivalXp(AwardLedger ledger, SeasonCalendar cal, int number) {
    var best = 0;
    for (var n = 1; n < number; n++) {
      final w = cal.window(n);
      final xp = ledger.xpEarnedBetween(w.start, w.end);
      if (xp > best) best = xp;
    }
    return best;
  }

  /// The active season on [today], or null before the anchor.
  static SeasonSummary? active(
    AwardLedger ledger,
    SeasonCalendar calendar, {
    required LocalDate today,
  }) {
    final w = calendar.seasonOn(today);
    if (w == null) return null;
    return summarise(ledger, calendar, w.number, today: today);
  }

  /// Every season from 1 to the one active on [today], oldest first.
  static List<SeasonSummary> history(
    AwardLedger ledger,
    SeasonCalendar calendar, {
    required LocalDate today,
  }) {
    final current = calendar.seasonOn(today);
    if (current == null) return const [];
    return [
      for (var n = 1; n <= current.number; n++)
        summarise(ledger, calendar, n, today: today),
    ];
  }

  /// How many seasons have closed by [today]. Feeds the "Season Victor" card
  /// (the old rule counted every completed season, whatever its rank).
  static int completedCount(
    SeasonCalendar calendar, {
    required LocalDate today,
  }) {
    final current = calendar.seasonOn(today);
    return current == null ? 0 : current.number - 1;
  }
}
