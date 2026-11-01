/// Everything a person can do to a project from a menu: change its lifecycle
/// status, move it to an area, edit it, delete it. Each action is one
/// repository write through `runWrite` and, where it can be reversed, a toast
/// with Undo (03 section 2.4).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../areas/areas_providers.dart';
import 'project_form.dart';
import 'undo_toaster.dart';

/// Moves [project] to [to], with an Undo toast that puts the old status back
/// unless the project was edited since.
Future<void> changeProjectStatus(
  BuildContext context,
  WidgetRef ref,
  ProjectRow project,
  ProjectStatus to,
) async {
  final repo = ref.read(projectRepositoryProvider);
  final l10n = context.l10n;
  final toaster = UndoToaster(context, ref);
  final from = project.projectStatus;
  ProjectRow? updated;
  final ok = await runWrite(
    context,
    ref,
    where: 'project.status',
    write: () async => updated = await repo.setStatus(project.id, to),
  );
  if (!ok || updated == null) return;
  final message = switch (to) {
    ProjectStatus.paused => l10n.projectsToastPaused(project.name),
    ProjectStatus.completed => l10n.projectsToastCompleted(project.name),
    ProjectStatus.archived => l10n.projectsToastArchived(project.name),
    ProjectStatus.active => from == ProjectStatus.archived
        ? l10n.projectsToastRestored(project.name)
        : from == ProjectStatus.completed
            ? l10n.projectsToastReopened(project.name)
            : l10n.projectsToastResumed(project.name),
  };
  toaster.show(
    message: message,
    debugLabel: 'project.status',
    undo: UndoGuard.ifUnchanged(
      stillMatches: UndoGuard.sameHlc(
        expected: updated!.hlc,
        current: () async => (await repo.find(project.id))?.hlc,
      ),
      undo: () async {
        await repo.setStatus(project.id, from);
      },
    ),
  );
}

/// Moves [project] into [areaId] (null = no area), with Undo.
Future<void> moveProjectToArea(
  BuildContext context,
  WidgetRef ref,
  ProjectRow project,
  String? areaId,
) async {
  if (project.areaId == areaId) return;
  final repo = ref.read(projectRepositoryProvider);
  final l10n = context.l10n;
  final toaster = UndoToaster(context, ref);
  final areaRepo = ref.read(areaRepositoryProvider);
  final areas = await ref.read(areasAllProvider.future);
  ProjectRow? updated;
  if (!context.mounted) return;
  final ok = await runWrite(
    context,
    ref,
    where: 'project.move',
    write: () async => updated = await repo.moveToArea(project.id, areaId),
  );
  if (!ok || updated == null) return;
  final target = areas.where((a) => a.id == areaId).firstOrNull;
  toaster.show(
    message: target == null
        ? l10n.projectsToastMovedNone(project.name)
        : l10n.projectsToastMoved(project.name, target.name),
    debugLabel: 'project.move',
    undo: UndoGuard.ifUnchanged(
      stillMatches: UndoGuard.sameHlc(
        expected: updated!.hlc,
        current: () async => (await repo.find(project.id))?.hlc,
      ),
      undo: () async {
        final previous = project.areaId;
        final live =
            previous == null ? true : await areaRepo.find(previous) != null;
        await repo.moveToArea(project.id, live ? previous : null);
      },
    ),
  );
}

