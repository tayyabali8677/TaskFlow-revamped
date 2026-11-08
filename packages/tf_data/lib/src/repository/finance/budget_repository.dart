/// Budgets (P6-T05): a spending limit for one category in one month. Class 1.
///
/// The id is `budgetId(category, month)`, so two devices that set the limit
/// for the same category and month write the same row and merge per field (the
/// later edit of the limit wins; the threshold merges independently).
/// "Remove" tombstones the row and setting the limit again revives it.
///
/// What has been SPENT is never stored: it is the sum of the live expenses of
/// the category in the month (`BudgetStatus`, over the `Ledger`). A month with
/// no row inherits the most recent earlier one (`BudgetResolver`, D-13); the
/// inheritance is derived, so [copyForward] exists for the person who wants a
/// real row.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../database.dart';
import '../sync_context.dart';
import '../tombstones.dart';
import 'ledger_rule.dart';

/// A stored budget as the domain resolver reads it.
BudgetRow budgetRowOf(BudgetLimitRow r) => BudgetRow(
      id: r.id,
      categoryId: r.categoryId,
      month: LocalMonth.parse(r.periodMonth),
      limit: Money(r.limitMinor, r.currency),
      thresholdPercent: r.alertThresholdPct,
    );

final class BudgetRepository {
  BudgetRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Sets (or revives and changes) the limit of [categoryId] for [month].
  Future<BudgetLimitRow> setLimit({
    required String categoryId,
    required LocalMonth month,
    required Money limit,
    int? thresholdPercent,
  }) async {
    _check(limit, thresholdPercent);
    return _db.transaction(() async {
      await _requireCategory(categoryId);
      final id = budgetId(categoryId, month.toString()).toString();
      final existing = await (_db.select(_db.budgets)
            ..where((b) => b.id.equals(id)))
          .getSingleOrNull();
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.budgets).insert(
              BudgetsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                categoryId: categoryId,
                periodMonth: month.toString(),
                limitMinor: limit.minorUnits,
                currency: limit.currency,
                alertThresholdPct:
                    Value(thresholdPercent ?? defaultBudgetThresholdPercent),
              ),
            );
      } else {
        await (_db.update(_db.budgets)..where((b) => b.id.equals(id))).write(
          BudgetsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            limitMinor: Value(limit.minorUnits),
            currency: Value(limit.currency),
            alertThresholdPct: thresholdPercent == null
                ? const Value.absent()
                : Value(thresholdPercent),
            deletedAt: const Value(null),
          ),
        );
      }
      return (await find(categoryId, month))!;
    });
  }

  /// Removes the row of [categoryId] for [month] (a later month then inherits
  /// the previous one again). Idempotent.
  Future<void> remove(String categoryId, LocalMonth month) async {
    final row = await find(categoryId, month);
    if (row == null) return;
    await _tombstones.softDelete('budgets', row.id);
  }

  /// Copies every live budget of [from] into [to] for the categories that have
  /// no live row there yet, in one transaction with one clock reading. A
  /// removed row of [to] is revived. Returns how many rows it wrote.
  Future<int> copyForward(LocalMonth from, LocalMonth to) async {
    if (from == to) {
      throw ArgumentError.value(to, 'to', 'the same month as from');
    }
    return _db.transaction(() async {
      final source = await forMonth(from);
      final stamp = _sync.stamp();
      var written = 0;
      for (final s in source) {
        if (await find(s.categoryId, to) != null) continue;
        final category = await (_db.select(_db.financeCategories)
              ..where((c) => c.id.equals(s.categoryId) & c.deletedAt.isNull()))
            .getSingleOrNull();
        if (category == null) continue;
        final id = budgetId(s.categoryId, to.toString()).toString();
        final dead = await (_db.select(_db.budgets)
              ..where((b) => b.id.equals(id)))
            .getSingleOrNull();
        if (dead == null) {
          await _db.into(_db.budgets).insert(
                BudgetsCompanion.insert(
                  id: id,
                  hlc: stamp.hlcSql,
                  updatedAt: stamp.updatedAt,
                  lastDeviceId: stamp.deviceSql,
                  categoryId: s.categoryId,
                  periodMonth: to.toString(),
                  limitMinor: s.limitMinor,
                  currency: s.currency,
                  alertThresholdPct: Value(s.alertThresholdPct),
                ),
              );
        } else {
          await (_db.update(_db.budgets)..where((b) => b.id.equals(id))).write(
            BudgetsCompanion(
              hlc: Value(stamp.hlcSql),
              updatedAt: Value(stamp.updatedAt),
              lastDeviceId: Value(stamp.deviceSql),
              limitMinor: Value(s.limitMinor),
              currency: Value(s.currency),
              alertThresholdPct: Value(s.alertThresholdPct),
              deletedAt: const Value(null),
            ),
          );
        }
        written++;
      }
      return written;
    });
  }

  Future<BudgetLimitRow?> find(String categoryId, LocalMonth month) =>
      (_db.select(_db.budgets)
            ..where((b) =>
                b.categoryId.equals(categoryId) &
                b.periodMonth.equals(month.toString()) &
                b.deletedAt.isNull()))
          .getSingleOrNull();

  /// The rows set for exactly [month] (inheritance is not applied), by
  /// category.
  Future<List<BudgetLimitRow>> forMonth(LocalMonth month) =>
      (_db.select(_db.budgets)
            ..where((b) =>
                b.periodMonth.equals(month.toString()) & b.deletedAt.isNull())
            ..orderBy([(b) => OrderingTerm.asc(b.categoryId)]))
          .get();

  /// Every live row of a category, oldest month first.
  Future<List<BudgetLimitRow>> history(String categoryId) => (_db
          .select(_db.budgets)
        ..where((b) => b.categoryId.equals(categoryId) & b.deletedAt.isNull())
        ..orderBy([(b) => OrderingTerm.asc(b.periodMonth)]))
      .get();

  /// Every live row, as the domain resolver wants them.
  Future<List<BudgetRow>> all() async => [
        for (final r in await (_db.select(_db.budgets)
              ..where((b) => b.deletedAt.isNull()))
            .get())
          budgetRowOf(r),
      ];

  /// The limit that applies to [categoryId] in [month]: its own row, else the
  /// most recent earlier one (marked inherited).
  Future<EffectiveBudget?> effective(
          String categoryId, LocalMonth month) async =>
      BudgetResolver.effective(categoryId, month, await all());

  Stream<List<BudgetLimitRow>> watchAll() => (_db.select(_db.budgets)
        ..where((b) => b.deletedAt.isNull())
        ..orderBy([
          (b) => OrderingTerm.asc(b.periodMonth),
          (b) => OrderingTerm.asc(b.categoryId),
        ]))
      .watch();

  Future<void> _requireCategory(String categoryId) async {
    final c = await (_db.select(_db.financeCategories)
          ..where((r) => r.id.equals(categoryId) & r.deletedAt.isNull()))
        .getSingleOrNull();
    if (c == null) {
      throw LedgerRuleViolation(LedgerRule.unknownCategory,
          'category $categoryId does not exist or is deleted');
    }
  }

  static void _check(Money limit, int? thresholdPercent) {
    requireSafeAmount(limit, 'a budget limit');
    if (!limit.isPositive) {
      throw const LedgerRuleViolation(
          LedgerRule.invalid, 'a budget limit is a positive amount');
    }
    if (thresholdPercent != null &&
        (thresholdPercent < 1 || thresholdPercent > 100)) {
      throw ArgumentError.value(
          thresholdPercent, 'thresholdPercent', 'between 1 and 100');
    }
  }
}
