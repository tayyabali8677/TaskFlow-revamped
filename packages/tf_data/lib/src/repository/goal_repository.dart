/// Goals, their key results and links (P4-T11).
///
/// A goal is a quarterly objective; its progress is DERIVED from its key
/// results and never stored. Key results and links are children of the goal
/// (`RESTRICT` foreign keys, tombstoned with it). A link is a Class 5
/// membership with the deterministic id `goalLinkId`, so linking the same
/// target from two devices is one row and unlinking then linking again revives
/// it.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'life_ids.dart';
import 'listener_guard.dart';
import 'sync_context.dart';
import 'tombstones.dart';

final RegExp _quarterShape = RegExp(r'^\d{4}-Q[1-4]$');

/// Whether [quarter] is a `YYYY-Qn` string.
bool isQuarter(String quarter) => _quarterShape.hasMatch(quarter);

/// The quarter [date] falls in, as `YYYY-Qn`.
String quarterOf(LocalDate date) =>
    '${date.year.toString().padLeft(4, '0')}-Q${(date.month - 1) ~/ 3 + 1}';

/// The quarter after [quarter] (`2026-Q4` -> `2027-Q1`).
String nextQuarter(String quarter) {
  if (!isQuarter(quarter)) {
    throw ArgumentError.value(quarter, 'quarter', 'must be YYYY-Qn');
  }
  final year = int.parse(quarter.substring(0, 4));
  final n = int.parse(quarter.substring(6));
  return n == 4
      ? '${(year + 1).toString().padLeft(4, '0')}-Q1'
      : '${quarter.substring(0, 6)}${n + 1}';
}

/// How far a key result has got, 0..1. A target of zero or less has nothing to
/// measure, so it counts as 0 (never a division by zero).
double keyResultFraction(double current, double target) {
  if (target <= 0) return 0;
  final f = current / target;
  return f < 0 ? 0 : (f > 1 ? 1 : f);
}

/// A goal's progress, derived: the mean of its key results' progress.
final class GoalProgress {
  const GoalProgress({required this.fraction, required this.keyResultCount});

  /// 0..1. Zero when there are no key results.
  final double fraction;
  final int keyResultCount;

  /// A goal with no key results has nothing to measure; the screen says so
  /// instead of showing 0% (or 100%).
  bool get hasKeyResults => keyResultCount > 0;

  factory GoalProgress.of(Iterable<KeyResultRow> keyResults) {
    final list = keyResults.toList();
    if (list.isEmpty) return const GoalProgress(fraction: 0, keyResultCount: 0);
    final sum = list.fold<double>(
      0,
      (a, k) => a + keyResultFraction(k.currentValue, k.targetValue),
    );
    return GoalProgress(
        fraction: sum / list.length, keyResultCount: list.length);
  }
}

/// A goal with its derived progress.
final class GoalWithProgress {
  const GoalWithProgress(this.goal, this.progress);
  final GoalRow goal;
  final GoalProgress progress;
}

/// Reads and writes `goals`, `key_results` and `goal_links`.
final class GoalRepository {
  GoalRepository(
    this._db,
    this._sync,
    this._tombstones, {
    this.progress,
    ListenerGuard? guard,
  }) : _guard = guard ?? ListenerGuard(_db);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Told when a key result moves forward, inside the write, through [_guard].
  final ProgressListener? progress;
  final ListenerGuard _guard;

  static const _statuses = {'active', 'achieved', 'abandoned'};
  static const _linkTables = {
    'task': 'tasks',
    'habit': 'habits',
    'project': 'projects',
  };

  // ── goals ───────────────────────────────────────────────────────────────

