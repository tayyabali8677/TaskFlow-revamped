/// The Tasks workspace (S-07): list, board and table modes over the same
/// filtered data, with selection and bulk actions (S-10).
///
/// The header (smart views, view switch, filters, inline add), the selection
/// and the bulk bar belong to the screen and are shared by every mode; a mode
/// only decides how the rows are drawn. Every write goes through
/// [TaskActions]; the data is a live query, so a change made anywhere
/// (another screen, an import) appears here without a refresh.
library;

import 'dart:math' as math;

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
import '../people/people_filter_row.dart';
import '../capture/capture_interpret.dart';
import '../recurrence/occurrence_model.dart';
import '../recurrence/occurrence_providers.dart';
import '../recurrence/occurrence_section.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import '../today/today_providers.dart';
import 'board/board_model.dart';
import 'board/board_providers.dart';
import 'board/board_view.dart';
import 'bulk/bulk_actions.dart';
import 'bulk/bulk_bar.dart';
import 'files/files_view.dart';
import 'form/form_providers.dart';
import 'gallery/gallery_view.dart';
import 'inline_add.dart';
import 'smart_view_tabs.dart';
import 'task_actions.dart';
import 'task_filters_bar.dart';
import 'task_list_model.dart';
import 'task_list_providers.dart';
import 'task_list_state.dart';
import 'table/table_prefs.dart';
import 'table/table_view.dart';
import 'mindmap/mindmap_panel.dart';
import 'timeline/gantt_panel.dart';
import 'task_list_view.dart';
import 'view_mode.dart';
import 'views/saved_views_sheet.dart';

const double _maxWidth = 1040;

