/// What the debts screens write, in one place.
///
/// Repayments follow the ledger verbs like every other money record: Edit is a
/// correction (a new version, the original kept), Reverse is a payment that
/// bounced (an opposite row, the debt grows back), Delete is a void. What is
/// left is always derived from the live repayments. Every action says what it
/// did and offers an Undo that runs only while the row is as the action left
/// it, so it never overwrites a newer edit.
library;

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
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
import '../../tasks/form/form_labels.dart';
import '../common/record_dialogs.dart';
import '../money_messages.dart';
import '../transactions/reverse_dialog.dart';
import 'debt_form.dart';
import 'debts_model.dart';
import 'repayment_form.dart';

Future<void> _undoable(Future<void> Function() body) async {
  try {
    await body();
  } on LedgerRuleViolation {
    throw const UndoRefused();
  }
}

class DebtActions {
  DebtActions(this.context, this.ref)
      : _repo = ref.read(debtRepositoryProvider);

  final BuildContext context;
  final WidgetRef ref;
  final DebtRepository _repo;

  // ── debts ────────────────────────────────────────────────────────────────

  Future<DebtRow?> create(
    Currency currency, {
    DebtDirection direction = DebtDirection.lent,
  }) async {
    final saved = await openDebtForm(
      context,
      currency: currency,
      direction: direction,
    );
    if (saved == null || !context.mounted) return null;
    final row = saved.row;
    UndoToaster(context, ref).show(
      message: context.l10n.fdebtToastCreated,
      debugLabel: 'debt.create',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(row.id))?.hlc == row.hlc,
        undo: () => _undoable(() async {
          await _repo.delete(row.id);
        }),
      ),
    );
    return row;
  }

  Future<void> edit(DebtRow debt) async {
    final saved = await openDebtForm(
      context,
      currency: debt.currency,
      edit: debt,
    );
    final before = saved?.original;
    if (saved == null || before == null || !context.mounted) return;
    final row = saved.row;
    UndoToaster(context, ref).show(
      message: context.l10n.fdebtToastSaved,
      debugLabel: 'debt.edit',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(row.id))?.hlc == row.hlc,
        undo: () => _undoable(() async {
          await _repo.update(
            before.id,
            person: Value(before.person),
            description: Value(before.description),
            date: Value(before.date),
            original: Money(before.originalMinor, before.currency),
          );
        }),
      ),
    );
  }

  /// Marks the debt settled or opens it again. Settling while money is still
  /// owed asks first, because the rest stops counting as owed.
  Future<void> setSettled(DebtItem item, {required bool settled}) async {
    final l10n = context.l10n;
    final debt = item.row;
    if (settled && item.position.remaining.isPositive) {
      final ok = await confirmDialog(
        context,
        title: l10n.fdebtSettleTitle,
        message: l10n.fdebtSettleBody(item.position.remaining.format()),
        confirmLabel: l10n.fdebtSettleConfirm,
        cancelLabel: l10n.fdebtCancel,
      );
      if (!ok || !context.mounted) return;
    }
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<DebtRow>(
      ref,
      l10n,
      () => _repo.settle(debt.id, settled: settled),
      where: 'debt.settle',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final row = (outcome as WriteDone<DebtRow>).value;
    toaster.show(
      message: settled ? l10n.fdebtToastSettled : l10n.fdebtToastReopened,
      debugLabel: 'debt.settle',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(row.id))?.hlc == row.hlc,
        undo: () => _undoable(() async {
          await _repo.settle(row.id, settled: !settled);
        }),
      ),
    );
  }

  Future<void> delete(DebtItem item) async {
    final l10n = context.l10n;
    final debt = item.row;
    final ok = await confirmDialog(
      context,
      title: l10n.fdebtDeleteTitle(debt.person ?? l10n.fdebtNoPerson),
      message: l10n.fdebtDeleteBody,
      confirmLabel: l10n.fdebtDeleteConfirm,
      cancelLabel: l10n.fdebtCancel,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<SubtreeCounts>(
      ref,
      l10n,
      () => _repo.delete(debt.id),
      where: 'debt.delete',
    );
    if (!context.mounted) return;
    if (outcome is WriteRefused<SubtreeCounts> &&
        outcome.rule == LedgerRule.accountInUse) {
      // The generic text says "archive"; a debt is settled instead.
      TfOverlayScope.maybeOf(context)?.showToast(
        TfToastData(
          message: l10n.fdebtDeleteBlocked,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
      return;
    }
    if (!toastIfNotDone(context, outcome)) return;
    final counts = (outcome as WriteDone<SubtreeCounts>).value;
    toaster.show(
      message: l10n.fdebtToastDeleted,
      debugLabel: 'debt.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => await _repo.find(debt.id) == null,
        undo: () => _undoable(
          () => _repo.restore(debt.id, expectedHlc: counts.deleteHlc!),
        ),
      ),
    );
  }

  /// A reminder note for a debt you lent, copied to the clipboard. It is a
  /// local note: nothing is sent to anyone.
  Future<void> copyReminder(DebtItem item) async {
    final l10n = context.l10n;
    final debt = item.row;
    final text = l10n.fdebtReminderText(
      debt.person ?? l10n.fdebtNoPerson,
      item.position.remaining.format(),
      dateText(context, debt.date),
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    TfOverlayScope.maybeOf(context)?.showToast(
      TfToastData(
        message: l10n.fdebtToastReminderCopied,
        dismissLabel: l10n.commonDismiss,
      ),
    );
  }

  // ── repayments ───────────────────────────────────────────────────────────

  Future<void> addRepayment(DebtRow debt) async =>
      _afterForm(await openRepaymentForm(context, debt: debt));

  Future<void> editRepayment(DebtRow debt, DebtRepaymentRow row) async =>
      _afterForm(await openRepaymentForm(context, debt: debt, edit: row));

  Future<Map<String, String>> _accountNames() async => {
        for (final a in await ref.read(accountRepositoryProvider).list())
          a.id: a.name,
      };

  Future<void> _afterForm(RepaymentSaved? result) async {
    if (result == null || !context.mounted) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final toaster = UndoToaster(context, ref);
    final written = result.written;

    if (written != null && written.warnings.isNotEmpty) {
      final names = await _accountNames();
      final first = written.warnings.first;
      if (!context.mounted) return;
      scope?.showToast(
        TfToastData(
          message: l10n.fdebtToastBelowZero(
            names[first.accountId] ?? '',
            first.balanceAfter.format(),
          ),
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
    }

    switch (result.path) {
      case RepaymentPath.nothing:
        return;
      case RepaymentPath.created:
        final row = written!.row;
        final amount = Money(row.amountMinor, row.currency);
        final direction = DebtDirection.fromDb(result.debt.direction);
        final names = await _accountNames();
        final account = row.accountId == null ? null : names[row.accountId];
        final message = account == null
            ? l10n.fdebtToastPaidNoAccount(amount.format())
            : l10n.fdebtToastPaid(
                amount.format(),
                account,
                signedAmount(repaymentAccountChange(direction, amount)),
              );
        if (!context.mounted) return;
        toaster.show(
          message: message,
          debugLabel: 'repayment.create',
          undo: _undoVoid(row),
        );
      case RepaymentPath.corrected:
        final row = written!.row;
        final original = result.original!;
        toaster.show(
          message: l10n.fdebtToastCorrected,
          debugLabel: 'repayment.correct',
          undo: UndoGuard.ifUnchanged(
            stillMatches: () async {
              final now = await _repo.findRepayment(row.id);
              return now != null &&
                  now.hlc == row.hlc &&
                  now.supersededById == null &&
                  now.voidedAt == null;
            },
            undo: () => _undoable(() async {
              final back = await _repo.correct(
                row.id,
                amount: Money(original.amountMinor, original.currency),
                accountId: original.accountId,
                clearAccount: original.accountId == null,
                date: original.date,
                note: original.note,
                allowOverpayment: true,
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
      case RepaymentPath.noteOnly:
        final original = result.original!;
        final current = await _repo.findRepayment(original.id);
        if (current == null || !context.mounted) return;
        toaster.show(
          message: l10n.fdebtToastNoteSaved,
          debugLabel: 'repayment.note',
          undo: UndoGuard.ifUnchanged(
            stillMatches: () async =>
                (await _repo.findRepayment(original.id))?.hlc == current.hlc,
            undo: () => _undoable(() async {
              await _repo.updateNote(original.id, original.note);
            }),
          ),
        );
    }
  }

  UndoAction _undoVoid(DebtRepaymentRow row) {
    final reason = context.l10n.fdebtUndoVoidReason;
    return UndoGuard.ifUnchanged(
      stillMatches: () async {
        final now = await _repo.findRepayment(row.id);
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

  /// A payment that bounced: an opposite, dated record; the debt grows back.
  Future<void> reverse(DebtItem item, DebtRepaymentRow row) async {
    final l10n = context.l10n;
    final amount = Money(row.amountMinor, row.currency).format();
    final choice = await showReverseDialog(
      context,
      title: l10n.fdebtReverseTitle,
      message: l10n.fdebtReverseBody(amount),
      confirmLabel: l10n.fdebtReverseConfirm,
      today: ref.read(todayProvider),
      withNote: false,
    );
    if (choice == null || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<DebtRepaymentRow>(
      ref,
      l10n,
      () => _repo.reverse(row.id, on: choice.on),
      where: 'repayment.reverse',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final back = (outcome as WriteDone<DebtRepaymentRow>).value;
    toaster.show(
      message: l10n.fdebtToastReversed,
      debugLabel: 'repayment.reverse',
      undo: _undoVoid(back),
    );
  }

  /// Delete: voids the repayment. What is left is recomputed from the rest.
  Future<void> voidRow(DebtItem item, DebtRepaymentRow row) async {
    final l10n = context.l10n;
    final amount = Money(row.amountMinor, row.currency).format();
    final choice = await showRecordVoidDialog(
      context,
      title: l10n.fdebtVoidTitle,
      message: l10n.fdebtVoidBody(amount),
      confirmLabel: l10n.fdebtVoidConfirm,
      cancelLabel: l10n.fdebtCancel,
      reasonLabel: l10n.fdebtVoidReason,
      optionalLabel: l10n.fdebtOptional,
    );
    if (choice == null || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<DebtRepaymentRow>(
      ref,
      l10n,
      () => _repo.voidRecord(row.id, reason: choice.reason),
      where: 'repayment.void',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final voided = (outcome as WriteDone<DebtRepaymentRow>).value;
    toaster.show(
      message: l10n.fdebtToastVoided,
      debugLabel: 'repayment.void',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.findRepayment(voided.id))?.hlc == voided.hlc,
        undo: () => _undoable(() async {
          await _repo.unvoid(voided.id, allowOverpayment: true);
        }),
      ),
    );
  }

  Future<void> unvoid(DebtRepaymentRow row) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<DebtRepaymentRow>(
      ref,
      l10n,
      () => _repo.unvoid(row.id),
      where: 'repayment.unvoid',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final restored = (outcome as WriteDone<DebtRepaymentRow>).value;
    toaster.show(
      message: l10n.fdebtToastRestored,
      debugLabel: 'repayment.unvoid',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.findRepayment(restored.id))?.hlc == restored.hlc,
        undo: () => _undoable(() async {
          await _repo.voidRecord(restored.id, reason: row.voidReason);
        }),
      ),
    );
  }
}
