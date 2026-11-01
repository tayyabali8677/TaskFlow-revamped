/// The structure of a legacy export, with none of its content.
///
/// The owner runs this on their real file and pastes the output back, so that
/// the importer's open questions (`P0 plan section 2.D`) can be answered
/// without sharing a single title, note, tag, amount or id.
///
/// **What may appear in the output**
///
/// * counts, histograms, rates, minima and maxima;
/// * collection and field NAMES (they come from the fixed schema of the old
///   app, not from the owner's data);
/// * the export's own `version` and `exportedAt`;
/// * dates and times as min/max of well-formed values (needed to judge ranges).
///
/// **What must never appear**: any string the owner typed. Enum-typed fields
/// (`status`, `priority`, `frequency`, `type`) are tallied, but only values
/// from the old app's fixed set are named; anything else is counted under
/// `<other>`, because a corrupted enum field could hold anything.
library;

import 'dart:convert';

import 'package:tf_domain/tf_domain.dart';

import '../legacy/collections.dart';
import '../legacy/v2/legacy_models.dart';
import '../source/legacy_source.dart';

/// Bumped when the shape of the probe output changes.
const int exportShapeVersion = 1;

const Map<String, Set<String>> _enumFields = {
  'tasks.status': {
    'completed',
    'in_progress',
    'pending',
    'on_hold',
    'cancelled',
    'not_started',
  },
  'tasks.priority': {'very_high', 'high', 'medium', 'low', 'very_low'},
  'recurringTasks.frequency': {
    'daily',
    'weekdays',
    'weekly',
    'biweekly',
    'monthly',
    'last_day_of_month',
    'custom',
  },
  'recurringTasks.priority': {'very_high', 'high', 'medium', 'low', 'very_low'},
  'taskSchedule.status': {
    'completed',
    'in_progress',
    'pending',
    'on_hold',
    'cancelled',
    'not_started',
  },
  'taskSchedule.overridePriority': {
    'very_high',
    'high',
    'medium',
    'low',
    'very_low',
  },
  'projects.status': {'active', 'paused', 'completed', 'archived'},
  'habits.frequency': {'daily', 'weekly'},
  'financeAccounts.type': {'cash', 'digital'},
  'financeCategories.type': {'income', 'expense'},
  'financeTransactions.type': {'income', 'expense'},
};

const Map<String, List<String>> _dateFields = {
  'tasks': ['dueDate', 'startDate'],
  'recurringTasks': ['firstDate'],
  'taskSchedule': ['occurrenceDate', 'overrideDate'],
  'habitCompletions': ['date'],
  'habitSkipLogs': ['date'],
  'financeTransactions': ['date'],
  'financeTransfers': ['date'],
};

const Map<String, List<String>> _dateTimeFields = {
  'tasks': ['scheduledFor', 'reminderAt', 'createdAt', 'updatedAt'],
  'recurringTasks': ['createdAt', 'updatedAt'],
  'taskSchedule': ['createdAt', 'updatedAt'],
  'subtasks': ['createdAt', 'updatedAt'],
  'areas': ['createdAt', 'updatedAt'],
  'projects': ['createdAt', 'updatedAt'],
  'habits': ['createdAt', 'updatedAt'],
  'habitCompletions': ['completedAt'],
  'habitSkipLogs': ['createdAt'],
  'financeAccounts': ['createdAt', 'updatedAt'],
  'financeCategories': ['createdAt'],
  'financeTransactions': ['createdAt', 'updatedAt'],
  'financeTransfers': ['createdAt'],
};

const Map<String, List<String>> _moneyFields = {
  'financeTransactions': ['amount'],
  'financeTransfers': ['amount', 'charges'],
  'financeAccounts': ['baseBalance', 'balance'],
};

const Map<String, Set<String>> _knownKeys = {
  'tasks': LegacyTask.knownKeys,
  'recurringTasks': LegacyRecurringTask.knownKeys,
  'taskSchedule': LegacyScheduleEntry.knownKeys,
  'subtasks': LegacySubtask.knownKeys,
  'areas': LegacyArea.knownKeys,
  'projects': LegacyProject.knownKeys,
  'habits': LegacyHabit.knownKeys,
  'habitCompletions': LegacyHabitCompletion.knownKeys,
  'habitSkipLogs': LegacyHabitSkipLog.knownKeys,
  'financeAccounts': LegacyFinanceAccount.knownKeys,
  'financeCategories': LegacyFinanceCategory.knownKeys,
  'financeTransactions': LegacyFinanceTransaction.knownKeys,
  'financeTransfers': LegacyFinanceTransfer.knownKeys,
};

