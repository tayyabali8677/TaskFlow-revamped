/// The rows behind the analytics screen (S-77), as the plain records
/// tf_domain's calculators take.
///
/// Nothing here is stored and nothing is computed twice: the calculators fold
/// these lists, the reader only reads and maps.
///
/// **Local day and hour.** A task has no `completed_local_date` column; it has
/// `completed_at`, the wall-clock millis the device stamped. The local day and
/// the hour of day are taken from that instant in the zone the device is in
/// when it is read ([toLocal]), in this one place. A completion at 23:30 is a
/// completion on that day, whatever the zone is later, only while the device
/// stays in the zone it was used in; a device that changes zone re-buckets old
/// completions by the new zone. A stored local hour needs a schema column
/// (recorded in DECISIONS). Focus sessions DO store their local day
/// (`local_date`, the day the phase started on), so that is used as it is.
///
/// **Tracked time is read once.** The schema has no manual time log: tracked
/// time is the work phases of `focus_sessions`. [FocusData.sessions] and
/// [FocusData.time] are two views of the SAME rows (one pass), so a session is
/// never counted in both, and the minutes logged against a task
/// ([AnalyticsTask.loggedMinutes]) come from the same rows too. When a manual
/// time table is added, its rows join [FocusData.time] here and nowhere else.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'habit_repository.dart';
import 'task_queries.dart';

/// Work phases as the two lists the calculators take.
final class FocusData {
  const FocusData({required this.sessions, required this.time});

  /// For the focus totals, the hour heat and the mood correlation.
  final List<AnalyticsFocus> sessions;

  /// For time per project and per area. The same rows as [sessions].
  final List<AnalyticsTimeEntry> time;
}

final class AnalyticsReader {
  AnalyticsReader(
    this._db, {
    this.toLocal = DateTime.fromMillisecondsSinceEpoch,
  });

  final TaskFlowDatabase _db;

  /// Millis to a local wall-clock time. Injectable so a test can pin a zone.
  final DateTime Function(int millis) toLocal;

  LocalDate _dayOf(DateTime at) => LocalDate(at.year, at.month, at.day);

  /// Every live, non-template task, with its created day derived (see
  /// [createdAtFrom]) and its tracked minutes folded from the focus rows.
  Future<List<AnalyticsTask>> tasks({DateTime? now}) async {
    final minutes = <String, int>{};
    // The same per-session rounding as [focus], so the minutes of a task are
    // exactly the sessions listed against it (a sum of seconds rounded once
    // can differ from the sum of the rounded sessions by minutes).
    final focusRows = await _db.customSelect(
      'SELECT task_id, actual_seconds AS s FROM focus_sessions '
      "WHERE deleted_at IS NULL AND kind = 'work' AND task_id IS NOT NULL "
      'AND actual_seconds > 0',
      readsFrom: {_db.focusSessions},
    ).get();
    for (final r in focusRows) {
      final id = r.read<String>('task_id');
      minutes[id] = (minutes[id] ?? 0) + (r.read<int>('s') / 60).round();
    }
    final rows = await _db.customSelect(
      'SELECT t.id, t.status, t.priority, t.due_date, t.completed_at, '
      't.estimate_minutes, t.project_id, t.category, t.legacy_json, '
      't.updated_at, p.area_id AS area_id '
      'FROM tasks t LEFT JOIN projects p ON p.id = t.project_id '
      'WHERE t.deleted_at IS NULL AND t.is_template = 0',
      readsFrom: {_db.tasks, _db.projects},
    ).get();
    final limit = now ?? DateTime.now();
    return [
      for (final r in rows)
        () {
          final status = TaskStatus.fromDb(r.read<String>('status'));
          final id = r.read<String>('id');
          final created = createdAtFrom(
            id: id,
            legacyJson: r.read<String?>('legacy_json'),
            updatedAtMillis: r.read<int>('updated_at'),
            now: limit,
          ).toLocal();
          final doneAt = r.read<int?>('completed_at');
          final done = status == TaskStatus.completed && doneAt != null
              ? toLocal(doneAt)
              : null;
          final due = r.read<String?>('due_date');
          return AnalyticsTask(
            id: id,
            status: status,
            priority: Priority.fromDb(r.read<String>('priority')),
            createdOn: _dayOf(created),
            dueDate: due == null ? null : LocalDate.tryParse(due),
            completedOn: done == null ? null : _dayOf(done),
            completedHour: done?.hour,
            estimateMinutes: r.read<int?>('estimate_minutes'),
            loggedMinutes: minutes[id] ?? 0,
            projectId: r.read<String?>('project_id'),
            areaId: r.read<String?>('area_id'),
            category: r.read<String?>('category'),
          );
        }(),
    ];
  }

