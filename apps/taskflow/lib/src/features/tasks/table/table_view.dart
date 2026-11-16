/// The Tasks workspace in table mode (S-07 Table, C-27): a spreadsheet of the
/// same filtered rows the list shows.
///
/// Same smart view, filters, selection and bulk bar as the list (the screen
/// owns them). The table adds a header sort and resizable columns that are
/// remembered per device, a frozen first column, and inline editing of the
/// status, priority, due and estimate cells. Every edit goes through
/// `TaskActions.applyPatch` (one transaction, Undo toast, precise failure
/// report), exactly like the list's row menu.
///
/// Keyboard: the table is one tab stop. Arrows move the cell, Space selects
/// the row, Enter edits the cell (on the title it opens the task), on a header
/// Enter sorts and Ctrl plus Left or Right resizes.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/shortcuts/shortcut_registry.dart';
import '../../../core/selection/selection_controller.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../task_actions.dart';
import '../task_display.dart';
import '../task_list_providers.dart';
import '../task_pickers.dart';
import '../tasks_providers.dart';
import 'table_model.dart';
import 'table_prefs.dart';

String columnLabel(AppLocalizations l10n, TableColumn c) => switch (c) {
      TableColumn.title => l10n.tasktableColTask,
      TableColumn.project => l10n.tasktableColProject,
      TableColumn.tags => l10n.tasktableColTags,
      TableColumn.priority => l10n.tasktableColPriority,
      TableColumn.due => l10n.tasktableColDue,
      TableColumn.estimate => l10n.tasktableColEstimate,
      TableColumn.status => l10n.tasktableColStatus,
      TableColumn.subtasks => l10n.tasktableColSubtasks,
    };

class TaskTableView extends ConsumerStatefulWidget {
  const TaskTableView({
    super.key,
    required this.rows,
    required this.prefs,
    required this.actions,
    required this.selection,
    this.visibleIds,
  });

  /// Rows in the list's order; the header sort is applied here.
  final List<TaskRow> rows;
  final TablePrefs prefs;
  final TaskActions actions;
  final SelectionController selection;

  /// Told, after each frame, which ids are shown (what Select all selects).
  final ValueNotifier<List<String>>? visibleIds;

  @override
  ConsumerState<TaskTableView> createState() => _TaskTableViewState();
}

class _TaskTableViewState extends ConsumerState<TaskTableView> {
  String? _editingRow;
  TableColumn? _editingColumn;
  List<TaskRow> _sorted = const [];

  void _stopEditing() {
    if (_editingRow == null) return;
    setState(() {
      _editingRow = null;
      _editingColumn = null;
    });
  }

  void _publish() {
    final notifier = widget.visibleIds;
    if (notifier == null) return;
    final ids = [for (final r in _sorted) r.id];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final now = notifier.value;
      var same = now.length == ids.length;
      for (var i = 0; same && i < ids.length; i++) {
        same = now[i] == ids[i];
      }
      if (!same) notifier.value = ids;
    });
  }

  void _activate(String rowId, String columnId) {
    final column = TableColumn.fromId(columnId);
    if (column == null) return;
    if (column == TableColumn.title) {
      TaskDetailRoute(rowId).go(context);
      return;
    }
    if (column == TableColumn.tags || column == TableColumn.subtasks) {
      return;
    }
    if (column == TableColumn.project) {
      TaskDetailRoute(rowId).go(context);
      return;
    }
    setState(() {
      _editingRow = rowId;
      _editingColumn = column;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final projects = ref.watch(taskListProjectsProvider);
    final names = {for (final p in projects.values) p.id: p.name};
    _sorted = sortTableRows(
      widget.rows,
      widget.prefs.sort,
      projectNames: names,
    );
    _publish();
    // The row being edited may have left the list (completed elsewhere).
    if (_editingRow != null && !_sorted.any((r) => r.id == _editingRow)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _stopEditing();
      });
    }
    final rows = _sorted;
    final sort = widget.prefs.sort;
    final columns = [
      for (final c in TableColumn.values)
        TfTableColumn(
          id: c.id,
          label: columnLabel(l10n, c),
          width: tableWidthOf(c, widget.prefs.widths),
          minWidth: c.minWidth,
          sortable: c.sortable,
          numeric: c.numeric,
        ),
    ];
    final labels = TfDataTableLabels(
      tableLabel: l10n.tasktableLabel,
      selectAll: l10n.tasktableSelectAll,
      selectRow: (title) => l10n.tasklistSelectLabel(title),
      headerLabel: (column, direction) => switch (direction) {
        TfSortDirection.ascending => l10n.tasktableHeaderAsc(column),
        TfSortDirection.descending => l10n.tasktableHeaderDesc(column),
        TfSortDirection.none => column,
      },
      widenColumn: l10n.tasktableWiden,
      narrowColumn: l10n.tasktableNarrow,
    );
    final prefsCtl = ref.read(tablePrefsProvider.notifier);
    final selection = widget.selection;

    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) => TfDataTable(
        key: const ValueKey('task-table'),
        columns: columns,
        rowCount: rows.length,
        rowId: (i) => rows[i].id,
        rowLabel: (i) => rows[i].title,
        labels: labels,
        sortColumnId: sort.isNone ? null : sort.column!.id,
        sortDirection: sort.direction,
        onSort: (id) {
          final c = TableColumn.fromId(id);
          if (c != null) prefsCtl.clickHeader(c);
        },
        onColumnResized: (id, width) {
          final c = TableColumn.fromId(id);
          if (c != null) prefsCtl.setWidth(c, width);
        },
        selectedRowIds: selection.selected,
        onRowSelectionChanged: (id, on) {
          if (on != selection.contains(id)) selection.toggle(id);
        },
        onSelectAll: (all) {
          if (all) {
            selection.selectAll([for (final r in rows) r.id]);
          } else {
            selection.clear();
          }
        },
        editingRowId: _editingRow,
        editingColumnId: _editingColumn?.id,
        onCellActivated: _activate,
        cellBuilder: (context, row, col, editing) => _Cell(
          key: ValueKey('cell-${rows[row].id}-${TableColumn.values[col].id}'),
          task: rows[row],
          column: TableColumn.values[col],
          projectName:
              rows[row].projectId == null ? null : names[rows[row].projectId],
          editing: editing,
          actions: widget.actions,
          onDone: _stopEditing,
        ),
      ),
    );
  }
}

