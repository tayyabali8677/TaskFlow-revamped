/// Deterministic ids for the finance tables whose rows have a natural key
/// (P2 recipe step 3). Two devices that derive the id from the same key write
/// the same row and merge as one.
///
/// Budgets use `budgetId` from `tf_domain` (already frozen there). The ledger
/// tables (`transactions`, `transfers`, `savings_contributions`,
/// `debt_repayments`) use random v7 ids on purpose: two devices that each
/// record "coffee, 150" are two events, not one.
library;

import 'package:tf_domain/tf_domain.dart';

final Uuid _financeNamespace =
    Uuid.parse('3c0e2f6a-91d4-4b57-8a1e-5d7c2b94f0a8');

String _v5(String table, List<String> key) {
  for (final part in key) {
    if (part.isEmpty || part.contains('|')) {
      throw ArgumentError.value(key, 'key', 'a part is empty or contains "|"');
    }
  }
  return Uuid.v5(_financeNamespace, '$table|${key.join('|')}').toString();
}

/// The id of the `files` row for content with this lower-case hex SHA-256.
/// Content addressed: the same bytes added on two devices are one row.
String storedFileId(String sha256) => _v5('files', [sha256]);

/// The id of the receipt link between [transactionId] and [fileId].
String transactionReceiptId(String transactionId, String fileId) =>
    _v5('transaction_receipts', [transactionId, fileId]);

/// The id of a built-in finance category, so every device that seeds the
/// defaults writes the same rows. The (name, kind) pair is the key; both are
/// frozen once shipped, because they ARE the id.
String builtinFinanceCategoryId(String name, String kind) =>
    _v5('finance_categories', ['builtin', kind, name]);
