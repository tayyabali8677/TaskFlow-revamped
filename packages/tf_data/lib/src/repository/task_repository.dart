/// The task repository: the first per-entity repository in `tf_data`, and the
/// pattern every later one follows.
///
/// This is the boundary `README.md`'s architecture table calls `tf_data`:
/// "the only thing features may call for persistence." Nothing above this
/// file may touch Drift directly. Two rules make that enforceable rather than
/// aspirational, per `docs/specs/04-SYNC-READINESS.md` section 11:
///
/// * **Every write stamps the tracking columns here, and nowhere else.** A
///   caller supplies domain fields; this file supplies `hlc`, `updated_at`
///   and `last_device_id` from [SyncContext]. There is no code path that lets
///   a caller pass its own.
/// * **Every read filters tombstones here, and nowhere else.** A caller
///   cannot forget to add `deleted_at IS NULL`, because it never writes the
///   query.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import '../import/task_number_allocator.dart';
import 'sync_context.dart';
import 'task_queries.dart';
import 'listener_guard.dart';
import 'tombstones.dart';
import 'write_events.dart';
import '../util/coalesce.dart';

/// Reads and writes for the `tasks` table.
final class TaskRepository {
  TaskRepository(
    this._db,
    this._sync,
    this._tombstones, {
    this.listener,
    ListenerGuard? guard,
    TextCollator? collator,
  })  : _guard = guard ?? ListenerGuard(_db),
        _collator = collator ?? TextCollator.root;

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Orders titles for a by-title sort (P9-T05). The database stays `BINARY`;
  /// the app passes the collator of the active locale.
  final TextCollator _collator;

  /// Told about every local create, change, delete and restore, inside the
  /// writing transaction (`write_events.dart`): the award pipeline, the
  /// automation runner and the activity log. Never called for a change that
  /// arrived by sync, which does not go through this class.
  final TaskWriteListener? listener;

  /// Runs every listener call in a savepoint of its own and catches what it
  /// throws, so a failing listener never costs the write (`listener_guard.dart`).
  final ListenerGuard _guard;

  Future<void> _notify(
    String event,
    Future<void> Function(TaskWriteListener l) call,
  ) async {
    final l = listener;
    if (l == null) return;
    await _guard.run('TaskWriteListener.$event', () => call(l));
  }

  /// Creates a task, stamping its tracking columns and allocating its
  /// human-facing number.
  ///
  /// Wrapped in a transaction because number allocation reads the current
  /// maximum and then writes past it: without one, two creates racing on the
  /// same device could read the same maximum and collide on the `UNIQUE
  /// (task_number)` constraint.
  Future<TaskRow> create({
    String? projectId,
    required String title,
    String? notes,
    TaskStatus status = TaskStatus.notStarted,
    Priority priority = Priority.medium,
    LocalDate? dueDate,
    LocalDate? scheduledDate,
    LocalDate? startDate,
    int? dueTimeMinute,
    int? estimateMinutes,
    bool isSomeday = false,
    bool isPinned = false,
    String? category,
    int position = 0,
    String? id,
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'cannot be blank');
    }
    TaskPatch(
      dueTimeMinute: Value(dueTimeMinute),
      estimateMinutes: Value(estimateMinutes),
    ).validate();

    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final taskId = id ?? Uuid.v7().toString();
      final taskNumber = await _numbers.next();

