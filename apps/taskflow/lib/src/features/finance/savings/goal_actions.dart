/// What the savings screens write, in one place.
///
/// Contributions follow the ledger verbs: Edit is a correction (a new version,
/// the original kept), Reverse is for a transfer that bounced (an opposite row,
/// both count), Delete is a void (it stops counting and stays in history). A
/// contribution is one record that moves the goal and the account together, so
/// the confirmation names both. Every action says what it did and offers an
/// Undo that runs only while the row is as the action left it (same clock
/// reading), so it never overwrites a newer edit.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/undo/undo_service.dart';
import '../../../di/finance_providers.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/undo_toaster.dart';
import '../common/record_dialogs.dart';
import '../money_messages.dart';
import '../transactions/reverse_dialog.dart';
import 'contribution_form.dart';
import 'goal_form.dart';
import 'savings_model.dart';

Future<void> _undoable(Future<void> Function() body) async {
  try {
    await body();
  } on LedgerRuleViolation {
    throw const UndoRefused();
  }
}

class GoalActions {
  GoalActions(this.context, this.ref)
      : _repo = ref.read(savingsRepositoryProvider);

  final BuildContext context;
  final WidgetRef ref;
  final SavingsRepository _repo;

  // ── goals ────────────────────────────────────────────────────────────────

