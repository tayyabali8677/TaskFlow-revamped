/// Everything a person can do to one occurrence of a repeating task: complete,
/// skip, move to another day, change its priority or note, put it back to what
/// the rule says.
///
/// All of it is one read-modify-write through `RecurrenceOverrideRepository`
/// (`apply`), keyed by the deterministic override id, so "complete then
/// reschedule" keeps both and two quick actions on one occurrence cannot lose
/// each other. The template task is never written. Each change offers Undo,
/// which only runs while the override still carries the stamp the change left
/// (`undo` refuses otherwise), and a failed write is reverted on screen and
/// reported, never shown as applied (03 section 4.3).
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';
import 'occurrence_model.dart';
import 'rule_text.dart';

class OccurrenceActions {
  const OccurrenceActions(this._ref);

  final WidgetRef _ref;

  Future<bool> complete(
    BuildContext context,
    OccurrenceItem item, {
    VoidCallback? revert,
  }) =>
      _change(
        context,
        item,
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
        (l10n, _) => l10n.occToastCompleted(item.title),
        revert: revert,
      );

  Future<bool> skip(
    BuildContext context,
    OccurrenceItem item, {
    VoidCallback? revert,
  }) =>
      _change(
        context,
        item,
        (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
        (l10n, _) => l10n.occToastSkipped(item.title),
        revert: revert,
      );

  /// Moves the occurrence to [to]. Its identity stays the scheduled day;
  /// moving it back onto that day removes the move.
  Future<bool> reschedule(
    BuildContext context,
    OccurrenceItem item,
    LocalDate to,
  ) =>
      _change(
        context,
        item,
        (c) => c.copyWith(
          rescheduledTo: Value(to == item.scheduledDate ? null : to),
        ),
        (l10n, locale) => l10n.occToastMoved(item.title, shortDate(locale, to)),
      );

  Future<bool> setPriority(
    BuildContext context,
    OccurrenceItem item,
    Priority? priority,
  ) =>
      _change(
        context,
        item,
        (c) => c.copyWith(priority: Value(priority)),
        (l10n, _) => l10n.occToastPriority(item.title),
      );

  /// Puts the occurrence back to what the rule says.
  Future<bool> clearChanges(BuildContext context, OccurrenceItem item) =>
      _change(
        context,
        item,
        (_) => const OverrideState(),
        (l10n, _) => l10n.occToastCleared(item.title),
      );

  /// The override sheet: move, priority and note in one change (one Undo).
  Future<bool> edit(
    BuildContext context,
    OccurrenceItem item, {
    required LocalDate? rescheduledTo,
    required Priority? priority,
    required String? notes,
  }) =>
      _change(
        context,
        item,
        (c) => c.copyWith(
          rescheduledTo:
              Value(rescheduledTo == item.scheduledDate ? null : rescheduledTo),
          priority: Value(priority),
          notes: Value(notes == null || notes.trim().isEmpty ? null : notes),
        ),
        (l10n, _) => l10n.occToastEdited(item.title),
      );

  Future<bool> _change(
    BuildContext context,
    OccurrenceItem item,
    OverrideState Function(OverrideState current) edit,
    String Function(AppLocalizations l10n, String locale) message, {
    VoidCallback? revert,
  }) async {
    // Everything that needs the widget tree is read first: the row may leave
    // the list (and the tree) while the write is still settling.
    final repo = _ref.read(recurrenceOverrideRepositoryProvider);
    final toaster = UndoToaster(context, _ref);
    final scope = TfOverlayScope.maybeOf(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    OverrideChange? change;
    var ruleGone = false;
    var rulePaused = false;
    final ok = await runWrite(
      context,
      _ref,
      where: 'occurrence.change',
      revert: revert,
      write: () async {
        try {
          change = await repo.apply(item.ruleId, item.scheduledDate, edit);
        } on RecurrenceRuleGone {
          ruleGone = true;
        } on RecurrenceRulePaused {
          rulePaused = true;
        }
      },
    );
    if (rulePaused) {
      revert?.call();
      scope?.showToast(
        TfToastData(
          message: l10n.occRulePaused,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
      return false;
    }
    if (ruleGone) {
      revert?.call();
      scope?.showToast(
        TfToastData(
          message: l10n.occRuleGone,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
      return false;
    }
    if (!ok) return false;
    final done = change!;
    if (!done.changed) return true;
    toaster.show(
      message: message(l10n, locale),
      debugLabel: 'occurrence.change',
      undo: () => _undo(repo, [done]),
    );
    return true;
  }

  /// Skips every occurrence hidden in the collapsed overdue row, in one
  /// transaction per rule. Returns whether all were skipped.
  Future<bool> skipOlder(BuildContext context, OlderOverdue older) async {
    final repo = _ref.read(recurrenceOverrideRepositoryProvider);
    final toaster = UndoToaster(context, _ref);
    final l10n = context.l10n;
    final done = <OverrideChange>[];
    final ok = await runWrite(
      context,
      _ref,
      where: 'occurrence.skipOlder',
      write: () async {
        try {
          for (final e in older.datesByRule.entries) {
            done.addAll(
              await repo.applyAll(
                e.key,
                e.value,
                (d, c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
              ),
            );
          }
        } on Object {
          // All or nothing across rules too: put back what was written.
          if (done.isNotEmpty) await repo.undoAll(done);
          rethrow;
        }
      },
    );
    if (!ok) return false;
    toaster.show(
      message: l10n.occToastSkippedOlder(older.count),
      debugLabel: 'occurrence.skipOlder',
      undo: () => _undo(repo, done),
    );
    return true;
  }

  Future<void> _undo(
    RecurrenceOverrideRepository repo,
    List<OverrideChange> changes,
  ) async {
    try {
      await repo.undoAll(changes);
    } on OverrideChangedSince {
      throw const UndoRefused();
    }
  }
}
