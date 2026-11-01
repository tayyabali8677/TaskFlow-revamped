/// A TypeScript-free structural check of an export against the old app's
/// `AppData` type (`legacy_schema.dart`): required fields present with the
/// right JS type, enum values valid, dates in the shape the old UI reads, and
/// the properties the old `importAppData` relies on.
library;

import 'legacy_schema.dart';

final RegExp _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _isoInstant =
    RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,3})?Z$');

/// Problems found in [data] (empty means valid). [allowExtraKeys] false also
/// reports keys that are on no list.
List<String> validateLegacyExport(
  Map<String, Object?> data, {
  bool allowExtraKeys = true,
}) {
  final out = <String>[];

  // What importAppData itself requires.
  final version = data['version'];
  if (version is! num || version == 0) out.add('version missing or falsy');
  if (data['tasks'] is! List) out.add('tasks missing');
  if (data['exportedAt'] is! String ||
      !_isoInstant.hasMatch(data['exportedAt']! as String)) {
    out.add('exportedAt is not an ISO instant');
  }
  // `settings` is required by the TS type but deliberately never exported:
  // the old importer would replace the user's settings wholesale.
  if (data.containsKey('settings')) {
    out.add('settings present: would overwrite the old app settings');
  }
  for (final k in ['recurringTasks', 'taskSchedule', 'subtasks', 'badges']) {
    if (data[k] is! List) out.add('$k missing (required array)');
  }
  for (final k in omittedLegacyTables) {
    if (data.containsKey(k)) out.add('$k must not be exported');
  }
  if (!allowExtraKeys) {
    for (final k in data.keys) {
      if (!exportedTopLevelKeys.contains(k)) out.add('unknown top-level $k');
    }
  }

  for (final e in legacyEntities.entries) {
    final rows = data[e.key];
    if (rows == null) continue;
    if (rows is! List) {
      out.add('${e.key} is not an array');
      continue;
    }
    final ids = <String>{};
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row is! Map) {
        out.add('${e.key}[$i] is not an object');
        continue;
      }
      final id = row['id'];
      if (id is String && !ids.add(id)) out.add('${e.key}: duplicate id $id');
      _checkRow(out, e.key, i, row.cast<String, Object?>(), e.value);
    }
  }
  _checkReferences(out, data);
  return out;
}

void _checkRow(
  List<String> out,
  String table,
  int i,
  Map<String, Object?> row,
  List<LegacyField> fields,
) {
  final where = '$table[$i]${row['id'] is String ? ' (${row['id']})' : ''}';
  for (final f in fields) {
    final present = row.containsKey(f.name) && row[f.name] != null ||
        (row.containsKey(f.name) && f.type == JsType.nullableString);
    if (!present) {
      if (f.required) out.add('$where: ${f.name} missing');
      continue;
    }
    final v = row[f.name];
    final ok = switch (f.type) {
      JsType.string => v is String,
      JsType.number => v is num && v.isFinite,
      JsType.boolean => v is bool,
      JsType.stringArray => v is List && v.every((x) => x is String),
      JsType.nullableString => v == null || v is String,
    };
    if (!ok) out.add('$where: ${f.name} has the wrong type (${v.runtimeType})');
  }

  void enumIn(String key, Set<String> allowed, {bool nullable = false}) {
    final v = row[key];
    if (v == null && nullable) return;
    if (v is String && !allowed.contains(v)) out.add('$where: $key "$v"');
  }

  void instant(String key) {
    final v = row[key];
    if (v is String && !_isoInstant.hasMatch(v)) {
      out.add('$where: $key "$v" is not an ISO instant');
    }
  }

  void date(String key, {bool emptyOk = false}) {
    final v = row[key];
    if (v is String && !(emptyOk && v.isEmpty) && !_isoDate.hasMatch(v)) {
      out.add('$where: $key "$v" is not YYYY-MM-DD');
    }
  }

  switch (table) {
    case 'tasks':
      enumIn('status', legacyStatuses);
      enumIn('priority', legacyPriorities);
      date('dueDate', emptyOk: true);
      date('startDate');
      instant('createdAt');
      instant('updatedAt');
      if (row['reminderAt'] != null) instant('reminderAt');
      if (row['scheduledFor'] != null) {
        final v = row['scheduledFor'];
        if (v is String && DateTime.tryParse(v) == null) {
          out.add('$where: scheduledFor "$v" does not parse');
        }
      }
      if (row['timeEstimate'] is num && (row['timeEstimate']! as num) < 0) {
        out.add('$where: timeEstimate is negative');
      }
    case 'recurringTasks':
      enumIn('frequency', legacyFrequencies);
      enumIn('priority', legacyPriorities);
      date('firstDate');
      instant('createdAt');
      instant('updatedAt');
      if (row['interval'] is num && (row['interval']! as num) < 1) {
        out.add('$where: interval < 1');
      }
    case 'taskSchedule':
      enumIn('status', legacyStatuses);
      enumIn('overridePriority', legacyPriorities, nullable: true);
      date('occurrenceDate');
      if (row['overrideDate'] != null) date('overrideDate');
      instant('createdAt');
      instant('updatedAt');
    case 'projects':
      enumIn('status', legacyProjectStatuses);
      instant('createdAt');
      instant('updatedAt');
    default:
      instant('createdAt');
      instant('updatedAt');
  }
}

void _checkReferences(List<String> out, Map<String, Object?> data) {
  Set<String> ids(String k) => {
        for (final r in (data[k] as List? ?? const []))
          if (r is Map && r['id'] is String) r['id']! as String,
      };
  final tasks = ids('tasks');
  final rules = ids('recurringTasks');
  for (final s in (data['subtasks'] as List? ?? const [])) {
    if (s is Map && !tasks.contains(s['taskId'])) {
      out.add('subtask ${s['id']} points at missing task ${s['taskId']}');
    }
  }
  for (final s in (data['taskSchedule'] as List? ?? const [])) {
    if (s is Map && !rules.contains(s['recurringId'])) {
      out.add('schedule ${s['id']} points at missing rule ${s['recurringId']}');
    }
  }
  final projects = ids('projects');
  final areas = ids('areas');
  for (final t in (data['tasks'] as List? ?? const [])) {
    final p = t is Map ? t['linkedProjectId'] : null;
    if (p is String && p.isNotEmpty && !projects.contains(p)) {
      // Allowed: a pointer the old data already carried. Not an error.
    }
  }
  for (final p in (data['projects'] as List? ?? const [])) {
    final pm = p is Map ? p : const <Object?, Object?>{};
    final a = pm['areaId'];
    if (a is String && a.isNotEmpty && !areas.contains(a)) {
      out.add('project ${pm['id']} points at missing area $a');
    }
  }
}
