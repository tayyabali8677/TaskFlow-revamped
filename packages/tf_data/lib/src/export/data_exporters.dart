/// The exporters over the live database (P7-T38): full JSON, the schedule as
/// an iCalendar file, and CSV per module.
///
/// This is an export of YOUR data from this app. It reads and never writes,
/// and it builds the whole file in memory ([ExportArtifact]); the caller
/// saves it with one call after the build finished, so a cancelled or failed
/// export leaves no file behind.
///
/// Rows that were deleted (tombstones) are not part of "your data" and are
/// left out unless the run asks for them (JSON only).
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../backup/backup_format.dart' show canonicalJson;
import '../backup/canonical_dump.dart';
import '../database.dart';
import '../registry/table_registry.dart';
import 'pdf_fonts.dart';
import 'print_exporters.dart';
import 'statement_exporters.dart';
import 'trend_exporters.dart';

/// Stable exporter ids, as stored in tests and mapped to text by the screen.
abstract final class ExportIds {
  static const String jsonFull = 'json-full';
  static const String icsSchedule = 'ics-schedule';
  static const String csvTasks = 'csv-tasks';
  static const String csvProjects = 'csv-projects';
  static const String csvHabits = 'csv-habits';
  static const String csvNotes = 'csv-notes';
  static const String csvTransactions = 'csv-transactions';

  /// Section keys of [ExporterSpec.group].
  static const String groupEverything = 'everything';
  static const String groupCalendar = 'calendar';
  static const String groupSpreadsheet = 'spreadsheet';
}

/// The `format` marker of the full export, so a file can be recognised.
const String dataExportFormatName = 'taskflow-export';

/// The envelope version this build writes.
const int dataExportFormatVersion = 1;

/// Every exporter, in display order.
ExporterRegistry buildExporterRegistry(
  TaskFlowDatabase db, {
  bool compressPdf = true,
  PdfFontSet? pdfFonts,
}) {
  final exporter = DataExporter(db);
  final print = PrintExporters(db, compress: compressPdf, fonts: pdfFonts);
  final statements =
      StatementExporters(db, compress: compressPdf, fonts: pdfFonts);
  final trends = TrendExporters(db);
  return ExporterRegistry([
    ExporterSpec(
      id: ExportIds.jsonFull,
      format: ExportFormat.json,
      group: ExportIds.groupEverything,
      build: exporter.fullJson,
    ),
    ExporterSpec(
      id: ExportIds.icsSchedule,
      format: ExportFormat.ics,
      group: ExportIds.groupCalendar,
      build: exporter.scheduleIcs,
    ),
    ExporterSpec(
      id: ExportIds.csvTasks,
      format: ExportFormat.csv,
      group: ExportIds.groupSpreadsheet,
      build: exporter.tasksCsv,
    ),
    ExporterSpec(
      id: ExportIds.csvProjects,
      format: ExportFormat.csv,
      group: ExportIds.groupSpreadsheet,
      build: exporter.projectsCsv,
    ),
    ExporterSpec(
      id: ExportIds.csvHabits,
      format: ExportFormat.csv,
      group: ExportIds.groupSpreadsheet,
      build: exporter.habitsCsv,
    ),
    ExporterSpec(
      id: ExportIds.csvNotes,
      format: ExportFormat.csv,
      group: ExportIds.groupSpreadsheet,
      build: exporter.notesCsv,
    ),
    ExporterSpec(
      id: ExportIds.csvTransactions,
      format: ExportFormat.csv,
      group: ExportIds.groupSpreadsheet,
      build: exporter.transactionsCsv,
    ),
    ExporterSpec(
      id: PrintExportIds.taskPdf,
      format: ExportFormat.pdf,
      group: PrintExportIds.groupPrint,
      build: print.taskPdf,
    ),
    ExporterSpec(
      id: PrintExportIds.weekPdf,
      format: ExportFormat.pdf,
      group: PrintExportIds.groupPrint,
      build: print.weekPdf,
    ),
    ExporterSpec(
      id: PrintExportIds.dashboardPdf,
      format: ExportFormat.pdf,
      group: PrintExportIds.groupPrint,
      build: print.dashboardPdf,
    ),
    ExporterSpec(
      id: PrintExportIds.standupText,
      format: ExportFormat.text,
      group: PrintExportIds.groupPrint,
      build: print.standupText,
    ),
    ExporterSpec(
      id: StatementExportIds.pdf,
      format: ExportFormat.pdf,
      group: StatementExportIds.group,
      build: statements.pdf,
    ),
    ExporterSpec(
      id: StatementExportIds.csv,
      format: ExportFormat.csv,
      group: StatementExportIds.group,
      build: statements.csv,
    ),
    ExporterSpec(
      id: TrendExportIds.csv,
      format: ExportFormat.csv,
      group: TrendExportIds.group,
      build: trends.csv,
    ),
  ]);
}

