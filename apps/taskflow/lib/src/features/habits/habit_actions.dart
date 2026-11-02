/// Everything the habits screens write, in one place.
///
/// Every write goes through [HabitRepository], which stamps the clock and
/// tombstones inside itself, so nothing here touches sync columns. Each action
/// reports a failure through `runWrite` (a toast, never exception text) and
/// the ones that change history past today offer a **guarded** Undo: the undo
/// runs only if the row is still as the action left it (compared by hlc), so a
/// late Undo cannot clobber an edit made on this or another device since.
///
/// One completion per habit and day is a property of the data, not of this
/// code: the id is derived from (habit, day), so a double tap, or two devices,
/// can only ever write the same row. [PendingChecks] additionally ignores a
/// second tap while the first write is running.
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
import 'day_dialog.dart';
import 'habit_model.dart';
import 'habits_providers.dart';

/// Runs [body] as an undo closure: a habit that vanished meanwhile makes the
/// undo decline quietly instead of failing.
Future<void> _undoable(Future<void> Function() body) async {
  try {
    await body();
  } on StateError {
    throw const UndoRefused(UndoRefusal.gone);
  }
}

class HabitActions {
  HabitActions(this.context, this.ref);

  /// A context that outlives the rows (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  HabitRepository get _repo => ref.read(habitRepositoryProvider);

  /// Performs what the day dialog chose.
  Future<void> applyChoice(HabitRowModel model, DayChoice choice) async {
    switch (choice.action) {
      case DayAction.markDone:
        if (!model.history.completions.contains(choice.date)) {
          await toggleDay(model, choice.date);
        }
      case DayAction.removeDone:
        if (model.history.completions.contains(choice.date)) {
          await toggleDay(model, choice.date);
        }
      case DayAction.skip:
        await skipDay(model.habit, choice.date, choice.reason);
      case DayAction.removeSkip:
        await unskipDay(model.habit, choice.date);
    }
  }

  // ── completing ──────────────────────────────────────────────────────────

  /// Flips [date] of [model]'s habit between done and not done.
  ///
  /// Today is a plain toggle that shows at once and reverts visibly if the
  /// write fails. Any other day is a backfill (or its removal) and also shows
  /// an Undo toast.
  Future<void> toggleDay(HabitRowModel model, LocalDate date) async {
    final habit = model.habit;
    final today = ref.read(todayProvider);
    if (date > today) return;
    final key = pendingCheckKey(habit.id, date);
    final checks = ref.read(pendingChecksProvider.notifier);
    final shown = ref.read(pendingChecksProvider)[key]?.desired ??
        model.history.completions.contains(date);
    final desired = !shown;
    if (!checks.begin(key, desired)) return;
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);

