/// Project detail (S-26, reduced): a header and the project's own tasks with
/// quick add. Milestones, notes, activity and stats have no data model yet and
/// are omitted rather than shown as empty tabs (plan P1-T15).
///
/// The task list here is deliberately small and independent of the Tasks
/// screen: the same row primitive (`TfTaskRow`), the repository's
/// `watchForProject`, complete and reopen through `runWrite`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/routes/route_ids.dart';
import '../../core/routes/unavailable_route_state.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import '../../shell/page_column.dart';
import '../areas/areas_providers.dart';
import 'entity_style.dart';
import 'project_form.dart';
import 'project_tile.dart';
import 'projects_providers.dart';

/// The project's tasks, live. [includeClosed] adds completed and cancelled.
final projectTaskListProvider = StreamProvider.autoDispose
    .family<List<TaskRow>, ({String projectId, bool includeClosed})>(
  (ref, key) => ref.watch(taskRepositoryProvider).watchForProject(
        key.projectId,
        filter: TaskFilter(includeClosed: key.includeClosed),
      ),
);

class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    void toList() => const ProjectsRoute().go(context);
    Widget unavailable() => UnavailableRouteState(
          actionLabel: l10n.routeUnavailableGoToProjects,
          onAction: toList,
        );

    final id = validRouteId(projectId);
    if (id == null) return unavailable();
    return ErrorBoundary(
      value: ref.watch(projectByIdProvider(id)),
      reportAs: 'ProjectDetailScreen',
      onRetry: () => ref.invalidate(projectsAllProvider),
      onBack: toList,
      data: (context, project) => project == null
          ? unavailable()
          : _Detail(key: ValueKey('project-detail:$id'), project: project),
    );
  }
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({super.key, required this.project});

  final ProjectRow project;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  bool _showClosed = false;

  /// Focus of the quick-add field, so the empty state's action can reach it.
  final FocusNode _quickAddFocus = FocusNode(debugLabel: 'ProjectQuickAdd');

  @override
  void dispose() {
    _quickAddFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = widget.project;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final bottom = width < 600
        ? androidFabSize + TfSpacing.s6 + TfSpacing.s5
        : TfSpacing.s7;
    final tasks = ref.watch(
      projectTaskListProvider((projectId: p.id, includeClosed: _showClosed)),
    );
    final counts = ref.watch(projectCountsProvider(p.id)).value;

    return PageColumn(
      child: ListView(
        padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, bottom),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: UnconstrainedBox(
                alignment: Alignment.centerLeft,
                child: TfButton.tertiary(
                  label: l10n.projectsDetailBack,
                  onPressed: () => goBackOr(context, const ProjectsRoute()),
                )),
          ),
          const SizedBox(height: TfSpacing.s3),
          _Header(project: p),
          const SizedBox(height: TfSpacing.s6),
          _QuickAdd(project: p, focusNode: _quickAddFocus),
          const SizedBox(height: TfSpacing.s4),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.projectsDetailTasksHeading,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              TfChip.selectable(
                label: l10n.projectsDetailShowCompleted,
                selected: _showClosed,
                onSelectedChanged: (v) => setState(() => _showClosed = v),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s3),
          ErrorBoundary<List<TaskRow>>(
            value: tasks,
            level: ErrorBoundaryLevel.component,
            reportAs: 'ProjectDetailScreen.tasks',
            onRetry: () => ref.invalidate(projectTaskListProvider),
            data: (context, rows) {
              if (rows.isEmpty) {
                final allDone = (counts?.done ?? 0) > 0;
                return allDone
                    ? TfEmptyState.allDone(
                        title: l10n.projectsDetailAllDoneTitle,
                        message: l10n.projectsDetailAllDoneBody,
                      )
                    : TfEmptyState.notConfigured(
                        title: l10n.projectsDetailEmptyTitle,
                        message: l10n.projectsDetailEmptyBody(p.name),
                        actionLabel: l10n.projectsDetailEmptyAction,
                        onAction: () => _quickAddFocus.requestFocus(),
                      );
              }
              return Column(
                children: [for (final t in rows) _TaskLine(task: t)],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.project});

  final ProjectRow project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final status = project.projectStatus;
    final colour = entityColour(project.colour);
    final description = project.description?.trim() ?? '';
    final area = project.areaId == null
        ? null
        : ref.watch(areaByIdProvider(project.areaId!)).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (colour ?? c.textMuted).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(TfRadius.lg),
                ),
                child: Icon(
                  entityIcon(project.icon),
                  color: colour ?? c.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: TfSpacing.s4),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(project.name, style: text.headlineMedium),
              ),
            ),
            ProjectMenuButton(
              project: project,
              onDeleted: () => const ProjectsRoute().go(context),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            UnconstrainedBox(
              child: TfBadge.label(label: projectStatusLabel(l10n, status)),
            ),
            if (area != null)
              UnconstrainedBox(
                  alignment: Alignment.centerLeft,
                  child: TfButton.tertiary(
                    label: area.name,
                    onPressed: () => AreasRoute(area.id).go(context),
                  )),
            ProjectCountsLine(projectId: project.id),
          ],
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(
            description,
            style: text.bodyLarge?.copyWith(color: c.textSecondary),
          ),
        ],
        const SizedBox(height: TfSpacing.s4),
        Align(
          alignment: Alignment.centerLeft,
          child: UnconstrainedBox(
              alignment: Alignment.centerLeft,
              child: TfButton.secondary(
                label: l10n.projectsDetailEdit,
                onPressed: () =>
                    openProjectForm(context, ref, project: project),
              )),
        ),
      ],
    );
  }
}

