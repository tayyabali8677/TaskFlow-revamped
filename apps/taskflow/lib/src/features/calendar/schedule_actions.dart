/// Guarded writes of the calendar and the daily plan.
///
/// Every change of a task's place in time goes through
/// `SchedulingRepository` (never an ad hoc update), follows the same steps and
/// ends the same way:
///
///  1. the write runs under [runWrite], so a failure leaves the screen as it
///     was (the grids only move a block when the data changes), reports the
///     error and shows the standard "put back" toast;
///  2. a write that changed something shows a toast with Undo;
///  3. the Undo is guarded: it only reverts while the task still carries the
///     clock the change left, otherwise it declines with "it changed since"
///     and writes nothing.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../di/time_providers.dart';
import '../../l10n/l10n.dart';

/// The calendar's write operations bound to one screen.
///
/// Construct it inside an event handler (it reads [context] and [ref] when the
/// handler runs). Every method resolves to whether the write succeeded.
class ScheduleActions {
  ScheduleActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  SchedulingRepository get _repo => ref.read(schedulingRepositoryProvider);
  TaskRepository get _tasks => ref.read(taskRepositoryProvider);

  /// Puts a task on [date] at [startMinute] ([estimateMinutes] sets its
  /// length). Used by dragging a task from the plan's list onto the grid.
  ///
  /// A length the block cannot have (a task estimated at 0, or at more than a
  /// day: the capture parser takes up to 30 days) is not passed on: the task
  /// keeps its own estimate and the grid clips the block to the day.
  Future<bool> schedule(
    String taskId, {
    required String title,
    required LocalDate date,
    required int startMinute,
    int? estimateMinutes,
  }) {
    final message = context.l10n.calToastScheduled(title);
    return _change(
      (r) => r.scheduleBlock(
        taskId,
        date: date,
        startMinute: startMinute,
        estimateMinutes: estimateMinutes != null &&
                estimateMinutes >= 1 &&
                estimateMinutes <= minutesPerDay
            ? estimateMinutes
            : null,
      ),
      message,
      'calendar.schedule',
    );
  }

  /// Sets the start and length of a block in one write (the block editor).
  /// The day is not written: the editor does not change it, and a block that
  /// moved to another day meanwhile must stay there.
  Future<bool> update(
    String taskId, {
    required String title,
    required int startMinute,
    required int estimateMinutes,
  }) {
    final message = context.l10n.calToastUpdated(title);
    return _change(
      (r) => r.editBlock(
        taskId,
        startMinute: startMinute,
        estimateMinutes: estimateMinutes,
      ),
      message,
      'calendar.update',
    );
  }

  /// Moves an existing block, keeping its length.
  Future<bool> move(
    String taskId, {
    required String title,
    required LocalDate date,
    required int startMinute,
  }) {
    final message = context.l10n.calToastMoved(title);
    return _change(
      (r) => r.moveBlock(taskId, date: date, startMinute: startMinute),
      message,
      'calendar.move',
    );
  }

  /// Changes the length of a block.
  Future<bool> resize(
    String taskId, {
    required String title,
    required int estimateMinutes,
  }) {
    final message = context.l10n.calToastResized(title);
    return _change(
      (r) => r.resizeBlock(taskId, estimateMinutes: estimateMinutes),
      message,
      'calendar.resize',
    );
  }

  /// Takes a task off the calendar. With [keepDate] it stays on its day as an
  /// all-day entry; otherwise it loses the day too.
  Future<bool> unschedule(
    String taskId, {
    required String title,
    bool keepDate = false,
  }) {
    final message = context.l10n.calToastUnscheduled(title);
    return _change(
      (r) => r.unschedule(taskId, keepDate: keepDate),
      message,
      'calendar.unschedule',
    );
  }

  /// Moves a task to another day without touching its time of day (D19: the
  /// scheduled date when it has one, else the due date). The tap alternative
  /// to dragging in the month grid.
  Future<bool> moveToDay(
    String taskId, {
    required String title,
    required LocalDate date,
  }) async {
    final l10n = context.l10n;
    final row = await _tasks.find(taskId);
    if (row == null) return false;
    if (!context.mounted) return false;
    if (row.scheduledDate != null && row.scheduledStartMinute != null) {
      return move(
        taskId,
        title: title,
        date: date,
        startMinute: row.scheduledStartMinute!,
      );
    }
    final bySchedule = row.scheduledDate != null;
    final undoToast = _UndoToast.capture(context, ref);
    TaskRow? after;
    final ok = await runWrite(
      context,
      ref,
      where: 'calendar.moveToDay',
      write: () async {
        after = await _tasks.update(
          taskId,
          scheduledDate: bySchedule ? Value(date) : const Value.absent(),
          dueDate: bySchedule ? const Value.absent() : Value(date),
        );
      },
    );
    if (!ok || after == null) return false;
    final written = after!;
    undoToast.show(
      message: l10n.calToastMovedToDay(title),
      undo: UndoGuard.ifUnchanged(
        stillMatches: UndoGuard.sameHlc(
          expected: written.hlc,
          current: () async => (await _tasks.find(taskId))?.hlc,
        ),
        undo: () async {
          await _tasks.update(
            taskId,
            scheduledDate:
                bySchedule ? Value(row.scheduledDate) : const Value.absent(),
            dueDate: bySchedule ? const Value.absent() : Value(row.dueDate),
          );
        },
      ),
      debugLabel: 'calendar.moveToDay',
    );
    return true;
  }

