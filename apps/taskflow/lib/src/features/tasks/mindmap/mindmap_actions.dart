/// The writes of the mind map: add a child task, move a task under another.
///
/// Both go through the repositories. A move that would make a task its own
/// ancestor is refused by `RelationRepository` (`RelationRefused`) and the
/// map stays as it is; any other failure reverts the same way and says so.
/// A successful move offers Undo, which puts the old parent back.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/feedback/write_failed.dart';
import '../../../core/undo/undo_service.dart';
import '../../../di/canvas_providers.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';

class MindMapActions {
  MindMapActions(this._context, this._ref);

  final BuildContext Function() _context;
  final WidgetRef _ref;

  /// Puts [taskId] under [newParentId] (null: at the top). Returns true when
  /// the tree now says so.
  Future<bool> reparent(
    String taskId,
    String? newParentId, {
    required String title,
  }) async {
    final context = _context();
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final relations = _ref.read(taskRelationRepositoryProvider);
    if (newParentId == taskId) return false;

    var refused = false;
    var oldParents = <String>[];
    final ok = await runWrite(
      context,
      _ref,
      where: 'mindmap.reparent',
      write: () async {
        oldParents = [
          for (final r in await relations.relationsOf(taskId))
            if (r.kind == 'parent_of' && !r.outgoing) r.otherTaskId,
        ];
        if (oldParents.length == 1 && oldParents.first == newParentId) return;
        try {
          if (newParentId != null) {
            await relations.add(newParentId, taskId, 'parent_of');
          }
        } on RelationRefused {
          refused = true;
          return;
        }
        for (final old in oldParents) {
          if (old != newParentId) {
            await relations.remove(old, taskId, 'parent_of');
          }
        }
      },
    );
    if (refused) {
      scope?.showToast(
        TfToastData(
          message: l10n.mmapCycleRefused(title),
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
      return false;
    }
    if (!ok || !context.mounted) return ok;
    if (oldParents.length == 1 && oldParents.first == newParentId) return true;

    final previous = [...oldParents];
    showUndoToast(
      context,
      _ref,
      message: l10n.mmapMoved(title),
      debugLabel: 'mindmap.reparent',
      undo: () async {
        // Old parents first, new parent last (as the move itself did): the
        // task never has no parent in between. If an old parent cannot come
        // back (the tree changed since and it would be a cycle), put back what
        // was added and refuse, leaving the task where the move put it.
        final added = <String>[];
        try {
          for (final old in previous) {
            await relations.add(old, taskId, 'parent_of');
            added.add(old);
          }
        } on RelationRefused {
          for (final a in added) {
            await relations.remove(a, taskId, 'parent_of');
          }
          throw const UndoRefused();
        }
        if (newParentId != null) {
          await relations.remove(newParentId, taskId, 'parent_of');
        }
      },
    );
    return true;
  }

  /// Adds a task called [title] under [parentTaskId] (or in [projectId] at
  /// the top). Returns the new task's id, or null when nothing was written.
  Future<String?> addChild(
    String title, {
    String? parentTaskId,
    String? projectId,
  }) async {
    final text = title.trim();
    if (text.isEmpty) return null;
    final context = _context();
    final tasks = _ref.read(taskRepositoryProvider);
    final relations = _ref.read(taskRelationRepositoryProvider);
    String? created;
    final ok = await runWrite(
      context,
      _ref,
      where: 'mindmap.addChild',
      write: () async {
        var project = projectId;
        if (parentTaskId != null) {
          project = (await tasks.find(parentTaskId))?.projectId ?? projectId;
        }
        final row = await tasks.create(title: text, projectId: project);
        created = row.id;
        if (parentTaskId != null) {
          await relations.add(parentTaskId, row.id, 'parent_of');
        }
      },
    );
    return ok ? created : null;
  }
}
