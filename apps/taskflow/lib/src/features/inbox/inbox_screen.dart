/// The Inbox (S-03): the unsorted pile and the place it gets triaged.
///
/// The list is `watchSmartView(SmartView.inbox)`, so the rule is the smart-view
/// rule (D1): open, not parked, no project, no category, and either undated or
/// captured in the last 24 hours. Triage writes go through `InboxTriage`
/// (`TaskActions.applyPatch`: one transaction, Undo), so a filed task simply
/// leaves the live query.
///
/// Wide (content at least [_twoPaneWidth]): list on the left, the triage panel
/// of the active task on the right. Narrow: the list alone; tapping a task
/// opens the same panel as a sheet; on touch, swipe right sends to Today and
/// swipe left to Someday. Bulk triage reuses the Tasks list's selection and
/// bulk bar.
///
/// Keyboard (a row has focus, never while typing): j/k or arrows move, x
/// selects, c completes (Space too, from the row), t today, m tomorrow, d pick a date, p
/// project, 1-5 priority, s someday, Delete deletes, Enter or o opens the
/// triage panel. After a row leaves, focus lands on the next one.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/shortcuts/shortcut_registry.dart';
import '../../core/errors/error_boundary.dart';
import '../../core/selection/selection_controller.dart';
import '../../core/feedback/write_failed.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import '../capture/capture_launcher.dart';
import '../tasks/bulk/bulk_actions.dart';
import '../tasks/bulk/bulk_bar.dart';
import '../tasks/inline_add.dart';
import '../tasks/task_actions.dart';
import '../tasks/task_list_model.dart';
import '../tasks/task_list_view.dart';
import '../tasks/tasks_providers.dart';
import '../today/today_providers.dart';
import 'inbox_providers.dart';
import 'inbox_triage.dart';
import 'triage_panel.dart';

const String _selectionScope = 'inbox';

/// Content width from which the triage panel sits beside the list.
const double _twoPaneWidth = 860;
const double _panelWidth = 380;
const double _maxListWidth = 1040;