      await _db.into(_db.tasks).insert(
            TasksCompanion.insert(
              id: taskId,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              projectId: Value(projectId),
              taskNumber: taskNumber,
              title: title,
              notes: Value(notes),
              status: status,
              priority: priority,
              dueDate: Value(dueDate),
              scheduledDate: Value(scheduledDate),
              startDate: Value(startDate),
              dueTimeMinute: Value(dueTimeMinute),
              estimateMinutes: Value(estimateMinutes),
              isSomeday: Value(isSomeday),
              isPinned: Value(isPinned),
              category: Value(category),
              position: Value(position),
            ),
          );
      final created = (await find(taskId))!;
      await _notify('onTaskCreated', (l) => l.onTaskCreated(created));
      return created;
    });
  }

  /// The live task with [id], or null if it does not exist or is tombstoned.
  Future<TaskRow?> find(String id) => (_db.select(_db.tasks)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// Every live task in [projectId], ordered by position.
  ///
  /// [projectId] null returns tasks that belong to **no** project — the
  /// inbox/someday case — never every task regardless of project. An
  /// unfiltered listing is a different query and should ask for one
  /// explicitly rather than this silently becoming it.
  Future<List<TaskRow>> listForProject(String? projectId) {
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            (projectId == null
                ? t.projectId.isNull()
                : t.projectId.equals(projectId)) &
            _visible(t),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.position)]);
    return query.get();
  }

  /// Every live, unfinished task due on or before [today], most urgent first.
  ///
  /// "Unfinished" means status other than `completed` and `cancelled`. Tasks
  /// with no due date are not included: overdue is a statement about a date.
  /// Ordered by due date, then priority rank (most urgent first), then
  /// `position`.
  ///
  /// The comparison is on the stored ISO text, which sorts lexicographically in
  /// calendar order (see `LocalDateConverter`), so no `DateTime` is involved
  /// and the result cannot shift with the device timezone.
  Future<List<TaskRow>> listDueOrOverdue(LocalDate today) =>
      _dueOrOverdueQuery(today).get();

  /// [listDueOrOverdue] as a live stream: emits the current result, then again
  /// whenever a write to `tasks` changes it (a task completed, deleted, moved
  /// to another date, or created). Same filter and ordering as the one-shot.
  Stream<List<TaskRow>> watchDueOrOverdue(LocalDate today) =>
      _dueOrOverdueQuery(today).watch();

  /// Live count of tasks that were completed at or after [sinceMillis] and are
  /// due on or before [dueOnOrBefore]. The Today screen uses it to tell "all
  /// done" (work was finished today) from "nothing due".
  ///
  /// [sinceMillis] is a UTC instant; the caller derives it from the start of
  /// the local day, since only the caller knows the device's timezone.
  Stream<int> watchCompletedSince({
    required LocalDate dueOnOrBefore,
    required int sinceMillis,
  }) {
    final count = _db.tasks.id.count();
    final query = _db.selectOnly(_db.tasks)
      ..addColumns([count])
      ..where(
        _visible(_db.tasks) &
            _db.tasks.status.equalsValue(TaskStatus.completed) &
            _db.tasks.dueDate.isNotNull() &
            _db.tasks.dueDate
                .isSmallerOrEqual(Variable<String>(dueOnOrBefore.toString())) &
            _db.tasks.completedAt.isBiggerOrEqualValue(sinceMillis),
      );
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  /// Live tasks completed at or after [fromMillis] and before [toMillis]
  /// (UTC instants; the caller derives them from local midnights, since only
  /// it knows the timezone), oldest completion first. The weekly review's
  /// "what got done".
  Future<List<TaskRow>> listCompletedBetween({
    required int fromMillis,
    required int toMillis,
  }) =>
      (_db.select(_db.tasks)
            ..where(
              (t) =>
                  _visible(t) &
                  t.status.equalsValue(TaskStatus.completed) &
                  t.completedAt.isBiggerOrEqualValue(fromMillis) &
                  t.completedAt.isSmallerThanValue(toMillis),
            )
            ..orderBy([
              (t) => OrderingTerm.asc(t.completedAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .get();

  /// Live completed tasks, newest completion first, at most [limit]: the
  /// logbook (S-14). Archived, deleted and template rows are not listed (the
  /// same `_visible` rule as every other list), nor is a task closed as
  /// cancelled. Read only: `completed_at` is the sole ordering key, ties
  /// broken by id so two tasks completed in the same millisecond keep a
  /// stable order between emissions.
  Stream<List<TaskRow>> watchCompletedNewestFirst({int limit = 300}) {
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            _visible(t) &
            t.status.equalsValue(TaskStatus.completed) &
            t.completedAt.isNotNull(),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.completedAt),
        (t) => OrderingTerm.asc(t.id),
      ])
      ..limit(limit);
    return query.watch();
  }

  /// Live, unfinished tasks whose due date or scheduled date falls on or
  /// before [to] and, when [from] is given, on or after it. A task qualifies
  /// by its scheduled date, or by its due date unless it has been scheduled
  /// after [to] (moved on to a later day, so it no longer slipped). The weekly
  /// review's "what slipped" (with [from] the
  /// week's Monday) and its carry-over candidates (without it, so overdue
  /// tasks from earlier weeks are offered too). Most urgent date first.
  Future<List<TaskRow>> listOpenWithDateIn({
    LocalDate? from,
    required LocalDate to,
  }) {
    final hi = to.toString();
    final lo = from?.toString();
    return (_db.select(_db.tasks)
          ..where((t) {
            Expression<bool> within(GeneratedColumn<String> c) =>
                c.isNotNull() &
                c.isSmallerOrEqual(Variable<String>(hi)) &
                (lo == null
                    ? const Constant(true)
                    : c.isBiggerOrEqual(Variable<String>(lo)));
            return _visible(t) &
                _open(t) &
                (within(t.scheduledDate) |
                    (within(t.dueDate) &
                        (t.scheduledDate.isNull() |
                            t.scheduledDate
                                .isSmallerOrEqual(Variable<String>(hi)))));
          })
          ..orderBy([
            // The earlier of the two dates (a missing one sorts last).
            (t) => OrderingTerm.asc(
                  const CustomExpression<String>(
                    "MIN(COALESCE(due_date, '9999-12-31'), "
                    "COALESCE(scheduled_date, '9999-12-31'))",
                  ),
                ),
            (t) => OrderingTerm.asc(t.position),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  /// Live "does any live task exist at all", in any status. Distinguishes a
  /// brand-new install from one where everything is simply not due.
  Stream<bool> watchHasAnyTask() {
    final query = _db.select(_db.tasks)
      ..where((t) => t.deletedAt.isNull() & t.isTemplate.equals(false))
      ..limit(1);
    return query.watch().map((rows) => rows.isNotEmpty);
  }

  SimpleSelectStatement<$TasksTable, TaskRow> _dueOrOverdueQuery(
    LocalDate today,
  ) {
    return _db.select(_db.tasks)
      ..where(
        (t) =>
            _visible(t) &
            t.isSomeday.equals(false) &
            t.dueDate.isNotNull() &
            t.dueDate.isSmallerOrEqual(Variable<String>(today.toString())) &
            t.status.isNotInValues([
              TaskStatus.completed,
              TaskStatus.cancelled,
            ]),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(t.dueDate),
        (t) => OrderingTerm.asc(_priorityRank(t)),
        (t) => OrderingTerm.asc(t.position),
        (t) => OrderingTerm.asc(t.taskNumber),
      ]);
  }

  /// Priority as its rank (0 most urgent), so SQL orders by urgency rather
  /// than by the alphabetical order of the stored text.
  Expression<int> _priorityRank($TasksTable t) {
    return CustomExpression<int>(
      "CASE ${t.priority.name} WHEN 'very_high' THEN 0 WHEN 'high' THEN 1 "
      "WHEN 'medium' THEN 2 WHEN 'low' THEN 3 ELSE 4 END",
    );
  }

  /// Moves [id] to [status], keeping `completed_at` consistent with it:
  /// stamped with now when completing, cleared when reopening.
  ///
  /// Re-selecting `completed` keeps an existing `completed_at` rather than
  /// moving it, so completing an already-completed task does not rewrite when
  /// it was finished.
  Future<TaskRow> setStatus(String id, TaskStatus status) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Task $id does not exist or is deleted.');
      }
      final Value<int?> completedAt;
      if (status == TaskStatus.completed) {
        completedAt = Value(existing.completedAt ?? _sync.nowMillis);
      } else {
        completedAt = const Value(null);
      }
      return update(id, status: Value(status), completedAt: completedAt);
    });
  }

  /// Applies a partial edit, re-stamping the tracking columns.
  ///
  /// Every field defaults to [Value.absent], Drift's own "leave unchanged"
  /// marker, so a caller that means to change only the title cannot
  /// accidentally null out everything else. To clear a nullable field on
  /// purpose, pass `Value(null)` explicitly — that is a different thing from
  /// not mentioning the field at all, and the two must stay distinguishable.
  ///
  /// Throws [StateError] if [id] does not exist or is already tombstoned:
  /// editing a deleted task must never be the thing that silently revives it.
  Future<TaskRow> update(
    String id, {
    Value<String?> projectId = const Value.absent(),
    Value<String> title = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<TaskStatus> status = const Value.absent(),
    Value<Priority> priority = const Value.absent(),
    Value<LocalDate?> dueDate = const Value.absent(),
    Value<LocalDate?> scheduledDate = const Value.absent(),
    Value<LocalDate?> startDate = const Value.absent(),
    Value<int?> dueTimeMinute = const Value.absent(),
    Value<int?> estimateMinutes = const Value.absent(),
    Value<bool> isSomeday = const Value.absent(),
    Value<bool> isPinned = const Value.absent(),
    Value<bool> isArchived = const Value.absent(),
    Value<String?> category = const Value.absent(),
    Value<int?> completedAt = const Value.absent(),
    Value<int> position = const Value.absent(),
  }) async {
    final patch = TaskPatch(
      projectId: projectId,
      title: title,
      notes: notes,
      status: status,
      priority: priority,
      dueDate: dueDate,
      scheduledDate: scheduledDate,
      startDate: startDate,
      dueTimeMinute: dueTimeMinute,
      estimateMinutes: estimateMinutes,
      isSomeday: isSomeday,
      isPinned: isPinned,
      isArchived: isArchived,
      category: category,
    )..validate();

    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Task $id does not exist or is deleted.');
      }
      await _write(
        existing,
        patch,
        completedAt: completedAt,
        position: position,
      );
      return (await find(id))!;
    });
  }

  /// Writes [patch] onto [existing] with a fresh stamp. Caller owns the
  /// transaction and has validated the patch.
  ///
  /// Keeps `completed_at` in step with `status` unless the caller supplied
  /// [completedAt] itself: completing stamps now (keeping an earlier time if
  /// the task was already completed); any other status clears it.
  Future<String> _write(
    TaskRow existing,
    TaskPatch patch, {
    Value<int?> completedAt = const Value.absent(),
    Value<int> position = const Value.absent(),
  }) async {
    var completed = completedAt;
    if (!completed.present && patch.status.present) {
      completed = switch (patch.status.value) {
        TaskStatus.completed => Value(existing.completedAt ?? _sync.nowMillis),
        _ => const Value(null),
      };
    }
    final leavesProject =
        patch.projectId.present && patch.projectId.value != existing.projectId;
    final stamp = _sync.stamp();
    await (_db.update(_db.tasks)..where((t) => t.id.equals(existing.id))).write(
      TasksCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        projectId: patch.projectId,
        // A milestone belongs to one project: a task that leaves its project
        // leaves the milestone too (it would otherwise count in, and be
        // listed under, a milestone of a project it is no longer in).
        milestoneId: leavesProject && existing.milestoneId != null
            ? const Value(null)
            : const Value.absent(),
        title: patch.title,
        notes: patch.notes,
        status: patch.status,
        priority: patch.priority,
        dueDate: patch.dueDate,
        scheduledDate: patch.scheduledDate,
        startDate: patch.startDate,
        dueTimeMinute: patch.dueTimeMinute,
        estimateMinutes: patch.estimateMinutes,
        isSomeday: patch.isSomeday,
        isPinned: patch.isPinned,
        isArchived: patch.isArchived,
        category: patch.category,
        completedAt: completed,
        position: position,
      ),
    );
    if (listener != null) {
      final after = await find(existing.id);
      if (after != null && after.hlc != existing.hlc) {
        await _notify('onTaskChanged', (l) => l.onTaskChanged(existing, after));
      }
    }
    return stamp.hlcSql;
  }

  /// Soft-deletes [id] and everything the dependency graph says a task owns —
  /// its subtasks, tags and recurrence rule — in one causally-coherent
  /// subtree. Never a SQL `DELETE`; see `tombstones.dart` for why a physical
  /// cascade would lose the delete on every other device.
  Future<SubtreeCounts> delete(String id) {
    if (listener == null) return _tombstones.softDelete('tasks', id);
    // One transaction: the delete and what the listeners write for it commit
    // together, like every other listener call.
    return _db.transaction(() async {
      final before = await find(id);
      final counts = await _tombstones.softDelete('tasks', id);
      if (before != null && counts.total > 0) {
        await _notify('onTaskDeleted', (l) => l.onTaskDeleted(before));
      }
      return counts;
    });
  }

  // ── P1-T02: queries ────────────────────────────────────────────────────

  /// The common visibility rule for every list, count and search: not
  /// tombstoned, not a recurring-template host, not archived.
  Expression<bool> _visible($TasksTable t) =>
      t.deletedAt.isNull() &
      t.isTemplate.equals(false) &
      t.isArchived.equals(false);

  Expression<bool> _open($TasksTable t) =>
      t.status.isNotInValues([TaskStatus.completed, TaskStatus.cancelled]);

  /// A live task by id, or null once it is deleted. Re-emits on every change
  /// to the row and on its soft delete.
  Stream<TaskRow?> watchById(String id) => (_db.select(_db.tasks)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .watchSingleOrNull();

  /// The tasks in a smart view as a live list.
  ///
  /// The rules come from `tf_domain` ([SmartView.rule]) and are applied in two
  /// steps so SQL and Dart cannot disagree:
  ///  1. SQL translates the rule into a WHERE that is exact except where the
  ///     rule needs data SQL cannot see cheaply: the Inbox 24-hour clause
  ///     (creation time comes from `legacy_json` or the UUIDv7 id, see
  ///     [snapshotOf]) and whitespace-only categories. For those the SQL is a
  ///     bounded superset (open, visible, not parked, no project).
  ///  2. `SmartViewRule.matches` runs over the rows as the final word.
  ///
  /// [today] is the device-local date supplied by the caller. The clock used
  /// for the Inbox 24-hour window is the sync clock at emission time; the list
  /// does not re-emit by itself when a task ages out of that window.
  Stream<List<TaskRow>> watchSmartView(
    SmartView view, {
    required LocalDate today,
    TaskFilter filter = TaskFilter.none,
    TaskSort? sort,
    Duration coalesce = Duration.zero,
  }) {
    final rule = view.rule;
    final dartText = _dartTextOf(filter);
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            _viewPrefilter(t, rule, today) &
            _filterExpr(t, filter, sqlText: _sqlTextOf(dartText)),
      )
      ..orderBy(_orderings(sort));
    return _watchQuery(query, coalesce, [_db.tasks, _db.taskTags]).map(
      (rows) => _postProcess(_applyRule(rows, rule, today), dartText, sort),
    );
  }

  /// The text filter, applied in Dart after the SQL narrowing (P9-T05).
  /// SQLite's LIKE folds ASCII only, so `cancion` would never find `Canción`
  /// and a non-ASCII query could not be matched in SQL at all: the text is
  /// always checked in Dart on [foldText]. For an ASCII query SQL still
  /// narrows (see [_textMatch]); for any other the SQL side matches nothing
  /// itself ([_sqlTextOf] is false).
  String? _dartTextOf(TaskFilter f) {
    final text = f.text?.trim();
    return text != null && text.isNotEmpty ? text : null;
  }

  /// Whether SQL may narrow by [dartText]: an ASCII query, or no text.
  static bool _sqlTextOf(String? dartText) =>
      dartText == null || !hasNonAscii(dartText);

  /// Dart-side text match and title sort (Unicode-aware folding, see
  /// [foldText]); a no-op for ASCII text and non-title sorts.
  List<TaskRow> _postProcess(
    List<TaskRow> rows,
    String? dartText,
    TaskSort? sort,
  ) {
    var out = rows;
    if (dartText != null) {
      final needle = foldText(dartText);
      out = [
        for (final r in out)
          if (foldText(r.title).contains(needle) ||
              foldText(r.notes ?? '').contains(needle))
            r,
      ];
    }
    if (sort?.field == TaskSortField.title) {
      final sign = sort!.descending ? -1 : 1;
      out = [...out]..sort((a, b) {
          final c = _collator.compare(a.title, b.title);
          return c != 0 ? sign * c : a.id.compareTo(b.id);
        });
    }
    return out;
  }

  /// A live select. With a [coalesce] window the query is re-run at most once
  /// per window after writes to [tables] (the first run is immediate), which
  /// cuts the cost of write bursts; zero means Drift's own immediate watch.
  Stream<List<TaskRow>> _watchQuery(
    SimpleSelectStatement<$TasksTable, TaskRow> query,
    Duration coalesce,
    List<ResultSetImplementation<dynamic, dynamic>> tables,
  ) {
    if (coalesce <= Duration.zero) return query.watch();
    return _triggers(tables, coalesce).asyncMap((_) => query.get());
  }

  Stream<void> _triggers(
    List<ResultSetImplementation<dynamic, dynamic>> tables,
    Duration window,
  ) {
    Stream<void> source() async* {
      yield null;
      yield* _db.tableUpdates(TableUpdateQuery.onAllTables(tables));
    }

    return source().coalesce(window);
  }

  List<TaskRow> _applyRule(
    List<TaskRow> rows,
    SmartViewRule rule,
    LocalDate today,
  ) {
    final now = _nowUtc();
    return [
      for (final row in rows)
        if (rule.matches(
          snapshotOf(row, now: now, withCreatedAt: rule.isInbox),
          today: today,
          now: now,
        ))
          row,
    ];
  }

  DateTime _nowUtc() =>
      DateTime.fromMillisecondsSinceEpoch(_sync.nowMillis, isUtc: true);

  /// Open-task count for every smart view. Derived on each call, never stored.
  ///
  /// Every view is counted in SQL. Only the Inbox's "dated but created in the
  /// last 24 hours" clause finishes in Dart, over just the dated, unfiled,
  /// recently-edited candidates and only the columns that determine age.
  /// Typical: a few ms at 1k tasks, tens of ms at 10k (see the perf test).
  Future<Map<SmartView, int>> countsBySmartView(LocalDate today) async {
    final counts = <SmartView, int>{};
    for (final view in SmartView.values) {
      counts[view] = await _countView(view, today);
    }
    return counts;
  }

  /// [countsBySmartView] as a live stream: emits once, then again after
  /// writes to `tasks` (including soft deletes), at most once per
  /// [coalesce] window (default 50 ms; the last state is always emitted).
  Stream<Map<SmartView, int>> watchCountsBySmartView(
    LocalDate today, {
    Duration coalesce = const Duration(milliseconds: 50),
  }) =>
      _triggers([_db.tasks], coalesce)
          .asyncMap((_) => countsBySmartView(today));

  Future<int> _countView(SmartView view, LocalDate today) async {
    final rule = view.rule;
    final tasks = _db.tasks;
    final count = tasks.id.count();
    Future<int> sqlCount(Expression<bool> where) {
      final query = _db.selectOnly(tasks)
        ..addColumns([count])
        ..where(where);
      return query.map((r) => r.read(count) ?? 0).getSingle();
    }

    final prefilter = _viewPrefilter(tasks, rule, today);
    if (!rule.isInbox) return sqlCount(prefilter);

    final undated = await sqlCount(prefilter & tasks.dueDate.isNull());
    final now = _nowUtc();
    final ages = await (_db.selectOnly(tasks)
          ..addColumns([tasks.id, tasks.legacyJson, tasks.updatedAt])
          ..where(prefilter & tasks.dueDate.isNotNull()))
        .map(
          (r) => createdAtFrom(
            id: r.read(tasks.id)!,
            legacyJson: r.read(tasks.legacyJson),
            updatedAtMillis: r.read(tasks.updatedAt)!,
            now: now,
          ),
        )
        .get();
    final fresh = ages
        .where(
          (c) => now.difference(c) < const Duration(hours: inboxFreshHours),
        )
        .length;
    return undated + fresh;
  }

  /// SQL superset of "created within the last 24 hours" for dated tasks. v7
  /// ids sort by time, so the id compares against the cutoff's 12-hex-digit
  /// prefix (`xxxxxxxx-xxxx`); ids that are not v7-shaped, and tasks with a
  /// legacy_json, fall back to the updated_at bound alone.
  Expression<bool> _maybeFresh($TasksTable t) {
    final cutoff =
        _sync.nowMillis - const Duration(hours: inboxFreshHours).inMilliseconds;
    final hex = cutoff.toRadixString(16).padLeft(12, '0');
    final prefix = '${hex.substring(0, 8)}-${hex.substring(8)}';
    return t.updatedAt.isBiggerThanValue(cutoff) &
        (t.legacyJson.isNotNull() |
            const CustomExpression<bool>(
              "NOT (length(id) = 36 AND substr(id, 15, 1) = '7' "
              "AND substr(id, 20, 1) IN ('8','9','a','b','A','B'))",
            ) |
            t.id.isBiggerOrEqualValue(prefix));
  }

  Expression<bool> _noCategory($TasksTable t) =>
      t.category.isNull() |
      const CustomExpression<bool>("TRIM(category, '$dartWhitespace') = ''");

  Expression<bool> _hasCategory($TasksTable t) =>
      t.category.isNotNull() &
      const CustomExpression<bool>("TRIM(category, '$dartWhitespace') <> ''");

  /// SQL form of [rule]; a superset of `rule.matches` only for the Inbox
  /// clock and blank-category cases (see [watchSmartView]).
  Expression<bool> _viewPrefilter(
    $TasksTable t,
    SmartViewRule rule,
    LocalDate today,
  ) {
    final base = _visible(t) & _open(t);
    if (rule.isInbox) {
      return base &
          t.isSomeday.equals(false) &
          t.status.equalsValue(TaskStatus.onHold).not() &
          t.projectId.isNull() &
          _noCategory(t) &
          // A dated task is Inbox only while created < 24h ago. Creation
          // never post-dates the last edit, so a stale updated_at rules it
          // out; and where creation comes from a v7 id (no legacy_json), a
          // time-ordered id older than the cutoff rules it out too. Anything
          // else stays a candidate for the exact Dart check.
          (t.dueDate.isNull() | _maybeFresh(t));
    }
    if (rule.matchesEveryOpenTask) return base;

    Variable<String> day(int offset) =>
        Variable<String>(today.addDays(offset).toString());

    final branches = <Expression<bool>>[];
    if (rule.orOnHold) branches.add(t.status.equalsValue(TaskStatus.onHold));
    if (rule.orScheduledToday) {
      branches.add(t.scheduledDate.equalsValue(today));
    }
    if (rule.hasDueWindow) {
      Expression<bool> window = t.dueDate.isNotNull();
      final after = rule.dueAfterDays;
      final upTo = rule.dueOnOrBeforeDays;
      if (after != null) window = window & t.dueDate.isBiggerThan(day(after));
      if (upTo != null) {
        window = window & t.dueDate.isSmallerOrEqual(day(upTo));
      }
      branches.add(window);
    }
    if (rule.orUndatedNotInbox) {
      branches.add(
        t.dueDate.isNull() &
            t.status.equalsValue(TaskStatus.onHold).not() &
            (t.projectId.isNotNull() | _hasCategory(t)),
      );
    }

    Expression<bool> notSomeday = const Constant(false);
    if (branches.isNotEmpty) {
      notSomeday = t.isSomeday.equals(false) & branches.reduce((a, b) => a | b);
    }
    final Expression<bool> someday =
        rule.orSomedayFlag ? t.isSomeday.equals(true) : const Constant(false);
    return base & (someday | notSomeday);
  }

  Expression<bool> _filterExpr(
    $TasksTable t,
    TaskFilter f, {
    bool sqlText = true,
  }) {
    Expression<bool> e = const Constant(true);
    final statuses = f.statuses;
    if (statuses != null) e = e & t.status.isInValues(statuses.toList());
    final priorities = f.priorities;
    if (priorities != null) e = e & t.priority.isInValues(priorities.toList());
    if (f.projectId != null) e = e & t.projectId.equals(f.projectId!);
    if (f.pinnedOnly) e = e & t.isPinned.equals(true);
    final text = f.text?.trim();
    if (sqlText && text != null && text.isNotEmpty) {
      e = e & _textMatch(t, text);
    }
    final tagId = f.tagId;
    if (tagId != null) {
      final tt = _db.taskTags;
      e = e &
          existsQuery(
            _db.selectOnly(tt)
              ..addColumns([tt.id])
              ..where(
                tt.taskId.equalsExp(t.id) &
                    tt.tagId.equals(tagId) &
                    tt.deletedAt.isNull(),
              ),
          );
    }
    return e;
  }

  /// SQL narrowing for an ASCII [text]: a LIKE hit, or a row whose title or
  /// notes hold any character outside printable ASCII (an accented title can
  /// match `cancion` only after folding). Both kinds are confirmed in Dart.
  Expression<bool> _textMatch($TasksTable t, String text) {
    final pattern = '%${escapeLike(text)}%';
    final a = t.aliasedName;
    final nonAscii = CustomExpression<bool>(
      '("$a"."title" GLOB \'*[^ -~]*\' OR "$a"."notes" GLOB \'*[^ -~]*\')',
    );
    return t.title.like(pattern, escapeChar: r'\') |
        t.notes.like(pattern, escapeChar: r'\') |
        nonAscii;
  }

  /// Escapes `\`, `%` and `_` so user text matches literally in a LIKE with
  /// `ESCAPE '\'`.
  static String escapeLike(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');

  List<OrderingTerm Function($TasksTable)> _orderings(TaskSort? sort) {
    final dir =
        (sort?.descending ?? false) ? OrderingMode.desc : OrderingMode.asc;
    OrderingTerm tail($TasksTable t) => OrderingTerm.asc(t.id);
    switch (sort?.field ?? TaskSortField.dueDate) {
      case TaskSortField.manual:
        return [(t) => OrderingTerm(expression: t.position, mode: dir), tail];
      case TaskSortField.dueDate:
        return [
          (t) => OrderingTerm.asc(t.dueDate.isNull()),
          (t) => OrderingTerm(expression: t.dueDate, mode: dir),
          (t) => OrderingTerm.asc(_priorityRank(t)),
          (t) => OrderingTerm.asc(t.position),
          tail,
        ];
      case TaskSortField.priority:
        return [
          (t) => OrderingTerm(expression: _priorityRank(t), mode: dir),
          (t) => OrderingTerm.asc(t.dueDate.isNull()),
          (t) => OrderingTerm.asc(t.dueDate),
          (t) => OrderingTerm.asc(t.position),
          tail,
        ];
      case TaskSortField.title:
        return [
          (t) => OrderingTerm(expression: t.title.lower(), mode: dir),
          tail,
        ];
      case TaskSortField.updatedAt:
        return [(t) => OrderingTerm(expression: t.updatedAt, mode: dir), tail];
    }
  }

  /// A project's live tasks (or the project-less ones for null) as a stream.
  /// Closed tasks are listed only when `filter.includeClosed` is set.
  Stream<List<TaskRow>> watchForProject(
    String? projectId, {
    TaskFilter filter = TaskFilter.none,
    TaskSort? sort = TaskSort.manual,
    Duration coalesce = Duration.zero,
  }) {
    final dartText = _dartTextOf(filter);
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            _visible(t) &
            (projectId == null
                ? t.projectId.isNull()
                : t.projectId.equals(projectId)) &
            (filter.includeClosed ? const Constant(true) : _open(t)) &
            _filterExpr(t, filter, sqlText: _sqlTextOf(dartText)),
      )
      ..orderBy(_orderings(sort));
    return _watchQuery(query, coalesce, [_db.tasks, _db.taskTags])
        .map((rows) => _postProcess(rows, dartText, sort));
  }

  /// Live tasks, open and closed, that have a start, due or scheduled date:
  /// what the timeline and the roadmap draw. With [projectId], only that
  /// project's. Sorted by start (or due) date, then title.
  Stream<List<TaskRow>> watchDated({String? projectId}) {
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            _visible(t) &
            (t.startDate.isNotNull() |
                t.dueDate.isNotNull() |
                t.scheduledDate.isNotNull()) &
            (projectId == null
                ? const Constant(true)
                : t.projectId.equals(projectId)),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(t.dueDate),
        (t) => OrderingTerm.asc(t.title.lower()),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return query.watch();
  }

  /// Title/notes substring search over live, non-template tasks. `%`, `_`,
  /// `\` and quotes in [q] are literal. Archived tasks are excluded unless
  /// [includeArchived]. Open tasks first, then most recently edited.
  ///
  /// ASCII queries are narrowed by SQL (LIKE, plus every row holding a
  /// non-ASCII character) and confirmed in Dart on [foldText] (Unicode
  /// lowercase, Latin accents, Arabic/Urdu variants), so `cancion` finds
  /// `Canción`. A query with any non-ASCII character is matched in Dart over
  /// id/title/notes of the live candidates, then only the winning rows are
  /// loaded.
  Future<List<TaskRow>> search(
    String q, {
    int limit = 50,
    bool includeArchived = false,
  }) async {
    final text = q.trim();
    if (text.isEmpty || limit < 1) return const [];
    if (hasNonAscii(text)) return _searchFolded(text, limit, includeArchived);
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            t.deletedAt.isNull() &
            t.isTemplate.equals(false) &
            (includeArchived
                ? const Constant(true)
                : t.isArchived.equals(false)) &
            _textMatch(t, text),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(_open(t).not()),
        (t) => OrderingTerm.desc(t.updatedAt),
        (t) => OrderingTerm.asc(t.id),
      ]);
    // The SQL side over-selects (it keeps every row with a non-ASCII
    // character); the Dart side decides, on folded text.
    final needle = foldText(text);
    final out = <TaskRow>[];
    for (final r in await query.get()) {
      if (foldText(r.title).contains(needle) ||
          foldText(r.notes ?? '').contains(needle)) {
        out.add(r);
        if (out.length == limit) break;
      }
    }
    return out;
  }

  Future<List<TaskRow>> _searchFolded(
    String text,
    int limit,
    bool includeArchived,
  ) async {
    final needle = foldText(text);
    final tasks = _db.tasks;
    final candidates = await (_db.selectOnly(tasks)
          ..addColumns([tasks.id, tasks.title, tasks.notes])
          ..where(
            tasks.deletedAt.isNull() &
                tasks.isTemplate.equals(false) &
                (includeArchived
                    ? const Constant(true)
                    : tasks.isArchived.equals(false)),
          ))
        .map(
          (r) => (
            id: r.read(tasks.id)!,
            title: foldText(r.read(tasks.title)!),
            notes: foldText(r.read(tasks.notes) ?? ''),
          ),
        )
        .get();
    final hits = {
      for (final c in candidates)
        if (c.title.contains(needle) || c.notes.contains(needle)) c.id,
    };
    if (hits.isEmpty) return const [];
    return (_db.select(tasks)
          ..where((t) => t.id.isIn(hits))
          ..orderBy([
            (t) => OrderingTerm.asc(_open(t).not()),
            (t) => OrderingTerm.desc(t.updatedAt),
            (t) => OrderingTerm.asc(t.id),
          ])
          ..limit(limit))
        .get();
  }

  // ── P1-T02: writes ─────────────────────────────────────────────────────

  /// Marks [id] completed and stamps `completed_at` in the same write. An
  /// already-completed task keeps its original completion time.
  Future<TaskRow> complete(String id) => setStatus(id, TaskStatus.completed);

  /// Reopens a closed task as not started, clearing `completed_at` in the same
  /// write. An already-open task is returned unchanged.
  Future<TaskRow> reopen(String id) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Task $id does not exist or is deleted.');
      }
      if (existing.status.isOpen) return existing;
      return setStatus(id, TaskStatus.notStarted);
    });
  }

  /// Parks ([value] true) or unparks a task.
  Future<TaskRow> setSomeday(String id, [bool value = true]) =>
      update(id, isSomeday: Value(value));

  /// Applies [patch] to every task in [ids] in ONE transaction.
  ///
  /// Ids with no live task are reported as [BulkFailureReason.notFound] and
  /// skipped; a patch naming a missing project fails every id before any
  /// write. If a write throws, the transaction rolls back (zero rows changed)
  /// and every id comes back as [BulkFailureReason.rolledBack].
  ///
  /// Test seam: awaited at the start of every [bulkUpdate], before its
  /// transaction opens. A test uses it to land an edit in the window between
  /// a caller's decision to write and the write itself.
  Future<void> Function()? debugBeforeBulkUpdate;

  /// The result carries each updated row as it was inside the transaction
  /// ([BulkResult.previous]) and the hlc its write stamped ([BulkResult.hlcs]),
  /// so an undo never relies on values read before the write.
  ///
  /// With [expectedHlcs] (a task's `hlc` as the caller last saw it) each row
  /// is written only if its current hlc still equals that stamp. The check and
  /// the writes share the transaction; on a mismatch nothing is written and a
  /// [TaskChangedElsewhere] is thrown (not folded into the result: the caller
  /// must keep its edit and ask). A task with no entry is not checked.
  ///
  /// [onBeforeWrite] is a test seam called before each row's write.
  Future<BulkResult> bulkUpdate(
    Set<String> ids,
    TaskPatch patch, {
    Map<String, String>? expectedHlcs,
    void Function(String id)? onBeforeWrite,
  }) async {
    patch.validate();
    if (ids.isEmpty || patch.isEmpty) {
      return const BulkResult(updated: [], failed: []);
    }
    await debugBeforeBulkUpdate?.call();
    final order = ids.toList()..sort();
    try {
      return await _db.transaction(() async {
        final project = patch.projectId;
        if (project.present && project.value != null) {
          final found = await (_db.select(_db.projects)
                ..where(
                  (p) => p.id.equals(project.value!) & p.deletedAt.isNull(),
                ))
              .getSingleOrNull();
          if (found == null) {
            return BulkResult(
              updated: const [],
              failed: [
                for (final id in order)
                  BulkFailure(id, BulkFailureReason.projectNotFound),
              ],
            );
          }
        }
        final updated = <String>[];
        final failed = <BulkFailure>[];
        final previous = <String, TaskRow>{};
        final hlcs = <String, String>{};
        for (final id in order) {
          final existing = await find(id);
          if (existing == null) {
            failed.add(BulkFailure(id, BulkFailureReason.notFound));
            continue;
          }
          final expected = expectedHlcs?[id];
          if (expected != null && existing.hlc != expected) {
            throw TaskChangedElsewhere(id, expected, existing.hlc);
          }
          onBeforeWrite?.call(id);
          hlcs[id] = await _write(existing, patch);
          previous[id] = existing;
          updated.add(id);
        }
        return BulkResult(
          updated: updated,
          failed: failed,
          previous: previous,
          hlcs: hlcs,
        );
      });
    } on TaskChangedElsewhere {
      rethrow;
    } on Object catch (e) {
      return BulkResult(
        updated: const [],
        failed: [
          for (final id in order)
            BulkFailure(id, BulkFailureReason.rolledBack, '$e'),
        ],
      );
    }
  }

  /// Puts every task in [patches] back to the given values in ONE
  /// transaction (the undo of a bulk edit: each task had its own previous
  /// values). Unknown ids are reported like in [bulkUpdate]; a failing write
  /// rolls everything back.
  ///
  /// With [expectedHlcs] (from [BulkResult.hlcs]) each row is restored only if
  /// its current hlc still equals the stamp of the write being undone; a row
  /// edited, deleted or missing since is left alone and listed in
  /// [BulkResult.skipped]. The check and the writes share the transaction.
  Future<BulkResult> bulkRestore(
    Map<String, TaskPatch> patches, {
    Map<String, String>? expectedHlcs,
  }) async {
    for (final p in patches.values) {
      p.validate();
    }
    final order = patches.keys.toList()..sort();
    try {
      return await _db.transaction(() async {
        final updated = <String>[];
        final failed = <BulkFailure>[];
        final skipped = <String>[];
        for (final id in order) {
          final existing = await find(id);
          if (expectedHlcs != null &&
              (existing == null || existing.hlc != expectedHlcs[id])) {
            skipped.add(id);
            continue;
          }
          if (existing == null) {
            failed.add(BulkFailure(id, BulkFailureReason.notFound));
            continue;
          }
          await _write(existing, patches[id]!);
          updated.add(id);
        }
        return BulkResult(updated: updated, failed: failed, skipped: skipped);
      });
    } on Object catch (e) {
      return BulkResult(
        updated: const [],
        failed: [
          for (final id in order)
            BulkFailure(id, BulkFailureReason.rolledBack, '$e'),
        ],
      );
    }
  }

  /// Soft-deletes every task in [ids] (and what each owns) in ONE transaction.
  /// Ids with no live task are [BulkFailureReason.notFound]; a write that
  /// throws rolls the whole batch back.
  ///
  /// [onBeforeWrite] is a test seam called before each delete.
  Future<BulkResult> bulkDelete(
    Set<String> ids, {
    void Function(String id)? onBeforeWrite,
  }) async {
    final order = ids.toList()..sort();
    try {
      return await _db.transaction(() async {
        final updated = <String>[];
        final failed = <BulkFailure>[];
        final hlcs = <String, String>{};
        final previous = <String, TaskRow>{};
        for (final id in order) {
          final existing = await find(id);
          if (existing == null) {
            failed.add(BulkFailure(id, BulkFailureReason.notFound));
            continue;
          }
          onBeforeWrite?.call(id);
          final counts = await _tombstones.softDelete('tasks', id);
          await _notify('onTaskDeleted', (l) => l.onTaskDeleted(existing));
          updated.add(id);
          previous[id] = existing;
          final hlc = counts.deleteHlc;
          if (hlc != null) hlcs[id] = hlc;
        }
        return BulkResult(
          updated: updated,
          failed: failed,
          deleteHlcs: hlcs,
          previous: previous,
        );
      });
    } on Object catch (e) {
      return BulkResult(
        updated: const [],
        failed: [
          for (final id in order)
            BulkFailure(id, BulkFailureReason.rolledBack, '$e'),
        ],
      );
    }
  }

  /// What deleting all of [ids] would tombstone, summed (same walk as the
  /// delete, for the destructive-confirm dialog).
  Future<SubtreeCounts> bulkDeleteCounts(Set<String> ids) async {
    final total = <String, int>{};
    for (final id in ids) {
      final c = await _tombstones.subtreeCounts('tasks', id);
      c.byTable.forEach((k, v) => total[k] = (total[k] ?? 0) + v);
    }
    return SubtreeCounts(Map.unmodifiable(total));
  }

  /// Undoes a delete: revives each task with what was deleted along with it,
  /// in one transaction. [deleteHlcs] is `BulkResult.deleteHlcs` from the
  /// delete; a task edited or deleted again since refuses the whole undo with
  /// `RestoreRefused` (nothing is revived).
  Future<void> restoreDeleted(Map<String, String> deleteHlcs) =>
      _db.transaction(() async {
        for (final e in deleteHlcs.entries) {
          await _tombstones.restore('tasks', e.key, expectedHlc: e.value);
          final back = listener == null ? null : await find(e.key);
          if (back != null) {
            await _notify('onTaskRestored', (l) => l.onTaskRestored(back));
          }
        }
      });

  /// Undoes a delete row by row in ONE transaction: each id is revived (with
  /// what was deleted along with it) only if its root still carries the stamp
  /// from [deleteHlcs]. A row edited or deleted again since, already back, or
  /// blocked by a dead parent is left alone and listed in
  /// [BulkResult.skipped]; the others are revived ([BulkResult.updated]).
  Future<BulkResult> restoreDeletedEach(Map<String, String> deleteHlcs) =>
      _db.transaction(() async {
        final updated = <String>[];
        final skipped = <String>[];
        for (final id in deleteHlcs.keys.toList()..sort()) {
          try {
            await _tombstones.restore('tasks', id,
                expectedHlc: deleteHlcs[id]!);
            final back = listener == null ? null : await find(id);
            if (back != null) {
              await _notify('onTaskRestored', (l) => l.onTaskRestored(back));
            }
            updated.add(id);
          } on StateError {
            // RestoreRefused, RestoreBlocked and "not a deleted row" are all
            // StateErrors thrown before anything is written.
            skipped.add(id);
          }
        }
        return BulkResult(updated: updated, failed: const [], skipped: skipped);
      });

  /// Moves [id] between two siblings: after [afterId] and/or before
  /// [beforeId]. With neither, it goes to the end of its list.
  ///
  /// The list is the task's project (or the project-less list), ordered by
  /// position. Uses the gap allocator: one row is restamped normally; when no
  /// gap is left (or positions are tied, as new tasks all start at 0) the
  /// whole list is rebalanced and only rows whose position changed are
  /// restamped.
  ///
  /// Reorder never changes a task's project: a neighbour from another list
  /// throws [ArgumentError]. To move across projects, `bulkUpdate` the
  /// `projectId` and then reorder (or set `position`) in the new list.
  Future<TaskRow> reorder(
    String id, {
    String? afterId,
    String? beforeId,
  }) {
    return _db.transaction(() async {
      final moving = await find(id);
      if (moving == null) {
        throw StateError('Task $id does not exist or is deleted.');
      }
      await _place(moving, afterId: afterId, beforeId: beforeId);
      return (await find(id))!;
    });
  }

  Future<void> _place(
    TaskRow moving, {
    String? afterId,
    String? beforeId,
  }) async {
    final siblings = await (_db.select(_db.tasks)
          ..where(
            (t) =>
                _visible(t) &
                (moving.projectId == null
                    ? t.projectId.isNull()
                    : t.projectId.equals(moving.projectId!)) &
                t.id.equals(moving.id).not(),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.position),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();

    int? indexOf(String? other) {
      if (other == null) return null;
      final i = siblings.indexWhere((s) => s.id == other);
      if (i < 0) {
        throw ArgumentError.value(
          other,
          'neighbour',
          'is not a live task in the same list',
        );
      }
      return i;
    }

    final afterIndex = indexOf(afterId);
    final beforeIndex = indexOf(beforeId);
    final int at; // index in `siblings` at which the task is inserted
    if (afterIndex != null) {
      at = afterIndex + 1;
    } else if (beforeIndex != null) {
      at = beforeIndex;
    } else {
      at = siblings.length;
    }

    final positions = [for (final s in siblings) s.position];
    final direct = Position.insertAt(positions, at);
    if (direct != null && !Position.needsRebalance(positions)) {
      if (direct != moving.position) {
        await _write(moving, const TaskPatch(), position: Value(direct));
      }
      return;
    }

    // No room (or ties): rebalance the whole list with the task inserted.
    final ordered = [...siblings]..insert(at, moving);
    final fresh = Position.rebalance(ordered.length);
    for (var i = 0; i < ordered.length; i++) {
      if (ordered[i].position != fresh[i]) {
        await _write(ordered[i], const TaskPatch(), position: Value(fresh[i]));
      }
    }
  }

  /// Moves [id] to [status] and/or to a place beside [afterId] or [beforeId],
  /// in ONE transaction (the board's drop). `completed_at` follows the status
  /// exactly as [setStatus] does.
  ///
  /// With [expectedHlc] (the hlc of the row the caller drew) a task edited
  /// since throws [TaskChangedElsewhere] and nothing is written. A deleted
  /// task is a [StateError]; it is never revived. A move that changes nothing
  /// writes nothing and reports `changed == false`.
  ///
  /// The place is among the live tasks of the task's own project (see
  /// [reorder]); a neighbour of another project throws [ArgumentError].
  Future<TaskMoveResult> moveTo(
    String id, {
    TaskStatus? status,
    String? afterId,
    String? beforeId,
    String? expectedHlc,
  }) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Task $id does not exist or is deleted.');
      }
      if (expectedHlc != null && existing.hlc != expectedHlc) {
        throw TaskChangedElsewhere(id, expectedHlc, existing.hlc);
      }
      if (status != null && status != existing.status) {
        await _write(existing, TaskPatch(status: Value(status)));
      }
      if (afterId != null || beforeId != null) {
        await _place(
          (await find(id))!,
          afterId: afterId,
          beforeId: beforeId,
        );
      }
      return TaskMoveResult(previous: existing, current: (await find(id))!);
    });
  }

  /// Reverses [move] if the task is still exactly as the move left it (same
  /// hlc): status, completion time and position go back to [move.previous].
  /// Returns false, writing nothing, when the task changed or is gone.
  Future<bool> undoMove(TaskMoveResult move) {
    return _db.transaction(() async {
      final now = await find(move.current.id);
      if (now == null || now.hlc != move.current.hlc) return false;
      if (!move.changed) return true;
      final before = move.previous;
      await _write(
        now,
        TaskPatch(status: Value(before.status)),
        completedAt: Value(before.completedAt),
        position: Value(before.position),
      );
      return true;
    });
  }

  /// Live closed (completed or cancelled) tasks that were closed at or after
  /// [sinceMillis], newest first, at most [limit]. The board's Done and
  /// Cancelled columns. [filter] narrows like the other listings; its status
  /// set applies too. A completed task is dated by `completed_at`, a
  /// cancelled one by its last edit.
  Stream<List<TaskRow>> watchRecentlyClosed({
    required int sinceMillis,
    TaskFilter filter = TaskFilter.none,
    int limit = 200,
  }) {
    final dartText = _dartTextOf(filter);
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            _visible(t) &
            _open(t).not() &
            (t.completedAt.isBiggerOrEqualValue(sinceMillis) |
                (t.completedAt.isNull() &
                    t.updatedAt.isBiggerOrEqualValue(sinceMillis))) &
            _filterExpr(t, filter, sqlText: _sqlTextOf(dartText)),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.completedAt),
        (t) => OrderingTerm.desc(t.updatedAt),
        (t) => OrderingTerm.asc(t.id),
      ])
      ..limit(limit);
    return _watchQuery(query, Duration.zero, [_db.tasks, _db.taskTags])
        .map((rows) => _postProcess(rows, dartText, null));
  }

  /// Copies [id] with its live subtasks and tag memberships, in one
  /// transaction. The copy is open (not started, no completion time), not
  /// archived, and sits directly after the original. Recurrence rules and
  /// reminders are NOT copied (a copy of a recurring task is a one-off), and
  /// subtasks are copied with `done` reset to false. Template hosts cannot be
  /// duplicated.
  Future<TaskRow> duplicate(String id, {String? title}) {
    return _db.transaction(() async {
      final src = await find(id);
      if (src == null) {
        throw StateError('Task $id does not exist or is deleted.');
      }
      if (src.isTemplate) {
        throw StateError('Task $id is a recurrence template host.');
      }
      final copy = await create(
        projectId: src.projectId,
        title: title ?? src.title,
        notes: src.notes,
        priority: src.priority,
        dueDate: src.dueDate,
        scheduledDate: src.scheduledDate,
        startDate: src.startDate,
        dueTimeMinute: src.dueTimeMinute,
        estimateMinutes: src.estimateMinutes,
        isSomeday: src.isSomeday,
        isPinned: src.isPinned,
        category: src.category,
        position: src.position,
      );

      final subtasks = await (_db.select(_db.subtasks)
            ..where((s) => s.taskId.equals(id) & s.deletedAt.isNull())
            ..orderBy([(s) => OrderingTerm.asc(s.position)]))
          .get();
      for (final s in subtasks) {
        final stamp = _sync.stamp();
        await _db.into(_db.subtasks).insert(
              SubtasksCompanion.insert(
                id: Uuid.v7().toString(),
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                taskId: copy.id,
                title: s.title,
                position: Value(s.position),
              ),
            );
      }

      final links = await (_db.select(_db.taskTags)
            ..where((l) => l.taskId.equals(id) & l.deletedAt.isNull()))
          .get();
      for (final l in links) {
        final stamp = _sync.stamp();
        await _db.into(_db.taskTags).insert(
              TaskTagsCompanion.insert(
                id: Uuid.v7().toString(),
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                taskId: copy.id,
                tagId: l.tagId,
              ),
            );
      }

      await _place((await find(copy.id))!, afterId: id);
      return (await find(copy.id))!;
    });
  }

  /// What deleting [id] would tombstone, for the destructive-confirm dialog.
  /// Same walk as [delete], so the numbers match what then happens.
  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('tasks', id);

  late final TaskNumberAllocator _numbers = TaskNumberAllocator(_db, _sync);
}
