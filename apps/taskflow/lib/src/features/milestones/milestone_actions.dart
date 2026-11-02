/// Everything the milestone screens write.
///
/// Every write goes through [MilestoneRepository], which stamps the clock
/// inside itself. Completing or reopening a milestone and deleting one offer a
/// guarded Undo: it runs only while the milestone is as the action left it
/// (compared by hlc). Deleting a milestone keeps its tasks and unlinks them in
/// the same transaction; Undo relinks only the tasks still as the delete left
/// them.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/life_providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';

class MilestoneActions {
  MilestoneActions(this.context, this.ref);

  /// A context that outlives the rows (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  MilestoneRepository get _repo => ref.read(milestoneRepositoryProvider);

  Future<void> _setDone(MilestoneRow m, bool done) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    MilestoneRow? after;
    final ok = await runWrite(
      context,
      ref,
      where: 'milestones.status',
      write: () async =>
          after = done ? await _repo.complete(m.id) : await _repo.reopen(m.id),
    );
    if (!ok) return;
    final hlc = after?.hlc;
    if (hlc == null || hlc == m.hlc) return;
    toaster.show(
      message: done
          ? l10n.milesToastCompleted(m.name)
          : l10n.milesToastReopened(m.name),
      debugLabel: 'milestones.status',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(m.id))?.hlc == hlc,
        undo: () async {
          // Back to what it was: completed, or the stored status it had.
          await _repo.update(
            m.id,
            status: Value(m.status),
          );
        },
      ),
    );
  }

  Future<void> complete(MilestoneRow m) => _setDone(m, true);

  Future<void> reopen(MilestoneRow m) => _setDone(m, false);

  /// Moves the milestone at [index] of [ordered] by [delta] places.
  Future<void> moveBy(List<String> ordered, int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= ordered.length) return;
    final ids = [...ordered];
    ids.insert(target, ids.removeAt(index));
    await runWrite(
      context,
      ref,
      where: 'milestones.reorder',
      write: () => _repo.reorder(ids),
    );
  }

  /// Confirms, deletes the milestone (its tasks stay, unlinked) and offers a
  /// guarded Undo. Resolves with whether it was deleted.
  Future<bool> delete(MilestoneRow m) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final linked = (await _repo.tasksOf(m.id)).length;
    if (!context.mounted) return false;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.milesDeleteTitle(m.name),
      message: l10n.milesDeleteMessage,
      confirmLabel: l10n.milesDeleteConfirm,
      cancelLabel: l10n.milesCancel,
      consequences: [
        TfConsequence(label: l10n.milesDeleteTasks, count: '$linked'),
      ],
    );
    if (!confirmed || !context.mounted) return false;
    MilestoneDeletion? deletion;
    final ok = await runWrite(
      context,
      ref,
      where: 'milestones.delete',
      write: () async => deletion = await _repo.delete(m.id),
    );
    final done = deletion;
    if (!ok || done == null) return false;
    toaster.show(
      message: l10n.milesToastDeleted(m.name),
      debugLabel: 'milestones.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => done.counts.deleteHlc != null,
        undo: () => mapRestoreErrors(() => _repo.restore(m.id, from: done)),
      ),
    );
    return true;
  }

  // ── tasks ─────────────────────────────────────────────────────────────

  Future<bool> linkTask(String milestoneId, String taskId) => runWrite(
        context,
        ref,
        where: 'milestones.linkTask',
        write: () => _repo.linkTask(milestoneId, taskId),
      );

  Future<bool> unlinkTask(String taskId) => runWrite(
        context,
        ref,
        where: 'milestones.unlinkTask',
        write: () async {
          await _repo.unlinkTask(taskId);
        },
      );
}
