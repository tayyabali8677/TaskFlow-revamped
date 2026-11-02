/// Every write the Tasks list and its bulk bar make, in one place.
///
/// One object per screen, built over the screen's own (always mounted)
/// context: a row that completes leaves the list while the write is still
/// settling, so a row's context cannot be trusted for the toast that follows.
///
/// Rules:
///  * a write that touches fields goes through `bulkUpdate` (one transaction,
///    all or nothing) even for one task, so single and bulk share one path;
///  * before writing, the previous values are captured; after a success an
///    Undo toast restores exactly those fields, guarded so that it refuses if
///    any of the tasks changed since (`UndoGuard`);
///  * a failure is reported precisely (which tasks, why) and never silently
///    partial; a thrown error reverts through `runWrite`.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';
import 'task_list_model.dart';

class TaskActions {
  TaskActions(this._context, this._ref);

  final BuildContext Function() _context;
  final WidgetRef _ref;

  TaskRepository get _repo => _ref.read(taskRepositoryProvider);
  TaskTagRepository get _tagRepo => _ref.read(taskTagRepositoryProvider);

  /// Applies [patch] to [ids]. [message] words the success toast. Returns true
  /// when every task was written.
  Future<bool> applyPatch(
    Set<String> ids,
    TaskPatch patch, {
    required String Function(AppLocalizations l10n, int count) message,
    VoidCallback? revert,
    bool undoable = true,
  }) async {
    final context = _context();
    final l10n = context.l10n;
    BulkResult? result;
    final previous = <String, TaskRow>{};
    final ok = await runWrite(
      context,
      _ref,
      where: 'tasks.bulkUpdate',
      revert: revert,
      write: () async {
        for (final id in ids) {
          final row = await _repo.find(id);
          if (row != null) previous[id] = row;
        }
        result = await _repo.bulkUpdate(ids, patch);
      },
    );
    if (!ok || !context.mounted) return false;
    final r = result!;
    if (r.updated.isEmpty) {
      revert?.call();
      await _showFailures(r, previous);
      return false;
    }
    final restore = {
      for (final id in r.updated) id: restorePatch(previous[id]!, patch),
    };
    final stamps = <String, String?>{};
    for (final id in r.updated) {
      stamps[id] = (await _repo.find(id))?.hlc;
    }
    if (!context.mounted) return false;
    Future<void> undo() async {
      final result = await _repo.bulkRestore(restore);
      if (!result.isComplete) throw StateError('undo failed');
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
        undo: UndoGuard.ifUnchanged(
          stillMatches: UndoGuard.all([
            for (final e in stamps.entries)
              UndoGuard.sameHlc(
                expected: e.value ?? '',
                current: () async => (await _repo.find(e.key))?.hlc,
              ),
          ]),
          undo: undo,
        ),
      );
    } else {
      TfOverlayScope.maybeOf(context)?.showToast(
        TfToastData(message: text, dismissLabel: l10n.commonDismiss),
      );
    }
    if (!r.isComplete) await _showFailures(r, previous);
    return r.isComplete;
  }

  /// Adds or removes [tagId] on [ids], undoable.
  Future<bool> changeTag(Set<String> ids, String tagId,
      {required bool add}) async {
    final context = _context();
    final l10n = context.l10n;
    BulkResult? result;
    final before = <String, Set<String>>{};
    final titles = <String, TaskRow>{};
    final ok = await runWrite(
      context,
      _ref,
      where: 'tasks.bulkTag',
      write: () async {
        for (final id in ids) {
          final row = await _repo.find(id);
          if (row == null) continue;
          titles[id] = row;
          before[id] = (await _tagRepo.tagIdsForTask(id)).toSet();
        }
        result = await _tagRepo.bulkChangeTag(ids, tagId, add: add);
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
      after[id] = (await _tagRepo.tagIdsForTask(id)).toSet();
    }
    if (!context.mounted) return false;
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
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async {
          for (final e in after.entries) {
            final now = (await _tagRepo.tagIdsForTask(e.key)).toSet();
            if (now.length != e.value.length || !now.containsAll(e.value)) {
              return false;
            }
          }
          return true;
        },
        undo: () => _tagRepo.restoreTags({
          for (final id in r.updated) id: before[id]!,
        }),
      ),
    );
    if (!r.isComplete) await _showFailures(r, titles);
    return r.isComplete;
  }

  /// Confirms with the real counts, deletes, offers Undo.
  Future<bool> delete(Set<String> ids) async {
    final context = _context();
    final l10n = context.l10n;
    final SubtreeCounts counts;
    try {
      counts = await _repo.bulkDeleteCounts(ids);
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
    final titles = <String, TaskRow>{};
    final ok = await runWrite(
      context,
      _ref,
      where: 'tasks.delete',
      write: () async {
        for (final id in ids) {
          final row = await _repo.find(id);
          if (row != null) titles[id] = row;
        }
        result = await _repo.bulkDelete(ids);
      },
    );
    if (!ok || !context.mounted) return false;
    final r = result!;
    if (r.updated.isEmpty) {
      await _showFailures(r, titles);
      return false;
    }
    final gone = r.updated.toSet();
    showUndoToast(
      context,
      _ref,
      message: r.isComplete
          ? l10n.tasklistDeleted(gone.length)
          : l10n.tasklistBulkPartial(gone.length, ids.length, r.failed.length),
      debugLabel: 'tasks.delete',
      // Pinned to what each delete stamped: a task changed or deleted again
      // since makes the whole undo decline (UndoRefused), nothing revived.
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => r.deleteHlcs.length == gone.length,
        undo: () => mapRestoreErrors(
          () => _repo.restoreDeleted(r.deleteHlcs),
        ),
      ),
    );
    if (!r.isComplete) await _showFailures(r, titles);
    return r.isComplete;
  }

  Future<void> duplicate(String id) async {
    final context = _context();
    final l10n = context.l10n;
    TaskRow? copy;
    final ok = await runWrite(
      context,
      _ref,
      where: 'tasks.duplicate',
      write: () async => copy = await _repo.duplicate(id),
    );
    if (!ok || !context.mounted) return;
    final id2 = copy!.id;
    showUndoToast(
      context,
      _ref,
      message: l10n.tasklistDuplicated,
      undo: () async {
        final r = await _repo.bulkDelete({id2});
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

  /// A precise report: what was not changed and why. All-or-nothing writes
  /// have one reason for everything; a partial result lists each task.
  Future<void> _showFailures(
    BulkResult result,
    Map<String, TaskRow> rows,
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
                    rows[f.id]?.title ?? l10n.tasklistFailUnknownTask,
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
