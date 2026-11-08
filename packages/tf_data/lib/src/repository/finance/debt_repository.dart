/// Debts and their repayments (P6-T05).
///
/// A debt is Class 1; what is still owed is DERIVED (`DebtPosition`: the
/// original minus the live repayments, never negative) and never stored.
/// Creating a debt moves no account; only a repayment that names one does
/// (lent: money in, borrowed: money out).
///
/// **A repayment needs its debt.** [addRepayment] refuses a missing or deleted
/// debt, and the database column is NOT NULL: a repayment without its debt has
/// no direction, so it could not be counted. A repayment larger than what is
/// left is refused with [OverpaymentException] unless the caller says
/// `allowOverpayment`, in which case it is stored with an `overpayment` note and
/// every read still shows the remaining amount as zero, with the overpayment
/// flagged by `DebtPosition`.
///
/// Corrections, reversals and voids follow the transaction rules. A reversed
/// repayment (a payment that bounced) restores the remaining amount.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../database.dart';
import '../sync_context.dart';
import '../tombstones.dart';
import 'ledger_guards.dart';
import 'ledger_read_model.dart';
import 'ledger_rows.dart';
import 'ledger_rule.dart';

final class DebtRepository {
  DebtRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  static const _table = 'debt_repayments';

  // ── debts ────────────────────────────────────────────────────────────────