final RegExp _uuidShape = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);
final RegExp _dateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _dateTime = RegExp(r'^\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}');
final RegExp _hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$');

/// Computes the shape of [source] as a JSON-encodable map with sorted keys.
Map<String, Object?> probeExport(LegacySource source) {
  final rows = <String, List<Map<String, Object?>>>{};
  final nonObject = <String, int>{};
  for (final key in legacyCollectionKeys) {
    final list = <Map<String, Object?>>[];
    for (final row in source.collection(key)) {
      if (row is Map<String, Object?>) {
        list.add(row);
      } else {
        nonObject[key] = (nonObject[key] ?? 0) + 1;
      }
    }
    rows[key] = list;
  }

  final ids = <String, Set<String>>{
    for (final e in rows.entries)
      e.key: {
        for (final r in e.value)
          if (r['id'] is String && (r['id']! as String).isNotEmpty)
            r['id']! as String,
      },
  };

  final idOwners = <String, int>{};
  for (final set in ids.values) {
    for (final id in set) {
      idOwners[id] = (idOwners[id] ?? 0) + 1;
    }
  }

  final collections = <String, Object?>{};
  for (final key in legacyCollectionKeys) {
    collections[key] = _collectionShape(
      key,
      rows[key]!,
      source.collection(key).length,
      nonObject[key] ?? 0,
      source,
    );
  }

  return _sorted({
    'shapeVersion': exportShapeVersion,
    'file': {
      'byteLength': source.byteLength,
      'sha256': source.sha256,
      'gzip': source.wasGzip,
    },
    'version': source.version,
    'exportedAt': source.exportedAt,
    'unknownTopLevelKeys': source.unknownTopLevelKeys,
    'settings': _settingsShape(source.settings),
    'collections': collections,
    'idsSharedAcrossCollections': idOwners.values.where((n) => n > 1).length,
    'orphans': _orphans(rows, ids),
    'duplicates': _duplicates(rows),
    'tags': _tagShape(rows['tasks']!),
    'money': {
      for (final e in _moneyFields.entries)
        for (final f in e.value) '${e.key}.$f': _moneyShape(rows[e.key]!, f),
    },
    'recurring': _recurringShape(rows),
    'habits': _habitShape(rows),
    'tasks': _taskShape(rows),
    'attachments': _attachmentShape(rows['attachments']!),
    'receipts': _receiptShape(rows['financeTransactions']!),
  });
}

/// Pretty JSON text of [probeExport].
String encodeExportShape(Map<String, Object?> shape) =>
    '${const JsonEncoder.withIndent('  ').convert(shape)}\n';

/// A short plain-text summary of [shape] for the terminal. Structure only.
String summarizeExportShape(Map<String, Object?> shape) {
  final out = StringBuffer();
  final file = shape['file']! as Map<String, Object?>;
  out.writeln('TaskFlow export shape (probe v$exportShapeVersion)');
  out.writeln(
      '  version ${shape['version']}, exportedAt ${shape['exportedAt']}');
  out.writeln(
    '  ${file['byteLength']} bytes, gzip ${file['gzip']}, sha256 ${file['sha256']}',
  );
  out.writeln('');
  out.writeln('Collections (rows read):');
  final cols = shape['collections']! as Map<String, Object?>;
  for (final key in legacyCollectionKeys) {
    final c = cols[key]! as Map<String, Object?>;
    final phase = deferredPhase[key];
    out.writeln(
      '  ${key.padRight(22)} ${'${c['count']}'.padLeft(7)}'
      '${phase == null ? '' : '  (deferred to $phase)'}',
    );
  }
  out.writeln('');
  out.writeln('Orphans:');
  for (final e in (shape['orphans']! as Map<String, Object?>).entries) {
    out.writeln('  ${e.key.padRight(40)} ${e.value}');
  }
  out.writeln('');
  out.writeln('Full detail is in the JSON file. It contains no titles, notes, '
      'tags, amounts or ids.');
  return out.toString();
}

