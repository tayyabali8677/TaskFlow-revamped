/// What the weekly review summarises (S-31), derived on every read.
///
/// Nothing here is stored. The review row keeps only what the person wrote
/// (reflection, priorities, what was carried over); every figure below is
/// computed from the tasks, habits, focus sessions, mood, sleep and goals of
/// the week, so it is always right for the data as it stands (04-SYNC-READINESS
/// class 3). Each loader is independent: the screen shows one section per
/// loader, so one that fails or has no data leaves the others alone.
///
/// A figure that has no data is null ("not tracked"), never zero: a week with
/// no focus sessions did not have zero minutes of focus, it was not tracked.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// Local midnight of [date] as a UTC instant in milliseconds. A completion is
/// stored as an instant, a week is a range of local dates; this is the one
/// place they meet.
int startOfDayMillis(LocalDate date) =>
    DateTime(date.year, date.month, date.day).millisecondsSinceEpoch;

/// The earliest day habit history is read from.
final LocalDate _historyFloor = LocalDate(2000, 1, 1);

/// Tasks of the week.
final class WeekTasks {
  const WeekTasks({
    required this.completed,
    required this.slipped,
    required this.previousCompleted,
  });

  /// Completed during the week, oldest first.
  final List<TaskRow> completed;

  /// Still open, with a due or scheduled date in the week.
  final List<TaskRow> slipped;

  /// How many were completed the week before.
  final int previousCompleted;

  /// Change in completed tasks against the week before; null when that week
  /// had none to compare with.
  int? get completedChange =>
      percentChange(completed.length, previousCompleted);

  bool get isEmpty => completed.isEmpty && slipped.isEmpty;
}

Future<WeekTasks> loadWeekTasks(TaskRepository tasks, WeekRange week) async {
  Future<List<TaskRow>> done(WeekRange w) => tasks.listCompletedBetween(
        fromMillis: startOfDayMillis(w.start),
        toMillis: startOfDayMillis(w.end.addDays(1)),
      );
  return WeekTasks(
    completed: await done(week),
    slipped: await tasks.listOpenWithDateIn(from: week.start, to: week.end),
    previousCompleted: (await done(week.previous)).length,
  );
}

/// Open tasks the person may carry into the next week: everything open that
/// was due or scheduled on or before the end of the week (overdue included).
Future<List<TaskRow>> loadCarryCandidates(
  TaskRepository tasks,
  WeekRange week,
) =>
    tasks.listOpenWithDateIn(to: week.end);

/// Habit consistency of the week.
final class WeekHabits {
  const WeekHabits({
    required this.habitCount,
    required this.completed,
    required this.eligible,
    required this.previousRate,
  });

  /// Live, unarchived habits.
  final int habitCount;

  /// Done days over all habits.
  final int completed;

  /// Days that counted (scheduled, not skipped, not in the future).
  final int eligible;

  /// The week before, or null when it had no eligible days.
  final double? previousRate;

  /// 0..1, or null when nothing was eligible: no habits, or a week that has
  /// not started.
  double? get rate => eligible == 0 ? null : completed / eligible;

  /// Whole-point change against the week before, or null.
  int? get change {
    final r = rate;
    final p = previousRate;
    if (r == null || p == null) return null;
    return ((r - p) * 100).round();
  }
}

Future<WeekHabits> loadWeekHabits(
  HabitRepository habits,
  WeekRange week,
  LocalDate today,
) async {
  final all = [
    for (final h in await habits.list())
      if (!h.archived) h,
  ];
  var completed = 0;
  var eligible = 0;
  var prevCompleted = 0;
  var prevEligible = 0;
  for (final h in all) {
    final done = await habits.completionsBetween(h.id, _historyFloor, today);
    final skipped = await habits.skipsBetween(h.id, _historyFloor, today);
    final history = HabitHistory(
      schedule: HabitRepository.scheduleOf(h),
      completions: {for (final c in done) c.date},
      skips: {for (final s in skipped) s.date},
      startedOn: h.startDate,
    );
    final now = history.periodStats(week.start, week.end, today);
    completed += now.completed;
    eligible += now.eligible;
    final before = history.periodStats(
      week.previous.start,
      week.previous.end,
      today,
    );
    prevCompleted += before.completed;
    prevEligible += before.eligible;
  }
  return WeekHabits(
    habitCount: all.length,
    completed: completed,
    eligible: eligible,
    previousRate: prevEligible == 0 ? null : prevCompleted / prevEligible,
  );
}