/// What there is to export, for the screen's overview. Counts of live rows.
final class ExportOverview {
  const ExportOverview({
    required this.tasks,
    required this.scheduled,
    required this.projects,
    required this.habits,
    required this.notes,
    required this.transactions,
  });

  final int tasks;

  /// Tasks that would become calendar events.
  final int scheduled;
  final int projects;
  final int habits;
  final int notes;
  final int transactions;

  int get total => tasks + projects + habits + notes + transactions;
}

final class DataExporter {
  DataExporter(this._db);

  final TaskFlowDatabase _db;

  // ── overview ─────────────────────────────────────────────────────────────

  Future<ExportOverview> overview() async {
    Future<int> count(String sql) async =>
        (await _db.customSelect(sql).getSingle()).read<int>('n');
    return ExportOverview(
      tasks: await count(
        'SELECT COUNT(*) AS n FROM tasks WHERE deleted_at IS NULL '
        'AND is_template = 0 AND is_archived = 0',
      ),
      scheduled: await count(
        'SELECT COUNT(*) AS n FROM tasks WHERE deleted_at IS NULL '
        'AND is_template = 0 AND is_archived = 0 '
        'AND (scheduled_date IS NOT NULL OR due_date IS NOT NULL)',
      ),
      projects: await count(
        'SELECT COUNT(*) AS n FROM projects WHERE deleted_at IS NULL',
      ),
      habits: await count(
        'SELECT COUNT(*) AS n FROM habits WHERE deleted_at IS NULL',
      ),
      notes: await count(
        'SELECT COUNT(*) AS n FROM notes WHERE deleted_at IS NULL',
      ),
      transactions: await count(
        'SELECT COUNT(*) AS n FROM transactions WHERE deleted_at IS NULL',
      ),
    );
  }

  // ── full JSON ────────────────────────────────────────────────────────────

  /// The tables a full export carries: everything that replicates, which is
  /// the user's data. This install's own bookkeeping (device row, sync state,
  /// registrations, the import ledger) is not data and stays out.
  List<String> get fullExportTables {
    final byName = {for (final s in schemaTables) s.name: s};
    return [
      for (final t in backupTablesInInsertOrder())
        if (byName[t]?.replicates ?? false) t,
    ];
  }

  Future<ExportArtifact> fullJson(ExportContext ctx) async {
    final tables = fullExportTables;
    final out = <String, List<Map<String, Object?>>>{};
    var total = 0;
    for (var i = 0; i < tables.length; i++) {
      ctx.cancellation.throwIfCancelled();
      ctx.report(i, tables.length, tables[i]);
      final rows = await _liveRows(tables[i], ctx.options.includeDeleted);
      out[tables[i]] = rows;
      total += rows.length;
    }
    ctx.cancellation.throwIfCancelled();
    ctx.report(tables.length, tables.length);
    final doc = <String, Object?>{
      'format': dataExportFormatName,
      'formatVersion': dataExportFormatVersion,
      'schemaVersion': _db.schemaVersion,
      'exportedAt': ctx.now.toUtc().toIso8601String(),
      'includeDeleted': ctx.options.includeDeleted,
      'counts': {for (final e in out.entries) e.key: e.value.length},
      'tables': out,
    };
    // Canonical JSON: sorted keys, blobs as {"$blob": base64}. One value has
    // one encoding, so two exports of the same data are byte-identical.
    final bytes = Uint8List.fromList(utf8.encode(canonicalJson(doc)));
    return ExportArtifact(
      fileName: exportFileName('data', ExportFormat.json, ctx.now),
      mimeType: ExportFormat.json.mimeType,
      bytes: bytes,
      recordCount: total,
      counts: {for (final e in out.entries) e.key: e.value.length},
    );
  }

  Future<List<Map<String, Object?>>> _liveRows(
    String table,
    bool includeDeleted,
  ) async {
    final cols = await _db.columnsOf(table);
    final hasDeleted = cols.any((c) => c.name == 'deleted_at');
    final pk = cols.where((c) => c.primaryKeyPosition > 0).toList()
      ..sort((a, b) => a.primaryKeyPosition.compareTo(b.primaryKeyPosition));
    final order = (pk.isEmpty ? cols : pk).map((c) => quoteIdent(c.name));
    final where =
        hasDeleted && !includeDeleted ? ' WHERE deleted_at IS NULL' : '';
    final rows = await _db
        .customSelect(
          'SELECT * FROM ${quoteIdent(table)}$where ORDER BY ${order.join(', ')}',
        )
        .get();
    return [for (final r in rows) Map<String, Object?>.of(r.data)];
  }

  // ── ICS ──────────────────────────────────────────────────────────────────

