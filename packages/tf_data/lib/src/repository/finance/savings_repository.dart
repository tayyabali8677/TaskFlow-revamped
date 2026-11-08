/// Savings goals and their contributions (P6-T05).
///
/// A goal is Class 1; what is saved toward it is DERIVED (`SavingsProgress`:
/// the sum of its live contributions) and never stored.
///
/// **One row is the whole fact.** [contribute] and [withdraw] write ONE
/// `savings_contributions` row that is both the goal's progress and the
/// account's effect (the account balance is derived from the same ledger), so
/// there is no second write to forget. That is the fix for the old
/// `contributeToGoal` bug, where the account balance and the goal were two
/// stored numbers that drifted apart.
///
/// A contribution may name no account (money kept elsewhere, tracked only
/// against the goal). When it names one, the account must exist and share the
/// goal's currency. Spending an account below zero is allowed and returned as a
/// warning (D-15). Corrections, reversals and voids follow the same rules as
/// transactions (see `TransactionRepository`).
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

final class SavingsRepository {
  SavingsRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  static const _table = 'savings_contributions';

  // ── goals ────────────────────────────────────────────────────────────────

  Future<SavingsGoalRow> createGoal({
    required String name,
    required Money target,
    String? emoji,
    LocalDate? targetDate,
    int? position,
  }) async {
    _checkName(name);
    _requirePositive(target, 'the target');
    return _db.transaction(() async {
      final id = Uuid.v7().toString();
      final stamp = _sync.stamp();
      await _db.into(_db.savingsGoals).insert(
            SavingsGoalsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: name.trim(),
              targetMinor: target.minorUnits,
              currency: target.currency,
              emoji: Value(emoji),
              targetDate: Value(targetDate),
              position: Value(position ?? await _nextGoalPosition()),
            ),
          );
      return (await findGoal(id))!;
    });
  }

  Future<SavingsGoalRow?> findGoal(String id) => (_db.select(_db.savingsGoals)
        ..where((g) => g.id.equals(id) & g.deletedAt.isNull()))
      .getSingleOrNull();

  Future<List<SavingsGoalRow>> goals({bool includeArchived = true}) {
    final q = _db.select(_db.savingsGoals)
      ..where((g) => g.deletedAt.isNull())
      ..orderBy([
        (g) => OrderingTerm.asc(g.position),
        (g) => OrderingTerm.asc(g.id),
      ]);
    if (!includeArchived) q.where((g) => g.archived.equals(false));
    return q.get();
  }

  Stream<List<SavingsGoalRow>> watchGoals() => (_db.select(_db.savingsGoals)
        ..where((g) => g.deletedAt.isNull())
        ..orderBy([
          (g) => OrderingTerm.asc(g.position),
          (g) => OrderingTerm.asc(g.id),
        ]))
      .watch();

  /// Edits a goal. The currency cannot change once it has contributions: the
  /// stored amounts would be reinterpreted.
  Future<SavingsGoalRow> updateGoal(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> emoji = const Value.absent(),
    Money? target,
    Value<LocalDate?> targetDate = const Value.absent(),
    Value<bool> archived = const Value.absent(),
    Value<int> position = const Value.absent(),
  }) async {
    if (name.present) _checkName(name.value);
    if (target != null) _requirePositive(target, 'the target');
    if (position.present && position.value < 0) {
      throw ArgumentError.value(position.value, 'position', 'not negative');
    }
    return _db.transaction(() async {
      final goal = await _requireGoal(id);
      if (target != null && target.currency != goal.currency) {
        if (await _contributionCount(id) > 0) {
          throw const LedgerRuleViolation(LedgerRule.currencyMismatch,
              'the goal has contributions; its currency cannot change');
        }
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.savingsGoals)..where((g) => g.id.equals(id))).write(
        SavingsGoalsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name.present ? Value(name.value.trim()) : name,
          emoji: emoji,
          targetMinor:
              target == null ? const Value.absent() : Value(target.minorUnits),
          currency:
              target == null ? const Value.absent() : Value(target.currency),
          targetDate: targetDate,
          archived: archived,
          position: position,
        ),
      );
      return (await findGoal(id))!;
    });
  }

  /// Marks the goal achieved (a flag the person sets; reaching the target does
  /// not set it) or clears the flag.
  Future<SavingsGoalRow> markAchieved(String id, {bool achieved = true}) async {
    await _requireGoal(id);
    final stamp = _sync.stamp();
    await (_db.update(_db.savingsGoals)..where((g) => g.id.equals(id))).write(
      SavingsGoalsCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        achievedAt: Value(achieved ? _sync.nowMillis : null),
      ),
    );
    return (await findGoal(id))!;
  }

  /// Deletes a goal that has no contributions (refused otherwise: archive it).
  Future<SubtreeCounts> deleteGoal(String id) async {
    await _requireGoal(id);
    return _tombstones.softDelete('savings_goals', id);
  }

  Future<void> restoreGoal(String id, {required String expectedHlc}) =>
      _tombstones.restore('savings_goals', id, expectedHlc: expectedHlc);

  // ── contributions ────────────────────────────────────────────────────────

  /// Puts [amount] into the goal, out of [accountId] when given.
  Future<Written<SavingsContributionRow>> contribute(
    String goalId, {
    required Money amount,
    required LocalDate date,
    String? accountId,
    String? note,
  }) =>
      _add(
          goalId, ContributionKind.contribution, amount, date, accountId, note);

  /// Takes [amount] out of the goal, back into [accountId] when given.
  Future<Written<SavingsContributionRow>> withdraw(
    String goalId, {
    required Money amount,
    required LocalDate date,
    String? accountId,
    String? note,
  }) =>
      _add(goalId, ContributionKind.withdrawal, amount, date, accountId, note);

  Future<Written<SavingsContributionRow>> _add(
    String goalId,
    ContributionKind kind,
    Money amount,
    LocalDate date,
    String? accountId,
    String? note,
  ) async {
    _requirePositive(amount, 'the amount');
    return _db.transaction(() async {
      final goal = await _requireGoal(goalId);
      if (amount.currency != goal.currency) {
        throw LedgerRuleViolation(
            LedgerRule.currencyMismatch,
            'the goal is in ${goal.currency.code}, the amount in '
            '${amount.currency.code}');
      }
      if (accountId != null) await _requireAccount(accountId, goal.currency);
      final id = Uuid.v7().toString();
      await _insert(
        id: id,
        goalId: goalId,
        kind: kind,
        amount: amount,
        date: date,
        accountId: accountId,
        note: note,
        stamp: _sync.stamp(),
      );
      return Written((await findContribution(id))!, await _warnings(accountId));
    });
  }

  /// Corrects a contribution: writes the replacement, marks the original.
  Future<Written<SavingsContributionRow>> correct(
    String id, {
    Money? amount,
    ContributionKind? kind,
    String? accountId,
    bool clearAccount = false,
    LocalDate? date,
    String? note,
  }) async {
    if (amount != null) _requirePositive(amount, 'the amount');
    return _db.transaction(() async {
      final row = await _requireContribution(id);
      await requireNotForkLoser(_db, _table, id);
      final c = contributionOf(row);
      final newId = Uuid.v7().toString();
      final (original, replacement) = guardDomain(
        c,
        () => c.correct(
          newId: newId,
          amount: amount,
          kind: kind,
          accountId: accountId,
          clearAccount: clearAccount,
          date: date,
          note: note,
        ),
      );
      requireChange(replacement.amount != c.amount ||
          replacement.kind != c.kind ||
          replacement.accountId != c.accountId ||
          replacement.date != c.date);
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.hasLiveReversal);
      final goal = await _requireGoal(row.goalId);
      if (replacement.amount.currency != goal.currency) {
        throw const LedgerRuleViolation(LedgerRule.currencyMismatch,
            'the amount is not in the currency of the goal');
      }
      final acct = replacement.accountId;
      if (acct != null) await _requireAccount(acct, goal.currency);

      final stamp = _sync.stamp();
      await _insert(
        id: newId,
        goalId: row.goalId,
        kind: replacement.kind,
        amount: replacement.amount,
        date: replacement.date,
        accountId: acct,
        note: replacement.note,
        supersedesId: id,
        reversesId: replacement.reversesId,
        stamp: stamp,
      );
      await (_db.update(_db.savingsContributions)
            ..where((t) => t.id.equals(original.id)))
          .write(
        SavingsContributionsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          supersededById: Value(newId),
        ),
      );
      return Written((await findContribution(newId))!, await _warnings(acct));
    });
  }

  /// Reverses a contribution (the transfer bounced): a linked opposite row.
  Future<SavingsContributionRow> reverse(String id,
      {required LocalDate on}) async {
    return _db.transaction(() async {
      final row = await _requireContribution(id);
      await requireNotForkLoser(_db, _table, id);
      final c = contributionOf(row);
      if (c.isReversal && !c.isVoided && !c.isSuperseded) {
        throw LedgerRuleViolation(LedgerRule.reversalOfReversal,
            '$id is itself a reversal of ${row.reversesId}');
      }
      final newId = Uuid.v7().toString();
      final reversal = guardDomain(c, () => c.reverse(newId: newId, on: on));
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.alreadyReversed);
      await _insert(
        id: newId,
        goalId: reversal.goalId,
        kind: reversal.kind,
        amount: reversal.amount,
        date: reversal.date,
        accountId: reversal.accountId,
        note: reversal.note,
        reversesId: id,
        stamp: _sync.stamp(),
      );
      return (await findContribution(newId))!;
    });
  }

  Future<SavingsContributionRow> voidRecord(String id, {String? reason}) async {
    return _db.transaction(() async {
      final row = await _requireContribution(id);
      if (row.voidedAt != null) return row;
      await requireNotForkLoser(_db, _table, id);
      if (row.supersededById != null) {
        throw LedgerRuleViolation(LedgerRule.superseded,
            '$id was corrected by ${row.supersededById}; void that one');
      }
      await requireNoLiveReversal(_db, _table, id,
          rule: LedgerRule.hasLiveReversal);
      final voided =
          contributionOf(row).voidRecord(at: _sync.nowMillis, reason: reason);
      final stamp = _sync.stamp();
      await (_db.update(_db.savingsContributions)
            ..where((t) => t.id.equals(id)))
          .write(
        SavingsContributionsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          voidedAt: Value(voided.voidedAt),
          voidReason: Value(voided.voidReason),
        ),
      );
      return (await findContribution(id))!;
    });
  }

  Future<SavingsContributionRow> unvoid(String id) async {
    return _db.transaction(() async {
      final row = await _requireContribution(id);
      if (row.voidedAt == null) return row;
      final original = row.reversesId;
      if (original != null) {
        final target = await findContribution(original);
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
      contributionOf(row).unvoid();
      final stamp = _sync.stamp();
      await (_db.update(_db.savingsContributions)
            ..where((t) => t.id.equals(id)))
          .write(
        SavingsContributionsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          voidedAt: const Value(null),
          voidReason: const Value(null),
        ),
      );
      return (await findContribution(id))!;
    });
  }

  /// The note is an annotation: changed in place on a current row.
  Future<SavingsContributionRow> updateNote(String id, String? note) async {
    return _db.transaction(() async {
      final row = await _requireContribution(id);
      final dead = await effectiveSuperseders(_db, _table);
      if (row.supersededById != null ||
          row.voidedAt != null ||
          dead.containsKey(id)) {
        throw LedgerRuleViolation(LedgerRule.notCurrent,
            '$id is voided or was corrected; edit the current version');
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.savingsContributions)
            ..where((t) => t.id.equals(id)))
          .write(
        SavingsContributionsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          note: Value(note),
        ),
      );
      return (await findContribution(id))!;
    });
  }

  // ── reads ────────────────────────────────────────────────────────────────

  Future<SavingsContributionRow?> findContribution(String id) =>
      (_db.select(_db.savingsContributions)
            ..where((c) => c.id.equals(id) & c.deletedAt.isNull()))
          .getSingleOrNull();

  /// The contributions of [goalId] that count, newest first.
  Future<List<SavingsContributionRow>> contributions(String goalId) async {
    final rows = await (_db.select(_db.savingsContributions)
          ..where((c) =>
              c.goalId.equals(goalId) &
              c.deletedAt.isNull() &
              c.supersededById.isNull() &
              c.voidedAt.isNull())
          ..orderBy([
            (c) => OrderingTerm.desc(c.date),
            (c) => OrderingTerm.desc(c.id),
          ]))
        .get();
    final dead = await effectiveSuperseders(_db, _table);
    return [
      for (final r in rows)
        if (!dead.containsKey(r.id)) r,
    ];
  }

  /// Every row of [goalId] that does not count: the audit trail.
  Future<List<SavingsContributionRow>> audit(String goalId) async {
    final rows = await (_db.select(_db.savingsContributions)
          ..where((c) => c.goalId.equals(goalId) & c.deletedAt.isNull())
          ..orderBy([
            (c) => OrderingTerm.asc(c.date),
            (c) => OrderingTerm.asc(c.id),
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

  /// Saved, remaining, percent, required monthly rate and days left for a goal,
  /// derived from its live contributions.
  Future<SavingsProgress> progress(String goalId, LocalDate today) async {
    final goal = await _requireGoal(goalId);
    final rows = await (_db.select(_db.savingsContributions)
          ..where((c) => c.goalId.equals(goalId) & c.deletedAt.isNull()))
        .get();
    final dead = await effectiveSuperseders(_db, _table);
    return SavingsProgress.of(
      SavingsGoal(
        id: goal.id,
        name: goal.name,
        target: Money(goal.targetMinor, goal.currency),
        targetDate: goal.targetDate,
      ),
      [for (final r in rows) contributionOf(r, supersededBy: dead[r.id])],
      today,
    );
  }

  // ── internals ────────────────────────────────────────────────────────────

  Future<List<OverdrawWarning>> _warnings(String? accountId) async {
    if (accountId == null) return const [];
    final s = await LedgerReadModel(_db).snapshot();
    if (s.ledger.openingOf(accountId) == null) return const [];
    final b = s.ledger.balanceOf(accountId);
    return b.isNegative
        ? [OverdrawWarning(accountId: accountId, balanceAfter: b)]
        : const [];
  }

  Future<int> _contributionCount(String goalId) async {
    final r = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM savings_contributions WHERE goal_id = ? '
      'AND deleted_at IS NULL',
      variables: [Variable<String>(goalId)],
    ).getSingle();
    return r.read<int>('n');
  }

  Future<int> _nextGoalPosition() async {
    final r = await _db
        .customSelect(
          'SELECT COALESCE(MAX(position), -1) + 1 AS n FROM savings_goals '
          'WHERE deleted_at IS NULL',
        )
        .getSingle();
    return r.read<int>('n');
  }

  Future<SavingsGoalRow> _requireGoal(String id) async {
    final g = await findGoal(id);
    if (g == null) {
      throw LedgerRuleViolation(
          LedgerRule.unknownGoal, 'goal $id does not exist or is deleted');
    }
    return g;
  }

  Future<SavingsContributionRow> _requireContribution(String id) async {
    final c = await findContribution(id);
    if (c == null) {
      throw LedgerRuleViolation(
          LedgerRule.notFound, 'contribution $id does not exist');
    }
    return c;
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
          'account $accountId holds ${a.currency.code}, the goal is in '
          '${currency.code}');
    }
  }

  Future<void> _insert({
    required String id,
    required String goalId,
    required ContributionKind kind,
    required Money amount,
    required LocalDate date,
    required Stamp stamp,
    String? accountId,
    String? note,
    String? supersedesId,
    String? reversesId,
  }) async {
    await _db.into(_db.savingsContributions).insert(
          SavingsContributionsCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            goalId: goalId,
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

  static void _checkName(String name) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
  }

  static void _requirePositive(Money m, String what) {
    requireSafeAmount(m, what);
    if (!m.isPositive) {
      throw LedgerRuleViolation(
          LedgerRule.invalid, '$what must be a positive amount');
    }
  }
}
