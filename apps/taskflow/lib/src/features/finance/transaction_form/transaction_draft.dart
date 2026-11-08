/// What the transaction form decides before it writes: which fields changed,
/// which repository path that takes, and the balance the account would have.
///
/// A transaction is an immutable fact. Editing it is one of two different
/// things, and the form must look different for each:
///
/// * **annotation only** (category, description): changed in place, no history
///   entry, no indicator;
/// * **money-bearing** (amount, type, account, date): a *correction*, a new
///   version with the original kept in history.
///
/// This file is pure so a test can list every field and the path it takes.
library;

import 'package:tf_domain/tf_domain.dart';

/// A field of the transaction form.
enum DraftField { amount, type, account, date, category, description }

/// The fields a correction is written for. Everything else is an annotation.
const Set<DraftField> moneyBearingFields = {
  DraftField.amount,
  DraftField.type,
  DraftField.account,
  DraftField.date,
};

/// How a save is written.
enum SavePath {
  /// A new transaction.
  create,

  /// Nothing differs from what is stored.
  nothing,

  /// `updateAnnotations`: description and category change in place.
  annotationsOnly,

  /// `correct`: a new version, the original kept.
  correction,
}

/// The path a save takes. [original] is null when creating.
SavePath savePathFor(bool editing, Set<DraftField> changed) {
  if (!editing) return SavePath.create;
  if (changed.isEmpty) return SavePath.nothing;
  if (changed.any(moneyBearingFields.contains)) return SavePath.correction;
  return SavePath.annotationsOnly;
}

/// The stored version being edited, as the form saw it when it opened.
final class TransactionOriginal {
  const TransactionOriginal({
    required this.id,
    required this.type,
    required this.accountId,
    required this.categoryId,
    required this.date,
    required this.amount,
    required this.description,
  });

  final String id;
  final EntryType type;
  final String accountId;
  final String? categoryId;
  final LocalDate date;
  final Money amount;
  final String? description;
}

/// The values currently in the form.
final class TransactionDraft {
  const TransactionDraft({
    required this.type,
    required this.accountId,
    required this.categoryId,
    required this.date,
    required this.amount,
    required this.description,
  });

  final EntryType type;
  final String? accountId;
  final String? categoryId;
  final LocalDate date;

  /// Null while the amount text is not a valid amount.
  final Money? amount;

  /// As typed; blank is "no description".
  final String description;

  /// The description as it is stored: trimmed, blank is null.
  String? get storedDescription {
    final t = description.trim();
    return t.isEmpty ? null : t;
  }
}

/// The fields of [draft] that differ from [original]. An amount that is not a
/// valid amount counts as changed (the form will not save it anyway).
Set<DraftField> changedFields(
  TransactionOriginal original,
  TransactionDraft draft,
) {
  return {
    if (draft.amount == null || draft.amount != original.amount)
      DraftField.amount,
    if (draft.type != original.type) DraftField.type,
    if (draft.accountId != original.accountId) DraftField.account,
    if (draft.date != original.date) DraftField.date,
    if (draft.categoryId != original.categoryId) DraftField.category,
    if (draft.storedDescription != original.description?.trim().emptyToNull)
      DraftField.description,
  };
}

extension on String {
  String? get emptyToNull => isEmpty ? null : this;
}

/// The signed effect of a transaction on its account.
Money signedEffect(EntryType type, Money amount) =>
    type == EntryType.income ? amount : -amount;

/// The balance [accountId] would have after the draft is saved, or null when
/// the amount or the account is not known yet.
///
/// [current] is the account's balance now. When an existing transaction is
/// being edited on the same account, its own effect is taken out first, so the
/// preview is the balance after the correction, not after counting it twice.
Money? previewBalance({
  required Money current,
  required EntryType type,
  required Money? amount,
  TransactionOriginal? original,
  String? accountId,
}) {
  if (amount == null || accountId == null) return null;
  if (amount.currency != current.currency) return null;
  var base = current;
  if (original != null &&
      original.accountId == accountId &&
      original.amount.currency == current.currency) {
    base = base - signedEffect(original.type, original.amount);
  }
  return base + signedEffect(type, amount);
}
