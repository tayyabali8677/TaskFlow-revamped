/// What the Tasks list is showing and how: smart view, sort, grouping, density
/// and filters (S-07).
///
/// Two lifetimes, on purpose:
///  * view, sort, grouping and density are *remembered* (03 section 5): they
///    live in `device_preferences` through the [ViewStateStore] and survive a
///    restart;
///  * filters (search text, project, tag, priority, status) are remembered for
///    the session only, because the store has no field for them; they survive
///    leaving the screen and coming back.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/view_state/view_state_store.dart';
import '../../di/appearance_providers.dart';
import 'view_mode.dart';

/// The key under which this screen's state is stored (`view.tasks.*`).
const String tasksViewStateScreen = 'tasks';

/// The remembered part of the list state.
@immutable
final class TaskListPrefs {
  const TaskListPrefs({
    this.view = SmartView.today,
    this.sort = TaskSort.byDue,
    this.groupBy = TaskGroupBy.none,
    this.density = TfDensity.comfortable,
    this.scrollOffset = 0,
    this.mode = TasksViewMode.list,
  });

  final SmartView view;
  final TasksViewMode mode;
  final TaskSort sort;
  final TaskGroupBy groupBy;
  final TfDensity density;

  /// Where the list was scrolled to when last seen.
  final double scrollOffset;

  TaskListPrefs copyWith({
    SmartView? view,
    TaskSort? sort,
    TaskGroupBy? groupBy,
    TfDensity? density,
    TasksViewMode? mode,
  }) =>
      TaskListPrefs(
        mode: mode ?? this.mode,
        view: view ?? this.view,
        sort: sort ?? this.sort,
        groupBy: groupBy ?? this.groupBy,
        density: density ?? this.density,
        scrollOffset: scrollOffset,
      );
}

/// Loads the remembered state once, then writes every change back (debounced
/// by the store). A change is shown at once: the store is the memory, not the
/// source of truth for the next frame.
class TaskListPrefsController extends AsyncNotifier<TaskListPrefs> {
  late ViewStateStore _store;

  @override
  Future<TaskListPrefs> build() async {
    _store = await ref.watch(viewStateStoreProvider.future);
    final saved = await _store.load(tasksViewStateScreen);
    final mode = TasksViewMode.fromName(
      await _store.readField(tasksViewStateScreen, 'mode'),
    );
    return TaskListPrefs(
      mode: mode ?? TasksViewMode.list,
      view: saved.smartView ?? SmartView.today,
      sort: saved.sort ?? TaskSort.byDue,
      groupBy: saved.groupBy ?? TaskGroupBy.none,
      // A list that was never given its own density follows Appearance.
      density: saved.density ?? ref.read(appearanceProvider).density,
      scrollOffset: saved.scrollOffset ?? 0,
    );
  }

  TaskListPrefs get _current => state.requireValue;

  /// Switching view: the list starts at the top of the new view.
  void setView(SmartView view) {
    if (!state.hasValue || _current.view == view) return;
    state = AsyncData(_current.copyWith(view: view));
    _store
      ..setSmartView(tasksViewStateScreen, view)
      ..setScrollOffset(tasksViewStateScreen, 0);
  }

  /// Switching between list, board and table keeps the smart view and the
  /// filters; the scroll position belongs to the list and is left alone.
  void setMode(TasksViewMode mode) {
    if (!state.hasValue || _current.mode == mode) return;
    state = AsyncData(_current.copyWith(mode: mode));
    _store.writeField(tasksViewStateScreen, 'mode', mode.name);
  }

  void setSort(TaskSort sort) {
    if (!state.hasValue || _current.sort == sort) return;
    state = AsyncData(_current.copyWith(sort: sort));
    _store.setSort(tasksViewStateScreen, sort);
  }

  void setGroupBy(TaskGroupBy groupBy) {
    if (!state.hasValue || _current.groupBy == groupBy) return;
    state = AsyncData(_current.copyWith(groupBy: groupBy));
    _store.setGroupBy(tasksViewStateScreen, groupBy);
  }

  void setDensity(TfDensity density) {
    if (!state.hasValue || _current.density == density) return;
    state = AsyncData(_current.copyWith(density: density));
    _store.setDensity(tasksViewStateScreen, density);
  }

  /// Written to the store only: the list owns its live scroll position.
  void saveScroll(double offset) =>
      _store.setScrollOffset(tasksViewStateScreen, offset);
}

final taskListPrefsProvider =
    AsyncNotifierProvider<TaskListPrefsController, TaskListPrefs>(
  TaskListPrefsController.new,
);

/// The session filters.
@immutable
final class TaskListFilters {
  const TaskListFilters({
    this.text = '',
    this.projectId,
    this.tagId,
    this.priorities = const {},
    this.statuses = const {},
  });

  final String text;
  final String? projectId;
  final String? tagId;
  final Set<Priority> priorities;
  final Set<TaskStatus> statuses;

  bool get isEmpty =>
      text.trim().isEmpty &&
      projectId == null &&
      tagId == null &&
      priorities.isEmpty &&
      statuses.isEmpty;

  /// The repository filter. A project filter on the project-less group is not
  /// expressible; the "no project" choice is not offered.
  TaskFilter toRepositoryFilter() => TaskFilter(
        text: text.trim().isEmpty ? null : text.trim(),
        projectId: projectId,
        tagId: tagId,
        priorities: priorities.isEmpty ? null : priorities,
        statuses: statuses.isEmpty ? null : statuses,
      );

  TaskListFilters copyWith({
    String? text,
    Object? projectId = _keep,
    Object? tagId = _keep,
    Set<Priority>? priorities,
    Set<TaskStatus>? statuses,
  }) =>
      TaskListFilters(
        text: text ?? this.text,
        projectId:
            identical(projectId, _keep) ? this.projectId : projectId as String?,
        tagId: identical(tagId, _keep) ? this.tagId : tagId as String?,
        priorities: priorities ?? this.priorities,
        statuses: statuses ?? this.statuses,
      );

  static const Object _keep = Object();
}

class TaskListFiltersController extends Notifier<TaskListFilters> {
  @override
  TaskListFilters build() => const TaskListFilters();

  void update(TaskListFilters Function(TaskListFilters current) change) =>
      state = change(state);

  void clear() => state = const TaskListFilters();
}

/// Kept alive: leaving the screen and coming back finds the same filters.
final taskListFiltersProvider =
    NotifierProvider<TaskListFiltersController, TaskListFilters>(
  TaskListFiltersController.new,
);
