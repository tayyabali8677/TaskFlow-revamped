/// Sprints (S-30): time-boxed batches of tasks.
///
/// A list of sprints by phase (planning, active, completed) and a detail with
/// the numbers, the burndown, the velocity against earlier sprints and the
/// tasks. Wide windows show list and detail side by side; narrow ones show
/// one at a time and the system back button returns to the list.
///
/// Every write goes through the sprint repository with a guarded Undo.
/// Completing a sprint with unfinished tasks asks what happens to them. Only
/// one sprint can be active.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/p7_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../people/task_people_section.dart' show storyPointSizes;
import '../projects/undo_toaster.dart';
import '../tasks/form/form_labels.dart' show dateText;
import '../tasks/task_pickers.dart' show statusName;
import 'burndown_chart.dart';
import 'sprint_dialogs.dart';
import 'sprints_providers.dart';

/// From this width the list and the detail sit side by side.
const double sprintsWideBreakpoint = 900;

String phaseName(AppLocalizations l10n, SprintPhase p) => switch (p) {
      SprintPhase.planned => l10n.sprintPhasePlanned,
      SprintPhase.active => l10n.sprintPhaseActive,
      SprintPhase.completed => l10n.sprintPhaseCompleted,
    };

class SprintsScreen extends ConsumerStatefulWidget {
  const SprintsScreen({super.key});

  @override
  ConsumerState<SprintsScreen> createState() => _SprintsScreenState();
}

