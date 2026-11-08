/// Writes what the transfer form decided, through the repository.
///
/// Create is one record that moves two balances (and a fee) in one database
/// transaction, so the sides cannot disagree. A change to the description alone
/// is written in place; any change to the amount, an account, the date or the
/// fee is a correction: a new version, the original kept in history.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../transaction_form/transaction_draft.dart' show SavePath;
import 'transfers_model.dart';

/// What a save wrote, with the overdraw warnings it raised (data, never an
/// error: spending more than an account holds is allowed and flagged).
final class SavedTransfer {
  const SavedTransfer(this.row, this.path, [this.warnings = const []]);

  final TransferRow row;
  final SavePath path;
  final List<OverdrawWarning> warnings;
}

/// Saves [draft] (amount, both accounts valid). [original] is the stored
/// version being edited, or null to create.
Future<SavedTransfer> saveTransfer(
  TransferRepository repo, {
  required TransferDraft draft,
  TransferOriginal? original,
}) async {
  final amount = draft.amount!;
  final from = draft.fromId!;
  final to = draft.toId!;
  final fee = draft.positiveFee;
  final feeAccount = fee == null ? null : draft.feeAccountId ?? from;

  if (original == null) {
    final written = await repo.create(
      fromAccountId: from,
      toAccountId: to,
      amount: amount,
      date: draft.date,
      fee: fee,
      feeAccountId: feeAccount,
      description: draft.storedDescription,
    );
    return SavedTransfer(written.row, SavePath.create, written.warnings);
  }

  final changed = changedTransferFields(original, draft);
  final path = transferSavePath(true, changed);
  switch (path) {
    case SavePath.create:
    case SavePath.nothing:
      return SavedTransfer((await repo.find(original.id))!, SavePath.nothing);
    case SavePath.annotationsOnly:
      final row = await repo.updateDescription(
        original.id,
        draft.storedDescription,
      );
      return SavedTransfer(row, path);
    case SavePath.correction:
      // `correct` keeps a value it is given as null, so removing the fee is
      // saying the fee is zero.
      final removeFee = fee == null && original.fee != null;
      final written = await repo.correct(
        original.id,
        amount: changed.contains(TransferField.amount) ? amount : null,
        fromAccountId: changed.contains(TransferField.from) ? from : null,
        toAccountId: changed.contains(TransferField.to) ? to : null,
        date: changed.contains(TransferField.date) ? draft.date : null,
        fee: removeFee
            ? Money.zero(amount.currency)
            : changed.contains(TransferField.fee)
                ? fee
                : null,
        feeAccountId:
            changed.contains(TransferField.feeAccount) ? feeAccount : null,
        description: changed.contains(TransferField.description)
            ? draft.storedDescription
            : null,
      );
      var row = written.row;
      // A cleared description is cleared on the replacement as an annotation.
      if (changed.contains(TransferField.description) &&
          draft.storedDescription == null) {
        row = await repo.updateDescription(row.id, null);
      }
      return SavedTransfer(row, path, written.warnings);
  }
}