// ─── Pieces ────────────────────────────────────────────────────────────────

Map<String, Object?> _collectionShape(
  String key,
  List<Map<String, Object?>> rows,
  int count,
  int nonObject,
  LegacySource source,
) {
  final fieldTypes = <String, Map<String, int>>{};
  for (final row in rows) {
    for (final entry in row.entries) {
      final t = fieldTypes[entry.key] ??= {};
      final tn = _jsType(entry.value);
      t[tn] = (t[tn] ?? 0) + 1;
    }
  }
  // Missing = rows that lack the key entirely.
  for (final t in fieldTypes.values) {
    final present = t.values.fold<int>(0, (a, b) => a + b);
    if (present < rows.length) t['missing'] = rows.length - present;
  }

  final idShape = <String, int>{};
  final seen = <String, int>{};
  for (final row in rows) {
    final id = row['id'];
    final String cls;
    if (id == null) {
      cls = 'missing';
    } else if (id is! String) {
      cls = 'notString';
    } else if (id.isEmpty) {
      cls = 'empty';
    } else if (_uuidShape.hasMatch(id)) {
      cls = 'uuid';
      seen[id] = (seen[id] ?? 0) + 1;
    } else {
      cls = 'other';
      seen[id] = (seen[id] ?? 0) + 1;
    }
    idShape[cls] = (idShape[cls] ?? 0) + 1;
  }
  idShape['duplicateRows'] =
      seen.values.where((n) => n > 1).fold<int>(0, (a, n) => a + n - 1);

  final known = _knownKeys[key];
  final extra = known == null
      ? null
      : (fieldTypes.keys.where((k) => !known.contains(k)).toList()..sort());

  final enums = <String, Object?>{};
  for (final e in _enumFields.entries) {
    if (!e.key.startsWith('$key.')) continue;
    final field = e.key.substring(key.length + 1);
    final tally = <String, int>{};
    for (final row in rows) {
      final v = row[field];
      final String label;
      if (v == null) {
        label = '<null>';
      } else if (v is String && e.value.contains(v)) {
        label = v;
      } else if (v is String && v.isEmpty) {
        label = '<empty>';
      } else {
        label = '<other>';
      }
      tally[label] = (tally[label] ?? 0) + 1;
    }
    enums[field] = tally;
  }

  final dates = <String, Object?>{};
  for (final f in _dateFields[key] ?? const <String>[]) {
    dates[f] = _dateShape(rows, f);
  }
  for (final f in _dateTimeFields[key] ?? const <String>[]) {
    dates[f] = _dateShape(rows, f);
  }

  return {
    'count': count,
    'present': source.hasCollection(key),
    'nonObjectRows': nonObject,
    'approxBytes': jsonEncode(source.collection(key)).length,
    'ids': idShape,
    'fields': fieldTypes,
    'extraKeys': extra,
    'enums': enums,
    'dates': dates,
  };
}

String _jsType(Object? v) => switch (v) {
      null => 'null',
      String() => 'string',
      int() => 'integer',
      double() => 'float',
      bool() => 'boolean',
      List<Object?>() => 'array',
      Map<String, Object?>() => 'object',
      _ => 'other',
    };

Map<String, Object?> _dateShape(List<Map<String, Object?>> rows, String f) {
  final formats = <String, int>{};
  String? min;
  String? max;
  for (final row in rows) {
    final v = row[f];
    final String cls;
    if (!row.containsKey(f)) {
      cls = 'missing';
    } else if (v == null) {
      cls = 'null';
    } else if (v is! String) {
      cls = 'notString';
    } else if (v.isEmpty) {
      cls = 'empty';
    } else if (_dateOnly.hasMatch(v)) {
      cls = LocalDate.tryParse(v) == null ? 'invalidDate' : 'date';
    } else if (_dateTime.hasMatch(v)) {
      cls = v.endsWith('Z')
          ? 'datetimeZ'
          : _hasZone.hasMatch(v)
              ? 'datetimeOffset'
              : 'datetimeNoZone';
    } else {
      cls = 'other';
    }
    formats[cls] = (formats[cls] ?? 0) + 1;
    if (v is String &&
        v.length >= 10 &&
        _dateOnly.hasMatch(v.substring(0, 10))) {
      final day = v.substring(0, 10);
      if (LocalDate.tryParse(day) != null) {
        if (min == null || day.compareTo(min) < 0) min = day;
        if (max == null || day.compareTo(max) > 0) max = day;
      }
    }
  }
  return {'formats': formats, 'minDay': min, 'maxDay': max};
}

