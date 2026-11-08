/// Accounts (P6-T04).
///
/// An account is Class 1 (per-field last-writer-wins). Its balance is NOT a
/// column: `opening_balance_minor` is what it held before any recorded record,
/// and the balance is derived by `LedgerReadModel`.
///
/// **Deleting.** An account that any ledger row names (live, voided or
/// superseded) cannot be deleted: the registry's restrict edges refuse it
/// (`DeleteRestrictedException`), because the money really moved and the audit
/// rows must still resolve their account. Such an account is archived instead.
/// An account with no rows at all can be deleted (and undone).
///
/// **The opening balance and the currency are facts about the past.** Both can
/// be set freely while the account has no ledger rows (the setup mistake), and
/// both are locked once it has any: changing the currency would silently
/// reinterpret every stored amount, and changing the opening balance would
/// silently move every later balance. To adjust a balance afterwards, record an
/// adjustment transaction (`TransactionRepository.createAdjustment`), which is
/// a visible, dated, correctable fact.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../database.dart';
import '../sync_context.dart';
import '../tombstones.dart';
import 'ledger_rule.dart';

final class AccountRepository {
  AccountRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  static const kinds = {'cash', 'bank', 'card', 'wallet'};

  Future<AccountRow> create({
    required String name,
    required String kind,
    required Money openingBalance,
    String? icon,
    String? colour,
    int? position,
  }) async {
    _checkName(name);
    if (!kinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'one of $kinds');
    }
    requireSafeAmount(openingBalance, 'the opening balance');
    final stamp = _sync.stamp();
    final id = Uuid.v7().toString();
    await _db.transaction(() async {
      final next = position ?? await _nextPosition();
      await _db.into(_db.accounts).insert(
            AccountsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: name.trim(),
              kind: kind,
              currency: openingBalance.currency,
              openingBalanceMinor: openingBalance.minorUnits,
              icon: Value(icon),
              colour: Value(colour),
              position: Value(next),
            ),
          );
    });
    return (await find(id))!;
  }

  Future<AccountRow?> find(String id) => (_db.select(_db.accounts)
        ..where((a) => a.id.equals(id) & a.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live accounts by position. Archived ones are included (a visibility flag
  /// the caller filters on).
  Future<List<AccountRow>> list({bool includeArchived = true}) {
    final q = _db.select(_db.accounts)
      ..where((a) => a.deletedAt.isNull())
      ..orderBy([
        (a) => OrderingTerm.asc(a.position),
        (a) => OrderingTerm.asc(a.id),
      ]);
    if (!includeArchived) q.where((a) => a.archived.equals(false));
    return q.get();
  }

  Stream<List<AccountRow>> watchAll() {
    final q = _db.select(_db.accounts)
      ..where((a) => a.deletedAt.isNull())
      ..orderBy([
        (a) => OrderingTerm.asc(a.position),
        (a) => OrderingTerm.asc(a.id),
      ]);
    return q.watch();
  }

  Future<AccountRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String> kind = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<int> position = const Value.absent(),
    Value<bool> archived = const Value.absent(),
  }) async {
    if (name.present) _checkName(name.value);
    if (kind.present && !kinds.contains(kind.value)) {
      throw ArgumentError.value(kind.value, 'kind', 'one of $kinds');
    }
    if (position.present && position.value < 0) {
      throw ArgumentError.value(position.value, 'position', 'not negative');
    }
    await _requireLive(id);
    final stamp = _sync.stamp();
    await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
      AccountsCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        name: name.present ? Value(name.value.trim()) : name,
        kind: kind,
        icon: icon,
        colour: colour,
        position: position,
        archived: archived,
      ),
    );
    return (await find(id))!;
  }

  /// Sets what the account held before any record. Only while the account has
  /// no ledger rows; afterwards throws [LedgerRule.accountInUse] (record an
  /// adjustment instead).
  Future<AccountRow> setOpeningBalance(String id, Money opening) async {
    requireSafeAmount(opening, 'the opening balance');
    return _db.transaction(() async {
      final account = await _requireLive(id);
      if (opening.currency != account.currency) {
        throw const LedgerRuleViolation(
          LedgerRule.currencyMismatch,
          'the opening balance must be in the currency of the account',
        );
      }
      if (await rowCount(id) > 0) {
        throw const LedgerRuleViolation(
          LedgerRule.accountInUse,
          'the account has ledger rows, so its opening balance is a fact; '
          'record an adjustment transaction instead',
        );
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          openingBalanceMinor: Value(opening.minorUnits),
        ),
      );
      return (await find(id))!;
    });
  }

  /// Changes the currency. Only while the account has no ledger rows.
  Future<AccountRow> setCurrency(String id, Currency currency) async {
    return _db.transaction(() async {
      await _requireLive(id);
      if (await rowCount(id) > 0) {
        throw const LedgerRuleViolation(
          LedgerRule.accountInUse,
          'the account has ledger rows; changing its currency would '
          'reinterpret every stored amount',
        );
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          currency: Value(currency),
        ),
      );
      return (await find(id))!;
    });
  }

  /// How many ledger rows of any state name [id] (the number the delete
  /// refusal and the setup locks use).
  Future<int> rowCount(String id) async {
    final row = await _db.customSelect(
      'SELECT '
      '(SELECT COUNT(*) FROM transactions WHERE account_id = ?1 '
      'AND deleted_at IS NULL) + '
      '(SELECT COUNT(*) FROM transfers WHERE deleted_at IS NULL AND '
      '(from_account_id = ?1 OR to_account_id = ?1 OR fee_account_id = ?1)) + '
      '(SELECT COUNT(*) FROM savings_contributions WHERE account_id = ?1 '
      'AND deleted_at IS NULL) + '
      '(SELECT COUNT(*) FROM debt_repayments WHERE account_id = ?1 '
      'AND deleted_at IS NULL) AS n',
      variables: [Variable<String>(id)],
    ).getSingle();
    return row.read<int>('n');
  }

  /// Deletes (tombstones) an account that no ledger row names. Throws
  /// [DeleteRestrictedException] otherwise: archive it instead.
  Future<SubtreeCounts> delete(String id) async {
    await _requireLive(id);
    return _tombstones.softDelete('accounts', id);
  }

  /// Undoes [delete]. [expectedHlc] is `SubtreeCounts.deleteHlc`.
  Future<void> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('accounts', id, expectedHlc: expectedHlc);

  Future<void> archive(String id) => update(id, archived: const Value(true));
  Future<void> unarchive(String id) => update(id, archived: const Value(false));

  Future<int> _nextPosition() async {
    final row = await _db
        .customSelect(
          'SELECT COALESCE(MAX(position), -1) + 1 AS n FROM accounts '
          'WHERE deleted_at IS NULL',
        )
        .getSingle();
    return row.read<int>('n');
  }

  Future<AccountRow> _requireLive(String id) async {
    final a = await find(id);
    if (a == null) {
      throw LedgerRuleViolation(LedgerRule.unknownAccount,
          'account $id does not exist or is deleted');
    }
    return a;
  }

  static void _checkName(String name) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
  }
}
