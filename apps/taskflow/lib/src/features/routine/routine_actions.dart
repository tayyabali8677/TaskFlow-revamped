/// Everything the routine screens write.
///
/// Every write goes through [RoutineRepository], which stamps the clock inside
/// itself. A value change shows at once and, if the write fails, goes back
/// visibly with a toast (SI S-39). Archive and delete offer a guarded Undo: the
/// undo runs only while the item is as the action left it (compared by hlc).
///
/// A value is written as an absolute number (`setValue`), computed from what
/// the screen currently shows, so quick taps on a counter land in order and
/// the stored value always equals what was shown last.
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
import 'routine_model.dart';
import 'routine_providers.dart';

Future<void> _undoable(Future<void> Function() body) async {
  try {
    await body();
  } on StateError {
    throw const UndoRefused(UndoRefusal.gone);
  }
}

class RoutineActions {
  RoutineActions(this.context, this.ref);

  /// A context that outlives the rows (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  RoutineRepository get _repo => ref.read(routineRepositoryProvider);

  /// What a row shows for [model] right now: the pending value if a write is
  /// running, else the stored one.
  int shownValue(RoutineItemModel model) =>
      ref
          .read(pendingRoutineProvider)[routineKey(model.item.id, model.date)]
          ?.value ??
      model.value;

  /// Sets the day's value of [model]'s item to [value] (a check stores 0 or 1).
  Future<void> setValue(RoutineItemModel model, int value) async {
    if (value < 0) value = 0;
    final key = routineKey(model.item.id, model.date);
    final pending = ref.read(pendingRoutineProvider.notifier);
    pending.begin(key, value);
    final ok = await runWrite(
      context,
      ref,
      where: 'routine.setValue',
      revert: () => pending.failed(key),
      write: () => _repo.setValue(model.item.id, model.date, value),
    );
    if (ok) pending.succeeded(key);
  }

  /// Flips a check item.
  Future<void> toggle(RoutineItemModel model) =>
      setValue(model, shownValue(model) >= model.item.target ? 0 : 1);

  Future<void> step(RoutineItemModel model, int delta) =>
      setValue(model, shownValue(model) + delta);

  /// Removes the day's logged value.
  Future<void> clearValue(RoutineItemModel model) => setValue(model, 0);

  // ── the item ────────────────────────────────────────────────────────────

  Future<void> archive(RoutineItemRow item) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    RoutineItemRow? row;
    final ok = await runWrite(
      context,
      ref,
      where: 'routine.archive',
      write: () async => row = await _repo.archiveItem(item.id),
    );
    if (!ok) return;
    final hlc = row?.hlc;
    toaster.show(
      message: l10n.routineToastArchived(item.name),
      debugLabel: 'routine.archive',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.findItem(item.id))?.hlc == hlc,
        undo: () => _undoable(() => _repo.unarchiveItem(item.id)),
      ),
    );
  }

  Future<void> unarchive(RoutineItemRow item) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    RoutineItemRow? row;
    final ok = await runWrite(
      context,
      ref,
      where: 'routine.unarchive',
      write: () async => row = await _repo.unarchiveItem(item.id),
    );
    if (!ok) return;
    final hlc = row?.hlc;
    toaster.show(
      message: l10n.routineToastUnarchived(item.name),
      debugLabel: 'routine.unarchive',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.findItem(item.id))?.hlc == hlc,
        undo: () => _undoable(() => _repo.archiveItem(item.id)),
      ),
    );
  }

  /// Confirms, deletes the item with its logs and offers a guarded Undo.
  Future<bool> delete(RoutineItemRow item) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final counts = await _repo.deleteCounts(item.id);
    if (!context.mounted) return false;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.routineDeleteTitle(item.name),
      message: l10n.routineDeleteMessage,
      confirmLabel: l10n.routineDeleteConfirm,
      cancelLabel: l10n.routineCancel,
      consequences: [
        TfConsequence(
          label: l10n.routineDeleteLogs,
          count: '${counts.byTable['routine_logs'] ?? 0}',
        ),
      ],
    );
    if (!confirmed || !context.mounted) return false;
    String? deleteHlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'routine.delete',
      write: () async =>
          deleteHlc = (await _repo.deleteItem(item.id)).deleteHlc,
    );
    if (!ok) return false;
    toaster.show(
      message: l10n.routineToastDeleted(item.name),
      debugLabel: 'routine.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => deleteHlc != null,
        undo: () => mapRestoreErrors(
          () => _repo.restoreItem(item.id, expectedHlc: deleteHlc!),
        ),
      ),
    );
    return true;
  }

  Future<void> moveBy(List<String> ordered, int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= ordered.length) return;
    final ids = [...ordered];
    ids.insert(target, ids.removeAt(index));
    await runWrite(
      context,
      ref,
      where: 'routine.reorder',
      write: () => _repo.reorder(ids),
    );
  }

  /// Adds a check item named [name].
  Future<void> addStarter(String name, String icon) => runWrite(
        context,
        ref,
        where: 'routine.starter',
        write: () => _repo.createItem(name: name, icon: icon),
      );
}