class _Cell extends ConsumerWidget {
  const _Cell({
    super.key,
    required this.task,
    required this.column,
    required this.projectName,
    required this.editing,
    required this.actions,
    required this.onDone,
  });

  final TaskRow task;
  final TableColumn column;
  final String? projectName;
  final bool editing;
  final TaskActions actions;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final closed = task.status.isClosed;

    if (editing) {
      switch (column) {
        case TableColumn.status:
          return _MenuEditor(
            label: l10n.tasktableEditStatus(task.title),
            current: statusName(l10n, task.status),
            entries: [
              for (final s in TaskStatus.values)
                TfMenuItem(
                  label: statusName(l10n, s),
                  checked: task.status == s,
                  onSelected: () => unawaited(
                    actions.applyPatch(
                      {task.id},
                      TaskPatch(status: PatchValue(s)),
                      message: (l10n, n) => l10n.tasktableStatusSet(n),
                    ),
                  ),
                ),
            ],
            onDone: onDone,
          );
        case TableColumn.priority:
          return _MenuEditor(
            label: l10n.tasktableEditPriority(task.title),
            current: priorityName(l10n, task.priority),
            entries: [
              for (final p in Priority.values)
                TfMenuItem(
                  label: priorityName(l10n, p),
                  checked: task.priority == p,
                  onSelected: () => unawaited(
                    actions.applyPatch(
                      {task.id},
                      TaskPatch(priority: PatchValue(p)),
                      message: (l10n, n) => l10n.tasklistPrioritySet(n),
                    ),
                  ),
                ),
            ],
            onDone: onDone,
          );
        case TableColumn.due:
          return _DueEditor(task: task, actions: actions, onDone: onDone);
        case TableColumn.estimate:
          return _EstimateEditor(task: task, actions: actions, onDone: onDone);
        case TableColumn.title:
        case TableColumn.project:
        case TableColumn.tags:
        case TableColumn.subtasks:
          break;
      }
    }

    switch (column) {
      case TableColumn.title:
        return _PressLink(
          onOpen: () => TaskDetailRoute(task.id).go(context),
          child: TfStrikeSweep(
            struck: closed,
            color: c.textMuted,
            child: Text(
              task.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium!.copyWith(
                color: closed ? c.textMuted : c.textPrimary,
              ),
            ),
          ),
        );
      case TableColumn.project:
        return Text(
          projectName ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodyMedium,
        );
      case TableColumn.tags:
        final tags = ref.watch(taskTagsByTaskProvider).value?[task.id] ??
            const <TagRow>[];
        // A fixed-width cell: at large text the badges are wider than the
        // column, so they shrink to fit instead of overflowing (P3-T18).
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final t in tags.take(2)) ...[
                TfBadge.label(label: t.name),
                const SizedBox(width: TfSpacing.s2),
              ],
              if (tags.length > 2)
                TfBadge.label(
                  label: '+${tags.length - 2}',
                  semanticLabel: l10n.tasklistMoreTags(tags.length - 2),
                ),
            ],
          ),
        );
      case TableColumn.priority:
        return TfPriorityIndicator(
          level: priorityLevel(task.priority),
          semanticLabel: l10n.priorityLabel(priorityName(l10n, task.priority)),
          label: priorityName(l10n, task.priority),
        );
      case TableColumn.due:
        final due = dueDisplayOf(context, task, ref.watch(todayProvider));
        return due.text == null
            ? const SizedBox.shrink()
            : TfDueLabel(
                kind: due.kind,
                text: due.text,
                absoluteText: due.absolute,
              );
      case TableColumn.estimate:
        return Text(
          estimateText(l10n, task.estimateMinutes) ?? '',
          maxLines: 1,
          style: text.bodyMedium,
        );
      case TableColumn.status:
        return TfStatusIndicator(
          tone: statusTone(task.status),
          label: statusName(l10n, task.status),
          showGlyph: true,
        );
      case TableColumn.subtasks:
        final progress = ref.watch(subtaskProgressProvider(task.id)).value;
        if (progress == null || progress.total == 0) {
          return const SizedBox.shrink();
        }
        return Semantics(
          label: l10n.tasklistSubtasksDone(progress.done, progress.total),
          excludeSemantics: true,
          child:
              Text('${progress.done}/${progress.total}', style: text.bodySmall),
        );
    }
  }
}

