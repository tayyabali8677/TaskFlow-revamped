/// The print outputs (P7-T39): task PDF, weekly print planner, dashboard
/// export and standup text, as exporters of the unified export framework.
///
/// Each one reads the live database (never writes), turns the rows into the
/// plain inputs of `tf_domain`'s print layouts, and builds the file in memory.
/// Progress is reported per step and the cancellation flag is checked between
/// steps, so the same progress, cancel and one-save path as JSON, ICS and CSV
/// applies. Rows that were deleted, archived or are templates are not
/// printed.
///
/// Choices made without asking (decisions P7-P1 to P7-P4): the week starts on
/// Monday; "open" means not completed and not cancelled; "doing today" is open
/// tasks due or scheduled today plus everything in progress; "blockers" are
/// open tasks on hold.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'pdf_fonts.dart';
import 'pdf_writer.dart';

/// Stable ids of the print exporters.
abstract final class PrintExportIds {
  static const String taskPdf = 'pdf-tasks';
  static const String weekPdf = 'pdf-week';
  static const String dashboardPdf = 'pdf-dashboard';
  static const String standupText = 'txt-standup';

  static const String groupPrint = 'print';
}

LocalDate _localToday(DateTime now) => LocalDate(now.year, now.month, now.day);

LocalDate _dayOf(int wallClockMillis) {
  final d = DateTime.fromMillisecondsSinceEpoch(wallClockMillis);
  return LocalDate(d.year, d.month, d.day);
}

bool _open(TaskRow t) =>
    t.status != TaskStatus.completed && t.status != TaskStatus.cancelled;

/// `script-arabic`, `script-cjk`, `script-other` for each script in [doc]
/// that the PDF font cannot draw.
List<String> scriptWarnings(PrintDocument doc, {PdfFontSet? fonts}) => [
      for (final s
          in unsupportedScripts(doc.allText, canDraw: fonts?.canDraw).toList()
            ..sort((a, b) => a.index.compareTo(b.index)))
        'script-${s.name}',
    ];

final class PrintExporters {
  PrintExporters(this._db, {this.compress = true, this.fonts});

  final TaskFlowDatabase _db;

  /// Off only in tests that read the text back out of the PDF.
  final bool compress;

  /// Embedded fonts for Arabic and Urdu (P9-T02); null keeps Latin-1 only.
  final PdfFontSet? fonts;

  PrintLabels _labels(ExportContext ctx) =>
      ctx.options.printLabels ?? PrintLabels.english;

  String _priority(PrintLabels l, Priority p) =>
      l.priorities[p.dbValue] ?? p.dbValue;
  String _status(PrintLabels l, TaskStatus s) =>
      l.statuses[s.dbValue] ?? s.dbValue;

  Future<Map<String?, String>> _projectNames() async {
    final rows = await (_db.select(_db.projects)
          ..where((p) => p.deletedAt.isNull()))
        .get();
    return {for (final p in rows) p.id: p.name};
  }

  Future<List<TaskRow>> _liveTasks() => (_db.select(_db.tasks)
        ..where(
          (t) =>
              t.deletedAt.isNull() &
              t.isTemplate.equals(false) &
              t.isArchived.equals(false),
        )
        ..orderBy([(t) => OrderingTerm.asc(t.taskNumber)]))
      .get();

  PrintTask _printTask(
    TaskRow t,
    PrintLabels l,
    Map<String?, String> projects,
  ) =>
      PrintTask(
        title: t.title,
        projectName: t.projectId == null ? null : projects[t.projectId],
        due: t.dueDate,
        dueTimeMinute: t.dueTimeMinute,
        priority: _priority(l, t.priority),
        status: _status(l, t.status),
        done: t.status == TaskStatus.completed,
      );

  ExportArtifact _pdfArtifact(
    ExportContext ctx,
    String kind,
    PrintDocument doc,
    Uint8List bytes,
    int records,
  ) =>
      ExportArtifact(
        fileName: exportFileName(kind, ExportFormat.pdf, ctx.now),
        mimeType: ExportFormat.pdf.mimeType,
        bytes: bytes,
        recordCount: records,
        warnings: scriptWarnings(doc, fonts: fonts),
      );