  Future<DebtRow> create({
    required DebtDirection direction,
    required Money original,
    required LocalDate date,
    String? person,
    String? description,
  }) async {
    requireSafeAmount(original, 'the original amount');
    if (!original.isPositive) {
      throw const LedgerRuleViolation(
          LedgerRule.invalid, 'the original amount must be positive');
    }
    return _db.transaction(() async {
      final id = Uuid.v7().toString();
      final stamp = _sync.stamp();
      await _db.into(_db.debts).insert(
            DebtsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              direction: direction.dbValue,
              originalMinor: original.minorUnits,
              currency: original.currency,
              date: date,
              person: Value(person),
              description: Value(description),
            ),
          );
      return (await find(id))!;
    });
  }

  Future<DebtRow?> find(String id) => (_db.select(_db.debts)
        ..where((d) => d.id.equals(id) & d.deletedAt.isNull()))
      .getSingleOrNull();

  Future<List<DebtRow>> list() => (_db.select(_db.debts)
        ..where((d) => d.deletedAt.isNull())
        ..orderBy([
          (d) => OrderingTerm.desc(d.date),
          (d) => OrderingTerm.asc(d.id),
        ]))
      .get();

  Stream<List<DebtRow>> watchAll() => (_db.select(_db.debts)
        ..where((d) => d.deletedAt.isNull())
        ..orderBy([
          (d) => OrderingTerm.desc(d.date),
          (d) => OrderingTerm.asc(d.id),
        ]))
      .watch();

  /// Edits a debt. The original amount cannot drop below what was already paid
  /// (that would manufacture an overpayment by editing), and the currency and
  /// direction are fixed once it has repayments.
  Future<DebtRow> update(
    String id, {
    Value<String?> person = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<LocalDate> date = const Value.absent(),
    Money? original,
  }) async {
    return _db.transaction(() async {
      final debt = await _require(id);
      if (original != null) {
        requireSafeAmount(original, 'the original amount');
        if (!original.isPositive) {
          throw const LedgerRuleViolation(
              LedgerRule.invalid, 'the original amount must be positive');
        }
        if (original.currency != debt.currency) {
          throw const LedgerRuleViolation(LedgerRule.currencyMismatch,
              'the currency of a debt cannot change');
        }
        final pos = await position(id);
        if (original < pos.paid) {
          throw OverpaymentException(
            debtId: id,
            remaining: pos.remaining,
            overpaidBy: pos.paid - original,
          );
        }
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.debts)..where((d) => d.id.equals(id))).write(
        DebtsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          person: person,
          description: description,
          date: date,
          originalMinor: original == null
              ? const Value.absent()
              : Value(original.minorUnits),
        ),
      );
      return (await find(id))!;
    });
  }

  /// Marks the debt settled (a flag the person sets) or clears it.
  Future<DebtRow> settle(String id, {bool settled = true}) async {
    await _require(id);
    final stamp = _sync.stamp();
    await (_db.update(_db.debts)..where((d) => d.id.equals(id))).write(
      DebtsCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        settledAt: Value(settled ? _sync.nowMillis : null),
      ),
    );
    return (await find(id))!;
  }

  /// Deletes a debt that has no repayments (refused otherwise).
  Future<SubtreeCounts> delete(String id) async {
    await _require(id);
    return _tombstones.softDelete('debts', id);
  }

  Future<void> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('debts', id, expectedHlc: expectedHlc);

  // ── repayments ───────────────────────────────────────────────────────────

  /// Records a payment of [amount] against [debtId], moving [accountId] when
  /// given.
  Future<Written<DebtRepaymentRow>> addRepayment(
    String debtId, {
    required Money amount,
    required LocalDate date,
    String? accountId,
    String? note,
    bool allowOverpayment = false,
  }) async {
    requireSafeAmount(amount);
    if (!amount.isPositive) {
      throw const LedgerRuleViolation(
          LedgerRule.invalid, 'the amount must be positive');
    }
    return _db.transaction(() async {
      final debt = await _requireDebtForRepayment(debtId);
      if (amount.currency != debt.currency) {
        throw LedgerRuleViolation(
            LedgerRule.currencyMismatch,
            'the debt is in ${debt.currency.code}, the amount in '
            '${amount.currency.code}');
      }
      if (accountId != null) await _requireAccount(accountId, debt.currency);
      final pos = await position(debtId);
      final check = pos.check(amount);
      var stored = note;
      if (!check.fits) {
        if (!allowOverpayment) {
          throw OverpaymentException(
              debtId: debtId,
              remaining: pos.remaining,
              overpaidBy: check.overpaidBy);
        }
        stored = _flag(note, check.overpaidBy);
      }
      final id = Uuid.v7().toString();
      await _insert(
        id: id,
        debtId: debtId,
        kind: RepaymentKind.payment,
        amount: amount,
        date: date,
        accountId: accountId,
        note: stored,
        stamp: _sync.stamp(),
      );
      return Written((await findRepayment(id))!, await _warnings(accountId));
    });
  }

  /// Corrects a repayment: the replacement counts instead of the original. The
  /// result may not overpay the debt unless [allowOverpayment].
  Future<Written<DebtRepaymentRow>> correct(
    String id, {
    Money? amount,
    String? accountId,
    bool clearAccount = false,
    LocalDate? date,
    String? note,
    bool allowOverpayment = false,
  }) async {
    if (amount != null) requireSafeAmount(amount);
    if (amount != null && !amount.isPositive) {
      throw const LedgerRuleViolation(
          LedgerRule.invalid, 'the amount must be positive');
    }
    return _db.transaction(() async {
      final row = await _requireRepayment(id);
      await requireNotForkLoser(_db, _table, id);
      final r = repaymentOf(row);
      final newId = Uuid.v7().toString();
      final (original, replacement) = guardDomain(
        r,
        () => r.correct(
          newId: newId,
          amount: amount,
          accountId: accountId,
          clearAccount: clearAccount,
          date: date,
          note: note,
        ),
      );
      requireChange(replacement.amount != r.amount ||
          replacement.accountId != r.accountId ||
          replacement.date != r.date);
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.hasLiveReversal);
      final debt = await _requireDebtForRepayment(row.debtId);
      if (replacement.amount.currency != debt.currency) {
        throw const LedgerRuleViolation(LedgerRule.currencyMismatch,
            'the amount is not in the currency of the debt');
      }
      final acct = replacement.accountId;
      if (acct != null) await _requireAccount(acct, debt.currency);

      // The position as it would be after the swap.
      final others = [
        for (final x in await _repaymentsOf(row.debtId))
          if (x.id != id) x,
      ];
      final after = DebtPosition.of(debtOf(debt), [...others, replacement]);
      var stored = replacement.note;
      if (after.hasOverpayment) {
        if (!allowOverpayment && replacement.paidEffect.isPositive) {
          throw OverpaymentException(
              debtId: row.debtId,
              remaining: DebtPosition.of(debtOf(debt), others).remaining,
              overpaidBy: after.overpayment);
        }
        stored = _flag(stored, after.overpayment);
      }

      final stamp = _sync.stamp();
      await _insert(
        id: newId,
        debtId: row.debtId,
        kind: replacement.kind,
        amount: replacement.amount,
        date: replacement.date,
        accountId: acct,
        note: stored,
        supersedesId: id,
        reversesId: replacement.reversesId,
        stamp: stamp,
      );
      await (_db.update(_db.debtRepayments)
            ..where((t) => t.id.equals(original.id)))
          .write(
        DebtRepaymentsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          supersededById: Value(newId),
        ),
      );
      return Written((await findRepayment(newId))!, await _warnings(acct));
    });
  }

  /// Reverses a repayment (the payment bounced): the remaining amount comes
  /// back. A linked opposite row; both stay visible.
  Future<DebtRepaymentRow> reverse(String id, {required LocalDate on}) async {
    return _db.transaction(() async {
      final row = await _requireRepayment(id);
      await requireNotForkLoser(_db, _table, id);
      final r = repaymentOf(row);
      if (r.isReversal && !r.isVoided && !r.isSuperseded) {
        throw LedgerRuleViolation(LedgerRule.reversalOfReversal,
            '$id is itself a reversal of ${row.reversesId}');
      }
      final newId = Uuid.v7().toString();
      final reversal = guardDomain(r, () => r.reverse(newId: newId, on: on));
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.alreadyReversed);
      await _insert(
        id: newId,
        debtId: reversal.debtId,
        kind: reversal.kind,
        amount: reversal.amount,
        date: reversal.date,
        accountId: reversal.accountId,
        note: reversal.note,
        reversesId: id,
        stamp: _sync.stamp(),
      );
      return (await findRepayment(newId))!;
    });
  }

  Future<DebtRepaymentRow> voidRecord(String id, {String? reason}) async {
    return _db.transaction(() async {
      final row = await _requireRepayment(id);
      if (row.voidedAt != null) return row;
      await requireNotForkLoser(_db, _table, id);
      if (row.supersededById != null) {
        throw LedgerRuleViolation(LedgerRule.superseded,
            '$id was corrected by ${row.supersededById}; void that one');
      }
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.hasLiveReversal);
      final voided =
          repaymentOf(row).voidRecord(at: _sync.nowMillis, reason: reason);
      final stamp = _sync.stamp();
      await (_db.update(_db.debtRepayments)..where((t) => t.id.equals(id)))
          .write(
        DebtRepaymentsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          voidedAt: Value(voided.voidedAt),
          voidReason: Value(voided.voidReason),
        ),
      );
      return (await findRepayment(id))!;
    });
  }

  /// Un-voids a repayment voided by mistake. Refused when it would overpay the
  /// debt (unless [allowOverpayment]) or, for a reversal, count against a
  /// voided original or beside another live reversal.
  Future<DebtRepaymentRow> unvoid(String id,
      {bool allowOverpayment = false}) async {
    return _db.transaction(() async {
      final row = await _requireRepayment(id);
      if (row.voidedAt == null) return row;
      final original = row.reversesId;
      if (original != null) {
        final target = await findRepayment(original);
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
      final back = repaymentOf(row).unvoid();
      final debt = await _requireDebtForRepayment(row.debtId);
      final after = DebtPosition.of(
          debtOf(debt), [...await _repaymentsOf(row.debtId), back]);
      if (after.hasOverpayment &&
          !allowOverpayment &&
          back.paidEffect.isPositive) {
        throw OverpaymentException(
            debtId: row.debtId,
            remaining: (await position(row.debtId)).remaining,
            overpaidBy: after.overpayment);
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.debtRepayments)..where((t) => t.id.equals(id)))
          .write(
        DebtRepaymentsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          voidedAt: const Value(null),
          voidReason: const Value(null),
        ),
      );
      return (await findRepayment(id))!;
    });
  }

  Future<DebtRepaymentRow> updateNote(String id, String? note) async {
    return _db.transaction(() async {
      final row = await _requireRepayment(id);
      final dead = await effectiveSuperseders(_db, _table);
      if (row.supersededById != null ||
          row.voidedAt != null ||
          dead.containsKey(id)) {
        throw LedgerRuleViolation(LedgerRule.notCurrent,
            '$id is voided or was corrected; edit the current version');
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.debtRepayments)..where((t) => t.id.equals(id)))
          .write(
        DebtRepaymentsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          note: Value(note),
        ),
      );
      return (await findRepayment(id))!;
    });
  }

  // ── reads ────────────────────────────────────────────────────────────────

  Future<DebtRepaymentRow?> findRepayment(String id) =>
      (_db.select(_db.debtRepayments)
            ..where((r) => r.id.equals(id) & r.deletedAt.isNull()))
          .getSingleOrNull();

  /// The repayments of [debtId] that count, newest first.
  Future<List<DebtRepaymentRow>> repayments(String debtId) async {
    final rows = await (_db.select(_db.debtRepayments)
          ..where((r) =>
              r.debtId.equals(debtId) &
              r.deletedAt.isNull() &
              r.supersededById.isNull() &
              r.voidedAt.isNull())
          ..orderBy([
            (r) => OrderingTerm.desc(r.date),
            (r) => OrderingTerm.desc(r.id),
          ]))
        .get();
    final dead = await effectiveSuperseders(_db, _table);
    return [
      for (final r in rows)
        if (!dead.containsKey(r.id)) r,
    ];
  }

  Future<List<DebtRepaymentRow>> audit(String debtId) async {
    final rows = await (_db.select(_db.debtRepayments)
          ..where((r) => r.debtId.equals(debtId) & r.deletedAt.isNull())
          ..orderBy([
            (r) => OrderingTerm.asc(r.date),
            (r) => OrderingTerm.asc(r.id),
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

  /// Paid, remaining (never negative), overpayment and timeline of one debt.
  Future<DebtPosition> position(String debtId) async {
    final debt = await _require(debtId);
    return DebtPosition.of(debtOf(debt), await _repaymentsOf(debtId));
  }

  /// The position of every debt.
  Future<List<DebtPosition>> positions() async {
    final out = <DebtPosition>[];
    for (final d in await list()) {
      out.add(DebtPosition.of(debtOf(d), await _repaymentsOf(d.id)));
    }
    return out;
  }

  /// Owed to me / owed by me, per currency (never mixed).
  Future<Map<Currency, DebtTotals>> totals() async =>
      DebtTotals.byCurrency(await positions());

  // ── internals ────────────────────────────────────────────────────────────

  Future<List<DebtRepayment>> _repaymentsOf(String debtId) async {
    final rows = await (_db.select(_db.debtRepayments)
          ..where((r) => r.debtId.equals(debtId) & r.deletedAt.isNull()))
        .get();
    final dead = await effectiveSuperseders(_db, _table);
    return [for (final r in rows) repaymentOf(r, supersededBy: dead[r.id])];
  }

  Future<List<OverdrawWarning>> _warnings(String? accountId) async {
    if (accountId == null) return const [];
    final s = await LedgerReadModel(_db).snapshot();
    if (s.ledger.openingOf(accountId) == null) return const [];
    final b = s.ledger.balanceOf(accountId);
    return b.isNegative
        ? [OverdrawWarning(accountId: accountId, balanceAfter: b)]
        : const [];
  }

  static String _flag(String? note, Money over) {
    final flag = 'overpayment: ${over.format()} more than was owed';
    return note == null || note.trim().isEmpty ? flag : '$flag. $note';
  }

  Future<DebtRow> _require(String id) async {
    final d = await find(id);
    if (d == null) {
      throw LedgerRuleViolation(
          LedgerRule.unknownDebt, 'debt $id does not exist or is deleted');
    }
    return d;
  }

  /// A repayment cannot exist without its debt: this is the one place that says
  /// so.
  Future<DebtRow> _requireDebtForRepayment(String debtId) async {
    final d = await find(debtId);
    if (d == null) {
      throw LedgerRuleViolation(
          LedgerRule.unknownDebt,
          'a repayment needs its debt: $debtId does not exist or is deleted, '
          'so the direction of the money is unknown');
    }
    return d;
  }

  Future<DebtRepaymentRow> _requireRepayment(String id) async {
    final r = await findRepayment(id);
    if (r == null) {
      throw LedgerRuleViolation(
          LedgerRule.notFound, 'repayment $id does not exist');
    }
    return r;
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
          'account $accountId holds ${a.currency.code}, the debt is in '
          '${currency.code}');
    }
  }

  Future<void> _insert({
    required String id,
    required String debtId,
    required RepaymentKind kind,
    required Money amount,
    required LocalDate date,
    required Stamp stamp,
    String? accountId,
    String? note,
    String? supersedesId,
    String? reversesId,
  }) async {
    await _db.into(_db.debtRepayments).insert(
          DebtRepaymentsCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            debtId: debtId,
            kind: kind.dbValue,
            amountMinor: amount.minorUnits,
            currency: amount.currency,
            date: date,
            accountId: Value(accountId),
            note: Value(note),
            supersedesId: Value(supersedesId),
            reversesId: Value(reversesId),
          ),
        );
  }
}