class _QuickAdd extends ConsumerStatefulWidget {
  const _QuickAdd({required this.project, required this.focusNode});

  final ProjectRow project;
  final FocusNode focusNode;

  @override
  ConsumerState<_QuickAdd> createState() => _QuickAddState();
}

class _QuickAddState extends ConsumerState<_QuickAdd> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (title.isEmpty || _busy) return;
    final repo = ref.read(taskRepositoryProvider);
    setState(() => _busy = true);
    final ok = await runWrite(
      context,
      ref,
      where: 'project.quickAdd',
      message: context.l10n.projectsDetailAddFailed,
      write: () async {
        await repo.create(title: title, projectId: widget.project.id);
      },
    );
    if (!mounted) return;
    if (ok) _controller.clear();
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TfTextField(
            controller: _controller,
            focusNode: widget.focusNode,
            hintText: l10n.projectsDetailAddHint,
            semanticLabel: l10n.projectsDetailAddLabel,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(width: TfSpacing.s3),
        TfButton.primary(
          label: l10n.projectsDetailAddButton,
          onPressed: _busy ? null : _submit,
        ),
      ],
    );
  }
}

class _TaskLine extends ConsumerWidget {
  const _TaskLine({required this.task});

  final TaskRow task;

  static TfPriorityLevel _level(Priority p) => switch (p) {
        Priority.veryHigh => TfPriorityLevel.veryHigh,
        Priority.high => TfPriorityLevel.high,
        Priority.medium => TfPriorityLevel.medium,
        Priority.low => TfPriorityLevel.low,
        Priority.veryLow => TfPriorityLevel.veryLow,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final done = task.status == TaskStatus.completed;
    final due = task.dueDate;
    var kind = TfDueKind.none;
    String? dueText;
    if (due != null) {
      final date = DateFormat.MMMd(Localizations.localeOf(context).toString())
          .format(DateTime(due.year, due.month, due.day));
      if (done) {
        kind = TfDueKind.completedOnTime;
        dueText = date;
      } else if (due.isBefore(today)) {
        kind = TfDueKind.overdue;
        dueText = date;
      } else if (due == today) {
        kind = TfDueKind.today;
        dueText = l10n.projectsDueToday;
      } else if (due == today.addDays(1)) {
        kind = TfDueKind.tomorrow;
        dueText = l10n.projectsDueTomorrow;
      } else {
        kind = TfDueKind.future;
        dueText = date;
      }
    }
    final high =
        task.priority == Priority.high || task.priority == Priority.veryHigh;
    final priorityName = switch (task.priority) {
      Priority.veryHigh => l10n.priorityVeryHigh,
      Priority.high => l10n.priorityHigh,
      Priority.medium => l10n.priorityMedium,
      Priority.low => l10n.priorityLow,
      Priority.veryLow => l10n.priorityVeryLow,
    };
    return TfTaskRow(
      key: ValueKey('task:${task.id}'),
      title: task.title,
      completed: done,
      checkboxLabel: l10n.projectsDetailCheckbox(task.title),
      dueKind: kind,
      dueText: dueText,
      priority: high ? _level(task.priority) : null,
      priorityLabel: high ? l10n.priorityLabel(priorityName) : null,
      onOpen: () => TaskDetailRoute(task.id).push(context),
      onToggleComplete: (value) {
        final repo = ref.read(taskRepositoryProvider);
        runWrite(
          context,
          ref,
          where: 'project.toggleTask',
          write: () async {
            if (value) {
              await repo.complete(task.id);
            } else {
              await repo.reopen(task.id);
            }
          },
        );
      },
    );
  }
}
