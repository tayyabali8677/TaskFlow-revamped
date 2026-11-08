/// What the transactions screen writes, in one place.
///
/// The three verbs a person has, and what each really does to a fact that is
/// never edited in place:
///
/// * **Edit** is a correction (a new version, the original kept) when a money
///   field changed, and a quiet in-place annotation edit otherwise.
/// * **Delete** is a void: out of every total, kept in history, restorable.
/// * **Reverse** is a refund: a linked opposite record.
///
/// Every write goes through [TransactionRepository]; a rule it refuses becomes
/// a plain sentence, any other failure the generic toast. Each action offers a
/// **guarded** Undo: it runs only if the row is still exactly as the action
/// left it (compared by hlc), so a late Undo cannot clobber a newer change.
/// The Undo of a correction is another correction, the Undo of a delete is a
/// restore, and the Undo of a refund voids the refund: nothing is ever
/// physically removed.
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
import '../transaction_form/transaction_draft.dart';
import '../transaction_form/transaction_form.dart';
import '../transaction_form/transaction_save.dart';
import '../transfers/transfer_actions.dart';
import 'reverse_dialog.dart';
import 'void_dialog.dart';

/// Runs an undo body; a rule the repository now refuses makes the undo decline
/// quietly (the data moved on) instead of failing.
Future<void> _undoable(Future<void> Function() body) async {
  try {
    await body();
  } on LedgerRuleViolation {
    throw const UndoRefused();
  }
}

class TransactionActions {
  TransactionActions(this.context, this.ref)
      : _repo = ref.read(transactionRepositoryProvider);

  /// A context that outlives the rows (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  /// Read once: an Undo pressed after the screen is gone still reaches it.
  final TransactionRepository _repo;

  // ── the form ────────────────────────────────────────────────────────────

  Future<void> add({String? accountId}) async =>
      _afterForm(await openTransactionForm(context, accountId: accountId));

  Future<void> edit(TransactionRow row) async =>
      _afterForm(await openTransactionForm(context, edit: row));

  Future<void> duplicate(TransactionRow row) async =>
      _afterForm(await openTransactionForm(context, duplicateOf: row));

  Future<void> _afterForm(TransactionFormOutcome? outcome) async {
    if (outcome == null || !context.mounted) return;
    switch (outcome) {
      case TransactionFormSwitchedToTransfer():
        await TransferActions(context, ref).add();
      case TransactionFormSaved(:final saved, :final original):
        _toastSaved(saved, original);
    }
  }

  void _toastSaved(SavedTransaction saved, TransactionOriginal? original) {
    final l10n = context.l10n;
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

    switch (saved.path) {
      case SavePath.nothing:
        return;
      case SavePath.create:
        final reason = l10n.ftxUndoVoidReason;
        toaster.show(
          message: l10n.ftxToastSaved,
          debugLabel: 'tx.create',
          undo: UndoGuard.ifUnchanged(
            stillMatches: unchanged,
            undo: () => _undoable(() => _repo.voidRecord(id, reason: reason)),
          ),
        );
      case SavePath.annotationsOnly:
        if (original == null) return;
        toaster.show(
          message: l10n.ftxToastEdited,
          debugLabel: 'tx.annotate',
          undo: UndoGuard.ifUnchanged(
            stillMatches: unchanged,
            undo: () => _undoable(
              () => _repo.updateAnnotations(
                id,
                description: Value(original.description),
                categoryId: Value(original.categoryId),
              ),
            ),
          ),
        );
      case SavePath.correction:
        if (original == null) return;
        toaster.show(
          message: l10n.ftxToastCorrected,
          debugLabel: 'tx.correct',
          undo: UndoGuard.ifUnchanged(
            stillMatches: unchanged,
            // Undoing a correction is another correction back to the old
            // values: history only ever grows.
            undo: () => _undoable(
              () => saveTransaction(
                _repo,
                draft: draftOfOriginal(original),
                original: originalOfRow(saved.row),
              ),
            ),
          ),
        );
    }
  }

  // ── reverse ─────────────────────────────────────────────────────────────

