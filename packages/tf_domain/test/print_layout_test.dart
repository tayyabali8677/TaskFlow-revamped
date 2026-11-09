import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const _l = PrintLabels.english;
final _day = LocalDate(2026, 11, 9);

void main() {
  group('task document', () {
    test('groups by project, Inbox last, sorted by due then title (golden)',
        () {
      final doc = buildTaskDocument(
        labels: _l,
        generatedOn: _day,
        tasks: [
          PrintTask(
              title: 'Write report',
              projectName: 'Work',
              due: LocalDate(2026, 11, 12),
              priority: 'High',
              status: 'Todo'),
          const PrintTask(
              title: 'Buy milk', priority: 'Medium', status: 'Todo'),
          PrintTask(
              title: 'Email Sam',
              projectName: 'Work',
              due: LocalDate(2026, 11, 10),
              dueTimeMinute: 9 * 60 + 30,
              priority: 'Low',
              status: 'Doing'),
          const PrintTask(
              title: 'Alpha',
              projectName: 'Home',
              priority: 'Low',
              status: 'Todo'),
          const PrintTask(title: 'Call mum', projectName: '  ', status: 'Todo'),
        ],
      );
      expect(renderPrintText(doc), '''
# Tasks

Generated: 2026-11-09

## Home

Task | Due | Priority | Status
---- | --- | -------- | ------
Alpha |  | Low | Todo

## Work

Task | Due | Priority | Status
---- | --- | -------- | ------
Email Sam | 2026-11-10 09:30 | Low | Doing
Write report | 2026-11-12 | High | Todo

## Inbox

Task | Due | Priority | Status
---- | --- | -------- | ------
Buy milk |  | Medium | Todo
Call mum |  |  | Todo
''');
    });

    test('no tasks says so', () {
      final doc =
          buildTaskDocument(labels: _l, generatedOn: _day, tasks: const []);
      expect(renderPrintText(doc),
          '# Tasks\n\nGenerated: 2026-11-09\n\nNothing\n');
    });
  });

  group('weekly planner', () {
    test('seven columns, items by time, a habits strip (golden)', () {
      final start = LocalDate(2026, 11, 9);
      const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final days = [
        for (var i = 0; i < 7; i++)
          PlannerDay(
            date: start.addDays(i),
            name: names[i],
            items: i == 0
                ? const [
                    PlannerItem(title: 'Review', timeMinute: 14 * 60),
                    PlannerItem(title: 'Plan'),
                    PlannerItem(title: 'Gym', timeMinute: 7 * 60, done: true),
                  ]
                : i == 2
                    ? const [PlannerItem(title: 'Dentist', timeMinute: 8 * 60)]
                    : const [],
          ),
      ];
      final doc = buildWeeklyPlanner(
        labels: _l,
        weekStart: start,
        days: days,
        habits: const [
          PlannerHabit(name: 'Read', doneDays: {0, 1, 4}),
          PlannerHabit(name: 'Walk'),
        ],
      );
      expect(doc.landscape, isTrue);
      expect(renderPrintText(doc), '''
# Weekly planner

Week of 2026-11-09

## Tasks

Mon 9 | Tue 10 | Wed 11 | Thu 12 | Fri 13 | Sat 14 | Sun 15
----- | ------ | ------ | ------ | ------ | ------ | ------
[x] 07:00 Gym |  | 08:00 Dentist |  |  |  |
14:00 Review |  |  |  |  |  |
Plan |  |  |  |  |  |

## Habits

Habits | Mon | Tue | Wed | Thu | Fri | Sat | Sun
------ | --- | --- | --- | --- | --- | --- | ---
Read | x | x |  |  | x |  |
Walk |  |  |  |  |  |  |
''');
    });

    test('an empty week keeps one empty row and says no habits', () {
      final start = LocalDate(2026, 11, 9);
      final doc = buildWeeklyPlanner(
        labels: _l,
        weekStart: start,
        days: [
          for (var i = 0; i < 7; i++)
            PlannerDay(date: start.addDays(i), name: 'D$i'),
        ],
        habits: const [],
      );
      final text = renderPrintText(doc);
      expect(text, contains('## Habits\n\nNothing\n'));
      expect(doc.blocks.whereType<PrintTable>().first.rows.length, 1);
    });
  });

  group('dashboard', () {
    test('figures and today list (golden)', () {
      final doc = buildDashboardDocument(
        labels: _l,
        data: DashboardData(
          date: _day,
          openTasks: 12,
          dueToday: 3,
          overdue: 1,
          completedToday: 4,
          focusMinutes: 75,
          habitsDone: 2,
          habitsTotal: 5,
          todayTasks: const [
            PrintTask(title: 'Ship it'),
            PrintTask(title: 'Reply', done: true),
          ],
        ),
      );
      expect(renderPrintText(doc), '''
# Dashboard

Generated: 2026-11-09

Open tasks | 12
Due today | 3
Overdue | 1
Completed today | 4
Focus minutes | 75
Habits done | 2/5

## Today

- Ship it
- [x] Reply
''');
    });
  });

  group('standup', () {
    test('three lists, None for an empty one, every script kept (golden)', () {
      final text = buildStandupText(
        labels: _l,
        data: StandupData(
          date: _day,
          doneYesterday: const ['Fix login', 'مراجعة التقرير'],
          doingToday: const ['写周报'],
        ),
      );
      expect(text, '''
Standup 2026-11-09

Done yesterday
- Fix login
- مراجعة التقرير

Doing today
- 写周报

Blockers
- None
''');
    });
  });

  group('characters', () {
    test('Latin-1 is drawable, other scripts are found and named', () {
      expect(unsupportedScripts(['Café déjà vu ÿ £ ©']), isEmpty);
      expect(unsupportedScripts(['مرحبا']), {PrintScript.arabic});
      expect(unsupportedScripts(['اردو زبان', '写周报']),
          {PrintScript.arabic, PrintScript.cjk});
      expect(unsupportedScripts(['한국어', 'ひらがな']), {PrintScript.cjk});
      expect(unsupportedScripts(['देवनागरी', '😀']), {PrintScript.other});
    });

    test('typographic punctuation is mapped, not flagged', () {
      expect(unsupportedScripts(['“quoted” – it’s… fine']), isEmpty);
      expect(pdfSafeText('“quoted” – it’s… fine'), '"quoted" - it\'s... fine');
    });

    test('pdfSafeText replaces what cannot be drawn with ? and keeps the rest',
        () {
      expect(pdfSafeText('Task 写周报 done'), 'Task ??? done');
      expect(pdfSafeText('a\tb\u0000c'), 'a b c');
      expect(pdfSafeText('line\nbreak'), 'line\nbreak');
      expect(pdfSafeText('Café'), 'Café');
    });

    test('a document reports the text it holds for script checks', () {
      final doc = buildStandupDoc();
      expect(unsupportedScripts(doc.allText), {PrintScript.cjk});
    });
  });
}

PrintDocument buildStandupDoc() => const PrintDocument(
      title: 't',
      blocks: [
        PrintHeading('h'),
        PrintLine('plain'),
        PrintBullets(['a', '写']),
        PrintTable(headers: [
          'x'
        ], rows: [
          ['y']
        ]),
      ],
    );
