/// Personal records and the yearly wrapped aggregates (S-76).
///
/// Pure functions over plain fact lists. They read no clock: the year to wrap
/// and the data are arguments. "Insufficient history" is a first-class result
/// that says what is needed, never a screen of zeros.
library;

import '../time/week_math.dart';
import '../value_objects/local_date.dart';
import '../value_objects/local_month.dart';
import 'award_ledger.dart';
import 'award_record.dart';
import 'xp_rules.dart';

/// A task that was completed, as the records need it.
final class TaskDoneFact {
  const TaskDoneFact({required this.date, this.hour = 12});

  /// The user's local day of completion.
  final LocalDate date;

  /// The local hour 0..23, from the stored local time (never re-derived from a
  /// UTC instant, so DST and zone changes cannot move it).
  final int hour;
}

/// A finished focus session.
final class FocusDoneFact {
  const FocusDoneFact({required this.date, required this.minutes});

  final LocalDate date;
  final int minutes;
}

/// A habit completion.
final class HabitDoneFact {
  const HabitDoneFact({required this.habitId, required this.date});

  final String habitId;
  final LocalDate date;
}

/// A best value and the day it happened.
final class RecordDay {
  const RecordDay(this.value, this.date);

  final int value;
  final LocalDate date;
}

/// The least number of distinct active days before records are meaningful.
const int minRecordDays = 7;

/// All-time bests.
final class PersonalRecordsResult {
  const PersonalRecordsResult({
    required this.activeDays,
    this.mostTasksInDay,
    this.longestActivityStreak = 0,
    this.mostFocusMinutesInDay,
    this.mostFocusMinutesInWeek,
    this.mostProductiveWeekday,
    this.mostProductiveHour,
    this.bestMonth,
    this.totalTasks = 0,
    this.totalFocusMinutes = 0,
    this.totalHabitCompletions = 0,
  });

  /// Distinct days with any task, focus session or habit completion.
  final int activeDays;
  final RecordDay? mostTasksInDay;

  /// The longest run of consecutive active days.
  final int longestActivityStreak;
  final RecordDay? mostFocusMinutesInDay;

  /// The week is identified by its Monday.
  final RecordDay? mostFocusMinutesInWeek;

  /// ISO weekday 1..7 with the most task completions, and how many.
  final ({int weekday, int count})? mostProductiveWeekday;

  /// Local hour 0..23 with the most task completions, and how many.
  final ({int hour, int count})? mostProductiveHour;

  /// The month with the most task completions.
  final ({LocalMonth month, int count})? bestMonth;
  final int totalTasks;
  final int totalFocusMinutes;
  final int totalHabitCompletions;

  /// Whether there is too little history for records to mean anything.
  bool get isInsufficient => activeDays < minRecordDays;

  /// What is missing, for the empty state. Null when there is enough.
  String? get needs => isInsufficient
      ? 'Records appear after $minRecordDays days with completed tasks, focus '
            'sessions or habits. You have $activeDays.'
      : null;
}

