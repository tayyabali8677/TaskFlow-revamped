/// The saved views sheet (S-12): save the current list settings under a name,
/// apply, rename and delete. Opened from the Filters sheet and from the Tasks
/// overflow menu (and the desktop header).
///
/// * Applying a view sets the view mode, smart view, sort, grouping and
///   filters of the Tasks list in one go. A project or tag the view names that
///   no longer exists is left out, and a quiet note says so.
/// * Names are refused (with a message) when empty, too long or already used,
///   and when the device already holds [savedViewsMax] views.
/// * Delete offers a guarded Undo: it puts the view back only if its name is
///   still free and there is room.
/// * Every write goes through `runWrite`, so a store that fails shows an error
///   and changes nothing on screen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/feedback/write_failed.dart';
import '../../../core/undo/undo_service.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../projects/projects_providers.dart';
import '../../projects/undo_toaster.dart';
import '../../tags/tags_providers.dart';
import '../smart_view_tabs.dart' show smartViewName;
import '../task_filters_bar.dart' show groupName, sortName;
import '../task_list_state.dart';
import '../task_pickers.dart' show priorityName, statusName;
import '../view_mode.dart';
import 'saved_view.dart';
import 'saved_views_controller.dart';

/// Opens the sheet. [context] is the screen's, so the sheet and the toasts it
/// makes outlive the menu that opened them.
Future<void> showSavedViewsSheet(BuildContext context) {
  final l10n = context.l10n;
  return showTfSheet<void>(
    context,
    title: l10n.sviewTitle,
    dismissLabel: l10n.commonClose,
    // The sheet body has no inset of its own: line the panel up with the
    // sheet title.
    builder: (_) => const Padding(
      padding: EdgeInsets.fromLTRB(
        TfSpacing.s5,
        0,
        TfSpacing.s5,
        TfSpacing.s5,
      ),
      child: SavedViewsPanel(),
    ),
  );
}

String viewModeName(AppLocalizations l10n, TasksViewMode m) => switch (m) {
      TasksViewMode.list => l10n.viewmodeList,
      TasksViewMode.board => l10n.viewmodeBoard,
      TasksViewMode.table => l10n.tasktableViewName,
      TasksViewMode.gallery => l10n.galleryViewName,
      TasksViewMode.files => l10n.tfilesViewName,
      TasksViewMode.timeline => l10n.ganttViewName,
      TasksViewMode.mindmap => l10n.mmapViewName,
    };

/// What a view holds in words, for its row: the smart view, then every filter
/// it sets, then sort and grouping. [projectNames] and [tagNames] map ids to
/// names; an id that is not in them reads as deleted.
String savedViewSummary(
  AppLocalizations l10n,
  SavedView view, {
  required Map<String, String> projectNames,
  required Map<String, String> tagNames,
}) {
  String names<T>(Iterable<T> v, String Function(T) name) =>
      (v.map(name).toList()..sort()).join(', ');
  final parts = <String>[
    smartViewName(l10n, view.smartView),
    if (view.mode != TasksViewMode.list) viewModeName(l10n, view.mode),
    if (view.projectId != null)
      projectNames[view.projectId] == null
          ? l10n.sviewProjectGone
          : l10n.tasklistFilterProjectActive(projectNames[view.projectId]!),
    if (view.tagId != null)
      tagNames[view.tagId] == null
          ? l10n.sviewTagGone
          : l10n.tasklistFilterTagActive(tagNames[view.tagId]!),
    if (view.priorities.isNotEmpty)
      l10n.tasklistFilterPriorityActive(
        names<Priority>(view.priorities, (p) => priorityName(l10n, p)),
      ),
    if (view.statuses.isNotEmpty)
      l10n.tasklistFilterStatusActive(
        names<TaskStatus>(view.statuses, (s) => statusName(l10n, s)),
      ),
    if (view.text.isNotEmpty) l10n.sviewSummaryText(view.text),
    l10n.tasklistSortBy(sortName(l10n, view.sort)),
    if (view.groupBy != TaskGroupBy.none)
      l10n.tasklistGroupBy(groupName(l10n, view.groupBy)),
  ];
  return parts.join(' · ');
}

