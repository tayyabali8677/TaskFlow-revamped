/// Everything the morning and evening rituals write, in one place.
///
/// Writes go through [RitualRepository] and [TaskRepository], which stamp and
/// keep the Class 6 text rules; nothing here touches sync columns. A ritual
/// row is created by the first write (so opening a flow leaves no trace), and
/// the cursor (`step`) is written on every step change: leaving, crashing or
/// switching flow resumes where the person stopped. Moving tasks offers a
/// **guarded** Undo that runs only if every moved task is still as the action
/// left it (compared by hlc).
///
/// Typed text that stands in for data that could not load is kept in the
/// text columns that fit best: the morning's typed priorities in `wins`, the
/// evening's note about what is left over in `intention`. They are never
/// shown anywhere but in the ritual itself.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/life_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import '../projects/undo_toaster.dart';
import 'ritual_providers.dart';

/// How many tasks the Top 3 holds.
const int topTaskLimit = 3;

class RitualActions {
  /// The repositories are read once, here: a text field writes its last
  /// words while it is being torn down, when `ref` can no longer be used.
  RitualActions(this.context, this.ref)
      : _rituals = ref.read(ritualRepositoryProvider),
        _tasks = ref.read(taskRepositoryProvider);

  /// A context that outlives the steps (the flow's).
  final BuildContext context;
  final WidgetRef ref;

  final RitualRepository _rituals;
  final TaskRepository _tasks;

  /// Writes the given text fields. Throws when the write fails (the text
  /// field keeps the text and offers a retry).
  Future<void> saveText(
    String kind,
    LocalDate date, {
    Value<String?> intention = const Value.absent(),
    Value<String?> reflection = const Value.absent(),
    Value<String?> wins = const Value.absent(),
  }) async {
    await _rituals.start(kind, date);
    await _rituals.saveDraft(
      kind,
      date,
      intention: intention,
      reflection: reflection,
      wins: wins,
    );
  }

  /// Moves the cursor to [step].
  Future<bool> setStep(
    String kind,
    LocalDate date,
    int step, {
    VoidCallback? revert,
  }) =>
      runWrite(
        context,
        ref,
        where: 'ritual.step',
        revert: revert,
        write: () async {
          await _rituals.start(kind, date);
          await _rituals.setStep(kind, date, step);
        },
      );

  /// Replaces the tasks of the ritual (the Top 3, or what was left over).
  Future<bool> saveTasks(String kind, LocalDate date, List<String> ids) =>
      runWrite(
        context,
        ref,
        where: 'ritual.tasks',
        write: () async {
          await _rituals.start(kind, date);
          await _rituals.saveDraft(kind, date, taskIds: Value(ids));
        },
      );

  /// Schedules [chosen] for [tomorrow] and records them as what was left over
  /// today, with an Undo.
  Future<bool> moveToTomorrow(
    String kind,
    LocalDate date,
    List<TaskRow> chosen,
    LocalDate tomorrow,
  ) async {
    if (chosen.isEmpty) return false;
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final container = ProviderScope.containerOf(context);
    final rituals = _rituals;
    final tasks = _tasks;
    final before = {for (final t in chosen) t.id: t.scheduledDate};
    final previousIds = (await rituals.find(kind, date))?.taskIds ?? <String>[];
    if (!context.mounted) return false;
    final hlcs = <String, String>{};
    final ok = await runWrite(
      context,
      ref,
      where: 'ritual.moveToTomorrow',
      write: () async {
        await rituals.start(kind, date);
        for (final t in chosen) {
          final current = await tasks.find(t.id);
          if (current == null ||
              current.status == TaskStatus.completed ||
              current.status == TaskStatus.cancelled) {
            continue;
          }
          final moved =
              await tasks.update(t.id, scheduledDate: Value(tomorrow));
          hlcs[t.id] = moved.hlc;
        }
        await rituals.saveDraft(kind, date, taskIds: Value(hlcs.keys.toList()));
      },
    );
    ref.invalidate(unfinishedTodayProvider(date));
    if (!ok || hlcs.isEmpty) return ok;
    toaster.show(
      message: l10n.ritualMovedToast(hlcs.length, dateTimeOf(tomorrow)),
      debugLabel: 'ritual.moveToTomorrow',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async {
          for (final e in hlcs.entries) {
            if ((await tasks.find(e.key))?.hlc != e.value) return false;
          }
          return true;
        },
        undo: () async {
          for (final id in hlcs.keys) {
            await tasks.update(id, scheduledDate: Value(before[id]));
          }
          await rituals.saveDraft(kind, date, taskIds: Value(previousIds));
          container.invalidate(unfinishedTodayProvider(date));
        },
      ),
    );
    return true;
  }

  /// Marks the ritual done.
  Future<bool> complete(String kind, LocalDate date) => runWrite(
        context,
        ref,
        where: 'ritual.complete',
        write: () async {
          await _rituals.start(kind, date);
          await _rituals.complete(kind, date);
        },
      );

  /// Throws the draft away after the person confirmed. A completed ritual is
  /// history and is never offered for discarding.
  Future<bool> discard(String kind, LocalDate date) async {
    final l10n = context.l10n;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.ritualDiscardTitle,
      message: l10n.ritualDiscardBody,
      confirmLabel: l10n.ritualDiscardConfirm,
      cancelLabel: l10n.ritualDiscardKeep,
    );
    if (!confirmed || !context.mounted) return false;
    return runWrite(
      context,
      ref,
      where: 'ritual.discard',
      write: () async {
        await _rituals.discard(kind, date);
      },
    );
  }
}
