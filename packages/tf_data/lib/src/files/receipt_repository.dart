/// Receipts (P6-T06): files attached to transactions.
///
/// A link is a Class 5 membership row whose id is
/// `transactionReceiptId(transaction, file)`, so attaching the same bytes to
/// the same transaction on two devices is one link. Detaching tombstones the
/// link and attaching again revives it. The file itself is never touched by a
/// detach: other transactions may use the same bytes, and the collector decides
/// when an unlinked file goes.
///
/// A receipt is an annotation, not a money fact: attaching or detaching writes
/// no supersession row. It does need a CURRENT transaction (not voided, not
/// corrected, not a fork loser), because a receipt on a row that no longer
/// counts would be invisible.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import '../repository/finance/finance_ids.dart';
import '../repository/finance/ledger_rows.dart';
import '../repository/finance/ledger_rule.dart';
import '../repository/sync_context.dart';
import '../repository/tombstones.dart';
import 'file_repository.dart';

/// A receipt: the link, the file and the transaction it belongs to NOW (the
/// current version of the row, following corrections).
final class ReceiptEntry {
  const ReceiptEntry({
    required this.link,
    required this.file,
    required this.transaction,
  });

  final TransactionReceiptRow link;
  final StoredFileRow file;
  final TransactionRow transaction;
}

final class ReceiptRepository {
  ReceiptRepository(
    this._db,
    this._sync,
    this._files,
    this._tombstones, {
    this.beforeLink,
  });

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final FileRepository _files;
  final TombstoneService _tombstones;

  /// Test seam: runs inside the attach transaction after the file row is
  /// written and before the link is, to prove the two are one unit.
  final void Function()? beforeLink;

  /// Attaches [bytes] to [transactionId]. The transaction is checked first (a
  /// refused attach stores nothing), then the bytes are written, then the file
  /// row and the link are written in one transaction. Idempotent.
  Future<TransactionReceiptRow> attach(
    String transactionId, {
    required Uint8List bytes,
    required String mimeType,
    int? width,
    int? height,
  }) async {
    await _requireCurrent(transactionId);
    final stored = await _files.stage(bytes);
    final link = await _db.transaction(() async {
      await _requireCurrent(transactionId);
      final file = await _files.register(
        stored,
        mimeType: mimeType,
        width: width,
        height: height,
      );
      beforeLink?.call();
      return _link(transactionId, file.id);
    });
    await _files.ensureStored(stored, bytes);
    return link;
  }

  /// Attaches a file that is already stored (a receipt reused on another
  /// transaction) without moving bytes.
  Future<TransactionReceiptRow> attachExisting(
    String transactionId,
    String fileId,
  ) {
    return _db.transaction(() async {
      await _requireCurrent(transactionId);
      if (await _files.find(fileId) == null) {
        throw StateError('no file $fileId');
      }
      return _link(transactionId, fileId);
    });
  }

  /// Detaches [fileId] from [transactionId]: the link is tombstoned, the file
  /// stays. A no-op when there is no live link.
  Future<void> detach(String transactionId, String fileId) async {
    final id = transactionReceiptId(transactionId, fileId);
    final link = await (_db.select(_db.transactionReceipts)
          ..where((l) => l.id.equals(id) & l.deletedAt.isNull()))
        .getSingleOrNull();
    if (link == null) return;
    await _tombstones.softDelete('transaction_receipts', id);
  }

  // ── reads ────────────────────────────────────────────────────────────────

