/// The four forms of Student mode (P7-T31): subject, assignment, exam and
/// study time. Each validates before it writes, shows its own error text, and
/// closes only when the write succeeded.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../di/providers.dart';
import '../../di/student_providers.dart';
import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart';
import 'student_labels.dart';
import 'student_model.dart';

const int studentNameMax = 80;
const int studentTextMax = 80;

/// The letters a grade can take (the default scale), best first.
List<String> get gradeLetters => [
      for (final s in GradeScale.standard.steps) s.letter,
    ];

Future<T?> _show<T>(BuildContext context, Widget Function() form) =>
    showTfDialog<T>(
      context,
      barrierLabel: context.l10n.studentCancel,
      builder: (_) => TfDismissOnEscape(child: form()),
    );

Future<void> showSubjectForm(
  BuildContext context, {
  SubjectRow? subject,
  int existing = 0,
}) =>
    _show(context, () => _SubjectForm(subject: subject, existing: existing));

Future<void> showAssignmentForm(
  BuildContext context, {
  required List<SubjectRow> subjects,
  AssignmentRow? assignment,
  String? subjectId,
}) =>
    _show(
      context,
      () => _AssignmentForm(
        subjects: subjects,
        assignment: assignment,
        subjectId: subjectId,
      ),
    );

Future<void> showExamForm(
  BuildContext context, {
  required List<SubjectRow> subjects,
  ExamRow? exam,
  String? subjectId,
}) =>
    _show(
      context,
      () => _ExamForm(subjects: subjects, exam: exam, subjectId: subjectId),
    );

/// Returns the entry written, or null when cancelled.
Future<StudyLogRow?> showStudyForm(
  BuildContext context, {
  required List<SubjectRow> subjects,
  String? subjectId,
}) =>
    _show<StudyLogRow>(
      context,
      () => _StudyForm(subjects: subjects, subjectId: subjectId),
    );

// ─── shared pieces ────────────────────────────────────────────────────────

Widget _text(
  BuildContext context, {
  required TextEditingController controller,
  required String label,
  String? error,
  String? marker,
  bool autofocus = false,
  TextInputType? keyboardType,
  VoidCallback? onSubmit,
}) =>
    TfFormField(
      label: label,
      markerText: marker,
      errorText: error,
      reserveErrorSpace: false,
      child: TfTextField(
        controller: controller,
        autofocus: autofocus,
        hasError: error != null,
        reserveErrorSpace: false,
        semanticLabel: label,
        keyboardType: keyboardType,
        onSubmitted: onSubmit == null ? null : (_) => onSubmit(),
      ),
    );

Widget _subjectSelect(
  BuildContext context, {
  required List<SubjectRow> subjects,
  required String? value,
  required ValueChanged<String> onChanged,
  String? error,
}) {
  final l10n = context.l10n;
  return TfFormField(
    label: l10n.studentFieldSubject,
    errorText: error,
    reserveErrorSpace: false,
    child: TfSelect<String>(
      options: [
        for (final s in subjects) TfSelectOption(value: s.id, label: s.name),
      ],
      value: value,
      emptyMessage: l10n.studentNoSubjects,
      hintText: l10n.studentChooseSubject,
      semanticLabel: l10n.studentFieldSubject,
      hasError: error != null,
      reserveErrorSpace: false,
      onChanged: onChanged,
    ),
  );
}

Widget _dateField(
  BuildContext context,
  WidgetRef ref, {
  required String label,
  required LocalDate? value,
  required ValueChanged<LocalDate?> onChanged,
  String? error,
  String? marker,
}) {
  final l10n = context.l10n;
  return TfFormField(
    label: label,
    markerText: marker,
    errorText: error,
    reserveErrorSpace: false,
    child: TfDateField(
      value: toTfDate(value),
      displayText: value == null ? null : dateText(context, value),
      hintText: l10n.studentDateHint,
      semanticLabel: label,
      labels: datePickerLabels(context),
      today: tfToday(ref.read(todayProvider)),
      hasError: error != null,
      reserveErrorSpace: false,
      onChanged: (d) => onChanged(fromTfDate(d)),
    ),
  );
}

List<Widget> _actions(
  BuildContext context, {
  required bool busy,
  required VoidCallback onSave,
  required String saveKey,
  String? saveLabel,
}) {
  final l10n = context.l10n;
  return [
    TfButton.tertiary(
      label: l10n.studentCancel,
      onPressed: busy ? null : () => Navigator.of(context).pop(),
    ),
    TfButton.primary(
      key: ValueKey(saveKey),
      label: saveLabel ?? l10n.studentSave,
      onPressed: busy ? null : onSave,
    ),
  ];
}

