/// The writes of Student mode that are not a form (P7-T31): mark done, delete,
/// archive, log study time, and make a task from an assignment.
///
/// Every destructive one shows a toast with a guarded Undo: it only runs when
/// the row still carries the clock the action stamped, so a later edit (here
/// or on another device) is never overwritten. A subject that has work cannot
/// be deleted; the person is offered to archive it instead.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../di/student_providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';

class StudentActions {
  StudentActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  AppLocalizations get _l10n => context.l10n;

  /// Checks or unchecks an assignment.
  Future<void> setDone(AssignmentRow a, {required bool done}) async {
    final repo = ref.read(assignmentRepositoryProvider);
    await runWrite(
      context,
      ref,
      where: 'student.done',
      message: _l10n.studentWriteFailed,
      write: () async {
        await repo.setDone(a.id, done: done);
      },
    );
  }

  Future<void> deleteAssignment(AssignmentRow a) async {
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = ref.read(assignmentRepositoryProvider);
    final tombstones = ref.read(tombstoneServiceProvider);
    SubtreeCounts? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'student.assignment.delete',
      message: l10n.studentWriteFailed,
      write: () async => done = await repo.delete(a.id),
    );
    final hlc = done?.deleteHlc;
    if (!ok || hlc == null) return;
    toaster.show(
      message: l10n.studentAssignmentDeleted(a.title),
      debugLabel: 'student.assignment.delete',
      undo: guardedRestore(
        tombstones,
        'assignments',
        a.id,
        deleteHlc: hlc,
      ),
    );
  }

  Future<void> deleteExam(ExamRow e, String name) async {
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = ref.read(examRepositoryProvider);
    final tombstones = ref.read(tombstoneServiceProvider);
    SubtreeCounts? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'student.exam.delete',
      message: l10n.studentWriteFailed,
      write: () async => done = await repo.delete(e.id),
    );
    final hlc = done?.deleteHlc;
    if (!ok || hlc == null) return;
    toaster.show(
      message: l10n.studentExamDeleted(name),
      debugLabel: 'student.exam.delete',
      undo: guardedRestore(tombstones, 'exams', e.id, deleteHlc: hlc),
    );
  }

  /// Archives or shows again; Undo puts it back when nothing changed since.
  Future<void> setArchived(SubjectRow s, {required bool archived}) async {
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = ref.read(subjectRepositoryProvider);
    String? hlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'student.subject.archive',
      message: l10n.studentWriteFailed,
      write: () async =>
          hlc = (await repo.update(s.id, archived: Value(archived))).hlc,
    );
    final stamped = hlc;
    if (!ok || stamped == null) return;
    toaster.show(
      message: archived
          ? l10n.studentSubjectArchived(s.name)
          : l10n.studentSubjectUnarchived(s.name),
      debugLabel: 'student.subject.archive',
      undo: () async {
        final now = (await repo.list(includeArchived: true))
            .where((x) => x.id == s.id)
            .firstOrNull;
        if (now == null || now.hlc != stamped) throw const UndoRefused();
        await repo.update(s.id, archived: Value(!archived));
      },
    );
  }

  /// Deletes an empty subject; one with work is refused and the person is
  /// offered to archive it.
  Future<void> deleteSubject(SubjectRow s) async {
    final l10n = _l10n;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.studentSubjectDeleteTitle(s.name),
      message: l10n.studentSubjectDeleteMessage,
      confirmLabel: l10n.studentSubjectDeleteConfirm,
      cancelLabel: l10n.studentCancel,
    );
    if (!confirmed || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    final repo = ref.read(subjectRepositoryProvider);
    final tombstones = ref.read(tombstoneServiceProvider);
    SubtreeCounts? done;
    var blocked = false;
    final ok = await runWrite(
      context,
      ref,
      where: 'student.subject.delete',
      message: l10n.studentWriteFailed,
      write: () async {
        try {
          done = await repo.delete(s.id);
        } on DeleteRestrictedException {
          blocked = true;
        }
      },
    );
    if (!ok) return;
    if (blocked) {
      if (!context.mounted) return;
      final archive = await showTfDestructiveDialog(
        context,
        title: l10n.studentSubjectBlockedTitle(s.name),
        message: l10n.studentSubjectBlockedMessage,
        confirmLabel: l10n.studentArchive,
        cancelLabel: l10n.studentCancel,
      );
      if (archive && context.mounted) await setArchived(s, archived: true);
      return;
    }
    final hlc = done?.deleteHlc;
    if (hlc == null) return;
    toaster.show(
      message: l10n.studentSubjectDeleted(s.name),
      debugLabel: 'student.subject.delete',
      undo: guardedRestore(tombstones, 'subjects', s.id, deleteHlc: hlc),
    );
  }

  /// Logs study time and offers Undo (removes the entry if it is untouched).
  Future<void> logStudy(StudyLogRow row, String subjectName) async {
    final l10n = _l10n;
    final toaster = UndoToaster(context, ref);
    final repo = ref.read(studyLogRepositoryProvider);
    toaster.show(
      message: l10n.studentStudyLogged(row.minutes, subjectName),
      debugLabel: 'student.study.log',
      undo: () async {
        final live = await repo.list(subjectId: row.subjectId);
        final now = live.where((l) => l.id == row.id).firstOrNull;
        if (now == null || now.hlc != row.hlc) throw const UndoRefused();
        await repo.remove(row.id);
      },
    );
  }

  /// Makes a task for [a] (due on its date) and links it.
  Future<void> createTask(AssignmentRow a, String subjectName) async {
    final l10n = _l10n;
    final tasks = ref.read(taskRepositoryProvider);
    final repo = ref.read(assignmentRepositoryProvider);
    await runWrite(
      context,
      ref,
      where: 'student.assignment.task',
      message: l10n.studentWriteFailed,
      write: () async {
        final task = await tasks.create(
          title: '$subjectName: ${a.title}',
          dueDate: a.dueDate,
        );
        await repo.update(a.id, taskId: Value(task.id));
      },
    );
  }
}
