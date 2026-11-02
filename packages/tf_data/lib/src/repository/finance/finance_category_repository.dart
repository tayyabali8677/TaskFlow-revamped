/// Finance categories (P6-T04). Class 1.
///
/// A category is classification, not a money fact: renaming or recolouring one
/// is an ordinary edit, and recategorising records is a bulk annotation
/// (`TransactionRepository.bulkRecategorise`). Deleting one that any
/// transaction names is refused by the registry's restrict edge; its budgets
/// go with it when it has no transactions.
///
/// The defaults are rows with deterministic ids (`builtinFinanceCategoryId`),
/// so every device that seeds them writes the same rows and the merge is the
/// identity. A default that was deleted is not seeded again.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../database.dart';
import '../sync_context.dart';
import '../tombstones.dart';
import 'finance_ids.dart';
import 'ledger_rule.dart';

/// The names and order of the built-in categories. Frozen once shipped: the
/// (kind, name) pair is the id.
const List<({String name, String kind, String icon})> builtinFinanceCategories =
    [
  (name: 'Groceries', kind: 'expense', icon: 'shopping_basket'),
  (name: 'Food and dining', kind: 'expense', icon: 'restaurant'),
  (name: 'Transport', kind: 'expense', icon: 'directions_bus'),
  (name: 'Bills and utilities', kind: 'expense', icon: 'receipt_long'),
  (name: 'Rent', kind: 'expense', icon: 'home'),
  (name: 'Health', kind: 'expense', icon: 'health_and_safety'),
  (name: 'Education', kind: 'expense', icon: 'school'),
  (name: 'Shopping', kind: 'expense', icon: 'shopping_bag'),
  (name: 'Entertainment', kind: 'expense', icon: 'movie'),
  (name: 'Travel', kind: 'expense', icon: 'flight'),
  (name: 'Gifts and donations', kind: 'expense', icon: 'card_giftcard'),
  (name: 'Other', kind: 'expense', icon: 'more_horiz'),
  (name: 'Salary', kind: 'income', icon: 'payments'),
  (name: 'Business', kind: 'income', icon: 'storefront'),
  (name: 'Gifts', kind: 'income', icon: 'redeem'),
  (name: 'Investments', kind: 'income', icon: 'trending_up'),
  (name: 'Other', kind: 'income', icon: 'more_horiz'),
];

final class FinanceCategoryRepository {
  FinanceCategoryRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  static const kinds = {'income', 'expense'};

  Future<FinanceCategoryRow> create({
    required String name,
    required String kind,
    String? colour,
    String? icon,
  }) async {
    _check(name, kind);
    final stamp = _sync.stamp();
    final id = Uuid.v7().toString();
    await _db.transaction(() async {
      await _requireNameFree(name, kind);
      await _db.into(_db.financeCategories).insert(
            FinanceCategoriesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: name.trim(),
              kind: kind,
              colour: Value(colour),
              icon: Value(icon),
              position: Value(await _nextPosition(kind)),
            ),
          );
    });
    return (await find(id))!;
  }

  Future<FinanceCategoryRow?> find(String id) =>
      (_db.select(_db.financeCategories)
            ..where((c) => c.id.equals(id) & c.deletedAt.isNull()))
          .getSingleOrNull();

  Future<List<FinanceCategoryRow>> list({String? kind}) {
    final q = _db.select(_db.financeCategories)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([
        (c) => OrderingTerm.asc(c.kind),
        (c) => OrderingTerm.asc(c.position),
        (c) => OrderingTerm.asc(c.id),
      ]);
    if (kind != null) q.where((c) => c.kind.equals(kind));
    return q.get();
  }

  Stream<List<FinanceCategoryRow>> watchAll() {
    final q = _db.select(_db.financeCategories)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([
        (c) => OrderingTerm.asc(c.kind),
        (c) => OrderingTerm.asc(c.position),
        (c) => OrderingTerm.asc(c.id),
      ]);
    return q.watch();
  }

  Future<FinanceCategoryRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<int> position = const Value.absent(),
  }) async {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw LedgerRuleViolation(LedgerRule.unknownCategory,
            'category $id does not exist or is deleted');
      }
      if (name.present) {
        _check(name.value, existing.kind);
        if (name.value.trim() != existing.name) {
          await _requireNameFree(name.value, existing.kind);
        }
      }
      if (position.present && position.value < 0) {
        throw ArgumentError.value(position.value, 'position', 'not negative');
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.financeCategories)..where((c) => c.id.equals(id)))
          .write(
        FinanceCategoriesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name.present ? Value(name.value.trim()) : name,
          colour: colour,
          icon: icon,
          position: position,
        ),
      );
      return (await find(id))!;
    });
  }

  /// Deletes a category no transaction names (and its budgets). Throws
  /// [DeleteRestrictedException] when transactions still use it.
  Future<SubtreeCounts> delete(String id) => _tombstones.softDelete(
        'finance_categories',
        id,
      );

  Future<void> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('finance_categories', id, expectedHlc: expectedHlc);

  /// Writes the built-in categories that do not exist yet (deleted ones
  /// included: a default the person removed stays removed). Idempotent.
  /// Returns how many rows it wrote.
  Future<int> ensureDefaults() async {
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      var written = 0;
      final order = <String, int>{};
      for (final c in builtinFinanceCategories) {
        final id = builtinFinanceCategoryId(c.name, c.kind);
        final exists = await (_db.select(_db.financeCategories)
              ..where((r) => r.id.equals(id)))
            .getSingleOrNull();
        order[c.kind] = (order[c.kind] ?? 0) + 1;
        if (exists != null) continue;
        await _db.into(_db.financeCategories).insert(
              FinanceCategoriesCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                name: c.name,
                kind: c.kind,
                icon: Value(c.icon),
                position: Value(order[c.kind]! - 1),
              ),
            );
        written++;
      }
      return written;
    });
  }

  Future<int> _nextPosition(String kind) async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS n FROM finance_categories '
      'WHERE kind = ? AND deleted_at IS NULL',
      variables: [Variable<String>(kind)],
    ).getSingle();
    return row.read<int>('n');
  }

  Future<void> _requireNameFree(String name, String kind) async {
    final clash = await (_db.select(_db.financeCategories)
          ..where((c) =>
              c.kind.equals(kind) &
              c.name.lower().equals(name.trim().toLowerCase()) &
              c.deletedAt.isNull()))
        .get();
    if (clash.isNotEmpty) {
      throw ArgumentError.value(
          name, 'name', 'a $kind category with this name already exists');
    }
  }

  static void _check(String name, String kind) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
    if (!kinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'one of $kinds');
    }
  }
}
