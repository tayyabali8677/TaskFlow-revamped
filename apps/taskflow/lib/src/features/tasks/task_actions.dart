/// Every write the Tasks list and its bulk bar make, in one place.
///
/// One object per screen, built over the screen's own (always mounted)
/// context: a row that completes leaves the list while the write is still
/// settling, so a row's context cannot be trusted for the toast that follows.
///
/// Rules:
///  * a write that touches fields goes through `bulkUpdate` (one transaction,
///    all or nothing) even for one task, so single and bulk share one path;
///  * `bulkUpdate` captures the previous values inside its own transaction;
///    after a success an Undo toast restores exactly those fields, per task:
///    a task whose hlc moved since is skipped and named, the rest revert;
///  * a failure is reported precisely (which tasks, why) and never silently
///    partial; a thrown error reverts through `runWrite`.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import 'task_list_model.dart';

class TaskActions {
  TaskActions(this._context, this._ref);

  final BuildContext Function() _context;
  final WidgetRef _ref;

  /// Read lazily, at the start of each action, so a provider override
  /// mid-session (a database swap, a test) is never served from a stale
  /// repository. An action that outlives the widget (an Undo toast, the task
  /// detail closing after a delete) copies the repository into a local at its
  /// start and uses only that local afterwards: a widget's ref is unusable
  /// once it is gone.
  TaskRepository get _repo => _ref.read(taskRepositoryProvider);
  TaskTagRepository get _tagRepo => _ref.read(taskTagRepositoryProvider);

  /// Applies [patch] to [ids]. [message] words the success toast. Returns true
  /// when every task was written.
  ///
  /// The values an Undo puts back are the ones `bulkUpdate` read INSIDE its
  /// transaction (`BulkResult.previous`), so an edit racing the write can never
  /// be overwritten with a stale value.
  Future<bool> applyPatch(
    Set<String> ids,
    TaskPatch patch, {
    required String Function(AppLocalizations l10n, int count) message,
    VoidCallback? revert,
    bool undoable = true,
  }) async {
    final repo = _repo;
    final context = _context();
    final l10n = context.l10n;
    BulkResult? result;
    final ok = await runWrite(
      context,
      _ref,
      where: 'tasks.bulkUpdate',
      revert: revert,
      write: () async => result = await repo.bulkUpdate(ids, patch),
    );
    if (!ok || !context.mounted) return false;
    final r = result!;
    if (r.updated.isEmpty) {
      revert?.call();
      await _showFailures(r, await _titles(r.failed.map((f) => f.id)));
      return false;
    }
    final restore = {
      for (final id in r.updated) id: restorePatch(r.previous[id]!, patch),
    };
    final scope = TfOverlayScope.maybeOf(context);
    Future<void> undo() async {
      final res = await repo.bulkRestore(restore, expectedHlcs: r.hlcs);
      if (res.failed.isNotEmpty) throw StateError('undo failed');
      _reportSkipped(scope, l10n, res, {
        for (final e in r.previous.entries) e.key: e.value.title,
      });
    }

    final text = r.isComplete
        ? message(l10n, r.updated.length)
        : l10n.tasklistBulkPartial(
            r.updated.length, ids.length, r.failed.length);
    if (undoable) {
      showUndoToast(
        context,
        _ref,
        message: text,
        debugLabel: 'tasks.patch',
        undo: undo,
      );
    } else {
      scope?.showToast(
        TfToastData(message: text, dismissLabel: l10n.commonDismiss),
      );
    }
    if (!r.isComplete) {
      await _showFailures(r, await _titles(r.failed.map((f) => f.id)));
    }
    return r.isComplete;
  }

