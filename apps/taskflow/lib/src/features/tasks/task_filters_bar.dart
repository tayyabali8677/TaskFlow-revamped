/// Search, filter chips, active-filter chips and the view menus (sort, group,
/// density) above the list.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../projects/projects_providers.dart';
import 'task_list_providers.dart';
import 'task_list_state.dart';
import 'task_pickers.dart';

String sortName(AppLocalizations l10n, TaskSort sort) => switch (sort.field) {
      TaskSortField.manual => l10n.tasklistSortManual,
      TaskSortField.dueDate => l10n.tasklistSortDue,
      TaskSortField.priority => l10n.tasklistSortPriority,
      TaskSortField.title => l10n.tasklistSortTitle,
      TaskSortField.updatedAt => l10n.tasklistSortEdited,
    };

String groupName(AppLocalizations l10n, TaskGroupBy by) => switch (by) {
      TaskGroupBy.none => l10n.tasklistGroupNone,
      TaskGroupBy.dueBucket => l10n.tasklistGroupDue,
      TaskGroupBy.project => l10n.tasklistGroupProject,
      TaskGroupBy.priority => l10n.tasklistGroupPriority,
      TaskGroupBy.tag => l10n.tasklistGroupTag,
    };

/// Sorts offered, with their natural direction (priority: most urgent first,
/// edited: newest first).
const List<TaskSort> offeredSorts = [
  TaskSort.byDue,
  TaskSort(TaskSortField.priority),
  TaskSort(TaskSortField.title),
  TaskSort(TaskSortField.updatedAt, descending: true),
  TaskSort.manual,
];

class TaskFiltersBar extends ConsumerStatefulWidget {
  const TaskFiltersBar({super.key, required this.prefs});

  final TaskListPrefs prefs;

  @override
  ConsumerState<TaskFiltersBar> createState() => _TaskFiltersBarState();
}

