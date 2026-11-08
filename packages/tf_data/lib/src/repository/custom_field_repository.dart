/// Custom fields (S-89) and their per-task values (P7-T05).
///
/// A field is a Class 1 definition; a value is a Class 1 row per (task, field)
/// with a deterministic id (`customFieldValueId`), so two devices that set the
/// same field on the same task offline write one row and the merge is per
/// field. **Clearing a value is a tombstone** and setting it again revives the
/// same row (same id, new clock), so the delete cannot be undone by a stale
/// write. A field's type never changes after it is created: a number cannot
/// quietly become a date under values already written.
///
/// Deleting a field tombstones every value of it (a cascading edge) and
/// [deleteFieldCounts] says how many values that loses, for the confirm dialog
/// (C-54). Deleting a task tombstones its values.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import '../tables/tables_p7.dart';
import 'p7_ids.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes `custom_field_defs` and `custom_field_values`.
final class CustomFieldRepository {
  CustomFieldRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  // ── definitions ─────────────────────────────────────────────────────────

  /// Creates a field. [fieldType] must be one of [customFieldTypes].
  Future<CustomFieldDefRow> createField({
    required String name,
    required String fieldType,
    String optionsJson = '[]',
    String? defaultJson,
    String visibleViewsJson = '[]',
    int? position,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
    if (!customFieldTypes.contains(fieldType)) {
      throw ArgumentError.value(fieldType, 'fieldType', 'is not a field type');
    }
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.customFieldDefs).insert(
            CustomFieldDefsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: trimmed,
              fieldType: fieldType,
              optionsJson: Value(optionsJson),
              defaultJson: Value(defaultJson),
              visibleViewsJson: Value(visibleViewsJson),
              position: Value(position ?? await _nextPosition()),
            ),
          );
      return (await findField(id))!;
    });
  }

  Future<int> _nextPosition() async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS p FROM custom_field_defs '
      'WHERE deleted_at IS NULL',
      readsFrom: {_db.customFieldDefs},
    ).getSingle();
    return row.read<int>('p');
  }

  /// The live field with [id], or null.
  Future<CustomFieldDefRow?> findField(String id) =>
      (_db.select(_db.customFieldDefs)
            ..where((f) => f.id.equals(id) & f.deletedAt.isNull()))
          .getSingleOrNull();

  /// Every live field in display order.
  Future<List<CustomFieldDefRow>> listFields() =>
      (_db.select(_db.customFieldDefs)
            ..where((f) => f.deletedAt.isNull())
            ..orderBy([
              (f) => OrderingTerm.asc(f.position),
              (f) => OrderingTerm.asc(f.id),
            ]))
          .get();

  /// Edits a field. Only the named parts are written; the type is fixed.
  Future<CustomFieldDefRow> updateField(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String> optionsJson = const Value.absent(),
    Value<String?> defaultJson = const Value.absent(),
    Value<String> visibleViewsJson = const Value.absent(),
    Value<int> position = const Value.absent(),
  }) {
    if (name.present && name.value.trim().isEmpty) {
      throw ArgumentError.value(name.value, 'name', 'cannot be blank');
    }
    return _db.transaction(() async {
      final existing = await findField(id);
      if (existing == null) {
        throw StateError('Field $id does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.customFieldDefs)..where((f) => f.id.equals(id)))
          .write(
        CustomFieldDefsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name.present ? Value(name.value.trim()) : const Value.absent(),
          optionsJson: optionsJson,
          defaultJson: defaultJson,
          visibleViewsJson: visibleViewsJson,
          position: position,
        ),
      );
      return (await findField(id))!;
    });
  }

  /// Puts the fields in the order of [orderedIds], writing only those whose
  /// position changes.
  Future<void> reorderFields(List<String> orderedIds) =>
      _db.transaction(() async {
        final live = await listFields();
        final byId = {for (final f in live) f.id: f};
        for (var i = 0; i < orderedIds.length; i++) {
          final f = byId[orderedIds[i]];
          if (f == null || f.position == i) continue;
          await updateField(f.id, position: Value(i));
        }
      });

  /// How many values deleting [id] would lose (the confirm dialog's number).
  Future<SubtreeCounts> deleteFieldCounts(String id) =>
      _tombstones.subtreeCounts('custom_field_defs', id);

  /// Deletes a field and its values (one clock reading, one transaction).
  Future<SubtreeCounts> deleteField(String id) =>
      _tombstones.softDelete('custom_field_defs', id);

  /// Undoes [deleteField]. [expectedHlc] is `SubtreeCounts.deleteHlc`; a field
  /// edited or deleted again since refuses the undo.
  Future<SubtreeCounts> restoreField(String id,
          {required String expectedHlc}) =>
      _tombstones.restore('custom_field_defs', id, expectedHlc: expectedHlc);

  // ── values ──────────────────────────────────────────────────────────────

  /// Sets [fieldId] on [taskId] to [valueJson]. Both must be live. A value
  /// equal to the stored one writes nothing (no clock bump, so a re-save does
  /// not win a merge it has no right to); a cleared one is revived.
  Future<CustomFieldValueRow> setValue(
    String taskId,
    String fieldId,
    String valueJson,
  ) {
    return _db.transaction(() async {
      if (!await _live('tasks', taskId)) {
        throw ArgumentError.value(taskId, 'taskId', 'is not a live task');
      }
      if (!await _live('custom_field_defs', fieldId)) {
        throw ArgumentError.value(fieldId, 'fieldId', 'is not a live field');
      }
      final id = customFieldValueId(taskId, fieldId);
      final existing = await _any(id);
      if (existing != null &&
          existing.deletedAt == null &&
          existing.valueJson == valueJson) {
        return existing;
      }
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.customFieldValues).insert(
              CustomFieldValuesCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                taskId: taskId,
                fieldId: fieldId,
                valueJson: valueJson,
              ),
            );
      } else {
        await (_db.update(_db.customFieldValues)..where((v) => v.id.equals(id)))
            .write(
          CustomFieldValuesCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            valueJson: Value(valueJson),
            deletedAt: const Value(null),
          ),
        );
      }
      return (await _any(id))!;
    });
  }

  /// Clears [fieldId] on [taskId] (a tombstone). Returns what the undo needs,
  /// or null when there was no value.
  Future<SubtreeCounts?> clearValue(String taskId, String fieldId) async {
    final id = customFieldValueId(taskId, fieldId);
    final existing = await _any(id);
    if (existing == null || existing.deletedAt != null) return null;
    return _tombstones.softDelete('custom_field_values', id);
  }

  /// Undoes [clearValue]; [expectedHlc] is `SubtreeCounts.deleteHlc`.
  Future<SubtreeCounts> restoreValue(
    String taskId,
    String fieldId, {
    required String expectedHlc,
  }) =>
      _tombstones.restore(
        'custom_field_values',
        customFieldValueId(taskId, fieldId),
        expectedHlc: expectedHlc,
      );

  Future<CustomFieldValueRow?> _any(String id) =>
      (_db.select(_db.customFieldValues)..where((v) => v.id.equals(id)))
          .getSingleOrNull();

  /// The live value of [fieldId] on [taskId], or null.
  Future<CustomFieldValueRow?> valueOf(String taskId, String fieldId) async {
    final row = await _any(customFieldValueId(taskId, fieldId));
    return row == null || row.deletedAt != null ? null : row;
  }

  /// Every live value of [taskId] by field id. A value whose field is deleted
  /// is not listed.
  Future<Map<String, CustomFieldValueRow>> valuesOfTask(String taskId) async {
    final rows = await _db.customSelect(
      'SELECT v.* FROM custom_field_values v '
      'JOIN custom_field_defs f ON f.id = v.field_id '
      'WHERE v.task_id = ? AND v.deleted_at IS NULL AND f.deleted_at IS NULL',
      variables: [Variable<String>(taskId)],
      readsFrom: {_db.customFieldValues, _db.customFieldDefs},
    ).get();
    return {
      for (final r in rows)
        r.read<String>('field_id'): _db.customFieldValues.map(r.data),
    };
  }

  /// How many tasks have a live value for [fieldId] (the usage count of S-89).
  Future<int> usageCount(String fieldId) async {
    final row = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM custom_field_values v '
      'JOIN tasks t ON t.id = v.task_id '
      'WHERE v.field_id = ? AND v.deleted_at IS NULL AND t.deleted_at IS NULL',
      variables: [Variable<String>(fieldId)],
      readsFrom: {_db.customFieldValues, _db.tasks},
    ).getSingle();
    return row.read<int>('n');
  }

  /// The ids of live tasks whose live value of [fieldId] is exactly
  /// [valueJson] (a filter by field, S-11).
  Future<Set<String>> taskIdsWithValue(String fieldId, String valueJson) async {
    final rows = await _db.customSelect(
      'SELECT v.task_id AS id FROM custom_field_values v '
      'JOIN tasks t ON t.id = v.task_id '
      'WHERE v.field_id = ? AND v.value_json = ? AND v.deleted_at IS NULL '
      'AND t.deleted_at IS NULL',
      variables: [Variable<String>(fieldId), Variable<String>(valueJson)],
      readsFrom: {_db.customFieldValues, _db.tasks},
    ).get();
    return {for (final r in rows) r.read<String>('id')};
  }

  Future<bool> _live(String table, String id) async => (await _db.customSelect(
        'SELECT 1 FROM $table WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(id)],
      ).get())
          .isNotEmpty;
}
