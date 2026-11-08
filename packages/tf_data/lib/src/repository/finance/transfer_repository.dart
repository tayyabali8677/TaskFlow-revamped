/// Transfers (P6-T04): money moved between two accounts, with an optional fee.
///
/// Same lifecycle as transactions (correct, reverse, void), through the domain
/// `Transfer`. A transfer is one row that moves two balances, so the two sides
/// cannot disagree. Both accounts must exist and hold the transfer's currency;
/// moving money between currencies is not a transfer (record an expense and an
/// income at the rate the bank gave).
///
/// A transfer that would leave its source below zero is allowed and returned
/// with an [OverdrawWarning] (D-15), never refused.
///
/// A reversed transfer returns the principal and not the fee: the bank keeps
/// the fee (an open question in DECISIONS, default kept).
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../database.dart';
import '../sync_context.dart';
import 'ledger_guards.dart';
import 'ledger_read_model.dart';
import 'ledger_rows.dart';
import 'ledger_rule.dart';

final class TransferRepository {
  TransferRepository(this._db, this._sync);

  final TaskFlowDatabase _db;
  final SyncContext _sync;

  static const _table = 'transfers';

  Future<Written<TransferRow>> create({
    required String fromAccountId,
    required String toAccountId,
    required Money amount,
    required LocalDate date,
    Money? fee,
    String? feeAccountId,
    String? description,
  }) async {
    _requirePositive(amount);
    if (fee != null) {
      requireSafeAmount(fee, 'the fee');
      if (fee.isNegative) {
        throw const LedgerRuleViolation(
            LedgerRule.invalid, 'a fee is zero or a positive magnitude');
      }
    }
    if (fromAccountId == toAccountId) {
      throw const LedgerRuleViolation(
          LedgerRule.invalid, 'a transfer needs two different accounts');
    }
    return _db.transaction(() async {
      await _requireAccounts(
        [fromAccountId, toAccountId, if (feeAccountId != null) feeAccountId],
        amount.currency,
      );
      if (fee != null && fee.currency != amount.currency) {
        throw const LedgerRuleViolation(LedgerRule.currencyMismatch,
            'the fee is in another currency than the transfer');
      }
      final id = Uuid.v7().toString();
      final charges = fee != null && fee.isPositive ? fee : null;
      await _insert(
        id: id,
        from: fromAccountId,
        to: toAccountId,
        amount: amount,
        date: date,
        fee: charges,
        feeAccountId: charges == null ? null : feeAccountId,
        description: description,
        stamp: _sync.stamp(),
      );
      return Written((await find(id))!, await _warnings(id));
    });
  }

