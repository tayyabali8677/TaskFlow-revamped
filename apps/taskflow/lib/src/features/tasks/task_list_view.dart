/// The virtualised, grouped list of task rows with keyboard navigation,
/// selection, drag-reorder and the row menu (S-07, S-10).
///
/// Only rows near the viewport are built (slivers), so ten thousand tasks cost
/// what a screenful costs. Each row is one tab stop; arrows and j/k move
/// between rows, `x` selects, Space completes, Enter opens, Delete deletes,
/// Alt+Up/Down moves a task in manual order (the keyboard alternative to
/// dragging; the row menu has the same two actions for touch and mouse).
library;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/selection/selection_controller.dart';
import '../../core/shortcuts/shortcut_registry.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../projects/projects_providers.dart';
import 'task_actions.dart';
import 'task_list_model.dart';
import 'task_pickers.dart';
import 'tasks_providers.dart';
import 'task_list_providers.dart';

/// Estimated row heights, used only to jump the scroll position to a row that
/// is not built yet.
const double _comfortableRowEstimate = 64;
const double _compactRowEstimate = 36;

class TaskListView extends ConsumerStatefulWidget {
  const TaskListView({
    super.key,
    required this.sections,
    required this.actions,
    required this.selection,
    required this.scroll,
    required this.sort,
    required this.pending,
    this.density = TfDensity.comfortable,
    this.padding = EdgeInsets.zero,
    this.header,
    this.empty,
    this.visibleIds,
    this.trailingSlivers = const [],
    this.onOpenRow,
    this.onRowKey,
    this.activeId,
    this.startSwipeFor,
    this.endSwipeFor,
    this.rowMenuExtras,
  });

  /// Slivers after the last section: the occurrences of repeating tasks. They
  /// are not task rows, so they take no part in selection or reordering.
  final List<Widget> trailingSlivers;

  /// Replaces "open the task detail" when a row is clicked or tapped (the
  /// Inbox selects the row for triage instead). Selection gestures still win.
  final void Function(TaskRow row)? onOpenRow;

  /// Offered every key the list does not use itself while a row has focus
  /// (the Inbox's triage keys). Return [KeyEventResult.handled] to consume it.
  final KeyEventResult Function(
    TaskRow row,
    KeyEvent event,
    BuildContext rowContext,
  )? onRowKey;

  /// Set to the id of the row that has keyboard focus (or was opened).
  final ValueNotifier<String?>? activeId;

  /// Swipe actions of touch rows, replacing complete / more.
  final TfSwipeAction? Function(TaskRow row)? startSwipeFor;
  final TfSwipeAction? Function(TaskRow row)? endSwipeFor;

  /// Extra entries at the top of the row menu.
  final List<TfMenuEntry> Function(TaskRow row)? rowMenuExtras;

  /// Told, after each frame, which task ids are on screen (collapsed groups
  /// excluded): the one set Ctrl+A and the toolbar's Select all share.
  final ValueNotifier<List<String>>? visibleIds;

  final List<TaskSection> sections;
  final TaskActions actions;
  final SelectionController selection;
  final ScrollController scroll;
  final TaskSort sort;
  final TfDensity density;
  final EdgeInsets padding;

  /// Shown above the first section (inline add).
  final Widget? header;

  /// Shown under the header when there are no rows (empty or loading state).
  final Widget? empty;

  /// Optimistic completion state by task id.
  final ValueNotifier<Map<String, bool>> pending;

  @override
  ConsumerState<TaskListView> createState() => _TaskListViewState();
}

class _TaskListViewState extends ConsumerState<TaskListView> {
  final Map<String, FocusNode> _nodes = {};
  final Set<String> _collapsed = {};

  /// Row keys (`section/id`) of every visible row, in order.
  List<String> _order = [];
  Map<String, TaskRow> _rowOf = {};

  /// Ids of the visible rows, computed once per build (not per row).
  List<String> _visibleIds = const [];

  bool get _canReorder => widget.sort.field == TaskSortField.manual;

  /// Row keys (`section/id`) that were inserted by the latest update, with
  /// their position among the inserted rows (the stagger). Only these rows play
  /// the enter animation, and only on the update that inserted them: a row that
  /// is merely scrolled into view, or present on the first paint, never does
  /// (TOKENS 17.4).
  final Map<String, int> _entering = {};

