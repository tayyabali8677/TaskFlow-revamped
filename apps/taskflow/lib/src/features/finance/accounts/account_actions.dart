/// What the accounts screen writes, in one place.
///
/// Every write goes through [AccountRepository]; nothing here sets a sync
/// column or touches a ledger row. A rule the repository refuses becomes a
/// plain toast, any other failure the generic one. Archive and delete offer a
/// **guarded** Undo: it runs only if the account is still as the action left
/// it (compared by hlc), so a late Undo cannot overwrite a newer edit.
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
import '../money_messages.dart';
import 'account_form.dart';
import 'accounts_model.dart';
import 'delete_account_dialog.dart';
import 'reconcile_dialog.dart';

class AccountActions {
  AccountActions(this.context, this.ref);

  /// A context that outlives the cards (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  AccountRepository get _repo => ref.read(accountRepositoryProvider);

  Future<void> create({Currency? currency}) =>
      openAccountForm(context, initialCurrency: currency);

  Future<void> edit(AccountRow account) =>
      openAccountForm(context, account: account);

  Future<void> reconcile(AccountRow account) async {
    final adjustment = await showReconcileDialog(context, account);
    if (adjustment == null || !context.mounted) return;
    TfOverlayScope.maybeOf(context)?.showToast(
      TfToastData(
        message: context.l10n.facctToastAdjusted(adjustment.format()),
        dismissLabel: context.l10n.commonDismiss,
      ),
    );
  }

  /// Archives [account] (it leaves the pickers and keeps its history).
  Future<void> archive(AccountRow account) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final outcome = await attemptWrite<AccountRow>(
      ref,
      l10n,
      () => _repo.update(account.id, archived: const Value(true)),
      where: 'account.archive',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final hlc = (outcome as WriteDone<AccountRow>).value.hlc;
    toaster.show(
      message: l10n.facctToastArchived(account.name),
      debugLabel: 'account.archive',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await _repo.find(account.id))?.hlc == hlc,
        undo: () => _repo.unarchive(account.id),
      ),
    );
  }

  Future<void> unarchive(AccountRow account) async {
    final outcome = await attemptWrite<AccountRow>(
      ref,
      context.l10n,
      () => _repo.update(account.id, archived: const Value(false)),
      where: 'account.unarchive',
    );
    if (context.mounted) toastIfNotDone(context, outcome);
  }

  /// Moves [account] (at [index] of the active accounts, in [active]) by
  /// [delta] places by swapping positions with its neighbour.
  Future<void> move(List<AccountRow> active, int index, int delta) async {
    final changes = reorderSwap(
      [for (final a in active) (id: a.id, position: a.position)],
      index,
      delta,
    );
    if (changes.isEmpty) return;
    final outcome = await attemptWrite<void>(
      ref,
      context.l10n,
      () async {
        for (final c in changes) {
          await _repo.update(c.id, position: Value(c.position));
        }
      },
      where: 'account.move',
    );
    if (context.mounted) toastIfNotDone(context, outcome);
  }

  /// Asks, then deletes [account] if no record names it, or archives it.
  Future<void> delete(AccountRow account) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final tombstones = ref.read(tombstoneServiceProvider);
    final count = await _repo.rowCount(account.id);
    if (!context.mounted) return;
    final choice = await showDeleteAccountDialog(
      context,
      account: account,
      recordCount: count,
    );
    if (choice == null || !context.mounted) return;
    if (choice == DeleteAccountChoice.archive) {
      await archive(account);
      return;
    }
    final outcome = await attemptWrite<SubtreeCounts>(
      ref,
      l10n,
      () => _repo.delete(account.id),
      where: 'account.delete',
    );
    if (!context.mounted || !toastIfNotDone(context, outcome)) return;
    final hlc = (outcome as WriteDone<SubtreeCounts>).value.deleteHlc;
    toaster.show(
      message: l10n.facctToastDeleted(account.name),
      debugLabel: 'account.delete',
      undo: guardedRestore(
        tombstones,
        'accounts',
        account.id,
        deleteHlc: hlc,
      ),
    );
  }
}
