/// Everything the templates screen writes. Built-in templates are never
/// changed or deleted (the repository refuses); they are copied. Delete has a
/// guarded Undo. Using a template is one transaction in `TemplateApplier`:
/// the outcome is "created" or "nothing was created", never half.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/notes_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../projects/undo_toaster.dart';
import 'apply_dialog.dart';
import 'template_editor.dart';

class TemplatesActions {
  /// Repositories are read once, here: an action ends after the row that
  /// started it may be gone, when `ref` can no longer be used.
  TemplatesActions(this.context, this.ref)
      : _repo = ref.read(templateRepositoryProvider),
        _applier = ref.read(templateApplierProvider);

  final BuildContext context;
  final WidgetRef ref;

  final TemplateRepository _repo;
  final TemplateApplier _applier;

  Future<bool> create(TemplateKind kind) async {
    final result = await showTemplateEditor(context, kind: kind);
    if (result == null || !context.mounted) return false;
    return runWrite(
      context,
      ref,
      where: 'templates.create',
      write: () async {
        await _repo.create(
          kind: kind.name,
          name: result.name,
          emoji: result.emoji,
          description: result.description,
          items: result.items,
        );
      },
    );
  }

  Future<bool> edit(TemplateRow template) async {
    final items = await _repo.itemsOf(template.id);
    if (!context.mounted) return false;
    final result = await showTemplateEditor(
      context,
      kind: TemplateKind.tryParse(template.kind) ?? TemplateKind.task,
      template: template,
      items: items,
    );
    if (result == null || !context.mounted) return false;
    return runWrite(
      context,
      ref,
      where: 'templates.update',
      write: () async {
        await _repo.update(
          template.id,
          name: result.name == template.name
              ? const Value.absent()
              : Value(result.name),
          emoji: result.emoji == template.emoji
              ? const Value.absent()
              : Value(result.emoji),
          description: result.description == template.description
              ? const Value.absent()
              : Value(result.description),
        );
        await _repo.setItems(template.id, result.items);
      },
    );
  }

  Future<bool> duplicate(TemplateRow template) {
    final name = context.l10n.templatesCopyName(template.name);
    return runWrite(
      context,
      ref,
      where: 'templates.duplicate',
      write: () async {
        await _repo.duplicate(template.id, name: name);
      },
    );
  }

  Future<bool> delete(TemplateRow template) async {
    final l10n = context.l10n;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.templatesDeleteTitle(template.name),
      message: l10n.templatesDeleteBody,
      confirmLabel: l10n.templatesDeleteConfirm,
      cancelLabel: l10n.templatesDeleteKeep,
    );
    if (!confirmed || !context.mounted) return false;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    SubtreeCounts? result;
    final ok = await runWrite(
      context,
      ref,
      where: 'templates.delete',
      write: () async => result = await repo.delete(template.id),
    );
    if (!ok) return false;
    final hlc = result?.deleteHlc;
    toaster.show(
      message: l10n.templatesDeletedToast,
      debugLabel: 'templates.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => hlc != null,
        undo: () => mapRestoreErrors(
          () => repo.restore(template.id, expectedHlc: hlc!),
        ),
      ),
    );
    return true;
  }

  /// Asks for the start date and target, then creates everything or nothing.
  Future<void> use(TemplateRow template) async {
    final items = await _repo.itemsOf(template.id);
    if (!context.mounted) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final applier = _applier;
    final done = await showApplyDialog(
      context,
      template: template,
      items: items,
      apply: (choice) => applier.apply(
        template.id,
        startDate: choice.startDate,
        projectId: choice.projectId,
        projectName: choice.projectName,
        areaId: choice.areaId,
      ),
    );
    if (done == null || !context.mounted) return;
    final projectId = done.projectId;
    scope?.showToast(
      TfToastData(
        message: projectId != null
            ? l10n.templatesAppliedProject(
                done.milestoneIds.length,
                done.taskIds.length,
              )
            : l10n.templatesAppliedTasks(done.taskIds.length),
        dismissLabel: l10n.commonDismiss,
        actionLabel: projectId != null ? l10n.templatesOpenProject : null,
        onAction: projectId != null
            ? () {
                if (context.mounted) ProjectDetailRoute(projectId).go(context);
              }
            : null,
      ),
    );
  }
}
