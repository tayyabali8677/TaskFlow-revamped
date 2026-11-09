/// Time blocks: scheduling a task on a day at a time (P3-T03).
///
/// A block is not a row of its own. It is three fields of the task:
/// `scheduled_date`, `scheduled_start_minute` and `estimate_minutes` (the
/// length). Moving a block is therefore an ordinary Class 1 field edit, which
/// merges against a concurrent title change on another device instead of
/// competing with it.
///
/// Same boundary as `TaskRepository`: every write stamps here, every read
/// filters tombstones here. Overlapping blocks are allowed (the layout packs
/// them into columns); only energy zones forbid overlap.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'recurrence_rule_repository.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Where a task sits in the calendar: the three fields of a block.
final class TaskSchedule {
  const TaskSchedule({this.date, this.startMinute, this.estimateMinutes});

  /// The day. Null means the task has no day of its own.
  final LocalDate? date;

  /// Minutes after local midnight (0..1439). Null with a date means all-day.
  final int? startMinute;

  /// The length in minutes. Null means the layout's default block length.
  final int? estimateMinutes;

  bool get hasBlock => date != null && startMinute != null;

  @override
  bool operator ==(Object other) =>
      other is TaskSchedule &&
      other.date == date &&
      other.startMinute == startMinute &&
      other.estimateMinutes == estimateMinutes;

  @override
  int get hashCode => Object.hash(date, startMinute, estimateMinutes);

  @override
  String toString() => 'TaskSchedule($date @$startMinute +$estimateMinutes)';
}

/// What a scheduling write did: the fields before and after, and the clock the
/// write left on the task. Hand it to [SchedulingRepository.undo].
final class ScheduleChange {
  const ScheduleChange({
    required this.taskId,
    required this.before,
    required this.after,
    required this.hlc,
  });

  final String taskId;
  final TaskSchedule before;
  final TaskSchedule after;

  /// The task's `hlc` right after the write. An undo only applies while the
  /// task still carries it.
  final String hlc;
}

/// Thrown by [SchedulingRepository.undo] when the task was edited or deleted
/// since the change, so reverting would overwrite someone's newer work.
final class ScheduleUndoRefused extends StateError {
  ScheduleUndoRefused(String taskId)
      : super('Schedule of task $taskId not reverted: it changed since.');
}

/// What one calendar day holds, derived on every read (never stored).
final class DayDensity {
  const DayDensity({required this.count, required this.weightedPriority});

  /// Open tasks and open recurring occurrences landing on the day.
  final int count;

  /// The sum of [weightOf] over them.
  final int weightedPriority;

  /// 5 for very high down to 1 for very low.
  static int weightOf(Priority p) => 5 - p.rank;

  @override
  bool operator ==(Object other) =>
      other is DayDensity &&
      other.count == count &&
      other.weightedPriority == weightedPriority;

  @override
  int get hashCode => Object.hash(count, weightedPriority);

  @override
  String toString() => 'DayDensity($count, weight $weightedPriority)';
}

/// Reads and writes the calendar side of tasks.
final class SchedulingRepository {
  SchedulingRepository(this._db, this._sync)
      : _rules = RecurrenceRuleRepository(
          _db,
          _sync,
          TombstoneService(_db, _sync),
        );

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final RecurrenceRuleRepository _rules;

  // ── writes ──────────────────────────────────────────────────────────────

  /// Puts [taskId] on [date] at [startMinute]. [estimateMinutes] sets the
  /// length; left out, the task keeps the estimate it has.
  ///
  /// Throws [ArgumentError] for a start outside 0..1439 or a length outside
  /// 1..1440, and [StateError] for a task that does not exist or is deleted.
  /// Nothing is written in either case.
  Future<ScheduleChange> scheduleBlock(
    String taskId, {
    required LocalDate date,
    required int startMinute,
    int? estimateMinutes,
  }) async {
    _checkStart(startMinute);
    if (estimateMinutes != null) _checkLength(estimateMinutes);
    return _apply(
      taskId,
      (_) => (
        date: Value(date),
        start: Value(startMinute),
        estimate: estimateMinutes == null
            ? const Value<int?>.absent()
            : Value(estimateMinutes),
      ),
    );
  }

  /// Moves an existing block to [date] and [startMinute], keeping its length.
  /// A [StateError] if the task has no block to move.
  Future<ScheduleChange> moveBlock(
    String taskId, {
    required LocalDate date,
    required int startMinute,
  }) async {
    _checkStart(startMinute);
    return _apply(taskId, (current) {
      if (!current.hasBlock) {
        throw StateError('Task $taskId has no block to move.');
      }
      return (
        date: Value(date),
        start: Value(startMinute),
        estimate: const Value<int?>.absent(),
      );
    });
  }

