/// What the transfer form decides before it writes, and the transfers list as
/// data. Pure and integer-only.
///
/// A transfer is one immutable record that moves two balances (and a fee on a
/// third): editing it is a correction when any money field changes and a quiet
/// in-place edit of the description otherwise, exactly like a transaction.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../transaction_form/transaction_draft.dart' show SavePath;

/// A field of the transfer form.
enum TransferField { amount, from, to, date, fee, feeAccount, description }

/// The fields a correction is written for. The description is an annotation.
const Set<TransferField> transferMoneyFields = {
  TransferField.amount,
  TransferField.from,
  TransferField.to,
  TransferField.date,
  TransferField.fee,
  TransferField.feeAccount,
};

/// The path a save takes.
SavePath transferSavePath(bool editing, Set<TransferField> changed) {
  if (!editing) return SavePath.create;
  if (changed.isEmpty) return SavePath.nothing;
  if (changed.any(transferMoneyFields.contains)) return SavePath.correction;
  return SavePath.annotationsOnly;
}

/// The stored transfer as the form saw it when it opened.
final class TransferOriginal {
  const TransferOriginal({
    required this.id,
    required this.amount,
    required this.fromId,
    required this.toId,
    required this.date,
    required this.fee,
    required this.feeAccountId,
    required this.description,
  });

  final String id;
  final Money amount;
  final String fromId;
  final String toId;
  final LocalDate date;

  /// Null when there is no fee.
  final Money? fee;

  /// The account that pays the fee (the source when none was named); null
  /// when there is no fee.
  final String? feeAccountId;
  final String? description;
}

/// The values currently in the transfer form.
final class TransferDraft {
  const TransferDraft({
    required this.amount,
    required this.fromId,
    required this.toId,
    required this.date,
    required this.fee,
    required this.feeAccountId,
    required this.description,
  });

  /// Null while the amount text is not a valid amount.
  final Money? amount;
  final String? fromId;
  final String? toId;
  final LocalDate date;

  /// Null or zero means no fee.
  final Money? fee;
  final String? feeAccountId;
  final String description;

  Money? get positiveFee => fee != null && fee!.isPositive ? fee : null;

  String? get storedDescription {
    final t = description.trim();
    return t.isEmpty ? null : t;
  }
}

/// The fields of [draft] that differ from [original].
Set<TransferField> changedTransferFields(
  TransferOriginal original,
  TransferDraft draft,
) {
  final fee = draft.positiveFee;
  // Without a fee the paying account is irrelevant.
  final feeAccount = fee == null ? null : draft.feeAccountId ?? draft.fromId;
  return {
    if (draft.amount == null || draft.amount != original.amount)
      TransferField.amount,
    if (draft.fromId != original.fromId) TransferField.from,
    if (draft.toId != original.toId) TransferField.to,
    if (draft.date != original.date) TransferField.date,
    if (fee != original.fee) TransferField.fee,
    if (feeAccount != original.feeAccountId) TransferField.feeAccount,
    if (draft.storedDescription != _clean(original.description))
      TransferField.description,
  };
}

String? _clean(String? s) {
  final t = s?.trim();
  return t == null || t.isEmpty ? null : t;
}

/// The stored row as the version the form edits.
TransferOriginal transferOriginalOf(TransferRow r) {
  final fee = r.feeMinor > 0 ? Money(r.feeMinor, r.currency) : null;
  return TransferOriginal(
    id: r.id,
    amount: Money(r.amountMinor, r.currency),
    fromId: r.fromAccountId,
    toId: r.toAccountId,
    date: r.date,
    fee: fee,
    feeAccountId: fee == null ? null : r.feeAccountId ?? r.fromAccountId,
    description: r.description,
  );
}

/// [original] as a draft (the Undo of an edit saves it back).
TransferDraft transferDraftOf(TransferOriginal o) => TransferDraft(
      amount: o.amount,
      fromId: o.fromId,
      toId: o.toId,
      date: o.date,
      fee: o.fee,
      feeAccountId: o.feeAccountId,
      description: o.description ?? '',
    );

