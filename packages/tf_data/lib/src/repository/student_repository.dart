/// Student mode data (S-35, P7-T30): subjects, assignments, exams and study
/// time, and the GPA read model.
///
/// **Rules** (grades, GPA, projected GPA, credits, the weighted course grade,
/// exam countdown, study totals) live in tf_domain (`student/grading.dart`) and
/// use integers only: credits in tenths, grades in hundredths of a percent,
/// grade points in 0.0001. This file stores and reads; [StudentReader] hands
/// the rows to the domain.
///
/// **Deleting a subject** that has assignments, exams or study logs is REFUSED
/// (`DeleteRestrictedException`, restrict-by-policy edges): the person archives
/// it instead. A subject with nothing on it can be deleted. Study logs are
/// append-only facts (a correction is a delete and a new row).
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import '../tables/tables_p7.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes `subjects`.
final class SubjectRepository {
  SubjectRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  Future<SubjectRow> create({
    required String name,
    int creditsTenths = 0,
    String? colour,
    String? icon,
    String? teacher,
    String? semester,
    String? targetGrade,
  }) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
    _checkCredits(creditsTenths);
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.subjects).insert(
            SubjectsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: name.trim(),
              creditsTenths: Value(creditsTenths),
              colour: Value(colour),
              icon: Value(icon),
              teacher: Value(teacher),
              semester: Value(semester),
              targetGrade: Value(targetGrade),
              position: Value(await _nextPosition()),
            ),
          );
      return (await find(id))!;
    });
  }

  static void _checkCredits(int tenths) {
    if (tenths < 0 || tenths > 1000) {
      throw ArgumentError.value(tenths, 'creditsTenths', 'must be 0..1000');
    }
  }

  Future<int> _nextPosition() async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS p FROM subjects '
      'WHERE deleted_at IS NULL',
      readsFrom: {_db.subjects},
    ).getSingle();
    return row.read<int>('p');
  }

  Future<SubjectRow?> find(String id) => (_db.select(_db.subjects)
        ..where((s) => s.id.equals(id) & s.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live subjects; archived ones only with [includeArchived].
  Future<List<SubjectRow>> list({bool includeArchived = false}) =>
      (_db.select(_db.subjects)
            ..where((s) =>
                s.deletedAt.isNull() &
                (includeArchived
                    ? const Constant(true)
                    : s.archived.equals(false)))
            ..orderBy([
              (s) => OrderingTerm.asc(s.position),
              (s) => OrderingTerm.asc(s.name),
              (s) => OrderingTerm.asc(s.id),
            ]))
          .get();

  Future<SubjectRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<int> creditsTenths = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> teacher = const Value.absent(),
    Value<String?> semester = const Value.absent(),
    Value<String?> letterGrade = const Value.absent(),
    Value<String?> targetGrade = const Value.absent(),
    Value<bool> archived = const Value.absent(),
  }) {
    if (name.present && name.value.trim().isEmpty) {
      throw ArgumentError.value(name.value, 'name', 'cannot be blank');
    }
    if (creditsTenths.present) _checkCredits(creditsTenths.value);
    return _db.transaction(() async {
      if (await find(id) == null) {
        throw StateError('Subject $id does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.subjects)..where((s) => s.id.equals(id))).write(
        SubjectsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name.present ? Value(name.value.trim()) : const Value.absent(),
          creditsTenths: creditsTenths,
          colour: colour,
          icon: icon,
          teacher: teacher,
          semester: semester,
          letterGrade: letterGrade,
          targetGrade: targetGrade,
          archived: archived,
        ),
      );
      return (await find(id))!;
    });
  }

  Future<SubjectRow> archive(String id) =>
      update(id, archived: const Value(true));

  Future<SubjectRow> unarchive(String id) =>
      update(id, archived: const Value(false));

  /// Deletes an empty subject. Throws [DeleteRestrictedException] while it has
  /// assignments, exams or study logs (archive it instead).
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('subjects', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('subjects', id, expectedHlc: expectedHlc);
}