  /// How many tasks were completed and how many habit days were logged on each
  /// local day of [from]..[to] (the year heatmap, S-23).
  ///
  /// Tasks: live, non-template, status completed with a `completed_at`; the
  /// local day is taken with [toLocal] exactly as in [tasks], so a completion
  /// at 23:30 counts on its own day in any zone. The SQL window is widened by
  /// two days on each side (no zone is further than 14 hours from UTC) and the
  /// exact filter is made on the local day. Habits: every live completion of a
  /// live habit (archived habits keep their history), counted on its stored
  /// local date. Days with nothing are absent from the maps.
  Future<({Map<LocalDate, int> tasks, Map<LocalDate, int> habits})>
      completionDays(LocalDate from, LocalDate to) async {
    const margin = 2 * Duration.millisecondsPerDay;
    final lo =
        DateTime.utc(from.year, from.month, from.day).millisecondsSinceEpoch -
            margin;
    final hi = DateTime.utc(to.year, to.month, to.day).millisecondsSinceEpoch +
        Duration.millisecondsPerDay +
        margin;
    final taskRows = await _db.customSelect(
      'SELECT completed_at FROM tasks WHERE deleted_at IS NULL '
      "AND is_template = 0 AND status = 'completed' "
      'AND completed_at IS NOT NULL AND completed_at >= ? '
      'AND completed_at < ?',
      variables: [Variable<int>(lo), Variable<int>(hi)],
      readsFrom: {_db.tasks},
    ).get();
    final tasksByDay = <LocalDate, int>{};
    for (final r in taskRows) {
      final day = _dayOf(toLocal(r.read<int>('completed_at')));
      if (day.isBefore(from) || day.isAfter(to)) continue;
      tasksByDay[day] = (tasksByDay[day] ?? 0) + 1;
    }
    final habitRows = await _db.customSelect(
      'SELECT c.date AS d, COUNT(*) AS n FROM habit_completions c '
      'JOIN habits h ON h.id = c.habit_id '
      'WHERE c.deleted_at IS NULL AND h.deleted_at IS NULL '
      'AND c.date >= ? AND c.date <= ? GROUP BY c.date',
      variables: [
        Variable<String>(from.toString()),
        Variable<String>(to.toString()),
      ],
      readsFrom: {_db.habitCompletions, _db.habits},
    ).get();
    final habitsByDay = <LocalDate, int>{};
    for (final r in habitRows) {
      final day = LocalDate.tryParse(r.read<String>('d'));
      if (day != null) habitsByDay[day] = r.read<int>('n');
    }
    return (tasks: tasksByDay, habits: habitsByDay);
  }