  /// Sets the start and the length of an existing block and leaves its day
  /// alone (the block editor). Writing the day as well would put a block that
  /// moved to another day while the editor was open back where it was drawn.
  /// A [StateError] if the task has no block (it was taken off the calendar
  /// meanwhile): nothing is written.
  Future<ScheduleChange> editBlock(
    String taskId, {
    required int startMinute,
    required int estimateMinutes,
  }) async {
    _checkStart(startMinute);
    _checkLength(estimateMinutes);
    return _apply(taskId, (current) {
      if (!current.hasBlock) {
        throw StateError('Task $taskId has no block to edit.');
      }
      return (
        date: const Value<LocalDate?>.absent(),
        start: Value(startMinute),
        estimate: Value(estimateMinutes),
      );
    });
  }

  /// Changes only the length of the block (the drag handle, 01 S-06).
  Future<ScheduleChange> resizeBlock(
    String taskId, {
    required int estimateMinutes,
  }) async {
    _checkLength(estimateMinutes);
    return _apply(
      taskId,
      (_) => (
        date: const Value<LocalDate?>.absent(),
        start: const Value<int?>.absent(),
        estimate: Value(estimateMinutes),
      ),
    );
  }

  /// Takes the task off the calendar: clears the start and, unless [keepDate],
  /// the day too (keeping it leaves the task all-day on that date). The
  /// estimate stays: it is the task's, not the block's.
  Future<ScheduleChange> unschedule(String taskId, {bool keepDate = false}) {
    return _apply(
      taskId,
      (_) => (
        date: keepDate
            ? const Value<LocalDate?>.absent()
            : const Value<LocalDate?>(null),
        start: const Value<int?>(null),
        estimate: const Value<int?>.absent(),
      ),
    );
  }

  /// Reverts [change], as a new stamped write.
  ///
  /// Refused with [ScheduleUndoRefused], writing nothing, if the task was
  /// edited, rescheduled again or deleted since: the guard is the clock the
  /// change left behind. That also makes a second undo of the same change
  /// refuse.
  Future<void> undo(ScheduleChange change) {
    return _db.transaction(() async {
      final row = await _find(change.taskId);
      if (row == null || row.hlc != change.hlc) {
        throw ScheduleUndoRefused(change.taskId);
      }
      await _write(
        row,
        date: Value(change.before.date),
        start: Value(change.before.startMinute),
        estimate: Value(change.before.estimateMinutes),
      );
    });
  }

  Future<ScheduleChange> _apply(
    String taskId,
    ({
      Value<LocalDate?> date,
      Value<int?> start,
      Value<int?> estimate,
    })
            Function(TaskSchedule current)
        patchFor,
  ) {
    return _db.transaction(() async {
      final row = await _find(taskId);
      if (row == null) {
        throw StateError('Task $taskId does not exist or is deleted.');
      }
      final before = _scheduleOf(row);
      final patch = patchFor(before);
      final after = TaskSchedule(
        date: patch.date.present ? patch.date.value : before.date,
        startMinute:
            patch.start.present ? patch.start.value : before.startMinute,
        estimateMinutes: patch.estimate.present
            ? patch.estimate.value
            : before.estimateMinutes,
      );
      if (after == before) {
        // Nothing to say to sync: no stamp for a write that changes nothing.
        return ScheduleChange(
          taskId: taskId,
          before: before,
          after: after,
          hlc: row.hlc,
        );
      }
      final hlc = await _write(
        row,
        date: patch.date,
        start: patch.start,
        estimate: patch.estimate,
      );
      return ScheduleChange(
        taskId: taskId,
        before: before,
        after: after,
        hlc: hlc,
      );
    });
  }