/// Focus time of the week.
final class WeekFocus {
  const WeekFocus({required this.minutes, required this.previousMinutes});

  /// Minutes of work phases, or null when no session was recorded.
  final int? minutes;
  final int? previousMinutes;

  int? get change => percentChange(minutes, previousMinutes);
}

Future<WeekFocus> loadWeekFocus(
  FocusSessionRepository focus,
  WeekRange week,
) async {
  Future<int?> minutes(WeekRange w) async {
    final byDay = await focus.totalsByDay(w.start, w.end);
    final seconds = byDay.values.fold<int>(0, (a, d) => a + d.workSeconds);
    return seconds == 0 ? null : seconds ~/ 60;
  }

  return WeekFocus(
    minutes: await minutes(week),
    previousMinutes: await minutes(week.previous),
  );
}

/// Mood and sleep of the week.
final class WeekWellness {
  const WeekWellness({
    required this.mood,
    required this.moodDays,
    required this.previousMood,
    required this.sleepMinutes,
    required this.sleepNights,
  });

  /// Mean mood 1..5, or null when none was logged.
  final double? mood;
  final int moodDays;
  final double? previousMood;

  /// Mean minutes slept per logged night, or null.
  final double? sleepMinutes;
  final int sleepNights;

  /// Change in mean mood, in tenths of a point, or null.
  double? get moodChange {
    final m = mood;
    final p = previousMood;
    return m == null || p == null ? null : m - p;
  }

  bool get isEmpty => mood == null && sleepMinutes == null;
}

Future<WeekWellness> loadWeekWellness(
  MoodRepository moods,
  SleepRepository sleep,
  WeekRange week,
) async {
  final now = await moods.between(week.start, week.end);
  final before = await moods.between(week.previous.start, week.previous.end);
  final nights = await sleep.between(week.start, week.end);
  return WeekWellness(
    mood: meanOf(now.map((m) => m.level)),
    moodDays: now.length,
    previousMood: meanOf(before.map((m) => m.level)),
    sleepMinutes: meanOf(
      nights.map((n) => sleepDurationMinutes(n.bedtime, n.wakeTime)),
    ),
    sleepNights: nights.length,
  );
}

/// One goal of the week's quarter with its derived progress.
final class WeekGoal {
  const WeekGoal({
    required this.id,
    required this.title,
    required this.status,
    required this.fraction,
    required this.hasKeyResults,
  });

  final String id;
  final String title;

  /// `active` or `achieved`.
  final String status;

  /// 0..1; meaningful only when [hasKeyResults].
  final double fraction;
  final bool hasKeyResults;
}

/// The goals of the quarter the week ends in, abandoned ones left out.
Future<List<WeekGoal>> loadWeekGoals(
  GoalRepository goals,
  WeekRange week,
) async {
  final rows = await goals.listWithProgress(quarter: quarterOf(week.end));
  return [
    for (final g in rows)
      if (g.goal.status != 'abandoned')
        WeekGoal(
          id: g.goal.id,
          title: g.goal.title,
          status: g.goal.status,
          fraction: g.progress.fraction,
          hasKeyResults: g.progress.hasKeyResults,
        ),
  ];
}

/// The snapshot of goals kept on a completed review: plain data, so a later
/// edit of a goal does not rewrite what the week looked like.
List<Map<String, Object?>> goalsSnapshot(List<WeekGoal> goals) => [
      for (final g in goals)
        {
          'id': g.id,
          'title': g.title,
          'status': g.status,
          'percent': g.hasKeyResults ? (g.fraction * 100).round() : null,
        },
    ];

/// Goals read back from a review's snapshot; anything malformed is skipped.
List<({String title, int? percent})> readGoalsSnapshot(Object? snapshot) {
  if (snapshot is! List) return const [];
  return [
    for (final e in snapshot)
      if (e is Map && e['title'] is String)
        (
          title: e['title'] as String,
          percent: e['percent'] is int ? e['percent'] as int : null,
        ),
  ];
}
