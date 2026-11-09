/// The triage panel (S-03): the selected task's destinations as buttons.
///
/// On desktop it is the right pane of the two-pane layout; below the expanded
/// breakpoint the same content opens in a sheet (`showTriageSheet`). It is a
/// view of one row: every button calls [InboxTriage], so the panel, the
/// keyboard and the swipes write the same way.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../tasks/task_list_providers.dart';
import '../tasks/task_pickers.dart';
import '../tasks/tasks_providers.dart';
import 'inbox_triage.dart';

class TriagePanel extends ConsumerWidget {
  const TriagePanel({
    super.key,
    required this.task,
    required this.triage,
    this.onDone,
    this.showKeys = false,
  });

  final TaskRow task;
  final InboxTriage triage;

  /// Called after an action that takes the task out of the Inbox (the sheet
  /// closes itself).
  final VoidCallback? onDone;

  /// Shows the keyboard hint line (desktop).
  final bool showKeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final projects = ref.watch(taskListProjectsProvider);
    final tags = ref.watch(taskTagsByTaskProvider).value?[task.id] ?? const [];
    final project = task.projectId == null ? null : projects[task.projectId];
    final ids = {task.id};
    final captured = taskCreatedAt(task).toLocal();
    final now = DateTime.now();
    final sameDay = captured.year == now.year &&
        captured.month == now.month &&
        captured.day == now.day;

    Future<void> run(Future<bool> done, {bool leaves = false}) async {
      final ok = await done;
      if (ok && leaves) onDone?.call();
    }

    Widget field(String label, Widget child) => Padding(
          padding: const EdgeInsets.only(bottom: TfSpacing.s5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: text.labelMedium?.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: TfSpacing.s2),
              child,
            ],
          ),
        );

    final due = task.dueDate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(task.title, style: text.titleMedium),
        const SizedBox(height: TfSpacing.s2),
        Text(
          sameDay
              ? l10n.inboxCapturedToday(captured)
              : l10n.inboxCapturedOn(captured),
          style: text.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s5),
        field(
          l10n.inboxFieldProject,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Builder(
              builder: (ctx) => IntrinsicWidth(
                  child: TfButton.secondary(
                key: const ValueKey('triage-project'),
                label: project?.name ?? l10n.inboxAssignProject,
                onPressed: () => run(
                  triage.pickProjectFor(ctx, ids, current: task.projectId),
                  leaves: true,
                ),
              )),
            ),
          ),
        ),
        field(
          l10n.inboxFieldDue,
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              IntrinsicWidth(
                  child: TfButton.secondary(
                key: const ValueKey('triage-today'),
                label: l10n.inboxDueToday,
                onPressed: () => run(triage.dueToday(ids)),
              )),
              IntrinsicWidth(
                  child: TfButton.secondary(
                key: const ValueKey('triage-tomorrow'),
                label: l10n.inboxDueTomorrow,
                onPressed: () => run(triage.dueTomorrow(ids)),
              )),
              Builder(
                builder: (ctx) => IntrinsicWidth(
                    child: TfButton.secondary(
                  key: const ValueKey('triage-pick-date'),
                  label: l10n.inboxDuePick,
                  onPressed: () => run(
                    triage.pickDue(ctx, ids, current: due),
                  ),
                )),
              ),
              if (due != null)
                IntrinsicWidth(
                    child: TfButton.tertiary(
                  key: const ValueKey('triage-clear-date'),
                  label: l10n.inboxDueClear,
                  onPressed: () => run(triage.setDue(ids, null)),
                )),
            ],
          ),
        ),
        field(
          l10n.inboxFieldPriority,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Builder(
              builder: (ctx) => IntrinsicWidth(
                  child: TfButton.secondary(
                key: const ValueKey('triage-priority'),
                label: priorityName(l10n, task.priority),
                onPressed: () => run(triage.pickPriorityFor(ctx, ids)),
              )),
            ),
          ),
        ),
        field(
          l10n.inboxFieldTags,
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final t in tags)
                TfChip(
                  label: t.name,
                  color: TfPaletteColour.fromKey(t.colour)?.color,
                ),
              Builder(
                builder: (ctx) => IntrinsicWidth(
                    child: TfButton.tertiary(
                  key: const ValueKey('triage-tag'),
                  label: l10n.inboxTag,
                  onPressed: () => run(triage.addTag(ctx, ids)),
                )),
              ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: c.borderDivider),
        const SizedBox(height: TfSpacing.s4),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            IntrinsicWidth(
                child: TfButton.secondary(
              key: const ValueKey('triage-someday'),
              label: l10n.inboxSomeday,
              onPressed: () => run(triage.someday(ids), leaves: true),
            )),
            IntrinsicWidth(
                child: TfButton.secondary(
              key: const ValueKey('triage-complete'),
              label: l10n.inboxComplete,
              onPressed: () => run(triage.complete(ids), leaves: true),
            )),
            IntrinsicWidth(
                child: TfButton.secondary(
              key: const ValueKey('triage-open'),
              label: l10n.inboxOpen,
              onPressed: () => TaskDetailRoute(task.id).go(context),
            )),
            IntrinsicWidth(
                child: TfButton.tertiary(
              key: const ValueKey('triage-delete'),
              label: l10n.inboxDelete,
              onPressed: () => run(triage.delete(ids), leaves: true),
            )),
          ],
        ),
        if (showKeys) ...[
          const SizedBox(height: TfSpacing.s5),
          Text(
            l10n.inboxKeysHint,
            style: text.bodySmall?.copyWith(color: c.textMuted),
          ),
        ],
      ],
    );
  }
}

/// Opens the triage panel for [task] as a sheet (below the expanded
/// breakpoint). [liveTask] resolves the row again on each build so the sheet
/// follows edits; it closes itself when the task leaves the Inbox.
Future<void> showTriageSheet(
  BuildContext context, {
  required TaskRow task,
  required InboxTriage triage,
}) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: l10n.inboxTriageTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.inboxTriageTitle,
    compact: TfPanelCompact.bottomSheet,
    initialWidth: 420,
    minWidth: 360,
    maxWidth: 520,
    builder: (ctx) =>
        _SheetBody(taskId: task.id, initial: task, triage: triage),
  );
}

class _SheetBody extends ConsumerWidget {
  const _SheetBody({
    required this.taskId,
    required this.initial,
    required this.triage,
  });

  final String taskId;
  final TaskRow initial;
  final InboxTriage triage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Follow the live row; fall back to the one opened with while it loads.
    final live = ref.watch(taskByIdProvider(taskId)).value ?? initial;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(TfSpacing.s5),
      child: TriagePanel(
        task: live,
        triage: triage,
        onDone: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