  Future<Written<TransferRow>> correct(
    String id, {
    Money? amount,
    String? fromAccountId,
    String? toAccountId,
    LocalDate? date,
    Money? fee,
    String? feeAccountId,
    String? description,
  }) async {
    if (amount != null) _requirePositive(amount);
    if (fee != null) {
      requireSafeAmount(fee, 'the fee');
      if (fee.isNegative) {
        throw const LedgerRuleViolation(
            LedgerRule.invalid, 'a fee is zero or a positive magnitude');
      }
    }
    return _db.transaction(() async {
      final row = await _require(id);
      await requireNotForkLoser(_db, _table, id);
      final transfer = transferOf(row);
      final newId = Uuid.v7().toString();
      final (original, replacement) = guardDomain(
        transfer,
        () => transfer.correct(
          newId: newId,
          amount: amount,
          fromAccountId: fromAccountId,
          toAccountId: toAccountId,
          date: date,
          charges: fee,
          chargesAccountId: feeAccountId,
          description: description,
        ),
      );
      if (replacement.fromAccountId == replacement.toAccountId) {
        throw const LedgerRuleViolation(
            LedgerRule.invalid, 'a transfer needs two different accounts');
      }
      requireChange(replacement.amount != transfer.amount ||
          replacement.fromAccountId != transfer.fromAccountId ||
          replacement.toAccountId != transfer.toAccountId ||
          replacement.date != transfer.date ||
          replacement.charges != transfer.charges ||
          replacement.effectiveChargesAccountId !=
              transfer.effectiveChargesAccountId);
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.hasLiveReversal);
      await _requireAccounts([
        replacement.fromAccountId,
        replacement.toAccountId,
        if (replacement.effectiveChargesAccountId != null)
          replacement.effectiveChargesAccountId!,
      ], replacement.amount.currency);
      final fees = replacement.charges;
      if (fees != null && fees.currency != replacement.amount.currency) {
        throw const LedgerRuleViolation(LedgerRule.currencyMismatch,
            'the fee is in another currency than the transfer');
      }

      final stamp = _sync.stamp();
      await _insert(
        id: newId,
        from: replacement.fromAccountId,
        to: replacement.toAccountId,
        amount: replacement.amount,
        date: replacement.date,
        fee: fees,
        feeAccountId: replacement.chargesAccountId,
        description: replacement.description,
        supersedesId: id,
        reversesId: replacement.reversesId,
        stamp: stamp,
      );
      await (_db.update(_db.transfers)..where((t) => t.id.equals(original.id)))
          .write(
        TransfersCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          supersededById: Value(newId),
        ),
      );
      return Written((await find(newId))!, await _warnings(newId));
    });
  }

  /// Reverses [id] (a bounced transfer): the principal goes back. Refused when
  /// [id] is voided, corrected, itself a reversal, or already has a live
  /// reversal.
  Future<TransferRow> reverse(String id, {required LocalDate on}) async {
    return _db.transaction(() async {
      final row = await _require(id);
      await requireNotForkLoser(_db, _table, id);
      final transfer = transferOf(row);
      if (transfer.isReversal && !transfer.isVoided && !transfer.isSuperseded) {
        // The domain `Transfer.reverse` does not check this one; the entry
        // does, and the rule is the same (the type flip would be misread).
        throw LedgerRuleViolation(LedgerRule.reversalOfReversal,
            '$id is itself a reversal of ${row.reversesId}');
      }
      final newId = Uuid.v7().toString();
      final reversal =
          guardDomain(transfer, () => transfer.reverse(newId: newId, on: on));
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.alreadyReversed);
      await _insert(
        id: newId,
        from: reversal.fromAccountId,
        to: reversal.toAccountId,
        amount: reversal.amount,
        date: reversal.date,
        description: reversal.description,
        reversesId: id,
        stamp: _sync.stamp(),
      );
      return (await find(newId))!;
    });
  }

  Future<TransferRow> voidRecord(String id, {String? reason}) async {
    return _db.transaction(() async {
      final row = await _require(id);
      if (row.voidedAt != null) return row;
      await requireNotForkLoser(_db, _table, id);
      if (row.supersededById != null) {
        throw LedgerRuleViolation(LedgerRule.superseded,
            '$id was corrected by ${row.supersededById}; void that one');
      }
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.hasLiveReversal);
      final voided =
          transferOf(row).voidRecord(at: _sync.nowMillis, reason: reason);
      final stamp = _sync.stamp();
      await (_db.update(_db.transfers)..where((t) => t.id.equals(id))).write(
        TransfersCompanion(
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

  Future<TransferRow> unvoid(String id) async {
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
      transferOf(row).unvoid();
      final stamp = _sync.stamp();
      await (_db.update(_db.transfers)..where((t) => t.id.equals(id))).write(
        TransfersCompanion(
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

  /// The description is an annotation: changed in place on a current row.
  Future<TransferRow> updateDescription(String id, String? description) async {
    return _db.transaction(() async {
      final row = await _require(id);
      final dead = await effectiveSuperseders(_db, _table);
      if (row.supersededById != null ||
          row.voidedAt != null ||
          dead.containsKey(id)) {
        throw LedgerRuleViolation(LedgerRule.notCurrent,
            '$id is voided or was corrected; edit the current version');
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.transfers)..where((t) => t.id.equals(id))).write(
        TransfersCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          description: Value(description),
        ),
      );
      return (await find(id))!;
    });
  }

  // ── reads ────────────────────────────────────────────────────────────────

  Future<TransferRow?> find(String id) => _findAny(id);

  /// Rows that count, newest first.
  Future<List<TransferRow>> listLive({
    String? accountId,
    LocalDate? from,
    LocalDate? to,
  }) async {
    final q = _db.select(_db.transfers)
      ..where((t) =>
          t.deletedAt.isNull() &
          t.supersededById.isNull() &
          t.voidedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        (t) => OrderingTerm.desc(t.id),
      ]);
    if (accountId != null) {
      q.where((t) =>
          t.fromAccountId.equals(accountId) |
          t.toAccountId.equals(accountId) |
          t.feeAccountId.equals(accountId));
    }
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
        if (!dead.containsKey(r.id)) r,
    ];
  }

  Future<List<TransferRow>> audit() async {
    final rows = await (_db.select(_db.transfers)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.asc(t.date),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    final dead = await effectiveSuperseders(_db, _table);
    return [
      for (final r in rows)
        if (r.supersededById != null ||
            r.voidedAt != null ||
            dead.containsKey(r.id))
          r,
    ];
  }

  Future<TransferRow?> reversalOf(String id) async {
    final ids = await liveReversalIds(_db, _table, id);
    if (ids.isEmpty) return null;
    return _findAny((ids.toList()..sort()).first);
  }

  /// The accounts [id] would leave below zero, from the ledger as it stands.
  /// Data for a warning, never an error.
  Future<List<OverdrawWarning>> wouldOverdraw(String id) => _warnings(id);

  // ── internals ────────────────────────────────────────────────────────────

  Future<List<OverdrawWarning>> _warnings(String id) async {
    final row = await _findAny(id);
    if (row == null) return const [];
    final snapshot = await LedgerReadModel(_db).snapshot();
    final touched = {
      row.fromAccountId,
      if (row.feeMinor > 0) row.feeAccountId ?? row.fromAccountId,
    };
    return [
      for (final a in touched)
        if (snapshot.ledger.openingOf(a) != null &&
            snapshot.ledger.balanceOf(a).isNegative)
          OverdrawWarning(
              accountId: a, balanceAfter: snapshot.ledger.balanceOf(a)),
    ];
  }

  Future<TransferRow?> _findAny(String id) => (_db.select(_db.transfers)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  Future<TransferRow> _require(String id) async {
    final row = await _findAny(id);
    if (row == null) {
      throw LedgerRuleViolation(
          LedgerRule.notFound, 'transfer $id does not exist');
    }
    return row;
  }

  Future<void> _requireAccounts(Iterable<String> ids, Currency currency) async {
    for (final id in ids.toSet()) {
      final a = await (_db.select(_db.accounts)
            ..where((r) => r.id.equals(id) & r.deletedAt.isNull()))
          .getSingleOrNull();
      if (a == null) {
        throw LedgerRuleViolation(LedgerRule.unknownAccount,
            'account $id does not exist or is deleted');
      }
      if (a.currency != currency) {
        throw LedgerRuleViolation(
            LedgerRule.currencyMismatch,
            'account $id holds ${a.currency.code}, the transfer is in '
            '${currency.code}');
      }
    }
  }

  static void _requirePositive(Money amount) {
    requireSafeAmount(amount);
    if (!amount.isPositive) {
      throw const LedgerRuleViolation(
          LedgerRule.invalid, 'the amount is a positive magnitude');
    }
  }

  Future<void> _insert({
    required String id,
    required String from,
    required String to,
    required Money amount,
    required LocalDate date,
    required Stamp stamp,
    Money? fee,
    String? feeAccountId,
    String? description,
    String? supersedesId,
    String? reversesId,
  }) async {
    await _db.into(_db.transfers).insert(
          TransfersCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            fromAccountId: from,
            toAccountId: to,
            amountMinor: amount.minorUnits,
            currency: amount.currency,
            date: date,
            feeMinor: Value(fee?.minorUnits ?? 0),
            feeAccountId: Value(fee == null ? null : feeAccountId),
            description: Value(description),
            supersedesId: Value(supersedesId),
            reversesId: Value(reversesId),
          ),
        );
  }
}
