/// Writes what the transaction form decided, through the repository.
///
/// The path comes from [savePathFor]: a new transaction is `create`, a change
/// to the category or description alone is `updateAnnotations` (in place, no
/// supersession row), and any change to the amount, type, account or date is
/// `correct` (a new version, the original kept in history). Nothing here
/// writes a money column of a stored row.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'transaction_draft.dart';

/// The stored row as the version the form edits.
TransactionOriginal originalOfRow(TransactionRow row) => TransactionOriginal(
      id: row.id,
      type: EntryType.fromDb(row.entryType),
      accountId: row.accountId,
      categoryId: row.categoryId,
      date: row.date,
      amount: Money(row.amountMinor, row.currency),
      description: row.description,
    );

/// [original] as a draft: saving it over a newer version puts back the values
/// it had (the Undo of an edit).
TransactionDraft draftOfOriginal(TransactionOriginal original) =>
    TransactionDraft(
      type: original.type,
      accountId: original.accountId,
      categoryId: original.categoryId,
      date: original.date,
      amount: original.amount,
      description: original.description ?? '',
    );

/// What a save wrote.
final class SavedTransaction {
  const SavedTransaction(this.row, this.path);

  /// The row the person now sees: the new transaction, the edited one, or the
  /// replacement of a correction.
  final TransactionRow row;
  final SavePath path;
}

/// Saves [draft] (all fields valid: amount, account and category present).
/// [original] is the stored version being edited, or null to create.
Future<SavedTransaction> saveTransaction(
  TransactionRepository repo, {
  required TransactionDraft draft,
  TransactionOriginal? original,
}) async {
  final amount = draft.amount!;
  final accountId = draft.accountId!;
  if (original == null) {
    final row = await repo.create(
      accountId: accountId,
      type: draft.type,
      amount: amount,
      date: draft.date,
      categoryId: draft.categoryId,
      description: draft.storedDescription,
    );
    return SavedTransaction(row, SavePath.create);
  }

  final changed = changedFields(original, draft);
  final path = savePathFor(true, changed);
  switch (path) {
    case SavePath.create:
    case SavePath.nothing:
      final row = await repo.find(original.id);
      return SavedTransaction(row!, SavePath.nothing);
    case SavePath.annotationsOnly:
      final row = await repo.updateAnnotations(
        original.id,
        description: changed.contains(DraftField.description)
            ? Value(draft.storedDescription)
            : const Value.absent(),
        categoryId: changed.contains(DraftField.category)
            ? Value(draft.categoryId)
            : const Value.absent(),
      );
      return SavedTransaction(row, path);
    case SavePath.correction:
      var row = await repo.correct(
        original.id,
        amount: changed.contains(DraftField.amount) ? amount : null,
        type: changed.contains(DraftField.type) ? draft.type : null,
        accountId: changed.contains(DraftField.account) ? accountId : null,
        date: changed.contains(DraftField.date) ? draft.date : null,
        categoryId:
            changed.contains(DraftField.category) ? draft.categoryId : null,
        description: changed.contains(DraftField.description)
            ? draft.storedDescription
            : null,
      );
      // `correct` keeps a field it is given as null, so a description that was
      // cleared is cleared on the replacement as an annotation edit.
      if (changed.contains(DraftField.description) &&
          draft.storedDescription == null) {
        row = await repo.updateAnnotations(
          row.id,
          description: const Value(null),
        );
      }
      return SavedTransaction(row, path);
  }
}
