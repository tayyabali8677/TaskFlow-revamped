/// Everything the Goals screen writes.
///
/// Every write goes through [GoalRepository], which stamps the clock inside
/// itself. A key result value shows at once and, if the write fails, goes back
/// visibly with a toast. Status changes, a copy to the next quarter, unlinking
/// and deleting offer a guarded Undo: it runs only while the row is as the
/// action left it (compared by hlc), so an undo never clobbers a newer edit.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/life_providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';
import 'goal_labels.dart';
import 'goals_model.dart';
import 'goals_providers.dart';

class GoalActions {
  GoalActions(this.context, this.ref);

  /// A context that outlives the cards (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  GoalRepository get _repo => ref.read(goalRepositoryProvider);

  // ── key results ───────────────────────────────────────────────────────

  /// What a key result shows now: the pending value if a write is running,
  /// else the stored one.
  double shown(KeyResultRow kr) =>
      ref.read(pendingKeyResultsProvider)[kr.id]?.value ?? kr.currentValue;

  /// Sets [kr]'s current value (never below 0).
  Future<bool> setValue(KeyResultRow kr, double value) async {
    if (value < 0) value = 0;
    final pending = ref.read(pendingKeyResultsProvider.notifier);
    pending.begin(kr.id, value);
    final ok = await runWrite(
      context,
      ref,
      where: 'goals.keyResult',
      revert: () => pending.failed(kr.id),
      write: () => _repo.setProgress(kr.id, value),
    );
    if (ok) pending.succeeded(kr.id);
    return ok;
  }

  /// One tap of the stepper: [direction] is +1 or -1.
  Future<bool> step(KeyResultRow kr, int direction) =>
      setValue(kr, shown(kr) + direction * keyResultStep(kr.targetValue));

  Future<void> deleteKeyResult(KeyResultRow kr) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    String? deleteHlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'goals.deleteKeyResult',
      write: () async =>
          deleteHlc = (await _repo.deleteKeyResult(kr.id)).deleteHlc,
    );
    if (!ok) return;
    toaster.show(
      message: l10n.goalsToastKeyResultDeleted(kr.title),
      debugLabel: 'goals.deleteKeyResult',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => deleteHlc != null,
        undo: () => mapRestoreErrors(
          () => _repo.restoreKeyResult(kr.id, expectedHlc: deleteHlc!),
        ),
      ),
    );
  }

  // ── status ────────────────────────────────────────────────────────────

  Future<void> _setStatus(
    GoalRow goal,
    String status,
    String Function(String name) message,
  ) async {
    final toaster = UndoToaster(context, ref);
    GoalRow? after;
    final ok = await runWrite(
      context,
      ref,
      where: 'goals.status',
      write: () async =>
          after = await _repo.update(goal.id, status: Value(status)),
    );
    if (!ok) return;
    final hlc = after?.hlc;
    if (hlc == null || hlc == goal.hlc) return;
    toaster.show(
      message: message(goal.title),
      debugLabel: 'goals.status',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(goal.id))?.hlc == hlc,
        undo: () async {
          await _repo.update(goal.id, status: Value(goal.status));
        },
      ),
    );
  }

  Future<void> markAchieved(GoalRow goal) => _setStatus(
        goal,
        'achieved',
        (n) => context.l10n.goalsToastAchieved(n),
      );

  Future<void> abandon(GoalRow goal) => _setStatus(
        goal,
        'abandoned',
        (n) => context.l10n.goalsToastAbandoned(n),
      );

  Future<void> reopen(GoalRow goal) => _setStatus(
        goal,
        'active',
        (n) => context.l10n.goalsToastReopened(n),
      );

  // ── copy, delete ──────────────────────────────────────────────────────

  /// Copies [goal] into the next quarter (key results with progress reset, links
  /// not copied). Undo deletes the copy while it is untouched.
  Future<void> duplicate(GoalRow goal) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    GoalRow? copy;
    final ok = await runWrite(
      context,
      ref,
      where: 'goals.duplicate',
      write: () async => copy = await _repo.duplicateToNextQuarter(goal.id),
    );
    final made = copy;
    if (!ok || made == null) return;
    toaster.show(
      message: l10n.goalsToastDuplicated(
        goal.title,
        quarterLabel(l10n, made.quarter),
      ),
      debugLabel: 'goals.duplicate',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(made.id))?.hlc == made.hlc,
        undo: () async {
          await _repo.delete(made.id);
        },
      ),
    );
  }

  /// Confirms, deletes the goal with its key results and links, and offers a
  /// guarded Undo. Resolves with whether it was deleted.
  Future<bool> delete(GoalRow goal) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final counts = await _repo.deleteCounts(goal.id);
    if (!context.mounted) return false;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.goalsDeleteTitle(goal.title),
      message: l10n.goalsDeleteMessage,
      confirmLabel: l10n.goalsDeleteConfirm,
      cancelLabel: l10n.goalsCancel,
      consequences: [
        TfConsequence(
          label: l10n.goalsDeleteKeyResults,
          count: '${counts.byTable['key_results'] ?? 0}',
        ),
        TfConsequence(
          label: l10n.goalsDeleteLinks,
          count: '${counts.byTable['goal_links'] ?? 0}',
        ),
      ],
    );
    if (!confirmed || !context.mounted) return false;
    String? deleteHlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'goals.delete',
      write: () async => deleteHlc = (await _repo.delete(goal.id)).deleteHlc,
    );
    if (!ok) return false;
    toaster.show(
      message: l10n.goalsToastDeleted(goal.title),
      debugLabel: 'goals.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => deleteHlc != null,
        undo: () => mapRestoreErrors(
          () => _repo.restore(goal.id, expectedHlc: deleteHlc!),
        ),
      ),
    );
    return true;
  }

  // ── links ─────────────────────────────────────────────────────────────

  Future<bool> link(String goalId, String type, String targetId) => runWrite(
        context,
        ref,
        where: 'goals.link',
        write: () async {
          await _repo.link(goalId, type, targetId);
        },
      );

  Future<void> unlink(String goalId, GoalLinkItem item) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    var removed = false;
    final ok = await runWrite(
      context,
      ref,
      where: 'goals.unlink',
      write: () async =>
          removed = await _repo.unlink(goalId, item.type, item.id),
    );
    if (!ok || !removed) return;
    toaster.show(
      message: l10n.goalsToastUnlinked(item.name),
      debugLabel: 'goals.unlink',
      undo: UndoGuard.ifUnchanged(
        // Back only while nobody has linked it again.
        stillMatches: () async => !(await _repo.linksOf(goalId))
            .any((l) => l.targetType == item.type && l.targetId == item.id),
        undo: () async {
          await _repo.link(goalId, item.type, item.id);
        },
      ),
    );
  }

  // ── check-in ──────────────────────────────────────────────────────────

  Future<void> checkInDone(LocalDate today) => runWrite(
        context,
        ref,
        where: 'goals.checkIn',
        write: () => ref.read(goalCheckInProvider.notifier).done(today),
      ).then((_) {});
}
