/// The Eisenhower matrix (S-17): open tasks sorted into urgent / important
/// quadrants from their priority and due date.
///
/// Wide windows show a 2x2 grid and accept drag and drop; narrow ones stack the
/// quadrants as an accordion. Every task also has a "Move to" menu, the way
/// without a pointer (touch, keyboard, screen reader). A move edits the
/// priority and/or the due date through one transaction guarded by the hlc of
/// the card that was moved; a task edited elsewhere since is refused, not
/// overwritten. Undo is guarded the same way.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/errors/error_reporter.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../people/assignee_chip.dart';
import '../people/people_providers.dart';
import '../projects/projects_providers.dart';
import '../projects/undo_toaster.dart';
import '../tasks/task_display.dart';
import '../tasks/task_list_model.dart' show restorePatch;
import '../tasks/task_pickers.dart';
import 'eisenhower_providers.dart';

String quadrantName(AppLocalizations l10n, Quadrant q) => switch (q) {
      Quadrant.doNow => l10n.eisenDoNow,
      Quadrant.schedule => l10n.eisenSchedule,
      Quadrant.delegate => l10n.eisenDelegate,
      Quadrant.eliminate => l10n.eisenEliminate,
    };

String quadrantHint(AppLocalizations l10n, Quadrant q) => switch (q) {
      Quadrant.doNow => l10n.eisenDoNowHint,
      Quadrant.schedule => l10n.eisenScheduleHint,
      Quadrant.delegate => l10n.eisenDelegateHint,
      Quadrant.eliminate => l10n.eisenEliminateHint,
    };

/// Below this width the quadrants stack as an accordion.
const double eisenhowerGridMinWidth = 640;

class EisenhowerScreen extends ConsumerStatefulWidget {
  const EisenhowerScreen({super.key});

  @override
  ConsumerState<EisenhowerScreen> createState() => _EisenhowerScreenState();
}

class _EisenhowerScreenState extends ConsumerState<EisenhowerScreen> {
  final Set<Quadrant> _collapsed = {};