class _TaskFiltersBarState extends ConsumerState<TaskFiltersBar> {
  late final TextEditingController _text =
      TextEditingController(text: ref.read(taskListFiltersProvider).text);
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _setText(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      ref
          .read(taskListFiltersProvider.notifier)
          .update((f) => f.copyWith(text: value));
    });
  }

  void _update(TaskListFilters Function(TaskListFilters) f) =>
      ref.read(taskListFiltersProvider.notifier).update(f);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final filters = ref.watch(taskListFiltersProvider);
    // The route (a tag link) can change the text from outside.
    if (_text.text != filters.text && _debounce?.isActive != true) {
      _text.text = filters.text;
    }
    final projects = ref.watch(taskListProjectsProvider);
    final tags = ref.watch(taskListTagsProvider).value ?? const <TagRow>[];
    final prefsCtl = ref.read(taskListPrefsProvider.notifier);
    final prefs = widget.prefs;
    final projectName =
        filters.projectId == null ? null : projects[filters.projectId]?.name;
    final tagName = filters.tagId == null
        ? null
        : tags.where((t) => t.id == filters.tagId).firstOrNull?.name;

    String names<T>(Iterable<T> v, String Function(T) name) =>
        (v.toList()..sort((a, b) => name(a).compareTo(name(b))))
            .map(name)
            .join(', ');

    final active = <Widget>[
      if (projectName != null)
        TfChip.removable(
          label: l10n.tasklistFilterProjectActive(projectName),
          removeLabel: l10n.tasklistFilterRemove(l10n.tasklistFilterProject),
          onRemove: () => _update((f) => f.copyWith(projectId: null)),
        ),
      if (tagName != null)
        TfChip.removable(
          label: l10n.tasklistFilterTagActive(tagName),
          removeLabel: l10n.tasklistFilterRemove(l10n.tasklistFilterTag),
          onRemove: () => _update((f) => f.copyWith(tagId: null)),
        ),
      if (filters.priorities.isNotEmpty)
        TfChip.removable(
          label: l10n.tasklistFilterPriorityActive(
            names<Priority>(filters.priorities, (p) => priorityName(l10n, p)),
          ),
          removeLabel: l10n.tasklistFilterRemove(l10n.tasklistFilterPriority),
          onRemove: () => _update((f) => f.copyWith(priorities: {})),
        ),
      if (filters.statuses.isNotEmpty)
        TfChip.removable(
          label: l10n.tasklistFilterStatusActive(
            names<TaskStatus>(filters.statuses, (s) => statusName(l10n, s)),
          ),
          removeLabel: l10n.tasklistFilterRemove(l10n.tasklistFilterStatus),
          onRemove: () => _update((f) => f.copyWith(statuses: {})),
        ),
    ];

    Widget chip(String label, bool on, void Function(BuildContext) open) =>
        Builder(
          builder: (ctx) => TfChip.selectable(
            label: label,
            selected: on,
            onSelectedChanged: (_) => open(ctx),
          ),
        );

    Widget menuButton(String label, List<TfMenuEntry> entries, String sem) =>
        Builder(
          builder: (ctx) => IntrinsicWidth(
            child: TfButton.tertiary(
              label: label,
              onPressed: () => showTfMenu(
                ctx,
                entries: entries,
                semanticLabel: sem,
              ),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfSearchField(
          controller: _text,
          hintText: l10n.tasklistSearchHint,
          semanticLabel: l10n.tasklistSearchLabel,
          clearLabel: l10n.tasklistSearchClear,
          onChanged: _setText,
          onSubmitted: (v) => _update((f) => f.copyWith(text: v)),
          onCleared: () => _update((f) => f.copyWith(text: '')),
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            chip(l10n.tasklistFilterProject, filters.projectId != null,
                (ctx) async {
              final all = await ref.read(projectsAllProvider.future);
              if (!ctx.mounted) return;
              final r = await pickProject(
                ctx,
                projects: all,
                current: filters.projectId,
              );
              if (r != null) _update((f) => f.copyWith(projectId: r.id));
            }),
            chip(l10n.tasklistFilterTag, filters.tagId != null, (ctx) async {
              final all = await ref.read(taskListTagsProvider.future);
              if (!ctx.mounted) return;
              final id = await pickTag(ctx, tags: all, current: filters.tagId);
              if (id != null) _update((f) => f.copyWith(tagId: id));
            }),
            chip(l10n.tasklistFilterPriority, filters.priorities.isNotEmpty,
                (ctx) async {
              final r = await pickPriorities(ctx, current: filters.priorities);
              if (r != null) _update((f) => f.copyWith(priorities: r.values));
            }),
            chip(l10n.tasklistFilterStatus, filters.statuses.isNotEmpty,
                (ctx) async {
              final r = await pickStatuses(ctx, current: filters.statuses);
              if (r != null) _update((f) => f.copyWith(statuses: r.values));
            }),
            menuButton(
              l10n.tasklistSortBy(sortName(l10n, prefs.sort)),
              [
                for (final s in offeredSorts)
                  TfMenuItem(
                    label: sortName(l10n, s),
                    checked: prefs.sort == s,
                    onSelected: () => prefsCtl.setSort(s),
                  ),
              ],
              l10n.tasklistSortMenu,
            ),
            menuButton(
              l10n.tasklistGroupBy(groupName(l10n, prefs.groupBy)),
              [
                for (final g in TaskGroupBy.values)
                  TfMenuItem(
                    label: groupName(l10n, g),
                    checked: prefs.groupBy == g,
                    onSelected: () => prefsCtl.setGroupBy(g),
                  ),
              ],
              l10n.tasklistGroupMenu,
            ),
            TfIconButton(
              icon: prefs.density == TfDensity.compact
                  ? TfIcons.densityCompact
                  : TfIcons.densityComfortable,
              semanticLabel: prefs.density == TfDensity.compact
                  ? l10n.tasklistDensityComfortable
                  : l10n.tasklistDensityCompact,
              onPressed: () => prefsCtl.setDensity(
                prefs.density == TfDensity.compact
                    ? TfDensity.comfortable
                    : TfDensity.compact,
              ),
            ),
          ],
        ),
        if (active.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ...active,
              IntrinsicWidth(
                child: TfButton.tertiary(
                  label: l10n.tasklistFilterClearAll,
                  onPressed: () =>
                      ref.read(taskListFiltersProvider.notifier).clear(),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
