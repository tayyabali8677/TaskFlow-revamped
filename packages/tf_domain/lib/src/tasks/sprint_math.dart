/// Sprint rules and numbers (S-30): the lifecycle, the burndown series, the
/// velocity history and where the unfinished tasks of a completed sprint go.
///
/// Pure Dart over plain facts, so every number is testable without a
/// database. Dates are [LocalDate]s; there is no `DateTime` here.
library;

import '../value_objects/local_date.dart';

/// planned -> active -> completed.
enum SprintPhase {
  planned('planned'),
  active('active'),
  completed('completed');

  const SprintPhase(this.dbValue);

  final String dbValue;

  static SprintPhase? fromDb(String v) {
    for (final p in values) {
      if (p.dbValue == v) return p;
    }
    return null;
  }
}

/// Why a sprint cannot start.
enum StartRefusal {
  /// It is not planned (already active or completed).
  notPlanned,

  /// Another sprint is active; only one can be.
  otherActive,
}

/// The lifecycle rules.
abstract final class SprintRules {
  /// Null when a [phase] sprint may start while [otherPhases] exist.
  static StartRefusal? canStart(
    SprintPhase phase,
    Iterable<SprintPhase> otherPhases,
  ) {
    if (phase != SprintPhase.planned) return StartRefusal.notPlanned;
    if (otherPhases.contains(SprintPhase.active)) {
      return StartRefusal.otherActive;
    }
    return null;
  }

  /// Only an active sprint can be completed.
  static bool canComplete(SprintPhase phase) => phase == SprintPhase.active;

  /// Whole days left in the sprint counting [today] and the last day; zero on
  /// the day after it ended and for anything past; never negative.
  static int daysRemaining(LocalDate end, LocalDate today) {
    final d = today.daysUntil(end) + 1;
    return d < 0 ? 0 : d;
  }

  /// Days past the end date (zero while it is not over).
  static int daysOverdue(LocalDate end, LocalDate today) {
    final d = end.daysUntil(today);
    return d < 0 ? 0 : d;
  }

  /// The planned sprint to carry tasks into: the one starting soonest,
  /// excluding [completingId]. Candidates are `(id, startDate)`.
  static String? nextSprintId(
    String completingId,
    Iterable<(String id, LocalDate start)> planned,
  ) {
    (String, LocalDate)? best;
    for (final p in planned) {
      if (p.$1 == completingId) continue;
      if (best == null ||
          p.$2.isBefore(best.$2) ||
          (p.$2 == best.$2 && p.$1.compareTo(best.$1) < 0)) {
        best = p;
      }
    }
    return best?.$1;
  }
}

/// What happens to the unfinished tasks when a sprint is completed.
enum Carryover { nextSprint, backlog, leave }

/// One task as the numbers see it.
final class SprintTaskFact {
  const SprintTaskFact({
    required this.points,
    required this.done,
    this.completedOn,
  });

  /// Story points, zero when not estimated.
  final int points;
  final bool done;

  /// The day it was completed; for a done task without one the burndown
  /// counts it on the last day it knows about (today).
  final LocalDate? completedOn;
}

/// One day of the burndown.
final class SprintBurndownPoint {
  const SprintBurndownPoint(
      {required this.day, required this.ideal, this.actual});

  final LocalDate day;

  /// What should remain on [day] for an even pace.
  final double ideal;

  /// What remains at the end of [day]; null for days after today.
  final int? actual;
}

/// Whether a burndown counts points or tasks.
enum SprintBurndownUnit { points, tasks }

/// The burndown of a sprint from [start] to [end] (inclusive).
///
/// Points are used when any task has some; a sprint of unestimated tasks
/// counts tasks instead, and the result says which ([unit]). The ideal line
/// falls evenly from the full total on the first day to zero on the last,
/// weekends included (a sprint's calendar is the person's own). Scope is the
/// current membership: the data keeps no history of tasks added mid-sprint.
({SprintBurndownUnit unit, int total, List<SprintBurndownPoint> points})
    sprintBurndown({
  required LocalDate start,
  required LocalDate end,
  required List<SprintTaskFact> tasks,
  required LocalDate today,
}) {
  final anyPoints = tasks.any((t) => t.points > 0);
  final unit = anyPoints ? SprintBurndownUnit.points : SprintBurndownUnit.tasks;
  int weight(SprintTaskFact t) => anyPoints ? t.points : 1;
  final total = tasks.fold<int>(0, (sum, t) => sum + weight(t));
  final days = start.daysUntil(end) + 1;
  final out = <SprintBurndownPoint>[];
  for (var i = 0; i < days; i++) {
    final day = start.addDays(i);
    final ideal = days <= 1 ? 0.0 : total * (days - 1 - i) / (days - 1);
    int? actual;
    if (!day.isAfter(today)) {
      var done = 0;
      for (final t in tasks) {
        if (!t.done) continue;
        final when = t.completedOn ?? today;
        if (!when.isAfter(day)) done += weight(t);
      }
      actual = total - done;
    }
    out.add(SprintBurndownPoint(day: day, ideal: ideal, actual: actual));
  }
  return (unit: unit, total: total, points: out);
}

/// What one finished sprint delivered.
final class SprintResult {
  const SprintResult({
    required this.id,
    required this.name,
    required this.committedPoints,
    required this.donePoints,
    required this.committedTasks,
    required this.doneTasks,
  });

  final String id;
  final String name;
  final int committedPoints;
  final int donePoints;
  final int committedTasks;
  final int doneTasks;
}

/// The mean of what the last [last] sprints delivered, in points, or null with
/// no history. Rounded to one decimal place.
double? averageVelocity(List<SprintResult> history, {int last = 3}) {
  if (history.isEmpty) return null;
  final recent =
      history.length <= last ? history : history.sublist(history.length - last);
  final sum = recent.fold<int>(0, (s, r) => s + r.donePoints);
  return (sum * 10 / recent.length).round() / 10;
}
