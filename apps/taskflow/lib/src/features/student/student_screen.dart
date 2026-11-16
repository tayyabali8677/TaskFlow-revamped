/// Student mode (S-35): subjects, assignments, exams, study time, and the
/// GPA, credits and projected grade the domain computes from them.
///
/// A drill-down from Projects (and the command palette), not a destination of
/// its own, and hidden with the Projects module. Until a subject exists the
/// screen offers the setup ("Not set up yet"). After that, wide windows put
/// the assignments and exams beside the GPA and study panels and the subjects
/// below; narrow ones stack GPA, subjects, assignments, exams and study. Every
/// section loads and fails on its own, so one error card never blanks the page.
///
/// Integers only: grade points, credits and percents are integers in the
/// domain's units and are written without any floating point (see
/// `student_model.dart`).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../di/providers.dart';
import '../../l10n/format_scope.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../projects/entity_style.dart';
import 'student_actions.dart';
import 'student_forms.dart';
import 'student_labels.dart';
import 'student_model.dart';
import 'student_providers.dart';

/// From this width the assignments sit beside the GPA panel.
const double studentWideBreakpoint = 900;

class StudentScreen extends ConsumerWidget {
  const StudentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final has = ref.watch(studentHasSubjectsProvider);
    final gutter =
        MediaQuery.sizeOf(context).width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    return ErrorBoundary<bool>(
      value: has,
      reportAs: 'StudentScreen',
      onRetry: () => ref.invalidate(studentHasSubjectsProvider),
      loading: (_) => Padding(
        padding: EdgeInsets.all(gutter),
        child: TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 4),
      ),
      data: (context, hasSubjects) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: SingleChildScrollView(
            key: const ValueKey('student-scroll'),
            padding: EdgeInsets.all(gutter),
            child: hasSubjects ? const _Dashboard() : const _Setup(),
          ),
        ),
      ),
    );
  }
}

Widget _title(BuildContext context, {List<Widget> actions = const []}) =>
    TfPageHeader(
      title: context.l10n.studentTitle,
      backLabel: context.l10n.commonBackToProjects,
      onBack: () => goBackOr(context, const ProjectsRoute()),
      actions: actions,
    );

/// Subjects a new assignment, exam or study entry can go to (not archived).
List<SubjectRow> _active(WidgetRef ref) => [
      for (final v
          in ref.read(studentSubjectsProvider).value ?? const <SubjectView>[])
        if (!v.row.archived) v.row,
    ];

class _Setup extends ConsumerWidget {
  const _Setup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context),
        const SizedBox(height: TfSpacing.s5),
        TfEmptyState.firstUse(
          title: l10n.studentSetupTitle,
          message: l10n.studentSetupMessage,
          actionLabel: l10n.studentSetupAction,
          onAction: () => showSubjectForm(context),
        ),
      ],
    );
  }
}

class _Dashboard extends ConsumerWidget {
  const _Dashboard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= studentWideBreakpoint;
    final subjects = ref.watch(studentSubjectsProvider).value;
    final count = subjects?.length ?? 0;

    final header = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s3,
      children: [
        _title(context),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            IntrinsicWidth(
              child: TfButton.secondary(
                key: const ValueKey('student-log-study'),
                label: l10n.studentStudyLog,
                onPressed: () async {
                  final rows = _active(ref);
                  final row = await showStudyForm(context, subjects: rows);
                  if (row == null || !context.mounted) return;
                  final name = rows
                          .where((s) => s.id == row.subjectId)
                          .firstOrNull
                          ?.name ??
                      '';
                  await StudentActions(context, ref).logStudy(row, name);
                },
              ),
            ),
            IntrinsicWidth(
              child: TfButton.primary(
                key: const ValueKey('student-add-subject'),
                label: l10n.studentAddSubject,
                onPressed: () => showSubjectForm(context, existing: count),
              ),
            ),
          ],
        ),
      ],
    );

    const gap = SizedBox(height: TfSpacing.s5);
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          gap,
          const _SummarySection(),
          gap,
          const _SubjectsSection(),
          gap,
          const _AssignmentsSection(),
          gap,
          const _ExamsSection(),
          gap,
          const _StudySection(),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        gap,
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AssignmentsSection(),
                  SizedBox(height: TfSpacing.s5),
                  _ExamsSection(),
                ],
              ),
            ),
            SizedBox(width: TfSpacing.s5),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SummarySection(),
                  SizedBox(height: TfSpacing.s5),
                  _StudySection(),
                ],
              ),
            ),
          ],
        ),
        gap,
        const _SubjectsSection(),
      ],
    );
  }
}