    final skip = model.history.skips.contains(date)
        ? (await _repo.skipsBetween(habit.id, date, date)).firstOrNull
        : null;
    if (!context.mounted) {
      checks.failed(key);
      return;
    }
    HabitCompletionRow? row;
    final ok = await runWrite(
      context,
      ref,
      where: 'habit.toggle',
      revert: () => checks.failed(key),
      write: () async {
        if (desired) {
          row = await _repo.complete(habit.id, date);
        } else {
          await _repo.uncomplete(habit.id, date);
        }
      },
    );
    if (!ok) return;
    final live = ref.read(habitBoardProvider).value;
    final seen = live?.active
        .where((m) => m.habit.id == habit.id)
        .firstOrNull
        ?.history
        .completions
        .contains(date);
    checks.succeeded(key, matchesData: seen == desired);
    if (date == today) return;
    toaster.show(
      message: desired
          ? l10n.habitsToastDone(habit.name, dateTimeOf(date))
          : l10n.habitsToastRemoved(habit.name, dateTimeOf(date)),
      debugLabel: desired ? 'habit.backfill' : 'habit.unbackfill',
      undo: desired
          ? _undoDone(habit.id, date, row?.hlc, skip)
          : _undoRemoved(habit.id, date),
    );
  }

  UndoAction _undoDone(
    String habitId,
    LocalDate date,
    String? hlc,
    HabitSkipRow? previousSkip,
  ) =>
      UndoGuard.ifUnchanged(
        stillMatches: () async {
          final rows = await _repo.completionsBetween(habitId, date, date);
          return hlc != null && rows.length == 1 && rows.first.hlc == hlc;
        },
        undo: () => _undoable(() async {
          await _repo.uncomplete(habitId, date);
          if (previousSkip != null) {
            await _repo.skip(habitId, date, reason: previousSkip.reason);
          }
        }),
      );

  UndoAction _undoRemoved(String habitId, LocalDate date) =>
      UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.completionsBetween(habitId, date, date)).isEmpty &&
            (await _repo.skipsBetween(habitId, date, date)).isEmpty,
        undo: () => _undoable(() => _repo.complete(habitId, date)),
      );

  // ── skipping ────────────────────────────────────────────────────────────

  /// Skips [date] on purpose, with an optional [reason]. A skip is neither
  /// credit nor penalty in the streak.
  Future<void> skipDay(HabitRow habit, LocalDate date, String? reason) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final trimmed = reason?.trim();
    final previous =
        (await _repo.skipsBetween(habit.id, date, date)).firstOrNull;
    if (!context.mounted) return;
    HabitSkipRow? row;
    final ok = await runWrite(
      context,
      ref,
      where: 'habit.skip',
      write: () async => row = await _repo.skip(
        habit.id,
        date,
        reason: trimmed == null || trimmed.isEmpty ? null : trimmed,
      ),
    );
    if (!ok) return;
    final hlc = row?.hlc;
    toaster.show(
      message: l10n.habitsToastSkipped(habit.name, dateTimeOf(date)),
      debugLabel: 'habit.skip',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async {
          final rows = await _repo.skipsBetween(habit.id, date, date);
          return hlc != null && rows.length == 1 && rows.first.hlc == hlc;
        },
        undo: () => _undoable(() async {
          if (previous == null) {
            await _repo.unskip(habit.id, date);
          } else {
            await _repo.skip(habit.id, date, reason: previous.reason);
          }
        }),
      ),
    );
  }

  /// Takes a skip back.
  Future<void> unskipDay(HabitRow habit, LocalDate date) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final previous =
        (await _repo.skipsBetween(habit.id, date, date)).firstOrNull;
    if (!context.mounted) return;
    final ok = await runWrite(
      context,
      ref,
      where: 'habit.unskip',
      write: () => _repo.unskip(habit.id, date),
    );
    if (!ok || previous == null) return;
    toaster.show(
      message: l10n.habitsToastUnskipped(habit.name, dateTimeOf(date)),
      debugLabel: 'habit.unskip',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.skipsBetween(habit.id, date, date)).isEmpty &&
            (await _repo.completionsBetween(habit.id, date, date)).isEmpty,
        undo: () => _undoable(
          () => _repo.skip(habit.id, date, reason: previous.reason),
        ),
      ),
    );
  }

  // ── the habit itself ────────────────────────────────────────────────────

  /// Hides [habit] from the list; its history is kept.
  Future<void> archive(HabitRow habit) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    HabitRow? row;
    final ok = await runWrite(
      context,
      ref,
      where: 'habit.archive',
      write: () async => row = await _repo.archive(habit.id),
    );
    if (!ok) return;
    final hlc = row?.hlc;
    toaster.show(
      message: l10n.habitsToastArchived(habit.name),
      debugLabel: 'habit.archive',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(habit.id))?.hlc == hlc,
        undo: () => _undoable(() => _repo.unarchive(habit.id)),
      ),
    );
  }

  /// Puts an archived habit back in the list.
  Future<void> unarchive(HabitRow habit) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    HabitRow? row;
    final ok = await runWrite(
      context,
      ref,
      where: 'habit.unarchive',
      write: () async => row = await _repo.unarchive(habit.id),
    );
    if (!ok) return;
    final hlc = row?.hlc;
    toaster.show(
      message: l10n.habitsToastUnarchived(habit.name),
      debugLabel: 'habit.unarchive',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(habit.id))?.hlc == hlc,
        undo: () => _undoable(() => _repo.archive(habit.id)),
      ),
    );
  }

  /// Explains what a delete takes with it, deletes after confirmation and
  /// offers a guarded Undo. Returns whether the habit was deleted.
  Future<bool> delete(HabitRow habit) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final counts = await _repo.deleteCounts(habit.id);
    if (!context.mounted) return false;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.habitsDeleteTitle(habit.name),
      message: l10n.habitsDeleteMessage,
      confirmLabel: l10n.habitsDeleteConfirm,
      cancelLabel: l10n.habitsCancel,
      consequences: [
        TfConsequence(
          label: l10n.habitsDeleteCompletions,
          count: '${counts.byTable['habit_completions'] ?? 0}',
        ),
        TfConsequence(
          label: l10n.habitsDeleteSkips,
          count: '${counts.byTable['habit_skips'] ?? 0}',
        ),
        TfConsequence(
          label: l10n.habitsDeleteChallenges,
          count: '${counts.byTable['habit_challenges'] ?? 0}',
        ),
      ],
    );
    if (!confirmed || !context.mounted) return false;
    String? deleteHlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'habit.delete',
      write: () async => deleteHlc = (await _repo.delete(habit.id)).deleteHlc,
    );
    if (!ok) return false;
    toaster.show(
      message: l10n.habitsToastDeleted(habit.name),
      debugLabel: 'habit.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => deleteHlc != null,
        undo: () => mapRestoreErrors(
          () => _repo.restore(habit.id, expectedHlc: deleteHlc!),
        ),
      ),
    );
    return true;
  }

  /// Moves the habit at [index] of [ordered] one place up or down (the tap and
  /// keyboard way to reorder).
  Future<void> moveBy(List<String> ordered, int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= ordered.length) return;
    final ids = [...ordered];
    ids.insert(target, ids.removeAt(index));
    await runWrite(
      context,
      ref,
      where: 'habit.reorder',
      write: () => _repo.reorder(ids),
    );
  }

  /// Adds a daily habit named [name] starting today.
  Future<void> addStarter(String name, String icon) async {
    final today = ref.read(todayProvider);
    await runWrite(
      context,
      ref,
      where: 'habit.starter',
      write: () => _repo.create(name: name, startDate: today, icon: icon),
    );
  }

  // ── challenges ──────────────────────────────────────────────────────────

  /// Asks, then records the decision to stop [challenge]. Undo puts it back to
  /// active, but only if the challenge is as the abandon left it.
  Future<bool> abandonChallenge(HabitChallengeRow challenge) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final container = ProviderScope.containerOf(context);
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.chalAbandonTitle(challenge.title),
      message: l10n.chalAbandonMessage,
      confirmLabel: l10n.chalAbandonConfirm,
      cancelLabel: l10n.habitsCancel,
    );
    if (!confirmed || !context.mounted) return false;
    HabitChallengeRow? row;
    final ok = await runWrite(
      context,
      ref,
      where: 'challenge.abandon',
      write: () async => row = await _repo.abandonChallenge(challenge.id),
    );
    if (!ok) return false;
    refreshHabitViews(container, challenge.habitId);
    final hlc = row?.hlc;
    toaster.show(
      message: l10n.chalToastAbandoned(challenge.title),
      debugLabel: 'challenge.abandon',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.findChallenge(challenge.id))?.hlc == hlc,
        undo: () => _undoable(() async {
          await _repo.updateChallenge(
            challenge.id,
            status: const Value('active'),
          );
          refreshHabitViews(container, challenge.habitId);
        }),
      ),
    );
    return true;
  }
}