  /// Moves [row] to [target] under [rule]; Undo is guarded by the hlcs.
  Future<void> _move(
    TaskRow row,
    Quadrant target,
    EisenhowerRule rule,
    LocalDate today,
  ) async {
    final l10n = context.l10n;
    final edit = rule.editFor(
      target,
      priority: row.priority,
      due: row.dueDate,
      today: today,
    );
    if (edit.isEmpty) return;
    final repo = ref.read(taskRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    final scope = TfOverlayScope.maybeOf(context);
    final patch = TaskPatch(
      priority: edit.priority == null
          ? const PatchValue.absent()
          : PatchValue(edit.priority!),
      dueDate: edit.dueDate == null
          ? const PatchValue.absent()
          : PatchValue(edit.dueDate),
    );
    BulkResult? result;
    var stale = false;
    final ok = await runWrite(
      context,
      ref,
      where: 'eisenhower.move',
      message: l10n.eisenMoveFailed,
      write: () async {
        try {
          result = await repo.bulkUpdate(
            {row.id},
            patch,
            expectedHlcs: {row.id: row.hlc},
          );
        } on TaskChangedElsewhere {
          stale = true;
        }
      },
    );
    if (!ok) return;
    if (stale) {
      scope?.showToast(
        TfToastData(
          message: l10n.eisenMoveStale,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
      return;
    }
    final r = result!;
    if (r.updated.isEmpty) {
      scope?.showToast(
        TfToastData(
          message: l10n.eisenMoveFailed,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
      return;
    }
    final before = r.previous[row.id]!;
    toaster.show(
      message: l10n.eisenMovedTo(row.title, quadrantName(l10n, target)),
      debugLabel: 'eisenhower.move',
      undo: () async {
        final res = await repo.bulkRestore(
          {row.id: restorePatch(before, patch)},
          expectedHlcs: r.hlcs,
        );
        if (res.skipped.isNotEmpty || res.failed.isNotEmpty) {
          throw const UndoRefused();
        }
      },
    );
  }

  Future<void> _complete(TaskRow row) async {
    final l10n = context.l10n;
    final repo = ref.read(taskRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    BulkResult? result;
    final ok = await runWrite(
      context,
      ref,
      where: 'eisenhower.complete',
      write: () async => result = await repo.bulkUpdate(
        {row.id},
        const TaskPatch(status: PatchValue(TaskStatus.completed)),
        expectedHlcs: {row.id: row.hlc},
      ),
    );
    final r = result;
    if (!ok || r == null || r.updated.isEmpty) return;
    final before = r.previous[row.id]!;
    toaster.show(
      message: l10n.tasklistCompletedToast,
      debugLabel: 'eisenhower.complete',
      undo: () async {
        final res = await repo.bulkRestore(
          {
            row.id: restorePatch(
              before,
              const TaskPatch(status: PatchValue(TaskStatus.completed)),
            ),
          },
          expectedHlcs: r.hlcs,
        );
        if (res.skipped.isNotEmpty || res.failed.isNotEmpty) {
          throw const UndoRefused();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tasks = ref.watch(eisenhowerTasksProvider);
    final rule =
        ref.watch(eisenhowerRuleProvider).value ?? EisenhowerRule.standard;
    final today = ref.watch(todayProvider);
    final project = ref.watch(eisenhowerProjectProvider);
    final projects = ref.watch(projectsAllProvider).value ?? const [];
    final width = MediaQuery.sizeOf(context).width;
    final grid = width >= eisenhowerGridMinWidth;
    final touch = tfIsTouchPlatform(context);
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.eisenTitle,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(l10n.eisenIntro, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: TfSpacing.s4),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 200, maxWidth: 320),
              child: TfSelect<String>(
                key: const ValueKey('eisen-project'),
                semanticLabel: l10n.eisenProjectLabel,
                sheetTitle: l10n.eisenProjectLabel,
                emptyMessage: l10n.eisenNoProjects,
                value: project ?? '',
                options: [
                  TfSelectOption(value: '', label: l10n.eisenAllProjects),
                  for (final p in projects)
                    TfSelectOption(value: p.id, label: p.name),
                ],
                onChanged: (v) => ref
                    .read(eisenhowerProjectProvider.notifier)
                    .set(v.isEmpty ? null : v),
              ),
            ),
            IntrinsicWidth(
              child: TfButton.secondary(
                key: const ValueKey('eisen-rules'),
                label: l10n.eisenRules,
                onPressed: () => showRuleDialog(context, rule),
              ),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
      ],
    );

    Widget body(List<TaskRow> rows) {
      if (rows.isEmpty && project == null) {
        return TfEmptyState.firstUse(
          title: l10n.eisenEmptyTitle,
          message: l10n.eisenEmptyBody,
          actionLabel: l10n.eisenEmptyAction,
          onAction: () => const TasksRoute().go(context),
        );
      }
      final byQuadrant = {for (final q in Quadrant.values) q: <TaskRow>[]};
      for (final r in rows) {
        byQuadrant[rule.quadrantOf(
          priority: r.priority,
          due: r.dueDate,
          today: today,
        )]!
            .add(r);
      }
      Widget quadrant(Quadrant q) => _QuadrantCard(
            quadrant: q,
            rows: byQuadrant[q]!,
            rule: rule,
            today: today,
            accordion: !grid,
            collapsed: _collapsed.contains(q),
            canDrag: !touch && grid,
            onToggle: () => setState(
              () => _collapsed.contains(q)
                  ? _collapsed.remove(q)
                  : _collapsed.add(q),
            ),
            onMove: (row, target) => _move(row, target, rule, today),
            onComplete: _complete,
          );
      if (grid) {
        return Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: quadrant(Quadrant.doNow)),
                  const SizedBox(width: TfSpacing.s4),
                  Expanded(child: quadrant(Quadrant.schedule)),
                ],
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: quadrant(Quadrant.delegate)),
                  const SizedBox(width: TfSpacing.s4),
                  Expanded(child: quadrant(Quadrant.eliminate)),
                ],
              ),
            ),
          ],
        );
      }
      return Column(
        children: [
          for (final q in Quadrant.values) ...[
            quadrant(q),
            const SizedBox(height: TfSpacing.s3),
          ],
        ],
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: SingleChildScrollView(
          key: const ValueKey('eisenhower-page'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              ErrorBoundary<List<TaskRow>>(
                value: tasks,
                level: ErrorBoundaryLevel.component,
                reportAs: 'EisenhowerScreen',
                onRetry: () => ref.invalidate(eisenhowerTasksProvider),
                loading: (_) => Column(
                  children: [
                    for (var i = 0; i < 4; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                        child: TfSkeletonList(
                          semanticLabel: l10n.commonLoading,
                          rows: 2,
                        ),
                      ),
                  ],
                ),
                data: (context, rows) => body(rows),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuadrantCard extends StatelessWidget {
  const _QuadrantCard({
    required this.quadrant,
    required this.rows,
    required this.rule,
    required this.today,
    required this.accordion,
    required this.collapsed,
    required this.canDrag,
    required this.onToggle,
    required this.onMove,
    required this.onComplete,
  });

  final Quadrant quadrant;
  final List<TaskRow> rows;
  final EisenhowerRule rule;
  final LocalDate today;
  final bool accordion;
  final bool collapsed;
  final bool canDrag;
  final VoidCallback onToggle;
  final void Function(TaskRow row, Quadrant target) onMove;
  final Future<void> Function(TaskRow row) onComplete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final name = quadrantName(l10n, quadrant);
    final headerRow = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: text.titleMedium),
              Text(
                quadrantHint(l10n, quadrant),
                style: text.bodySmall?.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: TfSpacing.s2),
        TfBadge.count(
          count: rows.length,
          semanticLabel: l10n.eisenCountLabel(name, rows.length),
        ),
        if (accordion) ...[
          const SizedBox(width: TfSpacing.s2),
          Icon(
            collapsed ? Icons.expand_more : Icons.expand_less,
            color: c.textSecondary,
          ),
        ],
      ],
    );

    Widget content() => rows.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
            child: Text(
              l10n.eisenQuadrantEmpty,
              style: text.bodySmall?.copyWith(color: c.textMuted),
            ),
          )
        : Column(
            children: [
              for (final r in rows)
                _TaskTile(
                  key: ValueKey('eisen-task-${r.id}'),
                  row: r,
                  current: quadrant,
                  today: today,
                  canDrag: canDrag,
                  onMove: onMove,
                  onComplete: onComplete,
                ),
            ],
          );

    final box = Container(
      key: ValueKey('quadrant-${quadrant.name}'),
      padding: const EdgeInsets.all(TfSpacing.s4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(TfRadius.md),
        border: Border.all(color: c.borderDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (accordion)
            Semantics(
              button: true,
              expanded: !collapsed,
              label: l10n.eisenCountLabel(name, rows.length),
              child: ExcludeSemantics(
                child: TfInteractive(
                  onActivate: onToggle,
                  expandHitArea: false,
                  builder: (context, state) => headerRow,
                ),
              ),
            )
          else
            headerRow,
          if (!(accordion && collapsed)) ...[
            const SizedBox(height: TfSpacing.s3),
            content(),
          ],
        ],
      ),
    );

    if (!canDrag) return box;
    return DragTarget<TaskRow>(
      onWillAcceptWithDetails: (d) =>
          rule.quadrantOf(
            priority: d.data.priority,
            due: d.data.dueDate,
            today: today,
          ) !=
          quadrant,
      onAcceptWithDetails: (d) => onMove(d.data, quadrant),
      builder: (context, candidates, _) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(TfRadius.md),
          border: candidates.isEmpty
              ? null
              : Border.all(color: c.primary, width: 2),
        ),
        child: box,
      ),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  const _TaskTile({
    super.key,
    required this.row,
    required this.current,
    required this.today,
    required this.canDrag,
    required this.onMove,
    required this.onComplete,
  });

