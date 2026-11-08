/// The 66-day reset program (S-72).
///
/// A program starts on a date and runs for 66 days. Each day the user can
/// check in once, with an optional note. All progress (days checked, days
/// missed, streak, completion) is derived from the start date and the
/// check-in rows; nothing is stored as a counter.
library;

import '../sync/deterministic_id.dart';
import '../sync/uuid.dart';
import '../value_objects/local_date.dart';

/// Length of the program.
const int programLengthDays = 66;

/// The program being tracked.
final class ProgramPlan {
  const ProgramPlan({
    required this.programId,
    required this.startDate,
    this.title = 'The 66-Day Reset',
  });

  final String programId;
  final LocalDate startDate;
  final String title;

  /// The last day of the program.
  LocalDate get endDate => startDate.addDays(programLengthDays - 1);

  /// The date of program day [day] (1-based).
  LocalDate dateOf(int day) => startDate.addDays(day - 1);

  /// The 1-based program day of [date]. Zero or negative before the start and
  /// above 66 after the end.
  int dayNumber(LocalDate date) => startDate.daysUntil(date) + 1;
}

/// One checked-in day.
final class ProgramDay {
  const ProgramDay({required this.day, required this.date, this.note});

  /// 1..66.
  final int day;
  final LocalDate date;
  final String? note;
}

/// The deterministic id of one program day.
///
/// Scoped by the program so a restarted program's day 1 never collides with
/// the archived program's day 1. Both devices checking in on the same day
/// compute the same id and merge to one row.
Uuid programDayId(String programId, int day) =>
    Uuid.v5(NaturallyKeyedTable.rpgProgramDays.namespace, '$programId|$day');

/// What a check-in attempt did.
enum CheckInOutcome {
  /// A new day was recorded.
  recorded,

  /// Today was already checked in. Not an error, and nothing new is written.
  alreadyCheckedIn,

  /// Today is before the program starts.
  notStarted,

  /// Today is past day 66.
  programEnded,
}

/// The result of [checkIn].
final class CheckInResult {
  const CheckInResult(this.outcome, {this.day, this.dayNumber});

  final CheckInOutcome outcome;

  /// The day to write, when [outcome] is [CheckInOutcome.recorded].
  final ProgramDay? day;

  /// The program day number today maps to, when it is in range.
  final int? dayNumber;

  bool get recorded => outcome == CheckInOutcome.recorded;
}

/// Checks in for [today]. Idempotent: a second call the same day returns
/// [CheckInOutcome.alreadyCheckedIn] and no new day.
CheckInResult checkIn(
  ProgramPlan plan,
  Iterable<ProgramDay> existing, {
  required LocalDate today,
  String? note,
}) {
  final n = plan.dayNumber(today);
  if (n < 1) return const CheckInResult(CheckInOutcome.notStarted);
  if (n > programLengthDays) {
    return const CheckInResult(CheckInOutcome.programEnded);
  }
  if (existing.any((d) => d.day == n)) {
    return CheckInResult(CheckInOutcome.alreadyCheckedIn, dayNumber: n);
  }
  final trimmed = note?.trim();
  return CheckInResult(
    CheckInOutcome.recorded,
    dayNumber: n,
    day: ProgramDay(
      day: n,
      date: today,
      note: trimmed == null || trimmed.isEmpty ? null : trimmed,
    ),
  );
}

enum ProgramStatus {
  /// The start date is in the future.
  notStarted,

  /// Running, with days left.
  active,

  /// All 66 days checked in.
  completed,

  /// Day 66 has passed and some days were missed.
  ended,
}

/// Derived progress of a program on a given day.
final class ProgramProgress {
  const ProgramProgress._({
    required this.status,
    required this.currentDay,
    required this.checkedDays,
    required this.missedDays,
    required this.currentStreak,
    required this.longestStreak,
    required this.checkedInToday,
    required this.consecutiveMissesEndingYesterday,
  });

  /// Computes progress of [plan] from its [days] as seen on [today].
  factory ProgramProgress.of(
    ProgramPlan plan,
    Iterable<ProgramDay> days, {
    required LocalDate today,
  }) {
    final checked = {
      for (final d in days)
        if (d.day >= 1 && d.day <= programLengthDays) d.day,
    };
    final n = plan.dayNumber(today);
    final ProgramStatus status;
    if (n < 1) {
      status = ProgramStatus.notStarted;
    } else if (checked.length >= programLengthDays) {
      status = ProgramStatus.completed;
    } else if (n > programLengthDays) {
      status = ProgramStatus.ended;
    } else {
      status = ProgramStatus.active;
    }

    // Days that are over: every day before today, up to day 66.
    final lastOver = n < 1
        ? 0
        : (n - 1 > programLengthDays ? programLengthDays : n - 1);
    final missed = [
      for (var d = 1; d <= lastOver; d++)
        if (!checked.contains(d)) d,
    ];

    // Longest run of checked days.
    var longest = 0;
    var run = 0;
    for (var d = 1; d <= programLengthDays; d++) {
      if (checked.contains(d)) {
        run++;
        if (run > longest) longest = run;
      } else {
        run = 0;
      }
    }

    // Current streak: back from today if checked, else from yesterday (today
    // is not over, so it does not break the run).
    final inRange = n >= 1 && n <= programLengthDays;
    final today0 = inRange && checked.contains(n);
    var anchor = n > programLengthDays
        ? programLengthDays
        : (today0 ? n : n - 1);
    var current = 0;
    if (n >= 1) {
      while (anchor >= 1 && checked.contains(anchor)) {
        current++;
        anchor--;
      }
    }

    // Misses in a row ending yesterday.
    var misses = 0;
    var d = lastOver;
    while (d >= 1 && !checked.contains(d)) {
      misses++;
      d--;
    }

    return ProgramProgress._(
      status: status,
      currentDay: n < 1 ? 0 : (n > programLengthDays ? programLengthDays : n),
      checkedDays: checked.length,
      missedDays: List.unmodifiable(missed),
      currentStreak: current,
      longestStreak: longest,
      checkedInToday: today0,
      consecutiveMissesEndingYesterday: misses,
    );
  }

  final ProgramStatus status;

  /// Today's program day, 0 before the start and 66 at most.
  final int currentDay;
  final int checkedDays;

  /// Past days with no check-in.
  final List<int> missedDays;

  /// Consecutive checked days ending today, or yesterday if today is open.
  final int currentStreak;
  final int longestStreak;
  final bool checkedInToday;
  final int consecutiveMissesEndingYesterday;

  int get daysRemaining => programLengthDays - currentDay;

  /// Whether a strict program should reset: more than [allowedMisses] days in
  /// a row have been missed up to yesterday. A program is never reset
  /// automatically by the engine; this is the rule a caller applies if the user
  /// chose a strict program, and a reset is always a confirmed user action.
  bool shouldReset({required int allowedMisses}) =>
      status == ProgramStatus.active &&
      consecutiveMissesEndingYesterday > allowedMisses;
}
