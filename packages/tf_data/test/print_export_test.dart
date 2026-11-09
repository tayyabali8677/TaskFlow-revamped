/// The print outputs over a real database (P7-T39): task PDF, weekly print
/// planner, dashboard export and standup text. Read-only, built in memory,
/// reports progress, stops on cancel, and says which scripts the PDF font
/// cannot draw.
library;

import 'dart:convert';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

/// Monday 9 November 2026, 10:00 local.
final _now = DateTime(2026, 11, 9, 10);

ExportContext _ctx({
  ExportCancellation? cancellation,
  void Function(ExportProgress)? onProgress,
  PrintLabels? labels,
}) =>
    ExportContext(
      now: _now,
      options: ExportOptions(printLabels: labels),
      cancellation: cancellation,
      onProgress: onProgress,
    );

/// The visible text of an uncompressed PDF: the strings of its text-showing
/// operators, in order.
String _pdfText(List<int> bytes) {
  final raw = latin1.decode(bytes);
  final out = StringBuffer();
  for (final m
      in RegExp(r'\[?\(((?:\\.|[^\\)])*)\)\]?\s*TJ?').allMatches(raw)) {
    out.write(m[1]);
    out.write(' ');
  }
  return out.toString();
}

int _pageCount(List<int> bytes) =>
    RegExp(r'/Type\s*/Page(?![a-z])').allMatches(latin1.decode(bytes)).length;