  final TaskRow row;
  final Quadrant current;
  final LocalDate today;
  final bool canDrag;
  final void Function(TaskRow row, Quadrant target) onMove;
  final Future<void> Function(TaskRow row) onComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final due = dueDisplayOf(context, row, today);
    final person = (ref.watch(peopleProvider).value ?? PeopleList.empty)
        .byId(row.assigneeId);

    final face = TfInteractive(
      onActivate: () => TaskDetailRoute(row.id).go(context),
      expandHitArea: false,
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.title, maxLines: 3, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: TfSpacing.s1),
                  Wrap(
                    spacing: TfSpacing.s3,
                    runSpacing: TfSpacing.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (due.text != null)
                        TfDueLabel(
                          kind: due.kind,
                          text: due.text,
                          absoluteText: due.absolute,
                        ),
                      TfPriorityIndicator(
                        level: priorityLevel(row.priority),
                        semanticLabel: l10n
                            .priorityLabel(priorityName(l10n, row.priority)),
                        label: priorityName(l10n, row.priority),
                      ),
                      if (person != null)
                        AssigneeChip(person: person, showName: false),
                    ],
                  ),
                ],
              ),
            ),
            Builder(
              builder: (ctx) => TfIconButton(
                icon: TfIcons.more,
                semanticLabel: l10n.eisenTaskMenu(row.title),
                onPressed: () => showTfMenu(
                  ctx,
                  semanticLabel: l10n.eisenTaskMenuLabel,
                  entries: [
                    TfMenuItem(
                      label: l10n.tasklistActionOpen,
                      onSelected: () => TaskDetailRoute(row.id).go(context),
                    ),
                    TfMenuItem(
                      label: l10n.tasklistActionComplete,
                      onSelected: () => onComplete(row),
                    ),
                    TfMenuItem(
                      label: l10n.eisenMoveTo,
                      submenu: [
                        for (final q in Quadrant.values)
                          TfMenuItem(
                            label: quadrantName(l10n, q),
                            checked: q == current,
                            onSelected:
                                q == current ? null : () => onMove(row, q),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final tile = DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.borderDivider)),
      ),
      child: face,
    );
    if (!canDrag) return tile;
    return Draggable<TaskRow>(
      data: row,
      feedback: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(TfRadius.md),
              border: Border.all(color: c.primary),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s3),
              child: Text(row.title, style: text.bodyMedium),
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: tile),
      child: tile,
    );
  }
}

