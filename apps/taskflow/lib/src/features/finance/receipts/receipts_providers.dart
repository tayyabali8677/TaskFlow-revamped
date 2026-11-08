/// Live data of the receipt vault.
///
/// The list is the receipts of CURRENT transactions (a receipt on a corrected
/// row follows the replacement; a voided transaction's receipt is left out).
/// Whether the bytes of a file are there is read per file, so one bad file
/// never hides the others.
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../../di/finance_providers.dart';
import '../../../di/providers.dart' show syncContextProvider;
import 'receipts_model.dart';

class ReceiptFilterNotifier extends Notifier<ReceiptFilter> {
  @override
  ReceiptFilter build() => const ReceiptFilter();

  void set(ReceiptFilter filter) => state = filter;
}

/// What narrows the vault. In memory: a visit starts unfiltered.
final receiptFilterProvider =
    NotifierProvider.autoDispose<ReceiptFilterNotifier, ReceiptFilter>(
  ReceiptFilterNotifier.new,
);

/// The receipts that match the filter, newest transaction first.
final receiptEntriesProvider =
    FutureProvider.autoDispose<List<ReceiptEntry>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  final filter = ref.watch(receiptFilterProvider);
  final repo = await ref.watch(receiptRepositoryProvider.future);
  return repo.list(
    from: filter.from,
    to: filter.to,
    categoryId: filter.categoryId,
    text: filter.text,
  );
});

/// How many files there are and how much space they take (all of them, not
/// only the ones the filter shows).
final receiptTotalsProvider =
    FutureProvider.autoDispose<FileTotals>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  final files = await ref.watch(fileRepositoryProvider.future);
  return files.totals();
});

/// What is in the store for one file.
sealed class ReceiptContent {
  const ReceiptContent();
}

/// The bytes are there and intact. [bytes] is set for a picture the app can
/// draw; null for a file it only checks (a PDF, a HEIC).
final class ReceiptPresent extends ReceiptContent {
  const ReceiptPresent(this.bytes);
  final Uint8List? bytes;
}

/// Nothing is stored under the file's key (lost, or its bytes have not
/// reached this device).
final class ReceiptMissing extends ReceiptContent {
  const ReceiptMissing();
}

/// Bytes are stored but they are not the recorded ones.
final class ReceiptDamaged extends ReceiptContent {
  const ReceiptDamaged();
}

/// Reads the state of one file. A picture the app can draw is read (and
/// verified against its hash); other files are checked by size, which is
/// cheap. Throws only for something unexpected, which the tile shows as "could
/// not be read".
final receiptContentProvider = FutureProvider.autoDispose
    .family<ReceiptContent, ({String fileId, bool preview})>((ref, key) async {
  final files = await ref.watch(fileRepositoryProvider.future);
  if (!key.preview) {
    return switch (await files.status(key.fileId)) {
      FileStatus.ok => const ReceiptPresent(null),
      FileStatus.missing => const ReceiptMissing(),
      FileStatus.corrupt => const ReceiptDamaged(),
    };
  }
  try {
    final bytes = await files.read(key.fileId);
    return bytes == null ? const ReceiptMissing() : ReceiptPresent(bytes);
  } on CorruptFileException {
    return const ReceiptDamaged();
  }
});

/// Transactions to attach a receipt to: the latest ones, narrowed by a text.
final chooserTransactionsProvider = FutureProvider.autoDispose
    .family<List<TransactionRow>, String>((ref, text) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(transactionRepositoryProvider).listLive(
        TransactionFilter(
          text: text.trim().isEmpty ? null : text.trim(),
          limit: 40,
        ),
      );
});