  Future<GoalRow> create({
    required String title,
    required String quarter,
    String? description,
    String? icon,
    String? colour,
    int? position,
  }) {
    _checkTitle(title);
    _checkQuarter(quarter);
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _insertGoal(
        id,
        stamp,
        title: title,
        quarter: quarter,
        description: description,
        icon: icon,
        colour: colour,
        status: 'active',
        position: position ?? await _nextGoalPosition(quarter),
      );
      return (await find(id))!;
    });
  }

  Future<void> _insertGoal(
    String id,
    Stamp stamp, {
    required String title,
    required String quarter,
    String? description,
    String? icon,
    String? colour,
    required String status,
    required int position,
  }) =>
      _db.into(_db.goals).insert(
            GoalsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              title: title,
              quarter: quarter,
              description: Value(description),
              icon: Value(icon),
              colour: Value(colour),
              status: Value(status),
              position: Value(position),
            ),
          );

  Future<int> _nextGoalPosition(String quarter) async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS p FROM goals '
      'WHERE quarter = ? AND deleted_at IS NULL',
      variables: [Variable<String>(quarter)],
      readsFrom: {_db.goals},
    ).getSingle();
    return row.read<int>('p');
  }

  Future<GoalRow?> find(String id) => (_db.select(_db.goals)
        ..where((g) => g.id.equals(id) & g.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live goals of [quarter] (all quarters when null) by position.
  Future<List<GoalRow>> list({String? quarter, String? status}) =>
      _listQuery(quarter, status).get();

  Stream<List<GoalRow>> watchList({String? quarter, String? status}) =>
      _listQuery(quarter, status).watch();

  SimpleSelectStatement<$GoalsTable, GoalRow> _listQuery(
    String? quarter,
    String? status,
  ) =>
      _db.select(_db.goals)
        ..where((g) =>
            g.deletedAt.isNull() &
            (quarter == null
                ? const Constant(true)
                : g.quarter.equals(quarter)) &
            (status == null ? const Constant(true) : g.status.equals(status)))
        ..orderBy([
          (g) => OrderingTerm.asc(g.quarter),
          (g) => OrderingTerm.asc(g.position),
          (g) => OrderingTerm.asc(g.id),
        ]);

  /// The goals of [quarter] with their derived progress.
  Future<List<GoalWithProgress>> listWithProgress({String? quarter}) async {
    final goals = await list(quarter: quarter);
    if (goals.isEmpty) return const [];
    final krs = await (_db.select(_db.keyResults)
          ..where((k) =>
              k.deletedAt.isNull() &
              k.goalId.isIn([for (final g in goals) g.id])))
        .get();
    final byGoal = <String, List<KeyResultRow>>{};
    for (final k in krs) {
      byGoal.putIfAbsent(k.goalId, () => []).add(k);
    }
    return [
      for (final g in goals)
        GoalWithProgress(g, GoalProgress.of(byGoal[g.id] ?? const [])),
    ];
  }

  /// A goal's derived progress.
  Future<GoalProgress> progressOf(String goalId) async =>
      GoalProgress.of(await keyResultsOf(goalId));

  Future<GoalRow> update(
    String id, {
    Value<String> title = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String> quarter = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<String> status = const Value.absent(),
  }) {
    if (title.present) _checkTitle(title.value);
    if (quarter.present) _checkQuarter(quarter.value);
    if (status.present && !_statuses.contains(status.value)) {
      throw ArgumentError.value(status.value, 'status', 'unknown');
    }
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Goal $id does not exist or is deleted.');
      }
      final changed = (title.present && title.value != existing.title) ||
          (description.present && description.value != existing.description) ||
          (quarter.present && quarter.value != existing.quarter) ||
          (icon.present && icon.value != existing.icon) ||
          (colour.present && colour.value != existing.colour) ||
          (status.present && status.value != existing.status);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.goals)..where((g) => g.id.equals(id))).write(
        GoalsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          title: title,
          description: description,
          quarter: quarter,
          icon: icon,
          colour: colour,
          status: status,
        ),
      );
      return (await find(id))!;
    });
  }

  Future<GoalRow> markAchieved(String id) =>
      update(id, status: const Value('achieved'));
  Future<GoalRow> abandon(String id) =>
      update(id, status: const Value('abandoned'));
  Future<GoalRow> reopen(String id) =>
      update(id, status: const Value('active'));

  /// Renumbers the goals in [orderedIds] 0..n-1 in one transaction and one
  /// clock reading; unmoved goals are not rewritten.
  Future<void> reorder(List<String> orderedIds) {
    if (orderedIds.toSet().length != orderedIds.length) {
      throw ArgumentError.value(orderedIds, 'orderedIds', 'has duplicates');
    }
    return _db.transaction(() async {
      final rows = await (_db.select(_db.goals)
            ..where((g) => g.id.isIn(orderedIds) & g.deletedAt.isNull()))
          .get();
      final byId = {for (final r in rows) r.id: r};
      final missing = orderedIds.where((id) => !byId.containsKey(id)).toList();
      if (missing.isNotEmpty) {
        throw ArgumentError.value(missing, 'orderedIds', 'are not live goals');
      }
      final stamp = _sync.stamp();
      for (var i = 0; i < orderedIds.length; i++) {
        if (byId[orderedIds[i]]!.position == i) continue;
        await (_db.update(_db.goals)..where((g) => g.id.equals(orderedIds[i])))
            .write(
          GoalsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            position: Value(i),
          ),
        );
      }
    });
  }

  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('goals', id);

  /// Soft-deletes the goal with its key results and links, atomically.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('goals', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('goals', id, expectedHlc: expectedHlc);

  /// Copies [id] into [quarter] (the next one by default) as a new active goal
  /// with fresh key results whose progress starts at 0, in ONE transaction: a
  /// failure part-way leaves no half-copied goal. Links are not copied (the
  /// tasks a quarter's goal was served by are that quarter's). Returns the new
  /// goal.
  Future<GoalRow> duplicateToNextQuarter(String id, {String? quarter}) {
    return _db.transaction(() async {
      final source = await find(id);
      if (source == null) {
        throw StateError('Goal $id does not exist or is deleted.');
      }
      final target = quarter ?? nextQuarter(source.quarter);
      _checkQuarter(target);
      final stamp = _sync.stamp();
      final newId = Uuid.v7().toString();
      await _insertGoal(
        newId,
        stamp,
        title: source.title,
        quarter: target,
        description: source.description,
        icon: source.icon,
        colour: source.colour,
        status: 'active',
        position: await _nextGoalPosition(target),
      );
      for (final k in await keyResultsOf(id)) {
        await _db.into(_db.keyResults).insert(
              KeyResultsCompanion.insert(
                id: Uuid.v7().toString(),
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                goalId: newId,
                title: k.title,
                currentValue: const Value(0),
                targetValue: Value(k.targetValue),
                unit: Value(k.unit),
                position: Value(k.position),
              ),
            );
      }
      return (await find(newId))!;
    });
  }

  // ── key results ─────────────────────────────────────────────────────────

  Future<KeyResultRow> addKeyResult(
    String goalId, {
    required String title,
    required double target,
    double current = 0,
    String? unit,
    int? position,
  }) {
    _checkTitle(title);
    _checkNumber(current, 'current');
    _checkNumber(target, 'target');
    return _db.transaction(() async {
      if (await find(goalId) == null) {
        throw StateError('Goal $goalId does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.keyResults).insert(
            KeyResultsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              goalId: goalId,
              title: title,
              currentValue: Value(current),
              targetValue: Value(target),
              unit: Value(unit),
              position: Value(position ?? await _nextKeyResultPosition(goalId)),
            ),
          );
      return (await findKeyResult(id))!;
    });
  }

  Future<int> _nextKeyResultPosition(String goalId) async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS p FROM key_results '
      'WHERE goal_id = ? AND deleted_at IS NULL',
      variables: [Variable<String>(goalId)],
      readsFrom: {_db.keyResults},
    ).getSingle();
    return row.read<int>('p');
  }

  Future<KeyResultRow?> findKeyResult(String id) => (_db.select(_db.keyResults)
        ..where((k) => k.id.equals(id) & k.deletedAt.isNull()))
      .getSingleOrNull();

  Future<List<KeyResultRow>> keyResultsOf(String goalId) =>
      _keyResultsQuery(goalId).get();

  Stream<List<KeyResultRow>> watchKeyResultsOf(String goalId) =>
      _keyResultsQuery(goalId).watch();

  SimpleSelectStatement<$KeyResultsTable, KeyResultRow> _keyResultsQuery(
    String goalId,
  ) =>
      _db.select(_db.keyResults)
        ..where((k) => k.goalId.equals(goalId) & k.deletedAt.isNull())
        ..orderBy([
          (k) => OrderingTerm.asc(k.position),
          (k) => OrderingTerm.asc(k.id),
        ]);

  Future<KeyResultRow> updateKeyResult(
    String id, {
    Value<String> title = const Value.absent(),
    Value<double> current = const Value.absent(),
    Value<double> target = const Value.absent(),
    Value<String?> unit = const Value.absent(),
  }) {
    if (title.present) _checkTitle(title.value);
    if (current.present) _checkNumber(current.value, 'current');
    if (target.present) _checkNumber(target.value, 'target');
    return _db.transaction(() async {
      final existing = await findKeyResult(id);
      if (existing == null) {
        throw StateError('Key result $id does not exist or is deleted.');
      }
      final changed = (title.present && title.value != existing.title) ||
          (current.present && current.value != existing.currentValue) ||
          (target.present && target.value != existing.targetValue) ||
          (unit.present && unit.value != existing.unit);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.keyResults)..where((k) => k.id.equals(id))).write(
        KeyResultsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          title: title,
          currentValue: current,
          targetValue: target,
          unit: unit,
        ),
      );
      final p = progress;
      if (p != null &&
          current.present &&
          current.value > existing.currentValue) {
        await _guard.run(
          'ProgressListener.onKeyResultProgressed',
          () => p.onKeyResultProgressed(id, '${current.value}'),
        );
      }
      return (await findKeyResult(id))!;
    });
  }

  /// Sets the key result's current value (the stepper and slider).
  Future<KeyResultRow> setProgress(String id, double current) =>
      updateKeyResult(id, current: Value(current));

  Future<SubtreeCounts> deleteKeyResult(String id) =>
      _tombstones.softDelete('key_results', id);

  Future<SubtreeCounts> restoreKeyResult(
    String id, {
    required String expectedHlc,
  }) =>
      _tombstones.restore('key_results', id, expectedHlc: expectedHlc);

  // ── links ───────────────────────────────────────────────────────────────

  /// Links [goalId] to the live [targetType] (`task`, `habit` or `project`)
  /// row [targetId]. Idempotent: linking again changes nothing; a link that
  /// was removed is revived (same id, new clock).
  Future<GoalLinkRow> link(
    String goalId,
    String targetType,
    String targetId,
  ) {
    final table = _linkTables[targetType];
    if (table == null) {
      throw ArgumentError.value(targetType, 'targetType', 'unknown');
    }
    return _db.transaction(() async {
      if (await find(goalId) == null) {
        throw StateError('Goal $goalId does not exist or is deleted.');
      }
      final target = await _db.customSelect(
        'SELECT 1 FROM $table WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(targetId)],
      ).get();
      if (target.isEmpty) {
        throw StateError('$targetType $targetId does not exist or is deleted.');
      }
      final id = goalLinkId(goalId, targetType, targetId);
      final existing = await _linkAny(id);
      if (existing != null && existing.deletedAt == null) return existing;
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.goalLinks).insert(
              GoalLinksCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                goalId: goalId,
                targetType: targetType,
                targetId: targetId,
              ),
            );
      } else {
        await (_db.update(_db.goalLinks)..where((l) => l.id.equals(id))).write(
          GoalLinksCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
          ),
        );
      }
      return (await _linkAny(id))!;
    });
  }

  /// Removes a link (a tombstone). Returns whether there was one.
  Future<bool> unlink(String goalId, String targetType, String targetId) {
    return _db.transaction(() async {
      final id = goalLinkId(goalId, targetType, targetId);
      final existing = await _linkAny(id);
      if (existing == null || existing.deletedAt != null) return false;
      await _tombstones.softDelete('goal_links', id);
      return true;
    });
  }

  Future<GoalLinkRow?> _linkAny(String id) =>
      (_db.select(_db.goalLinks)..where((l) => l.id.equals(id)))
          .getSingleOrNull();

  /// The live links of [goalId], by type then target.
  Future<List<GoalLinkRow>> linksOf(String goalId) => (_db.select(_db.goalLinks)
        ..where((l) => l.goalId.equals(goalId) & l.deletedAt.isNull())
        ..orderBy([
          (l) => OrderingTerm.asc(l.targetType),
          (l) => OrderingTerm.asc(l.targetId),
        ]))
      .get();

  /// The live goals that [targetType]/[targetId] serves.
  Future<List<GoalRow>> goalsServedBy(
      String targetType, String targetId) async {
    final rows = await _db.customSelect(
      'SELECT g.* FROM goals g JOIN goal_links l ON l.goal_id = g.id '
      'WHERE l.target_type = ? AND l.target_id = ? AND l.deleted_at IS NULL '
      'AND g.deleted_at IS NULL ORDER BY g.quarter, g.position, g.id',
      variables: [Variable<String>(targetType), Variable<String>(targetId)],
      readsFrom: {_db.goals, _db.goalLinks},
    ).get();
    return [for (final r in rows) _db.goals.map(r.data)];
  }

  static void _checkTitle(String title) {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'cannot be blank');
    }
  }

  static void _checkQuarter(String quarter) {
    if (!isQuarter(quarter)) {
      throw ArgumentError.value(quarter, 'quarter', 'must be YYYY-Qn');
    }
  }

  static void _checkNumber(double v, String name) {
    if (v.isNaN || v.isInfinite || v < 0) {
      throw ArgumentError.value(v, name, 'must be a finite number >= 0');
    }
  }
}
