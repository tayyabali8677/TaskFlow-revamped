/// The project repository. Same pattern as `TaskRepository`.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes for the `projects` table.
final class ProjectRepository {
  ProjectRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  Future<ProjectRow> create({
    String? areaId,
    required String name,
    String? description,
    String? colour,
    int position = 0,
    LocalDate? startDate,
    LocalDate? dueDate,
  }) async {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }

    final stamp = _sync.stamp();
    final id = Uuid.v7().toString();
    await _db.into(_db.projects).insert(
          ProjectsCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            areaId: Value(areaId),
            name: name,
            description: Value(description),
            colour: Value(colour),
            position: Value(position),
            startDate: Value(startDate),
            dueDate: Value(dueDate),
          ),
        );
    return (await find(id))!;
  }

  Future<ProjectRow?> find(String id) => (_db.select(_db.projects)
        ..where((p) => p.id.equals(id) & p.deletedAt.isNull()))
      .getSingleOrNull();

  /// Every live project in [areaId]. `null` returns projects with no area —
  /// see `TaskRepository.listForProject` for why that is the contract rather
  /// than an unfiltered listing.
  Future<List<ProjectRow>> listForArea(String? areaId) {
    final query = _db.select(_db.projects)
      ..where(
        (p) =>
            (areaId == null ? p.areaId.isNull() : p.areaId.equals(areaId)) &
            p.deletedAt.isNull(),
      )
      ..orderBy([(p) => OrderingTerm.asc(p.position)]);
    return query.get();
  }

  Future<ProjectRow> update(
    String id, {
    Value<String?> areaId = const Value.absent(),
    Value<String> name = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<int> position = const Value.absent(),
    Value<bool> archived = const Value.absent(),
    Value<LocalDate?> startDate = const Value.absent(),
    Value<LocalDate?> dueDate = const Value.absent(),
  }) async {
    if (name.present && name.value.trim().isEmpty) {
      throw ArgumentError.value(name.value, 'name', 'cannot be blank');
    }

    final existing = await find(id);
    if (existing == null) {
      throw StateError('Project $id does not exist or is deleted.');
    }

    final stamp = _sync.stamp();
    await (_db.update(_db.projects)..where((p) => p.id.equals(id))).write(
      ProjectsCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        areaId: areaId,
        name: name,
        description: description,
        colour: colour,
        position: position,
        archived: archived,
        startDate: startDate,
        dueDate: dueDate,
      ),
    );
    return (await find(id))!;
  }

  /// Soft-deletes [id] and its tasks, all the way down.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('projects', id);
}