  /// Adds or removes [tagId] on [ids], undoable.
  Future<bool> changeTag(Set<String> ids, String tagId,
      {required bool add}) async {
    final repo = _repo;
    final tagRepo = _tagRepo;
    final context = _context();
    final l10n = context.l10n;
    BulkResult? result;
    final before = <String, Set<String>>{};
    final titles = <String, String>{};
    final ok = await runWrite(
      context,
      _ref,
      where: 'tasks.bulkTag',
      write: () async {
        for (final id in ids) {
          final row = await repo.find(id);
          if (row == null) continue;
          titles[id] = row.title;
          before[id] = (await tagRepo.tagIdsForTask(id)).toSet();
        }
        result = await tagRepo.bulkChangeTag(ids, tagId, add: add);
      },
    );
    if (!ok || !context.mounted) return false;
    final r = result!;
    if (r.updated.isEmpty) {
      await _showFailures(r, titles);
      return false;
    }
    final after = <String, Set<String>>{};
    for (final id in r.updated) {
      after[id] = (await tagRepo.tagIdsForTask(id)).toSet();
    }
    if (!context.mounted) return false;
    final scope = TfOverlayScope.maybeOf(context);
    showUndoToast(
      context,
      _ref,
      message: r.isComplete
          ? (add
              ? l10n.tasklistTagAdded(r.updated.length)
              : l10n.tasklistTagRemoved(r.updated.length))
          : l10n.tasklistBulkPartial(
              r.updated.length, ids.length, r.failed.length),
      debugLabel: 'tasks.tag',
      // Per task: a task whose tags changed since is skipped and named, the
      // others are reverted, all in one transaction.
      undo: () async {
        final res = await tagRepo.restoreTagsGuarded(
          {for (final id in r.updated) id: before[id]!},
          after,
        );
        _reportSkipped(scope, l10n, res, titles);
      },
    );
    if (!r.isComplete) await _showFailures(r, titles);
    return r.isComplete;
  }

