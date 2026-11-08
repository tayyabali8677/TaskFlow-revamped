/// What the budgets screen writes, in one place.
///
/// Setting a limit, removing one and copying last month's limits each say what
/// they did and offer a guarded Undo: it runs only while the row is as the
/// action left it (same clock reading), so it never overwrites a newer edit.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../core/undo/undo_service.dart';
import '../../../di/finance_providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/undo_toaster.dart';
import '../money_messages.dart';
import 'budgets_model.dart';
import 'copy_forward_dialog.dart';
import 'limit_editor.dart';

Future<void> _undoable(Future<void> Function() body) async {
  try {
    await body();
  } on LedgerRuleViolation {
    throw const UndoRefused();
  }
}

class BudgetActions {
  BudgetActions(this.context, this.ref)
      : _repo = ref.read(budgetRepositoryProvider);

  final BuildContext context;
  final WidgetRef ref;
  final BudgetRepository _repo;

  /// Opens the editor for a new limit. [choices] are the expense categories
  /// that have no limit this month.
  Future<void> add({
    required Currency currency,
    required LocalMonth month,
    required List<FinanceCategoryRow> choices,
  }) async =>
      _afterEditor(
        await openLimitEditor(
          context,
          currency: currency,
          month: month,
          categories: choices,
        ),
      );

  /// Opens the editor for a category that has spending and no limit.
  Future<void> setFor({
    required String categoryId,
    required Currency currency,
    required LocalMonth month,
    required List<FinanceCategoryRow> categories,
  }) async =>
      _afterEditor(
        await openLimitEditor(
          context,
          currency: currency,
          month: month,
          categories: categories,
          categoryId: categoryId,
        ),
      );

  /// Edits the limit of [line] (own or inherited) for [month].
  Future<void> edit({
    required BudgetStatus line,
    required Currency currency,
    required LocalMonth month,
    required List<FinanceCategoryRow> categories,
  }) async =>
      _afterEditor(
        await openLimitEditor(
          context,
          currency: currency,
          month: month,
          categories: categories,
          categoryId: line.categoryId,
          existing: line,
        ),
      );

  /// Opens the editor with a suggested limit filled in.
  Future<void> editSuggested({
    required BudgetSuggestion suggestion,
    required Currency currency,
    required LocalMonth month,
    required List<FinanceCategoryRow> categories,
  }) async =>
      _afterEditor(
        await openLimitEditor(
          context,
          currency: currency,
          month: month,
          categories: categories,
          categoryId: suggestion.categoryId,
          suggested: suggestion.limit,
        ),
      );

  Future<void> _afterEditor(LimitSaved? saved) async {
    if (saved == null || !context.mounted) return;
    UndoToaster(context, ref).show(
      message: context.l10n.fbudToastSaved,
      debugLabel: 'budget.set',
      undo: _undoSet(saved),
    );
  }

  /// Sets a suggested limit straight away (the "Use" button).
  Future<void> useSuggestion({
    required BudgetSuggestion suggestion,
    required LocalMonth month,
  }) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<LimitSaved>(
      ref,
      l10n,
      () async {
        final previous = await _repo.find(suggestion.categoryId, month);
        final row = await _repo.setLimit(
          categoryId: suggestion.categoryId,
          month: month,
          limit: suggestion.limit,
        );
        return LimitSaved(row, previous);
      },
      where: 'budget.suggest',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    toaster.show(
      message: l10n.fbudToastSaved,
      debugLabel: 'budget.suggest',
      undo: _undoSet((outcome as WriteDone<LimitSaved>).value),
    );
  }

  UndoAction _undoSet(LimitSaved saved) {
    final row = saved.row;
    final month = LocalMonth.parse(row.periodMonth);
    final previous = saved.previous;
    return UndoGuard.ifUnchanged(
      stillMatches: () async =>
          (await _repo.find(row.categoryId, month))?.hlc == row.hlc,
      undo: () => _undoable(() async {
        if (previous == null) {
          await _repo.remove(row.categoryId, month);
        } else {
          await _repo.setLimit(
            categoryId: previous.categoryId,
            month: month,
            limit: Money(previous.limitMinor, previous.currency),
            thresholdPercent: previous.alertThresholdPct,
          );
        }
      }),
    );
  }

  /// Removes the limit this month has of its own.
  Future<void> remove({
    required String categoryId,
    required LocalMonth month,
  }) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final before = await _repo.find(categoryId, month);
    if (before == null || !context.mounted) return;
    final outcome = await attemptWrite<void>(
      ref,
      l10n,
      () => _repo.remove(categoryId, month),
      where: 'budget.remove',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    toaster.show(
      message: l10n.fbudToastRemoved,
      debugLabel: 'budget.remove',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => await _repo.find(categoryId, month) == null,
        undo: () => _undoable(
          () async {
            await _repo.setLimit(
              categoryId: categoryId,
              month: month,
              limit: Money(before.limitMinor, before.currency),
              thresholdPercent: before.alertThresholdPct,
            );
          },
        ),
      ),
    );
  }

  /// Copies the limits [from] has of its own into [to], after a confirmation
  /// that lists them.
  Future<void> copyForward({
    required List<BudgetRow> rows,
    required Currency currency,
    required LocalMonth from,
    required LocalMonth to,
    required String Function(String categoryId) nameOf,
  }) async {
    final l10n = context.l10n;
    final preview = copyForwardPreview(
      rows: rows,
      from: from,
      to: to,
      currency: currency,
    );
    final ok = await confirmCopyForward(
      context,
      preview: preview,
      from: from,
      to: to,
      nameOf: nameOf,
    );
    if (!ok || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<int>(
      ref,
      l10n,
      () => _repo.copyForward(from, to),
      where: 'budget.copyForward',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final written = (outcome as WriteDone<int>).value;
    final created = <String, String>{};
    for (final r in preview) {
      final row = await _repo.find(r.categoryId, to);
      if (row != null) created[r.categoryId] = row.hlc;
    }
    toaster.show(
      message: l10n.fbudToastCopied(written),
      debugLabel: 'budget.copyForward',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async {
          for (final e in created.entries) {
            if ((await _repo.find(e.key, to))?.hlc != e.value) return false;
          }
          return true;
        },
        undo: () => _undoable(() async {
          for (final id in created.keys) {
            await _repo.remove(id, to);
          }
        }),
      ),
    );
  }
}