Map<String, Object?> _settingsShape(Map<String, Object?>? settings) {
  if (settings == null) return {'present': false};
  return {
    'present': true,
    'keys': settings.keys.toList()..sort(),
    'listLengths': {
      for (final e in settings.entries)
        if (e.value is List<Object?>) e.key: (e.value! as List<Object?>).length,
    },
  };
}

Set<String> _idSet(Map<String, Set<String>> ids, String key) =>
    ids[key] ?? const {};

Map<String, Object?> _orphans(
  Map<String, List<Map<String, Object?>>> rows,
  Map<String, Set<String>> ids,
) {
  int orphans(
    String collection,
    String field,
    String target, {
    bool ignoreEmpty = true,
  }) {
    final targets = _idSet(ids, target);
    var n = 0;
    for (final row in rows[collection]!) {
      final v = row[field];
      if (v is! String) continue;
      if (ignoreEmpty && v.isEmpty) continue;
      if (!targets.contains(v)) n++;
    }
    return n;
  }

  var blockedBy = 0;
  for (final row in rows['tasks']!) {
    final v = row['blockedBy'];
    if (v is List<Object?>) {
      for (final id in v) {
        if (id is String && !_idSet(ids, 'tasks').contains(id)) blockedBy++;
      }
    }
  }

  return {
    'subtasks.taskId -> tasks': orphans('subtasks', 'taskId', 'tasks'),
    'tasks.linkedProjectId -> projects':
        orphans('tasks', 'linkedProjectId', 'projects'),
    'tasks.sectionId -> sections': orphans('tasks', 'sectionId', 'sections'),
    'tasks.blockedBy -> tasks': blockedBy,
    'projects.areaId -> areas': orphans('projects', 'areaId', 'areas'),
    'taskSchedule.recurringId -> recurringTasks':
        orphans('taskSchedule', 'recurringId', 'recurringTasks'),
    'habitCompletions.habitId -> habits':
        orphans('habitCompletions', 'habitId', 'habits'),
    'habitSkipLogs.habitId -> habits':
        orphans('habitSkipLogs', 'habitId', 'habits'),
    'financeTransactions.accountId -> financeAccounts':
        orphans('financeTransactions', 'accountId', 'financeAccounts'),
    'financeTransactions.categoryId -> financeCategories (non-empty)':
        orphans('financeTransactions', 'categoryId', 'financeCategories'),
    'financeTransactions.categoryId empty or missing':
        rows['financeTransactions']!
            .where((r) => (r['categoryId'] ?? '') == '')
            .length,
    'financeTransfers.fromAccountId -> financeAccounts':
        orphans('financeTransfers', 'fromAccountId', 'financeAccounts'),
    'financeTransfers.toAccountId -> financeAccounts':
        orphans('financeTransfers', 'toAccountId', 'financeAccounts'),
    'financeTransfers.chargesAccountId -> financeAccounts':
        orphans('financeTransfers', 'chargesAccountId', 'financeAccounts'),
    'financeTransfers from == to': rows['financeTransfers']!
        .where((r) =>
            r['fromAccountId'] != null &&
            r['fromAccountId'] == r['toAccountId'])
        .length,
  };
}

Map<String, Object?> _duplicates(
  Map<String, List<Map<String, Object?>>> rows,
) {
  int surplus(String collection, List<String> fields) {
    final seen = <String, int>{};
    for (final row in rows[collection]!) {
      final parts = [for (final f in fields) '${row[f]}'];
      final key = parts.join('\u0001');
      seen[key] = (seen[key] ?? 0) + 1;
    }
    return seen.values.where((n) => n > 1).fold<int>(0, (a, n) => a + n - 1);
  }

  return {
    'habitCompletions (habitId, date)':
        surplus('habitCompletions', ['habitId', 'date']),
    'habitSkipLogs (habitId, date)':
        surplus('habitSkipLogs', ['habitId', 'date']),
    'taskSchedule (recurringId, occurrenceDate)':
        surplus('taskSchedule', ['recurringId', 'occurrenceDate']),
    'tasks taskNumber': _duplicateNumbers(rows['tasks']!),
  };
}

