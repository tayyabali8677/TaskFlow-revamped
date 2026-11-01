/// The bulk actions (S-10): what each button does to the selection.
///
/// Every field change goes through `TaskActions.applyPatch` (one transaction,
/// previous values captured, guarded Undo, precise failure report). Destructive
/// actions confirm with the real counts first. The selection is cleared after
/// a fully successful action; after a failure it is kept so the person can
/// retry or inspect.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/projects_providers.dart';
import '../task_actions.dart';
import '../task_list_providers.dart';
import '../task_pickers.dart';

/// One bulk action's presentation. [run] gets the button's own context so a
/// picker can anchor to it.
class BulkButton {
  const BulkButton(this.icon, this.label, this.run, {this.destructive = false});

  final IconData icon;
  final String label;
  final void Function(BuildContext anchor) run;
  final bool destructive;
}

class BulkOps {
  BulkOps({
    required this.ref,
    required this.actions,
    required this.selected,
    required this.clear,
  });

  final WidgetRef ref;
  final TaskActions actions;

  /// The selected ids now.
  final Set<String> Function() selected;
  final VoidCallback clear;

  Future<void> _after(Future<bool> done) async {
    if (await done) clear();
  }

  /// In the order they appear on the bar. The first three survive on a phone.
  List<BulkButton> buttons(BuildContext context) {
    final l10n = context.l10n;
    return [
      BulkButton(
        TfIcons.check,
        l10n.tasklistBulkComplete,
        (_) => _after(
          actions.applyPatch(
            selected(),
            const TaskPatch(status: PatchValue(TaskStatus.completed)),
            message: (l10n, n) => l10n.tasklistBulkCompleted(n),
          ),
        ),
      ),
      BulkButton(TfIcons.dueDate, l10n.tasklistBulkDue, _due),
      BulkButton(TfIcons.priorityFlag, l10n.tasklistBulkPriority, _priority),
      BulkButton(TfIcons.project, l10n.tasklistBulkProject, _project),
      BulkButton(
        TfIcons.tag,
        l10n.tasklistBulkAddTag,
        (a) => _tag(a, add: true),
      ),
      BulkButton(
        TfIcons.tagOff,
        l10n.tasklistBulkRemoveTag,
        (a) => _tag(a, add: false),
      ),
      BulkButton(
        TfIcons.someday,
        l10n.tasklistBulkSomeday,
        (_) => _after(
          actions.applyPatch(
            selected(),
            const TaskPatch(isSomeday: PatchValue(true)),
            message: (l10n, n) => l10n.tasklistSomedaySet(n),
          ),
        ),
      ),
      BulkButton(
        TfIcons.delete,
        l10n.tasklistBulkDelete,
        (_) => _after(actions.delete(selected())),
        destructive: true,
      ),
    ];
  }

  Future<void> _due(BuildContext anchor) async {
    final picked = await pickDueDate(anchor, today: ref.read(todayProvider));
    if (picked == null) return;
    await _after(
      actions.applyPatch(
        selected(),
        TaskPatch(dueDate: PatchValue(picked.date)),
        message: (l10n, n) => l10n.tasklistDueSet(n),
      ),
    );
  }

  Future<void> _priority(BuildContext anchor) async {
    final picked = await pickPriorities(anchor, current: {}, multiple: false);
    if (picked == null || picked.values.isEmpty) return;
    await _after(
      actions.applyPatch(
        selected(),
        TaskPatch(priority: PatchValue(picked.values.first)),
        message: (l10n, n) => l10n.tasklistPrioritySet(n),
      ),
    );
  }

  Future<void> _project(BuildContext anchor) async {
    final projects = await ref.read(projectsAllProvider.future);
    if (!anchor.mounted) return;
    final picked = await pickProject(anchor, projects: projects);
    if (picked == null) return;
    await _after(
      actions.applyPatch(
        selected(),
        TaskPatch(projectId: PatchValue(picked.id)),
        message: (l10n, n) => l10n.tasklistProjectSet(n),
      ),
    );
  }

  Future<void> _tag(BuildContext anchor, {required bool add}) async {
    final tags = await ref.read(taskListTagsProvider.future);
    if (!anchor.mounted) return;
    final id = await pickTag(
      anchor,
      tags: tags,
      title: add
          ? anchor.l10n.tasklistBulkAddTag
          : anchor.l10n.tasklistBulkRemoveTag,
    );
    if (id == null) return;
    await _after(actions.changeTag(selected(), id, add: add));
  }
}