Future<void> showRuleDialog(BuildContext context, EisenhowerRule rule) =>
    showTfDialog<void>(
      context,
      barrierLabel: context.l10n.eisenCancel,
      builder: (_) => TfDismissOnEscape(child: _RuleDialog(rule: rule)),
    );

class _RuleDialog extends ConsumerStatefulWidget {
  const _RuleDialog({required this.rule});

  final EisenhowerRule rule;

  @override
  ConsumerState<_RuleDialog> createState() => _RuleDialogState();
}

class _RuleDialogState extends ConsumerState<_RuleDialog> {
  late Priority _important = widget.rule.importantAtOrAbove;
  late int _days = widget.rule.urgentWithinDays;
  bool _busy = false;
  bool _failed = false;

  static const List<int> _dayChoices = [0, 1, 2, 3, 5, 7, 14];

  Future<void> _save() async {
    final reporter = ref.read(errorReporterProvider);
    final notifier = ref.read(eisenhowerRuleProvider.notifier);
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await notifier.set(
        EisenhowerRule(importantAtOrAbove: _important, urgentWithinDays: _days),
      );
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'eisenhower.rule');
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
    final days = {..._dayChoices, _days}.toList()..sort();
    return TfDialog(
      title: l10n.eisenRulesTitle,
      message: l10n.eisenRulesBody,
      busy: _busy,
      busyLabel: l10n.eisenSaving,
      errorText: _failed ? l10n.eisenRulesFailed : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.eisenImportantLabel,
            reserveErrorSpace: false,
            child: TfSelect<Priority>(
              key: const ValueKey('eisen-important'),
              semanticLabel: l10n.eisenImportantLabel,
              sheetTitle: l10n.eisenImportantLabel,
              emptyMessage: l10n.eisenNoProjects,
              value: _important,
              options: [
                for (final p in EisenhowerRule.thresholdChoices)
                  TfSelectOption(
                    value: p,
                    label: l10n.eisenImportantOption(priorityName(l10n, p)),
                  ),
              ],
              onChanged: (p) => setState(() => _important = p),
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          TfFormField(
            label: l10n.eisenUrgentLabel,
            reserveErrorSpace: false,
            child: TfSelect<int>(
              key: const ValueKey('eisen-urgent'),
              semanticLabel: l10n.eisenUrgentLabel,
              sheetTitle: l10n.eisenUrgentLabel,
              emptyMessage: l10n.eisenNoProjects,
              value: _days,
              options: [
                for (final d in days)
                  TfSelectOption(value: d, label: l10n.eisenUrgentOption(d)),
              ],
              onChanged: (d) => setState(() => _days = d),
            ),
          ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.eisenCancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('eisen-rules-save'),
          label: l10n.eisenSave,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