int _duplicateNumbers(List<Map<String, Object?>> tasks) {
  final seen = <Object?, int>{};
  for (final t in tasks) {
    final n = t['taskNumber'];
    if (n == null) continue;
    seen[n] = (seen[n] ?? 0) + 1;
  }
  return seen.values.where((n) => n > 1).fold<int>(0, (a, n) => a + n - 1);
}

String _normaliseTag(String tag) => tag.trim().toLowerCase();

Map<String, Object?> _tagShape(List<Map<String, Object?>> tasks) {
  var tasksWithTags = 0;
  var occurrences = 0;
  var empty = 0;
  var padded = 0;
  final raw = <String>{};
  final byNormalised = <String, Set<String>>{};
  for (final task in tasks) {
    final tags = task['tags'];
    if (tags is! List<Object?> || tags.isEmpty) continue;
    tasksWithTags++;
    for (final tag in tags) {
      if (tag is! String) continue;
      occurrences++;
      if (tag.isEmpty) empty++;
      if (tag != tag.trim()) padded++;
      raw.add(tag);
      (byNormalised[_normaliseTag(tag)] ??= {}).add(tag);
    }
  }
  return {
    'tasksWithTags': tasksWithTags,
    'occurrences': occurrences,
    'distinctRaw': raw.length,
    'distinctNormalised': byNormalised.length,
    'normalisedGroupsWithMultipleSpellings':
        byNormalised.values.where((s) => s.length > 1).length,
    'emptyStringTags': empty,
    'tagsWithSurroundingWhitespace': padded,
  };
}

Map<String, Object?> _moneyShape(
  List<Map<String, Object?>> rows,
  String field,
) {
  final classes = <String, int>{};
  var negative = 0;
  var zero = 0;
  void bump(String c) => classes[c] = (classes[c] ?? 0) + 1;
  for (final row in rows) {
    final v = row[field];
    if (v == null) {
      bump('absent');
      continue;
    }
    if (v is! num) {
      bump('notNumber');
      continue;
    }
    final d = v.toDouble();
    if (d.isNaN || d.isInfinite) {
      bump('notFinite');
      continue;
    }
    if (d < 0) negative++;
    if (d == 0) zero++;
    bump(_precisionClass(d));
  }
  return {'precision': classes, 'negative': negative, 'zero': zero};
}

/// How many decimal places a JS number really needs.
String _precisionClass(double d) {
  final shortest = d.abs().toString();
  if (shortest.contains('e') || shortest.contains('E')) return 'exponent';
  final dot = shortest.indexOf('.');
  final places = dot < 0 ? 0 : shortest.length - dot - 1;
  final trimmed = dot >= 0 && shortest.endsWith('.0') ? 0 : places;
  if (trimmed == 0) return 'integer';
  if (trimmed <= 2) return '${trimmed}dp';
  // More than two places: a float artefact (0.1 + 0.2) or genuinely finer
  // than a minor unit (10.005)?
  final scaled = d.abs() * 100;
  final nearest = scaled.roundToDouble();
  return (scaled - nearest).abs() < 1e-6 ? 'floatArtefact' : 'subMinor';
}

Map<String, Object?> _recurringShape(
  Map<String, List<Map<String, Object?>>> rows,
) {
  final templates = rows['recurringTasks']!;
  final names = <String>{
    for (final t in templates)
      if (t['name'] is String) (t['name']! as String).trim().toLowerCase(),
  };
  var materialisedLooking = 0;
  for (final task in rows['tasks']!) {
    final n = task['name'];
    if (n is String && names.contains(n.trim().toLowerCase())) {
      materialisedLooking++;
    }
  }
  final starts = <String, String>{
    for (final t in templates)
      if (t['id'] is String && t['firstDate'] is String)
        t['id']! as String: t['firstDate']! as String,
  };
  var beforeFirst = 0;
  for (final s in rows['taskSchedule']!) {
    final first = starts[s['recurringId']];
    final date = s['occurrenceDate'];
    if (first != null && date is String && date.compareTo(first) < 0) {
      beforeFirst++;
    }
  }
  return {
    'templates': templates.length,
    'inactive': templates.where((t) => t['isActive'] == false).length,
    'autoAdvance': templates.where((t) => t['autoAdvance'] == true).length,
    'tasksWithSameNameAsATemplate': materialisedLooking,
    'scheduleEntriesBeforeFirstDate': beforeFirst,
  };
}

