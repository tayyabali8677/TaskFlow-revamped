/// The Tasks workspace in list mode (S-07) with selection and bulk actions
/// (S-10).
///
/// Table, Board and Calendar modes arrive in P3; only List is shown. Every
/// write goes through [TaskActions]; the list itself is a live query, so a
/// change made anywhere (another screen, an import) appears here without a
/// refresh.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/selection/selection_controller.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../capture/capture_launcher.dart';
import '../recurrence/occurrence_model.dart';
import '../recurrence/occurrence_providers.dart';
import '../recurrence/occurrence_section.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import '../today/today_providers.dart';
import 'bulk/bulk_actions.dart';
import 'bulk/bulk_bar.dart';
import 'inline_add.dart';
import 'smart_view_tabs.dart';
import 'task_actions.dart';
import 'task_filters_bar.dart';
import 'task_list_model.dart';
import 'task_list_providers.dart';
import 'task_list_state.dart';
import 'task_list_view.dart';

const double _maxWidth = 1040;
const String _selectionScope = 'tasks';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  late final TaskActions _actions = TaskActions(() => context, ref);
  final ValueNotifier<Map<String, bool>> _pending = ValueNotifier({});

  /// Ids on screen now (collapsed groups excluded), reported by the list.
  final ValueNotifier<List<String>> _visible = ValueNotifier(const []);
  ScrollController? _scroll;
  String? _appliedLocation;
  List<TaskRow> _rows = const [];

  @override
  void dispose() {
    _scroll?.dispose();
    _pending.dispose();
    _visible.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    TasksRoute? route;
    try {
      route = TasksRoute.fromState(GoRouterState.of(context));
    } on Object {
      route = null; // not mounted under a router (a widget test)
    }
    if (route == null || route.location == _appliedLocation) return;
    _appliedLocation = route.location;
    final r = route;
    if (r.view == null && r.projectId == null && r.tagId == null) return;
    // After the frame: providers must not change while the tree builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (r.view != null) {
        ref.read(taskListPrefsProvider.notifier).setView(r.view!);
      }
      if (r.projectId != null || r.tagId != null) {
        ref.read(taskListFiltersProvider.notifier).update(
              (f) => f.copyWith(
                projectId: r.projectId ?? f.projectId,
                tagId: r.tagId ?? f.tagId,
              ),
            );
      }
    });
  }

  ScrollController _scrollFor(TaskListPrefs prefs) {
    var c = _scroll;
    if (c == null) {
      c = ScrollController(initialScrollOffset: prefs.scrollOffset);
      c.addListener(() {
        if (c!.hasClients) {
          ref.read(taskListPrefsProvider.notifier).saveScroll(c.offset);
        }
      });
      _scroll = c;
    }
    return c;
  }

  Future<bool> _add(String title, TaskListPrefs prefs) async {
    final repo = ref.read(taskRepositoryProvider);
    final filters = ref.read(taskListFiltersProvider);
    final ctx = newTaskContext(prefs.view, ref.read(todayProvider));
    var position = 0;
    if (prefs.sort.field == TaskSortField.manual) {
      final same = _rows.where((r) => r.projectId == filters.projectId);
      if (same.isNotEmpty) {
        position = same.map((r) => r.position).reduce((a, b) => a < b ? a : b) -
            Position.step;
      }
    }
    return runWrite(
      context,
      ref,
      where: 'tasks.create',
      message: context.l10n.tasklistAddFailed,
      write: () async {
        final row = await repo.create(
          title: title,
          projectId: filters.projectId,
          dueDate: ctx.dueDate,
          isSomeday: ctx.isSomeday,
          position: position,
        );
        if (filters.tagId != null) {
          await ref
              .read(taskTagRepositoryProvider)
              .add(taskId: row.id, tagId: filters.tagId!);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefsAsync = ref.watch(taskListPrefsProvider);
    return ErrorBoundary<TaskListPrefs>(
      value: prefsAsync,
      reportAs: 'TasksScreen',
      onRetry: () => ref.invalidate(taskListPrefsProvider),
      data: (context, prefs) => _content(context, prefs),
    );
  }

  Widget _content(BuildContext context, TaskListPrefs prefs) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 600;
    final touch = tfIsTouchPlatform(context);
    final gutter = narrow ? TfSpacing.s5 : TfSpacing.s6;
    final selection = ref.watch(selectionControllerProvider(_selectionScope));
    final tasks = ref.watch(taskListTasksProvider);
    // Tasks plus the occurrences each view shows (same function as the list).
    final counts = ref.watch(combinedCountsProvider);
    final occurrences = ref.watch(taskListOccurrencesProvider);
    final filters = ref.watch(taskListFiltersProvider);
    final today = ref.watch(todayProvider);
    final projects = ref.watch(taskListProjectsProvider);
    final tagsByTask = ref.watch(taskTagsByTaskProvider).value ?? const {};
    final scroll = _scrollFor(prefs);
    final bottomInset =
        narrow && touch ? androidFabSize + TfSpacing.s7 : TfSpacing.s7;

    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) {
        final selecting = selection.isActive;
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
          // Only rows that are still in the list: a selection made before a
          // filter change never reaches a bulk action.
          selected: () {
            final listed = {for (final r in _rows) r.id};
            return selection.selected.where(listed.contains).toSet();
          },
          clear: selection.clear,
        );
        // The list's own Ctrl+A uses the same set (collapsed groups excluded).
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
        final contextualTop = selecting && (narrow || touch);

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
                    l10n.tasklistTitle,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ),
                // The only in-app way to the list of repeating tasks.
                IntrinsicWidth(
                  child: TfButton.tertiary(
                    key: const ValueKey('tasks-repeating-link'),
                    label: l10n.recurrenceTitle,
                    onPressed: () => const RecurrenceRoute().go(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            SmartViewTabs(
              selected: prefs.view,
              counts: counts,
              onChanged: (v) {
                ref.read(taskListPrefsProvider.notifier).setView(v);
                selection.clear();
                if (scroll.hasClients) scroll.jumpTo(0);
              },
            ),
            const SizedBox(height: TfSpacing.s4),
            TaskFiltersBar(prefs: prefs),
            const SizedBox(height: TfSpacing.s3),
            InlineAdd(
              hint: _addHint(l10n, prefs.view),
              onAdd: (t) => _add(t, prefs),
            ),
            const SizedBox(height: TfSpacing.s3),
          ],
        );
        Widget list(List<TaskSection> sections, Widget? empty) => TaskListView(
              key: const ValueKey('task-list'),
              sections: sections,
              trailingSlivers: occurrenceSlivers(
                context,
                occurrences.value ?? OccurrenceList.none,
              ),
              header: header,
              empty: empty,
              actions: _actions,
              selection: selection,
              visibleIds: _visible,
              scroll: scroll,
              sort: prefs.sort,
              density: prefs.density,
              pending: _pending,
              padding: EdgeInsets.fromLTRB(
                gutter,
                contextualTop ? TfSpacing.s4 : gutter,
                gutter,
                bottomInset,
              ),
            );

        return PopScope(
          canPop: !selecting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) selection.clear();
          },
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (contextualTop) bar,
                  Expanded(
                    child: ErrorBoundary<List<TaskRow>>(
                      value: tasks,
                      reportAs: 'TasksList',
                      onRetry: () => ref.invalidate(taskListTasksProvider),
                      loading: (context) => list(
                          const [],
                          TfSkeletonList(
                            semanticLabel: l10n.commonLoading,
                          )),
                      data: (context, rows) => rows.isEmpty
                          ? !occurrences.hasValue && !occurrences.hasError
                              // Repeating tasks may still fill the list: never
                              // a false empty state while they load.
                              ? list(
                                  const [],
                                  TfSkeletonList(
                                    semanticLabel: l10n.commonLoading,
                                    rows: 4,
                                  ),
                                )
                              : (occurrences.value?.isEmpty ?? true)
                                  ? list(const [],
                                      _empty(context, prefs, filters, counts))
                                  : list(const [], null)
                          : list(
                              groupTasks(
                                rows,
                                prefs.groupBy,
                                today: today,
                                projectNames: {
                                  for (final p in projects.values) p.id: p.name,
                                },
                                tagsByTask: tagsByTask,
                              ),
                              null,
                            ),
                    ),
                  ),
                  if (selecting && !contextualTop) bar,
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _addHint(AppLocalizations l10n, SmartView view) => switch (view) {
        SmartView.today => l10n.tasklistAddHintToday,
        SmartView.upcoming => l10n.tasklistAddHintUpcoming,
        SmartView.anytime => l10n.tasklistAddHintAnytime,
        SmartView.someday => l10n.tasklistAddHintSomeday,
        SmartView.inbox => l10n.tasklistAddHintInbox,
        SmartView.all => l10n.tasklistAddHint,
      };

  /// The five empty kinds that apply to a list (03 section 4.2).
  Widget _empty(
    BuildContext context,
    TaskListPrefs prefs,
    TaskListFilters filters,
    Map<SmartView, int>? counts,
  ) {
    final l10n = context.l10n;
    final hasAny = ref.watch(hasAnyTaskProvider);
    final doneToday = ref.watch(completedTodayCountProvider).value ?? 0;
    Widget wrap(Widget child) => Padding(
          padding: const EdgeInsets.symmetric(vertical: TfSpacing.s6),
          child: child,
        );

    if (!filters.isEmpty) {
      final total = counts?[prefs.view] ?? 0;
      return wrap(
        TfEmptyState.noResults(
          title: l10n.tasklistEmptyNoResultsTitle,
          message: l10n.tasklistEmptyNoResults,
          totalLabel: total > 0 ? l10n.tasklistEmptyHidden(total) : null,
          clearLabel: l10n.tasklistFilterClearAll,
          onClear: () => ref.read(taskListFiltersProvider.notifier).clear(),
        ),
      );
    }
    if (!hasAny.hasValue) {
      return TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 4);
    }
    final hasSeries =
        ref.watch(recurrenceSeriesProvider).value?.isNotEmpty ?? false;
    if (!hasAny.requireValue && !hasSeries) {
      return wrap(
        TfEmptyState.firstUse(
          title: l10n.tasklistEmptyFirstTitle,
          message: l10n.tasklistEmptyFirst,
          actionLabel: l10n.tasklistEmptyFirstAction,
          onAction: () => launchCapture(
            context,
            ref,
            asSheet: tfIsTouchPlatform(context),
            projectId: filters.projectId,
          ),
        ),
      );
    }
    final (title, message) = switch (prefs.view) {
      SmartView.today when doneToday > 0 => (
          l10n.tasklistEmptyTodayDoneTitle,
          l10n.tasklistEmptyTodayDone,
        ),
      SmartView.today => (
          l10n.tasklistEmptyTodayTitle,
          l10n.tasklistEmptyToday,
        ),
      SmartView.inbox => (
          l10n.tasklistEmptyInboxTitle,
          l10n.tasklistEmptyInbox,
        ),
      SmartView.upcoming => (
          l10n.tasklistEmptyUpcomingTitle,
          l10n.tasklistEmptyUpcoming,
        ),
      SmartView.anytime => (
          l10n.tasklistEmptyAnytimeTitle,
          l10n.tasklistEmptyAnytime,
        ),
      SmartView.someday => (
          l10n.tasklistEmptySomedayTitle,
          l10n.tasklistEmptySomeday,
        ),
      SmartView.all => (l10n.tasklistEmptyAllTitle, l10n.tasklistEmptyAll),
    };
    return wrap(TfEmptyState.allDone(title: title, message: message));
  }
}
