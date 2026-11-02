/// Export back to the old app's format (P1-T23): `AppData` v2 JSON that the
/// old app's `importAppData` accepts, MERGE-SAFE (see `legacy_schema.dart` for
/// what the old importer does with a file).
///
/// Principles, in order:
///
/// 1. **Lossless for what the importer owns.** Fields with a column come from
///    the column (so an edit made here is exported); everything else comes
///    from `legacy_json`, unchanged; the original text is kept whenever the
///    TaskFlow value still means the same thing (`updatedAt`, `scheduledFor`,
///    `reminderAt`, the `description`/`notes` split, subtask `sortOrder`).
/// 2. **`updatedAt` on every row**, ISO with milliseconds and `Z` like
///    `new Date().toISOString()`, because merge compares it as a string. A
///    row untouched since import keeps its ORIGINAL `updatedAt` text, so the
///    old app does not overwrite its own newer edits with our copy of an old
///    version; a row edited here carries the edit time and wins.
/// 3. **Owned tables only.** No `settings` (the old importer overwrites them
///    wholesale), nothing for tables this app does not write.
/// 4. Rows are never deleted by an import: a deletion made here does not
///    reach the old app.
library;

import 'dart:convert';
import 'dart:io' show GZipCodec;
import 'dart:typed_data';

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:timezone/timezone.dart' as tz;

import '../mapping/mapping_core.dart' show mappingVersion;

import '../mapping/org_tasks/legacy_time.dart';
import '../mapping/org_tasks/tasks_mapper.dart' show combineNotes;
import 'legacy_schema.dart';

/// What an export contains and what it could not carry.
final class LegacyExportReport {
  LegacyExportReport({
    required this.counts,
    required this.rulesWithEndCondition,
    required this.scheduledTimesInvented,
    required this.templateTasksFolded,
    required this.omittedTables,
    this.rowsSkipped = 0,
  });

  /// Rows per exported table.
  final Map<String, int> counts;

  /// Recurrence rules with an end date or occurrence limit: the old app has no
  /// end condition, so the rule would run forever there.
  final int rulesWithEndCondition;

  /// Tasks whose scheduled day was changed here and had no time of day: a
  /// default time (09:00 owner wall clock) was written.
  final int scheduledTimesInvented;

  /// Recurring-series hosts (imported template stand-ins, or tasks made here
  /// with a repeat rule) written as `recurringTasks` rather than `tasks`.
  final int templateTasksFolded;

  /// Old-app tables not written, which Replace mode would wipe.
  final List<String> omittedTables;

  /// Rows that came from the old app but carry no `legacy_json` (an import
  /// that predates the carried fields, then edited here). Exporting them would
  /// make the old app's Merge overwrite fields it has and we do not know, so
  /// they are left out: "n rows skipped, they would overwrite fields in the
  /// old app".
  final int rowsSkipped;

  int get totalRows => counts.values.fold(0, (a, b) => a + b);

  Map<String, Object?> toJson() => {
        'counts': counts,
        'rulesWithEndCondition': rulesWithEndCondition,
        'scheduledTimesInvented': scheduledTimesInvented,
        'templateTasksFolded': templateTasksFolded,
        'omittedTables': omittedTables,
        'rowsSkipped': rowsSkipped,
      };
}

/// The built export: the JSON-ready map plus encoders and the report.
final class LegacyExport {
  LegacyExport(this.data, this.report);

  final Map<String, Object?> data;
  final LegacyExportReport report;

  String get exportedAt => data['exportedAt']! as String;

  /// `taskflow-from-flutter-MERGE-ONLY-<yyyy-mm-dd>.taskflow`. The name says
  /// where it came from and how it may be imported; it is not the old app's
  /// own `taskflow-backup-` name.
  String get fileName =>
      'taskflow-from-flutter-MERGE-ONLY-${exportedAt.substring(0, 10)}'
      '.taskflow';
  String get gzipFileName => '$fileName.gz';

  /// Pretty-printed like the old app's plain download.
  Uint8List toJsonBytes() => Uint8List.fromList(
        utf8.encode(const JsonEncoder.withIndent('  ').convert(data)),
      );

  /// Standard gzip of the compact JSON, like the old `downloadCompressed`
  /// (its import reads `.gz` by file name).
  Uint8List toGzipBytes() =>
      Uint8List.fromList(_gzip.encode(utf8.encode(jsonEncode(data))));
}