/// Below this window width the table gives way to the list (03 section 6.2:
/// a separate card-list design, not a squeezed table).
const double _tableMinWidth = 1024;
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

  Future<bool> _add(
    String title,
    TaskListPrefs prefs, {
    TaskStatus status = TaskStatus.notStarted,
  }) async {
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
    // The same parser as quick capture. With no chips to confirm here, only
    // what is certain applies (a date, a priority, a project or tag that
    // exists, an estimate); a guess, a project that does not exist and a
    // repeat phrase stay in the title as typed. Nothing found, or nothing
    // left of the title: the text is the title, as before.
    // Names are read now, not from a value that may not have arrived yet.
    final List<ProjectRow> projects;
    final List<TagRow> tags;
    final loadedProjects = ref.read(formProjectsProvider).value;
    final loadedTags = ref.read(formTagsProvider).value;
    if (loadedProjects != null && loadedTags != null) {
      projects = loadedProjects;
      tags = loadedTags;
    } else {
      projects = await ref.read(formProjectsProvider.future);
      tags = await ref.read(formTagsProvider.future);
      if (!mounted) return false;
    }
    final result = TaskParser(clock: ref.read(clockProvider)).parse(
      title,
      projectNames: [
        for (final p in projects)
          if (p.status != ProjectStatus.archived.dbValue) p.name,
      ],
      knownTags: [for (final t in tags) t.name],
    );
    final interp = interpret(
      result,
      ChipDecisions.none.reject(result.tokensOf(TokenType.recurrence)),
    );
    if (interp.applied.isNotEmpty && interp.hasTitle) {
      final names = resolveNames(
        interp,
        projects: projects,
        tags: tags,
        fallbackProjectId: filters.projectId,
        baseTagIds: {if (filters.tagId != null) filters.tagId!},
      );
      final draft = TaskDraft(
        title: interp.title,
        status: status,
        projectId: names.projectId,
        priority: interp.priority ?? Priority.medium,
        dueDate: interp.due ?? ctx.dueDate,
        dueTimeMinute: interp.timeMinute,
        estimateMinutes: interp.estimateMinutes,
        category: interp.category,
        isSomeday: ctx.isSomeday && interp.due == null,
        tagIds: names.tagIds,
        pendingTags: names.pendingTags,
      );
      final coordinator = ref.read(taskSaveCoordinatorProvider);
      return runWrite(
        context,
        ref,
        where: 'tasks.create',
        message: context.l10n.tasklistAddFailed,
        write: () async {
          final saved = await coordinator.create(draft);
          if (position != 0) {
            await repo.update(saved.task.id, position: Value(position));
          }
        },
      );
    }
    return runWrite(
      context,
      ref,
      where: 'tasks.create',
      message: context.l10n.tasklistAddFailed,
      write: () async {
        final row = await repo.create(
          title: title,
          status: status,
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
    final mode = prefs.mode == TasksViewMode.table && width < _tableMinWidth
        ? TasksViewMode.list
        : prefs.mode;
    final touch = tfIsTouchPlatform(context);
    // A phone: one slim header, filters in a sheet, view and links in a menu.
    final compact = narrow && touch;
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
    // Kept loaded so the inline add can read the names the parser matches.
    ref
      ..watch(formProjectsProvider)
      ..watch(formTagsProvider);
    final scroll = _scrollFor(prefs);
    final bottomInset =
        narrow && touch ? androidFabSize + TfSpacing.s7 : TfSpacing.s7;

    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) {
        final selecting = selection.isActive;
        // The board also shows closed tasks; they can be selected too.
        final closedRows = mode == TasksViewMode.board
            ? ref.watch(boardClosedTasksProvider).value
            : null;
        final rows =
            tasks.value == null ? null : [...tasks.value!, ...?closedRows];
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
            if (compact)
              _CompactTitleRow(prefs: prefs, onModeChanged: selection.clear)
            else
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
                  Wrap(
                    spacing: TfSpacing.s2,
                    children: [
                      // The only in-app way to the list of repeating tasks.
                      IntrinsicWidth(
                        child: TfButton.tertiary(
                          key: const ValueKey('tasks-repeating-link'),
                          label: l10n.recurrenceTitle,
                          onPressed: () => const RecurrenceRoute().go(context),
                        ),
                      ),
                      IntrinsicWidth(
                        child: TfButton.tertiary(
                          key: const ValueKey('tasks-eisenhower-link'),
                          label: l10n.eisenLink,
                          onPressed: () => const EisenhowerRoute().go(context),
                        ),
                      ),
                      // Schedule, Logbook and Saved views: one more stop in
                      // the header, not three.
                      Builder(
                        builder: (anchor) => TfIconButton(
                          key: const ValueKey('tasks-more-desktop'),
                          icon: TfIcons.more,
                          semanticLabel: l10n.tasklistMoreMenu,
                          onPressed: () => showTfMenu(
                            context,
                            anchor: anchor,
                            semanticLabel: l10n.tasklistMoreMenu,
                            entries: [
                              TfMenuItem(
                                label: l10n.schedTitle,
                                icon: TfIcons.dueDate,
                                onSelected: () =>
                                    const ScheduleRoute().go(context),
                              ),
                              TfMenuItem(
                                label: l10n.logbookTitle,
                                icon: TfIcons.dueDone,
                                onSelected: () =>
                                    const LogbookRoute().go(context),
                              ),
                              TfMenuItem(
                                label: l10n.sviewTitle,
                                icon: TfIcons.filter,
                                onSelected: () => showSavedViewsSheet(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
            if (!compact) ...[
              const SizedBox(height: TfSpacing.s3),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: TfSegmentedControl<TasksViewMode>(
                    semanticLabel: l10n.viewmodeLabel,
                    value: prefs.mode,
                    onChanged: (m) {
                      ref.read(taskListPrefsProvider.notifier).setMode(m);
                      selection.clear();
                    },
                    segments: [
                      TfSegment(
                        value: TasksViewMode.list,
                        label: l10n.viewmodeList,
                      ),
                      TfSegment(
                        value: TasksViewMode.board,
                        label: l10n.viewmodeBoard,
                      ),
                      TfSegment(
                        value: TasksViewMode.table,
                        label: l10n.tasktableViewName,
                      ),
                      TfSegment(
                        value: TasksViewMode.gallery,
                        label: l10n.galleryViewName,
                      ),
                      TfSegment(
                        value: TasksViewMode.files,
                        label: l10n.tfilesViewName,
                      ),
                      TfSegment(
                        value: TasksViewMode.timeline,
                        label: l10n.ganttViewName,
                      ),
                      TfSegment(
                        value: TasksViewMode.mindmap,
                        label: l10n.mmapViewName,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (prefs.mode == TasksViewMode.table &&
                mode != TasksViewMode.table) ...[
              const SizedBox(height: TfSpacing.s3),
              Text(
                l10n.tasktableTooNarrow,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: TfSpacing.s4),
            TaskFiltersBar(prefs: prefs, compact: compact),
            const PeopleFilterRow(),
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

        Widget skeletonBoard() => LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding:
                    EdgeInsets.fromLTRB(gutter, gutter, gutter, bottomInset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    TfSkeletonList(
                      semanticLabel: l10n.commonLoading,
                      rows: 5,
                    ),
                  ],
                ),
              ),
            );

        Widget board(List<TaskRow> open, List<TaskRow> closed) => LayoutBuilder(
              builder: (context, box) {
                final empty = open.isEmpty && closed.isEmpty;
                final boardHeight = math.max(440.0, box.maxHeight - 120);
                return SingleChildScrollView(
                  key: const ValueKey('task-board-page'),
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    contextualTop ? TfSpacing.s4 : gutter,
                    gutter,
                    bottomInset,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      if (empty)
                        _empty(context, prefs, filters, counts)
                      else ...[
                        SizedBox(
                          height: boardHeight,
                          child: TaskBoardView(
                            key: const ValueKey('task-board'),
                            open: open,
                            closed: closed,
                            actions: _actions,
                            selection: selection,
                            visibleIds: _visible,
                            onAdd: (status, title) =>
                                _add(title, prefs, status: status),
                          ),
                        ),
                        const SizedBox(height: TfSpacing.s3),
                        Text(
                          l10n.kanbanClosedNote(boardClosedDays),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                );
              },
            );

        final closedAsync = ref.watch(boardClosedTasksProvider);
        final Widget boardBody = ErrorBoundary<List<TaskRow>>(
          value: tasks,
          reportAs: 'TasksBoard',
          onRetry: () => ref.invalidate(taskListTasksProvider),
          loading: (_) => skeletonBoard(),
          data: (context, open) => ErrorBoundary<List<TaskRow>>(
            value: closedAsync,
            reportAs: 'TasksBoardClosed',
            onRetry: () => ref.invalidate(boardClosedTasksProvider),
            loading: (_) => skeletonBoard(),
            data: (context, closed) => board(open, closed),
          ),
        );

        final tablePrefs =
            mode == TasksViewMode.table ? ref.watch(tablePrefsProvider) : null;
        Widget table(List<TaskRow> rows) => LayoutBuilder(
              builder: (context, box) {
                final prefsNow = tablePrefs?.value;
                if (prefsNow == null) return skeletonBoard();
                final tableHeight = math.max(360.0, box.maxHeight - 120);
                return SingleChildScrollView(
                  key: const ValueKey('task-table-page'),
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    contextualTop ? TfSpacing.s4 : gutter,
                    gutter,
                    bottomInset,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      if (rows.isEmpty)
                        _empty(context, prefs, filters, counts)
                      else ...[
                        SizedBox(
                          height: tableHeight,
                          child: TaskTableView(
                            rows: rows,
                            prefs: prefsNow,
                            actions: _actions,
                            selection: selection,
                            visibleIds: _visible,
                          ),
                        ),
                        const SizedBox(height: TfSpacing.s3),
                        Text(
                          l10n.tasktableCount(rows.length),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                );
              },
            );

        final Widget tableBody = ErrorBoundary<List<TaskRow>>(
          value: tasks,
          reportAs: 'TasksTable',
          onRetry: () => ref.invalidate(taskListTasksProvider),
          loading: (_) => skeletonBoard(),
          data: (context, rows) => table(rows),
        );

        final pagePadding = EdgeInsets.fromLTRB(
          gutter,
          contextualTop ? TfSpacing.s4 : gutter,
          gutter,
          bottomInset,
        );
        final Widget galleryBody = tasks.hasError && !tasks.hasValue
            // The header stays so the view can still be switched.
            ? SingleChildScrollView(
                key: const ValueKey('task-gallery-error'),
                padding: pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    ErrorBoundary<List<TaskRow>>(
                      value: tasks,
                      level: ErrorBoundaryLevel.component,
                      reportAs: 'TasksGallery',
                      onRetry: () => ref.invalidate(taskListTasksProvider),
                      data: (context, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              )
            : ErrorBoundary<List<TaskRow>>(
                value: tasks,
                reportAs: 'TasksGallery',
                onRetry: () => ref.invalidate(taskListTasksProvider),
                loading: (_) => skeletonBoard(),
                data: (context, rows) => TaskGalleryView(
                  rows: rows,
                  actions: _actions,
                  selection: selection,
                  visibleIds: _visible,
                  header: header,
                  empty: rows.isEmpty
                      ? _empty(context, prefs, filters, counts)
                      : null,
                  padding: pagePadding,
                ),
              );
        final Widget filesBody = TaskFilesView(
          header: header,
          padding: pagePadding,
        );

        Widget timeline(List<TaskRow> rows) => LayoutBuilder(
              builder: (context, box) {
                final height = math.max(560.0, box.maxHeight - 120);
                return SingleChildScrollView(
                  key: const ValueKey('task-timeline-page'),
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    contextualTop ? TfSpacing.s4 : gutter,
                    gutter,
                    bottomInset,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      if (rows.isEmpty)
                        _empty(context, prefs, filters, counts)
                      else
                        SizedBox(
                          height: height,
                          child: GanttPanel(
                            key: const ValueKey('task-timeline'),
                            tasks: rows,
                          ),
                        ),
                    ],
                  ),
                );
              },
            );

        final Widget timelineBody = ErrorBoundary<List<TaskRow>>(
          value: tasks,
          reportAs: 'TasksTimeline',
          onRetry: () => ref.invalidate(taskListTasksProvider),
          loading: (_) => skeletonBoard(),
          data: (context, rows) => timeline(rows),
        );

        Widget mindmap(List<TaskRow> rows) => LayoutBuilder(
              builder: (context, box) {
                final height = math.max(560.0, box.maxHeight - 120);
                return SingleChildScrollView(
                  key: const ValueKey('task-mindmap-page'),
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    contextualTop ? TfSpacing.s4 : gutter,
                    gutter,
                    bottomInset,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      if (rows.isEmpty)
                        _empty(context, prefs, filters, counts)
                      else
                        SizedBox(
                          height: height,
                          child: MindMapPanel(
                            key: const ValueKey('task-mindmap'),
                            tasks: rows,
                          ),
                        ),
                    ],
                  ),
                );
              },
            );

        final Widget mindmapBody = ErrorBoundary<List<TaskRow>>(
          value: tasks,
          reportAs: 'TasksMindMap',
          onRetry: () => ref.invalidate(taskListTasksProvider),
          loading: (_) => skeletonBoard(),
          data: (context, rows) => mindmap(rows),
        );

        return PopScope(
          canPop: !selecting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) selection.clear();
          },
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth:
                    mode == TasksViewMode.list ? _maxWidth : double.infinity,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (contextualTop) bar,
                  Expanded(
                    child: mode == TasksViewMode.board
                        ? boardBody
                        : mode == TasksViewMode.table
                            ? tableBody
                            : mode == TasksViewMode.gallery
                                ? galleryBody
                                : mode == TasksViewMode.files
                                    ? filesBody
                                    : mode == TasksViewMode.timeline
                                        ? timelineBody
                                        : mode == TasksViewMode.mindmap
                                            ? mindmapBody
                                            : ErrorBoundary<List<TaskRow>>(
                                                value: tasks,
                                                reportAs: 'TasksList',
                                                onRetry: () => ref.invalidate(
                                                    taskListTasksProvider),
                                                loading: (context) => list(
                                                    const [],
                                                    TfSkeletonList(
                                                      semanticLabel:
                                                          l10n.commonLoading,
                                                    )),
                                                data: (context, rows) => rows
                                                        .isEmpty
                                                    ? !occurrences.hasValue &&
                                                            !occurrences
                                                                .hasError
                                                        // Repeating tasks may still fill the list: never
                                                        // a false empty state while they load.
                                                        ? list(
                                                            const [],
                                                            TfSkeletonList(
                                                              semanticLabel: l10n
                                                                  .commonLoading,
                                                              rows: 4,
                                                            ),
                                                          )
                                                        : (occurrences.value
                                                                    ?.isEmpty ??
                                                                true)
                                                            ? list(
                                                                const [],
                                                                _empty(
                                                                    context,
                                                                    prefs,
                                                                    filters,
                                                                    counts))
                                                            : list(
                                                                const [], null)
                                                    : list(
                                                        groupTasks(
                                                          rows,
                                                          prefs.groupBy,
                                                          today: today,
                                                          projectNames: {
                                                            for (final p
                                                                in projects
                                                                    .values)
                                                              p.id: p.name,
                                                          },
                                                          tagsByTask:
                                                              tagsByTask,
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
          message: tfIsTouchPlatform(context)
              ? l10n.tasklistEmptyFirstTouch
              : l10n.tasklistEmptyFirst,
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

/// The phone's title row: the title, and one overflow menu holding what used
/// to be two link buttons and a seven-segment view switch (about 150px of
/// header the list had to scroll past).
class _CompactTitleRow extends ConsumerWidget {
  const _CompactTitleRow({required this.prefs, required this.onModeChanged});

  final TaskListPrefs prefs;
  final VoidCallback onModeChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final prefsCtl = ref.read(taskListPrefsProvider.notifier);

    String modeName(TasksViewMode m) => switch (m) {
          TasksViewMode.list => l10n.viewmodeList,
          TasksViewMode.board => l10n.viewmodeBoard,
          TasksViewMode.table => l10n.tasktableViewName,
          TasksViewMode.gallery => l10n.galleryViewName,
          TasksViewMode.files => l10n.tfilesViewName,
          TasksViewMode.timeline => l10n.ganttViewName,
          TasksViewMode.mindmap => l10n.mmapViewName,
        };

    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              l10n.tasklistTitle,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
        ),
        Builder(
          builder: (anchor) => TfIconButton(
            key: const ValueKey('tasks-more'),
            icon: TfIcons.more,
            semanticLabel: l10n.tasklistMoreMenu,
            onPressed: () => showTfMenu(
              context,
              anchor: anchor,
              semanticLabel: l10n.tasklistMoreMenu,
              entries: [
                TfMenuItem(
                  label: l10n.recurrenceTitle,
                  icon: TfIcons.recurring,
                  onSelected: () => const RecurrenceRoute().go(context),
                ),
                TfMenuItem(
                  label: l10n.eisenLink,
                  icon: TfIcons.priorityFlag,
                  onSelected: () => const EisenhowerRoute().go(context),
                ),
                const TfMenuDivider(),
                for (final m in TasksViewMode.values)
                  TfMenuItem(
                    label: modeName(m),
                    checked: prefs.mode == m,
                    onSelected: () {
                      prefsCtl.setMode(m);
                      onModeChanged();
                    },
                  ),
                const TfMenuDivider(),
                TfMenuItem(
                  label: prefs.density == TfDensity.compact
                      ? l10n.tasklistDensityComfortable
                      : l10n.tasklistDensityCompact,
                  icon: prefs.density == TfDensity.compact
                      ? TfIcons.densityComfortable
                      : TfIcons.densityCompact,
                  onSelected: () => prefsCtl.setDensity(
                    prefs.density == TfDensity.compact
                        ? TfDensity.comfortable
                        : TfDensity.compact,
                  ),
                ),
                const TfMenuDivider(),
                TfMenuItem(
                  label: l10n.schedTitle,
                  icon: TfIcons.dueDate,
                  onSelected: () => const ScheduleRoute().go(context),
                ),
                TfMenuItem(
                  label: l10n.logbookTitle,
                  icon: TfIcons.dueDone,
                  onSelected: () => const LogbookRoute().go(context),
                ),
                TfMenuItem(
                  label: l10n.sviewTitle,
                  icon: TfIcons.filter,
                  onSelected: () => showSavedViewsSheet(context),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
