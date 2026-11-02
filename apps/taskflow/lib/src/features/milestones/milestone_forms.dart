/// The milestone form (O-11) and the panel that links a project's tasks to a
/// milestone.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/forms/changed_value.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../di/life_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart';
import 'milestone_actions.dart';
import 'milestones_providers.dart';

/// Longest milestone name.
const int milestoneNameMaxLength = 120;

/// Longest milestone description.
const int milestoneDescriptionMaxLength = 500;

/// Opens the form to add a milestone to [projectId], or to edit [milestone].
Future<MilestoneRow?> openMilestoneForm(
  BuildContext context, {
  required String projectId,
  MilestoneRow? milestone,
}) {
  final l10n = context.l10n;
  return showTfPanel<MilestoneRow>(
    context,
    title: milestone == null ? l10n.milesFormTitleNew : l10n.milesFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.milesFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => MilestoneForm(projectId: projectId, milestone: milestone),
  );
}

class MilestoneForm extends ConsumerStatefulWidget {
  const MilestoneForm({super.key, required this.projectId, this.milestone});

  final String projectId;
  final MilestoneRow? milestone;

  @override
  ConsumerState<MilestoneForm> createState() => _MilestoneFormState();
}

class _MilestoneFormState extends ConsumerState<MilestoneForm> {
  late final TextEditingController _name =
      TextEditingController(text: widget.milestone?.name ?? '');
  late final TextEditingController _description =
      TextEditingController(text: widget.milestone?.description ?? '');
  late LocalDate? _due = widget.milestone?.dueDate;
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _dirty {
    final m = widget.milestone;
    return _name.text != (m?.name ?? '') ||
        _description.text != (m?.description ?? '') ||
        _due != m?.dueDate;
  }

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final name = _name.text.trim();
    final error = name.isEmpty
        ? l10n.milesErrorNameRequired
        : name.length > milestoneNameMaxLength
            ? l10n.milesErrorTooLong(milestoneNameMaxLength)
            : null;
    setState(() => _nameError = error);
    if (error != null) return false;
    final repo = ref.read(milestoneRepositoryProvider);
    final navigator = Navigator.of(context);
    final existing = widget.milestone;
    final description = _description.text.trim();
    setState(() => _saving = true);
    MilestoneRow? saved;
    final ok = await runWrite(
      context,
      ref,
      where: 'milestones.save',
      write: () async {
        saved = existing == null
            ? await repo.create(
                projectId: widget.projectId,
                name: name,
                description: description.isEmpty ? null : description,
                dueDate: _due,
              )
            : await repo.update(
                existing.id,
                name: changed(name, existing.name),
                description: changed(
                  description.isEmpty ? null : description,
                  existing.description,
                ),
                dueDate: changed(_due, existing.dueDate),
              );
      },
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (!ok) return false;
    navigator.pop(saved);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final c = TfColorSet.of(context);
    final editing = widget.milestone != null;
    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                TfFormField(
                  label: l10n.milesFieldName,
                  errorText: _nameError,
                  child: TfTextField(
                    controller: _name,
                    autofocus: true,
                    semanticLabel: l10n.milesFieldName,
                    hasError: _nameError != null,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _nameError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.milesFieldDescription,
                  markerText: l10n.milesOptional,
                  child: TfTextArea(
                    controller: _description,
                    semanticLabel: l10n.milesFieldDescription,
                    reserveErrorSpace: false,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        milestoneDescriptionMaxLength,
                      ),
                    ],
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                TfFormField(
                  label: l10n.milesFieldDue,
                  markerText: l10n.milesOptional,
                  child: TfDateField(
                    value: toTfDate(_due),
                    displayText: _due == null ? null : dateText(context, _due!),
                    hintText: l10n.milesDueHint,
                    semanticLabel: l10n.milesFieldDue,
                    labels: datePickerLabels(context),
                    today: tfToday(today),
                    reserveErrorSpace: false,
                    onChanged: (d) => setState(() => _due = fromTfDate(d)),
                  ),
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderDivider)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s4),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                children: [
                  TfButton.secondary(
                    label: l10n.milesCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  TfButton.primary(
                    label: editing ? l10n.milesFormSave : l10n.milesFormCreate,
                    onPressed: _saving ? null : () => _save(),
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

// ── task linker ─────────────────────────────────────────────────────────

/// Opens the panel that links the tasks of [milestone]'s project to it.
Future<void> openMilestoneTasks(BuildContext context, MilestoneRow milestone) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: l10n.milesTasksTitle(milestone.name),
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.milesTasksResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => MilestoneTasksPanel(milestone: milestone),
  );
}

class MilestoneTasksPanel extends ConsumerStatefulWidget {
  const MilestoneTasksPanel({super.key, required this.milestone});

  final MilestoneRow milestone;

  @override
  ConsumerState<MilestoneTasksPanel> createState() =>
      _MilestoneTasksPanelState();
}

class _MilestoneTasksPanelState extends ConsumerState<MilestoneTasksPanel> {
  late final MilestoneActions _actions = MilestoneActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final tasks = ref.watch(linkableTasksProvider(widget.milestone.id));
    return tasks.when(
      skipLoadingOnReload: true,
      loading: () => Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: TfSkeleton(
          semanticLabel: l10n.commonLoading,
          child: const TfSkeletonLines(lines: 4),
        ),
      ),
      error: (_, __) => Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: TfErrorState.component(
          title: l10n.milesTasksErrorTitle,
          message: l10n.milesLoadError,
          retryLabel: l10n.milesRetry,
          onRetry: () =>
              ref.invalidate(linkableTasksProvider(widget.milestone.id)),
        ),
      ),
      data: (rows) {
        if (rows.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: Text(
              key: const ValueKey('milestone-tasks-empty'),
              l10n.milesTasksEmpty,
              style: theme.textTheme.bodyLarge,
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(TfSpacing.s5),
          children: [
            Text(
              l10n.milesTasksHelp,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            for (final r in rows)
              Padding(
                key: ValueKey('linkable-${r.task.id}'),
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: TfSpacing.s3,
                  runSpacing: TfSpacing.s1,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.task.title, style: theme.textTheme.bodyMedium),
                          if (r.otherMilestone != null)
                            Text(
                              l10n.milesTaskElsewhere(r.otherMilestone!),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    r.linkedHere
                        ? TfButton.secondary(
                            label: l10n.milesUnlinkTask(r.task.title),
                            onPressed: () => _actions.unlinkTask(r.task.id),
                          )
                        : TfButton.tertiary(
                            label: l10n.milesLinkTask(r.task.title),
                            onPressed: () => _actions.linkTask(
                              widget.milestone.id,
                              r.task.id,
                            ),
                          ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