/// The delete flow: a destructive confirm with the real subtree counts, the
/// delete, and an Undo toast. Returns whether the project was deleted.
Future<bool> deleteProjectFlow(
  BuildContext context,
  WidgetRef ref,
  ProjectRow project,
) async {
  final repo = ref.read(projectRepositoryProvider);
  final tombstones = ref.read(tombstoneServiceProvider);
  final areaRepo = ref.read(areaRepositoryProvider);
  final toaster = UndoToaster(context, ref);
  final l10n = context.l10n;
  SubtreeCounts counts;
  try {
    counts = await repo.deleteCounts(project.id);
  } on Object {
    if (!context.mounted) return false;
    TfOverlayScope.maybeOf(context)?.showToast(
      TfToastData(
        message: l10n.errorWriteFailed,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.error,
      ),
    );
    return false;
  }
  if (!context.mounted) return false;
  final tasks = counts.byTable['tasks'] ?? 0;
  final subtasks = counts.byTable['subtasks'] ?? 0;
  final other =
      counts.total - (counts.byTable['projects'] ?? 0) - tasks - subtasks;
  final confirmed = await showTfDestructiveDialog(
    context,
    title: l10n.projectsDeleteTitle(project.name),
    message: tasks == 0
        ? l10n.projectsDeleteMessageEmpty
        : l10n.projectsDeleteMessage,
    confirmLabel: l10n.projectsDeleteConfirm,
    cancelLabel: l10n.projectsCancel,
    consequences: [
      TfConsequence(label: l10n.projectsDeleteTasks, count: '$tasks'),
      TfConsequence(label: l10n.projectsDeleteSubtasks, count: '$subtasks'),
      if (other > 0)
        TfConsequence(label: l10n.projectsDeleteOther, count: '$other'),
    ],
  );
  if (!confirmed || !context.mounted) return false;

  final ok = await runWrite(
    context,
    ref,
    where: 'project.delete',
    write: () async => counts = await repo.delete(project.id),
  );
  if (!ok) return false;
  toaster.show(
    message: l10n.projectsToastDeleted(project.name),
    debugLabel: 'project.delete',
    undo: () async {
      await tombstones.restore('projects', project.id);
      // The area may have been deleted while the toast was up.
      final areaId = project.areaId;
      if (areaId != null && await areaRepo.find(areaId) == null) {
        await repo.update(project.id, areaId: const Value<String?>(null));
      }
    },
  );
  return true;
}

/// The entries of a project's overflow menu.
List<TfMenuEntry> projectMenuEntries(
  BuildContext context,
  WidgetRef ref,
  ProjectRow project, {
  required List<AreaRow> areas,
  VoidCallback? onDeleted,
}) {
  final l10n = context.l10n;
  final status = project.projectStatus;
  Future<void> setTo(ProjectStatus to) =>
      changeProjectStatus(context, ref, project, to);
  return [
    TfMenuItem(
      label: l10n.projectsMenuEdit,
      icon: TfIcons.edit,
      onSelected: () => openProjectForm(context, ref, project: project),
    ),
    if (status == ProjectStatus.active)
      TfMenuItem(
        label: l10n.projectsMenuPause,
        icon: TfIcons.pause,
        onSelected: () => setTo(ProjectStatus.paused),
      ),
    if (status == ProjectStatus.paused)
      TfMenuItem(
        label: l10n.projectsMenuResume,
        icon: TfIcons.restore,
        onSelected: () => setTo(ProjectStatus.active),
      ),
    if (status == ProjectStatus.active || status == ProjectStatus.paused)
      TfMenuItem(
        label: l10n.projectsMenuComplete,
        icon: TfIcons.check,
        onSelected: () => setTo(ProjectStatus.completed),
      ),
    if (status == ProjectStatus.completed)
      TfMenuItem(
        label: l10n.projectsMenuReopen,
        icon: TfIcons.restore,
        onSelected: () => setTo(ProjectStatus.active),
      ),
    if (status == ProjectStatus.archived)
      TfMenuItem(
        label: l10n.projectsMenuRestore,
        icon: TfIcons.restore,
        onSelected: () => setTo(ProjectStatus.active),
      )
    else
      TfMenuItem(
        label: l10n.projectsMenuArchive,
        icon: TfIcons.archive,
        onSelected: () => setTo(ProjectStatus.archived),
      ),
    TfMenuItem(
      label: l10n.projectsMenuMoveToArea,
      icon: TfIcons.folderMove,
      submenu: [
        TfMenuItem(
          label: l10n.projectsAreaNone,
          checked: project.areaId == null,
          onSelected: () => moveProjectToArea(context, ref, project, null),
        ),
        for (final a in areas)
          TfMenuItem(
            label: a.name,
            checked: project.areaId == a.id,
            onSelected: () => moveProjectToArea(context, ref, project, a.id),
          ),
      ],
    ),
    const TfMenuDivider(),
    TfMenuItem(
      label: l10n.projectsMenuDelete,
      icon: TfIcons.delete,
      destructive: true,
      onSelected: () async {
        final deleted = await deleteProjectFlow(context, ref, project);
        if (deleted) onDeleted?.call();
      },
    ),
  ];
}