/// A bordered section with a heading and optional actions beside it.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.child,
    this.actions = const [],
    this.panelKey,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final Key? panelKey;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return DecoratedBox(
      key: panelKey,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (actions.isNotEmpty)
                  Wrap(
                    spacing: TfSpacing.s3,
                    runSpacing: TfSpacing.s2,
                    children: actions,
                  ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            child,
          ],
        ),
      ),
    );
  }
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: TfColorSet.of(context).textSecondary,
            ),
      );
}

Widget _sectionLoading(BuildContext context) =>
    TfSkeletonList(semanticLabel: context.l10n.commonLoading, rows: 3);

// ─── GPA ──────────────────────────────────────────────────────────────────

/// The best grade the scale gives, for "3.64 / 4.00".
final int _scaleMax = [
  for (final s in GradeScale.standard.steps) s.points,
].reduce((a, b) => a > b ? a : b);

class _SummarySection extends ConsumerWidget {
  const _SummarySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return _Panel(
      title: l10n.studentGpaTitle,
      panelKey: const ValueKey('student-summary'),
      child: ErrorBoundary<StudentSummary>(
        value: ref.watch(studentSummaryProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'StudentSummary',
        onRetry: () => ref.invalidate(studentSummaryProvider),
        loading: _sectionLoading,
        data: (context, s) {
          final text = Theme.of(context).textTheme;
          final c = TfColorSet.of(context);
          final gpa = s.gpa;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                container: true,
                label: gpa == null
                    ? l10n.studentGpaNone
                    : l10n.studentGpaSemantics(
                        formatGradePoints(gpa,
                            format: TfFormatScope.of(context)),
                        formatGradePoints(_scaleMax,
                            format: TfFormatScope.of(context)),
                      ),
                child: ExcludeSemantics(
                  child: Column(
                    key: const ValueKey('student-gpa'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.studentGpaCurrent, style: text.labelLarge),
                      const SizedBox(height: TfSpacing.s2),
                      if (gpa == null)
                        _Muted(l10n.studentGpaNone)
                      else
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: formatGradePoints(gpa,
                                    format: TfFormatScope.of(context)),
                                style: text.headlineMedium,
                              ),
                              TextSpan(
                                text:
                                    ' / ${formatGradePoints(_scaleMax, format: TfFormatScope.of(context))}',
                                style: text.bodyMedium
                                    ?.copyWith(color: c.textSecondary),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: TfSpacing.s4),
              _StatRow(
                label: l10n.studentGpaProjected,
                value: s.projectedGpa == null
                    ? l10n.studentNone
                    : formatGradePoints(s.projectedGpa!,
                        format: TfFormatScope.of(context)),
                valueKey: const ValueKey('student-projected'),
              ),
              _StatRow(
                label: l10n.studentCreditsCompleted,
                value: formatTenths(s.creditsCompletedTenths,
                    format: TfFormatScope.of(context)),
                valueKey: const ValueKey('student-credits'),
              ),
              _StatRow(
                label: l10n.studentNextExam,
                value: switch (s.nextExamDays) {
                  null => l10n.studentNone,
                  0 => l10n.studentExamToday,
                  final d => l10n.studentExamInDays(d),
                },
                valueKey: const ValueKey('student-next-exam'),
              ),
              const SizedBox(height: TfSpacing.s4),
              Text(l10n.studentTrendTitle, style: text.labelLarge),
              const SizedBox(height: TfSpacing.s2),
              if (s.trend.isEmpty)
                _Muted(l10n.studentTrendEmpty)
              else
                for (final p in s.trend)
                  _StatRow(
                    label: p.semester,
                    value: l10n.studentTrendValue(
                      formatGradePoints(p.semesterGpa,
                          format: TfFormatScope.of(context)),
                      formatGradePoints(p.cumulativeGpa,
                          format: TfFormatScope.of(context)),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value, this.valueKey});

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s1),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: TfSpacing.s3,
        children: [
          Text(
            label,
            style: text.bodyMedium?.copyWith(
              color: TfColorSet.of(context).textSecondary,
            ),
          ),
          Text(value, key: valueKey, style: text.labelLarge),
        ],
      ),
    );
  }
}

// ─── Subjects ─────────────────────────────────────────────────────────────

class _SubjectsSection extends ConsumerWidget {
  const _SubjectsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final showArchived = ref.watch(studentShowArchivedProvider);
    return _Panel(
      title: l10n.studentSubjectsTitle,
      panelKey: const ValueKey('student-subjects'),
      actions: [
        IntrinsicWidth(
          child: TfChip.selectable(
            key: const ValueKey('student-show-archived'),
            label: l10n.studentShowArchived,
            selected: showArchived,
            onSelectedChanged: (v) =>
                ref.read(studentShowArchivedProvider.notifier).set(v),
          ),
        ),
      ],
      child: ErrorBoundary<List<SubjectView>>(
        value: ref.watch(studentSubjectsProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'StudentSubjects',
        onRetry: () => ref.invalidate(studentSubjectsProvider),
        loading: _sectionLoading,
        data: (context, subjects) {
          if (subjects.isEmpty) return _Muted(l10n.studentSubjectsEmpty);
          return LayoutBuilder(
            builder: (context, box) {
              final columns = box.maxWidth >= 760
                  ? 3
                  : box.maxWidth >= 460
                      ? 2
                      : 1;
              const gap = TfSpacing.s4;
              final width = (box.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final s in subjects)
                    SizedBox(
                      width: width,
                      child: _SubjectCard(
                        key: ValueKey('student-subject-${s.id}'),
                        view: s,
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _SubjectCard extends ConsumerWidget {
  const _SubjectCard({super.key, required this.view});

  final SubjectView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final s = view.row;
    final colour = entityColour(s.colour) ?? c.primary;
    final actions = StudentActions(context, ref);
    final facts = <String>[
      if (s.teacher != null) s.teacher!,
      l10n.studentCreditsLine(
          formatTenths(s.creditsTenths, format: TfFormatScope.of(context))),
      if (s.semester != null) s.semester!,
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.md),
        border: Border(top: BorderSide(color: colour, width: 4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(s.name, style: text.titleMedium),
                      ),
                      for (final f in facts)
                        Text(
                          f,
                          style:
                              text.bodySmall?.copyWith(color: c.textSecondary),
                        ),
                      if (s.archived) _Muted(l10n.studentArchivedNote),
                    ],
                  ),
                ),
                if (s.letterGrade != null || view.percentBp != null)
                  Semantics(
                    container: true,
                    label: l10n.studentGradeSemantics(
                      s.letterGrade ?? l10n.studentNone,
                      view.percentBp == null
                          ? l10n.studentNone
                          : formatPercentBp(view.percentBp!,
                              format: TfFormatScope.of(context)),
                    ),
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (s.letterGrade != null)
                            Text(s.letterGrade!, style: text.headlineSmall),
                          if (view.percentBp != null)
                            Text(
                              formatPercentBp(view.percentBp!,
                                  format: TfFormatScope.of(context)),
                              style: text.bodySmall
                                  ?.copyWith(color: c.textSecondary),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: TfSpacing.s3),
            Text(l10n.studentUpcomingCount(view.upcoming),
                style: text.bodySmall),
            Text(
              view.overdue == 0
                  ? l10n.studentNoOverdue
                  : l10n.studentOverdueCount(view.overdue),
              style: text.bodySmall?.copyWith(
                color: view.overdue == 0 ? c.successText : c.dangerText,
              ),
            ),
            Text(
              l10n.studentStudiedTotal(studyTime(l10n, view.studyMinutes)),
              style: text.bodySmall,
            ),
            const SizedBox(height: TfSpacing.s3),
            Wrap(
              spacing: TfSpacing.s2,
              runSpacing: TfSpacing.s2,
              children: [
                IntrinsicWidth(
                  child: TfButton.tertiary(
                    key: const ValueKey('student-subject-log'),
                    label: l10n.studentStudyLog,
                    onPressed: () async {
                      final rows = [
                        for (final v
                            in ref.read(studentSubjectsProvider).value ??
                                const <SubjectView>[])
                          if (!v.row.archived) v.row,
                      ];
                      final row = await showStudyForm(
                        context,
                        subjects: rows,
                        subjectId: s.archived ? null : s.id,
                      );
                      if (row == null || !context.mounted) return;
                      await actions.logStudy(row, s.name);
                    },
                  ),
                ),
                IntrinsicWidth(
                  child: TfButton.tertiary(
                    key: const ValueKey('student-subject-edit'),
                    label: l10n.studentEdit,
                    onPressed: () => showSubjectForm(context, subject: s),
                  ),
                ),
                IntrinsicWidth(
                  child: TfButton.tertiary(
                    key: const ValueKey('student-subject-archive'),
                    label: s.archived
                        ? l10n.studentUnarchive
                        : l10n.studentArchive,
                    onPressed: () =>
                        actions.setArchived(s, archived: !s.archived),
                  ),
                ),
                IntrinsicWidth(
                  child: TfButton.tertiary(
                    key: const ValueKey('student-subject-delete'),
                    label: l10n.studentDelete,
                    onPressed: () => actions.deleteSubject(s),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Assignments ──────────────────────────────────────────────────────────

class _AssignmentsSection extends ConsumerStatefulWidget {
  const _AssignmentsSection();

  @override
  ConsumerState<_AssignmentsSection> createState() =>
      _AssignmentsSectionState();
}

class _AssignmentsSectionState extends ConsumerState<_AssignmentsSection> {
  AssignmentFilter _filter = AssignmentFilter.all;
  String? _subjectId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final subjects = ref.watch(studentSubjectsProvider).value ?? const [];
    final names = {for (final v in subjects) v.id: v.row};
    return _Panel(
      title: l10n.studentAssignmentsTitle,
      panelKey: const ValueKey('student-assignments'),
      actions: [
        IntrinsicWidth(
          child: TfButton.primary(
            key: const ValueKey('student-add-assignment'),
            label: l10n.studentAddAssignment,
            onPressed: () => showAssignmentForm(
              context,
              subjects: _active(ref),
              subjectId: _subjectId,
            ),
          ),
        ),
      ],
      child: ErrorBoundary<List<AssignmentRow>>(
        value: ref.watch(studentAssignmentsProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'StudentAssignments',
        onRetry: () => ref.invalidate(studentAssignmentsProvider),
        loading: _sectionLoading,
        data: (context, all) {
          final counts = filterCounts(all, today, subjectId: _subjectId);
          final shown = visibleAssignments(
            all,
            filter: _filter,
            today: today,
            subjectId: _subjectId,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final f in AssignmentFilter.values)
                    IntrinsicWidth(
                      child: TfChip.selectable(
                        key: ValueKey('student-filter-${f.name}'),
                        label: l10n.studentFilterLabel(
                          filterName(l10n, f),
                          counts[f] ?? 0,
                        ),
                        selected: _filter == f,
                        onSelectedChanged: (_) => setState(() => _filter = f),
                      ),
                    ),
                  if (subjects.length > 1)
                    SizedBox(
                      width: 200,
                      child: TfSelect<String>(
                        options: [
                          TfSelectOption(
                            value: '',
                            label: l10n.studentAllSubjects,
                          ),
                          for (final v in subjects)
                            TfSelectOption(value: v.id, label: v.row.name),
                        ],
                        value: _subjectId ?? '',
                        emptyMessage: l10n.studentAllSubjects,
                        semanticLabel: l10n.studentFieldSubject,
                        reserveErrorSpace: false,
                        onChanged: (v) =>
                            setState(() => _subjectId = v.isEmpty ? null : v),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: TfSpacing.s4),
              if (all.isEmpty)
                _Muted(l10n.studentAssignmentsEmpty)
              else if (shown.isEmpty)
                _Muted(l10n.studentAssignmentsNone)
              else
                for (final a in shown)
                  _AssignmentRow(
                    key: ValueKey('student-assignment-${a.id}'),
                    assignment: a,
                    subject: names[a.subjectId],
                    today: today,
                    subjects: _active(ref),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _AssignmentRow extends ConsumerWidget {
  const _AssignmentRow({
    super.key,
    required this.assignment,
    required this.subject,
    required this.today,
    required this.subjects,
  });

  final AssignmentRow assignment;
  final SubjectRow? subject;
  final LocalDate today;
  final List<SubjectRow> subjects;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final a = assignment;
    final standing = standingOf(a, today);
    final actions = StudentActions(context, ref);
    final overdue = standing == AssignmentStanding.overdue;
    final subjectName = subject?.name ?? l10n.studentUnknownSubject;
    final dot = entityColour(subject?.colour) ?? c.textMuted;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TfCheckbox(
              value: a.status == 'done',
              label: a.title,
              onChanged: (v) => actions.setDone(a, done: v ?? false),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: TfCheckbox.boxSize + TfSpacing.s3,
              ),
              child: Wrap(
                spacing: TfSpacing.s4,
                runSpacing: TfSpacing.s1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration:
                              BoxDecoration(color: dot, shape: BoxShape.circle),
                        ),
                      ),
                      const SizedBox(width: TfSpacing.s2),
                      Flexible(child: Text(subjectName, style: text.bodySmall)),
                    ],
                  ),
                  Text(
                    assignmentTypeName(l10n, a.assignmentType),
                    style: text.bodySmall?.copyWith(color: c.textSecondary),
                  ),
                  if (a.dueDate != null)
                    Text(
                      l10n.studentDueOn(DateTime(
                        a.dueDate!.year,
                        a.dueDate!.month,
                        a.dueDate!.day,
                      )),
                      style: text.bodySmall?.copyWith(
                        color: overdue ? c.dangerText : c.textSecondary,
                      ),
                    ),
                  Text(
                    standingText(l10n, standing, daysToDue(a, today)),
                    style: text.bodySmall?.copyWith(
                      color: overdue ? c.dangerText : c.textSecondary,
                      fontWeight: overdue ? FontWeight.w600 : null,
                    ),
                  ),
                  if (a.gradeBp != null)
                    Text(
                      l10n.studentScoreOf(formatPercentBp(a.gradeBp!,
                          format: TfFormatScope.of(context))),
                      style: text.bodySmall,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: TfCheckbox.boxSize + TfSpacing.s3,
              ),
              child: Wrap(
                spacing: TfSpacing.s2,
                runSpacing: TfSpacing.s1,
                children: [
                  IntrinsicWidth(
                    child: TfButton.tertiary(
                      key: const ValueKey('student-assignment-edit'),
                      label: l10n.studentEdit,
                      onPressed: () => showAssignmentForm(
                        context,
                        subjects: subjects,
                        assignment: a,
                      ),
                    ),
                  ),
                  if (a.taskId == null)
                    IntrinsicWidth(
                      child: TfButton.tertiary(
                        key: const ValueKey('student-assignment-task'),
                        label: l10n.studentCreateTask,
                        onPressed: () => actions.createTask(a, subjectName),
                      ),
                    )
                  else
                    IntrinsicWidth(
                      child: TfButton.tertiary(
                        key: const ValueKey('student-assignment-open-task'),
                        label: l10n.studentOpenTask,
                        onPressed: () =>
                            context.go(TaskDetailRoute(a.taskId!).location),
                      ),
                    ),
                  IntrinsicWidth(
                    child: TfButton.tertiary(
                      key: const ValueKey('student-assignment-delete'),
                      label: l10n.studentDelete,
                      onPressed: () => actions.deleteAssignment(a),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Exams ────────────────────────────────────────────────────────────────

class _ExamsSection extends ConsumerWidget {
  const _ExamsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final subjects = ref.watch(studentSubjectsProvider).value ?? const [];
    final names = {for (final v in subjects) v.id: v.row.name};
    return _Panel(
      title: l10n.studentExamsTitle,
      panelKey: const ValueKey('student-exams'),
      actions: [
        IntrinsicWidth(
          child: TfButton.secondary(
            key: const ValueKey('student-add-exam'),
            label: l10n.studentAddExam,
            onPressed: () => showExamForm(context, subjects: _active(ref)),
          ),
        ),
      ],
      child: ErrorBoundary<List<ExamRow>>(
        value: ref.watch(studentExamsProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'StudentExams',
        onRetry: () => ref.invalidate(studentExamsProvider),
        loading: _sectionLoading,
        data: (context, exams) {
          if (exams.isEmpty) return _Muted(l10n.studentExamsEmpty);
          final c = TfColorSet.of(context);
          final text = Theme.of(context).textTheme;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final e in exams)
                DecoratedBox(
                  key: ValueKey('student-exam-${e.id}'),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: c.borderDivider)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.title.isEmpty
                              ? (names[e.subjectId] ??
                                  l10n.studentUnknownSubject)
                              : l10n.studentExamLine(
                                  names[e.subjectId] ??
                                      l10n.studentUnknownSubject,
                                  e.title,
                                ),
                          style: text.labelLarge,
                        ),
                        Wrap(
                          spacing: TfSpacing.s4,
                          children: [
                            Text(
                              l10n.studentDueOn(DateTime(
                                e.examDate.year,
                                e.examDate.month,
                                e.examDate.day,
                              )),
                              style: text.bodySmall
                                  ?.copyWith(color: c.textSecondary),
                            ),
                            Text(
                              _countdown(
                                  l10n, examCountdownDays(e.examDate, today)),
                              style: text.bodySmall,
                            ),
                            if (e.weightBp > 0)
                              Text(
                                l10n.studentWeightOf(formatPercentBp(e.weightBp,
                                    format: TfFormatScope.of(context))),
                                style: text.bodySmall
                                    ?.copyWith(color: c.textSecondary),
                              ),
                            if (e.gradeBp != null)
                              Text(
                                l10n.studentScoreOf(formatPercentBp(e.gradeBp!,
                                    format: TfFormatScope.of(context))),
                                style: text.bodySmall,
                              ),
                          ],
                        ),
                        Wrap(
                          spacing: TfSpacing.s2,
                          children: [
                            IntrinsicWidth(
                              child: TfButton.tertiary(
                                key: const ValueKey('student-exam-edit'),
                                label: l10n.studentEdit,
                                onPressed: () => showExamForm(
                                  context,
                                  subjects: _active(ref),
                                  exam: e,
                                ),
                              ),
                            ),
                            IntrinsicWidth(
                              child: TfButton.tertiary(
                                key: const ValueKey('student-exam-delete'),
                                label: l10n.studentDelete,
                                onPressed: () =>
                                    StudentActions(context, ref).deleteExam(
                                  e,
                                  e.title.isEmpty
                                      ? (names[e.subjectId] ??
                                          l10n.studentUnknownSubject)
                                      : e.title,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static String _countdown(AppLocalizations l10n, int days) => days == 0
      ? l10n.studentExamToday
      : days > 0
          ? l10n.studentExamInDays(days)
          : l10n.studentExamDaysAgo(-days);
}

// ─── Study time ───────────────────────────────────────────────────────────

class _StudySection extends ConsumerWidget {
  const _StudySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    return _Panel(
      title: l10n.studentStudyTitle,
      panelKey: const ValueKey('student-study'),
      child: ErrorBoundary<StudentSummary>(
        value: ref.watch(studentSummaryProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'StudentStudy',
        onRetry: () => ref.invalidate(studentSummaryProvider),
        loading: _sectionLoading,
        data: (context, s) {
          final total = s.study.totalMinutes;
          if (total == 0) return _Muted(l10n.studentStudyEmpty);
          final columns = heatmapColumns(s.study.byDay, today);
          final inWindow = [
            for (final col in columns)
              for (final cell in col)
                if (cell != null) cell.minutes,
          ].fold(0, (a, b) => a + b);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.studentStudiedTotal(studyTime(l10n, total)),
                key: const ValueKey('student-study-total'),
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: TfSpacing.s3),
              _Heatmap(columns: columns, windowMinutes: inWindow),
            ],
          );
        },
      ),
    );
  }
}

/// Twelve weeks of study as a grid of squares, shaded by minutes. The shade is
/// not the only information: the total above it and each subject's total are
/// text, and the grid carries a spoken summary.
class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.columns, required this.windowMinutes});

  final List<List<StudyCell?>> columns;
  final int windowMinutes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final shades = [
      c.surfaceSubtle,
      c.infoSoft,
      c.infoFill.withValues(alpha: 0.45),
      c.infoFill.withValues(alpha: 0.7),
      c.infoFill,
    ];
    const cell = 14.0;
    const gap = 3.0;
    return Semantics(
      container: true,
      label: l10n.studentHeatmapSemantics(
        columns.length,
        studyTime(l10n, windowMinutes),
      ),
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            key: const ValueKey('student-heatmap'),
            children: [
              for (final col in columns)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: gap),
                  child: Column(
                    children: [
                      for (final day in col)
                        Padding(
                          padding: const EdgeInsets.only(bottom: gap),
                          child: Container(
                            width: cell,
                            height: cell,
                            decoration: BoxDecoration(
                              color: day == null
                                  ? Colors.transparent
                                  : shades[day.level],
                              borderRadius: BorderRadius.circular(2),
                              border: day == null
                                  ? null
                                  : Border.all(color: c.borderDivider),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