  Future<void> reverse(TransactionRow row, String summary) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final today = ref.read(todayProvider);
    final choice = await showReverseDialog(
      context,
      title: l10n.ftxReverseTitle,
      message: l10n.ftxReverseBody(summary),
      confirmLabel: l10n.ftxReverseConfirm,
      today: today,
    );
    if (choice == null || !context.mounted) return;
    final outcome = await attemptWrite<TransactionRow>(
      ref,
      l10n,
      () => _repo.reverse(row.id, on: choice.on, description: choice.note),
      where: 'tx.reverse',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final refund = (outcome as WriteDone<TransactionRow>).value;
    final reason = l10n.ftxUndoVoidReason;
    toaster.show(
      message: l10n.ftxToastReversed,
      debugLabel: 'tx.reverse',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.find(refund.id))?.hlc == refund.hlc,
        undo: () =>
            _undoable(() => _repo.voidRecord(refund.id, reason: reason)),
      ),
    );
  }

  // ── delete (void) ───────────────────────────────────────────────────────

  Future<void> voidRow(TransactionRow row, String summary) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final choice = await showVoidDialog(context, count: 1, summary: summary);
    if (choice == null || !context.mounted) return;
    final outcome = await attemptWrite<TransactionRow>(
      ref,
      l10n,
      () => _repo.voidRecord(row.id, reason: choice.reason),
      where: 'tx.void',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final voided = (outcome as WriteDone<TransactionRow>).value;
    toaster.show(
      message: l10n.ftxToastVoided,
      debugLabel: 'tx.void',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.find(voided.id))?.hlc == voided.hlc,
        undo: () => _undoable(() => _repo.unvoid(voided.id)),
      ),
    );
  }

  /// Restores a voided row (the audit view's action).
  Future<void> unvoid(TransactionRow row) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<TransactionRow>(
      ref,
      l10n,
      () => _repo.unvoid(row.id),
      where: 'tx.unvoid',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final restored = (outcome as WriteDone<TransactionRow>).value;
    toaster.show(
      message: l10n.ftxToastRestored,
      debugLabel: 'tx.unvoid',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async =>
            (await _repo.find(restored.id))?.hlc == restored.hlc,
        undo: () => _undoable(
          () => _repo.voidRecord(restored.id, reason: row.voidReason),
        ),
      ),
    );
  }

  // ── bulk ────────────────────────────────────────────────────────────────

  /// Voids every row of [rows] (each is its own transaction). Stops at the
  /// first one a rule refuses and says how far it got.
  Future<bool> bulkVoid(List<TransactionRow> rows) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final choice = await showVoidDialog(context, count: rows.length);
    if (choice == null || !context.mounted) return false;
    final done = <TransactionRow>[];
    String? refusal;
    var failed = false;
    for (final row in rows) {
      final outcome = await attemptWrite<TransactionRow>(
        ref,
        l10n,
        () => _repo.voidRecord(row.id, reason: choice.reason),
        where: 'tx.bulkVoid',
      );
      switch (outcome) {
        case WriteDone<TransactionRow>(:final value):
          done.add(value);
          continue;
        case WriteRefused<TransactionRow>(:final message):
          refusal = message;
        case WriteFailed<TransactionRow>():
          failed = true;
      }
      break;
    }
    if (!context.mounted) return done.isNotEmpty;
    if (refusal != null || failed) {
      TfOverlayScope.maybeOf(context)?.showToast(
        TfToastData(
          message: refusal == null
              ? l10n.errorWriteFailed
              : l10n.ftxBulkStopped(done.length, rows.length, refusal),
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
    }
    if (done.isEmpty) return false;
    toaster.show(
      message: l10n.ftxToastVoidedMany(done.length),
      debugLabel: 'tx.bulkVoid',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async {
          for (final v in done) {
            if ((await _repo.find(v.id))?.hlc != v.hlc) return false;
          }
          return true;
        },
        undo: () => _undoable(() async {
          for (final v in done) {
            await _repo.unvoid(v.id);
          }
        }),
      ),
    );
    return true;
  }

  /// Gives every row of [rows] the category [categoryId], in one transaction.
  /// No supersession row is written.
  Future<bool> bulkRecategorise(
    List<TransactionRow> rows,
    String categoryId,
  ) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final before = {for (final r in rows) r.id: r.categoryId};
    final outcome = await attemptWrite<void>(
      ref,
      l10n,
      () => _repo.bulkRecategorise(before.keys, categoryId),
      where: 'tx.recategorise',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return false;
    final after = <String, String>{};
    for (final id in before.keys) {
      final now = await _repo.find(id);
      if (now != null) after[id] = now.hlc;
    }
    toaster.show(
      message: l10n.ftxToastRecategorised(rows.length),
      debugLabel: 'tx.recategorise',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async {
          for (final e in after.entries) {
            if ((await _repo.find(e.key))?.hlc != e.value) return false;
          }
          return true;
        },
        // Rows that had different categories go back in one batch per
        // category.
        undo: () => _undoable(() async {
          final byCategory = <String?, List<String>>{};
          before.forEach((id, c) => (byCategory[c] ??= []).add(id));
          for (final e in byCategory.entries) {
            await _repo.bulkRecategorise(e.value, e.key);
          }
        }),
      ),
    );
    return true;
  }
}
