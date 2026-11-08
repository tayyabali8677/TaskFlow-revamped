/// Schema step E (P7-T30, T29): student mode data and the dashboard widget
/// layout, with the tf_domain grading rules.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late SubjectRepository subjects;
  late AssignmentRepository assignments;
  late ExamRepository exams;
  late StudyLogRepository study;
  late StudentReader reader;
  late DashboardWidgetRepository widgets;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    tombstones = TombstoneService(db, fixture.sync);
    subjects = SubjectRepository(db, fixture.sync, tombstones);
    assignments = AssignmentRepository(db, fixture.sync, tombstones);
    exams = ExamRepository(db, fixture.sync, tombstones);
    study = StudyLogRepository(db, fixture.sync, tombstones);
    reader = StudentReader(db);
    widgets = DashboardWidgetRepository(db, fixture.sync, tombstones);
  });

  tearDown(() => db.close());

  final today = LocalDate(2026, 3, 1);

  group('subjects', () {
    test('create, order, update, archive', () async {
      final a = await subjects.create(name: ' Anatomy ', creditsTenths: 30);
      final b = await subjects.create(name: 'Biochem', creditsTenths: 35);
      expect(a.name, 'Anatomy');
      expect(
          (await subjects.list()).map((s) => s.name), ['Anatomy', 'Biochem']);
      await subjects.update(a.id, letterGrade: const Value('A-'));
      await subjects.archive(b.id);
      expect((await subjects.list()).map((s) => s.name), ['Anatomy']);
      expect(await subjects.list(includeArchived: true), hasLength(2));
      await subjects.unarchive(b.id);
      expect(await subjects.list(), hasLength(2));
    });

    test('validation', () async {
      expect(() => subjects.create(name: ' '), throwsArgumentError);
      expect(() => subjects.create(name: 'x', creditsTenths: -1),
          throwsArgumentError);
      expect(() => subjects.create(name: 'x', creditsTenths: 1001),
          throwsArgumentError);
      final s = await subjects.create(name: 'x');
      expect(() => subjects.update(s.id, creditsTenths: const Value(-5)),
          throwsArgumentError);
    });

    test('a subject with work cannot be deleted; an empty one can; undo',
        () async {
      final busy = await subjects.create(name: 'busy');
      await assignments.create(subjectId: busy.id, title: 'HW 1');
      await expectLater(() => subjects.delete(busy.id),
          throwsA(isA<DeleteRestrictedException>()));
      final empty = await subjects.create(name: 'empty');
      final done = await subjects.delete(empty.id);
      expect(await subjects.find(empty.id), isNull);
      await subjects.restore(empty.id, expectedHlc: done.deleteHlc!);
      expect(await subjects.find(empty.id), isNotNull);
      // Exams and study time block it too.
      final other = await subjects.create(name: 'other');
      await exams.create(subjectId: other.id, examDate: today);
      await expectLater(() => subjects.delete(other.id),
          throwsA(isA<DeleteRestrictedException>()));
      final third = await subjects.create(name: 'third');
      await study.add(subjectId: third.id, minutes: 30, onDate: today);
      await expectLater(() => subjects.delete(third.id),
          throwsA(isA<DeleteRestrictedException>()));
    });
  });

  group('assignments and exams', () {
    test(
        'an assignment needs a live subject; type, grade and weight are checked',
        () async {
      expect(() => assignments.create(subjectId: 'ghost', title: 'x'),
          throwsStateError);
      final s = await subjects.create(name: 's');
      expect(() => assignments.create(subjectId: s.id, title: ' '),
          throwsArgumentError);
      expect(
          () => assignments.create(
              subjectId: s.id, title: 'x', assignmentType: 'essay'),
          throwsArgumentError);
      expect(
          () =>
              assignments.create(subjectId: s.id, title: 'x', weightBp: 10001),
          throwsArgumentError);
      expect(() => assignments.create(subjectId: s.id, title: 'x', gradeBp: -1),
          throwsArgumentError);
      for (final t in assignmentTypes) {
        await assignments.create(subjectId: s.id, title: t, assignmentType: t);
      }
    });

    test('done, overdue is derived, grade update', () async {
      final s = await subjects.create(name: 's');
      final late = await assignments.create(
          subjectId: s.id, title: 'late', dueDate: today.addDays(-1));
      await assignments.create(
          subjectId: s.id, title: 'soon', dueDate: today.addDays(3));
      expect((await assignments.overdue(today)).map((a) => a.id), [late.id]);
      await assignments.setDone(late.id, done: true);
      expect(await assignments.overdue(today), isEmpty);
      final g = await assignments.update(late.id, gradeBp: const Value(8550));
      expect(g.gradeBp, 8550);
      expect(() => assignments.update(late.id, status: const Value('maybe')),
          throwsArgumentError);
    });

    test('an exam countdown and the next exam', () async {
      final s = await subjects.create(name: 's');
      await exams.create(subjectId: s.id, examDate: today.addDays(-3));
      final soon =
          await exams.create(subjectId: s.id, examDate: today.addDays(10));
      await exams.create(subjectId: s.id, examDate: today.addDays(20));
      final next = (await exams.next(today))!;
      expect(next.exam.id, soon.id);
      expect(next.days, 10);
      expect((await exams.list(subjectId: s.id)).first.examDate,
          today.addDays(-3));
    });

    test('study logs are append-only facts; removing is a tombstone', () async {
      final s = await subjects.create(name: 's');
      expect(() => study.add(subjectId: s.id, minutes: 0, onDate: today),
          throwsArgumentError);
      expect(() => study.add(subjectId: s.id, minutes: 1441, onDate: today),
          throwsArgumentError);
      final a = await study.add(subjectId: s.id, minutes: 45, onDate: today);
      await study.add(
          subjectId: s.id,
          minutes: 30,
          onDate: today.addDays(1),
          focusSessionId: 'f1');
      expect(await study.list(from: today, to: today), hasLength(1));
      await expectLater(
        () => db.customStatement('UPDATE study_logs SET minutes = 999'),
        throwsA(predicate((e) => '$e'.contains('tf_append'))),
      );
      final done = await study.remove(a.id);
      expect(await study.list(), hasLength(1));
      await study.restore(a.id, expectedHlc: done.deleteHlc!);
      expect(await study.list(), hasLength(2));
    });
  });

  group('the read model', () {
    test('GPA, projected GPA, credits, trend, study totals and the next exam',
        () async {
      final a = await subjects.create(
          name: 'A',
          creditsTenths: 30,
          semester: '2026 Spring',
          targetGrade: 'A');
      final b = await subjects.create(
          name: 'B',
          creditsTenths: 30,
          semester: '2026 Spring',
          targetGrade: 'B');
      final c = await subjects.create(
          name: 'C',
          creditsTenths: 30,
          semester: '2026 Fall',
          targetGrade: 'A');
      await subjects.update(a.id, letterGrade: const Value('A'));
      await subjects.update(b.id, letterGrade: const Value('C'));
      await study.add(subjectId: a.id, minutes: 60, onDate: today);
      await study.add(subjectId: b.id, minutes: 30, onDate: today);
      await exams.create(subjectId: c.id, examDate: today.addDays(5));
      final s = await reader.summary(today: today);
      expect(s.gpa, 30000, reason: '(4.0 + 2.0) / 2, in 0.0001');
      expect(s.projectedGpa, 33333,
          reason: 'C is not graded: it aims for an A');
      expect(s.creditsCompletedTenths, 60);
      expect(s.trend.map((p) => p.semester), ['2026 Spring']);
      expect(s.study.totalMinutes, 90);
      expect(s.study.byDay[today], 90);
      expect(s.nextExamDays, 5);
    });

    test('nothing graded is null, not zero', () async {
      await subjects.create(name: 'A', creditsTenths: 30);
      final s = await reader.summary(today: today);
      expect(s.gpa, isNull);
      expect(s.nextExamDays, isNull);
    });

    test('the weighted course percent uses assignments and exams', () async {
      final s = await subjects.create(name: 's');
      await assignments.create(
          subjectId: s.id, title: 'a', gradeBp: 9000, weightBp: 3000);
      await assignments.create(
          subjectId: s.id, title: 'ungraded', weightBp: 3000);
      await exams.create(
          subjectId: s.id, examDate: today, gradeBp: 8000, weightBp: 1000);
      expect(await reader.coursePercentBp(s.id), 8750);
    });

    test('a configured scale changes the points', () async {
      final a = await subjects.create(name: 'A', creditsTenths: 10);
      await subjects.update(a.id, letterGrade: const Value('P'));
      final pass = StudentReader(db,
          scale: const GradeScale([GradeStep('P', 40000), GradeStep('NP', 0)]));
      expect((await pass.summary(today: today)).gpa, 40000);
      expect((await reader.summary(today: today)).gpa, isNull,
          reason: 'the default scale has no P');
    });

    test('no money or grade column is a float', () async {
      for (final t in ['subjects', 'assignments', 'exams', 'study_logs']) {
        final cols = await db.customSelect("PRAGMA table_info('$t')").get();
        for (final c in cols) {
          expect(c.read<String>('type').toUpperCase(), isNot('REAL'),
              reason: '$t.${c.read<String>('name')}');
        }
      }
    });
  });

  group('dashboard widgets', () {
    test('add in order, move between neighbours with one write', () async {
      final a = await widgets.add(kind: 'today_tasks');
      final b = await widgets.add(kind: 'focus_score', size: 'small');
      final c = await widgets.add(kind: 'quick_add');
      expect((await widgets.list()).map((w) => w.kind),
          ['today_tasks', 'focus_score', 'quick_add']);
      final moved = await widgets.move(c.id, beforeId: b.id, afterId: a.id);
      expect((await widgets.list()).map((w) => w.id), [a.id, c.id, b.id]);
      expect(moved.position.compareTo(a.position), greaterThan(0));
      final untouched = (await widgets.find(a.id))!;
      expect(untouched.hlc, a.hlc, reason: 'neighbours are not rewritten');
    });

    test('update writes only what differs; validation', () async {
      final w = await widgets.add(kind: 'x');
      final same = await widgets.update(w.id, size: 'medium', enabled: true);
      expect(same.hlc, w.hlc);
      final big =
          await widgets.update(w.id, size: 'large', configJson: '{"a":1}');
      expect([big.size, big.configJson], ['large', '{"a":1}']);
      expect(() => widgets.update(w.id, size: 'huge'), throwsArgumentError);
      expect(() => widgets.add(kind: ' '), throwsArgumentError);
    });

    test(
        'built-ins are seeded once with deterministic ids; a removed one stays '
        'removed', () async {
      final first = await widgets.seedDefaults(['today_tasks', 'focus_score']);
      expect(first, [
        builtinDashboardWidgetId('today_tasks'),
        builtinDashboardWidgetId('focus_score'),
      ]);
      expect(
          await widgets.seedDefaults(['today_tasks', 'focus_score']), isEmpty);
      await widgets.remove(builtinDashboardWidgetId('focus_score'));
      expect(
          await widgets.seedDefaults(['today_tasks', 'focus_score']), isEmpty);
      expect(await widgets.list(), hasLength(1));
    });

    test('remove and undo', () async {
      final w = await widgets.add(kind: 'x');
      final done = await widgets.remove(w.id);
      expect(await widgets.list(), isEmpty);
      await widgets.restore(w.id, expectedHlc: done.deleteHlc!);
      expect(await widgets.list(), hasLength(1));
    });
  });

  test('the student tables are registered with the plan\'s classes', () {
    expect(specFor('subjects').syncClass, SyncClass.fieldLevelLww);
    expect(specFor('assignments').syncClass, SyncClass.fieldLevelLww);
    expect(specFor('exams').syncClass, SyncClass.fieldLevelLww);
    expect(specFor('study_logs').syncClass, SyncClass.appendOnly);
    expect(specFor('dashboard_widgets').syncClass, SyncClass.fieldLevelLww);
    expect(restrictingChildrenOf('subjects').map((e) => e.child),
        unorderedEquals(['assignments', 'exams', 'study_logs']));
  });
}