/// Applies [view] to the Tasks list and, when it names a project or tag that is
/// gone, says so quietly.
Future<void> applySavedView(
  BuildContext context,
  WidgetRef ref,
  SavedView view,
) async {
  final l10n = context.l10n;
  final scope = TfOverlayScope.maybeOf(context);
  final projects = await ref.read(projectsAllProvider.future);
  final tags = await ref.read(tagsAllProvider.future);
  final prefs = ref.read(taskListPrefsProvider.notifier);
  await ref.read(taskListPrefsProvider.future);
  final resolved = resolveSavedView(
    view,
    projectIds: {for (final p in projects) p.id},
    tagIds: {for (final t in tags) t.id},
  );
  final v = resolved.view;
  prefs
    ..setMode(v.mode)
    ..setView(v.smartView)
    ..setSort(v.sort)
    ..setGroupBy(v.groupBy);
  ref.read(taskListFiltersProvider.notifier).update((_) => v.filters);
  if (context.mounted && _elsewhere(context)) {
    const TasksRoute().go(context);
  }
  if (resolved.hasMissing) {
    final message = resolved.missingProject && resolved.missingTag
        ? l10n.sviewAppliedMissingBoth(view.name)
        : resolved.missingProject
            ? l10n.sviewAppliedMissingProject(view.name)
            : l10n.sviewAppliedMissingTag(view.name);
    scope?.showToast(
      TfToastData(
        message: message,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.info,
      ),
    );
  }
}

/// True when a router is above [context] and it is not showing Tasks (the
/// palette can open this sheet from any screen).
bool _elsewhere(BuildContext context) {
  try {
    final path =
        GoRouter.of(context).routerDelegate.currentConfiguration.uri.path;
    return path != tasksPath;
  } on Object {
    return false;
  }
}

String _nameError(AppLocalizations l10n, SavedViewNameCheck check) =>
    switch (check) {
      SavedViewNameCheck.empty => l10n.sviewNameRequired,
      SavedViewNameCheck.tooLong => l10n.sviewNameTooLong(savedViewNameMax),
      SavedViewNameCheck.duplicate => l10n.sviewNameTaken,
      SavedViewNameCheck.full => l10n.sviewFull(savedViewsMax),
      SavedViewNameCheck.ok => '',
    };