  /// Minutes of focus on each local day of [from]..[to] (the heatmap's focus
  /// metric, P16): live work phases with time in them, each rounded to whole
  /// minutes exactly as [focus] does, so the heatmap and the Focus and
  /// analytics screens agree on every day.
  ///
  /// The day is the session's stored `local_date` (D11: the day the phase
  /// started on, stamped in the zone it ran in), as in [focus]. A stored day
  /// that cannot be read falls back to the local day of `started_at` through
  /// [toLocal]. Days with nothing are absent.
  Future<Map<LocalDate, int>> focusMinutesByDay(
    LocalDate from,
    LocalDate to,
  ) async {
    const margin = 2 * Duration.millisecondsPerDay;
    final lo =
        DateTime.utc(from.year, from.month, from.day).millisecondsSinceEpoch -
            margin;
    final hi = DateTime.utc(to.year, to.month, to.day).millisecondsSinceEpoch +
        Duration.millisecondsPerDay +
        margin;
    final rows = await _db.customSelect(
      'SELECT local_date, actual_seconds, started_at FROM focus_sessions '
      "WHERE deleted_at IS NULL AND kind = 'work' AND actual_seconds > 0 "
      'AND ((local_date >= ? AND local_date <= ?) '
      'OR (started_at >= ? AND started_at < ?))',
      variables: [
        Variable<String>(from.toString()),
        Variable<String>(to.toString()),
        Variable<int>(lo),
        Variable<int>(hi),
      ],
      readsFrom: {_db.focusSessions},
    ).get();
    final out = <LocalDate, int>{};
    for (final r in rows) {
      final day = LocalDate.tryParse(r.read<String>('local_date')) ??
          _dayOf(toLocal(r.read<int>('started_at')));
      if (day.isBefore(from) || day.isAfter(to)) continue;
      final minutes = (r.read<int>('actual_seconds') / 60).round();
      if (minutes <= 0) continue;
      out[day] = (out[day] ?? 0) + minutes;
    }
    return out;
  }

  /// Work phases with any time in them, read once.
  Future<FocusData> focus() async {
    final rows = await _db.customSelect(
      'SELECT f.local_date, f.actual_seconds, f.started_at, f.task_id, '
      't.project_id AS project_id, p.area_id AS area_id '
      'FROM focus_sessions f '
      'LEFT JOIN tasks t ON t.id = f.task_id '
      'LEFT JOIN projects p ON p.id = t.project_id '
      "WHERE f.deleted_at IS NULL AND f.kind = 'work' "
      'AND f.actual_seconds > 0',
      readsFrom: {_db.focusSessions, _db.tasks, _db.projects},
    ).get();
    final sessions = <AnalyticsFocus>[];
    final time = <AnalyticsTimeEntry>[];
    for (final r in rows) {
      final day = LocalDate.tryParse(r.read<String>('local_date'));
      if (day == null) continue;
      final minutes = (r.read<int>('actual_seconds') / 60).round();
      if (minutes <= 0) continue;
      final project = r.read<String?>('project_id');
      sessions.add(
        AnalyticsFocus(
          date: day,
          minutes: minutes,
          startHour: toLocal(r.read<int>('started_at')).hour,
          projectId: project,
          taskId: r.read<String?>('task_id'),
        ),
      );
      time.add(
        AnalyticsTimeEntry(
          date: day,
          minutes: minutes,
          projectId: project,
          areaId: r.read<String?>('area_id'),
        ),
      );
    }
    return FocusData(sessions: sessions, time: time);
  }

  /// One mood per day in [from]..[to].
  Future<List<AnalyticsMood>> moods(LocalDate from, LocalDate to) async {
    final rows = await _db.customSelect(
      'SELECT date, level FROM mood_logs WHERE deleted_at IS NULL '
      'AND date >= ? AND date <= ?',
      variables: [
        Variable<String>(from.toString()),
        Variable<String>(to.toString()),
      ],
      readsFrom: {_db.moodLogs},
    ).get();
    return [
      for (final r in rows)
        if (LocalDate.tryParse(r.read<String>('date')) case final d?)
          AnalyticsMood(date: d, mood: r.read<int>('level')),
    ];
  }

