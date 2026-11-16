/// The Tasks workspace in gallery mode (S-07 Gallery, EX-08): the same
/// filtered rows as cards in a grid of one to four columns.
///
/// A card shows the title, project, due date, priority (glyph and word, never
/// colour alone), estimate, subtasks, tags, the assignee and the custom fields
/// that opted in to cards. There is no cover emoji: tasks have no cover in the
/// data model. Selection, the bulk bar and the context menu are the screen's
/// (same controller as the list); keyboard: arrows move between cards, Enter
/// opens, `x` selects.
///
/// Rows are laid out lazily, one grid row at a time, so a thousand tasks cost
/// a screenful. Cards of one row share a height.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/selection/selection_controller.dart';
import '../../../core/shortcuts/shortcut_registry.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../custom_fields/custom_fields_providers.dart';
import '../../custom_fields/field_display.dart';
import '../../people/assignee_chip.dart';
import '../../people/people_providers.dart';
import '../task_actions.dart';
import '../task_display.dart';
import '../task_list_providers.dart';
import '../task_pickers.dart';
import '../tasks_providers.dart';

/// How many card columns fit [width] (03 section 6.2: one on a phone, up to
/// four on a wide window).
int galleryColumnsFor(double width) {
  if (width < 520) return 1;
  if (width < 780) return 2;
  if (width < 1120) return 3;
  return 4;
}

class TaskGalleryView extends ConsumerStatefulWidget {
  const TaskGalleryView({
    super.key,
    required this.rows,
    required this.actions,
    required this.selection,
    this.header,
    this.empty,
    this.visibleIds,
    this.padding = EdgeInsets.zero,
  });

  final List<TaskRow> rows;
  final TaskActions actions;
  final SelectionController selection;

  /// Shown above the cards (smart views, filters, inline add).
  final Widget? header;

  /// Shown instead of cards when there are none.
  final Widget? empty;
  final ValueNotifier<List<String>>? visibleIds;
  final EdgeInsets padding;

  @override
  ConsumerState<TaskGalleryView> createState() => _TaskGalleryViewState();
}

