/// The Tasks workspace in board mode (S-07 Board, C-28): one column per
/// status, a card per task.
///
/// The board shows what the list shows: same smart view, same filters, same
/// selection and bulk bar (the screen owns them and passes the rows in). A
/// drop reports where the card went; the board writes through
/// `TaskActions.moveOnBoard` (one guarded transaction with an Undo toast) and
/// holds no task data of its own, so a refused or failed move simply leaves
/// the card where it was.
///
/// Without a pointer: Alt plus the arrow keys move a focused card (the board
/// component handles them), screen readers get the same as custom actions,
/// and every card has a "Move to column" menu.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/selection/selection_controller.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../task_actions.dart';
import '../task_list_providers.dart';
import '../task_pickers.dart';
import '../tasks_providers.dart';
import 'board_model.dart';

/// Creates a task in a column; true when it was created.
typedef BoardAdd = Future<bool> Function(TaskStatus status, String title);

class TaskBoardView extends ConsumerStatefulWidget {
  const TaskBoardView({
    super.key,
    required this.open,
    required this.closed,
    required this.actions,
    required this.selection,
    required this.onAdd,
    this.visibleIds,
  });

  final List<TaskRow> open;
  final List<TaskRow> closed;
  final TaskActions actions;
  final SelectionController selection;
  final BoardAdd onAdd;

  /// Told, after each frame, which ids are on the board (the set Select all
  /// and Ctrl+A share).
  final ValueNotifier<List<String>>? visibleIds;

  @override
  ConsumerState<TaskBoardView> createState() => _TaskBoardViewState();
}

class _TaskBoardViewState extends ConsumerState<TaskBoardView> {
  List<BoardColumnData> _columns = const [];