  Future<String> _write(
    TaskRow row, {
    required Value<LocalDate?> date,
    required Value<int?> start,
    required Value<int?> estimate,
  }) async {
    final stamp = _sync.stamp();
    await (_db.update(_db.tasks)..where((t) => t.id.equals(row.id))).write(
      TasksCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        scheduledDate: date,
        scheduledStartMinute: start,
        estimateMinutes: estimate,
      ),
    );
    return stamp.hlcSql;
  }

  Future<TaskRow?> _find(String id) => (_db.select(_db.tasks)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  TaskSchedule _scheduleOf(TaskRow r) => TaskSchedule(
        date: r.scheduledDate,
        startMinute: r.scheduledStartMinute,
        estimateMinutes: r.estimateMinutes,
      );

  void _checkStart(int minute) {
    if (minute < 0 || minute >= minutesPerDay) {
      throw ArgumentError.value(minute, 'startMinute', 'must be 0..1439');
    }
  }

  void _checkLength(int minutes) {
    if (minutes < 1 || minutes > minutesPerDay) {
      throw ArgumentError.value(minutes, 'estimateMinutes', 'must be 1..1440');
    }
  }

  // ── reads ───────────────────────────────────────────────────────────────

  /// The common visibility rule: live, not a recurring-template host, not
  /// archived. Same as `TaskRepository`'s lists.
  Expression<bool> _visible($TasksTable t) =>
      t.deletedAt.isNull() &
      t.isTemplate.equals(false) &
      t.isArchived.equals(false);

  Expression<bool> _open($TasksTable t) =>
      t.status.isNotInValues([TaskStatus.completed, TaskStatus.cancelled]);

  /// Tasks with a scheduled date in [from]..[to] (inclusive), oldest day
  /// first; within a day the timed ones by start, then all-day ones. Live,
  /// visible tasks of any status (the calendar shows done blocks struck
  /// through). Re-emits on any change to the tasks.
  Stream<List<TaskRow>> watchScheduledBetween(LocalDate from, LocalDate to) {
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            _visible(t) &
            t.scheduledDate.isBiggerOrEqual(Variable<String>(from.toString())) &
            t.scheduledDate.isSmallerOrEqual(Variable<String>(to.toString())),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(t.scheduledDate),
        (t) => OrderingTerm.asc(t.scheduledStartMinute.isNull()),
        (t) => OrderingTerm.asc(t.scheduledStartMinute),
        (t) => OrderingTerm.asc(t.position),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return query.watch();
  }

  /// Everything the calendar shows between [from] and [to] (inclusive): tasks
  /// on their scheduled date, and tasks with no scheduled date on their due
  /// date (the all-day row and the month grid). Live, visible tasks of any
  /// status. The order is by id; callers group and sort for their view.
  Stream<List<TaskRow>> watchOnCalendarBetween(LocalDate from, LocalDate to) {
    final f = Variable<String>(from.toString());
    final t = Variable<String>(to.toString());
    final query = _db.select(_db.tasks)
      ..where(
        (r) =>
            _visible(r) &
            ((r.scheduledDate.isBiggerOrEqual(f) &
                    r.scheduledDate.isSmallerOrEqual(t)) |
                (r.scheduledDate.isNull() &
                    r.dueDate.isBiggerOrEqual(f) &
                    r.dueDate.isSmallerOrEqual(t))),
      )
      ..orderBy([(r) => OrderingTerm.asc(r.id)]);
    return query.watch();
  }

  /// The tray of the daily plan: open tasks due on [date] or flagged for it
  /// that have no start time yet.
  Stream<List<TaskRow>> watchUnscheduledFor(LocalDate date) {
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            _visible(t) &
            _open(t) &
            t.scheduledStartMinute.isNull() &
            (t.dueDate.equalsValue(date) | t.scheduledDate.equalsValue(date)),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(t.position),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return query.watch();
  }

  /// How full each day of [from]..[to] is, for the month grid. Days with
  /// nothing are absent from the map.
  ///
  /// A task counts on its scheduled date, or on its due date when it has no
  /// scheduled one; a recurring series counts each open occurrence on the day
  /// it lands on (skips and reschedules honoured). Closed items, templates,
  /// archived and deleted tasks do not count.
  Future<Map<LocalDate, DayDensity>> dayDensity(
    LocalDate from,
    LocalDate to,
  ) async {
    final counts = <LocalDate, int>{};
    final weights = <LocalDate, int>{};
    void add(LocalDate day, Priority p) {
      counts[day] = (counts[day] ?? 0) + 1;
      weights[day] = (weights[day] ?? 0) + DayDensity.weightOf(p);
    }

    final f = from.toString();
    final t = to.toString();
    final rows = await _db.customSelect(
      'SELECT scheduled_date, due_date, priority FROM tasks '
      'WHERE deleted_at IS NULL AND is_template = 0 AND is_archived = 0 '
      "AND status NOT IN ('completed', 'cancelled') "
      'AND ((scheduled_date BETWEEN ? AND ?) '
      'OR (scheduled_date IS NULL AND due_date BETWEEN ? AND ?))',
      variables: [
        Variable<String>(f),
        Variable<String>(t),
        Variable<String>(f),
        Variable<String>(t),
      ],
      readsFrom: {_db.tasks},
    ).get();
    for (final r in rows) {
      final day =
          r.read<String?>('scheduled_date') ?? r.read<String>('due_date');
      add(LocalDate.parse(day), Priority.fromDb(r.read<String>('priority')));
    }

    for (final series in await _rules.listSeries()) {
      final occurrences = OccurrenceProjector.project(
        binding: series.binding,
        template: series.snapshot,
        from: from,
        to: to,
        overrides: series.overrides,
        openOnly: true,
      );
      for (final o in occurrences) {
        add(o.effectiveDate, o.occurrence.priority);
      }
    }

    return {
      for (final day in counts.keys)
        day: DayDensity(count: counts[day]!, weightedPriority: weights[day]!),
    };
  }

  /// [dayDensity] as a live stream: re-emits on any write to tasks, rules or
  /// overrides.
  Stream<Map<LocalDate, DayDensity>> watchDayDensity(
    LocalDate from,
    LocalDate to,
  ) =>
      _db
          .customSelect(
            'SELECT 1 AS watch_scheduling',
            readsFrom: {
              _db.tasks,
              _db.recurrenceRules,
              _db.recurrenceOverrides,
            },
          )
          .watch()
          .asyncMap((_) => dayDensity(from, to));
}