class _TaskGalleryViewState extends ConsumerState<TaskGalleryView> {
  void _publish() {
    final notifier = widget.visibleIds;
    if (notifier == null) return;
    final ids = [for (final r in widget.rows) r.id];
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

  @override
  Widget build(BuildContext context) {
    _publish();
    final rows = widget.rows;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = TfSpacing.s4;
        final columns =
            galleryColumnsFor(box.maxWidth - widget.padding.horizontal);
        final lines = (rows.length / columns).ceil();
        return CustomScrollView(
          key: const ValueKey('task-gallery-page'),
          slivers: [
            SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                widget.padding.left,
                widget.padding.top,
                widget.padding.right,
                0,
              ),
              sliver: SliverToBoxAdapter(child: widget.header),
            ),
            if (rows.isEmpty)
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  widget.padding.left,
                  0,
                  widget.padding.right,
                  widget.padding.bottom,
                ),
                sliver: SliverToBoxAdapter(child: widget.empty),
              )
            else
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  widget.padding.left,
                  0,
                  widget.padding.right,
                  widget.padding.bottom,
                ),
                sliver: SliverList.builder(
                  itemCount: lines,
                  itemBuilder: (context, line) {
                    final start = line * columns;
                    final slice = rows.sublist(
                      start,
                      (start + columns).clamp(0, rows.length),
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < columns; i++) ...[
                              if (i > 0) const SizedBox(width: gap),
                              Expanded(
                                child: i < slice.length
                                    ? GalleryCard(
                                        key: ValueKey(
                                          'gallery-card-${slice[i].id}',
                                        ),
                                        task: slice[i],
                                        view: widget,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class GalleryCard extends ConsumerWidget {
  const GalleryCard({super.key, required this.task, required this.view});

  final TaskRow task;
  final TaskGalleryView view;

  List<String> get _visible => [for (final r in view.rows) r.id];

  void _open(BuildContext context) {
    final gesture = selectionGestureFromKeyboard();
    if (view.selection.handleGesture(task.id, gesture, _visible)) return;
    TaskDetailRoute(task.id).go(context);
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
    final people = ref.watch(peopleProvider).value ?? PeopleList.empty;
    final fields = ref.watch(customFieldViewsProvider).value ?? const [];
    final values =
        ref.watch(taskFieldValuesProvider(task.id)).value ?? const {};
    final project = task.projectId == null ? null : projects[task.projectId];
    final assignee = people.byId(task.assigneeId);
    final closed = task.status.isClosed;
    final selection = view.selection;
    final due = dueDisplayOf(context, task, today);
    final taskTags = tags[task.id] ?? const <TagRow>[];
    final estimate = estimateText(l10n, task.estimateMinutes);
    final fieldLines = <(String, String)>[
      for (final f in fields)
        if (f.showsOnCards && values[f.id] != null)
          if (fieldCardText(l10n, f, values[f.id]!.valueJson) case final s?)
            (f.name, s),
    ];

    final meta = <Widget>[
      if (project != null)
        Text(
          project.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall,
        ),
      if (due.text != null)
        TfDueLabel(kind: due.kind, text: due.text, absoluteText: due.absolute),
      TfPriorityIndicator(
        level: priorityLevel(task.priority),
        semanticLabel: l10n.priorityLabel(priorityName(l10n, task.priority)),
        label: priorityName(l10n, task.priority),
      ),
      if (estimate != null) Text(estimate, style: text.bodySmall),
      if (progress != null && progress.total > 0)
        Semantics(
          label: l10n.tasklistSubtasksDone(progress.done, progress.total),
          excludeSemantics: true,
          child:
              Text('${progress.done}/${progress.total}', style: text.bodySmall),
        ),
    ];

    Widget face(bool selected) => TfInteractive(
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
                              _visible,
                            ),
                            semanticLabel: l10n.tasklistSelectLabel(task.title),
                          ),
                        ),
                      Expanded(
                        child: TfStrikeSweep(
                          struck: closed,
                          color: c.textMuted,
                          child: Text(
                            task.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyLarge!.copyWith(
                              color: closed ? c.textMuted : c.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      Builder(
                        builder: (ctx) => TfIconButton(
                          icon: TfIcons.more,
                          semanticLabel: l10n.kanbanCardMenu(task.title),
                          onPressed: () => showTfMenu(
                            ctx,
                            entries: [
                              TfMenuItem(
                                label: l10n.tasklistActionOpen,
                                onSelected: () =>
                                    TaskDetailRoute(task.id).go(context),
                              ),
                              TfMenuItem(
                                label: closed
                                    ? l10n.tasklistActionReopen
                                    : l10n.tasklistActionComplete,
                                onSelected: () => view.actions.applyPatch(
                                  {task.id},
                                  TaskPatch(
                                    status: PatchValue(
                                      closed
                                          ? TaskStatus.notStarted
                                          : TaskStatus.completed,
                                    ),
                                  ),
                                  message: (l10n, n) => closed
                                      ? l10n.tasklistReopenedToast
                                      : l10n.tasklistCompletedToast,
                                ),
                              ),
                              TfMenuItem(
                                label: l10n.tasklistActionSelect,
                                onSelected: () => selection.toggle(task.id),
                              ),
                            ],
                            semanticLabel: l10n.tasklistRowMenu,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  Wrap(
                    spacing: TfSpacing.s3,
                    runSpacing: TfSpacing.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: meta,
                  ),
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
                  if (fieldLines.isNotEmpty) ...[
                    const SizedBox(height: TfSpacing.s2),
                    for (final (name, value) in fieldLines)
                      Text(
                        l10n.galleryFieldLine(name, value),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: c.textSecondary),
                      ),
                  ],
                  if (assignee != null) ...[
                    const SizedBox(height: TfSpacing.s2),
                    AssigneeChip(person: assignee),
                  ],
                ],
              ),
            ),
          ),
        );

    return Focus(
      canRequestFocus: false,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            AppShortcutRegistry.listToggle.usesKey(event.logicalKey) &&
            !HardwareKeyboard.instance.isControlPressed &&
            !HardwareKeyboard.instance.isAltPressed) {
          selection.toggle(task.id);
          return KeyEventResult.handled;
        }
        if (event is KeyDownEvent) {
          final dir = switch (event.logicalKey) {
            LogicalKeyboardKey.arrowLeft => TraversalDirection.left,
            LogicalKeyboardKey.arrowRight => TraversalDirection.right,
            LogicalKeyboardKey.arrowUp => TraversalDirection.up,
            LogicalKeyboardKey.arrowDown => TraversalDirection.down,
            _ => null,
          };
          if (dir != null) {
            FocusScope.of(context).focusInDirection(dir);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: ListenableBuilder(
        listenable: selection,
        builder: (context, _) {
          final selected = selection.contains(task.id);
          return Semantics(selected: selected, child: face(selected));
        },
      ),
    );
  }
}