/// Reads and writes `assignments`.
final class AssignmentRepository {
  AssignmentRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  static void _check(String? type, int? gradeBp, int? weightBp) {
    if (type != null && !assignmentTypes.contains(type)) {
      throw ArgumentError.value(type, 'assignmentType', 'is not a type');
    }
    if (gradeBp != null && (gradeBp < 0 || gradeBp > 100000)) {
      throw ArgumentError.value(gradeBp, 'gradeBp', 'must be 0..100000');
    }
    if (weightBp != null && (weightBp < 0 || weightBp > 10000)) {
      throw ArgumentError.value(weightBp, 'weightBp', 'must be 0..10000');
    }
  }

  Future<AssignmentRow> create({
    required String subjectId,
    required String title,
    String assignmentType = 'homework',
    LocalDate? dueDate,
    int? gradeBp,
    int weightBp = 0,
    String? taskId,
  }) {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'cannot be blank');
    }
    _check(assignmentType, gradeBp, weightBp);
    return _db.transaction(() async {
      if (!await _live('subjects', subjectId)) {
        throw StateError('Subject $subjectId does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.assignments).insert(
            AssignmentsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              subjectId: subjectId,
              title: title.trim(),
              assignmentType: Value(assignmentType),
              dueDate: Value(dueDate),
              gradeBp: Value(gradeBp),
              weightBp: Value(weightBp),
              taskId: Value(taskId),
            ),
          );
      return (await find(id))!;
    });
  }

  Future<AssignmentRow?> find(String id) => (_db.select(_db.assignments)
        ..where((a) => a.id.equals(id) & a.deletedAt.isNull()))
      .getSingleOrNull();

  /// The live assignments of [subjectId] (or all), by due date then title.
  Future<List<AssignmentRow>> list({String? subjectId}) =>
      (_db.select(_db.assignments)
            ..where((a) =>
                a.deletedAt.isNull() &
                (subjectId == null
                    ? const Constant(true)
                    : a.subjectId.equals(subjectId)))
            ..orderBy([
              (a) => OrderingTerm.asc(a.dueDate),
              (a) => OrderingTerm.asc(a.title),
              (a) => OrderingTerm.asc(a.id),
            ]))
          .get();

  Future<AssignmentRow> update(
    String id, {
    Value<String> title = const Value.absent(),
    Value<String> assignmentType = const Value.absent(),
    Value<LocalDate?> dueDate = const Value.absent(),
    Value<String> status = const Value.absent(),
    Value<int?> gradeBp = const Value.absent(),
    Value<int> weightBp = const Value.absent(),
    Value<String?> taskId = const Value.absent(),
  }) {
    if (title.present && title.value.trim().isEmpty) {
      throw ArgumentError.value(title.value, 'title', 'cannot be blank');
    }
    if (status.present && !const {'todo', 'done'}.contains(status.value)) {
      throw ArgumentError.value(status.value, 'status', 'is todo or done');
    }
    _check(
      assignmentType.present ? assignmentType.value : null,
      gradeBp.present ? gradeBp.value : null,
      weightBp.present ? weightBp.value : null,
    );
    return _db.transaction(() async {
      if (await find(id) == null) {
        throw StateError('Assignment $id does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.assignments)..where((a) => a.id.equals(id))).write(
        AssignmentsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          title:
              title.present ? Value(title.value.trim()) : const Value.absent(),
          assignmentType: assignmentType,
          dueDate: dueDate,
          status: status,
          gradeBp: gradeBp,
          weightBp: weightBp,
          taskId: taskId,
        ),
      );
      return (await find(id))!;
    });
  }

  Future<AssignmentRow> setDone(String id, {required bool done}) =>
      update(id, status: Value(done ? 'done' : 'todo'));

  /// Open assignments past their due date as of [today] (derived, never a
  /// flag).
  Future<List<AssignmentRow>> overdue(LocalDate today) async => [
        for (final a in await list())
          if (a.status != 'done' &&
              a.dueDate != null &&
              a.dueDate!.isBefore(today))
            a,
      ];

  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('assignments', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('assignments', id, expectedHlc: expectedHlc);

  Future<bool> _live(String table, String id) async => (await _db.customSelect(
        'SELECT 1 FROM $table WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(id)],
      ).get())
          .isNotEmpty;
}