/// Asks for a name; resolves with the trimmed name or null when cancelled.
/// [check] tells whether a name is usable, so the dialog shows the reason
/// without closing.
Future<String?> showSavedViewNameDialog(
  BuildContext context, {
  required SavedViewNameCheck Function(String name) check,
  String? initial,
}) =>
    showTfDialog<String>(
      context,
      builder: (ctx) => _NameDialog(check: check, initial: initial),
    );

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.check, this.initial});

  final SavedViewNameCheck Function(String name) check;
  final String? initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initial ?? '');
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final result = widget.check(name);
    if (result != SavedViewNameCheck.ok) {
      setState(() => _error = _nameError(context.l10n, result));
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final renaming = widget.initial != null;
    return TfDialog(
      title: renaming ? l10n.sviewRenameTitle : l10n.sviewSaveTitle,
      message: renaming ? null : l10n.sviewSaveBody,
      body: TfTextField(
        controller: _name,
        autofocus: true,
        semanticLabel: l10n.sviewNameField,
        hintText: l10n.sviewNameField,
        hasError: _error != null,
        errorText: _error,
        textInputAction: TextInputAction.done,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TfButton.secondary(
          label: l10n.sviewCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: renaming ? l10n.sviewRenameConfirm : l10n.sviewSaveConfirm,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class SavedViewsPanel extends ConsumerWidget {
  const SavedViewsPanel({super.key});

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(savedViewsProvider.notifier);
    final current = ref.read(savedViewsProvider).value ?? const SavedViews();
    final name = await showSavedViewNameDialog(
      context,
      check: current.checkName,
    );
    if (name == null || !context.mounted) return;
    final TaskListPrefs prefs = ref.read(taskListPrefsProvider).value ??
        await ref.read(taskListPrefsProvider.future);
    final filters = ref.read(taskListFiltersProvider);
    if (!context.mounted) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    ({SavedViewNameCheck check, SavedView? view})? result;
    final ok = await runWrite(
      context,
      ref,
      where: 'sview.save',
      write: () async => result = await controller.save(
        name,
        prefs: prefs,
        filters: filters,
      ),
    );
    final check = result?.check;
    if (ok && check != null && check != SavedViewNameCheck.ok) {
      scope?.showToast(
        TfToastData(
          message: _nameError(l10n, check),
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
    } else if (ok) {
      scope?.showToast(
        TfToastData(
          message: l10n.sviewSavedToast(name),
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.success,
        ),
      );
    }
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    SavedView view,
  ) async {
    final controller = ref.read(savedViewsProvider.notifier);
    final current = ref.read(savedViewsProvider).value ?? const SavedViews();
    final name = await showSavedViewNameDialog(
      context,
      initial: view.name,
      check: (n) => current.checkName(n, exceptId: view.id),
    );
    if (name == null || name == view.name || !context.mounted) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    SavedViewNameCheck? check;
    final ok = await runWrite(
      context,
      ref,
      where: 'sview.rename',
      write: () async => check = await controller.rename(view.id, name),
    );
    if (ok && check != null && check != SavedViewNameCheck.ok) {
      scope?.showToast(
        TfToastData(
          message: _nameError(l10n, check!),
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.warning,
        ),
      );
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    SavedView view,
  ) async {
    final controller = ref.read(savedViewsProvider.notifier);
    final toaster = UndoToaster(context, ref);
    final l10n = context.l10n;
    ({SavedView view, int index})? removed;
    final ok = await runWrite(
      context,
      ref,
      where: 'sview.delete',
      write: () async => removed = await controller.delete(view.id),
    );
    final gone = removed;
    if (!ok || gone == null) return;
    toaster.show(
      message: l10n.sviewDeletedToast(view.name),
      debugLabel: 'sview.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async {
          final now = ref.read(savedViewsProvider).value ?? const SavedViews();
          return now.byId(gone.view.id) == null &&
              now.checkName(gone.view.name) == SavedViewNameCheck.ok;
        },
        undo: () async {
          await controller.restore(gone.view, gone.index);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final saved = ref.watch(savedViewsProvider);
    final projects = {
      for (final p
          in ref.watch(projectsAllProvider).value ?? const <ProjectRow>[])
        p.id: p.name,
    };
    final tags = {
      for (final t in ref.watch(tagsAllProvider).value ?? const <TagRow>[])
        t.id: t.name,
    };

    return saved.when(
      loading: () => TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 3),
      error: (_, __) => TfErrorState.component(
        title: l10n.sviewLoadErrorTitle,
        message: l10n.sviewLoadError,
        retryLabel: l10n.sviewRetry,
        onRetry: () => ref.invalidate(savedViewsProvider),
      ),
      data: (views) {
        if (views.isEmpty) {
          return TfEmptyState.firstUse(
            icon: TfIcons.filter,
            title: l10n.sviewEmptyTitle,
            message: l10n.sviewEmptyBody,
            actionLabel: l10n.sviewSaveCurrent,
            onAction: () => _save(context, ref),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IntrinsicWidth(
                child: TfButton.secondary(
                  key: const ValueKey('sview-save'),
                  label: l10n.sviewSaveCurrent,
                  onPressed: views.isFull ? null : () => _save(context, ref),
                ),
              ),
            ),
            if (views.isFull)
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s2),
                child: Text(
                  l10n.sviewFull(savedViewsMax),
                  style: text.bodySmall?.copyWith(color: c.textSecondary),
                ),
              ),
            const SizedBox(height: TfSpacing.s3),
            for (final v in views.views)
              _ViewRow(
                key: ValueKey('sview-${v.id}'),
                view: v,
                summary: savedViewSummary(
                  l10n,
                  v,
                  projectNames: projects,
                  tagNames: tags,
                ),
                onApply: () async {
                  final nav = Navigator.of(context);
                  await applySavedView(context, ref, v);
                  nav.maybePop();
                },
                onRename: () => _rename(context, ref, v),
                onDelete: () => _delete(context, ref, v),
              ),
          ],
        );
      },
    );
  }
}

class _ViewRow extends StatelessWidget {
  const _ViewRow({
    super.key,
    required this.view,
    required this.summary,
    required this.onApply,
    required this.onRename,
    required this.onDelete,
  });

  final SavedView view;
  final String summary;
  final VoidCallback onApply;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: TfInteractive(
              onActivate: onApply,
              builder: (context, interaction) => Semantics(
                button: true,
                label: l10n.sviewApplyLabel(view.name, summary),
                excludeSemantics: true,
                // Full width: a short name and summary start at the row's
                // start edge instead of being centred.
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: double.infinity,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TfBidiText(
                          view.name,
                          style: text.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: TfSpacing.s1),
                        Text(
                          summary,
                          style: text.bodySmall?.copyWith(
                            color: c.textSecondary,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Builder(
            builder: (anchor) => TfIconButton(
              key: ValueKey('sview-more-${view.id}'),
              icon: TfIcons.more,
              semanticLabel: l10n.sviewMoreLabel(view.name),
              onPressed: () => showTfMenu(
                context,
                anchor: anchor,
                semanticLabel: l10n.sviewMoreLabel(view.name),
                entries: [
                  TfMenuItem(
                    label: l10n.sviewRename,
                    icon: TfIcons.edit,
                    onSelected: onRename,
                  ),
                  TfMenuItem(
                    label: l10n.sviewDelete,
                    icon: TfIcons.delete,
                    destructive: true,
                    onSelected: onDelete,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
