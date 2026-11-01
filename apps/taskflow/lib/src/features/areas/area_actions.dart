/// Reorder and delete for areas.
///
/// Delete always moves the area's projects out first and then removes only the
/// area (`deleteKeepingProjects`, D13, 01 S-27). The cascading delete is never
/// reachable from here.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';

/// Saves [orderedIds] as the new order of every area.
Future<bool> reorderAreas(
  BuildContext context,
  WidgetRef ref,
  List<String> orderedIds,
) =>
    runWrite(
      context,
      ref,
      where: 'area.reorder',
      write: () => ref.read(areaRepositoryProvider).reorder(orderedIds),
    );

/// Moves the area at [index] of [areas] up or down by one (the tap and keyboard
/// alternative to dragging).
Future<bool> moveAreaBy(
  BuildContext context,
  WidgetRef ref,
  List<AreaWithCounts> areas,
  int index,
  int delta,
) {
  final target = index + delta;
  if (target < 0 || target >= areas.length) return Future.value(false);
  final ids = [for (final a in areas) a.area.id];
  ids.insert(target, ids.removeAt(index));
  return reorderAreas(context, ref, ids);
}

/// Explains what deleting [item] does, deletes the area after confirmation and
/// offers Undo. Returns whether it was deleted.
Future<bool> deleteAreaFlow(
  BuildContext context,
  WidgetRef ref,
  AreaWithCounts item,
) async {
  final l10n = context.l10n;
  final area = item.area;
  final areas = ref.read(areaRepositoryProvider);
  final projects = ref.read(projectRepositoryProvider);
  final tombstones = ref.read(tombstoneServiceProvider);
  final toaster = UndoToaster(context, ref);
  final movedIds = [for (final p in await projects.listForArea(area.id)) p.id];
  if (!context.mounted) return false;
  final n = movedIds.length;

  final confirmed = await showTfDestructiveDialog(
    context,
    title: l10n.areasDeleteTitle(area.name),
    message: n == 0 ? l10n.areasDeleteMessageEmpty : l10n.areasDeleteMessage,
    confirmLabel:
        n == 0 ? l10n.areasDeleteConfirmEmpty : l10n.areasDeleteConfirm,
    cancelLabel: l10n.areasCancel,
    consequences: [
      if (n > 0) ...[
        TfConsequence(label: l10n.areasDeleteProjectsKept, count: '$n'),
        TfConsequence(
          label: l10n.areasDeleteTasksKept,
          count: '${item.openTaskCount}',
        ),
      ],
    ],
  );
  if (!confirmed || !context.mounted) return false;

  String? deleteHlc;
  final ok = await runWrite(
    context,
    ref,
    where: 'area.delete',
    write: () async {
      deleteHlc = (await areas.deleteKeepingProjects(area.id)).deleteHlc;
    },
  );
  if (!ok) return false;
  // Each moved project's hlc from just after the delete: Undo re-assigns only
  // projects nobody touched since (one the user unassigned or moved stays).
  final afterDelete = <String, String>{};
  for (final id in movedIds) {
    final p = await projects.find(id);
    if (p != null) afterDelete[id] = p.hlc;
  }
  toaster.show(
    message: n == 0
        ? l10n.areasToastDeletedEmpty(area.name)
        : l10n.areasToastDeleted(area.name, n),
    debugLabel: 'area.delete',
    undo: guardedRestore(
      tombstones,
      'areas',
      area.id,
      deleteHlc: deleteHlc,
      after: () async {
        for (final entry in afterDelete.entries) {
          final p = await projects.find(entry.key);
          if (p != null && p.hlc == entry.value) {
            await projects.update(entry.key, areaId: Value(area.id));
          }
        }
      },
    ),
  );
  return true;
}