/// The balance of the source account after the transfer: the amount leaves it,
/// and so does the fee when the source pays it. [current] is its balance now;
/// when an existing transfer is being edited, its own effect on the source is
/// taken out first so it is not counted twice.
Money? sourceBalanceAfter({
  required Money current,
  required Money? amount,
  required Money? fee,
  required String? fromId,
  required String? feeAccountId,
  TransferOriginal? original,
}) {
  if (amount == null || fromId == null) return null;
  if (amount.currency != current.currency) return null;
  var base = current;
  if (original != null) {
    if (original.fromId == fromId) base = base + original.amount;
    if (original.fee != null &&
        (original.feeAccountId ?? original.fromId) == fromId) {
      base = base + original.fee!;
    }
    if (original.toId == fromId) base = base - original.amount;
  }
  var after = base - amount;
  final charge = fee != null && fee.isPositive ? fee : null;
  if (charge != null && (feeAccountId ?? fromId) == fromId) {
    after = after - charge;
  }
  return after;
}

/// One transfer of the list with the names around it.
final class TransferItem {
  const TransferItem({
    required this.row,
    required this.fromName,
    required this.toName,
    required this.feeAccountName,
    required this.edited,
    required this.reversedBy,
  });

  final TransferRow row;
  final String fromName;
  final String toName;
  final String? feeAccountName;
  final bool edited;
  final String? reversedBy;

  String get id => row.id;
  bool get isReversal => row.reversesId != null;
  bool get isReversed => reversedBy != null;
  Money get amount => Money(row.amountMinor, row.currency);
  Money? get fee => row.feeMinor > 0 ? Money(row.feeMinor, row.currency) : null;
}

/// What narrows the transfers list.
final class TransferFilter {
  const TransferFilter({this.accountId, this.from, this.to});

  final String? accountId;
  final LocalDate? from;
  final LocalDate? to;

  bool get isActive => accountId != null || from != null || to != null;

  TransferFilter withAccount(String? v) =>
      TransferFilter(accountId: v, from: from, to: to);
  TransferFilter withFrom(LocalDate? v) =>
      TransferFilter(accountId: accountId, from: v, to: to);
  TransferFilter withTo(LocalDate? v) =>
      TransferFilter(accountId: accountId, from: from, to: v);
}

/// Filters and orders [rows] (newest first) and decorates them.
List<TransferItem> buildTransferItems({
  required List<TransferRow> rows,
  required TransferFilter filter,
  required Map<String, String> accountNames,
}) {
  final reversed = <String, String>{};
  for (final r in rows) {
    final original = r.reversesId;
    if (original == null) continue;
    final existing = reversed[original];
    if (existing == null || r.id.compareTo(existing) < 0) {
      reversed[original] = r.id;
    }
  }
  bool keep(TransferRow r) {
    final a = filter.accountId;
    if (a != null &&
        r.fromAccountId != a &&
        r.toAccountId != a &&
        !(r.feeMinor > 0 && r.feeAccountId == a)) {
      return false;
    }
    if (filter.from != null && r.date < filter.from!) return false;
    if (filter.to != null && r.date > filter.to!) return false;
    return true;
  }

  final items = [
    for (final r in rows)
      if (keep(r))
        TransferItem(
          row: r,
          fromName: accountNames[r.fromAccountId] ?? '',
          toName: accountNames[r.toAccountId] ?? '',
          feeAccountName: r.feeMinor > 0
              ? accountNames[r.feeAccountId ?? r.fromAccountId]
              : null,
          edited: r.supersedesId != null,
          reversedBy: reversed[r.id],
        ),
  ];
  items.sort((a, b) {
    final c = b.row.date.compareTo(a.row.date);
    return c != 0 ? c : b.id.compareTo(a.id);
  });
  return items;
}
