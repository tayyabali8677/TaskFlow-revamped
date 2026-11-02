/// Writes the focus screens make: the timer's controls and deleting a
/// recorded session.
///
/// Each goes through `runWrite`, so a failure reports the error and shows the
/// standard "put back" toast instead of raw exception text, and a delete ends
/// in a guarded Undo.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart' show FocusSettings;
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/time_providers.dart';
import '../../l10n/l10n.dart';
import 'focus_controller.dart';
import 'focus_labels.dart';
import 'focus_stats_providers.dart';

/// The timer's controls, bound to one widget. Construct it inside an event
/// handler: it reads [context] and [ref] when the handler runs.
final class FocusActions {
  FocusActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  FocusController get _controller => ref.read(focusControllerProvider.notifier);

  /// Starts a session. When one is already active, asks first: the old one's
  /// finished work is kept either way, but a replaced session is never a
  /// surprise. Resolves to whether a session was started.
  Future<bool> start({String? taskId, String? taskTitle}) async {
    final l10n = context.l10n;
    final active =
        ref.read(focusControllerProvider).value?.timer.isActive ?? false;
    if (active) {
      final title = taskTitle;
      final confirmed = await showTfConfirmDialog(
        context,
        title: l10n.focusReplaceTitle,
        message: title == null || title.trim().isEmpty
            ? l10n.focusReplaceMessageFree
            : l10n.focusReplaceMessage(title),
        confirmLabel: l10n.focusReplaceConfirm,
        cancelLabel: l10n.focusReplaceCancel,
      );
      if (!confirmed || !context.mounted) return false;
    }
    return runWrite(
      context,
      ref,
      where: 'focus.start',
      write: () => _controller.start(
        taskId: taskId,
        taskTitle: taskTitle,
        replace: active,
      ),
    );
  }

  Future<bool> pause() => run('focus.pause', () => _controller.pause());

  Future<bool> resume() => run('focus.resume', () => _controller.resume());

  Future<bool> skip() => run('focus.skip', () => _controller.skip());

  Future<bool> stop() => run('focus.stop', () => _controller.stop());

  Future<bool> run(String where, Future<Object?> Function() op) =>
      runWrite(context, ref, where: where, write: op);

  /// Saves new durations and the daily goal.
  Future<bool> saveSettings(FocusSettings settings, int goalMinutes) =>
      runWrite(
        context,
        ref,
        where: 'focus.settings',
        write: () async {
          await _controller.applySettings(settings);
          await ref.read(focusGoalProvider.notifier).set(goalMinutes);
        },
      );
}

/// Deletes the recorded session [row] and offers a guarded Undo: it only
/// restores while the session is as the delete left it.
Future<bool> deleteFocusSession(
  BuildContext context,
  WidgetRef ref,
  FocusSessionRow row,
) async {
  final l10n = context.l10n;
  final repo = ref.read(focusSessionRepositoryProvider);
  final title = focusSessionTitle(l10n, row);
  SubtreeCounts? counts;
  final ok = await runWrite(
    context,
    ref,
    where: 'focus.deleteSession',
    write: () async => counts = await repo.delete(row.id),
  );
  final hlc = counts?.deleteHlc;
  if (!ok || hlc == null || !context.mounted) return ok;
  showUndoToast(
    context,
    ref,
    message: l10n.focusToastDeleted(title),
    debugLabel: 'focus.deleteSession',
    undo: () async {
      try {
        await repo.restore(row.id, expectedHlc: hlc);
      } on RestoreRefused {
        throw const UndoRefused();
      } on StateError {
        throw const UndoRefused(UndoRefusal.gone);
      } finally {}
    },
  );
  return true;
}
