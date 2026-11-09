/// The one write the Gantt makes: moving or stretching a bar.
///
/// Rules (the same as the board's):
///  * the write carries the `hlc` the bar was drawn with, so a task edited
///    elsewhere meanwhile is never overwritten (nothing is written and the
///    person is told);
///  * dates are written together in one transaction;
///  * a thrown error leaves the task where it was and says so;
///  * a success offers Undo, which puts the old dates back only if the task is
///    still exactly as this write left it (same hlc).
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/feedback/write_failed.dart';
import '../../../core/undo/undo_service.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import 'gantt_model.dart';

class GanttActions {
  GanttActions(this._context, this._ref);

  final BuildContext Function() _context;
  final WidgetRef _ref;

  /// Gives [bar] the span [next]. [conflicts] names the blockers (or blocked
  /// tasks) the new dates collide with; the write still happens, with a
  /// warning in the message. Returns true when the dates were written.
  Future<bool> reschedule(
    GanttBar bar,
    TimelineSpan next, {
    List<String> conflicts = const [],
  }) async {
    final edit = planReschedule(bar.span, next);
    if (edit.isEmpty) return true;
    final repo = _ref.read(taskRepositoryProvider);
    final context = _context();
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);

    PatchValue<LocalDate?> v(LocalDate? d) =>
        d == null ? const PatchValue.absent() : PatchValue(d);
    final patch = TaskPatch(
      startDate: v(edit.startDate),
      dueDate: v(edit.dueDate),
      scheduledDate: v(edit.scheduledDate),
    );

    BulkResult? result;
    var changedElsewhere = false;
    final ok = await runWrite(
      context,
      _ref,
      where: 'gantt.reschedule',
      write: () async {
        try {
          result = await repo.bulkUpdate(
            {bar.id},
            patch,
            expectedHlcs: {bar.id: bar.hlc},
          );
        } on TaskChangedElsewhere {
          changedElsewhere = true;
          return;
        }
        if (result!.updated.isEmpty) throw StateError('reschedule failed');
      },
    );
    if (changedElsewhere) {
      scope?.showToast(
        TfToastData(
          message: l10n.ganttChangedElsewhere(bar.title),
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
      return false;
    }
    if (!ok || !context.mounted) return ok;

    final r = result!;
    final before = r.previous[bar.id]!;
    PatchValue<LocalDate?> back(LocalDate? now, LocalDate? old) =>
        now == null ? const PatchValue.absent() : PatchValue(old);
    final restore = TaskPatch(
      startDate: back(edit.startDate, before.startDate),
      dueDate: back(edit.dueDate, before.dueDate),
      scheduledDate: back(edit.scheduledDate, before.scheduledDate),
    );
    final message = conflicts.isEmpty
        ? l10n.ganttMoved(bar.title)
        : l10n.ganttMovedConflict(bar.title, conflicts.first);
    showUndoToast(
      context,
      _ref,
      message: message,
      debugLabel: 'gantt.reschedule',
      undo: () async {
        final res = await repo.bulkRestore(
          {bar.id: restore},
          expectedHlcs: r.hlcs,
        );
        if (res.failed.isNotEmpty) throw StateError('undo failed');
      },
    );
    return true;
  }
}