class _SprintsScreenState extends ConsumerState<SprintsScreen> {
  SprintPhase? _tab;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sprints = ref.watch(sprintListProvider);
    final wide = MediaQuery.sizeOf(context).width >= sprintsWideBreakpoint;
    final gutter =
        MediaQuery.sizeOf(context).width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    return ErrorBoundary<List<SprintView>>(
      value: sprints,
      reportAs: 'SprintsScreen',
      onRetry: () => ref.invalidate(sprintListProvider),
      loading: (_) => Padding(
        padding: EdgeInsets.all(gutter),
        child: TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 4),
      ),
      data: (context, all) {
        // The selection follows the data: a deleted sprint is deselected.
        final selected = all.where((s) => s.id == _selectedId).firstOrNull;
        final tab = _tab ??
            (all.any((s) => s.phase == SprintPhase.active)
                ? SprintPhase.active
                : all.any((s) => s.phase == SprintPhase.planned)
                    ? SprintPhase.planned
                    : all.isEmpty
                        ? SprintPhase.planned
                        : SprintPhase.completed);

        final header = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s2,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.sprintTitle,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ),
                if (all.isNotEmpty)
                  IntrinsicWidth(
                    child: TfButton.primary(
                      key: const ValueKey('sprint-new'),
                      label: l10n.sprintNew,
                      onPressed: () => showSprintForm(context),
                    ),
                  ),
              ],
            ),
          ],
        );

        if (all.isEmpty) {
          return SingleChildScrollView(
            padding: EdgeInsets.all(gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: TfSpacing.s5),
                TfEmptyState.firstUse(
                  title: l10n.sprintEmptyTitle,
                  message: l10n.sprintEmptyBody,
                  actionLabel: l10n.sprintNew,
                  onAction: () => showSprintForm(context),
                ),
              ],
            ),
          );
        }

        final list = _SprintList(
          all: all,
          tab: tab,
          selectedId: selected?.id,
          onTab: (p) => setState(() => _tab = p),
          onSelect: (id) => setState(() => _selectedId = id),
        );

        if (wide) {
          return Padding(
            padding: EdgeInsets.all(gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: TfSpacing.s4),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 340,
                        child: SingleChildScrollView(child: list),
                      ),
                      const SizedBox(width: TfSpacing.s5),
                      Expanded(
                        child: selected == null
                            ? Align(
                                alignment: AlignmentDirectional.topStart,
                                child: Text(
                                  l10n.sprintPickOne,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              )
                            : SprintDetail(
                                key: ValueKey('sprint-detail-${selected.id}'),
                                sprint: selected,
                                all: all,
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return PopScope(
          canPop: selected == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _selectedId = null);
          },
          child: SingleChildScrollView(
            padding: EdgeInsets.all(gutter),
            child: selected == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      const SizedBox(height: TfSpacing.s4),
                      list
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IntrinsicWidth(
                          child: TfButton.tertiary(
                            key: const ValueKey('sprint-back'),
                            label: l10n.sprintBackToList,
                            onPressed: () => setState(() => _selectedId = null),
                          ),
                        ),
                      ),
                      SprintDetail(
                        key: ValueKey('sprint-detail-${selected.id}'),
                        sprint: selected,
                        all: all,
                        scrollsItself: false,
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _SprintList extends StatelessWidget {
  const _SprintList({
    required this.all,
    required this.tab,
    required this.selectedId,
    required this.onTab,
    required this.onSelect,
  });

  final List<SprintView> all;
  final SprintPhase tab;
  final String? selectedId;
  final ValueChanged<SprintPhase> onTab;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final inTab = [
      for (final s in all)
        if (s.phase == tab) s,
    ];
    int count(SprintPhase p) => all.where((s) => s.phase == p).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfSegmentedControl<SprintPhase>(
          semanticLabel: l10n.sprintPhasesLabel,
          value: tab,
          onChanged: onTab,
          segments: [
            for (final p in SprintPhase.values)
              TfSegment(
                value: p,
                label: l10n.sprintTabLabel(phaseName(l10n, p), count(p)),
              ),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        if (inTab.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s4),
            child: Text(
              switch (tab) {
                SprintPhase.planned => l10n.sprintTabEmptyPlanned,
                SprintPhase.active => l10n.sprintTabEmptyActive,
                SprintPhase.completed => l10n.sprintTabEmptyCompleted,
              },
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          for (final s in inTab)
            _SprintTile(
              key: ValueKey('sprint-${s.id}'),
              sprint: s,
              selected: s.id == selectedId,
              onTap: () => onSelect(s.id),
            ),
      ],
    );
  }
}

class _SprintTile extends ConsumerWidget {
  const _SprintTile({
    super.key,
    required this.sprint,
    required this.selected,
    required this.onTap,
  });

  final SprintView sprint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final r = sprint.row;
    final s = sprint.stats;
    return Semantics(
      button: true,
      selected: selected,
      child: TfInteractive(
        onActivate: onTap,
        expandHitArea: false,
        builder: (context, state) => Container(
          margin: const EdgeInsets.only(bottom: TfSpacing.s2),
          padding: const EdgeInsets.all(TfSpacing.s3),
          decoration: BoxDecoration(
            color: selected ? c.surfaceSubtle : c.surface,
            borderRadius: BorderRadius.circular(TfRadius.md),
            border: Border.all(
              color: selected ? c.primary : c.borderDivider,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.name, style: text.bodyLarge, maxLines: 2),
              Text(
                l10n.sprintDates(
                  dateText(context, r.startDate),
                  dateText(context, r.endDate),
                ),
                style: text.bodySmall?.copyWith(color: c.textSecondary),
              ),
              Text(
                l10n.sprintTileNumbers(
                  s.doneCount,
                  s.taskCount,
                  s.donePoints,
                  s.points,
                ),
                style: text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One sprint: header, numbers, burndown, velocity and tasks.
class SprintDetail extends ConsumerStatefulWidget {
  const SprintDetail({
    super.key,
    required this.sprint,
    required this.all,
    this.scrollsItself = true,
  });

  final SprintView sprint;
  final List<SprintView> all;
  final bool scrollsItself;

  @override
  ConsumerState<SprintDetail> createState() => _SprintDetailState();
}

class _SprintDetailState extends ConsumerState<SprintDetail> {
  SprintRepository get _repo => ref.read(sprintRepositoryProvider);

  Future<void> _start() async {
    final l10n = context.l10n;
    final sprint = widget.sprint;
    final others = [
      for (final s in widget.all)
        if (s.id != sprint.id) s,
    ];
    final refusal = SprintRules.canStart(
      sprint.phase,
      [for (final s in others) s.phase],
    );
    if (refusal != null) {
      final active =
          others.where((s) => s.phase == SprintPhase.active).firstOrNull;
      TfOverlayScope.maybeOf(context)?.showToast(
        TfToastData(
          message: refusal == StartRefusal.otherActive
              ? l10n.sprintStartBlocked(active?.row.name ?? '')
              : l10n.sprintStartNotPlanned,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
      return;
    }
    final scope = TfOverlayScope.maybeOf(context);
    final ok = await runWrite(
      context,
      ref,
      where: 'sprint.start',
      message: l10n.sprintWriteFailed,
      write: () async {
        await _repo.start(sprint.id);
      },
    );
    if (ok) {
      scope?.showToast(
        TfToastData(
          message: l10n.sprintStarted(sprint.row.name),
          dismissLabel: l10n.commonDismiss,
        ),
      );
    }
  }

  Future<void> _complete() async {
    final l10n = context.l10n;
    final sprint = widget.sprint;
    if (!SprintRules.canComplete(sprint.phase)) return;
    final repo = _repo;
    final toaster = UndoToaster(context, ref);
    final tasks = await repo.tasksOf(sprint.id);
    if (!mounted) return;
    final open = [
      for (final t in tasks)
        if (!t.status.isClosed) t,
    ];
    final planned = [
      for (final s in widget.all)
        if (s.phase == SprintPhase.planned) s,
    ];
    final choice = await showCompleteSprintDialog(
      context,
      sprint: sprint,
      incomplete: open.length,
      planned: planned,
    );
    if (choice == null || !mounted) return;

    final moves = <SprintMove>[];
    final removed = <String, String>{};
    SprintRow? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'sprint.complete',
      message: l10n.sprintCompleteFailed,
      write: () async {
        try {
          if (choice.carryover == Carryover.nextSprint &&
              choice.targetSprintId != null) {
            for (final t in open) {
              moves.add(await repo.addTask(choice.targetSprintId!, t.id));
            }
          } else if (choice.carryover == Carryover.backlog) {
            for (final t in open) {
              final c = await repo.removeTask(sprint.id, t.id);
              if (c?.deleteHlc != null) removed[t.id] = c!.deleteHlc!;
            }
          }
          done = await repo.complete(sprint.id);
        } on Object {
          // Put back what was moved so a failed completion changes nothing.
          for (final m in moves.reversed) {
            await repo.undoAddTask(m);
          }
          for (final e in removed.entries) {
            await repo.restoreTask(sprint.id, e.key, expectedHlc: e.value);
          }
          rethrow;
        }
      },
    );
    final completed = done;
    if (!ok || completed == null) return;
    toaster.show(
      message: l10n.sprintCompleted(sprint.row.name),
      debugLabel: 'sprint.complete',
      undo: () async {
        // Only while the sprint is as the completion left it.
        final now = await repo.find(sprint.id);
        if (now == null || now.hlc != completed.hlc) {
          throw const UndoRefused();
        }
        try {
          await repo.reopen(sprint.id);
        } on SprintAlreadyActive {
          // Another sprint was started since: nothing was changed.
          throw const UndoRefused();
        }
        for (final m in moves.reversed) {
          await repo.undoAddTask(m);
        }
        for (final e in removed.entries) {
          await repo.restoreTask(sprint.id, e.key, expectedHlc: e.value);
        }
      },
    );
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final sprint = widget.sprint;
    final repo = _repo;
    final toaster = UndoToaster(context, ref);
    final counts = await repo.deleteCounts(sprint.id);
    if (!mounted) return;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.sprintDeleteTitle(sprint.row.name),
      message: l10n.sprintDeleteMessage,
      confirmLabel: l10n.sprintDeleteConfirm,
      cancelLabel: l10n.sprintCancel,
      consequences: [
        TfConsequence(
          label: l10n.sprintDeleteMemberships,
          count: '${counts.byTable['sprint_tasks'] ?? 0}',
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    SubtreeCounts? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'sprint.delete',
      message: l10n.sprintWriteFailed,
      write: () async => done = await repo.delete(sprint.id),
    );
    if (!ok) return;
    final hlc = done!.deleteHlc!;
    toaster.show(
      message: l10n.sprintDeleted(sprint.row.name),
      debugLabel: 'sprint.delete',
      undo: () async {
        try {
          await repo.restore(sprint.id, expectedHlc: hlc);
        } on Object {
          throw const UndoRefused();
        }
      },
    );
  }

  Future<void> _addTasks() async {
    final l10n = context.l10n;
    final repo = _repo;
    final toaster = UndoToaster(context, ref);
    final picked = await showSprintTaskPicker(context);
    if (picked == null || picked.isEmpty || !mounted) return;
    final moves = <SprintMove>[];
    final ok = await runWrite(
      context,
      ref,
      where: 'sprint.addTasks',
      message: l10n.sprintWriteFailed,
      write: () async {
        try {
          for (final id in picked) {
            moves.add(await repo.addTask(widget.sprint.id, id));
          }
        } on Object {
          for (final m in moves.reversed) {
            await repo.undoAddTask(m);
          }
          rethrow;
        }
      },
    );
    if (!ok) return;
    toaster.show(
      message: l10n.sprintTasksAdded(picked.length),
      debugLabel: 'sprint.addTasks',
      undo: () async {
        var any = false;
        for (final m in moves.reversed) {
          any = await repo.undoAddTask(m) || any;
        }
        if (!any) throw const UndoRefused();
      },
    );
  }

  Future<void> _removeTask(TaskRow task) async {
    final l10n = context.l10n;
    final repo = _repo;
    final toaster = UndoToaster(context, ref);
    final sprintId = widget.sprint.id;
    SubtreeCounts? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'sprint.removeTask',
      message: l10n.sprintWriteFailed,
      write: () async => done = await repo.removeTask(sprintId, task.id),
    );
    final hlc = done?.deleteHlc;
    if (!ok || hlc == null) return;
    toaster.show(
      message: l10n.sprintTaskRemoved(task.title),
      debugLabel: 'sprint.removeTask',
      undo: () async {
        try {
          await repo.restoreTask(sprintId, task.id, expectedHlc: hlc);
        } on Object {
          throw const UndoRefused();
        }
      },
    );
  }

  Future<void> _setPoints(TaskRow task, int? points) async {
    final l10n = context.l10n;
    final repo = _repo;
    final tasks = ref.read(taskRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    ({int? previous, String hlc})? change;
    final ok = await runWrite(
      context,
      ref,
      where: 'sprint.points',
      message: l10n.peoplePointsFailed,
      write: () async => change = await repo.setStoryPoints(task.id, points),
    );
    final done = change;
    if (!ok || done == null) return;
    toaster.show(
      message: points == null
          ? l10n.peoplePointsCleared
          : l10n.peoplePointsSet(points),
      debugLabel: 'sprint.points',
      undo: () async {
        final row = await tasks.find(task.id);
        if (row == null || row.hlc != done.hlc) throw const UndoRefused();
        await repo.setStoryPoints(task.id, done.previous);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final sprint = widget.sprint;
    final r = sprint.row;
    final s = sprint.stats;
    final today = ref.watch(todayProvider);
    final tasks = ref.watch(sprintTasksProvider(sprint.id));
    final history = ref.watch(sprintHistoryProvider);
    final phase = sprint.phase;
    final editable = phase != SprintPhase.completed;

    final left = phase == SprintPhase.active
        ? SprintRules.daysRemaining(r.endDate, today)
        : 0;
    final over = phase == SprintPhase.active
        ? SprintRules.daysOverdue(r.endDate, today)
        : 0;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(r.name, style: text.headlineSmall),
        ),
        if ((r.goal ?? '').trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s1),
            child: Text(r.goal!, style: text.bodyMedium),
          ),
        const SizedBox(height: TfSpacing.s2),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TfBadge.label(label: phaseName(l10n, phase)),
            Text(
              l10n.sprintDates(
                dateText(context, r.startDate),
                dateText(context, r.endDate),
              ),
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
            if (phase == SprintPhase.active)
              Text(
                over > 0 ? l10n.sprintOverdue(over) : l10n.sprintDaysLeft(left),
                style: text.bodySmall,
              ),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s2,
          runSpacing: TfSpacing.s2,
          children: [
            if (phase == SprintPhase.planned)
              TfButton.primary(
                key: const ValueKey('sprint-start'),
                label: l10n.sprintStart,
                onPressed: _start,
              ),
            if (phase == SprintPhase.active)
              TfButton.primary(
                key: const ValueKey('sprint-complete'),
                label: l10n.sprintComplete,
                onPressed: _complete,
              ),
            TfButton.secondary(
              key: const ValueKey('sprint-edit'),
              label: l10n.sprintEdit,
              onPressed: () => showSprintForm(context, sprint: r),
            ),
            TfButton.tertiary(
              key: const ValueKey('sprint-delete'),
              label: l10n.sprintDelete,
              onPressed: _delete,
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        Text(
          l10n.sprintStats(s.doneCount, s.taskCount, s.donePoints, s.points),
          key: const ValueKey('sprint-stats'),
          style: text.bodyMedium,
        ),
        const SizedBox(height: TfSpacing.s5),
        _Card(
          title: l10n.sprintBurndownTitle,
          child: ErrorBoundary<List<TaskRow>>(
            value: tasks,
            level: ErrorBoundaryLevel.component,
            reportAs: 'SprintBurndown',
            onRetry: () => ref.invalidate(sprintTasksProvider(sprint.id)),
            loading: (_) =>
                TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 2),
            data: (context, rows) {
              final b = sprintBurndown(
                start: r.startDate,
                end: r.endDate,
                today: today,
                tasks: sprintFacts(rows),
              );
              return BurndownChart(
                points: b.points,
                total: b.total,
                unit: b.unit,
                today: today,
              );
            },
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        _Card(
          title: l10n.sprintVelocityTitle,
          child: _Velocity(history: history, currentId: sprint.id),
        ),
        const SizedBox(height: TfSpacing.s4),
        _Card(
          title: l10n.sprintTasksTitle,
          action: editable
              ? IntrinsicWidth(
                  child: TfButton.secondary(
                    key: const ValueKey('sprint-add-tasks'),
                    label: l10n.sprintAddTasks,
                    onPressed: _addTasks,
                  ),
                )
              : null,
          child: ErrorBoundary<List<TaskRow>>(
            value: tasks,
            level: ErrorBoundaryLevel.component,
            reportAs: 'SprintTasks',
            onRetry: () => ref.invalidate(sprintTasksProvider(sprint.id)),
            loading: (_) =>
                TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 3),
            data: (context, rows) => rows.isEmpty
                ? Text(l10n.sprintTasksEmpty, style: text.bodyMedium)
                : Column(
                    children: [
                      for (final t in rows)
                        _SprintTaskRow(
                          key: ValueKey('sprint-task-${t.id}'),
                          task: t,
                          editable: editable,
                          onRemove: () => _removeTask(t),
                          onPoints: (p) => _setPoints(t, p),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
    if (!widget.scrollsItself) return body;
    return SingleChildScrollView(
      key: const ValueKey('sprint-detail-scroll'),
      padding: const EdgeInsets.only(bottom: TfSpacing.s7),
      child: body,
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(TfRadius.md),
        border: Border.all(color: c.borderDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s2,
            children: [
              Semantics(
                header: true,
                child:
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: TfSpacing.s3),
          child,
        ],
      ),
    );
  }
}

class _Velocity extends StatelessWidget {
  const _Velocity({required this.history, required this.currentId});

  final List<SprintResult> history;
  final String currentId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    if (history.isEmpty) {
      return Text(l10n.sprintVelocityEmpty, style: text.bodyMedium);
    }
    final max =
        history.fold<int>(1, (m, r) => r.donePoints > m ? r.donePoints : m);
    final avg = averageVelocity(history);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final r in history)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s2),
            child: Semantics(
              label: l10n.sprintVelocityRow(
                r.name,
                r.donePoints,
                r.committedPoints,
              ),
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.sprintVelocityRow(
                      r.name,
                      r.donePoints,
                      r.committedPoints,
                    ),
                    style: text.bodySmall?.copyWith(
                      fontWeight:
                          r.id == currentId ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s1),
                  LayoutBuilder(
                    builder: (context, box) => Container(
                      height: 8,
                      width: box.maxWidth * (r.donePoints / max),
                      decoration: BoxDecoration(
                        color: c.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (avg != null)
          Text(
            l10n.sprintVelocityAverage('$avg'),
            style: text.bodySmall?.copyWith(color: c.textSecondary),
          ),
      ],
    );
  }
}

class _SprintTaskRow extends StatelessWidget {
  const _SprintTaskRow({
    super.key,
    required this.task,
    required this.editable,
    required this.onRemove,
    required this.onPoints,
  });

  final TaskRow task;
  final bool editable;
  final VoidCallback onRemove;
  final ValueChanged<int?> onPoints;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final closed = task.status.isClosed;
    final points = task.storyPoints;
    final sizes = [
      ...storyPointSizes,
      if (points != null && !storyPointSizes.contains(points)) points,
    ]..sort();
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TfInteractive(
              onActivate: () => TaskDetailRoute(task.id).go(context),
              expandHitArea: false,
              builder: (context, state) => Text(
                task.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium?.copyWith(
                  decoration: closed ? TextDecoration.lineThrough : null,
                  color: closed ? c.textMuted : c.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: TfSpacing.s1),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s1,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  statusName(l10n, task.status),
                  style: text.bodySmall?.copyWith(color: c.textSecondary),
                ),
                if (editable)
                  SizedBox(
                    width: 210,
                    child: TfSelect<int>(
                      semanticLabel: l10n.sprintPointsFor(task.title),
                      sheetTitle: l10n.peoplePointsLabel,
                      emptyMessage: l10n.peopleNone,
                      value: points ?? -1,
                      options: [
                        TfSelectOption(
                          value: -1,
                          label: l10n.peoplePointsNone,
                        ),
                        for (final p in sizes)
                          TfSelectOption(
                              value: p, label: l10n.sprintPointsOption(p)),
                      ],
                      onChanged: (v) => onPoints(v < 0 ? null : v),
                    ),
                  )
                else
                  Text(
                    points == null
                        ? l10n.peoplePointsNone
                        : l10n.sprintPointsOption(points),
                    style: text.bodySmall,
                  ),
                if (editable)
                  TfIconButton(
                    icon: TfIcons.close,
                    semanticLabel: l10n.sprintRemoveTask(task.title),
                    onPressed: onRemove,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