/// Computes personal records.
PersonalRecordsResult personalRecords({
  Iterable<TaskDoneFact> tasks = const [],
  Iterable<FocusDoneFact> focus = const [],
  Iterable<HabitDoneFact> habits = const [],
}) {
  final tasksByDay = <LocalDate, int>{};
  final byWeekday = <int, int>{};
  final byHour = <int, int>{};
  final byMonth = <LocalMonth, int>{};
  for (final t in tasks) {
    tasksByDay[t.date] = (tasksByDay[t.date] ?? 0) + 1;
    byWeekday[t.date.weekday] = (byWeekday[t.date.weekday] ?? 0) + 1;
    byHour[t.hour] = (byHour[t.hour] ?? 0) + 1;
    final m = LocalMonth.of(t.date);
    byMonth[m] = (byMonth[m] ?? 0) + 1;
  }
  final focusByDay = <LocalDate, int>{};
  final focusByWeek = <LocalDate, int>{};
  var totalFocus = 0;
  for (final f in focus) {
    focusByDay[f.date] = (focusByDay[f.date] ?? 0) + f.minutes;
    final wk = startOfWeek(f.date);
    focusByWeek[wk] = (focusByWeek[wk] ?? 0) + f.minutes;
    totalFocus += f.minutes;
  }
  final active = <LocalDate>{...tasksByDay.keys, ...focusByDay.keys};
  var habitCount = 0;
  for (final h in habits) {
    active.add(h.date);
    habitCount++;
  }

  return PersonalRecordsResult(
    activeDays: active.length,
    mostTasksInDay: _bestDay(tasksByDay),
    longestActivityStreak: longestRun(active),
    mostFocusMinutesInDay: _bestDay(focusByDay),
    mostFocusMinutesInWeek: _bestDay(focusByWeek),
    mostProductiveWeekday: _bestKey(
      byWeekday,
      (k) => k,
    )?.let((e) => (weekday: e.key, count: e.value)),
    mostProductiveHour: _bestKey(
      byHour,
      (k) => k,
    )?.let((e) => (hour: e.key, count: e.value)),
    bestMonth: _bestMonth(byMonth),
    totalTasks: tasks.length,
    totalFocusMinutes: totalFocus,
    totalHabitCompletions: habitCount,
  );
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

/// The best day, ties going to the earliest date so the answer is stable.
RecordDay? _bestDay(Map<LocalDate, int> byDay) {
  RecordDay? best;
  for (final e in byDay.entries) {
    if (best == null ||
        e.value > best.value ||
        (e.value == best.value && e.key.isBefore(best.date))) {
      best = RecordDay(e.value, e.key);
    }
  }
  return best;
}

/// The key with the highest count, ties going to the smallest key.
MapEntry<int, int>? _bestKey(Map<int, int> counts, int Function(int) order) {
  MapEntry<int, int>? best;
  for (final e in counts.entries) {
    if (best == null ||
        e.value > best.value ||
        (e.value == best.value && order(e.key) < order(best.key))) {
      best = e;
    }
  }
  return best;
}

({LocalMonth month, int count})? _bestMonth(Map<LocalMonth, int> byMonth) {
  ({LocalMonth month, int count})? best;
  for (final e in byMonth.entries) {
    if (best == null ||
        e.value > best.count ||
        (e.value == best.count && e.key.compareTo(best.month) < 0)) {
      best = (month: e.key, count: e.value);
    }
  }
  return best;
}

/// The longest run of consecutive dates in [dates].
int longestRun(Set<LocalDate> dates) {
  if (dates.isEmpty) return 0;
  final sorted = dates.toList()..sort();
  var best = 1;
  var run = 1;
  for (var i = 1; i < sorted.length; i++) {
    if (sorted[i - 1].daysUntil(sorted[i]) == 1) {
      run++;
      if (run > best) best = run;
    } else {
      run = 1;
    }
  }
  return best;
}

/// The year in review.
final class YearlyWrapped {
  const YearlyWrapped({
    required this.year,
    required this.daysInYear,
    required this.activeDays,
    required this.tasksCompleted,
    required this.focusMinutes,
    required this.habitCompletions,
    required this.xpEarned,
    required this.startLevel,
    required this.endLevel,
    required this.badgesEarned,
    required this.cardsEarned,
    required this.longestActiveRun,
    this.busiestMonth,
    this.busiestWeekday,
    this.bestDay,
    this.needs,
  });

  final int year;

  /// 365 or 366.
  final int daysInYear;
  final int activeDays;
  final int tasksCompleted;
  final int focusMinutes;
  final int habitCompletions;
  final int xpEarned;

  /// The account level on the last day of the year before.
  final int startLevel;

  /// The account level at the end of the year.
  final int endLevel;
  final int badgesEarned;
  final int cardsEarned;
  final int longestActiveRun;
  final ({LocalMonth month, int count})? busiestMonth;
  final ({int weekday, int count})? busiestWeekday;
  final RecordDay? bestDay;

  /// Set when there is too little history. Say what is needed; show no zeros.
  final String? needs;

  bool get isInsufficient => needs != null;

  int get levelsGained => endLevel - startLevel;
}

/// Builds the wrapped for [year] from facts and the [ledger]. Every input is
/// filtered to the year, so callers may pass all-time lists.
YearlyWrapped yearlyWrapped({
  required int year,
  required AwardLedger ledger,
  Iterable<TaskDoneFact> tasks = const [],
  Iterable<FocusDoneFact> focus = const [],
  Iterable<HabitDoneFact> habits = const [],
}) {
  final first = LocalDate(year, 1, 1);
  final last = LocalDate(year, 12, 31);
  bool inYear(LocalDate d) => d.isBetween(first, last);

  final yTasks = tasks.where((t) => inYear(t.date)).toList();
  final yFocus = focus.where((f) => inYear(f.date)).toList();
  final yHabits = habits.where((h) => inYear(h.date)).toList();
  final records = personalRecords(
    tasks: yTasks,
    focus: yFocus,
    habits: yHabits,
  );

  final startXp = ledger.totalXpThrough(first.addDays(-1));
  final endXp = ledger.totalXpThrough(last);
  final badges = ledger
      .effectiveOf(AwardKind.badgeEarned)
      .where((r) => inYear(r.occurredOn));
  final cards = ledger
      .effectiveOf(AwardKind.cardEarned)
      .where((r) => inYear(r.occurredOn));

  return YearlyWrapped(
    year: year,
    daysInYear: LocalDate.isLeapYear(year) ? 366 : 365,
    activeDays: records.activeDays,
    tasksCompleted: yTasks.length,
    focusMinutes: records.totalFocusMinutes,
    habitCompletions: yHabits.length,
    xpEarned: ledger.xpEarnedBetween(first, last),
    startLevel: xpToLevel(startXp),
    endLevel: xpToLevel(endXp),
    badgesEarned: badges.length,
    cardsEarned: cards.length,
    longestActiveRun: records.longestActivityStreak,
    busiestMonth: records.bestMonth,
    busiestWeekday: records.mostProductiveWeekday,
    bestDay: records.mostTasksInDay,
    needs: records.isInsufficient
        ? 'Your year in review needs at least $minRecordDays active days in '
              '$year. You have ${records.activeDays}.'
        : null,
  );
}