/// Reads and writes `exams`.
final class ExamRepository {
  ExamRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  Future<ExamRow> create({
    required String subjectId,
    required LocalDate examDate,
    String title = '',
    int? gradeBp,
    int weightBp = 0,
  }) {
    AssignmentRepository._check(null, gradeBp, weightBp);
    return _db.transaction(() async {
      final subject = await _db.customSelect(
        'SELECT 1 FROM subjects WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(subjectId)],
      ).get();
      if (subject.isEmpty) {
        throw StateError('Subject $subjectId does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.exams).insert(
            ExamsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              subjectId: subjectId,
              examDate: examDate,
              title: Value(title.trim()),
              gradeBp: Value(gradeBp),
              weightBp: Value(weightBp),
            ),
          );
      return (await find(id))!;
    });
  }

  Future<ExamRow?> find(String id) => (_db.select(_db.exams)
        ..where((e) => e.id.equals(id) & e.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live exams by date, soonest first.
  Future<List<ExamRow>> list({String? subjectId}) => (_db.select(_db.exams)
        ..where((e) =>
            e.deletedAt.isNull() &
            (subjectId == null
                ? const Constant(true)
                : e.subjectId.equals(subjectId)))
        ..orderBy([
          (e) => OrderingTerm.asc(e.examDate),
          (e) => OrderingTerm.asc(e.id),
        ]))
      .get();

  /// The next exam on or after [today] and the days to it, or null.
  Future<({ExamRow exam, int days})?> next(LocalDate today) async {
    for (final e in await list()) {
      final d = examCountdownDays(e.examDate, today);
      if (d >= 0) return (exam: e, days: d);
    }
    return null;
  }

  Future<ExamRow> update(
    String id, {
    Value<String> title = const Value.absent(),
    Value<LocalDate> examDate = const Value.absent(),
    Value<int?> gradeBp = const Value.absent(),
    Value<int> weightBp = const Value.absent(),
  }) {
    AssignmentRepository._check(
      null,
      gradeBp.present ? gradeBp.value : null,
      weightBp.present ? weightBp.value : null,
    );
    return _db.transaction(() async {
      if (await find(id) == null) {
        throw StateError('Exam $id does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.exams)..where((e) => e.id.equals(id))).write(
        ExamsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          title: title,
          examDate: examDate,
          gradeBp: gradeBp,
          weightBp: weightBp,
        ),
      );
      return (await find(id))!;
    });
  }

  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('exams', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('exams', id, expectedHlc: expectedHlc);
}

/// Reads and writes `study_logs` (append-only).
final class StudyLogRepository {
  StudyLogRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Logs [minutes] (1..1440) of study on [onDate].
  Future<StudyLogRow> add({
    required String subjectId,
    required int minutes,
    required LocalDate onDate,
    String? focusSessionId,
  }) {
    if (minutes < 1 || minutes > 1440) {
      throw ArgumentError.value(minutes, 'minutes', 'must be 1..1440');
    }
    return _db.transaction(() async {
      final subject = await _db.customSelect(
        'SELECT 1 FROM subjects WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(subjectId)],
      ).get();
      if (subject.isEmpty) {
        throw StateError('Subject $subjectId does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.studyLogs).insert(
            StudyLogsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              subjectId: subjectId,
              minutes: minutes,
              onDate: onDate,
              focusSessionId: Value(focusSessionId),
            ),
          );
      return (_db.select(_db.studyLogs)..where((l) => l.id.equals(id)))
          .getSingle();
    });
  }

  /// The live entries between [from] and [to] inclusive (or all), by date.
  Future<List<StudyLogRow>> list({
    String? subjectId,
    LocalDate? from,
    LocalDate? to,
  }) =>
      (_db.select(_db.studyLogs)
            ..where((l) {
              var cond = l.deletedAt.isNull();
              if (subjectId != null)
                cond = cond & l.subjectId.equals(subjectId);
              if (from != null) {
                cond = cond & l.onDate.isBiggerOrEqualValue(from.toString());
              }
              if (to != null) {
                cond = cond & l.onDate.isSmallerOrEqualValue(to.toString());
              }
              return cond;
            })
            ..orderBy([
              (l) => OrderingTerm.asc(l.onDate),
              (l) => OrderingTerm.asc(l.id),
            ]))
          .get();

  /// Removes an entry (a tombstone); the person logs the right one again.
  Future<SubtreeCounts> remove(String id) =>
      _tombstones.softDelete('study_logs', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('study_logs', id, expectedHlc: expectedHlc);
}

/// What the student screen shows, folded by the domain.
final class StudentSummary {
  const StudentSummary({
    required this.gpa,
    required this.projectedGpa,
    required this.creditsCompletedTenths,
    required this.trend,
    required this.study,
    required this.nextExamDays,
  });

  /// Grade points in 0.0001, or null while nothing is graded.
  final GradePoints? gpa;
  final GradePoints? projectedGpa;
  final int creditsCompletedTenths;
  final List<GpaTrendPoint> trend;
  final StudyTotals study;
  final int? nextExamDays;
}

/// Reads the student rows and hands them to the domain.
final class StudentReader {
  StudentReader(this._db, {this.scale = GradeScale.standard});

  final TaskFlowDatabase _db;

  /// The grade scale (configurable; default is the old app's letter map).
  final GradeScale scale;

  Future<List<CourseGrade>> _courses() async {
    final rows = await (_db.select(_db.subjects)
          ..where((s) => s.deletedAt.isNull()))
        .get();
    return [
      for (final s in rows)
        CourseGrade(
          id: s.id,
          creditsTenths: s.creditsTenths,
          letter: s.letterGrade,
          targetLetter: s.targetGrade,
          semester: s.semester,
        ),
    ];
  }

  /// The weighted grade of a subject so far (assignments and exams with their
  /// weights), in hundredths of a percent, or null.
  Future<int?> coursePercentBp(String subjectId) async {
    final a = await (_db.select(_db.assignments)
          ..where((x) => x.deletedAt.isNull() & x.subjectId.equals(subjectId)))
        .get();
    final e = await (_db.select(_db.exams)
          ..where((x) => x.deletedAt.isNull() & x.subjectId.equals(subjectId)))
        .get();
    return weightedCoursePercentBp([
      for (final r in a) GradedItem(scoreBp: r.gradeBp, weightBp: r.weightBp),
      for (final r in e) GradedItem(scoreBp: r.gradeBp, weightBp: r.weightBp),
    ]);
  }

  Future<StudentSummary> summary({required LocalDate today}) async {
    final courses = await _courses();
    final semesters = <String>[];
    // Semester labels sorted as text (`2026 Fall` style labels sort by year);
    // a person who needs another order names the labels to sort that way.
    for (final c in courses) {
      final s = c.semester;
      if (s != null && !semesters.contains(s)) semesters.add(s);
    }
    semesters.sort();
    final logs = await (_db.select(_db.studyLogs)
          ..where((l) => l.deletedAt.isNull()))
        .get();
    final exams = await (_db.select(_db.exams)
          ..where((e) => e.deletedAt.isNull())
          ..orderBy([(e) => OrderingTerm.asc(e.examDate)]))
        .get();
    int? nextExam;
    for (final e in exams) {
      final d = examCountdownDays(e.examDate, today);
      if (d >= 0) {
        nextExam = d;
        break;
      }
    }
    return StudentSummary(
      gpa: gpa(courses, scale),
      projectedGpa: projectedGpa(courses, scale),
      creditsCompletedTenths: creditsCompleted(courses, scale),
      trend: gpaTrend(courses, scale, semesters),
      study: studyTotals([
        for (final l in logs)
          StudyBlock(
            subjectId: l.subjectId,
            minutes: l.minutes,
            onDate: l.onDate,
          ),
      ]),
      nextExamDays: nextExam,
    );
  }
}
