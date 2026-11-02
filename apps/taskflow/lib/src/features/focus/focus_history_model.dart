/// Pure arithmetic of the focus history and today panels: grouping sessions
/// by day, totals per task, the best day, goal progress. No widgets, no clock,
/// no database: rows go in, figures come out.
library;

import 'package:tf_data/tf_data.dart' show FocusDayTotals, FocusSessionRow;
import 'package:tf_domain/tf_domain.dart';

/// Whole minutes to show for [seconds]: rounded to the nearest minute, but a
/// session that ran at all never reads as 0 minutes.
int focusMinutes(int seconds) {
  if (seconds <= 0) return 0;
  final m = (seconds / 60).round();
  return m < 1 ? 1 : m;
}

/// Only the focus phases: breaks are recorded for the calendar and for
/// recovery, but are not what the lists and totals are about.
List<FocusSessionRow> workSessions(Iterable<FocusSessionRow> rows) => [
      for (final r in rows)
        if (r.kind == FocusPhase.work.dbValue) r,
    ];

/// One day of focus work, newest session first.
final class FocusDay {
  const FocusDay({
    required this.date,
    required this.sessions,
    required this.workSeconds,
  });

  final LocalDate date;
  final List<FocusSessionRow> sessions;
  final int workSeconds;
}

/// Groups [rows] (any order, breaks ignored) by the date each session
/// started, newest day first, newest session first inside a day.
List<FocusDay> groupByDay(Iterable<FocusSessionRow> rows) {
  final byDate = <LocalDate, List<FocusSessionRow>>{};
  for (final r in workSessions(rows)) {
    byDate.putIfAbsent(r.localDate, () => []).add(r);
  }
  final days = [
    for (final e in byDate.entries)
      FocusDay(
        date: e.key,
        sessions: (e.value..sort((a, b) => b.startedAt.compareTo(a.startedAt))),
        workSeconds: e.value.fold(0, (sum, r) => sum + r.actualSeconds),
      ),
  ]..sort((a, b) => b.date.compareTo(a.date));
  return days;
}

/// Focus seconds of one task (or of sessions without a task).
final class TaskFocusTotal {
  const TaskFocusTotal({
    required this.taskId,
    required this.title,
    required this.seconds,
    required this.sessions,
  });

  /// Null for free sessions.
  final String? taskId;

  /// The title the newest session recorded; null for free sessions.
  final String? title;
  final int seconds;
  final int sessions;
}

/// Focus time per task, most time first; free sessions are one entry.
List<TaskFocusTotal> totalsByTask(Iterable<FocusSessionRow> rows) {
  final seconds = <String?, int>{};
  final counts = <String?, int>{};
  final titles = <String?, String?>{};
  final newest = <String?, int>{};
  for (final r in workSessions(rows)) {
    final key = r.taskId;
    seconds[key] = (seconds[key] ?? 0) + r.actualSeconds;
    counts[key] = (counts[key] ?? 0) + 1;
    if (key != null && r.startedAt >= (newest[key] ?? -1)) {
      newest[key] = r.startedAt;
      titles[key] = r.taskTitleSnapshot;
    }
  }
  final totals = [
    for (final key in seconds.keys)
      TaskFocusTotal(
        taskId: key,
        title: titles[key],
        seconds: seconds[key]!,
        sessions: counts[key]!,
      ),
  ]..sort((a, b) {
      final bySeconds = b.seconds.compareTo(a.seconds);
      if (bySeconds != 0) return bySeconds;
      return (a.title ?? '').compareTo(b.title ?? '');
    });
  return totals;
}

/// The day with the most focus time, or null when there is none.
FocusDay? bestDay(List<FocusDay> days) {
  FocusDay? best;
  for (final d in days) {
    if (d.workSeconds <= 0) continue;
    if (best == null ||
        d.workSeconds > best.workSeconds ||
        (d.workSeconds == best.workSeconds &&
            d.date.compareTo(best.date) > 0)) {
      best = d;
    }
  }
  return best;
}

int totalWorkSeconds(Iterable<FocusSessionRow> rows) =>
    workSessions(rows).fold(0, (sum, r) => sum + r.actualSeconds);

/// How far [workSeconds] is towards a goal of [goalMinutes], 0 to 1 (more
/// than the goal is still 1).
double goalFraction(int workSeconds, int goalMinutes) {
  if (goalMinutes <= 0) return 0;
  final f = workSeconds / (goalMinutes * 60);
  return f < 0 ? 0 : (f > 1 ? 1 : f);
}

bool goalMet(int workSeconds, int goalMinutes) =>
    goalMinutes > 0 && workSeconds >= goalMinutes * 60;

/// The first date of a window of [days] days ending on [today].
LocalDate rangeStart(LocalDate today, int days) => today.addDays(-(days - 1));

/// How many days back the streak looks. A streak longer than this reads as
/// this many; the query stays small.
const int focusStreakLookbackDays = 400;

/// Consecutive days with at least one completed focus session, counting back
/// from [today], or from yesterday when today has none yet (a streak is not
/// broken by a day that is not over).
int streakOf(Map<LocalDate, FocusDayTotals> totals, LocalDate today) {
  bool done(LocalDate d) => (totals[d]?.completedWorkSessions ?? 0) > 0;
  var day = done(today) ? today : today.addDays(-1);
  var run = 0;
  while (run < focusStreakLookbackDays && done(day)) {
    run++;
    day = day.addDays(-1);
  }
  return run;
}