  void _publish() {
    final notifier = widget.visibleIds;
    if (notifier == null) return;
    final ids = [
      for (final c in _columns)
        for (final t in c.tasks) t.id,
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final now = notifier.value;
      if (now.length != ids.length || !_same(now, ids)) notifier.value = ids;
    });
  }

  static bool _same(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _moved(String cardId, String toColumn, int index) {
    final l10n = context.l10n;
    final placement = placementFor(_columns, cardId, toColumn, index);
    if (placement == null) return;
    TaskRow? row;
    for (final c in _columns) {
      for (final t in c.tasks) {
        if (t.id == cardId) row = t;
      }
    }
    if (row == null) return;
    unawaited(
      widget.actions.moveOnBoard(
        row,
        status: placement.status,
        columnName: statusName(l10n, placement.status),
        afterId: placement.afterId,
        beforeId: placement.beforeId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    _columns = boardColumns(widget.open, widget.closed);
    _publish();
    final labels = TfKanbanLabels(
      boardLabel: l10n.kanbanBoardLabel,
      moveToPreviousColumn: l10n.kanbanMovePrevious,
      moveToNextColumn: l10n.kanbanMoveNext,
      moveUp: l10n.kanbanMoveUp,
      moveDown: l10n.kanbanMoveDown,
      dropHere: l10n.kanbanDropHere,
    );
    return TfKanbanBoard(
      labels: labels,
      onCardMoved: _moved,
      columns: [
        for (final c in _columns)
          TfKanbanColumn(
            id: columnIdOf(c.status),
            title: statusName(l10n, c.status),
            countText: '${c.tasks.length}',
            emptyText:
                c.isClosed ? l10n.kanbanEmptyClosed : l10n.kanbanEmptyOpen,
            footer: c.isClosed
                ? null
                : _ColumnAdd(
                    key: ValueKey('board-add-${c.status.dbValue}'),
                    columnName: statusName(l10n, c.status),
                    onAdd: (title) => widget.onAdd(c.status, title),
                  ),
            cards: [
              for (final t in c.tasks)
                TfKanbanCard(
                  id: t.id,
                  semanticLabel: l10n.kanbanCardLabel(
                    t.title,
                    statusName(l10n, c.status),
                  ),
                  child: _BoardCard(
                    key: ValueKey('board-card-${t.id}'),
                    task: t,
                    columns: _columns,
                    view: widget,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// The foot of a column: a button that turns into a one-line field.
class _ColumnAdd extends StatefulWidget {
  const _ColumnAdd({super.key, required this.columnName, required this.onAdd});

  final String columnName;
  final Future<bool> Function(String title) onAdd;

  @override
  State<_ColumnAdd> createState() => _ColumnAddState();
}

class _ColumnAddState extends State<_ColumnAdd> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _open = false;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _show() {
    setState(() => _open = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _hide() => setState(() {
        _open = false;
        _controller.clear();
      });

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (title.isEmpty || _busy) return;
    setState(() => _busy = true);
    final ok = await widget.onAdd(title);
    if (!mounted) return;
    if (ok) _controller.clear();
    setState(() => _busy = false);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!_open) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: IntrinsicWidth(
          child: TfButton.tertiary(
            label: l10n.kanbanAddTask,
            onPressed: _show,
          ),
        ),
      );
    }
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _hide,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfTextField(
            controller: _controller,
            focusNode: _focus,
            hintText: l10n.kanbanAddHint,
            semanticLabel: l10n.kanbanAddLabel(widget.columnName),
            textInputAction: TextInputAction.done,
            reserveErrorSpace: false,
            onSubmitted: (_) => unawaited(_submit()),
          ),
          const SizedBox(height: TfSpacing.s2),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IntrinsicWidth(
              child: TfButton.tertiary(
                label: l10n.kanbanAddCancel,
                onPressed: _hide,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardCard extends ConsumerWidget {
  const _BoardCard({
    super.key,
    required this.task,
    required this.columns,
    required this.view,
  });

  final TaskRow task;
  final List<BoardColumnData> columns;
  final TaskBoardView view;

  void _open(BuildContext context) {
    final selection = view.selection;
    final visible = [
      for (final c in columns)
        for (final t in c.tasks) t.id,
    ];
    final gesture = selectionGestureFromKeyboard();
    if (selection.handleGesture(task.id, gesture, visible)) return;
    TaskDetailRoute(task.id).go(context);
  }

  List<TfMenuEntry> _entries(BuildContext context) {
    final l10n = context.l10n;
    return [
      TfMenuItem(
        label: l10n.tasklistActionOpen,
        onSelected: () => TaskDetailRoute(task.id).go(context),
      ),
      TfMenuItem(
        label: l10n.kanbanMoveToColumn,
        submenu: [
          for (final s in boardStatuses)
            TfMenuItem(
              label: statusName(l10n, s),
              checked: task.status == s,
              onSelected: task.status == s
                  ? null
                  : () => unawaited(
                        view.actions.moveOnBoard(
                          task,
                          status: s,
                          columnName: statusName(l10n, s),
                        ),
                      ),
            ),
        ],
      ),
      TfMenuItem(
        label: l10n.tasklistActionSelect,
        onSelected: () => view.selection.toggle(task.id),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final projects = ref.watch(taskListProjectsProvider);
    final tags = ref.watch(taskTagsByTaskProvider).value ?? const {};
    final progress = ref.watch(subtaskProgressProvider(task.id)).value;
    final locale = Localizations.localeOf(context).toString();
    final project = task.projectId == null ? null : projects[task.projectId];
    final closed = task.status.isClosed;
    final selection = view.selection;
    final visible = [
      for (final c in columns)
        for (final t in c.tasks) t.id,
    ];

    final due = DueLabel.of(
      due: task.dueDate,
      today: today,
      completedOn: closed ? today : null,
    );
    final dueText = switch (due.kind) {
      DueKind.none => null,
      DueKind.today => l10n.tasklistDueToday,
      DueKind.tomorrow => l10n.tasklistDueTomorrow,
      DueKind.inDays => l10n.tasklistDueInDays(due.days),
      DueKind.overdue => l10n.tasklistDueOverdue(due.days),
      _ => null,
    };
    final dueKind = switch (due.kind) {
      DueKind.none => TfDueKind.none,
      DueKind.inDays => TfDueKind.future,
      DueKind.tomorrow => TfDueKind.tomorrow,
      DueKind.today => TfDueKind.today,
      DueKind.overdue => TfDueKind.overdue,
      DueKind.completedOnTime => TfDueKind.completedOnTime,
      DueKind.completedLate => TfDueKind.completedLate,
    };
    final absolute = task.dueDate == null
        ? null
        : DateFormat.yMMMEd(locale).format(
            DateTime(
              task.dueDate!.year,
              task.dueDate!.month,
              task.dueDate!.day,
            ),
          );
    final taskTags = tags[task.id] ?? const <TagRow>[];

    final meta = <Widget>[
      if (project != null)
        Text(
          project.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall,
        ),
      if (dueText != null)
        TfDueLabel(kind: dueKind, text: dueText, absoluteText: absolute),
      if (task.priority != Priority.medium)
        TfPriorityIndicator(
          level: priorityLevel(task.priority),
          semanticLabel: l10n.priorityLabel(priorityName(l10n, task.priority)),
          label: priorityName(l10n, task.priority),
        ),
      if (progress != null && progress.total > 0)
        Semantics(
          label: l10n.tasklistSubtasksDone(progress.done, progress.total),
          excludeSemantics: true,
          child:
              Text('${progress.done}/${progress.total}', style: text.bodySmall),
        ),
    ];

    Widget faceFor(bool selected) => TfInteractive(
          onActivate: () => _open(context),
          onLongPress: tfIsTouchPlatform(context)
              ? () => selection.toggle(task.id)
              : null,
          expandHitArea: false,
          builder: (context, state) => DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? c.surfaceSubtle : c.surface,
              borderRadius: BorderRadius.circular(TfRadius.md),
              border: Border.all(
                color: selected ? c.primary : c.borderDivider,
                width: selected ? 2 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (selection.isActive)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: TfSpacing.s3,
                          ),
                          child: TfCheckboxBare(
                            value: selected,
                            onChanged: (_) => selection.handleGesture(
                              task.id,
                              SelectionGesture.toggle,
                              visible,
                            ),
                            semanticLabel: l10n.tasklistSelectLabel(task.title),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          task.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium!.copyWith(
                            decoration:
                                closed ? TextDecoration.lineThrough : null,
                            color: closed ? c.textMuted : c.textPrimary,
                          ),
                        ),
                      ),
                      Builder(
                        builder: (ctx) => TfIconButton(
                          icon: TfIcons.more,
                          semanticLabel: l10n.kanbanCardMenu(task.title),
                          onPressed: () => showTfMenu(
                            ctx,
                            entries: _entries(ctx),
                            semanticLabel: l10n.tasklistRowMenu,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: TfSpacing.s2),
                    Wrap(
                      spacing: TfSpacing.s3,
                      runSpacing: TfSpacing.s2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: meta,
                    ),
                  ],
                  if (taskTags.isNotEmpty) ...[
                    const SizedBox(height: TfSpacing.s2),
                    Wrap(
                      spacing: TfSpacing.s2,
                      runSpacing: TfSpacing.s2,
                      children: [
                        for (final t in taskTags.take(3))
                          TfBadge.label(label: t.name),
                        if (taskTags.length > 3)
                          TfBadge.label(
                            label: '+${taskTags.length - 3}',
                            semanticLabel:
                                l10n.tasklistMoreTags(taskTags.length - 3),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );

    // `x` selects, like on a list row.
    return Focus(
      canRequestFocus: false,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.keyX &&
            !HardwareKeyboard.instance.isControlPressed &&
            !HardwareKeyboard.instance.isAltPressed) {
          selection.toggle(task.id);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: ListenableBuilder(
        listenable: selection,
        builder: (context, _) {
          final selected = selection.contains(task.id);
          return Semantics(selected: selected, child: faceFor(selected));
        },
      ),
    );
  }
}