  // ── Task PDF ──────────────────────────────────────────────────────────────

  /// Every open task, grouped by project.
  Future<ExportArtifact> taskPdf(ExportContext ctx) async {
    final l = _labels(ctx);
    ctx.report(0, 3, 'read');
    final projects = await _projectNames();
    ctx.cancellation.throwIfCancelled();
    final rows = (await _liveTasks()).where(_open).toList();
    ctx.cancellation.throwIfCancelled();
    ctx.report(1, 3, 'build');
    final doc = buildTaskDocument(
      labels: l,
      generatedOn: _localToday(ctx.now),
      tasks: [for (final t in rows) _printTask(t, l, projects)],
    );
    final bytes = await writePrintPdf(
      doc,
      compress: compress,
      fonts: fonts,
      cancellation: ctx.cancellation,
    );
    ctx.report(3, 3);
    return _pdfArtifact(ctx, 'tasks', doc, bytes, rows.length);
  }

  // ── Weekly print planner ──────────────────────────────────────────────────

  /// The current week, Monday first: dated and scheduled tasks by day, and
  /// the habits strip.
  Future<ExportArtifact> weekPdf(ExportContext ctx) async {
    final l = _labels(ctx);
    final today = _localToday(ctx.now);
    final start = today.addDays(-(today.weekday - 1));
    final end = start.addDays(6);
    ctx.report(0, 4, 'read');
    final tasks = await _liveTasks();
    ctx.cancellation.throwIfCancelled();
    final byDay = List.generate(7, (_) => <PlannerItem>[]);
    var count = 0;
    for (final t in tasks) {
      if (t.status == TaskStatus.cancelled) continue;
      final day = t.scheduledDate ?? t.dueDate;
      if (day == null || day.compareTo(start) < 0 || day.compareTo(end) > 0) {
        continue;
      }
      final index = day.epochDay - start.epochDay;
      byDay[index].add(PlannerItem(
        title: t.title,
        timeMinute:
            t.scheduledDate != null ? t.scheduledStartMinute : t.dueTimeMinute,
        done: t.status == TaskStatus.completed,
      ));
      count++;
    }
    ctx.report(1, 4, 'read');
    final habits = await (_db.select(_db.habits)
          ..where((h) => h.deletedAt.isNull() & h.archived.equals(false))
          ..orderBy([(h) => OrderingTerm.asc(h.position)]))
        .get();
    final done = await (_db.select(_db.habitCompletions)
          ..where((c) => c.deletedAt.isNull()))
        .get();
    ctx.cancellation.throwIfCancelled();
    final plannerHabits = <PlannerHabit>[
      for (final h in habits)
        PlannerHabit(
          name: h.name,
          doneDays: {
            for (final c in done)
              if (c.habitId == h.id &&
                  c.date.compareTo(start) >= 0 &&
                  c.date.compareTo(end) <= 0)
                c.date.epochDay - start.epochDay,
          },
        ),
    ];
    ctx.report(2, 4, 'build');
    final doc = buildWeeklyPlanner(
      labels: l,
      weekStart: start,
      days: [
        for (var i = 0; i < 7; i++)
          PlannerDay(
            date: start.addDays(i),
            name: l.weekdays[i],
            items: byDay[i],
          ),
      ],
      habits: plannerHabits,
    );
    final bytes = await writePrintPdf(
      doc,
      compress: compress,
      fonts: fonts,
      cancellation: ctx.cancellation,
    );
    ctx.report(4, 4);
    return _pdfArtifact(ctx, 'week', doc, bytes, count + plannerHabits.length);
  }

  // ── Dashboard ─────────────────────────────────────────────────────────────