  /// Rows that left the list in the latest update, kept for the length of
  /// their exit (collapse and fade) at the position they had. Per section key.
  final Map<String, List<_Ghost>> _ghosts = {};

  /// A single user action inserts or removes a few rows; more than this is a
  /// filter, sort or bulk change, which is not animated.
  static const int _maxAnimatedInserts = 8;
  static const int _maxAnimatedRemovals = 3;

  @override
  void didUpdateWidget(TaskListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entering.clear();
    _diff(oldWidget);
  }

  /// Works out which rows entered and which left between [old] and the current
  /// sections. Lists over [tfAnimatedListLimit] rows, a changed sort or
  /// grouping, the first load and reduced motion animate nothing.
  void _diff(TaskListView old) {
    final fresh = widget.sections;
    int count(List<TaskSection> list) =>
        list.fold<int>(0, (a, s) => a + s.tasks.length);
    final oldCount = count(old.sections);
    final newCount = count(fresh);
    if (TfMotion.of(context).reduced ||
        oldCount == 0 ||
        oldCount > tfAnimatedListLimit ||
        newCount > tfAnimatedListLimit ||
        old.sort != widget.sort ||
        old.density != widget.density ||
        old.sections.length != fresh.length ||
        old.sections.firstOrNull?.by != fresh.firstOrNull?.by) {
      _ghosts.clear();
      return;
    }
    final oldKeys = <String, ({String section, int index, TaskRow row})>{
      for (final s in old.sections)
        for (var i = 0; i < s.tasks.length; i++)
          '${s.key}/${s.tasks[i].id}': (
            section: s.key,
            index: i,
            row: s.tasks[i],
          ),
    };
    final newKeys = {
      for (final s in fresh)
        for (final t in s.tasks) '${s.key}/${t.id}',
    };
    final inserted = [
      for (final k in newKeys)
        if (!oldKeys.containsKey(k)) k
    ];
    final removed = [
      for (final e in oldKeys.entries)
        if (!newKeys.contains(e.key)) e,
    ];
    // A row that came back stops leaving.
    for (final list in _ghosts.values) {
      list.removeWhere((g) => newKeys.contains(g.key));
    }
    if (inserted.length <= _maxAnimatedInserts) {
      for (var i = 0; i < inserted.length; i++) {
        _entering[inserted[i]] = i;
      }
    }
    if (removed.length <= _maxAnimatedRemovals) {
      for (final e in removed) {
        (_ghosts[e.value.section] ??= []).add(
          _Ghost(key: e.key, index: e.value.index, row: e.value.row),
        );
      }
    }
  }

  void _ghostDone(String sectionKey, String key) {
    if (!mounted) return;
    setState(() {
      _ghosts[sectionKey]?.removeWhere((g) => g.key == key);
    });
  }

