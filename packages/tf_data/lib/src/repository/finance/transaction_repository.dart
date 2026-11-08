/// Transactions (P6-T04): money entering or leaving one account.
///
/// A transaction is an immutable fact (04-SR 6.1). This repository has no
/// method that changes an amount, a type, an account or a date in place; the
/// database refuses it too (the ledger guard triggers). What a person calls
/// Edit and Delete is one of:
///
/// * [correct]: the record was wrong when entered. A new row names it
///   (`supersedes_id`), the original learns it was replaced
///   (`superseded_by_id`), one transaction. The receipts follow to the new row.
/// * [reverse]: the event happened and was undone (a refund). A linked
///   opposite row; both count and net to zero.
/// * [voidRecord] / [unvoid]: it should never have existed.
/// * [updateAnnotations] / [bulkRecategorise]: description and category are not
///   money facts and change in place, creating no supersession row.
///
/// Every operation runs the domain `LedgerEntry` rule first
/// (`LedgerEntry.correct/reverse/voidRecord/unvoid`), then the rules only a
/// repository can check, then writes, all in one transaction, so an invalid
/// state is never stored: no second live reversal, no void or correction of a
/// record that has a live reversal, no reversal of a reversal, no correction of
/// a voided record, no record against an account in another currency.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../database.dart';
import '../sync_context.dart';
import 'finance_ids.dart';
import 'ledger_guards.dart';
import 'ledger_rows.dart';
import 'ledger_rule.dart';

/// Which rows [TransactionRepository.listLive] returns.
final class TransactionFilter {
  const TransactionFilter({
    this.accountId,
    this.categoryId,
    this.type,
    this.from,
    this.to,
    this.text,
    this.limit,
  });

  final String? accountId;
  final String? categoryId;
  final EntryType? type;
  final LocalDate? from;
  final LocalDate? to;

  /// Matched against the description, case-insensitively.
  final String? text;
  final int? limit;
}

final class TransactionRepository {
  TransactionRepository(this._db, this._sync);

  final TaskFlowDatabase _db;
  final SyncContext _sync;

  static const _table = 'transactions';

  // ── writes ───────────────────────────────────────────────────────────────

  Future<TransactionRow> create({
    required String accountId,
    required EntryType type,
    required Money amount,
    required LocalDate date,
    String? categoryId,
    String? description,
  }) async {
    _requirePositive(amount);
    return _db.transaction(() async {
      await _requireAccount(accountId, amount.currency);
      if (categoryId != null) await _requireCategory(categoryId);
      final id = Uuid.v7().toString();
      await _insert(
        id: id,
        accountId: accountId,
        type: type,
        amount: amount,
        date: date,
        categoryId: categoryId,
        description: description,
        stamp: _sync.stamp(),
      );
      return (await find(id))!;
    });
  }

  /// A dated adjustment of an account's balance by [delta] (positive adds,
  /// negative takes away): an ordinary income or expense with a mandatory
  /// reason, which is how a balance is changed after the account has records
  /// (its opening balance is then locked).
  Future<TransactionRow> createAdjustment({
    required String accountId,
    required Money delta,
    required LocalDate date,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError.value(reason, 'reason', 'cannot be blank');
    }
    if (delta.isZero) {
      throw const LedgerRuleViolation(
          LedgerRule.invalid, 'an adjustment of zero changes nothing');
    }
    return create(
      accountId: accountId,
      type: delta.isNegative ? EntryType.expense : EntryType.income,
      amount: delta.abs,
      date: date,
      description: 'Balance adjustment: ${reason.trim()}',
    );
  }

