/// Student mode (P7-T31, S-35): setup, subjects and their grades, GPA and
/// projected GPA from the domain, assignments with Overdue and Upcoming
/// filters, exams with countdowns, study time and the heat map, guarded Undo,
/// per-section error isolation, module hiding, the keyboard, and phone size on
/// both platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/student_providers.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:taskflow/src/features/student/student_providers.dart';
import 'package:taskflow/src/features/student/student_screen.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

/// Every test unmounts the screen at the end so no live stream stays open.
void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

SubjectRepository subjectsOf(AppHarness a) =>
    a.container.read(subjectRepositoryProvider);
AssignmentRepository assignmentsOf(AppHarness a) =>
    a.container.read(assignmentRepositoryProvider);
ExamRepository examsOf(AppHarness a) =>
    a.container.read(examRepositoryProvider);
StudyLogRepository logsOf(AppHarness a) =>
    a.container.read(studyLogRepositoryProvider);

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 1400),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  final app = await pumpApp(
    t,
    home: const StudentScreen(),
    seed: seed,
    size: size,
    platform: platform,
    textScale: textScale,
    overrides: overrides,
  );
  await app.settle();
  return app;
}

/// Scrolls [target] into view and taps it.
Future<void> tapVisible(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
}

Future<void> tapKey(WidgetTester t, String key) async {
  await tapVisible(t, find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

/// The big GPA figure and its scale as one string.
String gpaText(WidgetTester t) => t
    .widget<RichText>(find
        .descendant(
          of: find.byKey(const ValueKey('student-gpa')),
          matching: find.byType(RichText),
        )
        .last)
    .text
    .toPlainText();

Finder selectLabelled(String label) => find.byWidgetPredicate(
      (w) => w is TfSelect<String> && w.semanticLabel == label,
    );

/// Opens the select named [label] and taps [option].
Future<void> pick(WidgetTester t, String label, String option,
    {bool last = true}) async {
  final select =
      last ? selectLabelled(label).last : selectLabelled(label).first;
  await t.ensureVisible(select);
  await t.pumpAndSettle();
  await t.tap(select);
  await t.pumpAndSettle();
  await t.tap(find.text(option).last);
  await t.pumpAndSettle();
}

Finder dialogFields() => find.descendant(
      of: find.byType(TfDialog),
      matching: find.byType(EditableText),
    );

/// A subject with the grade and credits a test cares about.
Future<SubjectRow> makeSubject(
  Seeder s,
  String name, {
  int credits = 30,
  String? letter,
  String? target,
  String? semester,
  String? teacher,
}) async {
  final repo = s.container.read(subjectRepositoryProvider);
  final row = await repo.create(
    name: name,
    creditsTenths: credits,
    teacher: teacher,
    semester: semester,
    targetGrade: target,
  );
  return letter == null ? row : repo.update(row.id, letterGrade: Value(letter));
}

class _HiddenProjects extends ModuleSelectionNotifier {
  @override
  Future<ModuleSelection> build() async =>
      ModuleSelection.all.withEnabled(AppModule.projects, false);
}

void main() {
  group('setup', () {
    tw('with no subject it says so and offers the setup', (t) async {
      await open(t);
      expect(find.text('Student mode is not set up yet'), findsOneWidget);
      expect(find.text('Add your first subject'), findsOneWidget);
      expect(find.byKey(const ValueKey('student-gpa')), findsNothing);
    });

    tw('the setup adds the first subject and the dashboard appears', (t) async {
      final app = await open(t);
      await t.tap(find.text('Add your first subject'));
      await t.pumpAndSettle();
      await t.enterText(dialogFields().at(0), 'Anatomy');
      await t.enterText(dialogFields().at(1), 'Dr. Patel');
      await t.enterText(dialogFields().at(2), '3.5');
      await tapKey(t, 'student-subject-save');
      await app.settle();
      final rows = await app.write(() => subjectsOf(app).list());
      expect(rows.single.name, 'Anatomy');
      expect(rows.single.teacher, 'Dr. Patel');
      expect(rows.single.creditsTenths, 35, reason: 'integer tenths');
      expect(find.text('Student mode is not set up yet'), findsNothing);
      expect(find.byKey(const ValueKey('student-gpa')), findsOneWidget);
      expect(find.text('3.5 credits'), findsOneWidget);
      expect(find.text('Dr. Patel'), findsOneWidget);
    });

    tw('a subject needs a name and sane credits', (t) async {
      final app = await open(t);
      await t.tap(find.text('Add your first subject'));
      await t.pumpAndSettle();
      await t.enterText(dialogFields().at(2), '3.55');
      await tapKey(t, 'student-subject-save');
      expect(find.text('Give the subject a name.'), findsOneWidget);
      expect(
        find.text(
            'Enter credits as a number with at most one decimal, such as 3 or 3.5.'),
        findsOneWidget,
      );
      expect(await app.write(() => subjectsOf(app).list()), isEmpty);
    });

    tw('a failing first load shows Try again', (t) async {
      await open(t, overrides: [
        studentHasSubjectsProvider.overrideWith(
          (ref) => Stream<bool>.error(StateError('boom')),
        ),
      ]);
      expect(find.text('Try again'), findsOneWidget);
    });

    tw('while loading it shows a skeleton, never the setup', (t) async {
      await pumpApp(
        t,
        home: const StudentScreen(),
        overrides: [
          studentHasSubjectsProvider
              .overrideWith((ref) => const Stream<bool>.empty()),
        ],
      );
      expect(find.byType(TfSkeletonList), findsOneWidget);
      expect(find.text('Student mode is not set up yet'), findsNothing);
    });
  });

  group('GPA, credits and projected grade', () {
    tw('the GPA is the credit-weighted mean, shown to two places', (t) async {
      await open(t, seed: (s) async {
        await makeSubject(s, 'Maths', credits: 40, letter: 'A');
        await makeSubject(s, 'History', credits: 30, letter: 'B');
      });
      // (4.0 * 4 + 3.0 * 3) / 7 = 3.5714...
      expect(gpaText(t), '3.57 / 4.00');
      expect(find.byKey(const ValueKey('student-credits')), findsOneWidget);
      expect(
        t.widget<Text>(find.byKey(const ValueKey('student-credits'))).data,
        '7',
        reason: 'credits completed: both courses passed',
      );
    });

    tw('no grade yet says so instead of a zero', (t) async {
      await open(t, seed: (s) async {
        await makeSubject(s, 'Maths');
      });
      expect(
          find.text(
              'No grades yet. Set a subject\'s final grade to see your GPA.'),
          findsOneWidget);
      expect(find.text('0.00'), findsNothing);
      expect(
        t.widget<Text>(find.byKey(const ValueKey('student-projected'))).data,
        'None',
      );
    });

    tw('projected GPA counts the target of an ungraded course', (t) async {
      await open(t, seed: (s) async {
        await makeSubject(s, 'Maths', credits: 40, letter: 'B');
        await makeSubject(s, 'Physics', credits: 40, target: 'A');
      });
      expect(gpaText(t), '3.00 / 4.00', reason: 'current: B only');
      expect(
        t.widget<Text>(find.byKey(const ValueKey('student-projected'))).data,
        '3.50',
      );
    });

    tw('the GPA card follows a grade edit made in the form', (t) async {
      late SubjectRow maths;
      final app = await open(t, seed: (s) async {
        maths = await makeSubject(s, 'Maths', credits: 30, letter: 'A');
      });
      expect(gpaText(t), '4.00 / 4.00');
      await tapKey(t, 'student-subject-edit');
      // The first select is the final grade.
      await pick(t, 'Final grade', 'C');
      await tapKey(t, 'student-subject-save');
      await app.settle();
      expect(
        (await app.write(() => subjectsOf(app).find(maths.id)))!.letterGrade,
        'C',
      );
      expect(gpaText(t), '2.00 / 4.00');
    });

    tw('a trend by semester, in the order of the labels', (t) async {
      await open(t, seed: (s) async {
        await makeSubject(s, 'Maths',
            credits: 40, letter: 'A', semester: '2025 Fall');
        await makeSubject(s, 'Physics',
            credits: 40, letter: 'C', semester: '2026 Spring');
      });
      // Each label is on the subject's card and in the trend.
      expect(find.text('2025 Fall'), findsNWidgets(2));
      expect(find.text('4.00 (overall 4.00)'), findsOneWidget);
      expect(find.text('2026 Spring'), findsNWidgets(2));
      expect(find.text('2.00 (overall 3.00)'), findsOneWidget);
    });

    tw('the next exam is counted down in the GPA panel', (t) async {
      await open(t, seed: (s) async {
        final m = await makeSubject(s, 'Maths');
        await s.container
            .read(examRepositoryProvider)
            .create(subjectId: m.id, examDate: s.day(5));
      });
      expect(
        t.widget<Text>(find.byKey(const ValueKey('student-next-exam'))).data,
        'in 5 days',
      );
    });
  });

  group('subjects', () {
    tw('a card shows its numbers and the weighted grade so far', (t) async {
      late SubjectRow m;
      await open(t, seed: (s) async {
        m = await makeSubject(s, 'Maths',
            credits: 40, letter: 'A', teacher: 'Prof. Lee');
        final a = s.container.read(assignmentRepositoryProvider);
        await a.create(
            subjectId: m.id,
            title: 'Past',
            dueDate: s.day(-2),
            gradeBp: 9000,
            weightBp: 5000);
        await a.create(
            subjectId: m.id,
            title: 'Open late',
            dueDate: s.day(-1),
            weightBp: 0);
        await a.create(subjectId: m.id, title: 'Next', dueDate: s.day(3));
        await s.container
            .read(studyLogRepositoryProvider)
            .add(subjectId: m.id, minutes: 135, onDate: s.day(-1));
      });
      final card = find.byKey(ValueKey('student-subject-${m.id}'));
      expect(find.descendant(of: card, matching: find.text('Maths')),
          findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('Prof. Lee')),
          findsOneWidget);
      expect(
          find.descendant(of: card, matching: find.text('A')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('90%')),
          findsOneWidget);
      expect(
          find.descendant(
              of: card, matching: find.text('1 upcoming assignment')),
          findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('2 overdue')),
          findsOneWidget);
      expect(
          find.descendant(of: card, matching: find.text('Studied 2 h 15 min')),
          findsOneWidget);
    });

    tw('archive hides a subject, the chip brings it back, Undo is guarded',
        (t) async {
      late SubjectRow a;
      final app = await open(t, seed: (s) async {
        a = await makeSubject(s, 'Alpha');
        await makeSubject(s, 'Beta');
      });
      await tapVisible(
          t,
          find.descendant(
            of: find.byKey(ValueKey('student-subject-${a.id}')),
            matching: find.byKey(const ValueKey('student-subject-archive')),
          ));
      await t.pumpAndSettle();
      await app.settle();
      expect(find.byKey(ValueKey('student-subject-${a.id}')), findsNothing);
      expect(find.text('"Alpha" archived.'), findsOneWidget);
      // Someone renames it meanwhile: the Undo declines.
      await app.write(
          () => subjectsOf(app).update(a.id, name: const Value('Alpha 2')));
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(find.text('That item was changed since, so the undo was skipped.'),
          findsOneWidget);
      expect((await app.write(() => subjectsOf(app).find(a.id)))!.archived,
          isTrue);
      await letToastsExpire(t);
      await tapKey(t, 'student-show-archived');
      await app.settle();
      expect(find.byKey(ValueKey('student-subject-${a.id}')), findsOneWidget);
      expect(find.text('Archived'), findsOneWidget);
    });

    tw('Undo of an archive puts the subject back when nothing changed',
        (t) async {
      late SubjectRow a;
      final app = await open(t, seed: (s) async {
        a = await makeSubject(s, 'Alpha');
        await makeSubject(s, 'Beta');
      });
      await tapVisible(
          t,
          find.descendant(
            of: find.byKey(ValueKey('student-subject-${a.id}')),
            matching: find.byKey(const ValueKey('student-subject-archive')),
          ));
      await t.pumpAndSettle();
      await app.settle();
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(find.byKey(ValueKey('student-subject-${a.id}')), findsOneWidget);
      expect((await app.write(() => subjectsOf(app).find(a.id)))!.archived,
          isFalse);
    });

    tw('an empty subject is deleted, and Undo restores it', (t) async {
      late SubjectRow a;
      final app = await open(t, seed: (s) async {
        a = await makeSubject(s, 'Alpha');
        await makeSubject(s, 'Beta');
      });
      await tapVisible(
          t,
          find.descendant(
            of: find.byKey(ValueKey('student-subject-${a.id}')),
            matching: find.byKey(const ValueKey('student-subject-delete')),
          ));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete subject'));
      await t.pumpAndSettle();
      await app.settle();
      expect(await app.write(() => subjectsOf(app).find(a.id)), isNull);
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(await app.write(() => subjectsOf(app).find(a.id)), isNotNull);
    });

    tw('a subject with work is refused and offered the archive', (t) async {
      late SubjectRow a;
      final app = await open(t, seed: (s) async {
        a = await makeSubject(s, 'Alpha');
        await s.container
            .read(assignmentRepositoryProvider)
            .create(subjectId: a.id, title: 'Essay');
      });
      await tapKey(t, 'student-subject-delete');
      await t.tap(find.text('Delete subject'));
      await t.pumpAndSettle();
      await app.settle();
      expect(find.text('Alpha has work in it'), findsOneWidget);
      expect(await app.write(() => subjectsOf(app).find(a.id)), isNotNull);
      await t.tap(find.text('Archive').last);
      await t.pumpAndSettle();
      await app.settle();
      expect((await app.write(() => subjectsOf(app).find(a.id)))!.archived,
          isTrue);
    });
  });

  group('assignments', () {
    late SubjectRow maths;
    late SubjectRow art;

    Future<AppHarness> world(WidgetTester t,
        {Size size = const Size(1280, 1800)}) {
      return open(t, size: size, seed: (s) async {
        maths = await makeSubject(s, 'Maths');
        art = await makeSubject(s, 'Art');
        final a = s.container.read(assignmentRepositoryProvider);
        await a.create(
            subjectId: maths.id, title: 'Late one', dueDate: s.day(-3));
        await a.create(
            subjectId: maths.id, title: 'Today one', dueDate: s.day(0));
        await a.create(subjectId: art.id, title: 'Soon one', dueDate: s.day(2));
        final done = await a.create(
            subjectId: art.id, title: 'Old done', dueDate: s.day(-9));
        await a.setDone(done.id, done: true);
      });
    }

    Finder row(String title) => find.ancestor(
          of: find.text(title),
          matching: find.byWidgetPredicate((w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>)
                  .value
                  .startsWith('student-assignment-') &&
              !(w.key! as ValueKey<String>).value.contains('-edit') &&
              !(w.key! as ValueKey<String>).value.contains('-task') &&
              !(w.key! as ValueKey<String>).value.contains('-delete') &&
              !(w.key! as ValueKey<String>).value.contains('-open')),
        );

    tw('the tabs count what each filter keeps', (t) async {
      await world(t);
      expect(find.text('All 4'), findsOneWidget);
      expect(find.text('Overdue 1'), findsOneWidget);
      expect(find.text('Upcoming 2'), findsOneWidget);
    });

    tw('overdue first, with how late; done last', (t) async {
      await world(t);
      final y = [
        for (final title in ['Late one', 'Today one', 'Soon one', 'Old done'])
          t.getTopLeft(find.text(title)).dy,
      ];
      expect(y, orderedEquals([...y]..sort()));
      expect(find.text('3 days overdue'), findsOneWidget);
      expect(find.text('Due today'), findsWidgets);
      expect(find.text('2 days left'), findsOneWidget);
    });

    tw('Overdue and Upcoming filter the list', (t) async {
      await world(t);
      await tapKey(t, 'student-filter-overdue');
      expect(find.text('Late one'), findsOneWidget);
      expect(find.text('Today one'), findsNothing);
      expect(find.text('Soon one'), findsNothing);
      await tapKey(t, 'student-filter-upcoming');
      expect(find.text('Late one'), findsNothing);
      expect(find.text('Today one'), findsOneWidget);
      expect(find.text('Soon one'), findsOneWidget);
      await tapKey(t, 'student-filter-all');
      expect(find.text('Old done'), findsOneWidget);
    });

    tw('an empty filter says so', (t) async {
      final app = await world(t);
      await app.write(() async {
        for (final a in await assignmentsOf(app).list()) {
          if (a.title == 'Late one') {
            await assignmentsOf(app).setDone(a.id, done: true);
          }
        }
      });
      await tapKey(t, 'student-filter-overdue');
      expect(find.text('No assignments match this filter.'), findsOneWidget);
    });

    tw('checking an assignment marks it done and it leaves Overdue', (t) async {
      final app = await world(t);
      await t.tap(find.descendant(
          of: row('Late one'), matching: find.byType(TfCheckbox)));
      await t.pumpAndSettle();
      await app.settle();
      final rows = await app.write(() => assignmentsOf(app).list());
      expect(rows.firstWhere((a) => a.title == 'Late one').status, 'done');
      expect(find.text('Overdue 0'), findsOneWidget);
    });

    tw('the subject filter narrows the list', (t) async {
      await world(t);
      // The popup's option text also matches the card titled "Art", so the
      // select is driven through its callback.
      t
          .widget<TfSelect<String>>(selectLabelled('Subject').first)
          .onChanged!(art.id);
      await t.pumpAndSettle();
      expect(find.text('Soon one'), findsOneWidget);
      expect(find.text('Late one'), findsNothing);
      expect(find.text('All 2'), findsOneWidget);
    });

    tw('Add assignment validates, then writes through the repository',
        (t) async {
      final app = await world(t);
      await tapKey(t, 'student-add-assignment');
      await tapKey(t, 'student-assignment-save');
      expect(find.text('Choose a subject.'), findsOneWidget);
      expect(find.text('Give the assignment a title.'), findsOneWidget);
      await pick(t, 'Subject', 'Maths');
      await t.enterText(dialogFields().at(0), 'Chapter 4 problems');
      await t.enterText(dialogFields().at(1), '12.5');
      await t.enterText(dialogFields().at(2), '88.25');
      await tapKey(t, 'student-assignment-save');
      await app.settle();
      final added = (await app.write(() => assignmentsOf(app).list()))
          .firstWhere((a) => a.title == 'Chapter 4 problems');
      expect(added.subjectId, maths.id);
      expect(added.weightBp, 1250);
      expect(added.gradeBp, 8825);
      expect(find.text('Chapter 4 problems'), findsOneWidget);
    });

    tw('a weight over 100 or a score that is not a number is refused',
        (t) async {
      final app = await world(t);
      await tapKey(t, 'student-add-assignment');
      await t.enterText(dialogFields().at(1), '150');
      await t.enterText(dialogFields().at(2), 'high');
      await tapKey(t, 'student-assignment-save');
      expect(find.text('Enter a weight from 0 to 100.'), findsOneWidget);
      expect(find.text('Enter a score as a number, such as 87 or 87.5.'),
          findsOneWidget);
      expect((await app.write(() => assignmentsOf(app).list())).length, 4);
    });

    tw('delete removes it and Undo restores it', (t) async {
      final app = await world(t);
      await t.tap(find.descendant(
          of: row('Soon one'),
          matching: find.byKey(const ValueKey('student-assignment-delete'))));
      await t.pumpAndSettle();
      await app.settle();
      expect(find.text('Soon one'), findsNothing);
      expect(find.text('Deleted "Soon one".'), findsOneWidget);
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(find.text('Soon one'), findsOneWidget);
    });

    tw('Create task makes a linked task due the same day', (t) async {
      final app = await world(t);
      await t.tap(find.descendant(
          of: row('Soon one'),
          matching: find.byKey(const ValueKey('student-assignment-task'))));
      await t.pumpAndSettle();
      await app.settle();
      final a = (await app.write(() => assignmentsOf(app).list()))
          .firstWhere((x) => x.title == 'Soon one');
      expect(a.taskId, isNotNull);
      final task = await app.write(() => app.tasks.find(a.taskId!));
      expect(task!.title, 'Art: Soon one');
      expect(task.dueDate, testToday.addDays(2));
      expect(
        find.descendant(
            of: row('Soon one'),
            matching:
                find.byKey(const ValueKey('student-assignment-open-task'))),
        findsOneWidget,
      );
    });
  });

  group('exams', () {
    tw('no exams says so', (t) async {
      await open(t, seed: (s) async {
        await makeSubject(s, 'Maths');
      });
      expect(find.text('No exams yet. Add one to count down to it.'),
          findsOneWidget);
    });

    tw('the list counts down, passed ones count back', (t) async {
      await open(t, seed: (s) async {
        final m = await makeSubject(s, 'Maths');
        final e = s.container.read(examRepositoryProvider);
        await e.create(subjectId: m.id, examDate: s.day(0), title: 'Midterm');
        await e.create(subjectId: m.id, examDate: s.day(1));
        await e.create(subjectId: m.id, examDate: s.day(10), weightBp: 4000);
        await e.create(
            subjectId: m.id, examDate: s.day(-2), title: 'Quiz', gradeBp: 7550);
      });
      expect(find.text('Maths: Midterm'), findsOneWidget);
      expect(find.text('in 1 day'), findsOneWidget);
      expect(find.text('in 10 days'), findsOneWidget);
      expect(find.text('2 days ago'), findsOneWidget);
      expect(find.text('Weight 40%'), findsOneWidget);
      expect(find.text('Score 75.5%'), findsOneWidget);
    });

    tw('Add exam needs a subject and a date, then saves', (t) async {
      late SubjectRow m;
      final app = await open(t, seed: (s) async {
        m = await makeSubject(s, 'Maths');
      });
      await tapKey(t, 'student-add-exam');
      await tapKey(t, 'student-exam-save');
      expect(find.text('Choose the exam date.'), findsOneWidget);
      await t.enterText(dialogFields().at(0), 'Final');
      t.widget<TfDateField>(find.byType(TfDateField)).onChanged!(
        const TfDate(2026, 11, 20),
      );
      await t.pumpAndSettle();
      await tapKey(t, 'student-exam-save');
      await app.settle();
      final exams = await app.write(() => examsOf(app).list());
      expect(exams.single.subjectId, m.id);
      expect(exams.single.title, 'Final');
      expect(exams.single.examDate, LocalDate(2026, 11, 20));
      expect(find.text('in 19 days'), findsWidgets);
    });

    tw('delete and Undo', (t) async {
      final app = await open(t, seed: (s) async {
        final m = await makeSubject(s, 'Maths');
        await s.container
            .read(examRepositoryProvider)
            .create(subjectId: m.id, examDate: s.day(4), title: 'Final');
      });
      await tapKey(t, 'student-exam-delete');
      await app.settle();
      expect(await app.write(() => examsOf(app).list()), isEmpty);
      expect(find.text('Deleted the exam "Final".'), findsOneWidget);
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(await app.write(() => examsOf(app).list()), hasLength(1));
    });
  });

  group('study time', () {
    tw('nothing logged: a sentence, no heat map', (t) async {
      await open(t, seed: (s) async {
        await makeSubject(s, 'Maths');
      });
      expect(
          find.text(
              'No study time logged yet. Log a session to start the heat map.'),
          findsOneWidget);
      expect(find.byKey(const ValueKey('student-heatmap')), findsNothing);
    });

    tw('logging time validates, totals per subject and in the heat map',
        (t) async {
      late SubjectRow m;
      final app = await open(t, seed: (s) async {
        m = await makeSubject(s, 'Maths');
      });
      await tapKey(t, 'student-log-study');
      await t.enterText(dialogFields().first, '0');
      await tapKey(t, 'student-study-save');
      expect(find.text('Enter whole minutes from 1 to 1440.'), findsOneWidget);
      await t.enterText(dialogFields().first, '45');
      await tapKey(t, 'student-study-save');
      await app.settle();
      final logs = await app.write(() => logsOf(app).list());
      expect(logs.single.minutes, 45);
      expect(logs.single.subjectId, m.id);
      expect(logs.single.onDate, testToday);
      expect(find.text('Logged 45 minutes for Maths.'), findsOneWidget);
      expect(
        t.widget<Text>(find.byKey(const ValueKey('student-study-total'))).data,
        'Studied 45 min',
      );
      expect(find.byKey(const ValueKey('student-heatmap')), findsOneWidget);
      expect(find.text('Studied 45 min'), findsWidgets);
    });

    tw('Undo removes the entry while it is untouched', (t) async {
      final app = await open(t, seed: (s) async {
        await makeSubject(s, 'Maths');
      });
      await tapKey(t, 'student-log-study');
      await t.enterText(dialogFields().first, '30');
      await tapKey(t, 'student-study-save');
      await app.settle();
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(await app.write(() => logsOf(app).list()), isEmpty);
    });

    tw('a subject card logs for its own subject', (t) async {
      late SubjectRow b;
      final app = await open(t, seed: (s) async {
        await makeSubject(s, 'Alpha');
        b = await makeSubject(s, 'Beta');
      });
      await tapVisible(
          t,
          find.descendant(
            of: find.byKey(ValueKey('student-subject-${b.id}')),
            matching: find.byKey(const ValueKey('student-subject-log')),
          ));
      await t.pumpAndSettle();
      await t.enterText(dialogFields().first, '20');
      await tapKey(t, 'student-study-save');
      await app.settle();
      expect(
          (await app.write(() => logsOf(app).list())).single.subjectId, b.id);
    });
  });

  group('error isolation', () {
    tw('a failing exams section does not take the rest down', (t) async {
      await open(
        t,
        overrides: [
          studentExamsProvider.overrideWith(
            (ref) => Stream<List<ExamRow>>.error(StateError('boom')),
          ),
        ],
        seed: (s) async {
          final m = await makeSubject(s, 'Maths', letter: 'A');
          await s.container
              .read(assignmentRepositoryProvider)
              .create(subjectId: m.id, title: 'Essay', dueDate: s.day(1));
        },
      );
      expect(find.text('This part could not be loaded'), findsOneWidget);
      expect(find.text('Essay'), findsOneWidget);
      expect(find.byKey(const ValueKey('student-gpa')), findsOneWidget);
    });

    tw('a failing summary leaves subjects and assignments', (t) async {
      await open(
        t,
        overrides: [
          studentSummaryProvider.overrideWith(
            (ref) => Stream<StudentSummary>.error(StateError('boom')),
          ),
        ],
        seed: (s) async {
          final m = await makeSubject(s, 'Maths');
          await s.container
              .read(assignmentRepositoryProvider)
              .create(subjectId: m.id, title: 'Essay');
        },
      );
      expect(find.text('This part could not be loaded'), findsWidgets);
      expect(find.text('Essay'), findsOneWidget);
      expect(find.byKey(const ValueKey('student-subjects')), findsOneWidget);
    });
  });

  group('modules and entry points', () {
    tw('Student mode goes with the Projects module', (t) async {
      expect(moduleForPath('/student'), AppModule.projects);
      expect(
        paletteCommandModule(PaletteCommandIds.goStudent),
        AppModule.projects,
      );
      expect(const StudentRoute().location, '/student');
      const hidden = ModuleSelection(hidden: {AppModule.projects});
      expect(hidden.isEnabled(moduleForPath('/student')!), isFalse);
    });

    tw('the command palette offers it, and not with Projects hidden',
        (t) async {
      late AppLocalizations l10n;
      final app = await pumpApp(
        t,
        home: Builder(builder: (context) {
          l10n = context.l10n;
          return const SizedBox();
        }),
        overrides: [
          moduleSelectionProvider.overrideWith(_HiddenProjects.new),
        ],
      );
      final all = [
        for (final b in defaultPaletteCommandBuilders)
          for (final c in b(l10n)) c.id,
      ];
      expect(all, contains(PaletteCommandIds.goStudent));
      await app.write(() => app.container.read(moduleSelectionProvider.future));
      final shown = [
        for (final c in allPaletteCommands(app.container, l10n)) c.id,
      ];
      expect(shown, isNot(contains(PaletteCommandIds.goStudent)));
      expect(shown, contains(PaletteCommandIds.createTask));
    });
  });

  group('keyboard', () {
    tw('Tab reaches Add subject and Enter opens its form, Escape closes it',
        (t) async {
      await open(t, seed: (s) async {
        await makeSubject(s, 'Maths');
      });
      var guard = 0;
      bool onAdd() {
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused == null) return false;
        var found = false;
        focused.visitAncestorElements((e) {
          if (e.widget.key == const ValueKey('student-add-subject')) {
            found = true;
          }
          return !found;
        });
        return found;
      }

      while (!onAdd() && guard++ < 30) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      expect(onAdd(), isTrue, reason: 'Add subject is a tab stop');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.text('New subject'), findsOneWidget);
      await pressEscape(t);
      expect(find.text('New subject'), findsNothing);
    });

    tw('a form submits with Enter in its last text field', (t) async {
      final app = await open(t, seed: (s) async {
        await makeSubject(s, 'Maths');
      });
      await tapKey(t, 'student-log-study');
      await t.enterText(dialogFields().first, '15');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      await app.settle();
      expect(await app.write(() => logsOf(app).list()), hasLength(1));
    });
  });

  group('layout', () {
    Future<void> seedFull(Seeder s) async {
      final m = await makeSubject(s, 'A subject with a rather long name',
          credits: 35,
          letter: 'B',
          target: 'A',
          semester: '2026 Fall',
          teacher: 'Professor With A Long Name');
      final a = s.container.read(assignmentRepositoryProvider);
      await a.create(
          subjectId: m.id,
          title: 'An assignment with a deliberately long title that wraps',
          dueDate: s.day(-4));
      await a.create(subjectId: m.id, title: 'Soon', dueDate: s.day(2));
      await s.container.read(examRepositoryProvider).create(
          subjectId: m.id, examDate: s.day(6), title: 'A long exam title');
      await s.container
          .read(studyLogRepositoryProvider)
          .add(subjectId: m.id, minutes: 95, onDate: s.day(-2));
    }

    for (final platform in TfPlatformKind.values) {
      tw('360 px at 2x text on ${platform.name}: the page and every form',
          (t) async {
        await open(t,
            size: const Size(360, 700),
            platform: platform,
            textScale: 2,
            seed: seedFull);
        expect(t.takeException(), isNull);
        for (final key in [
          'student-add-subject',
          'student-add-assignment',
          'student-add-exam',
          'student-log-study',
        ]) {
          await tapKey(t, key);
          expect(t.takeException(), isNull, reason: key);
          expect(find.byType(TfDialog), findsOneWidget, reason: key);
          await pressEscape(t);
        }
        await t.drag(find.byKey(const ValueKey('student-scroll')),
            const Offset(0, -6000));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });

      tw('the setup state fits at 360 px and 2x text on ${platform.name}',
          (t) async {
        await open(t,
            size: const Size(360, 640), platform: platform, textScale: 2);
        expect(t.takeException(), isNull);
        expect(find.text('Student mode is not set up yet'), findsOneWidget);
      });
    }

    tw('wide windows put the assignments beside the GPA', (t) async {
      await open(t, size: const Size(1280, 1400), seed: seedFull);
      final assignments = t.getTopLeft(
        find.byKey(const ValueKey('student-assignments')),
      );
      final summary = t.getTopLeft(
        find.byKey(const ValueKey('student-summary')),
      );
      expect(summary.dy, assignments.dy);
      expect(summary.dx, greaterThan(assignments.dx));
    });

    tw('narrow windows stack the GPA above the subjects and assignments',
        (t) async {
      await open(t, size: const Size(600, 1400), seed: seedFull);
      final summary =
          t.getTopLeft(find.byKey(const ValueKey('student-summary')));
      final subjects =
          t.getTopLeft(find.byKey(const ValueKey('student-subjects')));
      final assignments =
          t.getTopLeft(find.byKey(const ValueKey('student-assignments')));
      expect(summary.dy, lessThan(subjects.dy));
      expect(subjects.dy, lessThan(assignments.dy));
    });
  });
}
