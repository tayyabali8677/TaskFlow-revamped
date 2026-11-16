/// The project form (03 O-07): name, area, colour, icon, description, status.
///
/// Opens in the adaptive panel: a side drawer on wide windows, a full route on
/// narrow ones. Leaving with unsaved edits asks first (03 section 7.2).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../areas/areas_providers.dart';
import '../templates/templates_actions.dart';
import 'entity_style.dart';
import 'starter_templates.dart';

/// Longest project name accepted.
const int projectNameMaxLength = 120;

/// Opens the form to create a project, or to edit [project]. [areaId] preselects
/// the area of a new project. Resolves with the saved row, or null.
Future<ProjectRow?> openProjectForm(
  BuildContext context,
  WidgetRef ref, {
  ProjectRow? project,
  String? areaId,
}) {
  final l10n = context.l10n;
  final outer = context;
  return showTfPanel<ProjectRow>(
    context,
    title: project == null
        ? l10n.projectsFormTitleNew
        : l10n.projectsFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.projectsFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => ProjectForm(
      project: project,
      initialAreaId: areaId,
      // P16-K4: a new project can begin from a built-in template instead.
      // Offered only while nothing is typed, so closing the form loses
      // nothing; the picker and the apply dialog then open over the screen
      // that opened the form.
      onStartFromTemplate: project != null
          ? null
          : () async {
              await Navigator.of(ctx).maybePop();
              if (!outer.mounted) return;
              final chosen = await showStarterTemplatePicker(outer);
              if (chosen == null || !outer.mounted) return;
              await TemplatesActions(outer, ref).use(chosen);
            },
    ),
  );
}

class ProjectForm extends ConsumerStatefulWidget {
  const ProjectForm({
    super.key,
    this.project,
    this.initialAreaId,
    this.onStartFromTemplate,
  });

  final ProjectRow? project;
  final String? initialAreaId;

  /// Shown on a new project until something is typed: closes the form and
  /// offers the starter templates.
  final VoidCallback? onStartFromTemplate;

  @override
  ConsumerState<ProjectForm> createState() => _ProjectFormState();
}

/// What the "no area" option's value is inside the select.
const String _noArea = '';