  /// Confirms with the real counts, deletes, offers Undo.
  Future<bool> delete(Set<String> ids) async {
    final repo = _repo;
    final context = _context();
    final l10n = context.l10n;
    final SubtreeCounts counts;
    try {
      counts = await repo.bulkDeleteCounts(ids);
    } on Object catch (error, stack) {
      _ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'tasks.deleteCounts');
      return false;
    }
    if (!context.mounted) return false;
    final tasks = counts.byTable['tasks'] ?? ids.length;
    final subtasks = counts.byTable['subtasks'] ?? 0;
    final tagLinks = counts.byTable['task_tags'] ?? 0;
    final rules = counts.byTable['recurrence_rules'] ?? 0;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.tasklistDeleteTitle(ids.length),
      message: l10n.tasklistDeleteMessage(ids.length),
      confirmLabel: l10n.tasklistDeleteConfirm,
      cancelLabel: l10n.tasklistCancel,
      consequences: [
        TfConsequence(label: l10n.tasklistDeleteTasks, count: '$tasks'),
        if (subtasks > 0)
          TfConsequence(label: l10n.tasklistDeleteSubtasks, count: '$subtasks'),
        if (tagLinks > 0)
          TfConsequence(label: l10n.tasklistDeleteTagLinks, count: '$tagLinks'),
        if (rules > 0)
          TfConsequence(label: l10n.tasklistDeleteRules, count: '$rules'),
      ],
    );
    if (!confirmed || !context.mounted) return false;
    BulkResult? result;
    final ok = await runWrite(
      context,
      _ref,
      where: 'tasks.delete',
      write: () async => result = await repo.bulkDelete(ids),
    );
    if (!ok || !context.mounted) return false;
    final r = result!;
    if (r.updated.isEmpty) {
      await _showFailures(r, await _titles(r.failed.map((f) => f.id)));
      return false;
    }
    final gone = r.updated.toSet();
    final scope = TfOverlayScope.maybeOf(context);
    final titles = {for (final e in r.previous.entries) e.key: e.value.title};
    showUndoToast(
      context,
      _ref,
      message: r.isComplete
          ? l10n.tasklistDeleted(gone.length)
          : l10n.tasklistBulkPartial(gone.length, ids.length, r.failed.length),
      debugLabel: 'tasks.delete',
      // Each task is revived only if its root still carries the stamp its
      // delete wrote (children follow the hardened restore rules); a task
      // changed, deleted again or already back is skipped and named.
      undo: () async {
        final res = await repo.restoreDeletedEach(r.deleteHlcs);
        _reportSkipped(scope, l10n, res, titles);
      },
    );
    if (!r.isComplete) {
      await _showFailures(r, await _titles(r.failed.map((f) => f.id)));
    }
    return r.isComplete;
  }

  /// Titles of the (at most 50 shown) tasks in [ids], read now.
  Future<Map<String, String>> _titles(Iterable<String> ids) async {
    final out = <String, String>{};
    for (final id in ids.take(50)) {
      final row = await _repo.find(id);
      if (row != null) out[id] = row.title;
    }
    return out;
  }

  /// After a guarded undo: names the tasks it left alone. Silent when nothing
  /// was skipped (the change is its own feedback).
  void _reportSkipped(
    TfOverlayController? scope,
    AppLocalizations l10n,
    BulkResult res,
    Map<String, String> titles,
  ) {
    if (res.skipped.isEmpty) return;
    final names = [
      for (final id in res.skipped) titles[id] ?? l10n.tasklistFailUnknownTask,
    ];
    final shown = names.take(3).join(', ');
    final list = names.length > 3
        ? l10n.tasklistUndoSkippedTitles(shown, names.length - 3)
        : shown;
    scope?.showToast(
      TfToastData(
        message: l10n.tasklistUndoPartial(
          res.updated.length,
          res.skipped.length,
          list,
        ),
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.warning,
      ),
    );
  }

  Future<void> duplicate(String id) async {
    final repo = _repo;
    final context = _context();
    final l10n = context.l10n;
    TaskRow? copy;
    final ok = await runWrite(
      context,
      _ref,
      where: 'tasks.duplicate',
      write: () async => copy = await repo.duplicate(id),
    );
    if (!ok || !context.mounted) return;
    final id2 = copy!.id;
    showUndoToast(
      context,
      _ref,
      message: l10n.tasklistDuplicated,
      undo: () async {
        final r = await repo.bulkDelete({id2});
        if (!r.isComplete) throw StateError('undo failed');
      },
    );
  }

  Future<void> reorder(String id, ReorderTarget target) => runWrite(
        _context(),
        _ref,
        where: 'tasks.reorder',
        write: () async => _repo.reorder(
          id,
          afterId: target.afterId,
          beforeId: target.beforeId,
        ),
      );

  /// The board's drop: one task to [status], optionally to a place beside
  /// [afterId] or [beforeId], in one transaction guarded by the hlc of the
  /// card that was dragged (a task edited elsewhere since is refused, not
  /// overwritten). A status change offers a guarded Undo; a change of place
  /// alone is its own feedback. Returns true when the task was written.
  Future<bool> moveOnBoard(
    TaskRow row, {
    required TaskStatus status,
    required String columnName,
    String? afterId,
    String? beforeId,
  }) async {
    final repo = _repo;
    final context = _context();
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    TaskMoveResult? move;
    var stale = false;
    final ok = await runWrite(
      context,
      _ref,
      where: 'tasks.boardMove',
      message: l10n.kanbanMoveFailed,
      write: () async {
        try {
          move = await repo.moveTo(
            row.id,
            status: status,
            afterId: afterId,
            beforeId: beforeId,
            expectedHlc: row.hlc,
          );
        } on TaskChangedElsewhere {
          stale = true;
        }
      },
    );
    if (!ok) return false;
    if (stale) {
      scope?.showToast(
        TfToastData(
          message: l10n.kanbanMoveStale,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
      return false;
    }
    final result = move!;
    if (!context.mounted || !result.changed) return true;
    if (result.previous.status != result.current.status) {
      showUndoToast(
        context,
        _ref,
        message: l10n.kanbanMovedTo(row.title, columnName),
        debugLabel: 'tasks.boardMove',
        undo: () async {
          if (!await repo.undoMove(result)) throw const UndoRefused();
        },
      );
    }
    return true;
  }

  /// A precise report: what was not changed and why. All-or-nothing writes
  /// have one reason for everything; a partial result lists each task.
  Future<void> _showFailures(
    BulkResult result,
    Map<String, String> titles,
  ) async {
    final context = _context();
    if (!context.mounted) return;
    final l10n = context.l10n;
    String why(BulkFailure f) => switch (f.reason) {
          BulkFailureReason.notFound => l10n.tasklistFailNotFound,
          BulkFailureReason.projectNotFound => l10n.tasklistFailProject,
          BulkFailureReason.rolledBack => l10n.tasklistFailRolledBack,
        };
    final allRolledBack = result.updated.isEmpty &&
        result.failed.every((f) => f.reason == BulkFailureReason.rolledBack);
    await showTfDialog<void>(
      context,
      barrierDismissible: true,
      barrierLabel: l10n.commonClose,
      builder: (ctx) => TfDismissOnEscape(
          child: TfDialog(
        title: l10n.tasklistFailTitle(result.failed.length),
        message: allRolledBack
            ? l10n.tasklistFailAllOrNothing
            : l10n.tasklistFailSummary(
                result.updated.length,
                result.updated.length + result.failed.length,
                result.failed.length,
              ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final f in result.failed.take(50))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                child: Text(
                  l10n.tasklistFailRow(
                    titles[f.id] ?? l10n.tasklistFailUnknownTask,
                    why(f),
                  ),
                ),
              ),
            if (result.failed.length > 50)
              Text(l10n.tasklistFailMore(result.failed.length - 50)),
          ],
        ),
        actions: [
          TfButton.primary(
            label: l10n.commonClose,
            autofocus: true,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      )),
    );
  }
}