/// A cell in edit mode that opens a menu at once and closes the edit when the
/// menu closes (choosing an entry runs its write first).
class _MenuEditor extends StatefulWidget {
  const _MenuEditor({
    required this.label,
    required this.current,
    required this.entries,
    required this.onDone,
  });

  final String label;
  final String current;
  final List<TfMenuEntry> entries;
  final VoidCallback onDone;

  @override
  State<_MenuEditor> createState() => _MenuEditorState();
}

class _MenuEditorState extends State<_MenuEditor> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showTfMenu(
        context,
        entries: widget.entries,
        semanticLabel: widget.label,
      );
      widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) => Text(
        widget.current,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium,
      );
}

class _DueEditor extends ConsumerStatefulWidget {
  const _DueEditor({
    required this.task,
    required this.actions,
    required this.onDone,
  });

  final TaskRow task;
  final TaskActions actions;
  final VoidCallback onDone;

  @override
  ConsumerState<_DueEditor> createState() => _DueEditorState();
}

class _DueEditorState extends ConsumerState<_DueEditor> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final picked = await pickDueDate(
        context,
        today: ref.read(todayProvider),
        current: widget.task.dueDate,
      );
      if (picked != null) {
        await widget.actions.applyPatch(
          {widget.task.id},
          TaskPatch(dueDate: PatchValue(picked.date)),
          message: (l10n, n) => l10n.tasklistDueSet(n),
        );
      }
      widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) {
    final due = dueDisplayOf(context, widget.task, ref.watch(todayProvider));
    return due.text == null
        ? const SizedBox.shrink()
        : TfDueLabel(
            kind: due.kind, text: due.text, absoluteText: due.absolute);
  }
}

/// The estimate cell as a one-line duration field: Enter or leaving commits,
/// Escape cancels. An empty box clears the estimate.
class _EstimateEditor extends StatefulWidget {
  const _EstimateEditor({
    required this.task,
    required this.actions,
    required this.onDone,
  });

  final TaskRow task;
  final TaskActions actions;
  final VoidCallback onDone;

  @override
  State<_EstimateEditor> createState() => _EstimateEditorState();
}

class _EstimateEditorState extends State<_EstimateEditor> {
  final FocusNode _focus = FocusNode();
  bool _finished = false;
  bool _hadFocus = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _hadFocus = true;
      } else if (_hadFocus) {
        // The field commits a valid entry as it loses focus; only what is
        // still open after that is dropped.
        WidgetsBinding.instance.addPostFrameCallback((_) => _cancel());
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _commit(int? minutes) {
    if (_finished) return;
    _finished = true;
    final value = minutes == null || minutes <= 0 ? null : minutes;
    if (value != widget.task.estimateMinutes) {
      unawaited(
        widget.actions.applyPatch(
          {widget.task.id},
          TaskPatch(estimateMinutes: PatchValue(value)),
          message: (l10n, n) => l10n.tasktableEstimateSet(n),
        ),
      );
    }
    widget.onDone();
  }

  void _cancel() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return CallbackShortcuts(
      bindings: {
        for (final a in AppShortcutRegistry.escape.activators) a: _cancel,
      },
      child: TfDurationField(
        value: widget.task.estimateMinutes,
        focusNode: _focus,
        onChanged: _commit,
        invalidMessage: l10n.tasktableEstimateInvalid,
        semanticLabel: l10n.tasktableEditEstimate(widget.task.title),
        hintText: l10n.tasktableEstimateHint,
        reserveErrorSpace: false,
      ),
    );
  }
}

/// A title that opens its task on a click at once. The table's cell listens
/// for a double click (to edit), and a tap recogniser under it would wait out
/// the double-click time first; a plain pointer listener does not, and a drag
/// (scrolling by touch) is told apart by distance.
class _PressLink extends StatefulWidget {
  const _PressLink({required this.onOpen, required this.child});

  final VoidCallback onOpen;
  final Widget child;

  @override
  State<_PressLink> createState() => _PressLinkState();
}

class _PressLinkState extends State<_PressLink> {
  Offset? _down;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      onTap: widget.onOpen,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _down = e.position,
          onPointerUp: (e) {
            final down = _down;
            _down = null;
            if (down != null && (e.position - down).distance < 8) {
              widget.onOpen();
            }
          },
          onPointerCancel: (_) => _down = null,
          child: widget.child,
        ),
      ),
    );
  }
}
