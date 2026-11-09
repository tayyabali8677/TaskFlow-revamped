/// Creating and removing a dependency (blocked by), always through the
/// relation repository, which refuses a cycle (`RelationRefused`). A refusal
/// leaves the graph as it was and says why; a thrown error reverts the same
/// way. Both writes offer Undo.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/canvas_providers.dart';
import '../../l10n/l10n.dart';

class DependencyActions {
  DependencyActions(this._context, this._ref);

  final BuildContext Function() _context;
  final WidgetRef _ref;

  /// Makes [blockedId] wait for [blockerId]. [blockedTitle] and
  /// [blockerTitle] word the messages.
  Future<bool> add(
    String blockedId,
    String blockerId, {
    required String blockedTitle,
    required String blockerTitle,
  }) async {
    final context = _context();
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final repo = _ref.read(taskRelationRepositoryProvider);
    RelationRefusal? refusal;
    final ok = await runWrite(
      context,
      _ref,
      where: 'dependencies.add',
      write: () async {
        try {
          await repo.add(blockedId, blockerId, 'blocked_by');
        } on RelationRefused catch (e) {
          refusal = e.reason;
        }
      },
    );
    if (refusal != null) {
      scope?.showToast(
        TfToastData(
          message: switch (refusal!) {
            RelationRefusal.wouldCycle =>
              l10n.depgCycleRefused(blockedTitle, blockerTitle),
            RelationRefusal.sameTask => l10n.depgSameTask,
            _ => l10n.depgRefused,
          },
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
      return false;
    }
    if (!ok || !context.mounted) return ok;
    showUndoToast(
      context,
      _ref,
      message: l10n.depgAdded(blockedTitle, blockerTitle),
      debugLabel: 'dependencies.add',
      undo: () async {
        await repo.remove(blockedId, blockerId, 'blocked_by');
      },
    );
    return true;
  }

  Future<bool> remove(
    String blockedId,
    String blockerId, {
    required String blockedTitle,
    required String blockerTitle,
  }) async {
    final context = _context();
    final l10n = context.l10n;
    final repo = _ref.read(taskRelationRepositoryProvider);
    final ok = await runWrite(
      context,
      _ref,
      where: 'dependencies.remove',
      write: () async {
        await repo.remove(blockedId, blockerId, 'blocked_by');
      },
    );
    if (!ok || !context.mounted) return ok;
    showUndoToast(
      context,
      _ref,
      message: l10n.depgRemoved(blockedTitle, blockerTitle),
      debugLabel: 'dependencies.remove',
      undo: () async {
        await repo.add(blockedId, blockerId, 'blocked_by');
      },
    );
    return true;
  }
}
