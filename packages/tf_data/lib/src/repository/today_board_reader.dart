/// Read-only queries of the Today dashboard panels (P12-T02): the day's
/// schedule, the month's markers for the mini calendar, and project progress.
///
/// Nothing here writes. Each live read is a watch on its own trigger query
/// whose SQL text is unique to that read: Drift shares one stream between
/// watches with the same SQL text and variables, and the shared stream keeps
/// the tables of whichever watch came first, so two reads that only differ in
/// what they read from must never share a text (a `SELECT 1` used for both
/// would stop one of them refreshing).
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'scheduling_repository.dart';

/// What put an entry on the day's schedule.
enum TodayScheduleKind {
  /// A task with a due time today.
  dueAt,

  /// A task planned into a time block today.
  block,

  /// A focus phase that already ran today.
  focus,
}

/// One timed entry of the day, in floating local minutes.
final class TodayScheduleEntry {
  const TodayScheduleEntry({
    required this.kind,
    required this.id,
    required this.title,
    required this.startMinute,
    this.endMinute,
    this.done = false,
    this.priority,
    this.projectId,
  });

  final TodayScheduleKind kind;

  /// The task id, or the focus session id.
  final String id;

  /// The task title; null for a focus phase on no task.
  final String? title;

  /// Minutes after local midnight, 0..1439.
  final int startMinute;

  /// Exclusive end in minutes after midnight (a block or a focus phase); null
  /// for a due time, which is an instant.
  final int? endMinute;

  /// The task is completed, or the focus phase ran to its end.
  final bool done;
  final Priority? priority;
  final String? projectId;

  @override
  String toString() =>
      'TodayScheduleEntry(${kind.name} $title $startMinute-$endMinute)';
}

/// How many open items land on one day of the mini calendar.
final class TodayDayMarker {
  const TodayDayMarker({required this.count, required this.hasHigh});

  final int count;

  /// At least one of them is high or very high priority.
  final bool hasHigh;

  @override
  bool operator ==(Object other) =>
      other is TodayDayMarker &&
      other.count == count &&
      other.hasHigh == hasHigh;

  @override
  int get hashCode => Object.hash(count, hasHigh);

  @override
  String toString() => 'TodayDayMarker($count${hasHigh ? ', high' : ''})';
}

/// An active project with its live task counts.
final class TodayProjectProgress {
  const TodayProjectProgress({
    required this.id,
    required this.name,
    required this.colour,
    required this.open,
    required this.done,
  });

  final String id;
  final String name;
  final String? colour;
  final int open;
  final int done;

  int get total => open + done;

  /// Whole percent done, rounded down; 0 for a project with no tasks.
  int get percent => total == 0 ? 0 : done * 100 ~/ total;
}

/// Length of a planned block whose task has no estimate (the calendar uses
/// the same default).
const int todayDefaultBlockMinutes = 30;

final class TodayBoardReader {
  TodayBoardReader(this._db, this._scheduling);

  final TaskFlowDatabase _db;
  final SchedulingRepository _scheduling;

  // ── the day's schedule ──────────────────────────────────────────────────

  /// Timed tasks (a due time today), planned blocks (scheduled today with a
  /// start) and today's focus phases, by start; a task that is both due at a
  /// time and planned shows once, as its block. Live, visible tasks only:
  /// deleted, archived and template tasks never show; cancelled ones neither.
  Future<List<TodayScheduleEntry>> schedule(LocalDate day) async {
    final d = day.toString();
    final rows = await _db.customSelect(
      'SELECT id, title, status, priority, project_id, due_date, '
      'due_time_minute, scheduled_date, scheduled_start_minute, '
      'estimate_minutes FROM tasks '
      'WHERE deleted_at IS NULL AND is_template = 0 AND is_archived = 0 '
      "AND status <> 'cancelled' "
      'AND ((scheduled_date = ?1 AND scheduled_start_minute IS NOT NULL) '
      'OR (due_date = ?1 AND due_time_minute IS NOT NULL))',
      variables: [Variable<String>(d)],
      readsFrom: {_db.tasks},
    ).get();
    final out = <TodayScheduleEntry>[];
    for (final r in rows) {
      final done = r.read<String>('status') == TaskStatus.completed.dbValue;
      final priority = Priority.fromDb(r.read<String>('priority'));
      final start = r.read<int?>('scheduled_start_minute');
      final block = r.read<String?>('scheduled_date') == d && start != null;
      if (block) {
        final length = r.read<int?>('estimate_minutes') ?? 0;
        final end = start + (length > 0 ? length : todayDefaultBlockMinutes);
        out.add(TodayScheduleEntry(
          kind: TodayScheduleKind.block,
          id: r.read<String>('id'),
          title: r.read<String>('title'),
          startMinute: start,
          endMinute: end > minutesPerDay ? minutesPerDay : end,
          done: done,
          priority: priority,
          projectId: r.read<String?>('project_id'),
        ));
      } else {
        out.add(TodayScheduleEntry(
          kind: TodayScheduleKind.dueAt,
          id: r.read<String>('id'),
          title: r.read<String>('title'),
          startMinute: r.read<int>('due_time_minute'),
          done: done,
          priority: priority,
          projectId: r.read<String?>('project_id'),
        ));
      }
    }
    final sessions = await _db.customSelect(
      'SELECT id, task_title_snapshot, started_at, ended_at, completed '
      "FROM focus_sessions WHERE deleted_at IS NULL AND kind = 'work' "
      'AND local_date = ?',
      variables: [Variable<String>(d)],
      readsFrom: {_db.focusSessions},
    ).get();
    for (final s in sessions) {
      final start = _minuteOf(s.read<int>('started_at'));
      var end = _minuteOf(s.read<int>('ended_at'));
      // A phase that ran past midnight ends at the end of its day.
      if (end < start) end = minutesPerDay;
      out.add(TodayScheduleEntry(
        kind: TodayScheduleKind.focus,
        id: s.read<String>('id'),
        title: s.read<String?>('task_title_snapshot'),
        startMinute: start,
        endMinute: end == start ? start + 1 : end,
        done: s.read<bool>('completed'),
      ));
    }
    out.sort((a, b) {
      final byStart = a.startMinute.compareTo(b.startMinute);
      if (byStart != 0) return byStart;
      final byKind = a.kind.index.compareTo(b.kind.index);
      return byKind != 0 ? byKind : a.id.compareTo(b.id);
    });
    return out;
  }