  @override
  void dispose() {
    for (final n in _nodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  FocusNode _node(String key) => _nodes.putIfAbsent(key, () {
        final node = FocusNode(debugLabel: 'row $key');
        node.addListener(() {
          if (node.hasPrimaryFocus) {
            widget.activeId?.value = key.substring(key.indexOf('/') + 1);
          }
        });
        return node;
      });

  void _rebuildOrder() {
    final previous = _order;
    _order = [];
    _rowOf = {};
    for (final s in widget.sections) {
      if (_collapsed.contains(s.key)) continue;
      for (final t in s.tasks) {
        final k = '${s.key}/${t.id}';
        _order.add(k);
        _rowOf[k] = t;
      }
    }
    _visibleIds = {for (final r in _rowOf.values) r.id}.toList();
    final live = _order.toSet();
    int? refocus;
    for (final k in _nodes.keys.toList()) {
      if (live.contains(k)) continue;
      final node = _nodes.remove(k);
      // The row that had keyboard focus left the list (completed, filed,
      // deleted): keyboard flow continues on the row that took its place.
      if (node != null && node.hasPrimaryFocus) {
        refocus = previous.indexOf(k);
      }
      node?.dispose();
    }
    if (refocus != null && _order.isNotEmpty) {
      final at = refocus;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _order.isNotEmpty) _focusIndex(at);
      });
    }
  }

  String? get _focusedKey {
    for (final e in _nodes.entries) {
      if (e.value.hasPrimaryFocus) return e.key;
    }
    return null;
  }

  void _focusIndex(int index) {
    if (_order.isEmpty) return;
    final i = index.clamp(0, _order.length - 1);
    final key = _order[i];
    final node = _node(key);
    if (node.context != null) {
      node.requestFocus();
      Scrollable.ensureVisible(
        node.context!,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: Duration.zero,
      );
      return;
    }
    final estimate = widget.density == TfDensity.compact
        ? _compactRowEstimate
        : _comfortableRowEstimate;
    final target = (i * estimate - 200).clamp(
      0.0,
      widget.scroll.hasClients ? widget.scroll.position.maxScrollExtent : 0.0,
    );
    if (widget.scroll.hasClients) widget.scroll.jumpTo(target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _node(key).requestFocus();
    });
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = _focusedKey;
    if (key == null) return KeyEventResult.ignored;
    final index = _order.indexOf(key);
    final row = _rowOf[key];
    if (index < 0 || row == null) return KeyEventResult.ignored;
    final kb = HardwareKeyboard.instance;
    final ctrl = kb.isControlPressed || kb.isMetaPressed;

    if (AppShortcutRegistry.listReorder.matches(event)) {
      _step(row, event.logicalKey == LogicalKeyboardKey.arrowUp ? -1 : 1);
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.listSelectAll.matches(event)) {
      widget.selection.selectAll(_visibleIds);
      return KeyEventResult.handled;
    }
    if (ctrl || kb.isAltPressed) return KeyEventResult.ignored;
    // Shift on a move key extends the selection to the row it lands on.
    final extend = AppShortcutRegistry.listExtend.matches(event);
    if (AppShortcutRegistry.listNext.matches(event, anyShift: true)) {
      if (extend) {
        widget.selection.selectRange(row.id, _visibleIds);
      }
      _focusIndex(index + 1);
      if (extend && index + 1 < _order.length) {
        widget.selection
            .selectRange(_rowOf[_order[index + 1]]!.id, _visibleIds);
      }
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.listPrevious.matches(event, anyShift: true)) {
      if (extend) {
        widget.selection.selectRange(row.id, _visibleIds);
      }
      _focusIndex(index - 1);
      if (extend && index > 0) {
        widget.selection
            .selectRange(_rowOf[_order[index - 1]]!.id, _visibleIds);
      }
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.listFirst.matches(event, anyShift: true)) {
      _focusIndex(0);
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.listLast.matches(event, anyShift: true)) {
      _focusIndex(_order.length - 1);
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.listToggle.matches(event, anyShift: true)) {
      widget.selection.toggle(row.id);
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.listDelete.matches(event, anyShift: true)) {
      final sel = widget.selection;
      // Only rows still in the list: a stale selection never reaches the
      // delete (the screen prunes it a frame later).
      final listed = {
        for (final s in widget.sections)
          for (final t in s.tasks) t.id,
      };
      final ids = sel.isActive && sel.contains(row.id)
          ? sel.selected.where(listed.contains).toSet()
          : {row.id};
      widget.actions.delete(ids).then((done) {
        if (done && sel.isActive) sel.clear();
      });
      return KeyEventResult.handled;
    }
    final rowContext = _node(key).context;
    if (rowContext == null) return KeyEventResult.ignored;
    return widget.onRowKey?.call(row, event, rowContext) ??
        KeyEventResult.ignored;
  }

  void _publishVisible() {
    final notifier = widget.visibleIds;
    if (notifier == null) return;
    final ids = _visibleIds;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !listEquals(notifier.value, ids)) notifier.value = ids;
    });
  }

  void _step(TaskRow row, int delta) {
    if (!_canReorder) return;
    for (final s in widget.sections) {
      final i = s.tasks.indexWhere((t) => t.id == row.id);
      if (i < 0) continue;
      final target = stepTarget(s.tasks, i, delta);
      if (target != null) widget.actions.reorder(row.id, target);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    _rebuildOrder();
    _publishVisible();
    final slivers = <Widget>[
      if (widget.header != null) SliverToBoxAdapter(child: widget.header),
      if (widget.empty != null) SliverToBoxAdapter(child: widget.empty),
    ];
    for (final section in widget.sections) {
      final grouped = section.by != TaskGroupBy.none;
      if (grouped) {
        slivers.add(
          SliverToBoxAdapter(
            child: _SectionHeader(
              section: section,
              collapsed: _collapsed.contains(section.key),
              onToggle: () => setState(() {
                if (!_collapsed.remove(section.key)) {
                  _collapsed.add(section.key);
                }
              }),
            ),
          ),
        );
      }
      if (_collapsed.contains(section.key)) continue;
      // Rows that just left stay in place, collapsing, at the index they had.
      final ghosts = [...?_ghosts[section.key]]
        ..sort((a, b) => a.index.compareTo(b.index));
      final slots = <Object>[]; // a task index (int) or a _Ghost
      {
        var t = 0;
        var g = 0;
        while (t < section.tasks.length || g < ghosts.length) {
          if (g < ghosts.length && ghosts[g].index <= slots.length) {
            slots.add(ghosts[g++]);
          } else if (t < section.tasks.length) {
            slots.add(t++);
          } else {
            slots.add(ghosts[g++]);
          }
        }
      }
      int taskIndexOf(int display) {
        var skipped = 0;
        for (var i = 0; i < display && i < slots.length; i++) {
          if (slots[i] is _Ghost) skipped++;
        }
        return display - skipped;
      }

      Widget rowAt(int display) {
        final slot = slots[display];
        if (slot is _Ghost) {
          return KeyedSubtree(
            key: ValueKey('ghost/${slot.key}'),
            child: ExcludeFocus(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: TfCollapseOut(
                    onDone: () => _ghostDone(section.key, slot.key),
                    child: _Row(
                      task: slot.row,
                      index: display,
                      section: section,
                      focusNode: null,
                      view: widget,
                      canReorder: false,
                      visibleIds: const [],
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        final i = slot as int;
        final task = section.tasks[i];
        final key = '${section.key}/${task.id}';
        return TfAppear(
          key: ValueKey(key),
          animate: _entering.containsKey(key),
          index: _entering[key] ?? 0,
          child: _Row(
            task: task,
            index: display,
            section: section,
            focusNode: _node(key),
            view: widget,
            canReorder: _canReorder,
            visibleIds: _visibleIds,
          ),
        );
      }

      if (_canReorder && !grouped || _canReorder && section.tasks.length > 1) {
        slivers.add(
          SliverReorderableList(
            itemCount: slots.length,
            itemBuilder: (_, i) => rowAt(i),
            onReorderItem: (from, to) {
              final f = taskIndexOf(from);
              final tIdx = taskIndexOf(to);
              if (slots[from] is _Ghost || f >= section.tasks.length) return;
              final target = reorderTarget(section.tasks, f, tIdx);
              if (target != null) {
                widget.actions.reorder(section.tasks[f].id, target);
              }
            },
          ),
        );
      } else {
        slivers.add(
          SliverList.builder(
            itemCount: slots.length,
            itemBuilder: (_, i) => rowAt(i),
          ),
        );
      }
    }
    slivers.addAll(widget.trailingSlivers);
    return TfDensityScope(
      density: widget.density,
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: _onKey,
        child: CustomScrollView(
          controller: widget.scroll,
          slivers: [
            SliverPadding(
              padding: widget.padding,
              sliver: SliverMainAxisGroup(slivers: slivers),
            ),
          ],
        ),
      ),
    );
  }
}

/// A row that left the list, shown collapsing for the length of its exit.
class _Ghost {
  const _Ghost({required this.key, required this.index, required this.row});

  final String key;
  final int index;
  final TaskRow row;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.section,
    required this.collapsed,
    required this.onToggle,
  });

  final TaskSection section;
  final bool collapsed;
  final VoidCallback onToggle;

  String _title(AppLocalizations l10n) {
    switch (section.by) {
      case TaskGroupBy.dueBucket:
        return switch (section.bucket!) {
          DueBucket.overdue => l10n.tasklistGroupOverdue,
          DueBucket.today => l10n.tasklistGroupToday,
          DueBucket.tomorrow => l10n.tasklistGroupTomorrow,
          DueBucket.thisWeek => l10n.tasklistGroupThisWeek,
          DueBucket.later => l10n.tasklistGroupLater,
          DueBucket.noDate => l10n.tasklistGroupNoDate,
        };
      case TaskGroupBy.priority:
        return priorityName(l10n, Priority.values[int.parse(section.id!)]);
      case TaskGroupBy.project:
        return section.name ?? l10n.tasklistNoProject;
      case TaskGroupBy.tag:
        return section.name ?? l10n.tasklistNoTag;
      case TaskGroupBy.none:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final title = _title(l10n);
    return Semantics(
      header: true,
      button: true,
      label: collapsed
          ? l10n.tasklistExpandGroup(title)
          : l10n.tasklistCollapseGroup(title),
      excludeSemantics: true,
      child: TfInteractive(
        onActivate: onToggle,
        builder: (context, state) => Container(
          color: c.surfaceSubtle,
          padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s3,
            vertical: TfSpacing.s3,
          ),
          margin: const EdgeInsets.only(top: TfSpacing.s3),
          child: Row(
            children: [
              Icon(
                collapsed ? TfIcons.chevronRight : TfIcons.expandMore,
                size: TfIcons.dense,
                color: c.textSecondary,
              ),
              const SizedBox(width: TfSpacing.s2),
              Flexible(
                child: Text(
                  title,
                  style: text.labelLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: TfSpacing.s3),
              Text('${section.tasks.length}', style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({
    required this.task,
    required this.index,
    required this.section,
    required this.focusNode,
    required this.view,
    required this.canReorder,
    required this.visibleIds,
  });

  final TaskRow task;
  final int index;
  final TaskSection section;
  final FocusNode? focusNode;
  final TaskListView view;
  final bool canReorder;
  final List<String> visibleIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final projects = ref.watch(taskListProjectsProvider);
    final tags = ref.watch(taskTagsByTaskProvider).value ?? const {};
    final progress = ref.watch(subtaskProgressProvider(task.id)).value;
    final touch = tfIsTouchPlatform(context);
    final locale = Localizations.localeOf(context).toString();
    final project = task.projectId == null ? null : projects[task.projectId];
    final selection = view.selection;
    final selecting = selection.isActive;
    final selected = selection.contains(task.id);

    return ValueListenableBuilder<Map<String, bool>>(
      valueListenable: view.pending,
      builder: (context, pendingMap, _) {
        final completed = pendingMap[task.id] ?? task.status.isClosed;
        final due = DueLabel.of(
          due: task.dueDate,
          today: today,
          completedOn: completed ? today : null,
        );
        final dueText = switch (due.kind) {
          DueKind.none => null,
          DueKind.today => l10n.tasklistDueToday,
          DueKind.tomorrow => l10n.tasklistDueTomorrow,
          DueKind.inDays => l10n.tasklistDueInDays(due.days),
          DueKind.overdue => l10n.tasklistDueOverdue(due.days),
          _ => null,
        };
        final kind = switch (due.kind) {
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
        final estimate = task.estimateMinutes;
        final estimateText = estimate == null || estimate <= 0
            ? null
            : estimate % 60 == 0
                ? l10n.tasklistEstimateH(estimate ~/ 60)
                : estimate < 60
                    ? l10n.tasklistEstimateM(estimate)
                    : l10n.tasklistEstimateHM(estimate ~/ 60, estimate % 60);
        final taskTags = tags[task.id] ?? const <TagRow>[];

        void open() {
          final gesture = selectionGestureFromKeyboard();
          if (selection.handleGesture(task.id, gesture, visibleIds)) return;
          view.activeId?.value = task.id;
          final custom = view.onOpenRow;
          if (custom != null) {
            custom(task);
            return;
          }
          TaskDetailRoute(task.id).go(context);
        }

        Widget row = TfTaskRow(
          key: ValueKey('task-row-${task.id}'),
          title: task.title,
          completed: completed,
          completedLabel: l10n.tasklistCompleted,
          checkboxLabel: completed
              ? l10n.tasklistReopenLabel(task.title)
              : l10n.tasklistCompleteLabel(task.title),
          onToggleComplete: selecting ? null : (v) => _toggle(context, ref, v),
          onOpen: open,
          focusNode: focusNode,
          selected: selected,
          priority: task.priority == Priority.medium
              ? null
              : priorityLevel(task.priority),
          priorityLabel: l10n.priorityLabel(priorityName(l10n, task.priority)),
          dueKind: kind,
          dueText: dueText,
          dueAbsoluteText: absolute,
          projectName: project?.name,
          projectColor: TfPaletteColour.fromKey(project?.colour)?.color,
          tags: [
            for (final t in taskTags)
              TfTaskRowTag(t.name,
                  color: TfPaletteColour.fromKey(t.colour)?.color),
          ],
          tagsMoreLabel: l10n.tasklistMoreTags,
          subtaskDone: progress?.total == 0 ? null : progress?.done,
          subtaskTotal: progress?.total == 0 ? null : progress?.total,
          subtaskLabel: progress == null || progress.total == 0
              ? null
              : l10n.tasklistSubtasksDone(progress.done, progress.total),
          estimateText: estimateText,
          pinnedLabel: task.isPinned ? l10n.tasklistPinned : null,
          dragHandle: canReorder
              ? ReorderableDragStartListener(
                  index: index,
                  child: Semantics(
                    label: l10n.tasklistDragHandle(task.title),
                    child: Icon(
                      TfIcons.dragHandle,
                      size: TfIcons.dense,
                      color: TfColorSet.of(context).textMuted,
                    ),
                  ),
                )
              : null,
          actions: [
            TfTaskRowAction(
              icon: TfIcons.dueDate,
              label: l10n.tasklistActionDue,
              onPressed: () => _setDue(context, ref),
            ),
            TfTaskRowAction(
              icon: TfIcons.delete,
              label: l10n.tasklistActionDelete,
              onPressed: () => view.actions.delete({task.id}),
            ),
          ],
          moreLabel: l10n.tasklistMore,
          onMore: () => _menu(context, ref),
          onLongPress: touch ? () => selection.toggle(task.id) : null,
          startSwipe: touch && !selecting && view.startSwipeFor != null
              ? view.startSwipeFor!(task)
              : touch && !selecting
                  ? TfSwipeAction(
                      label: completed
                          ? l10n.tasklistActionReopen
                          : l10n.tasklistActionComplete,
                      icon: TfIcons.check,
                      onTriggered: () => _toggle(context, ref, !completed),
                    )
                  : null,
          endSwipe: touch && !selecting && view.endSwipeFor != null
              ? view.endSwipeFor!(task)
              : touch && !selecting
                  ? TfSwipeAction(
                      label: l10n.tasklistMore,
                      icon: TfIcons.more,
                      tone: TfSwipeTone.info,
                      onTriggered: () => _menu(context, ref),
                    )
                  : null,
        );

        if (selecting) {
          row = Row(
            children: [
              SizedBox(
                width:
                    touch ? TfTouchTarget.android : TfTouchTarget.desktop + 8,
                height: touch ? TfTouchTarget.android : TfTouchTarget.desktop,
                child: Center(
                  child: TfCheckboxBare(
                    value: selected,
                    onChanged: (_) => selection.handleGesture(
                      task.id,
                      SelectionGesture.toggle,
                      visibleIds,
                    ),
                    semanticLabel: l10n.tasklistSelectLabel(task.title),
                  ),
                ),
              ),
              Expanded(child: row),
            ],
          );
        }
        final box = DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: TfColorSet.of(context).borderDivider),
            ),
            color: selected ? TfColorSet.of(context).surfaceSubtle : null,
          ),
          child: row,
        );
        if (touch) return box;
        return TfContextMenuRegion(
          entries: _entries(context, ref),
          semanticLabel: l10n.tasklistRowMenu,
          sheetDismissLabel: l10n.commonClose,
          child: box,
        );
      },
    );
  }

  void _toggle(BuildContext context, WidgetRef ref, bool complete) {
    if (complete) tfLightHaptic(context);
    final map = {...view.pending.value, task.id: complete};
    view.pending.value = map;
    void clear() {
      final next = {...view.pending.value}..remove(task.id);
      view.pending.value = next;
    }

    view.actions.applyPatch(
      {task.id},
      TaskPatch(
        status:
            PatchValue(complete ? TaskStatus.completed : TaskStatus.notStarted),
      ),
      message: (l10n, n) =>
          complete ? l10n.tasklistCompletedToast : l10n.tasklistReopenedToast,
      revert: clear,
    ).whenComplete(clear);
  }

  Future<void> _setDue(BuildContext context, WidgetRef ref) async {
    final picked = await pickDueDate(
      context,
      today: ref.read(todayProvider),
      current: task.dueDate,
    );
    if (picked == null) return;
    await view.actions.applyPatch(
      {task.id},
      TaskPatch(dueDate: PatchValue(picked.date)),
      message: (l10n, n) => l10n.tasklistDueSet(n),
    );
  }

  void _menu(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    showTfMenu(
      context,
      entries: _entries(context, ref),
      semanticLabel: l10n.tasklistRowMenu,
    );
  }

  List<TfMenuEntry> _entries(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final actions = view.actions;
    final completed = task.status.isClosed;
    final sectionTasks = section.tasks;
    final at = sectionTasks.indexWhere((t) => t.id == task.id);
    final up = canReorder ? stepTarget(sectionTasks, at, -1) : null;
    final down = canReorder ? stepTarget(sectionTasks, at, 1) : null;
    return [
      ...?view.rowMenuExtras?.call(task),
      TfMenuItem(
        label: l10n.tasklistActionOpen,
        onSelected: () => TaskDetailRoute(task.id).go(context),
      ),
      TfMenuItem(
        label:
            completed ? l10n.tasklistActionReopen : l10n.tasklistActionComplete,
        onSelected: () => _toggle(context, ref, !completed),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.tasklistActionDue,
        onSelected: () => _setDue(context, ref),
      ),
      TfMenuItem(
        label: l10n.tasklistActionPriority,
        submenu: [
          for (final p in Priority.values)
            TfMenuItem(
              label: priorityName(l10n, p),
              checked: task.priority == p,
              onSelected: () => actions.applyPatch(
                {task.id},
                TaskPatch(priority: PatchValue(p)),
                message: (l10n, n) => l10n.tasklistPrioritySet(n),
              ),
            ),
        ],
      ),
      TfMenuItem(
        label: l10n.tasklistActionProject,
        onSelected: () async {
          final projects = await ref.read(projectsAllProvider.future);
          if (!context.mounted) return;
          final picked = await pickProject(
            context,
            projects: projects,
            current: task.projectId,
          );
          if (picked == null) return;
          await actions.applyPatch(
            {task.id},
            TaskPatch(projectId: PatchValue(picked.id)),
            message: (l10n, n) => l10n.tasklistProjectSet(n),
          );
        },
      ),
      TfMenuItem(
        label: l10n.tasklistActionTag,
        onSelected: () async {
          final tags = await ref.read(taskListTagsProvider.future);
          if (!context.mounted) return;
          final id = await pickTag(context, tags: tags);
          if (id == null) return;
          await actions.changeTag({task.id}, id, add: true);
        },
      ),
      TfMenuItem(
        label:
            task.isPinned ? l10n.tasklistActionUnpin : l10n.tasklistActionPin,
        onSelected: () => actions.applyPatch(
          {task.id},
          TaskPatch(isPinned: PatchValue(!task.isPinned)),
          message: (l10n, n) =>
              task.isPinned ? l10n.tasklistUnpinned : l10n.tasklistPinnedToast,
        ),
      ),
      TfMenuItem(
        label: task.isSomeday
            ? l10n.tasklistActionUnSomeday
            : l10n.tasklistActionSomeday,
        onSelected: () => actions.applyPatch(
          {task.id},
          TaskPatch(isSomeday: PatchValue(!task.isSomeday)),
          message: (l10n, n) => task.isSomeday
              ? l10n.tasklistSomedayCleared(n)
              : l10n.tasklistSomedaySet(n),
        ),
      ),
      TfMenuItem(
        label: l10n.tasklistActionDuplicate,
        onSelected: () => actions.duplicate(task.id),
      ),
      if (canReorder) ...[
        const TfMenuDivider(),
        TfMenuItem(
          label: l10n.tasklistActionMoveUp,
          onSelected: up == null ? null : () => actions.reorder(task.id, up),
          disabledReason: l10n.tasklistMoveUnavailable,
        ),
        TfMenuItem(
          label: l10n.tasklistActionMoveDown,
          onSelected:
              down == null ? null : () => actions.reorder(task.id, down),
          disabledReason: l10n.tasklistMoveUnavailable,
        ),
      ],
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.tasklistActionSelect,
        onSelected: () => view.selection.toggle(task.id),
      ),
      TfMenuItem(
        label: l10n.tasklistActionDelete,
        destructive: true,
        onSelected: () => actions.delete({task.id}),
      ),
    ];
  }
}