void main() {
  late TaskFlowDatabase db;
  late Fixture fx;
  late ExporterRegistry registry;

  setUp(() async {
    db = openTestDatabase();
    fx = Fixture(db);
    await fx.installDevice();
    // Uncompressed so the tests can read the text back out of the file.
    registry = buildExporterRegistry(db, compressPdf: false);
  });

  tearDown(() => db.close());

  Future<String> task(
    String title, {
    String number = '',
    String status = 'not_started',
    String priority = 'medium',
    String? project,
    String? due,
    int? dueMinute,
    String? scheduled,
    int? completedAt,
    int archived = 0,
    int deleted = 0,
  }) =>
      fx.insert('tasks', {
        'task_number': number.isEmpty ? 'T-${title.hashCode}' : number,
        'title': title,
        'status': status,
        'priority': priority,
        'position': 0,
        'project_id': project,
        'due_date': due,
        'due_time_minute': dueMinute,
        'scheduled_date': scheduled,
        'completed_at': completedAt,
        'is_archived': archived,
        'deleted_at': deleted == 0 ? null : 1,
      });

  group('registry', () {
    test('the four print outputs are registered in one group', () {
      final ids = registry.inGroup(PrintExportIds.groupPrint).map((s) => s.id);
      expect(ids, [
        PrintExportIds.taskPdf,
        PrintExportIds.weekPdf,
        PrintExportIds.dashboardPdf,
        PrintExportIds.standupText,
      ]);
      expect(registry[PrintExportIds.taskPdf]!.format, ExportFormat.pdf);
      expect(registry[PrintExportIds.standupText]!.format, ExportFormat.text);
    });
  });

  group('task PDF', () {
    test('is a PDF of the open tasks, grouped by project', () async {
      final project = await fx.insert('projects', {
        'name': 'Rewrite',
        'position': 0,
        'archived': 0,
        'status': 'active',
      });
      await task('Audit the old app', project: project, due: '2026-11-12');
      await task('Buy milk');
      await task('Finished thing', status: 'completed');
      await task('Dropped', status: 'cancelled');
      await task('Old', archived: 1);
      await task('Gone', deleted: 1);
      final a = await registry[PrintExportIds.taskPdf]!.build(_ctx());
      expect(a.fileName, 'taskflow-tasks-2026-11-09.pdf');
      expect(a.mimeType, 'application/pdf');
      expect(latin1.decode(a.bytes.sublist(0, 5)), '%PDF-');
      expect(a.recordCount, 2);
      expect(a.warnings, isEmpty);
      final text = _pdfText(a.bytes);
      expect(text, contains('Audit the old app'));
      expect(text, contains('Buy milk'));
      expect(text, contains('Rewrite'));
      expect(text, isNot(contains('Finished thing')));
      expect(text, isNot(contains('Dropped')));
      expect(text, isNot(contains('Old')));
      expect(text, isNot(contains('Gone')));
      expect(_pageCount(a.bytes), 1);
    });

    test('nothing to print is an empty artifact, so no file is offered',
        () async {
      await task('Done', status: 'completed');
      final a = await registry[PrintExportIds.taskPdf]!.build(_ctx());
      expect(a.isEmpty, isTrue);
    });

    test('500 tasks span several pages and every title is in the file',
        () async {
      for (var i = 0; i < 500; i++) {
        await task('Task number $i', number: 'N-$i', due: '2026-12-01');
      }
      final a = await registry[PrintExportIds.taskPdf]!.build(_ctx());
      expect(a.recordCount, 500);
      expect(_pageCount(a.bytes), greaterThan(5));
      final text = _pdfText(a.bytes);
      expect(text, contains('Task number 0'));
      expect(text, contains('Task number 499'));
      // Compressed output is smaller and still a PDF with the same pages.
      final small = buildExporterRegistry(db);
      final c = await small[PrintExportIds.taskPdf]!.build(_ctx());
      expect(c.bytes.length, lessThan(a.bytes.length));
      expect(latin1.decode(c.bytes.sublist(0, 5)), '%PDF-');
    }, timeout: const Timeout(Duration(seconds: 90)));

    test('reports progress to the end and stops on cancel with nothing built',
        () async {
      await task('One');
      final seen = <ExportProgress>[];
      await registry[PrintExportIds.taskPdf]!.build(_ctx(onProgress: seen.add));
      expect(seen.first.done, 0);
      expect(seen.last, const ExportProgress(done: 3, total: 3));

      final cancel = ExportCancellation()..cancel();
      expect(
        registry[PrintExportIds.taskPdf]!.build(_ctx(cancellation: cancel)),
        throwsA(isA<ExportCancelled>()),
      );
      final later = ExportCancellation();
      expect(
        registry[PrintExportIds.taskPdf]!.build(_ctx(
          cancellation: later,
          onProgress: (p) {
            if (p.done == 1) later.cancel();
          },
        )),
        throwsA(isA<ExportCancelled>()),
      );
    });

    test('words come from the labels the screen passes', () async {
      await task('Pay rent', priority: 'high');
      const labels = PrintLabels(
        tasksTitle: 'Tareas',
        weekTitle: 'Semana',
        dashboardTitle: 'Panel',
        standupTitle: 'Reunion',
        generated: 'Generado',
        weekOf: 'Semana del',
        inbox: 'Bandeja',
        columnTask: 'Tarea',
        columnDue: 'Vence',
        columnPriority: 'Prioridad',
        columnStatus: 'Estado',
        columnTime: 'Hora',
        habits: 'Habitos',
        tasksSection: 'Tareas',
        nothing: 'Nada',
        openTasks: 'Abiertas',
        dueToday: 'Hoy',
        overdue: 'Vencidas',
        completedToday: 'Hechas',
        focusMinutes: 'Foco',
        habitsDone: 'Habitos hechos',
        todaysTasks: 'Hoy',
        doneYesterday: 'Ayer',
        doingToday: 'Hoy',
        blockers: 'Bloqueos',
        none: 'Ninguno',
        doneMark: 'x',
        priorities: {'high': 'Alta'},
        statuses: {'not_started': 'Sin empezar'},
      );
      final a = await registry[PrintExportIds.taskPdf]!.build(
        _ctx(labels: labels),
      );
      final text = _pdfText(a.bytes);
      expect(text, contains('Bandeja'));
      expect(text, contains('Alta'));
      expect(text, contains('Sin empezar'));
      expect(text, contains('Generado'));
    });
  });

  group('characters the PDF font cannot draw', () {
    test('Arabic and Chinese titles are warned about and drawn as ?', () async {
      await task('اكتب التقرير');
      await task('写周报');
      await task('Café ok');
      final a = await registry[PrintExportIds.taskPdf]!.build(_ctx());
      expect(a.warnings, ['script-arabic', 'script-cjk']);
      final text = _pdfText(a.bytes);
      expect(text, contains('????'));
      expect(text, contains('???'));
      expect(text, isNot(contains('写')));
    });

    test('the standup text keeps every script and warns of nothing', () async {
      await task('写周报', status: 'in_progress');
      final a = await registry[PrintExportIds.standupText]!.build(_ctx());
      expect(a.warnings, isEmpty);
      expect(utf8.decode(a.bytes), contains('写周报'));
    });
  });

  group('weekly print planner', () {
    test('lays the current week out Monday first, with the habits strip',
        () async {
      await task('Monday review', scheduled: '2026-11-09', due: '2026-11-09');
      await task('Wednesday call', due: '2026-11-11', dueMinute: 9 * 60 + 30);
      await task('Next week', due: '2026-11-16');
      await task('Last week', due: '2026-11-08');
      await task('Done friday', status: 'completed', due: '2026-11-13');
      final habit = await fx.insert('habits', {
        'name': 'Read',
        'schedule_days': '1111111',
        'start_date': '2026-01-01',
        'position': 0,
      });
      await fx.insert('habit_completions', {
        'habit_id': habit,
        'date': '2026-11-10',
        'recorded_at': 1,
      });
      await fx.insert('habit_completions', {
        'habit_id': habit,
        'date': '2026-11-20',
        'recorded_at': 1,
      });
      final a = await registry[PrintExportIds.weekPdf]!.build(_ctx());
      expect(a.fileName, 'taskflow-week-2026-11-09.pdf');
      final text = _pdfText(a.bytes);
      expect(text, contains('Weekly planner'));
      expect(text, contains('Week of 2026-11-09'));
      expect(text, contains('Mon 9'));
      expect(text, contains('Sun 15'));
      expect(text, contains('Monday review'));
      expect(text, contains('09:30 Wednesday call'));
      expect(text, contains('Done friday'));
      expect(text, isNot(contains('Next week')));
      expect(text, isNot(contains('Last week')));
      expect(text, contains('Read'));
      // Three tasks in the week plus one habit.
      expect(a.recordCount, 4);
    });

    test('is landscape', () async {
      await task('x', due: '2026-11-09');
      final a = await registry[PrintExportIds.weekPdf]!.build(_ctx());
      // A4 landscape: 842 wide, 595 high.
      expect(latin1.decode(a.bytes), contains('842'));
    });

    test('an empty week offers no file', () async {
      final a = await registry[PrintExportIds.weekPdf]!.build(_ctx());
      expect(a.isEmpty, isTrue);
    });
  });

  group('dashboard export', () {
    test('figures of today and the day\'s tasks', () async {
      final yesterdayDone = DateTime(2026, 11, 8, 15).millisecondsSinceEpoch;
      final todayDone = DateTime(2026, 11, 9, 8).millisecondsSinceEpoch;
      await task('Due today', due: '2026-11-09');
      await task('Late', due: '2026-11-01');
      await task('Later', due: '2026-12-01');
      await task('Finished today', status: 'completed', completedAt: todayDone);
      await task('Finished yesterday',
          status: 'completed', completedAt: yesterdayDone);
      final habit = await fx.insert('habits', {
        'name': 'Read',
        'schedule_days': '1111111',
        'start_date': '2026-01-01',
        'position': 0,
      });
      await fx.insert('habits', {
        'name': 'Walk',
        'schedule_days': '1111111',
        'start_date': '2026-01-01',
        'position': 1,
      });
      await fx.insert('habit_completions', {
        'habit_id': habit,
        'date': '2026-11-09',
        'recorded_at': 1,
      });
      await fx.insert('focus_sessions', {
        'kind': 'work',
        'started_at': DateTime(2026, 11, 9, 9).millisecondsSinceEpoch,
        'ended_at': DateTime(2026, 11, 9, 9, 25).millisecondsSinceEpoch,
        'planned_seconds': 1500,
        'actual_seconds': 1500,
        'completed': 1,
        'local_date': '2026-11-09',
      });
      await fx.insert('focus_sessions', {
        'kind': 'short_break',
        'started_at': DateTime(2026, 11, 9, 9, 25).millisecondsSinceEpoch,
        'ended_at': DateTime(2026, 11, 9, 9, 30).millisecondsSinceEpoch,
        'planned_seconds': 300,
        'actual_seconds': 300,
        'completed': 1,
        'local_date': '2026-11-09',
      });
      final a = await registry[PrintExportIds.dashboardPdf]!.build(_ctx());
      final text = _pdfText(a.bytes);
      expect(text, contains('Dashboard'));
      expect(text, contains('Open tasks'));
      // 3 open, 1 due today, 1 overdue, 1 completed today, 25 focus minutes,
      // 1 of 2 habits.
      for (final figure in ['3', '1', '25', '1/2']) {
        expect(text, contains(figure), reason: figure);
      }
      expect(text, contains('Due today'));
      expect(text, contains('Finished today'));
      expect(text, isNot(contains('Finished yesterday')));
      expect(text, isNot(contains('Later')));
    });
  });

  group('standup', () {
    test('done yesterday, doing today, blockers (golden text)', () async {
      final yesterday = DateTime(2026, 11, 8, 17).millisecondsSinceEpoch;
      final lastWeek = DateTime(2026, 11, 2, 17).millisecondsSinceEpoch;
      await task('Shipped the login fix',
          number: 'S-1', status: 'completed', completedAt: yesterday);
      await task('Old win',
          number: 'S-2', status: 'completed', completedAt: lastWeek);
      await task('Write the report', number: 'S-3', due: '2026-11-09');
      await task('Review PRs', number: 'S-4', status: 'in_progress');
      await task('Plan next week', number: 'S-5', scheduled: '2026-11-09');
      await task('Someday idea', number: 'S-6', due: '2026-12-31');
      await task('Waiting on design', number: 'S-7', status: 'on_hold');
      final a = await registry[PrintExportIds.standupText]!.build(_ctx());
      expect(a.fileName, 'taskflow-standup-2026-11-09.txt');
      expect(a.mimeType, 'text/plain');
      expect(utf8.decode(a.bytes), '''
Standup 2026-11-09

Done yesterday
- Shipped the login fix

Doing today
- Write the report
- Review PRs
- Plan next week

Blockers
- Waiting on design
''');
      expect(a.isEmpty, isFalse);
    });

    test('an empty day still gives the three headings with None', () async {
      final a = await registry[PrintExportIds.standupText]!.build(_ctx());
      expect(utf8.decode(a.bytes), '''
Standup 2026-11-09

Done yesterday
- None

Doing today
- None

Blockers
- None
''');
    });
  });
}
