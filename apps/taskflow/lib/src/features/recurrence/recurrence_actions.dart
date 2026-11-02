/// Whole-series actions: pause, resume, stop repeating and delete.
///
/// Two clearly separate ways out of a repeat: [stopRepeatingFlow] keeps the
/// task (with its notes, subtasks and tags) and removes only the rule and its
/// stored day changes; [deleteSeriesFlow] deletes the task and everything.
///
/// Deleting a series tombstones its template task, its rule, every stored
/// occurrence change, and the reminders, subtasks and tags that hang off the
/// template, in one subtree. The confirm shows the counts from the same walk,
/// and Undo goes through the hardened restore pinned to that delete's stamp.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';

/// Confirms with the real counts, deletes the series of [taskId], offers Undo.
/// Returns whether it was deleted.
Future<bool> deleteSeriesFlow(
  BuildContext context,
  WidgetRef ref, {
  required String taskId,
  required String title,
}) async {
  final tasks = ref.read(taskRepositoryProvider);
  final tombstones = ref.read(tombstoneServiceProvider);
  final toaster = UndoToaster(context, ref);
  final scope = TfOverlayScope.maybeOf(context);
  final l10n = context.l10n;
  SubtreeCounts counts;
  try {
    counts = await tasks.deleteCounts(taskId);
  } on Object {
    scope?.showToast(
      TfToastData(
        message: l10n.errorWriteFailed,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.error,
      ),
    );
    return false;
  }
  if (!context.mounted) return false;
  int n(String table) => counts.byTable[table] ?? 0;
  final confirmed = await showTfDestructiveDialog(
    context,
    title: l10n.rruleDeleteTitle(title),
    message: l10n.rruleDeleteMessage,
    confirmLabel: l10n.rruleDeleteConfirm,
    cancelLabel: l10n.rruleCancel,
    consequences: [
      TfConsequence(label: l10n.rruleDeleteSeries, count: '${n('tasks')}'),
      TfConsequence(
          label: l10n.rruleDeleteRules, count: '${n('recurrence_rules')}'),
      if (n('recurrence_overrides') > 0)
        TfConsequence(
          label: l10n.rruleDeleteChanged,
          count: '${n('recurrence_overrides')}',
        ),
      if (n('reminders') > 0)
        TfConsequence(
          label: l10n.rruleDeleteReminders,
          count: '${n('reminders')}',
        ),
      if (n('subtasks') > 0)
        TfConsequence(
          label: l10n.rruleDeleteSubtasks,
          count: '${n('subtasks')}',
        ),
    ],
  );
  if (!confirmed || !context.mounted) return false;
  final ok = await runWrite(
    context,
    ref,
    where: 'recurrence.delete',
    write: () async => counts = await tasks.delete(taskId),
  );
  if (!ok) return false;
  toaster.show(
    message: l10n.rruleToastDeleted(title),
    debugLabel: 'recurrence.delete',
    undo: guardedRestore(
      tombstones,
      'tasks',
      taskId,
      deleteHlc: counts.deleteHlc,
    ),
  );
  return true;
}

/// Pauses or resumes [entry]. A paused rule produces no occurrences until
/// resumed; nothing is deleted.
Future<bool> setSeriesPaused(
  BuildContext context,
  WidgetRef ref,
  RecurrenceRuleEntry entry, {
  required String title,
  required bool paused,
}) async {
  final repo = ref.read(recurrenceRuleRepositoryProvider);
  final scope = TfOverlayScope.maybeOf(context);
  final l10n = context.l10n;
  final ok = await runWrite(
    context,
    ref,
    where: 'recurrence.pause',
    write: () async {
      if (paused) {
        await repo.pause(entry.id);
      } else {
        await repo.resume(entry.id);
      }
    },
  );
  if (ok) {
    scope?.showToast(
      TfToastData(
        message: paused
            ? l10n.rruleToastPaused(title)
            : l10n.rruleToastResumed(title),
        dismissLabel: l10n.commonDismiss,
      ),
    );
  }
  return ok;
}

/// "Stop repeating, keep the task": confirms with the real counts, tombstones
/// the rule and its stored day changes and makes the task an ordinary task
/// again, all in one transaction, and offers Undo. Returns whether it stopped.
///
/// Undo revives the rule and its changes and hides the task again, only while
/// the rule still carries the stamp the delete left.
Future<bool> stopRepeatingFlow(
  BuildContext context,
  WidgetRef ref, {
  required String ruleId,
  required String title,
}) async {
  final rules = ref.read(recurrenceRuleRepositoryProvider);
  final toaster = UndoToaster(context, ref);
  final scope = TfOverlayScope.maybeOf(context);
  final l10n = context.l10n;
  SubtreeCounts counts;
  try {
    counts = await rules.deleteCounts(ruleId);
  } on Object {
    scope?.showToast(
      TfToastData(
        message: l10n.errorWriteFailed,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.error,
      ),
    );
    return false;
  }
  if (!context.mounted) return false;
  final changed = counts.byTable['recurrence_overrides'] ?? 0;
  final confirmed = await showTfDestructiveDialog(
    context,
    title: l10n.rstopTitle(title),
    message: l10n.rstopMessage(title),
    confirmLabel: l10n.rstopConfirm,
    cancelLabel: l10n.rruleCancel,
    consequences: [
      TfConsequence(
        label: l10n.rstopRule,
        count: '${counts.byTable['recurrence_rules'] ?? 1}',
      ),
      if (changed > 0)
        TfConsequence(label: l10n.rstopChanged, count: '$changed'),
    ],
  );
  if (!confirmed || !context.mounted) return false;
  RuleRemoval? removal;
  final ok = await runWrite(
    context,
    ref,
    where: 'recurrence.stop',
    write: () async => removal = await rules.delete(ruleId),
  );
  final done = removal;
  if (!ok || done == null) return false;
  toaster.show(
    message: l10n.rstopToast(title),
    debugLabel: 'recurrence.stop',
    undo: UndoGuard.ifUnchanged(
      stillMatches: () async => done.deleteHlc != null,
      undo: () => mapRestoreErrors(() => rules.restore(done)),
    ),
  );
  return true;
}