  /// [schedule] live: re-reads after any write to tasks or focus sessions.
  Stream<List<TodayScheduleEntry>> watchSchedule(LocalDate day) => _db
      .customSelect(
        'SELECT 1 AS watch_today_board_schedule',
        readsFrom: {_db.tasks, _db.focusSessions},
      )
      .watch()
      .asyncMap((_) => schedule(day));

  static int _minuteOf(int epochMs) {
    final t = DateTime.fromMillisecondsSinceEpoch(epochMs);
    return t.hour * 60 + t.minute;
  }

  // ── the month's markers ─────────────────────────────────────────────────

  /// Open items per day of [from]..[to], counted as the calendar's month grid
  /// counts them (a task on its scheduled date, else its due date; repeating
  /// tasks per open occurrence). Days with nothing are absent.
  Future<Map<LocalDate, TodayDayMarker>> monthMarkers(
    LocalDate from,
    LocalDate to,
  ) async {
    final density = await _scheduling.dayDensity(from, to);
    final high = await _db.customSelect(
      'SELECT DISTINCT COALESCE(scheduled_date, due_date) AS day FROM tasks '
      'WHERE deleted_at IS NULL AND is_template = 0 AND is_archived = 0 '
      "AND status NOT IN ('completed', 'cancelled') "
      "AND priority IN ('high', 'very_high') "
      'AND COALESCE(scheduled_date, due_date) BETWEEN ? AND ?',
      variables: [
        Variable<String>(from.toString()),
        Variable<String>(to.toString()),
      ],
      readsFrom: {_db.tasks},
    ).get();
    final highDays = {
      for (final r in high) LocalDate.parse(r.read<String>('day')),
    };
    return {
      for (final e in density.entries)
        e.key: TodayDayMarker(
          count: e.value.count,
          hasHigh: highDays.contains(e.key),
        ),
    };
  }

  /// [monthMarkers] live: re-reads after any write to tasks, rules or
  /// overrides.
  Stream<Map<LocalDate, TodayDayMarker>> watchMonthMarkers(
    LocalDate from,
    LocalDate to,
  ) =>
      _db
          .customSelect(
            'SELECT 1 AS watch_today_board_month_markers',
            readsFrom: {
              _db.tasks,
              _db.recurrenceRules,
              _db.recurrenceOverrides,
            },
          )
          .watch()
          .asyncMap((_) => monthMarkers(from, to));

  // ── projects ────────────────────────────────────────────────────────────

  static const _projectsSql = 'SELECT p.id AS id, p.name AS name, '
      'p.colour AS colour, '
      "COALESCE(SUM(t.status NOT IN ('completed', 'cancelled')), 0) AS open, "
      "COALESCE(SUM(t.status = 'completed'), 0) AS done "
      'FROM projects p LEFT JOIN tasks t ON t.project_id = p.id '
      'AND t.deleted_at IS NULL AND t.is_template = 0 AND t.is_archived = 0 '
      "WHERE p.deleted_at IS NULL AND p.status = 'active' "
      'GROUP BY p.id, p.name, p.colour, p.position '
      "HAVING COALESCE(SUM(t.status NOT IN ('completed', 'cancelled')), 0) > 0 "
      'ORDER BY p.position, p.id LIMIT ?';

  /// Active projects that still have open work, in their order, at most
  /// [limit], with their done and open counts.
  Future<List<TodayProjectProgress>> projectProgress({int limit = 5}) async =>
      _projects(await _db.customSelect(
        _projectsSql,
        variables: [Variable<int>(limit)],
        readsFrom: {_db.projects, _db.tasks},
      ).get());

  /// [projectProgress] live.
  Stream<List<TodayProjectProgress>> watchProjectProgress({int limit = 5}) =>
      _db
          .customSelect(
            _projectsSql,
            variables: [Variable<int>(limit)],
            readsFrom: {_db.projects, _db.tasks},
          )
          .watch()
          .map(_projects);

  static List<TodayProjectProgress> _projects(List<QueryRow> rows) => [
        for (final r in rows)
          TodayProjectProgress(
            id: r.read<String>('id'),
            name: r.read<String>('name'),
            colour: r.read<String?>('colour'),
            open: r.read<int>('open'),
            done: r.read<int>('done'),
          ),
      ];
}