  /// Today's figures: the numbers of the Today dashboard and the day's tasks.
  Future<ExportArtifact> dashboardPdf(ExportContext ctx) async {
    final l = _labels(ctx);
    final today = _localToday(ctx.now);
    ctx.report(0, 3, 'read');
    final projects = await _projectNames();
    final tasks = await _liveTasks();
    ctx.cancellation.throwIfCancelled();
    final open = tasks.where(_open).toList();
    final dueToday = open.where((t) => t.dueDate == today).toList();
    final overdue = open
        .where((t) => t.dueDate != null && t.dueDate!.compareTo(today) < 0)
        .length;
    final completedToday = tasks
        .where((t) =>
            t.status == TaskStatus.completed &&
            t.completedAt != null &&
            _dayOf(t.completedAt!) == today)
        .length;
    final focusRows = await _db.customSelect(
      'SELECT COALESCE(SUM(actual_seconds), 0) AS s FROM focus_sessions '
      "WHERE deleted_at IS NULL AND kind = 'work' AND local_date = ?",
      variables: [Variable<String>('$today')],
    ).getSingle();
    final habits = await (_db.select(_db.habits)
          ..where((h) => h.deletedAt.isNull() & h.archived.equals(false)))
        .get();
    final completions = await (_db.select(_db.habitCompletions)
          ..where((c) => c.deletedAt.isNull()))
        .get();
    ctx.cancellation.throwIfCancelled();
    final habitIds = {for (final h in habits) h.id};
    final habitsDone = {
      for (final c in completions)
        if (c.date == today && habitIds.contains(c.habitId)) c.habitId,
    }.length;
    ctx.report(1, 3, 'build');
    final shown = [
      ...dueToday,
      ...tasks.where((t) =>
          t.status == TaskStatus.completed &&
          t.completedAt != null &&
          _dayOf(t.completedAt!) == today),
    ];
    final doc = buildDashboardDocument(
      labels: l,
      data: DashboardData(
        date: today,
        openTasks: open.length,
        dueToday: dueToday.length,
        overdue: overdue,
        completedToday: completedToday,
        focusMinutes: focusRows.read<int>('s') ~/ 60,
        habitsDone: habitsDone,
        habitsTotal: habits.length,
        todayTasks: [for (final t in shown) _printTask(t, l, projects)],
      ),
    );
    final bytes = await writePrintPdf(
      doc,
      compress: compress,
      fonts: fonts,
      cancellation: ctx.cancellation,
    );
    ctx.report(3, 3);
    return _pdfArtifact(
        ctx, 'dashboard', doc, bytes, open.length + habits.length);
  }

  // ── Standup ───────────────────────────────────────────────────────────────

  /// Done yesterday, doing today, blockers, as Markdown text.
  Future<ExportArtifact> standupText(ExportContext ctx) async {
    final l = _labels(ctx);
    final today = _localToday(ctx.now);
    final yesterday = today.addDays(-1);
    ctx.report(0, 2, 'read');
    final tasks = await _liveTasks();
    ctx.cancellation.throwIfCancelled();
    final done = [
      for (final t in tasks)
        if (t.status == TaskStatus.completed &&
            t.completedAt != null &&
            _dayOf(t.completedAt!) == yesterday)
          t.title,
    ];
    final doing = [
      for (final t in tasks)
        if (_open(t) &&
            t.status != TaskStatus.onHold &&
            (t.status == TaskStatus.inProgress ||
                t.dueDate == today ||
                t.scheduledDate == today))
          t.title,
    ];
    final blocked = [
      for (final t in tasks)
        if (t.status == TaskStatus.onHold) t.title,
    ];
    ctx.report(1, 2, 'build');
    final text = buildStandupText(
      labels: l,
      data: StandupData(
        date: today,
        doneYesterday: done,
        doingToday: doing,
        blockers: blocked,
      ),
    );
    ctx.report(2, 2);
    return ExportArtifact(
      fileName: exportFileName('standup', ExportFormat.text, ctx.now),
      mimeType: ExportFormat.text.mimeType,
      bytes: Uint8List.fromList(utf8.encode(text)),
      // A standup with nothing in it is still a standup ("None"); it counts
      // the lines it lists so an empty one reports as empty-handed, not
      // as nothing to export.
      recordCount: done.length + doing.length + blocked.length + 1,
    );
  }
}
