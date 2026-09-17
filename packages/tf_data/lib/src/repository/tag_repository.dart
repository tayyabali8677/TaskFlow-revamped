/// The tag repository. Same pattern as `TaskRepository`.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes for the `tags` table.
final class TagRepository {
  TagRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Creates a tag. Throws [StateError] on a duplicate name rather than
  /// letting the `UNIQUE (name)` constraint surface a raw Drift exception —
  /// two tags named "urgent" is a user mistake, not a sync conflict, so it is
  /// caught here and given a message that says what actually happened.
  Future<TagRow> create({required String name, String? colour}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
    if (await _findByName(trimmed) != null) {
      throw StateError('A tag named "$trimmed" already exists.');
    }

    final stamp = _sync.stamp();
    final id = Uuid.v7().toString();
    await _db.into(_db.tags).insert(
          TagsCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            name: trimmed,
            colour: Value(colour),
          ),
        );
    return (await find(id))!;
  }

  Future<TagRow?> find(String id) => (_db.select(_db.tags)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  Future<TagRow?> _findByName(String name) => (_db.select(_db.tags)
        ..where((t) => t.name.equals(name) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// Every live tag, alphabetical — tags have no user-set position, unlike
  /// areas, projects, tasks and subtasks.
  Future<List<TagRow>> list() {
    final query = _db.select(_db.tags)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.get();
  }

  Future<TagRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> colour = const Value.absent(),
  }) async {
    String? trimmedName;
    if (name.present) {
      trimmedName = name.value.trim();
      if (trimmedName.isEmpty) {
        throw ArgumentError.value(name.value, 'name', 'cannot be blank');
      }
      final clash = await _findByName(trimmedName);
      if (clash != null && clash.id != id) {
        throw StateError('A tag named "$trimmedName" already exists.');
      }
    }

    final existing = await find(id);
    if (existing == null) {
      throw StateError('Tag $id does not exist or is deleted.');
    }

    final stamp = _sync.stamp();
    await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
      TagsCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        name: trimmedName == null ? name : Value(trimmedName),
        colour: colour,
      ),
    );
    return (await find(id))!;
  }

  /// Soft-deletes [id] and, per the dependency graph, every membership row
  /// pointing at it — the tag disappears from every task, but the tasks
  /// themselves are untouched.
  Future<SubtreeCounts> delete(String id) => _tombstones.softDelete('tags', id);
}