  /// One row per scheduled habit day in [from]..[to] that is over (before
  /// [today]) or done. A skipped day is marked, not counted.
  Future<List<AnalyticsHabitDay>> habitDays(
    LocalDate from,
    LocalDate to, {
    required LocalDate today,
  }) async {
    final habits = await (_db.select(_db.habits)
          ..where((h) => h.deletedAt.isNull() & h.archived.equals(false)))
        .get();
    if (habits.isEmpty) return const [];
    final lo = from.toString();
    final hi = to.toString();
    final done = <String, Set<LocalDate>>{};
    for (final r in await _db.customSelect(
      'SELECT habit_id, date FROM habit_completions WHERE deleted_at IS NULL '
      'AND date >= ? AND date <= ?',
      variables: [Variable<String>(lo), Variable<String>(hi)],
      readsFrom: {_db.habitCompletions},
    ).get()) {
      final d = LocalDate.tryParse(r.read<String>('date'));
      if (d != null) (done[r.read<String>('habit_id')] ??= {}).add(d);
    }
    final skipped = <String, Set<LocalDate>>{};
    for (final r in await _db.customSelect(
      'SELECT habit_id, date FROM habit_skips WHERE deleted_at IS NULL '
      'AND date >= ? AND date <= ?',
      variables: [Variable<String>(lo), Variable<String>(hi)],
      readsFrom: {_db.habitSkips},
    ).get()) {
      final d = LocalDate.tryParse(r.read<String>('date'));
      if (d != null) (skipped[r.read<String>('habit_id')] ??= {}).add(d);
    }
    final out = <AnalyticsHabitDay>[];
    for (final h in habits) {
      final schedule = HabitRepository.scheduleOf(h);
      var day = h.startDate.isAfter(from) ? h.startDate : from;
      while (!day.isAfter(to)) {
        if (schedule.isScheduledOn(day)) {
          final isDone = done[h.id]?.contains(day) ?? false;
          if (day.isBefore(today) || isDone) {
            out.add(
              AnalyticsHabitDay(
                habitId: h.id,
                date: day,
                done: isDone,
                skipped: !isDone && (skipped[h.id]?.contains(day) ?? false),
              ),
            );
          }
        }
        day = day.addDays(1);
      }
    }
    return out;
  }

  /// Names for the ids the calculators return, by kind: `project`, `area`,
  /// `habit`. A deleted row is not listed, so its time reads as "no project".
  Future<Map<String, String>> names(String kind) async {
    final table = switch (kind) {
      'project' => 'projects',
      'area' => 'areas',
      'habit' => 'habits',
      _ => throw ArgumentError.value(kind, 'kind'),
    };
    final rows = await _db.customSelect(
      'SELECT id, name AS n FROM $table WHERE deleted_at IS NULL',
      readsFrom: {
        switch (kind) {
          'project' => _db.projects,
          'area' => _db.areas,
          _ => _db.habits,
        },
      },
    ).get();
    return {for (final r in rows) r.read<String>('id'): r.read<String>('n')};
  }

  /// Goals that are not abandoned, with their key results, over the quarter
  /// they belong to.
  Future<List<AnalyticsGoal>> goals() async {
    final goals = await (_db.select(_db.goals)
          ..where(
              (g) => g.deletedAt.isNull() & g.status.isNotValue('abandoned')))
        .get();
    final out = <AnalyticsGoal>[];
    for (final g in goals) {
      final m = RegExp(r'^(\d{4})-Q([1-4])$').firstMatch(g.quarter);
      if (m == null) continue;
      final year = int.parse(m.group(1)!);
      final q = int.parse(m.group(2)!);
      final start = LocalDate(year, (q - 1) * 3 + 1, 1);
      final end = LocalDate(year, q * 3, 1).endOfMonth;
      final krs = await (_db.select(_db.keyResults)
            ..where((k) => k.goalId.equals(g.id) & k.deletedAt.isNull()))
          .get();
      out.add(
        AnalyticsGoal(
          id: g.id,
          name: g.title,
          start: start,
          end: end,
          keyResults: [
            for (final k in krs)
              (current: k.currentValue, target: k.targetValue),
          ],
        ),
      );
    }
    return out;
  }
}
