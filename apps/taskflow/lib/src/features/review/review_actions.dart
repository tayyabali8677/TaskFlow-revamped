/// Everything the weekly review writes, in one place.
///
/// All writes go through [WeeklyReviewRepository] (which stamps and keeps the
/// Class 6 text rules) and [TaskRepository]; nothing here touches sync
/// columns. A review row is created lazily by the first write, so merely
/// looking at a week leaves no trace. Each action reports a failure through
/// `runWrite` (a toast, never exception text); carrying tasks forward offers
/// a **guarded** Undo that runs only if every moved task is still as the
/// action left it (compared by hlc).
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
import '../calendar/calendar_providers.dart' show weekStartProvider;
import '../projects/undo_toaster.dart';
import 'review_model.dart';
import 'review_providers.dart';

/// The most priorities a review keeps (S-05: "Next 3 priorities").
const int maxPriorities = 3;

class ReviewActions {
  /// The repositories are read once, here: a text field writes its last
  /// words while it is being torn down, when `ref` can no longer be used.
  ReviewActions(this.context, this.ref)
      : _reviews = ref.read(weeklyReviewRepositoryProvider),
        _tasks = ref.read(taskRepositoryProvider);

  /// A context that outlives the rows (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  final WeeklyReviewRepository _reviews;
  final TaskRepository _tasks;

  /// Writes the reflection of the week. Throws when the write fails (the text
  /// field shows that and keeps the text).
  Future<void> saveReflection(LocalDate monday, String text) async {
    await _reviews.start(monday);
    await _reviews.saveDraft(monday, reflection: Value(text));
  }

  /// Keeps the typed text of the week for a field of the ritual flows.
  Future<void> saveStep(LocalDate monday, int step) async {
    await _reviews.start(monday);
    await _reviews.setStep(monday, step);
  }

  /// Replaces the list of next-week priorities. At most [maxPriorities],
  /// blanks dropped.
  Future<bool> savePriorities(LocalDate monday, List<String> priorities) {
    final cleaned = [
      for (final p in priorities)
        if (p.trim().isNotEmpty) p.trim(),
    ].take(maxPriorities).toList();
    return runWrite(
      context,
      ref,
      where: 'review.priorities',
      write: () async {
        await _reviews.start(monday);
        await _reviews.saveDraft(monday, nextPriorities: Value(cleaned));
      },
    );
  }

  /// Moves [chosen] to [to] and records them on the review, with an Undo.
  Future<bool> carryForward(
    LocalDate monday,
    List<TaskRow> chosen,
    LocalDate to,
  ) async {
    if (chosen.isEmpty) return false;
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final container = ProviderScope.containerOf(context);
    final reviews = _reviews;
    final tasks = _tasks;
    final before = {for (final t in chosen) t.id: t.scheduledDate};
    final previousCarried = (await reviews.find(monday))?.carriedOver ?? [];
    if (!context.mounted) return false;
    CarryForwardResult? result;
    final ok = await runWrite(
      context,
      ref,
      where: 'review.carryForward',
      write: () async {
        await reviews.start(monday);
        result = await reviews.carryForward(
          monday,
          [for (final t in chosen) t.id],
          to,
        );
      },
    );
    refreshWeekTasks(container, monday);
    final moved = result?.moved ?? const <String>[];
    if (!ok || moved.isEmpty) {
      if (ok && context.mounted) {
        // Everything was already closed: say so rather than staying silent.
        TfOverlayScope.maybeOf(context)?.showToast(
          TfToastData(
            message: l10n.reviewCarryNothing,
            dismissLabel: l10n.commonDismiss,
          ),
        );
      }
      return ok;
    }
    final hlcs = <String, String>{};
    for (final id in moved) {
      final row = await tasks.find(id);
      if (row != null) hlcs[id] = row.hlc;
    }
    final skipped = result?.skipped.length ?? 0;
    toaster.show(
      message: skipped == 0
          ? l10n.reviewCarryToast(moved.length, dateTimeOf(to))
          : l10n.reviewCarryToastSkipped(
              moved.length,
              dateTimeOf(to),
              skipped,
            ),
      debugLabel: 'review.carryForward',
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
          await reviews.saveDraft(monday, carriedOver: Value(previousCarried));
          refreshWeekTasks(container, monday);
        },
      ),
    );
    return true;
  }

  /// Completes the review of [monday], keeping the goals as they stand.
  Future<bool> complete(LocalDate monday) async {
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context);
    final reviews = _reviews;
    final goals = ref.read(goalRepositoryProvider);
    final weekStart = ref.read(weekStartProvider);
    final scope = TfOverlayScope.maybeOf(context);
    final ok = await runWrite(
      context,
      ref,
      where: 'review.complete',
      write: () async {
        await reviews.start(monday);
        // The goals are a snapshot of the week; if they cannot be read the
        // review still completes without one.
        try {
          final list = await loadWeekGoals(
            goals,
            WeekRange.forKey(monday, weekStart: weekStart),
          );
          await reviews.saveDraft(
            monday,
            goalsSnapshot: Value(goalsSnapshot(list)),
          );
        } catch (_) {}
        await reviews.complete(monday);
      },
    );
    container.invalidate(pastReviewsProvider);
    if (ok) {
      scope?.showToast(
        TfToastData(
          message: l10n.reviewCompletedToast,
          dismissLabel: l10n.commonDismiss,
        ),
      );
    }
    return ok;
  }

  /// Throws the draft away after the person confirmed. A completed review is
  /// history and is not offered for discarding.
  Future<bool> discard(LocalDate monday) async {
    final l10n = context.l10n;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.reviewDiscardTitle,
      message: l10n.reviewDiscardBody,
      confirmLabel: l10n.reviewDiscardConfirm,
      cancelLabel: l10n.reviewDiscardKeep,
    );
    if (!confirmed || !context.mounted) return false;
    return runWrite(
      context,
      ref,
      where: 'review.discard',
      write: () async {
        await _reviews.discard(monday);
      },
    );
  }
}
