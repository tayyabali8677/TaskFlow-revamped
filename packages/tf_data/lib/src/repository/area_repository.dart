/// The area repository. Same pattern as `TaskRepository` — see that file for
/// why the boundary is drawn where it is; this file does not re-explain it.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes for the `areas` table: the root of the deepest subtree
/// in the app (area -> project -> task -> subtask).
final class AreaRepository {
  AreaRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  Future<AreaRow> create({
    required String name,
    String? colour,
    String? icon,
    String? description,
    int position = 0,
  }) async {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }

    final stamp = _sync.stamp();
    final id = Uuid.v7().toString();
    await _db.into(_db.areas).insert(
          AreasCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            name: name,
            colour: Value(colour),
            icon: Value(icon),
            description: Value(description),
            position: Value(position),
          ),
        );
    return (await find(id))!;
  }

  Future<AreaRow?> find(String id) => (_db.select(_db.areas)
        ..where((a) => a.id.equals(id) & a.deletedAt.isNull()))
      .getSingleOrNull();

  /// Every live area, ordered by position. Archived areas stay included —
  /// archiving is a visibility flag, not deletion, and the caller filters it.
  Future<List<AreaRow>> list() {
    final query = _db.select(_db.areas)
      ..where((a) => a.deletedAt.isNull())
      ..orderBy([(a) => OrderingTerm.asc(a.position)]);
    return query.get();
  }

  Future<AreaRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<int> position = const Value.absent(),
    Value<bool> archived = const Value.absent(),
  }) async {
    if (name.present && name.value.trim().isEmpty) {
      throw ArgumentError.value(name.value, 'name', 'cannot be blank');
    }

    final existing = await find(id);
    if (existing == null) {
      throw StateError('Area $id does not exist or is deleted.');
    }

    final stamp = _sync.stamp();
    await (_db.update(_db.areas)..where((a) => a.id.equals(id))).write(
      AreasCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        name: name,
        colour: colour,
        icon: icon,
        description: description,
        position: position,
        archived: archived,
      ),
    );
    return (await find(id))!;
  }

  /// Live areas, ordered by position, re-emitting on any change including
  /// soft delete.
  Stream<List<AreaRow>> watchAll() {
    final query = _db.select(_db.areas)
      ..where((a) => a.deletedAt.isNull())
      ..orderBy([(a) => OrderingTerm.asc(a.position)]);
    return query.watch();
  }

  /// Every live area with its live project count and open-task count, ordered
  /// by position. Open tasks are those in the area's live projects that are
  /// not closed, not templates and not archived.
  Future<List<AreaWithCounts>> listWithCounts() async {
    final rows =
        await _db.customSelect(_countsSql, readsFrom: _countsReads).get();
    return _parseCounts(rows);
  }

  /// [listWithCounts] as a live stream.
  Stream<List<AreaWithCounts>> watchWithCounts() => _db
      .customSelect(_countsSql, readsFrom: _countsReads)
      .watch()
      .map(_parseCounts);

  Set<ResultSetImplementation<dynamic, dynamic>> get _countsReads =>
      {_db.areas, _db.projects, _db.tasks};

  // Counts are derived on every read and never stored (they would be stale
  // the moment a task changed on another screen).
  static const _countsSql = 'SELECT a.*, '
      '(SELECT COUNT(*) FROM projects p WHERE p.area_id = a.id '
      'AND p.deleted_at IS NULL) AS project_count, '
      '(SELECT COUNT(*) FROM tasks t JOIN projects p ON p.id = t.project_id '
      'WHERE p.area_id = a.id AND p.deleted_at IS NULL '
      'AND t.deleted_at IS NULL AND t.is_template = 0 AND t.is_archived = 0 '
      "AND t.status NOT IN ('completed', 'cancelled')) AS open_task_count "
      'FROM areas a WHERE a.deleted_at IS NULL ORDER BY a.position, a.id';

  List<AreaWithCounts> _parseCounts(List<QueryRow> rows) => [
        for (final r in rows)
          AreaWithCounts(
            area: _db.areas.map(r.data),
            projectCount: r.read<int>('project_count'),
            openTaskCount: r.read<int>('open_task_count'),
          ),
      ];

  /// Gives the areas in [orderedIds] the positions 0..n-1 in that order, in
  /// one transaction with one clock reading. Rows already at their position
  /// are not rewritten. Pass every live area to get a total order; areas not
  /// listed keep their position. Throws [ArgumentError] on a duplicate or a
  /// non-live id.
  Future<void> reorder(List<String> orderedIds) async {
    if (orderedIds.toSet().length != orderedIds.length) {
      throw ArgumentError.value(orderedIds, 'orderedIds', 'has duplicates');
    }
    return _db.transaction(() async {
      final rows = await (_db.select(_db.areas)
            ..where((a) => a.id.isIn(orderedIds) & a.deletedAt.isNull()))
          .get();
      final byId = {for (final r in rows) r.id: r};
      final missing = orderedIds.where((id) => !byId.containsKey(id)).toList();
      if (missing.isNotEmpty) {
        throw ArgumentError.value(missing, 'orderedIds', 'are not live areas');
      }
      final stamp = _sync.stamp();
      for (var i = 0; i < orderedIds.length; i++) {
        if (byId[orderedIds[i]]!.position == i) continue;
        await (_db.update(_db.areas)..where((a) => a.id.equals(orderedIds[i])))
            .write(
          AreasCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            position: Value(i),
          ),
        );
      }
    });
  }

  /// Detaches every live project from [areaId] (their area becomes none) and
  /// returns how many were detached. The projects and their tasks are kept:
  /// this is the "move projects out first" step of the area delete flow
  /// (01 S-27, D13).
  Future<int> unassignProjects(String areaId) {
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      return (_db.update(_db.projects)
            ..where((p) => p.areaId.equals(areaId) & p.deletedAt.isNull()))
          .write(
        ProjectsCompanion(
          areaId: const Value(null),
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
        ),
      );
    });
  }

  /// What [deleteCascading] would tombstone, for the confirm dialog. For the
  /// safe path ([deleteKeepingProjects]) only the area row goes.
  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('areas', id);

  /// Deletes the area but keeps its projects (and their tasks): the projects
  /// are detached ([unassignProjects]) and then the area is tombstoned, in one
  /// transaction. **This is what screens use** (01 S-27, D13).
  Future<SubtreeCounts> deleteKeepingProjects(String id) {
    return _db.transaction(() async {
      await unassignProjects(id);
      return _tombstones.softDelete('areas', id);
    });
  }

  /// Undoes [deleteKeepingProjects]: restores the area and re-assigns each
  /// project in [projectHlcs] (id to the hlc it had right after the delete)
  /// whose hlc is still that value, so a project the user touched since stays
  /// where it is. Restore and re-assignment share one transaction: a failure
  /// leaves the area deleted and every project as it was.
  Future<SubtreeCounts> undoDeleteKeepingProjects(
    String id, {
    required String expectedHlc,
    required Map<String, String> projectHlcs,
  }) {
    return _tombstones.restore(
      'areas',
      id,
      expectedHlc: expectedHlc,
      inTransaction: () async {
        for (final entry in projectHlcs.entries) {
          final p = await (_db.select(_db.projects)
                ..where((r) => r.id.equals(entry.key) & r.deletedAt.isNull()))
              .getSingleOrNull();
          if (p == null || p.hlc != entry.value) continue;
          final stamp = _sync.stamp();
          await (_db.update(_db.projects)..where((r) => r.id.equals(entry.key)))
              .write(
            ProjectsCompanion(
              areaId: Value(id),
              hlc: Value(stamp.hlcSql),
              updatedAt: Value(stamp.updatedAt),
              lastDeviceId: Value(stamp.deviceSql),
            ),
          );
        }
      },
    );
  }

  /// Soft-deletes the area and, per the dependency graph in 04, every project,
  /// task and subtask beneath it. Destructive: not for screens, which should
  /// call [deleteKeepingProjects]. Kept for completeness and sync-graph tests.
  Future<SubtreeCounts> deleteCascading(String id) =>
      _tombstones.softDelete('areas', id);
}

/// An area with its derived counts.
final class AreaWithCounts {
  const AreaWithCounts({
    required this.area,
    required this.projectCount,
    required this.openTaskCount,
  });

  final AreaRow area;
  final int projectCount;
  final int openTaskCount;
}
