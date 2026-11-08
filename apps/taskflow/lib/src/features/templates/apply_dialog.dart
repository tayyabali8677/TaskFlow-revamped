/// Using a template (O-31): a start date, and for a task template an optional
/// project, for a project template a name and an optional area. The dialog
/// shows what will be created before anything is, and the outcome is whole or
/// nothing: it stays open with an error line when the write fails, and says
/// plainly that nothing was created.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../areas/areas_providers.dart';
import '../projects/projects_providers.dart';
import '../tasks/task_pickers.dart';

/// What the person chose.
typedef ApplyChoice = ({
  LocalDate startDate,
  String? projectId,
  String? projectName,
  String? areaId,
});

/// Applies the choice; throws when nothing could be created.
typedef ApplyCallback = Future<TemplateApplication> Function(
    ApplyChoice choice);

/// Opens the dialog for [template] with its [items]. Resolves the application
/// when it was created, null when cancelled.
Future<TemplateApplication?> showApplyDialog(
  BuildContext context, {
  required TemplateRow template,
  required List<TemplateItemRow> items,
  required ApplyCallback apply,
}) =>
    showTfDialog<TemplateApplication>(
      context,
      builder: (ctx) =>
          _ApplyDialog(template: template, items: items, apply: apply),
    );

class _ApplyDialog extends ConsumerStatefulWidget {
  const _ApplyDialog({
    required this.template,
    required this.items,
    required this.apply,
  });

  final TemplateRow template;
  final List<TemplateItemRow> items;
  final ApplyCallback apply;

  @override
  ConsumerState<_ApplyDialog> createState() => _ApplyDialogState();
}

class _ApplyDialogState extends ConsumerState<_ApplyDialog> {
  late LocalDate _start = ref.read(todayProvider);
  final TextEditingController _name = TextEditingController();
  String? _projectId;
  String? _areaId;
  String? _nameError;
  bool _busy = false;
  bool _failed = false;

  bool get _isProject => widget.template.kind == 'project';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final name = _name.text.trim();
    if (_isProject && name.isEmpty) {
      setState(() => _nameError = l10n.templatesApplyNameRequired);
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final done = await widget.apply((
        startDate: _start,
        projectId: _isProject ? null : _projectId,
        projectName: _isProject ? name : null,
        areaId: _isProject ? _areaId : null,
      ));
      if (mounted) Navigator.of(context).pop(done);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final plan = TemplatePlan.resolve(widget.items, _start);
    String date(LocalDate d) =>
        DateFormat.MMMd(locale).format(DateTime(d.year, d.month, d.day));
    final dates = [
      for (final t in plan.tasks) t.dueDate,
      for (final m in plan.milestones) m.dueDate,
    ]..sort();
    final summary = _isProject
        ? l10n.templatesApplyPreviewProject(
            plan.milestones.length,
            plan.tasks.length,
          )
        : l10n.templatesApplyPreviewTasks(plan.tasks.length);
    final range = dates.isEmpty
        ? null
        : dates.first == dates.last
            ? date(dates.first)
            : l10n.templatesApplyRange(date(dates.first), date(dates.last));
    final projects =
        (ref.watch(projectsAllProvider).value ?? const <ProjectRow>[])
            .where((p) => !p.archived)
            .toList();
    final areas = ref.watch(areasAllProvider).value ?? const <AreaRow>[];
    return TfDialog(
      title: l10n.templatesApplyTitle(widget.template.name),
      busy: _busy,
      busyLabel: l10n.templatesApplyBusy,
      errorText: _failed ? l10n.templatesApplyFailed : null,
      maxWidth: 520,
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isProject)
              TfFormField(
                label: l10n.templatesApplyProjectName,
                errorText: _nameError,
                child: TfTextField(
                  controller: _name,
                  autofocus: true,
                  enabled: !_busy,
                  semanticLabel: l10n.templatesApplyProjectName,
                  hasError: _nameError != null,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                  onSubmitted: (_) => _submit(),
                ),
              ),
            TfFormField(
              label: l10n.templatesApplyStart,
              child: Builder(
                builder: (ctx) => TfButton.secondary(
                  label: DateFormat.yMMMEd(locale).format(
                    DateTime(_start.year, _start.month, _start.day),
                  ),
                  onPressed: _busy
                      ? null
                      : () async {
                          final picked = await pickDueDate(
                            ctx,
                            today: ref.read(todayProvider),
                            current: _start,
                          );
                          if (picked?.date != null && mounted) {
                            setState(() => _start = picked!.date!);
                          }
                        },
                ),
              ),
            ),
            if (!_isProject)
              TfFormField(
                label: l10n.templatesApplyProject,
                markerText: l10n.templatesOptional,
                child: TfSelect<String?>(
                  options: [
                    TfSelectOption(
                      value: null,
                      label: l10n.templatesApplyNoProject,
                    ),
                    for (final p in projects)
                      TfSelectOption(value: p.id, label: p.name),
                  ],
                  value: _projectId,
                  hintText: l10n.templatesApplyNoProject,
                  semanticLabel: l10n.templatesApplyProject,
                  sheetTitle: l10n.templatesApplyProject,
                  emptyMessage: l10n.templatesApplyNoProject,
                  reserveErrorSpace: false,
                  onChanged:
                      _busy ? null : (v) => setState(() => _projectId = v),
                ),
              )
            else
              TfFormField(
                label: l10n.templatesApplyArea,
                markerText: l10n.templatesOptional,
                child: TfSelect<String?>(
                  options: [
                    TfSelectOption(
                        value: null, label: l10n.templatesApplyNoArea),
                    for (final a in areas)
                      TfSelectOption(value: a.id, label: a.name),
                  ],
                  value: _areaId,
                  hintText: l10n.templatesApplyNoArea,
                  semanticLabel: l10n.templatesApplyArea,
                  sheetTitle: l10n.templatesApplyArea,
                  emptyMessage: l10n.templatesApplyNoArea,
                  reserveErrorSpace: false,
                  onChanged: _busy ? null : (v) => setState(() => _areaId = v),
                ),
              ),
            const SizedBox(height: TfSpacing.s3),
            Text(summary, key: const ValueKey('apply-summary')),
            if (range != null) Text(range),
          ],
        ),
      ),
      actions: [
        TfButton.secondary(
          label: l10n.notesFormCancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: l10n.templatesApplyConfirm,
          onPressed: _busy ? null : _submit,
        ),
      ],
    );
  }
}