class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  late final TaskActions _actions = TaskActions(() => context, ref);
  late final InboxTriage _triage = InboxTriage(ref, _actions);
  final ValueNotifier<Map<String, bool>> _pending = ValueNotifier({});
  final ValueNotifier<List<String>> _visible = ValueNotifier(const []);
  final ValueNotifier<String?> _active = ValueNotifier(null);
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _newestFirst = true;
  List<TaskRow> _rows = const [];
  bool _twoPane = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    _pending.dispose();
    _visible.dispose();
    _active.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  Future<bool> _add(String title) async {
    final repo = ref.read(taskRepositoryProvider);
    return runWrite(
      context,
      ref,
      where: 'inbox.create',
      message: context.l10n.tasklistAddFailed,
      write: () async {
        await repo.create(title: title);
      },
    );
  }

  /// Rows in display order: newest or oldest capture first.
  List<TaskRow> _ordered(List<TaskRow> rows) {
    final keyed = [for (final r in rows) (r, taskCreatedAt(r))];
    keyed.sort((a, b) {
      final c = a.$2.compareTo(b.$2);
      final byAge = _newestFirst ? -c : c;
      if (byAge != 0) return byAge;
      final byId = a.$1.id.compareTo(b.$1.id); // UUIDv7 ids sort by time
      return _newestFirst ? -byId : byId;
    });
    return [for (final k in keyed) k.$1];
  }

  /// The row after [id] in display order (else the one before), or null.
  String? _neighbour(String id) {
    final ordered = _ordered(_rows);
    final i = ordered.indexWhere((r) => r.id == id);
    if (i < 0) return null;
    final j = i + 1 < ordered.length ? i + 1 : i - 1;
    return j < 0 ? null : ordered[j].id;
  }

  Set<String> _targets(TaskRow row, SelectionController selection) {
    if (!selection.isActive || !selection.contains(row.id)) return {row.id};
    final listed = {for (final r in _rows) r.id};
    return selection.selected.where(listed.contains).toSet();
  }

  KeyEventResult _onRowKey(
    TaskRow row,
    KeyEvent event,
    BuildContext rowContext,
    SelectionController selection,
  ) {
    final k = event.logicalKey;
    final ids = _targets(row, selection);
    Future<void> after(Future<bool> done) async {
      if (await done && selection.isActive) selection.clear();
    }

    if (AppShortcutRegistry.inboxToday.usesKey(k)) {
      after(_triage.dueToday(ids));
    } else if (AppShortcutRegistry.inboxTomorrow.usesKey(k)) {
      after(_triage.dueTomorrow(ids));
    } else if (AppShortcutRegistry.inboxDate.usesKey(k)) {
      after(_triage.pickDue(rowContext, ids, current: row.dueDate));
    } else if (AppShortcutRegistry.inboxProject.usesKey(k)) {
      after(_triage.pickProjectFor(rowContext, ids, current: row.projectId));
    } else if (AppShortcutRegistry.inboxSomeday.usesKey(k)) {
      after(_triage.someday(ids));
    } else if (AppShortcutRegistry.inboxComplete.usesKey(k)) {
      after(_triage.complete(ids));
    } else if (AppShortcutRegistry.inboxOpen.usesKey(k)) {
      TaskDetailRoute(row.id).go(rowContext);
    } else if (AppShortcutRegistry.inboxSort.usesKey(k)) {
      _active.value = row.id;
      if (!_twoPane) {
        showTriageSheet(context, task: row, triage: _triage);
      }
    } else {
      final p = _priorityOf(k);
      if (p == null) return KeyEventResult.ignored;
      after(_triage.setPriority(ids, p));
    }
    return KeyEventResult.handled;
  }

  Priority? _priorityOf(LogicalKeyboardKey k) {
    if (!AppShortcutRegistry.inboxPriority.usesKey(k)) return null;
    if (k == LogicalKeyboardKey.digit1) return Priority.veryHigh;
    if (k == LogicalKeyboardKey.digit2) return Priority.high;
    if (k == LogicalKeyboardKey.digit3) return Priority.medium;
    if (k == LogicalKeyboardKey.digit4) return Priority.low;
    if (k == LogicalKeyboardKey.digit5) return Priority.veryLow;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = _query;
    final tasks = ref.watch(
      smartViewTasksProvider(
        SmartView.inbox,
        filter: query.isEmpty ? TaskFilter.none : TaskFilter(text: query),
      ),
    );
    final selection = ref.watch(selectionControllerProvider(_selectionScope));
    final touch = tfIsTouchPlatform(context);

    return LayoutBuilder(
      builder: (context, box) {
        final twoPane = box.maxWidth >= _twoPaneWidth;
        _twoPane = twoPane;
        final narrow = box.maxWidth < 600;
        final gutter = narrow ? TfSpacing.s5 : TfSpacing.s6;
        return ListenableBuilder(
          listenable: selection,
          builder: (context, _) {
            final selecting = selection.isActive;
            final contextualTop = selecting && (narrow || touch);
            final rows = tasks.value;
            if (rows != null) {
              _rows = rows;
              final ids = {for (final r in rows) r.id};
              if (selecting && !selection.selected.every(ids.contains)) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => selection.prune(ids),
                );
              }
            }
            final ops = BulkOps(
              ref: ref,
              actions: _actions,
              selected: () {
                final listed = {for (final r in _rows) r.id};
                return selection.selected.where(listed.contains).toSet();
              },
              clear: selection.clear,
            );
            final bar = ValueListenableBuilder<List<String>>(
              valueListenable: _visible,
              builder: (context, visibleIds, _) => BulkBar(
                count: selection.count,
                visibleCount: visibleIds.length,
                buttons: ops.buttons(context),
                onClear: selection.clear,
                onSelectAll: () => selection.selectAll(_visible.value),
                onInvert: () => selection.invert(_visible.value),
                compact: narrow || touch,
              ),
            );

            final bottomInset =
                narrow && touch ? androidFabSize + TfSpacing.s7 : TfSpacing.s7;

            Widget list(List<TaskRow> ordered, Widget? empty) => TaskListView(
                  key: const ValueKey('inbox-list'),
                  sections: ordered.isEmpty
                      ? const []
                      : [
                          TaskSection(
                            key: 'inbox',
                            by: TaskGroupBy.none,
                            tasks: ordered,
                          ),
                        ],
                  header: _header(context, rows?.length),
                  empty: empty,
                  actions: _actions,
                  selection: selection,
                  visibleIds: _visible,
                  scroll: _scroll,
                  sort: const TaskSort(TaskSortField.updatedAt),
                  pending: _pending,
                  activeId: _active,
                  onOpenRow: (row) {
                    _active.value = row.id;
                    if (!twoPane) {
                      showTriageSheet(context, task: row, triage: _triage);
                    }
                  },
                  onRowKey: (row, event, rowContext) =>
                      _onRowKey(row, event, rowContext, selection),
                  startSwipeFor: (row) => TfSwipeAction(
                    label: l10n.inboxDueToday,
                    icon: TfIcons.dueDate,
                    onTriggered: () => _triage.dueToday({row.id}),
                  ),
                  endSwipeFor: (row) => TfSwipeAction(
                    label: l10n.inboxSomeday,
                    icon: TfIcons.someday,
                    tone: TfSwipeTone.info,
                    onTriggered: () => _triage.someday({row.id}),
                  ),
                  rowMenuExtras: (row) => [
                    TfMenuItem(
                      label: l10n.inboxAssignProject,
                      onSelected: () => _triage.pickProjectFor(
                        context,
                        {row.id},
                        current: row.projectId,
                      ),
                    ),
                    TfMenuItem(
                      label: l10n.inboxSomeday,
                      onSelected: () => _triage.someday({row.id}),
                    ),
                    const TfMenuDivider(),
                  ],
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    contextualTop ? TfSpacing.s4 : gutter,
                    gutter,
                    bottomInset,
                  ),
                );

            final listPane = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (contextualTop) bar,
                Expanded(
                  child: ErrorBoundary<List<TaskRow>>(
                    value: tasks,
                    reportAs: 'InboxList',
                    onRetry: () => ref.invalidate(smartViewTasksProvider),
                    loading: (context) => list(
                      const [],
                      TfSkeletonList(semanticLabel: l10n.commonLoading),
                    ),
                    data: (context, rows) => rows.isEmpty
                        ? list(const [], _empty(context))
                        : list(_ordered(rows), null),
                  ),
                ),
                if (selecting && !contextualTop) bar,
              ],
            );

            final body = twoPane
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: listPane),
                      _sidePanel(context, tasks.value),
                    ],
                  )
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxWidth: _maxListWidth),
                      child: listPane,
                    ),
                  );
            return PopScope(
              canPop: !selecting,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) selection.clear();
              },
              child: body,
            );
          },
        );
      },
    );
  }

  Widget _header(BuildContext context, int? shown) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final total = ref.watch(inboxCountProvider);
    final count = total ?? shown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A Wrap, not a Row: at 2x text the title and the count stack
        // instead of running off a narrow screen.
        Wrap(
          spacing: TfSpacing.s4,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.inboxTitle,
                style: text.headlineLarge,
              ),
            ),
            if (count != null)
              Text(
                l10n.inboxCount(count),
                key: const ValueKey('inbox-count'),
                style: text.bodyMedium?.copyWith(color: c.textSecondary),
              ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        Wrap(
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 220, maxWidth: 360),
              child: TfSearchField(
                key: const ValueKey('inbox-search'),
                controller: _search,
                hintText: l10n.inboxSearchHint,
                semanticLabel: l10n.inboxSearchLabel,
                clearLabel: l10n.inboxSearchClear,
                onChanged: _setQuery,
                onCleared: () => setState(() => _query = ''),
              ),
            ),
            ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: TfSegmentedControl<bool>(
                  key: const ValueKey('inbox-sort'),
                  semanticLabel: l10n.inboxSortLabel,
                  segments: [
                    TfSegment(value: true, label: l10n.inboxSortNewest),
                    TfSegment(value: false, label: l10n.inboxSortOldest),
                  ],
                  value: _newestFirst,
                  onChanged: (v) => setState(() => _newestFirst = v),
                )),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        InlineAdd(hint: l10n.inboxAddHint, onAdd: _add),
        const SizedBox(height: TfSpacing.s3),
      ],
    );
  }

  Widget _empty(BuildContext context) {
    final l10n = context.l10n;
    Widget wrap(Widget child) => Padding(
          padding: const EdgeInsets.symmetric(vertical: TfSpacing.s6),
          child: child,
        );
    if (_query.isNotEmpty) {
      final total = ref.watch(inboxCountProvider) ?? 0;
      return wrap(
        TfEmptyState.noResults(
          title: l10n.inboxNoResultsTitle,
          message: l10n.inboxNoResults,
          totalLabel: total > 0 ? l10n.inboxNoResultsTotal(total) : null,
          clearLabel: l10n.inboxSearchClear,
          onClear: () {
            _search.clear();
            setState(() => _query = '');
          },
        ),
      );
    }
    final hasAny = ref.watch(hasAnyTaskProvider);
    if (!hasAny.hasValue) {
      return TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 4);
    }
    if (!hasAny.requireValue) {
      return wrap(
        TfEmptyState.firstUse(
          title: l10n.inboxFirstTitle,
          message: l10n.inboxFirst,
          actionLabel: l10n.inboxFirstAction,
          onAction: () =>
              launchCapture(context, ref, asSheet: tfIsTouchPlatform(context)),
        ),
      );
    }
    return wrap(
      TfEmptyState.allDone(
        key: const ValueKey('inbox-zero'),
        title: l10n.inboxZeroTitle,
        message: l10n.inboxZero,
      ),
    );
  }

  Widget _sidePanel(BuildContext context, List<TaskRow>? rows) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final ordered = rows == null ? const <TaskRow>[] : _ordered(rows);
    return ValueListenableBuilder<String?>(
      valueListenable: _active,
      builder: (context, activeId, _) {
        // The task being sorted. Once a task is showing it STAYS the target:
        // a new capture, a re-sort or the task leaving the list must never
        // silently swap another task under the buttons. While none is chosen
        // the first is shown and pinned (after this frame).
        TaskRow? current;
        for (final r in ordered) {
          if (r.id == activeId) current = r;
        }
        if (activeId == null && ordered.isNotEmpty) {
          current = ordered.first;
          final pin = current.id;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _active.value == null) _active.value = pin;
          });
        }
        return Container(
          key: const ValueKey('triage-pane'),
          width: _panelWidth,
          decoration: BoxDecoration(
            color: c.surface,
            border:
                BorderDirectional(start: BorderSide(color: c.borderDivider)),
          ),
          child: current == null
              ? Padding(
                  padding: const EdgeInsets.all(TfSpacing.s6),
                  child: Text(
                    l10n.inboxTriageIdle,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: c.textSecondary),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(TfSpacing.s6),
                  child: TriagePanel(
                    key: ValueKey('triage-${current.id}'),
                    task: current,
                    triage: _triage,
                    showKeys: true,
                    // Sorted away by this panel: move on to the neighbour.
                    onDone: () => _active.value = _neighbour(current!.id),
                  ),
                ),
        );
      },
    );
  }
}