  /// Makes a new task that is a block from the start (dragging empty space).
  /// The task and its block are written together or not at all: if the block
  /// cannot be written the new task is removed again.
  Future<bool> createBlock({
    required String title,
    required LocalDate date,
    required int startMinute,
    required int estimateMinutes,
  }) async {
    final l10n = context.l10n;
    final undoToast = _UndoToast.capture(context, ref);
    String? id;
    String? hlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'calendar.create',
      write: () async {
        final task = await _tasks.create(title: title);
        id = task.id;
        try {
          final change = await _repo.scheduleBlock(
            task.id,
            date: date,
            startMinute: startMinute,
            estimateMinutes: estimateMinutes,
          );
          hlc = change.hlc;
        } catch (_) {
          await _tasks.delete(task.id);
          rethrow;
        }
      },
    );
    if (!ok || id == null || hlc == null) return false;
    final taskId = id!;
    undoToast.show(
      message: l10n.calToastAdded(title),
      undo: UndoGuard.ifUnchanged(
        stillMatches: UndoGuard.sameHlc(
          expected: hlc!,
          current: () async => (await _tasks.find(taskId))?.hlc,
        ),
        undo: () async {
          await _tasks.delete(taskId);
        },
      ),
      debugLabel: 'calendar.create',
    );
    return true;
  }

  /// Marks a task done (or open again), from its block.
  Future<bool> setCompleted(
    String taskId, {
    required String title,
    required bool completed,
  }) async {
    final l10n = context.l10n;
    final row = await _tasks.find(taskId);
    if (row == null || !context.mounted) return false;
    final previous = row.status;
    final undoToast = _UndoToast.capture(context, ref);
    TaskRow? after;
    final ok = await runWrite(
      context,
      ref,
      where: 'calendar.complete',
      write: () async {
        after = await _tasks.setStatus(
          taskId,
          completed ? TaskStatus.completed : TaskStatus.notStarted,
        );
      },
    );
    if (!ok || after == null) return false;
    final written = after!;
    undoToast.show(
      message:
          completed ? l10n.calToastDone(title) : l10n.calToastReopened(title),
      undo: UndoGuard.ifUnchanged(
        stillMatches: UndoGuard.sameHlc(
          expected: written.hlc,
          current: () async => (await _tasks.find(taskId))?.hlc,
        ),
        undo: () async {
          await _tasks.setStatus(taskId, previous);
        },
      ),
      debugLabel: 'calendar.complete',
    );
    return true;
  }

  Future<bool> _change(
    Future<ScheduleChange> Function(SchedulingRepository repo) write,
    String message,
    String where,
  ) async {
    final repo = _repo;
    final undoToast = _UndoToast.capture(context, ref);
    ScheduleChange? change;
    final ok = await runWrite(
      context,
      ref,
      where: where,
      write: () async => change = await write(repo),
    );
    final done = change;
    if (!ok || done == null) return false;
    // A write that changed nothing is not worth an Undo.
    if (done.before == done.after) return true;
    undoToast.show(
      message: message,
      undo: () async {
        try {
          await repo.undo(done);
        } on ScheduleUndoRefused {
          throw const UndoRefused();
        }
      },
      debugLabel: where,
    );
    return true;
  }
}

/// The overlay, strings and undo stack of the screen, captured while its
/// context is alive, so the toast can be shown after an `await`.
class _UndoToast {
  _UndoToast._(this._context, this._ref);

  factory _UndoToast.capture(BuildContext context, WidgetRef ref) =>
      _UndoToast._(context, ref);

  final BuildContext _context;
  final WidgetRef _ref;

  void show({
    required String message,
    required UndoAction undo,
    required String debugLabel,
  }) {
    if (!_context.mounted) return;
    showUndoToast(
      _context,
      _ref,
      message: message,
      undo: undo,
      debugLabel: debugLabel,
    );
  }
}