  /// Corrects [id]: writes the replacement and marks the original superseded,
  /// in one transaction. Only the arguments given change; at least one
  /// money-bearing one must differ. Returns the replacement.
  Future<TransactionRow> correct(
    String id, {
    Money? amount,
    EntryType? type,
    String? accountId,
    LocalDate? date,
    String? categoryId,
    String? description,
  }) async {
    if (amount != null) _requirePositive(amount);
    return _db.transaction(() async {
      final row = await _require(id);
      await requireNotForkLoser(_db, _table, id);
      final entry = entryOf(row);
      // The domain refuses a voided or already corrected record.
      final newId = Uuid.v7().toString();
      final (original, replacement) = guardDomain(
        entry,
        () => entry.correct(
          newId: newId,
          amount: amount,
          type: type,
          accountId: accountId,
          date: date,
          categoryId: categoryId,
          description: description,
        ),
      );
      requireChange(replacement.amount != entry.amount ||
          replacement.type != entry.type ||
          replacement.accountId != entry.accountId ||
          replacement.date != entry.date);
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.hasLiveReversal);
      await _requireAccount(replacement.accountId, replacement.amount.currency);
      if (categoryId != null) await _requireCategory(categoryId);

      final stamp = _sync.stamp();
      await _insert(
        id: newId,
        accountId: replacement.accountId,
        type: replacement.type,
        amount: replacement.amount,
        date: replacement.date,
        categoryId: replacement.categoryId,
        description: replacement.description,
        supersedesId: id,
        reversesId: replacement.reversesId,
        stamp: stamp,
      );
      await _setSupersededBy(original.id, newId, stamp);
      await _copyReceipts(from: id, to: newId, stamp: stamp);
      return (await find(newId))!;
    });
  }

  /// Reverses [id] (a refund): a linked opposite row dated [on]. Both rows
  /// count and net to zero. Refused when [id] is voided, corrected, itself a
  /// reversal, or already has a live reversal.
  Future<TransactionRow> reverse(
    String id, {
    required LocalDate on,
    String? description,
  }) async {
    return _db.transaction(() async {
      final row = await _require(id);
      await requireNotForkLoser(_db, _table, id);
      final entry = entryOf(row);
      final newId = Uuid.v7().toString();
      final reversal = guardDomain(
        entry,
        () => entry.reverse(newId: newId, on: on, description: description),
      );
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.alreadyReversed);
      await _requireAccount(reversal.accountId, reversal.amount.currency);
      await _insert(
        id: newId,
        accountId: reversal.accountId,
        type: reversal.type,
        amount: reversal.amount,
        date: reversal.date,
        categoryId: reversal.categoryId,
        description: reversal.description,
        reversesId: id,
        stamp: _sync.stamp(),
      );
      return (await find(newId))!;
    });
  }

  /// Voids [id]: it should never have existed. Excluded from every total,
  /// retained in the audit view. Refused while it has a live reversal. Voiding
  /// a voided record changes nothing.
  Future<TransactionRow> voidRecord(String id, {String? reason}) async {
    return _db.transaction(() async {
      final row = await _require(id);
      if (row.voidedAt != null) return row;
      await requireNotForkLoser(_db, _table, id);
      final entry = entryOf(row);
      if (entry.isSuperseded) {
        throw LedgerRuleViolation(LedgerRule.superseded,
            '$id was corrected by ${row.supersededById}; void that one');
      }
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.hasLiveReversal);
      final voided = entry.voidRecord(at: _sync.nowMillis, reason: reason);
      final stamp = _sync.stamp();
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          voidedAt: Value(voided.voidedAt),
          voidReason: Value(voided.voidReason),
        ),
      );
      return (await find(id))!;
    });
  }

  /// Un-voids a record voided by mistake. Refused for a reversal whose original
  /// is voided or corrected, or that would sit beside another live reversal of
  /// the same original.
  Future<TransactionRow> unvoid(String id) async {
    return _db.transaction(() async {
      final row = await _require(id);
      if (row.voidedAt == null) return row;
      final original = row.reversesId;
      if (original != null) {
        final target = await _findAny(original);
        if (target == null || target.voidedAt != null) {
          throw LedgerRuleViolation(LedgerRule.reversalOrphan,
              'the original $original is voided or missing');
        }
        if (target.supersededById != null) {
          throw LedgerRuleViolation(LedgerRule.reversalOrphan,
              'the original $original was corrected after this reversal was voided');
        }
        final others = (await liveReversalIds(_db, _table, original))
          ..remove(id);
        if (others.isNotEmpty) {
          throw LedgerRuleViolation(LedgerRule.alreadyReversed,
              '$original already has a live reversal (${others.first})');
        }
      }
      final entry = entryOf(row);
      entry.unvoid(); // the domain's own state transition
      final stamp = _sync.stamp();
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          voidedAt: const Value(null),
          voidReason: const Value(null),
        ),
      );
      return (await find(id))!;
    });
  }

  /// Changes the description and/or the category of a CURRENT row in place.
  /// Writes no supersession row. A row that was corrected or voided is not
  /// current: edit its replacement.
  Future<TransactionRow> updateAnnotations(
    String id, {
    Value<String?> description = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
  }) async {
    return _db.transaction(() async {
      final row = await _requireCurrent(id);
      if (!description.present && !categoryId.present) return row;
      if (categoryId.present && categoryId.value != null) {
        await _requireCategory(categoryId.value!);
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          description: description,
          categoryId: categoryId,
        ),
      );
      return (await find(id))!;
    });
  }

  /// Gives every row of [ids] the category [categoryId] (null clears it) in
  /// one transaction with one clock reading, creating no supersession row.
  /// All or nothing: a row that is not current refuses the whole batch.
  Future<void> bulkRecategorise(
      Iterable<String> ids, String? categoryId) async {
    final unique = ids.toSet();
    return _db.transaction(() async {
      if (categoryId != null) await _requireCategory(categoryId);
      for (final id in unique) {
        await _requireCurrent(id);
      }
      if (unique.isEmpty) return;
      final stamp = _sync.stamp();
      for (final id in unique) {
        await (_db.update(_db.transactions)..where((t) => t.id.equals(id)))
            .write(
          TransactionsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            categoryId: Value(categoryId),
          ),
        );
      }
    });
  }

  // ── reads ────────────────────────────────────────────────────────────────

  /// A row by id, whatever its state (live, voided, corrected). Null when
  /// missing or deleted.
  Future<TransactionRow?> find(String id) => _findAny(id);

  /// Rows that count (not voided, not corrected, not a fork loser), newest
  /// date first.
  Future<List<TransactionRow>> listLive([
    TransactionFilter filter = const TransactionFilter(),
  ]) async {
    final q = _db.select(_db.transactions)
      ..where((t) =>
          t.deletedAt.isNull() &
          t.supersededById.isNull() &
          t.voidedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        (t) => OrderingTerm.desc(t.id),
      ]);
    _applyFilter(q, filter);
    final rows = await q.get();
    final dead = await effectiveSuperseders(_db, _table);
    final live = [
      for (final r in rows)
        if (!dead.containsKey(r.id)) r,
    ];
    final limit = filter.limit;
    return limit == null || live.length <= limit
        ? live
        : live.sublist(0, limit);
  }

  /// The correction chain [id] belongs to, from the original to the newest
  /// version. A fork (two devices corrected the same record) lists the winner
  /// first and the loser after it at the same level: both are retained.
  Future<List<TransactionRow>> history(String id) async {
    final start = await _findAny(id);
    if (start == null) return const [];
    var root = start;
    final seen = <String>{root.id};
    while (root.supersedesId != null) {
      final parent = await _findAny(root.supersedesId!);
      if (parent == null || !seen.add(parent.id)) break;
      root = parent;
    }
    final out = <TransactionRow>[root];
    final done = <String>{root.id};
    var level = [root];
    while (level.isNotEmpty) {
      final next = <TransactionRow>[];
      for (final node in level) {
        final children = await (_db.select(_db.transactions)
              ..where(
                  (t) => t.supersedesId.equals(node.id) & t.deletedAt.isNull()))
            .get();
        children.sort((a, b) {
          // The one the parent points at (the winner) first, then by clock.
          if (a.id == node.supersededById) return -1;
          if (b.id == node.supersededById) return 1;
          return a.hlc.compareTo(b.hlc);
        });
        for (final c in children) {
          if (done.add(c.id)) {
            out.add(c);
            next.add(c);
          }
        }
      }
      level = next;
    }
    return out;
  }

  /// Every row that does not count (corrected, voided, fork losers), oldest
  /// date first: the audit trail.
  Future<List<TransactionRow>> audit({LocalDate? from, LocalDate? to}) async {
    final q = _db.select(_db.transactions)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.date),
        (t) => OrderingTerm.asc(t.id),
      ]);
    if (from != null) {
      q.where((t) => t.date.isBiggerOrEqual(Variable<String>('$from')));
    }
    if (to != null) {
      q.where((t) => t.date.isSmallerOrEqual(Variable<String>('$to')));
    }
    final rows = await q.get();
    final dead = await effectiveSuperseders(_db, _table);
    return [
      for (final r in rows)
        if (r.supersededById != null ||
            r.voidedAt != null ||
            dead.containsKey(r.id))
          r,
    ];
  }

  /// The live reversal of [id], if any.
  Future<TransactionRow?> reversalOf(String id) async {
    final ids = await liveReversalIds(_db, _table, id);
    if (ids.isEmpty) return null;
    return _findAny((ids.toList()..sort()).first);
  }

  // ── internals ────────────────────────────────────────────────────────────

  void _applyFilter(
    SimpleSelectStatement<$TransactionsTable, TransactionRow> q,
    TransactionFilter f,
  ) {
    if (f.accountId != null) q.where((t) => t.accountId.equals(f.accountId!));
    if (f.categoryId != null) {
      q.where((t) => t.categoryId.equals(f.categoryId!));
    }
    if (f.type != null) q.where((t) => t.entryType.equals(f.type!.dbValue));
    if (f.from != null) {
      q.where((t) => t.date.isBiggerOrEqual(Variable<String>('${f.from}')));
    }
    if (f.to != null) {
      q.where((t) => t.date.isSmallerOrEqual(Variable<String>('${f.to}')));
    }
    final text = f.text?.trim();
    if (text != null && text.isNotEmpty) {
      q.where((t) => t.description.like('%${_escapeLike(text)}%'));
    }
  }

  static String _escapeLike(String s) =>
      s.replaceAll('%', r'\%').replaceAll('_', r'\_');

  Future<TransactionRow?> _findAny(String id) => (_db.select(_db.transactions)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  Future<TransactionRow> _require(String id) async {
    final row = await _findAny(id);
    if (row == null) {
      throw LedgerRuleViolation(
          LedgerRule.notFound, 'transaction $id does not exist');
    }
    return row;
  }

  Future<TransactionRow> _requireCurrent(String id) async {
    final row = await _require(id);
    final dead = await effectiveSuperseders(_db, _table);
    if (row.supersededById != null ||
        row.voidedAt != null ||
        dead.containsKey(id)) {
      throw LedgerRuleViolation(LedgerRule.notCurrent,
          '$id is voided or was corrected; edit the current version');
    }
    return row;
  }

  Future<void> _requireAccount(String accountId, Currency currency) async {
    final a = await (_db.select(_db.accounts)
          ..where((r) => r.id.equals(accountId) & r.deletedAt.isNull()))
        .getSingleOrNull();
    if (a == null) {
      throw LedgerRuleViolation(LedgerRule.unknownAccount,
          'account $accountId does not exist or is deleted');
    }
    if (a.currency != currency) {
      throw LedgerRuleViolation(
          LedgerRule.currencyMismatch,
          'account $accountId holds ${a.currency.code}, the record is in '
          '${currency.code}');
    }
  }

  Future<void> _requireCategory(String categoryId) async {
    final c = await (_db.select(_db.financeCategories)
          ..where((r) => r.id.equals(categoryId) & r.deletedAt.isNull()))
        .getSingleOrNull();
    if (c == null) {
      throw LedgerRuleViolation(LedgerRule.unknownCategory,
          'category $categoryId does not exist or is deleted');
    }
  }

  static void _requirePositive(Money amount) {
    requireSafeAmount(amount);
    if (!amount.isPositive) {
      throw const LedgerRuleViolation(LedgerRule.invalid,
          'the amount is a positive magnitude; direction is the type');
    }
  }

  Future<void> _insert({
    required String id,
    required String accountId,
    required EntryType type,
    required Money amount,
    required LocalDate date,
    required Stamp stamp,
    String? categoryId,
    String? description,
    String? supersedesId,
    String? reversesId,
  }) async {
    await _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            accountId: accountId,
            entryType: type.dbValue,
            amountMinor: amount.minorUnits,
            currency: amount.currency,
            date: date,
            categoryId: Value(categoryId),
            description: Value(description),
            supersedesId: Value(supersedesId),
            reversesId: Value(reversesId),
          ),
        );
  }

  Future<void> _setSupersededBy(String id, String by, Stamp stamp) async {
    await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        supersededById: Value(by),
      ),
    );
  }

  /// Receipts follow a correction: the new row gets a link to each live file of
  /// the old one (the old links stay, as history).
  Future<void> _copyReceipts({
    required String from,
    required String to,
    required Stamp stamp,
  }) async {
    final links = await (_db.select(_db.transactionReceipts)
          ..where((l) => l.transactionId.equals(from) & l.deletedAt.isNull()))
        .get();
    for (final l in links) {
      await _db.into(_db.transactionReceipts).insert(
            TransactionReceiptsCompanion.insert(
              id: transactionReceiptId(to, l.fileId),
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              transactionId: to,
              fileId: l.fileId,
            ),
          );
    }
  }
}
