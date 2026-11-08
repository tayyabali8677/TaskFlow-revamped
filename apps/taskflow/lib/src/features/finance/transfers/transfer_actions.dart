/// What the transfers screen writes, in one place.
///
/// Same verbs as transactions, same guarantees: Edit is a correction (a new
/// version) when a money field changed, Delete is a void, Reverse brings the
/// principal back (a bounced transfer; the fee stays with the bank). Each
/// offers a guarded Undo. A transfer is one record, so a failure leaves all
/// three accounts exactly as they were.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/undo/undo_service.dart';
import '../../../di/finance_providers.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/undo_toaster.dart';
import '../money_messages.dart';
import '../transaction_form/transaction_draft.dart' show SavePath;
import '../transactions/reverse_dialog.dart';
import '../transactions/void_dialog.dart';
import 'transfer_form.dart';
import 'transfer_save.dart';
import 'transfers_model.dart';

Future<void> _undoable(Future<void> Function() body) async {
  try {
    await body();
  } on LedgerRuleViolation {
    throw const UndoRefused();
  }
}

class TransferActions {
  TransferActions(this.context, this.ref)
      : _repo = ref.read(transferRepositoryProvider);

  final BuildContext context;
  final WidgetRef ref;
  final TransferRepository _repo;

  Future<void> add() async => _afterForm(await openTransferForm(context));

  Future<void> edit(TransferRow row) async =>
      _afterForm(await openTransferForm(context, edit: row));

  Future<void> _afterForm(TransferFormSaved? result) async {
    if (result == null || !context.mounted) return;
    final saved = result.saved;
    final original = result.original;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final toaster = UndoToaster(context, ref);
    final id = saved.row.id;
    final hlc = saved.row.hlc;
    Future<bool> unchanged() async {
      final now = await _repo.find(id);
      return now != null &&
          now.hlc == hlc &&
          now.supersededById == null &&
          now.voidedAt == null;
    }

    // Spending more than an account holds is allowed; it is said, once.
    if (saved.warnings.isNotEmpty) {
      final accounts = await ref.read(accountRepositoryProvider).list();
      final names = {for (final a in accounts) a.id: a.name};
      final first = saved.warnings.first;
      scope?.showToast(
        TfToastData(
          message: l10n.fxferToastBelowZero(
            names[first.accountId] ?? '',
            first.balanceAfter.format(),
          ),
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
    }

    switch (saved.path) {
      case SavePath.nothing:
        return;
      case SavePath.create:
        final reason = l10n.ftxUndoVoidReason;
        toaster.show(
          message: l10n.fxferToastSaved,
          debugLabel: 'transfer.create',
          undo: UndoGuard.ifUnchanged(
            stillMatches: unchanged,
            undo: () => _undoable(() => _repo.voidRecord(id, reason: reason)),
          ),
        );
      case SavePath.annotationsOnly:
        if (original == null) return;
        toaster.show(
          message: l10n.fxferToastEdited,
          debugLabel: 'transfer.annotate',
          undo: UndoGuard.ifUnchanged(
            stillMatches: unchanged,
            undo: () => _undoable(
              () => _repo.updateDescription(id, original.description),
            ),
          ),
        );
      case SavePath.correction:
        if (original == null) return;
        toaster.show(
          message: l10n.fxferToastCorrected,
          debugLabel: 'transfer.correct',
          undo: UndoGuard.ifUnchanged(
            stillMatches: unchanged,
            // Another correction back to the old values: history only grows.
            undo: () => _undoable(
              () => saveTransfer(
                _repo,
                draft: transferDraftOf(original),
                original: transferOriginalOf(saved.row),
              ),
            ),
          ),
        );
    }
  }

  Future<void> reverse(TransferRow row, String summary) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final choice = await showReverseDialog(
      context,
      title: l10n.fxferReverseTitle,
      message: l10n.fxferReverseBody(summary),
      confirmLabel: l10n.fxferReverseConfirm,
      today: ref.read(todayProvider),
      withNote: false,
    );
    if (choice == null || !context.mounted) return;
    final outcome = await attemptWrite<TransferRow>(
      ref,
      l10n,
      () => _repo.reverse(row.id, on: choice.on),
      where: 'transfer.reverse',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final back = (outcome as WriteDone<TransferRow>).value;
    final reason = l10n.ftxUndoVoidReason;
    toaster.show(
      message: l10n.fxferToastReversed,
      debugLabel: 'transfer.reverse',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(back.id))?.hlc == back.hlc,
        undo: () => _undoable(() => _repo.voidRecord(back.id, reason: reason)),
      ),
    );
  }

  Future<void> voidRow(TransferRow row, String summary) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final choice = await showVoidDialog(
      context,
      count: 1,
      summary: summary,
      transfer: true,
    );
    if (choice == null || !context.mounted) return;
    final outcome = await attemptWrite<TransferRow>(
      ref,
      l10n,
      () => _repo.voidRecord(row.id, reason: choice.reason),
      where: 'transfer.void',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final voided = (outcome as WriteDone<TransferRow>).value;
    toaster.show(
      message: l10n.fxferToastVoided,
      debugLabel: 'transfer.void',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.find(voided.id))?.hlc == voided.hlc,
        undo: () => _undoable(() => _repo.unvoid(voided.id)),
      ),
    );
  }

  Future<void> unvoid(TransferRow row) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<TransferRow>(
      ref,
      l10n,
      () => _repo.unvoid(row.id),
      where: 'transfer.unvoid',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final restored = (outcome as WriteDone<TransferRow>).value;
    toaster.show(
      message: l10n.fxferToastRestored,
      debugLabel: 'transfer.unvoid',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.find(restored.id))?.hlc == restored.hlc,
        undo: () => _undoable(
          () => _repo.voidRecord(restored.id, reason: row.voidReason),
        ),
      ),
    );
  }
}