const _gap = SizedBox(height: TfSpacing.s4);

// ─── Subject ──────────────────────────────────────────────────────────────

class _SubjectForm extends ConsumerStatefulWidget {
  const _SubjectForm({this.subject, required this.existing});

  final SubjectRow? subject;

  /// How many subjects there are, to pick the next colour.
  final int existing;

  @override
  ConsumerState<_SubjectForm> createState() => _SubjectFormState();
}

class _SubjectFormState extends ConsumerState<_SubjectForm> {
  late final _name = TextEditingController(text: widget.subject?.name ?? '');
  late final _teacher =
      TextEditingController(text: widget.subject?.teacher ?? '');
  late final _credits = TextEditingController(
    text: widget.subject == null || widget.subject!.creditsTenths == 0
        ? ''
        : formatTenths(widget.subject!.creditsTenths),
  );
  late final _semester =
      TextEditingController(text: widget.subject?.semester ?? '');
  late String _letter = widget.subject?.letterGrade ?? '';
  late String _target = widget.subject?.targetGrade ?? '';
  String? _nameError;
  String? _creditsError;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    _teacher.dispose();
    _credits.dispose();
    _semester.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final name = _name.text.trim();
    String? nameError;
    String? creditsError;
    if (name.isEmpty) {
      nameError = l10n.studentErrNameRequired;
    } else if (name.length > studentNameMax) {
      nameError = l10n.studentErrNameLong(studentNameMax);
    }
    var tenths = 0;
    if (_credits.text.trim().isNotEmpty) {
      final parsed = parseCreditsTenths(_credits.text);
      if (parsed == null) {
        creditsError = l10n.studentErrCredits;
      } else {
        tenths = parsed;
      }
    }
    if (nameError != null || creditsError != null) {
      setState(() {
        _nameError = nameError;
        _creditsError = creditsError;
      });
      return;
    }
    final repo = ref.read(subjectRepositoryProvider);
    final reporter = ref.read(errorReporterProvider);
    String? orNull(String s) => s.trim().isEmpty ? null : s.trim();
    setState(() {
      _busy = true;
      _failed = false;
      _nameError = null;
      _creditsError = null;
    });
    try {
      final existing = widget.subject;
      if (existing == null) {
        const colours = TfPaletteColour.values;
        final made = await repo.create(
          name: name,
          teacher: orNull(_teacher.text),
          creditsTenths: tenths,
          semester: orNull(_semester.text),
          targetGrade: orNull(_target),
          colour: colours[widget.existing % colours.length].key,
        );
        // `create` takes no grade: it is set on the row it made.
        if (_letter.isNotEmpty) {
          await repo.update(made.id, letterGrade: Value(_letter));
        }
      } else {
        await repo.update(
          existing.id,
          name: Value(name),
          teacher: Value(orNull(_teacher.text)),
          creditsTenths: Value(tenths),
          semester: Value(orNull(_semester.text)),
          letterGrade: Value(orNull(_letter)),
          targetGrade: Value(orNull(_target)),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'student.subject.save');
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  Widget _gradeSelect(
    String label,
    String value,
    ValueChanged<String> onChanged,
  ) {
    final l10n = context.l10n;
    return TfFormField(
      label: label,
      markerText: l10n.studentOptional,
      reserveErrorSpace: false,
      child: TfSelect<String>(
        options: [
          TfSelectOption(value: '', label: l10n.studentNoGrade),
          for (final g in gradeLetters) TfSelectOption(value: g, label: g),
        ],
        value: value,
        emptyMessage: l10n.studentNoGrade,
        semanticLabel: label,
        reserveErrorSpace: false,
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: widget.subject == null
          ? l10n.studentSubjectNewTitle
          : l10n.studentSubjectEditTitle,
      busy: _busy,
      busyLabel: l10n.studentSaving,
      errorText: _failed ? l10n.studentSaveFailed : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _text(
            context,
            controller: _name,
            label: l10n.studentFieldName,
            error: _nameError,
            autofocus: true,
            onSubmit: _save,
          ),
          _gap,
          _text(
            context,
            controller: _teacher,
            label: l10n.studentFieldTeacher,
            marker: l10n.studentOptional,
            onSubmit: _save,
          ),
          _gap,
          _text(
            context,
            controller: _credits,
            label: l10n.studentFieldCredits,
            marker: l10n.studentOptional,
            error: _creditsError,
            keyboardType: TextInputType.number,
            onSubmit: _save,
          ),
          _gap,
          _text(
            context,
            controller: _semester,
            label: l10n.studentFieldSemester,
            marker: l10n.studentOptional,
            onSubmit: _save,
          ),
          _gap,
          _gradeSelect(
            l10n.studentFieldGrade,
            _letter,
            (v) => setState(() => _letter = v),
          ),
          _gap,
          _gradeSelect(
            l10n.studentFieldTarget,
            _target,
            (v) => setState(() => _target = v),
          ),
        ],
      ),
      actions: _actions(
        context,
        busy: _busy,
        onSave: _save,
        saveKey: 'student-subject-save',
      ),
    );
  }
}

// ─── Assignment ───────────────────────────────────────────────────────────

class _AssignmentForm extends ConsumerStatefulWidget {
  const _AssignmentForm({
    required this.subjects,
    this.assignment,
    this.subjectId,
  });

