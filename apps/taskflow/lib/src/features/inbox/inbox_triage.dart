/// What triage does to Inbox tasks (S-03): one object for the screen, the
/// triage panel, the keyboard and the swipes, so they all share one write path.
///
/// Every field change goes through `TaskActions.applyPatch` (one transaction,
/// previous values captured, guarded Undo, precise failure report), the same
/// path the Tasks list and its bulk bar use. Nothing here touches the database.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../projects/projects_providers.dart';
import '../tags/tags_providers.dart';
import '../tasks/task_actions.dart';
import '../tasks/task_pickers.dart';

class InboxTriage {
  InboxTriage(this.ref, this.actions);

  final WidgetRef ref;
  final TaskActions actions;

  LocalDate get today => ref.read(todayProvider);

  Future<bool> setDue(Set<String> ids, LocalDate? date) => actions.applyPatch(
        ids,
        TaskPatch(dueDate: PatchValue(date)),
        message: (l10n, n) => l10n.tasklistDueSet(n),
      );

  Future<bool> dueToday(Set<String> ids) => setDue(ids, today);

  Future<bool> dueTomorrow(Set<String> ids) => setDue(ids, today.addDays(1));

  Future<bool> setPriority(Set<String> ids, Priority priority) =>
      actions.applyPatch(
        ids,
        TaskPatch(priority: PatchValue(priority)),
        message: (l10n, n) => l10n.tasklistPrioritySet(n),
      );

  Future<bool> moveToProject(Set<String> ids, String? projectId) =>
      actions.applyPatch(
        ids,
        TaskPatch(projectId: PatchValue(projectId)),
        message: (l10n, n) => l10n.tasklistProjectSet(n),
      );

  Future<bool> someday(Set<String> ids) => actions.applyPatch(
        ids,
        const TaskPatch(isSomeday: PatchValue(true)),
        message: (l10n, n) => l10n.tasklistSomedaySet(n),
      );

  Future<bool> complete(Set<String> ids) => actions.applyPatch(
        ids,
        const TaskPatch(status: PatchValue(TaskStatus.completed)),
        message: (l10n, n) => l10n.tasklistBulkCompleted(n),
      );

  Future<bool> delete(Set<String> ids) => actions.delete(ids);

  /// Pickers: each anchors to [anchor] and applies to [ids] when a choice is
  /// made. Returns whether a write succeeded (false for cancel).
  Future<bool> pickDue(
    BuildContext anchor,
    Set<String> ids, {
    LocalDate? current,
  }) async {
    final picked = await pickDueDate(anchor, today: today, current: current);
    if (picked == null) return false;
    return setDue(ids, picked.date);
  }

  Future<bool> pickPriorityFor(BuildContext anchor, Set<String> ids) async {
    final picked = await pickPriorities(anchor, current: {}, multiple: false);
    if (picked == null || picked.values.isEmpty) return false;
    return setPriority(ids, picked.values.first);
  }

  Future<bool> pickProjectFor(
    BuildContext anchor,
    Set<String> ids, {
    String? current,
  }) async {
    final projects = await ref.read(projectsAllProvider.future);
    if (!anchor.mounted) return false;
    final picked =
        await pickProject(anchor, projects: projects, current: current);
    if (picked == null) return false;
    return moveToProject(ids, picked.id);
  }

  Future<bool> addTag(BuildContext anchor, Set<String> ids) async {
    final tags = await ref.read(tagsAllProvider.future);
    if (!anchor.mounted) return false;
    final id = await pickTag(anchor, tags: tags, title: anchor.l10n.inboxTag);
    if (id == null) return false;
    return actions.changeTag(ids, id, add: true);
  }
}