class _ProjectFormState extends ConsumerState<ProjectForm> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late String _areaId;
  late String? _colour;
  late String? _icon;
  late ProjectStatus _status;
  String? _nameError;
  String? _areaError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _name = TextEditingController(text: p?.name ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _areaId = p?.areaId ?? widget.initialAreaId ?? _noArea;
    _colour = p?.colour;
    _icon = p?.icon;
    _status = p?.projectStatus ?? ProjectStatus.active;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _dirty {
    final p = widget.project;
    return _name.text != (p?.name ?? '') ||
        _description.text != (p?.description ?? '') ||
        _areaId != (p?.areaId ?? widget.initialAreaId ?? _noArea) ||
        _colour != p?.colour ||
        _icon != p?.icon ||
        _status != (p?.projectStatus ?? ProjectStatus.active);
  }

  /// Validates, writes, and closes the panel. Returns whether it saved.
  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final name = _name.text.trim();
    String? nameError;
    if (name.isEmpty) {
      nameError = l10n.projectsErrorNameRequired;
    } else if (name.length > projectNameMaxLength) {
      nameError = l10n.projectsErrorNameTooLong(projectNameMaxLength);
    }
    setState(() {
      _nameError = nameError;
      _areaError = null;
    });
    if (nameError != null) return false;

    final repo = ref.read(projectRepositoryProvider);
    final navigator = Navigator.of(context);
    final area = _areaId == _noArea ? null : _areaId;
    final description = _description.text.trim();
    final existing = widget.project;
    setState(() => _saving = true);
    ProjectRow? saved;
    var areaGone = false;
    final ok = await runWrite(
      context,
      ref,
      where: 'project.save',
      write: () async {
        try {
          saved = existing == null
              ? await repo.create(
                  name: name,
                  areaId: area,
                  colour: _colour,
                  icon: _icon,
                  description: description.isEmpty ? null : description,
                  status: _status,
                )
              : await repo.update(
                  existing.id,
                  name: Value(name),
                  areaId: Value(area),
                  colour: Value(_colour),
                  icon: Value(_icon),
                  description: Value(description.isEmpty ? null : description),
                  status: Value(_status),
                );
        } on ArgumentError catch (e) {
          // The only ArgumentError a valid form can still raise: the chosen
          // area was deleted (on this or another device) while it was open.
          if (e.name == 'areaId') {
            areaGone = true;
            return;
          }
          rethrow;
        }
      },
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (areaGone) {
      setState(() => _areaError = l10n.projectsErrorAreaGone);
      return false;
    }
    if (!ok) return false;
    navigator.pop(saved);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final areas = ref.watch(areasAllProvider).value ?? const <AreaRow>[];
    final editing = widget.project != null;
    final areaOptions = [
      TfSelectOption<String>(value: _noArea, label: l10n.projectsAreaNone),
      for (final a in areas) TfSelectOption<String>(value: a.id, label: a.name),
    ];
    final statusLabels = {
      ProjectStatus.active: l10n.projectsStatusActive,
      ProjectStatus.paused: l10n.projectsStatusPaused,
      ProjectStatus.completed: l10n.projectsStatusCompleted,
      ProjectStatus.archived: l10n.projectsStatusArchived,
    };
    final dirty = _dirty;

    return UnsavedGuard(
      dirty: dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                if (widget.onStartFromTemplate != null && !dirty) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TfButton.tertiary(
                      key: const ValueKey('project-form-from-template'),
                      label: l10n.projectsStartersFromTemplate,
                      onPressed: widget.onStartFromTemplate,
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s3),
                ],
                TfFormField(
                  label: l10n.projectsFieldName,
                  errorText: _nameError,
                  child: TfTextField(
                    controller: _name,
                    autofocus: true,
                    semanticLabel: l10n.projectsFieldName,
                    hasError: _nameError != null,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _nameError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.projectsFieldArea,
                  errorText: _areaError,
                  child: TfSelect<String>(
                    options: areaOptions,
                    value: areaOptions.any((o) => o.value == _areaId)
                        ? _areaId
                        : _noArea,
                    semanticLabel: l10n.projectsFieldArea,
                    sheetTitle: l10n.projectsFieldArea,
                    emptyMessage: l10n.projectsAreaNone,
                    hasError: _areaError != null,
                    reserveErrorSpace: false,
                    onChanged: (v) => setState(() {
                      _areaId = v;
                      _areaError = null;
                    }),
                  ),
                ),
                TfFormField(
                  label: l10n.projectsFieldColour,
                  markerText: l10n.projectsFieldOptional,
                  child: TfColourField(
                    value: entityColour(_colour),
                    semanticLabel: l10n.projectsFieldColour,
                    pickerLabel: l10n.projectsFieldColour,
                    closeLabel: l10n.commonClose,
                    hintText: l10n.projectsColourNone,
                    reserveErrorSpace: false,
                    nameOf: (c) => colourName(l10n, c),
                    onChanged: (c) => setState(() => _colour = c.key),
                  ),
                ),
                TfFormField(
                  label: l10n.projectsFieldIcon,
                  markerText: l10n.projectsFieldOptional,
                  child: TfIconField(
                    value: _icon,
                    semanticLabel: l10n.projectsFieldIcon,
                    pickerLabel: l10n.projectsFieldIcon,
                    closeLabel: l10n.commonClose,
                    hintText: l10n.projectsIconNone,
                    reserveErrorSpace: false,
                    nameOf: (k) => iconName(l10n, k),
                    onChanged: (k) => setState(() => _icon = k),
                  ),
                ),
                TfFormField(
                  label: l10n.projectsFieldDescription,
                  markerText: l10n.projectsFieldOptional,
                  child: TfTextArea(
                    controller: _description,
                    semanticLabel: l10n.projectsFieldDescription,
                    reserveErrorSpace: false,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                TfFormField(
                  label: l10n.projectsFieldStatus,
                  child: TfSelect<ProjectStatus>(
                    options: [
                      for (final s in ProjectStatus.values)
                        TfSelectOption(value: s, label: statusLabels[s]!),
                    ],
                    value: _status,
                    semanticLabel: l10n.projectsFieldStatus,
                    sheetTitle: l10n.projectsFieldStatus,
                    emptyMessage: l10n.projectsFieldStatus,
                    reserveErrorSpace: false,
                    onChanged: (v) => setState(() => _status = v),
                  ),
                ),
              ],
            ),
          ),
          _Footer(
            saveLabel:
                editing ? l10n.projectsFormSave : l10n.projectsFormCreate,
            cancelLabel: l10n.projectsCancel,
            saving: _saving,
            onSave: _save,
            onCancel: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.saveLabel,
    required this.cancelLabel,
    required this.saving,
    required this.onSave,
    required this.onCancel,
  });

  final String saveLabel;
  final String cancelLabel;
  final bool saving;
  final Future<bool> Function() onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return DecoratedBox(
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
            TfButton.secondary(label: cancelLabel, onPressed: onCancel),
            TfButton.primary(
              label: saveLabel,
              onPressed: saving ? null : () => onSave(),
            ),
          ],
        ),
      ),
    );
  }
}