  final List<SubjectRow> subjects;
  final AssignmentRow? assignment;
  final String? subjectId;

  @override
  ConsumerState<_AssignmentForm> createState() => _AssignmentFormState();
}

class _AssignmentFormState extends ConsumerState<_AssignmentForm> {
  late final _title =
      TextEditingController(text: widget.assignment?.title ?? '');
  late final _weight = TextEditingController(
    text: widget.assignment == null || widget.assignment!.weightBp == 0
        ? ''
        : formatPercentBp(widget.assignment!.weightBp).replaceAll('%', ''),
  );
  late final _grade = TextEditingController(
    text: widget.assignment?.gradeBp == null
        ? ''
        : formatPercentBp(widget.assignment!.gradeBp!).replaceAll('%', ''),
  );
  late String? _subjectId = widget.assignment?.subjectId ??
      widget.subjectId ??
      (widget.subjects.length == 1 ? widget.subjects.single.id : null);
  late String _type = widget.assignment?.assignmentType ?? 'homework';
  late LocalDate? _due = widget.assignment?.dueDate;
  String? _subjectError;
  String? _titleError;
  String? _weightError;
  String? _gradeError;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _title.dispose();
    _weight.dispose();
    _grade.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final title = _title.text.trim();
    String? subjectError;
    String? titleError;
    String? weightError;
    String? gradeError;
    if (_subjectId == null) subjectError = l10n.studentErrSubject;
    if (title.isEmpty) {
      titleError = l10n.studentErrTitleRequired;
    } else if (title.length > studentTextMax) {
      titleError = l10n.studentErrNameLong(studentTextMax);
    }
    var weightBp = 0;
    if (_weight.text.trim().isNotEmpty) {
      final parsed = parsePercentBp(_weight.text);
      if (parsed == null || parsed > 10000) {
        weightError = l10n.studentErrWeight;
      } else {
        weightBp = parsed;
      }
    }
    int? gradeBp;
    if (_grade.text.trim().isNotEmpty) {
      gradeBp = parsePercentBp(_grade.text);
      if (gradeBp == null) gradeError = l10n.studentErrGrade;
    }
    if (subjectError != null ||
        titleError != null ||
        weightError != null ||
        gradeError != null) {
      setState(() {
        _subjectError = subjectError;
        _titleError = titleError;
        _weightError = weightError;
        _gradeError = gradeError;
      });
      return;
    }
    final repo = ref.read(assignmentRepositoryProvider);
    final reporter = ref.read(errorReporterProvider);
    setState(() {
      _busy = true;
      _failed = false;
      _subjectError = _titleError = _weightError = _gradeError = null;
    });
    try {
      final existing = widget.assignment;
      if (existing == null) {
        await repo.create(
          subjectId: _subjectId!,
          title: title,
          assignmentType: _type,
          dueDate: _due,
          gradeBp: gradeBp,
          weightBp: weightBp,
        );
      } else {
        await repo.update(
          existing.id,
          title: Value(title),
          assignmentType: Value(_type),
          dueDate: Value(_due),
          gradeBp: Value(gradeBp),
          weightBp: Value(weightBp),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'student.assignment.save');
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.assignment != null;
    return TfDialog(
      title: editing
          ? l10n.studentAssignmentEditTitle
          : l10n.studentAssignmentNewTitle,
      busy: _busy,
      busyLabel: l10n.studentSaving,
      errorText: _failed ? l10n.studentSaveFailed : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!editing) ...[
            _subjectSelect(
              context,
              subjects: widget.subjects,
              value: _subjectId,
              error: _subjectError,
              onChanged: (v) => setState(() => _subjectId = v),
            ),
            _gap,
          ],
          _text(
            context,
            controller: _title,
            label: l10n.studentFieldTitle,
            error: _titleError,
            autofocus: true,
            onSubmit: _save,
          ),
          _gap,
          TfFormField(
            label: l10n.studentFieldType,
            reserveErrorSpace: false,
            child: TfSelect<String>(
              options: [
                for (final t in assignmentTypes)
                  TfSelectOption(value: t, label: assignmentTypeName(l10n, t)),
              ],
              value: _type,
              emptyMessage: l10n.studentFieldType,
              semanticLabel: l10n.studentFieldType,
              reserveErrorSpace: false,
              onChanged: (v) => setState(() => _type = v),
            ),
          ),
          _gap,
          _dateField(
            context,
            ref,
            label: l10n.studentFieldDue,
            marker: l10n.studentOptional,
            value: _due,
            onChanged: (d) => setState(() => _due = d),
          ),
          _gap,
          _text(
            context,
            controller: _weight,
            label: l10n.studentFieldWeight,
            marker: l10n.studentOptional,
            error: _weightError,
            keyboardType: TextInputType.number,
            onSubmit: _save,
          ),
          _gap,
          _text(
            context,
            controller: _grade,
            label: l10n.studentFieldScore,
            marker: l10n.studentOptional,
            error: _gradeError,
            keyboardType: TextInputType.number,
            onSubmit: _save,
          ),
        ],
      ),
      actions: _actions(
        context,
        busy: _busy,
        onSave: _save,
        saveKey: 'student-assignment-save',
      ),
    );
  }
}