Map<String, Object?> _habitShape(
  Map<String, List<Map<String, Object?>>> rows,
) {
  final habits = rows['habits']!;
  return {
    'total': habits.length,
    'archived': habits.where((h) => h['isArchived'] == true).length,
    'weeklyWithEmptyTargetDays': habits
        .where((h) =>
            h['frequency'] == 'weekly' &&
            (h['targetDays'] is! List<Object?> ||
                (h['targetDays']! as List<Object?>).isEmpty))
        .length,
    'dailyWithTargetDays': habits
        .where((h) =>
            h['frequency'] == 'daily' &&
            h['targetDays'] is List<Object?> &&
            (h['targetDays']! as List<Object?>).isNotEmpty)
        .length,
    'withStoredStreakAboveZero': habits
        .where((h) => h['streak'] is num && (h['streak']! as num) > 0)
        .length,
  };
}

Map<String, Object?> _taskShape(Map<String, List<Map<String, Object?>>> rows) {
  final tasks = rows['tasks']!;
  final completed = tasks.where((t) => t['status'] == 'completed').toList();
  bool blank(Object? v) => v == null || (v is String && v.isEmpty);
  return {
    'total': tasks.length,
    'completed': completed.length,
    'completedWithBlankDueDate':
        completed.where((t) => blank(t['dueDate'])).length,
    'completedWithoutUpdatedAt':
        completed.where((t) => blank(t['updatedAt'])).length,
    'blankDueDate': tasks.where((t) => blank(t['dueDate'])).length,
    'withScheduledFor': tasks.where((t) => !blank(t['scheduledFor'])).length,
    'withReminderAt': tasks.where((t) => !blank(t['reminderAt'])).length,
    'withBothDescriptionAndNotes': tasks
        .where((t) => !blank(t['description']) && !blank(t['notes']))
        .length,
    'withoutTaskNumber': tasks.where((t) => t['taskNumber'] == null).length,
  };
}

Map<String, Object?> _attachmentShape(List<Map<String, Object?>> rows) {
  final blobs = <String, int>{};
  var totalDeclaredBytes = 0;
  for (final row in rows) {
    final b = row['blob'];
    final String cls;
    if (!row.containsKey('blob')) {
      cls = 'missing';
    } else if (b is Map<String, Object?>) {
      cls = b.isEmpty ? 'emptyObject' : 'objectWithKeys';
    } else {
      cls = _jsType(b);
    }
    blobs[cls] = (blobs[cls] ?? 0) + 1;
    final size = row['size'];
    if (size is num) totalDeclaredBytes += size.toInt();
  }
  return {
    'rows': rows.length,
    'blobShapes': blobs,
    'declaredBytesTotal': totalDeclaredBytes,
    'recoverableBytes': 0,
  };
}

Map<String, Object?> _receiptShape(List<Map<String, Object?>> txns) {
  var present = 0;
  var chars = 0;
  var longest = 0;
  for (final t in txns) {
    final r = t['receiptImage'];
    if (r is String && r.isNotEmpty) {
      present++;
      chars += r.length;
      if (r.length > longest) longest = r.length;
    }
  }
  return {
    'transactionsWithReceipt': present,
    'totalChars': chars,
    'longestChars': longest,
  };
}

/// Recursively sorts map keys so the output is byte-stable.
Map<String, Object?> _sorted(Map<String, Object?> m) => {
      for (final k in (m.keys.toList()..sort())) k: _sortValue(m[k]),
    };

Object? _sortValue(Object? v) => switch (v) {
      Map<String, Object?>() => _sorted(v),
      List<Object?>() => [for (final e in v) _sortValue(e)],
      _ => v,
    };