final GZipCodec _gzip = GZipCodec();

/// Builds exports from a [TaskFlowDatabase].
final class LegacyExporter {
  LegacyExporter(
    this._db, {
    DateTime Function()? clock,
    String legacyZone = 'Asia/Karachi',
  })  : _clock = clock ?? DateTime.now,
        _zone = legacyLocation(legacyZone);

  final TaskFlowDatabase _db;
  final DateTime Function() _clock;
  final tz.Location _zone;

  /// Reads the database in one consistent snapshot and builds the export.
  Future<LegacyExport> build() => _db.transaction(_build);

  Future<LegacyExport> _build() async {
    final now = _clock().toUtc();

    // ── ledger: legacy ids for rows that came from the old app ───────────
    final legacyIds = <String, String>{};
    // 'table/id' of every imported row, with the mapping version it was
    // imported (or last re-applied) under.
    final ledgerKeys = <String, int>{};
    for (final r in await _q('SELECT legacy_collection AS c, legacy_id AS l, '
        'target_table AS t, target_id AS i, mapping_version AS v '
        'FROM import_records')) {
      final c = r.read<String>('c');
      if (const {
        'tasks',
        'projects',
        'areas',
        'subtasks',
        'recurringTasks',
        'taskSchedule',
      }.contains(c)) {
        legacyIds['${r.read<String>('t')}/${r.read<String>('i')}'] =
            r.read<String>('l');
        ledgerKeys['${r.read<String>('t')}/${r.read<String>('i')}'] =
            r.read<int?>('v') ?? 0;
      }
    }
    String idOf(String table, String id) => legacyIds['$table/$id'] ?? id;

    // A row imported BEFORE the current mapping saved its leftover old fields
    // has no legacy_json, and in the old app's Merge it would replace the whole
    // row and lose fields only the old app knows. A row imported under the
    // current mapping with no legacy_json simply had nothing left to keep
    // (a plain subtask, say) and exports normally.
    var skipped = 0;
    bool unsafe(String table, _RowLike r) {
      final version = ledgerKeys['$table/${r.read<String>('id')}'];
      if (version == null || version >= mappingVersion) return false;
      final text = r.read<String?>('legacy_json');
      if (text != null && text.isNotEmpty) return false;
      skipped++;
      return true;
    }

    // ── areas, projects ───────────────────────────────────────────────────
    final liveAreas = <String>{};
    final areas = <Map<String, Object?>>[];
    for (final r in await _rows('areas')) {
      final id = r.read<String>('id');
      liveAreas.add(id);
      if (unsafe('areas', r)) continue;
      final legacy = _legacy(r);
      areas.add({
        ...legacy,
        'id': idOf('areas', id),
        'name': r.read<String>('name'),
        'color': r.read<String?>('colour') ?? '',
        'description': r.read<String?>('description') ?? '',
        'createdAt': _created(r, legacy),
        'updatedAt': _updated(r, legacy),
      });
    }

    final liveProjects = <String>{};
    final projects = <Map<String, Object?>>[];
    for (final r in await _rows('projects')) {
      final id = r.read<String>('id');
      liveProjects.add(id);
      if (unsafe('projects', r)) continue;
      final legacy = _legacy(r);
      final areaId = r.read<String?>('area_id');
      projects.add({
        ...legacy,
        'id': idOf('projects', id),
        if (areaId != null && liveAreas.contains(areaId))
          'areaId': idOf('areas', areaId)
        else if (legacy['areaId'] is String)
          'areaId': legacy['areaId'],
        'name': r.read<String>('name'),
        'color': r.read<String?>('colour') ?? '',
        'icon': r.read<String?>('icon') ?? '',
        'description': r.read<String?>('description') ?? '',
        'status': _projectStatus(r.read<String>('status')),
        'createdAt': _created(r, legacy),
        'updatedAt': _updated(r, legacy),
      });
    }

    // ── tags per task (live names; link edit times for updatedAt) ─────────
    final tagsByTask = <String, List<String>>{};
    final linkTouched = <String, int>{};
    for (final r in await _q('SELECT tt.task_id AS task, tg.name AS name, '
        'tt.updated_at AS at, tt.deleted_at AS tdel, tg.deleted_at AS gdel '
        'FROM task_tags tt JOIN tags tg ON tg.id = tt.tag_id '
        'ORDER BY tg.name')) {
      final task = r.read<String>('task');
      final at = r.read<int>('at');
      if (at > (linkTouched[task] ?? 0)) linkTouched[task] = at;
      if (r.read<int?>('tdel') == null && r.read<int?>('gdel') == null) {
        (tagsByTask[task] ??= []).add(r.read<String>('name'));
      }
    }

    // ── reminders (pending ones) per task ─────────────────────────────────
    final remindersByTask = <String, List<QueryRowLike>>{};
    for (final r in await _rows('reminders')) {
      if (r.read<int?>('dismissed_at') != null) continue;
      (remindersByTask[r.read<String>('task_id')] ??= []).add(QueryRowLike(
        mode: r.read<String>('mode'),
        offset: r.read<int?>('offset_minutes'),
        date: r.read<String?>('remind_date'),
        minute: r.read<int?>('remind_minute'),
      ));
    }

    // ── tasks ─────────────────────────────────────────────────────────────
    var scheduledInvented = 0;
    final tasks = <Map<String, Object?>>[];
    final taskLegacyId = <String, String>{};
    // A task that carries a recurrence rule is the series' stand-in (the
    // old app has no task row for a series): it goes out as a recurringTasks
    // row only, never also as a plain task (that would show twice there).
    for (final r in await _rows('tasks',
        where: 'is_template = 0 AND id NOT IN '
            '(SELECT task_id FROM recurrence_rules WHERE deleted_at IS NULL)')) {
      final id = r.read<String>('id');
      final legacyId = idOf('tasks', id);
      if (unsafe('tasks', r)) continue;
      taskLegacyId[id] = legacyId;
      final legacy = _legacy(r);

      // description / notes: the original split wins while the combined text
      // is exactly what the importer stored.
      final stored = r.read<String?>('notes');
      final origDesc = legacy['description'] as String?;
      final origNotes = legacy['notes'] as String?;
      String description;
      String notes;
      if ((legacy.containsKey('description') || legacy.containsKey('notes')) &&
          (combineNotes(origDesc, origNotes) ?? '') == (stored ?? '')) {
        description = origDesc ?? '';
        notes = origNotes ?? '';
      } else {
        description = stored ?? '';
        notes = '';
      }

      // tags: original order for tags still present, new ones after.
      final names = tagsByTask[id] ?? const <String>[];
      final origTags = [
        for (final t in (legacy['tags'] as List? ?? const []))
          if (t is String) t,
      ];
      final origKeys = {
        for (final t in origTags)
          if (t.trim().isNotEmpty) t.trim().toLowerCase(),
      };
      final tagsChanged = {for (final n in names) n.trim().toLowerCase()}
              .difference(origKeys)
              .isNotEmpty ||
          origKeys.difference(
              {for (final n in names) n.trim().toLowerCase()}).isNotEmpty;

      // Unchanged set: the original list verbatim (spelling, order, blanks).
      final tags = tagsChanged ? _orderTags(names, origTags) : origTags;

      var updatedMs = r.read<int>('updated_at');
      if (tagsChanged && (linkTouched[id] ?? 0) > updatedMs) {
        updatedMs = linkTouched[id]!;
      }
      final updated = _updated(r, legacy, millis: updatedMs);

      final projectId = r.read<String?>('project_id');
      final scheduled = _scheduledFor(
        legacy['scheduledFor'] as String?,
        r.read<String?>('scheduled_date'),
        onInvented: () => scheduledInvented++,
      );

      final row = <String, Object?>{
        ...legacy,
        'id': legacyId,
        'name': r.read<String>('title'),
        'description': description,
        'status': r.read<String>('status'),
        'priority': r.read<String>('priority'),
        'category': r.read<String?>('category') ?? '',
        'assignee': (legacy['assignee'] as String?) ?? '',
        'dueDate': r.read<String?>('due_date') ?? '',
        'tags': tags,
        'timeLogged': (legacy['timeLogged'] as num?) ?? 0,
        'timeEstimate': r.read<int?>('estimate_minutes') ?? 0,
        'scheduledFor': scheduled,
        'notes': notes,
        'createdAt': _created(r, legacy),
        'updatedAt': updated,
      };
      // Optional fields: drop what the column says is gone, keep the rest.
      row.remove('startDate');
      final start = r.read<String?>('start_date');
      if (start != null) row['startDate'] = start;
      row.remove('isPinned');
      if (r.read<int>('is_pinned') == 1 || legacy.containsKey('isPinned')) {
        row['isPinned'] = r.read<int>('is_pinned') == 1;
      }
      row.remove('linkedProjectId');
      if (projectId != null && liveProjects.contains(projectId)) {
        row['linkedProjectId'] = idOf('projects', projectId);
      } else if (projectId == null &&
          legacy['linkedProjectId'] is String &&
          _untouchedSinceImport(r, legacy)) {
        // A pointer to a project that was not in the import (it has no column
        // to live in) is carried while the task is as imported. Once the task
        // is edited here a missing link means the link was cleared, and the
        // export must say so rather than revive the old pointer.
        row['linkedProjectId'] = legacy['linkedProjectId'];
      }
      // An imported task without a number in the old app stays without one;
      // a task made here gets its numeric part.
      final n = legacy.isNotEmpty && !legacy.containsKey('taskNumber')
          ? null
          : _taskNumber(r.read<String>('task_number'), legacy);
      if (n != null) row['taskNumber'] = n;
      row.remove('reminderAt');
      final reminder = _reminderAt(
        remindersByTask[id] ?? const [],
        r.read<String?>('due_date'),
        r.read<int?>('due_time_minute'),
        legacy['reminderAt'] as String?,
      );
      if (reminder != null) row['reminderAt'] = reminder;
      tasks.add(row);
    }

    // ── subtasks ──────────────────────────────────────────────────────────
    final subRows = <Map<String, Object?>>[];
    final subsByTask = <String, List<Map<String, Object?>>>{};
    for (final r in await _rows('subtasks')) {
      final taskId = r.read<String>('task_id');
      final legacyTask = taskLegacyId[taskId];
      if (legacyTask == null) continue; // parent not exported (a template)
      if (unsafe('subtasks', r)) continue;
      final legacy = _legacy(r);
      final row = <String, Object?>{
        ...legacy,
        'id': idOf('subtasks', r.read<String>('id')),
        'taskId': legacyTask,
        'name': r.read<String>('title'),
        'isDone': r.read<int>('done') == 1,
        'sortOrder': r.read<int>('position'),
        'createdAt': _created(r, legacy),
        'updatedAt': _updated(r, legacy),
      };
      subRows.add(row);
      (subsByTask[taskId] ??= []).add({
        'row': row,
        'position': r.read<int>('position'),
        'legacySort': legacy['sortOrder'],
      });
    }
    // Restore the original sortOrder numbers while the order is unchanged.
    for (final group in subsByTask.values) {
      final byPos = [...group]..sort(
          (a, b) => (a['position']! as int).compareTo(b['position']! as int));
      final allLegacy = byPos.every((g) => g['legacySort'] is num);
      if (!allLegacy) continue;
      final sorted = [...byPos]..sort((a, b) =>
          (a['legacySort']! as num).compareTo(b['legacySort']! as num));
      var same = true;
      for (var i = 0; i < byPos.length; i++) {
        if (!identical(byPos[i], sorted[i])) same = false;
      }
      if (same) {
        for (final g in byPos) {
          (g['row']! as Map<String, Object?>)['sortOrder'] = g['legacySort'];
        }
      }
    }

    // ── recurrence ────────────────────────────────────────────────────────
    final ruleLegacy = <String, String>{};
    final recurring = <Map<String, Object?>>[];
    var endConditions = 0;
    var folded = 0;
    for (final r
        in await _q('SELECT r.*, h.title AS h_title, h.priority AS h_priority, '
            'h.category AS h_category, h.updated_at AS h_updated, '
            'h.is_template AS h_template '
            'FROM recurrence_rules r JOIN tasks h ON h.id = r.task_id '
            'WHERE r.deleted_at IS NULL AND h.deleted_at IS NULL '
            'ORDER BY r.id')) {
      final id = r.read<String>('id');
      if (unsafe('recurrence_rules', r)) continue;
      final legacy = _legacy(r);
      final legacyId = idOf('recurrence_rules', id);
      ruleLegacy[id] = legacyId;
      if (r.read<String>('end_kind') != 'never') endConditions++;
      folded++;
      final frequency = Frequency.values
          .where((f) =>
              f.dbValue == r.read<String>('frequency') ||
              f.name == r.read<String>('frequency'))
          .firstOrNull;
      final freq = frequency ?? Frequency.daily;
      final ms = [r.read<int>('updated_at'), r.read<int>('h_updated')]
          .reduce((a, b) => a > b ? a : b);
      recurring.add({
        ...legacy,
        'id': legacyId,
        'name': r.read<String>('h_title'),
        'frequency': freq.dbValue,
        'interval': freq == Frequency.custom
            ? r.read<int>('interval')
            : ((legacy['interval'] as num?) ?? 1),
        'firstDate': r.read<String>('start_date'),
        'category': r.read<String?>('h_category') ??
            (legacy['category'] as String?) ??
            '',
        'priority': r.read<String>('h_priority'),
        'assignee': (legacy['assignee'] as String?) ?? '',
        'isActive': r.read<int?>('paused_at') == null,
        'createdAt': _created(r, legacy),
        'updatedAt': _updated(r, legacy, millis: ms),
      });
    }

    final schedule = <Map<String, Object?>>[];
    for (final r in await _q('SELECT o.* FROM recurrence_overrides o '
        'JOIN recurrence_rules r ON r.id = o.rule_id '
        'WHERE o.deleted_at IS NULL AND r.deleted_at IS NULL '
        'ORDER BY o.rule_id, o.occurrence_date')) {
      final rule = ruleLegacy[r.read<String>('rule_id')];
      if (rule == null) continue;
      final id = r.read<String>('id');
      final ms = r.read<int>('updated_at');
      schedule.add({
        'id': idOf('recurrence_overrides', id),
        'recurringId': rule,
        'occurrenceDate': r.read<String>('occurrence_date'),
        'status': r.read<String?>('status') ?? 'not_started',
        'overridePriority': r.read<String?>('priority'),
        'overrideAssignee': null,
        'overrideDate': r.read<String?>('rescheduled_to'),
        'notes': r.read<String?>('notes') ?? '',
        'createdAt': _iso(createdAtFrom(
          id: id,
          legacyJson: null,
          updatedAtMillis: ms,
        ).millisecondsSinceEpoch),
        'updatedAt': _iso(ms),
      });
    }

    final data = <String, Object?>{
      'version': 2,
      // Millisecond precision like `new Date().toISOString()`.
      'exportedAt': _iso(now.millisecondsSinceEpoch),
      'tasks': tasks,
      'recurringTasks': recurring,
      'taskSchedule': schedule,
      'subtasks': subRows,
      'badges': <Object?>[],
      'areas': areas,
      'projects': projects,
      'exportedBy': 'taskflow-flutter',
      'mergeOnly': true,
      'omittedTables': omittedLegacyTables,
      'notice': 'Import this file in the old app with MERGE, never Replace. '
          'Replace clears every table first, including the ones this file '
          'does not contain.',
    };
    return LegacyExport(
      data,
      LegacyExportReport(
        counts: {
          'tasks': tasks.length,
          'subtasks': subRows.length,
          'recurringTasks': recurring.length,
          'taskSchedule': schedule.length,
          'areas': areas.length,
          'projects': projects.length,
        },
        rulesWithEndCondition: endConditions,
        scheduledTimesInvented: scheduledInvented,
        templateTasksFolded: folded,
        omittedTables: omittedLegacyTables,
        rowsSkipped: skipped,
      ),
    );
  }