// ─── Exam ─────────────────────────────────────────────────────────────────

class _ExamForm extends ConsumerStatefulWidget {
  const _ExamForm({required this.subjects, this.exam, this.subjectId});

  final List<SubjectRow> subjects;
  final ExamRow? exam;
  final String? subjectId;

  @override
  ConsumerState<_ExamForm> createState() => _ExamFormState();
}

class _ExamFormState extends ConsumerState<_ExamForm> {
  late final _title = TextEditingController(text: widget.exam?.title ?? '');
  late final _weight = TextEditingController(
    text: widget.exam == null || widget.exam!.weightBp == 0
        ? ''
        : formatPercentBp(widget.exam!.weightBp).replaceAll('%', ''),
  );
  late final _grade = TextEditingController(
    text: widget.exam?.gradeBp == null
        ? ''
        : formatPercentBp(widget.exam!.gradeBp!).replaceAll('%', ''),
  );
  late String? _subjectId = widget.exam?.subjectId ??
      widget.subjectId ??
      (widget.subjects.length == 1 ? widget.subjects.single.id : null);
  late LocalDate? _date = widget.exam?.examDate;
  String? _subjectError;
  String? _dateError;
  String? _weightError;
  String? _gradeError;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _title.dispose();
    _weight.dispose();
    _grade.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    String? subjectError;
    String? dateError;
    String? weightError;
    String? gradeError;
    if (_subjectId == null) subjectError = l10n.studentErrSubject;
    if (_date == null) dateError = l10n.studentErrExamDate;
    var weightBp = 0;
    if (_weight.text.trim().isNotEmpty) {
      final parsed = parsePercentBp(_weight.text);
      if (parsed == null || parsed > 10000) {
        weightError = l10n.studentErrWeight;
      } else {
        weightBp = parsed;
      }
    }
    int? gradeBp;
    if (_grade.text.trim().isNotEmpty) {
      gradeBp = parsePercentBp(_grade.text);
      if (gradeBp == null) gradeError = l10n.studentErrGrade;
    }
    if (subjectError != null ||
        dateError != null ||
        weightError != null ||
        gradeError != null) {
      setState(() {
        _subjectError = subjectError;
        _dateError = dateError;
        _weightError = weightError;
        _gradeError = gradeError;
      });
      return;
    }
    final repo = ref.read(examRepositoryProvider);
    final reporter = ref.read(errorReporterProvider);
    setState(() {
      _busy = true;
      _failed = false;
      _subjectError = _dateError = _weightError = _gradeError = null;
    });
    try {
      final existing = widget.exam;
      if (existing == null) {
        await repo.create(
          subjectId: _subjectId!,
          examDate: _date!,
          title: _title.text,
          gradeBp: gradeBp,
          weightBp: weightBp,
        );
      } else {
        await repo.update(
          existing.id,
          title: Value(_title.text.trim()),
          examDate: Value(_date!),
          gradeBp: Value(gradeBp),
          weightBp: Value(weightBp),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'student.exam.save');
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.exam != null;
    return TfDialog(
      title: editing ? l10n.studentExamEditTitle : l10n.studentExamNewTitle,
      busy: _busy,
      busyLabel: l10n.studentSaving,
      errorText: _failed ? l10n.studentSaveFailed : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!editing) ...[
            _subjectSelect(
              context,
              subjects: widget.subjects,
              value: _subjectId,
              error: _subjectError,
              onChanged: (v) => setState(() => _subjectId = v),
            ),
            _gap,
          ],
          _text(
            context,
            controller: _title,
            label: l10n.studentFieldTitle,
            marker: l10n.studentOptional,
            onSubmit: _save,
          ),
          _gap,
          _dateField(
            context,
            ref,
            label: l10n.studentFieldExamDate,
            value: _date,
            error: _dateError,
            onChanged: (d) => setState(() => _date = d),
          ),
          _gap,
          _text(
            context,
            controller: _weight,
            label: l10n.studentFieldWeight,
            marker: l10n.studentOptional,
            error: _weightError,
            keyboardType: TextInputType.number,
            onSubmit: _save,
          ),
          _gap,
          _text(
            context,
            controller: _grade,
            label: l10n.studentFieldScore,
            marker: l10n.studentOptional,
            error: _gradeError,
            keyboardType: TextInputType.number,
            onSubmit: _save,
          ),
        ],
      ),
      actions: _actions(
        context,
        busy: _busy,
        onSave: _save,
        saveKey: 'student-exam-save',
      ),
    );
  }
}