  Future<ExportArtifact> scheduleIcs(ExportContext ctx) async {
    ctx.report(0, 2, 'read');
    final projects = await _projectNames();
    ctx.cancellation.throwIfCancelled();
    final rows = await (_db.select(_db.tasks)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.isTemplate.equals(false) &
                t.isArchived.equals(false),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    ctx.cancellation.throwIfCancelled();
    ctx.report(1, 2, 'build');
    final calendar = icsCalendarForTasks(
      [
        for (final t in rows)
          IcsTaskInput(
            id: t.id,
            title: t.title,
            notes: t.notes,
            status: t.status,
            projectName: projects[t.projectId],
            dueDate: t.dueDate,
            dueTimeMinute: t.dueTimeMinute,
            scheduledDate: t.scheduledDate,
            scheduledStartMinute: t.scheduledStartMinute,
            estimateMinutes: t.estimateMinutes,
            updatedAt:
                DateTime.fromMillisecondsSinceEpoch(t.updatedAt, isUtc: true),
          ),
      ],
      name: 'TaskFlow',
      dueLabel: ctx.options.dueLabel,
    );
    final text = calendar.build(ctx.now.toUtc());
    ctx.report(2, 2);
    return ExportArtifact(
      fileName: exportFileName('schedule', ExportFormat.ics, ctx.now),
      mimeType: ExportFormat.ics.mimeType,
      bytes: Uint8List.fromList(utf8.encode(text)),
      recordCount: calendar.events.length,
      counts: {'events': calendar.events.length},
    );
  }

  Future<Map<String?, String>> _projectNames() async {
    final rows = await (_db.select(_db.projects)
          ..where((p) => p.deletedAt.isNull()))
        .get();
    return {for (final p in rows) p.id: p.name};
  }

  // ── CSV ──────────────────────────────────────────────────────────────────

  ExportArtifact _csv(
    ExportContext ctx,
    String kind,
    List<String> header,
    List<List<Object?>> rows,
  ) {
    final bytes = encodeCsvBytes(
      [header, ...rows],
      CsvOptions(utf8Bom: ctx.options.csvUtf8Bom),
    );
    return ExportArtifact(
      fileName: exportFileName(kind, ExportFormat.csv, ctx.now),
      mimeType: ExportFormat.csv.mimeType,
      bytes: bytes,
      recordCount: rows.length,
      counts: {kind: rows.length},
    );
  }

  static String? _hhmm(int? minuteOfDay) => minuteOfDay == null
      ? null
      : '${(minuteOfDay ~/ 60).toString().padLeft(2, '0')}:'
          '${(minuteOfDay % 60).toString().padLeft(2, '0')}';

  static String? _instant(int? epochMillis) => epochMillis == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(epochMillis, isUtc: true)
          .toIso8601String();

  Future<ExportArtifact> tasksCsv(ExportContext ctx) async {
    ctx.report(0, 3, 'read');
    final projects = await _projectNames();
    ctx.cancellation.throwIfCancelled();
    final tagNames = await _tagNamesByTask();
    ctx.cancellation.throwIfCancelled();
    ctx.report(1, 3, 'read');
    final rows = await (_db.select(_db.tasks)
          ..where(
            (t) => t.deletedAt.isNull() & t.isTemplate.equals(false),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.taskNumber)]))
        .get();
    ctx.cancellation.throwIfCancelled();
    ctx.report(2, 3, 'build');
    final out = _csv(
      ctx,
      'tasks',
      const [
        'number',
        'title',
        'status',
        'priority',
        'project',
        'tags',
        'start_date',
        'scheduled_date',
        'scheduled_time',
        'due_date',
        'due_time',
        'estimate_minutes',
        'completed_at',
        'archived',
        'notes',
        'updated_at',
      ],
      [
        for (final t in rows)
          [
            t.taskNumber,
            t.title,
            t.status.dbValue,
            t.priority.dbValue,
            projects[t.projectId],
            (tagNames[t.id] ?? const <String>[]).join('; '),
            t.startDate?.toString(),
            t.scheduledDate?.toString(),
            _hhmm(t.scheduledStartMinute),
            t.dueDate?.toString(),
            _hhmm(t.dueTimeMinute),
            t.estimateMinutes,
            _instant(t.completedAt),
            t.isArchived,
            t.notes,
            _instant(t.updatedAt),
          ],
      ],
    );
    ctx.report(3, 3);
    return out;
  }

  Future<Map<String, List<String>>> _tagNamesByTask() async {
    final tags =
        await (_db.select(_db.tags)..where((t) => t.deletedAt.isNull())).get();
    final names = {for (final t in tags) t.id: t.name};
    final links = await (_db.select(_db.taskTags)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final out = <String, List<String>>{};
    for (final l in links) {
      final n = names[l.tagId];
      if (n != null) (out[l.taskId] ??= []).add(n);
    }
    for (final v in out.values) {
      v.sort();
    }
    return out;
  }

  Future<ExportArtifact> projectsCsv(ExportContext ctx) async {
    ctx.report(0, 2, 'read');
    final areas = {
      for (final a in await (_db.select(_db.areas)
            ..where((a) => a.deletedAt.isNull()))
          .get())
        a.id: a.name,
    };
    ctx.cancellation.throwIfCancelled();
    final rows = await (_db.select(_db.projects)
          ..where((p) => p.deletedAt.isNull())
          ..orderBy([(p) => OrderingTerm.asc(p.name)]))
        .get();
    ctx.cancellation.throwIfCancelled();
    final out = _csv(
      ctx,
      'projects',
      const [
        'name',
        'status',
        'area',
        'start_date',
        'due_date',
        'archived',
        'description',
      ],
      [
        for (final p in rows)
          [
            p.name,
            p.status,
            areas[p.areaId],
            p.startDate?.toString(),
            p.dueDate?.toString(),
            p.archived,
            p.description,
          ],
      ],
    );
    ctx.report(2, 2);
    return out;
  }

  Future<ExportArtifact> habitsCsv(ExportContext ctx) async {
    ctx.report(0, 1, 'read');
    final rows = await (_db.select(_db.habits)
          ..where((h) => h.deletedAt.isNull())
          ..orderBy([(h) => OrderingTerm.asc(h.name)]))
        .get();
    ctx.cancellation.throwIfCancelled();
    final out = _csv(
      ctx,
      'habits',
      const ['name', 'schedule_days', 'start_date', 'archived', 'description'],
      [
        for (final h in rows)
          [
            h.name,
            h.scheduleDays,
            h.startDate.toString(),
            h.archived,
            h.description,
          ],
      ],
    );
    ctx.report(1, 1);
    return out;
  }

  Future<ExportArtifact> notesCsv(ExportContext ctx) async {
    ctx.report(0, 2, 'read');
    final folders = {
      for (final f in await (_db.select(_db.noteFolders)
            ..where((f) => f.deletedAt.isNull()))
          .get())
        f.id: f.name,
    };
    ctx.cancellation.throwIfCancelled();
    final rows = await (_db.select(_db.notes)
          ..where((n) => n.deletedAt.isNull())
          ..orderBy([
            (n) => OrderingTerm.asc(n.title),
            (n) => OrderingTerm.asc(n.id)
          ]))
        .get();
    ctx.cancellation.throwIfCancelled();
    ctx.report(1, 2, 'build');
    final out = _csv(
      ctx,
      'notes',
      const ['title', 'folder', 'pinned', 'created_at', 'updated_at', 'text'],
      [
        for (final n in rows)
          [
            n.title,
            folders[n.folderId],
            n.pinned,
            _instant(n.createdAt),
            _instant(n.updatedAt),
            // The note is stored as an editor document; a spreadsheet wants
            // the words.
            NoteDocument.tryParse(n.body, format: n.bodyFormat)?.plainText ??
                n.body,
          ],
      ],
    );
    ctx.report(2, 2);
    return out;
  }

  Future<ExportArtifact> transactionsCsv(ExportContext ctx) async {
    ctx.report(0, 3, 'read');
    final accounts = {
      for (final a in await (_db.select(_db.accounts)
            ..where((a) => a.deletedAt.isNull()))
          .get())
        a.id: a.name,
    };
    final categories = {
      for (final c in await (_db.select(_db.financeCategories)
            ..where((c) => c.deletedAt.isNull()))
          .get())
        c.id: c.name,
    };
    ctx.cancellation.throwIfCancelled();
    ctx.report(1, 3, 'read');
    final rows = await (_db.select(_db.transactions)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.asc(t.date),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    ctx.cancellation.throwIfCancelled();
    ctx.report(2, 3, 'build');
    final out = _csv(
      ctx,
      'transactions',
      const [
        'date',
        'type',
        'amount',
        'currency',
        'account',
        'category',
        'description',
        'voided',
        'corrects_id',
        'reverses_id',
        'id',
      ],
      [
        for (final t in rows)
          [
            t.date.toString(),
            t.entryType,
            // Exact decimal text from integer minor units: money is never a
            // double. Amounts are positive (the type says in or out), so
            // the formula guard never meets a leading minus.
            Money(t.amountMinor, t.currency)
                .format(withSymbol: false, withGrouping: false),
            t.currency.code,
            accounts[t.accountId],
            categories[t.categoryId],
            t.description,
            t.voidedAt != null,
            t.supersedesId,
            t.reversesId,
            t.id,
          ],
      ],
    );
    ctx.report(3, 3);
    return out;
  }
}