  Future<void> create(Currency currency) async {
    final saved = await openGoalForm(context, currency: currency);
    if (saved == null || !context.mounted) return;
    final row = saved.row;
    UndoToaster(context, ref).show(
      message: context.l10n.fsavToastGoalCreated,
      debugLabel: 'goal.create',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.findGoal(row.id))?.hlc == row.hlc,
        undo: () => _undoable(() async {
          await _repo.deleteGoal(row.id);
        }),
      ),
    );
  }

  Future<void> edit(SavingsGoalRow goal) async {
    final saved = await openGoalForm(
      context,
      currency: goal.currency,
      edit: goal,
    );
    final before = saved?.original;
    if (saved == null || before == null || !context.mounted) return;
    final row = saved.row;
    UndoToaster(context, ref).show(
      message: context.l10n.fsavToastGoalSaved,
      debugLabel: 'goal.edit',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.findGoal(row.id))?.hlc == row.hlc,
        undo: () => _undoable(() async {
          await _repo.updateGoal(
            before.id,
            name: Value(before.name),
            emoji: Value(before.emoji),
            target: Money(before.targetMinor, before.currency),
            targetDate: Value(before.targetDate),
          );
        }),
      ),
    );
  }

  Future<void> setArchived(SavingsGoalRow goal,
      {required bool archived}) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<SavingsGoalRow>(
      ref,
      l10n,
      () => _repo.updateGoal(goal.id, archived: Value(archived)),
      where: 'goal.archive',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final row = (outcome as WriteDone<SavingsGoalRow>).value;
    toaster.show(
      message: archived ? l10n.fsavToastArchived : l10n.fsavToastUnarchived,
      debugLabel: 'goal.archive',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.findGoal(row.id))?.hlc == row.hlc,
        undo: () => _undoable(() async {
          await _repo.updateGoal(row.id, archived: Value(!archived));
        }),
      ),
    );
  }

  Future<void> setAchieved(SavingsGoalRow goal,
      {required bool achieved}) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<SavingsGoalRow>(
      ref,
      l10n,
      () => _repo.markAchieved(goal.id, achieved: achieved),
      where: 'goal.achieved',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final row = (outcome as WriteDone<SavingsGoalRow>).value;
    toaster.show(
      message: achieved ? l10n.fsavToastAchieved : l10n.fsavToastReopened,
      debugLabel: 'goal.achieved',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.findGoal(row.id))?.hlc == row.hlc,
        undo: () => _undoable(() async {
          await _repo.markAchieved(row.id, achieved: !achieved);
        }),
      ),
    );
  }

  Future<void> delete(SavingsGoalRow goal) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l10n.fsavDeleteTitle(goal.name),
      message: l10n.fsavDeleteBody,
      confirmLabel: l10n.fsavDeleteConfirm,
      cancelLabel: l10n.fsavCancel,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<SubtreeCounts>(
      ref,
      l10n,
      () => _repo.deleteGoal(goal.id),
      where: 'goal.delete',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final counts = (outcome as WriteDone<SubtreeCounts>).value;
    toaster.show(
      message: l10n.fsavToastDeleted,
      debugLabel: 'goal.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => await _repo.findGoal(goal.id) == null,
        undo: () => _undoable(
          () => _repo.restoreGoal(goal.id, expectedHlc: counts.deleteHlc!),
        ),
      ),
    );
  }

  // ── contributions ────────────────────────────────────────────────────────

  Future<void> contribute(SavingsGoalRow goal) async => _afterForm(
        await openContributionForm(
          context,
          goal: goal,
          kind: ContributionKind.contribution,
        ),
      );

  Future<void> withdraw(SavingsGoalRow goal) async => _afterForm(
        await openContributionForm(
          context,
          goal: goal,
          kind: ContributionKind.withdrawal,
        ),
      );

  Future<void> editRecord(
    SavingsGoalRow goal,
    SavingsContributionRow row,
  ) async =>
      _afterForm(
        await openContributionForm(
          context,
          goal: goal,
          kind:
              ContributionKind.values.firstWhere((k) => k.dbValue == row.kind),
          edit: row,
        ),
      );

  Future<void> _afterForm(ContributionSaved? result) async {
    if (result == null || !context.mounted) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final toaster = UndoToaster(context, ref);
    final written = result.written;
    final goal = result.goal;

    // Spending more than an account holds is allowed; it is said, once.
    if (written != null && written.warnings.isNotEmpty) {
      final accounts = await ref.read(accountRepositoryProvider).list();
      final names = {for (final a in accounts) a.id: a.name};
      final first = written.warnings.first;
      if (!context.mounted) return;
      scope?.showToast(
        TfToastData(
          message: l10n.fsavToastBelowZero(
            names[first.accountId] ?? '',
            first.balanceAfter.format(),
          ),
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
    }

    switch (result.path) {
      case ContributionPath.nothing:
        return;
      case ContributionPath.created:
        final row = written!.row;
        final kind =
            ContributionKind.values.firstWhere((k) => k.dbValue == row.kind);
        final amount = Money(row.amountMinor, row.currency);
        final names = await _accountNames();
        final account = row.accountId == null ? null : names[row.accountId];
        // Both sides, as written: the same figures the form previewed.
        final message = account == null
            ? l10n.fsavToastGoalOnly(
                goal.name, signedMoney(goalChangeOf(kind, amount)))
            : l10n.fsavToastBoth(
                account,
                signedMoney(accountChangeOf(kind, amount)),
                goal.name,
                signedMoney(goalChangeOf(kind, amount)),
              );
        if (!context.mounted) return;
        toaster.show(
          message: message,
          debugLabel: 'contribution.create',
          undo: _undoVoid(row),
        );
      case ContributionPath.corrected:
        final row = written!.row;
        final original = result.original!;
        toaster.show(
          message: l10n.fsavToastCorrected,
          debugLabel: 'contribution.correct',
          undo: UndoGuard.ifUnchanged(
            stillMatches: () async =>
                (await _repo.findContribution(row.id))?.hlc == row.hlc &&
                (await _repo.findContribution(row.id))?.supersededById ==
                    null &&
                (await _repo.findContribution(row.id))?.voidedAt == null,
            // Another correction back to the old values: history only grows.
            undo: () => _undoable(() async {
              final back = await _repo.correct(
                row.id,
                amount: Money(original.amountMinor, original.currency),
                accountId: original.accountId,
                clearAccount: original.accountId == null,
                date: original.date,
                note: original.note,
              );
              // `correct` keeps a note it is given as null: a note the
              // correction added is removed again as a note edit.
              if (original.note == null &&
                  row.note != null &&
                  back.row.note == row.note) {
                await _repo.updateNote(back.row.id, null);
              }
            }),
          ),
        );
      case ContributionPath.noteOnly:
        final original = result.original!;
        final current = await _repo.findContribution(original.id);
        if (current == null || !context.mounted) return;
        toaster.show(
          message: l10n.fsavToastNoteSaved,
          debugLabel: 'contribution.note',
          undo: UndoGuard.ifUnchanged(
            stillMatches: () async =>
                (await _repo.findContribution(original.id))?.hlc == current.hlc,
            undo: () => _undoable(() async {
              await _repo.updateNote(original.id, original.note);
            }),
          ),
        );
    }
  }

  UndoAction _undoVoid(SavingsContributionRow row) {
    final reason = context.l10n.fsavUndoVoidReason;
    return UndoGuard.ifUnchanged(
      stillMatches: () async {
        final now = await _repo.findContribution(row.id);
        return now != null &&
            now.hlc == row.hlc &&
            now.supersededById == null &&
            now.voidedAt == null;
      },
      undo: () => _undoable(() async {
        await _repo.voidRecord(row.id, reason: reason);
      }),
    );
  }

  Future<Map<String, String>> _accountNames() async => {
        for (final a in await ref.read(accountRepositoryProvider).list())
          a.id: a.name,
      };

  /// Reverses a record (a transfer that bounced): an opposite, dated record.
  Future<void> reverse(SavingsGoalRow goal, SavingsContributionRow row) async {
    final l10n = context.l10n;
    final kind =
        ContributionKind.values.firstWhere((k) => k.dbValue == row.kind);
    final amount = Money(row.amountMinor, row.currency).format();
    final choice = await showReverseDialog(
      context,
      title: l10n.fsavReverseTitle,
      message: kind == ContributionKind.contribution
          ? l10n.fsavReverseBodyContribution(amount, goal.name)
          : l10n.fsavReverseBodyWithdrawal(amount, goal.name),
      confirmLabel: l10n.fsavReverseConfirm,
      today: ref.read(todayProvider),
      withNote: false,
    );
    if (choice == null || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<SavingsContributionRow>(
      ref,
      l10n,
      () => _repo.reverse(row.id, on: choice.on),
      where: 'contribution.reverse',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final back = (outcome as WriteDone<SavingsContributionRow>).value;
    toaster.show(
      message: l10n.fsavToastReversed,
      debugLabel: 'contribution.reverse',
      undo: _undoVoid(back),
    );
  }

  /// Delete: voids the record. It stops counting and stays in history.
  Future<void> voidRow(SavingsGoalRow goal, SavingsContributionRow row) async {
    final l10n = context.l10n;
    final amount = Money(row.amountMinor, row.currency).format();
    final choice = await showRecordVoidDialog(
      context,
      title: l10n.fsavVoidTitle,
      message: l10n.fsavVoidBody(amount, goal.name),
      confirmLabel: l10n.fsavVoidConfirm,
      cancelLabel: l10n.fsavCancel,
      reasonLabel: l10n.fsavVoidReason,
      optionalLabel: l10n.fsavOptional,
    );
    if (choice == null || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<SavingsContributionRow>(
      ref,
      l10n,
      () => _repo.voidRecord(row.id, reason: choice.reason),
      where: 'contribution.void',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final voided = (outcome as WriteDone<SavingsContributionRow>).value;
    toaster.show(
      message: l10n.fsavToastVoided,
      debugLabel: 'contribution.void',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.findContribution(voided.id))?.hlc == voided.hlc,
        undo: () => _undoable(() async {
          await _repo.unvoid(voided.id);
        }),
      ),
    );
  }

  Future<void> unvoid(SavingsContributionRow row) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<SavingsContributionRow>(
      ref,
      l10n,
      () => _repo.unvoid(row.id),
      where: 'contribution.unvoid',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final restored = (outcome as WriteDone<SavingsContributionRow>).value;
    toaster.show(
      message: l10n.fsavToastRestored,
      debugLabel: 'contribution.unvoid',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.findContribution(restored.id))?.hlc == restored.hlc,
        undo: () => _undoable(() async {
          await _repo.voidRecord(restored.id, reason: row.voidReason);
        }),
      ),
    );
  }
}
