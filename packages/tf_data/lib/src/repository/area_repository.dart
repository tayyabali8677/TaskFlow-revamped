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
        position: position,
        archived: archived,
      ),
    );
    return (await find(id))!;
  }

  /// Soft-deletes [id] and, per the dependency graph, everything beneath it —
  /// its projects, their tasks, and so on down to the leaves.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('areas', id);
}