  /// The live receipts of one transaction row, newest link first.
  Future<List<ReceiptEntry>> receiptsOf(String transactionId) async {
    final tx = await (_db.select(_db.transactions)
          ..where((t) => t.id.equals(transactionId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (tx == null) return const [];
    final links = await (_db.select(_db.transactionReceipts)
          ..where((l) =>
              l.transactionId.equals(transactionId) & l.deletedAt.isNull())
          ..orderBy([(l) => OrderingTerm.desc(l.updatedAt)]))
        .get();
    final out = <ReceiptEntry>[];
    for (final l in links) {
      final file = await _files.find(l.fileId);
      if (file != null)
        out.add(ReceiptEntry(link: l, file: file, transaction: tx));
    }
    return out;
  }

  /// Every live receipt, each joined to the CURRENT row of its transaction
  /// (a link on a corrected row resolves to the replacement). A file linked to
  /// two versions of one transaction is listed once. Voided transactions are
  /// left out unless [includeVoided].
  Future<List<ReceiptEntry>> list({
    LocalDate? from,
    LocalDate? to,
    String? categoryId,
    String? text,
    bool includeVoided = false,
  }) async {
    final links = await (_db.select(_db.transactionReceipts)
          ..where((l) => l.deletedAt.isNull()))
        .get();
    if (links.isEmpty) return const [];
    final rows = await (_db.select(_db.transactions)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final byId = {for (final t in rows) t.id: t};
    final dead = await effectiveSuperseders(_db, 'transactions');
    final needle = text?.trim().toLowerCase();

    TransactionRow? current(String id) {
      var row = byId[id];
      for (var hops = 0; row != null && hops < 1000; hops++) {
        final next = dead[row.id] ?? row.supersededById;
        if (next == null) return row;
        row = byId[next];
      }
      return null;
    }

    final seen = <String>{};
    final out = <ReceiptEntry>[];
    for (final l in links) {
      final tx = current(l.transactionId);
      if (tx == null) continue;
      if (tx.voidedAt != null && !includeVoided) continue;
      if (from != null && tx.date.compareTo(from) < 0) continue;
      if (to != null && tx.date.compareTo(to) > 0) continue;
      if (categoryId != null && tx.categoryId != categoryId) continue;
      if (needle != null &&
          needle.isNotEmpty &&
          !(tx.description ?? '').toLowerCase().contains(needle)) {
        continue;
      }
      if (!seen.add('${tx.id}|${l.fileId}')) continue;
      final file = await _files.find(l.fileId);
      if (file == null) continue;
      out.add(ReceiptEntry(link: l, file: file, transaction: tx));
    }
    out.sort((a, b) {
      final c = b.transaction.date.compareTo(a.transaction.date);
      return c != 0 ? c : a.link.id.compareTo(b.link.id);
    });
    return out;
  }

  // ── internals ────────────────────────────────────────────────────────────

  Future<TransactionReceiptRow> _link(
      String transactionId, String fileId) async {
    final id = transactionReceiptId(transactionId, fileId);
    final existing = await (_db.select(_db.transactionReceipts)
          ..where((l) => l.id.equals(id)))
        .getSingleOrNull();
    if (existing == null) {
      final stamp = _sync.stamp();
      await _db.into(_db.transactionReceipts).insert(
            TransactionReceiptsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              transactionId: transactionId,
              fileId: fileId,
            ),
          );
    } else if (existing.deletedAt != null) {
      final stamp = _sync.stamp();
      await (_db.update(_db.transactionReceipts)..where((l) => l.id.equals(id)))
          .write(
        TransactionReceiptsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          deletedAt: const Value(null),
        ),
      );
    }
    return (_db.select(_db.transactionReceipts)..where((l) => l.id.equals(id)))
        .getSingle();
  }

  Future<void> _requireCurrent(String transactionId) async {
    final row = await (_db.select(_db.transactions)
          ..where((t) => t.id.equals(transactionId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (row == null) {
      throw LedgerRuleViolation(LedgerRule.notFound,
          'transaction $transactionId does not exist or is deleted');
    }
    final dead = await effectiveSuperseders(_db, 'transactions');
    if (row.supersededById != null ||
        row.voidedAt != null ||
        dead.containsKey(transactionId)) {
      throw LedgerRuleViolation(
          LedgerRule.notCurrent,
          '$transactionId is voided or was corrected; attach to the current '
          'version');
    }
  }
}