  // ── helpers ─────────────────────────────────────────────────────────────

  Future<List<_Row>> _q(String sql) async =>
      [for (final r in await _db.customSelect(sql).get()) _Row(r)];

  Future<List<_Row>> _rows(String table, {String? where}) =>
      _q('SELECT * FROM $table WHERE deleted_at IS NULL'
          '${where == null ? '' : ' AND $where'} ORDER BY id');

  static Map<String, Object?> _legacy(_RowLike r) {
    final text = r.read<String?>('legacy_json');
    if (text == null || text.isEmpty) return {};
    try {
      final d = jsonDecode(text);
      if (d is Map<String, Object?>) return d;
    } on FormatException {
      // Opaque carrier of unknown shape: ignore.
    }
    return {};
  }

  static String _iso(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

  /// The original text when it still names the same instant.
  static String _updated(_RowLike r, Map<String, Object?> legacy,
      {int? millis}) {
    final ms = millis ?? r.read<int>('updated_at');
    final orig = legacy['updatedAt'];
    if (orig is String && parseLegacyInstantMillis(orig) == ms) return orig;
    return _iso(ms);
  }

  static String _created(_RowLike r, Map<String, Object?> legacy) {
    final orig = legacy['createdAt'];
    if (orig is String && parseLegacyInstantMillis(orig) != null) return orig;
    final created = createdAtFrom(
      id: r.read<String>('id'),
      legacyJson: null,
      updatedAtMillis: r.read<int>('updated_at'),
    );
    return _iso(created.millisecondsSinceEpoch);
  }

  /// The row still has the `updated_at` it was imported with.
  static bool _untouchedSinceImport(_RowLike r, Map<String, Object?> legacy) {
    final orig = legacy['updatedAt'];
    return orig is String &&
        parseLegacyInstantMillis(orig) == r.read<int>('updated_at');
  }

  static String _projectStatus(String s) =>
      legacyProjectStatuses.contains(s) ? s : 'active';

  static List<String> _orderTags(List<String> live, List<String> original) {
    final remaining = [...live];
    final out = <String>[];
    for (final o in original) {
      final key = o.trim().toLowerCase();
      final i = remaining.indexWhere((n) => n.trim().toLowerCase() == key);
      if (i >= 0) {
        out.add(remaining.removeAt(i));
      }
    }
    out.addAll(remaining);
    return out;
  }

  static int? _taskNumber(String number, Map<String, Object?> legacy) {
    final orig = legacy['taskNumber'];
    if (orig is num) return orig.toInt();
    final tail = number.contains('-') ? number.split('-').last : number;
    return int.tryParse(tail);
  }

  /// `scheduledFor`: the original while its day is unchanged, null when the
  /// day was cleared, otherwise the new day at the original time of day (or
  /// 09:00) on the owner's wall clock, as the UTC instant the old planner
  /// stores.
  String? _scheduledFor(
    String? original,
    String? scheduledDate, {
    required void Function() onInvented,
  }) {
    if (scheduledDate == null) return null;
    final date = LocalDate.tryParse(scheduledDate);
    if (date == null) return original;
    if (original != null && legacyDateInZone(original, _zone) == date) {
      return original;
    }
    final moment = original == null ? null : legacyLocalMoment(original, _zone);
    if (moment == null) onInvented();
    final minute = moment?.minute ?? 9 * 60;
    return _instant(date, minute);
  }

  String _instant(LocalDate date, int minute) => tz.TZDateTime(
        _zone,
        date.year,
        date.month,
        date.day,
        minute ~/ 60,
        minute % 60,
      ).toUtc().toIso8601String();

  /// The earliest pending reminder as an instant. The original text is kept
  /// when it names the same moment.
  String? _reminderAt(
    List<QueryRowLike> reminders,
    String? dueDate,
    int? dueMinute,
    String? original,
  ) {
    DateTime? best;
    for (final r in reminders) {
      DateTime? at;
      if (r.mode == 'absolute' && r.date != null && r.minute != null) {
        final d = LocalDate.tryParse(r.date!);
        if (d != null) at = _utcOf(d, r.minute!);
      } else if (dueDate != null && dueMinute != null) {
        final d = LocalDate.tryParse(dueDate);
        if (d != null) {
          final offset = r.mode == 'before_due' ? (r.offset ?? 0) : 0;
          at = _utcOf(d, dueMinute - offset);
        }
      }
      if (at != null && (best == null || at.isBefore(best))) best = at;
    }
    if (best == null) return null;
    if (original != null &&
        parseLegacyInstantMillis(original) == best.millisecondsSinceEpoch) {
      return original;
    }
    return best.toIso8601String();
  }

  DateTime _utcOf(LocalDate d, int minute) {
    final base = tz.TZDateTime(_zone, d.year, d.month, d.day)
        .add(Duration(minutes: minute));
    return base.toUtc();
  }
}

/// A pending reminder, reduced to what the export needs.
final class QueryRowLike {
  const QueryRowLike({
    required this.mode,
    required this.offset,
    required this.date,
    required this.minute,
  });
  final String mode;
  final int? offset;
  final String? date;
  final int? minute;
}

abstract interface class _RowLike {
  T read<T>(String name);
}

final class _Row implements _RowLike {
  _Row(this._r);
  final dynamic _r;
  @override
  // ignore: avoid_dynamic_calls
  T read<T>(String name) => _r.read<T>(name) as T;
}