// ─── Study time ───────────────────────────────────────────────────────────

class _StudyForm extends ConsumerStatefulWidget {
  const _StudyForm({required this.subjects, this.subjectId});

  final List<SubjectRow> subjects;
  final String? subjectId;

  @override
  ConsumerState<_StudyForm> createState() => _StudyFormState();
}

class _StudyFormState extends ConsumerState<_StudyForm> {
  final _minutes = TextEditingController();
  late String? _subjectId = widget.subjectId ??
      (widget.subjects.length == 1 ? widget.subjects.single.id : null);
  late LocalDate? _date = ref.read(todayProvider);
  String? _subjectError;
  String? _minutesError;
  String? _dateError;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    String? subjectError;
    String? minutesError;
    String? dateError;
    if (_subjectId == null) subjectError = l10n.studentErrSubject;
    final minutes = int.tryParse(_minutes.text.trim());
    if (minutes == null || minutes < 1 || minutes > 1440) {
      minutesError = l10n.studentErrMinutes;
    }
    if (_date == null) dateError = l10n.studentErrStudyDate;
    if (subjectError != null || minutesError != null || dateError != null) {
      setState(() {
        _subjectError = subjectError;
        _minutesError = minutesError;
        _dateError = dateError;
      });
      return;
    }
    final repo = ref.read(studyLogRepositoryProvider);
    final reporter = ref.read(errorReporterProvider);
    setState(() {
      _busy = true;
      _failed = false;
      _subjectError = _minutesError = _dateError = null;
    });
    try {
      final row = await repo.add(
        subjectId: _subjectId!,
        minutes: minutes!,
        onDate: _date!,
      );
      if (mounted) Navigator.of(context).pop(row);
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'student.study.save');
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: l10n.studentStudyTitle,
      busy: _busy,
      busyLabel: l10n.studentSaving,
      errorText: _failed ? l10n.studentSaveFailed : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _subjectSelect(
            context,
            subjects: widget.subjects,
            value: _subjectId,
            error: _subjectError,
            onChanged: (v) => setState(() => _subjectId = v),
          ),
          _gap,
          _text(
            context,
            controller: _minutes,
            label: l10n.studentFieldMinutes,
            error: _minutesError,
            autofocus: true,
            keyboardType: TextInputType.number,
            onSubmit: _save,
          ),
          _gap,
          _dateField(
            context,
            ref,
            label: l10n.studentFieldStudyDate,
            value: _date,
            error: _dateError,
            onChanged: (d) => setState(() => _date = d),
          ),
        ],
      ),
      actions: _actions(
        context,
        busy: _busy,
        onSave: _save,
        saveKey: 'student-study-save',
        saveLabel: l10n.studentStudyLog,
      ),
    );
  }
}
