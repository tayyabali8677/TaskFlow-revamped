/// The field editor and its option editor (S-89 overlays): name, type (fixed
/// once created), the choices of a select, the label and action of a button,
/// and whether gallery cards show the field.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../di/p7_providers.dart';
import '../../l10n/l10n.dart';
import 'custom_fields_providers.dart';
import 'custom_fields_screen.dart';

Future<void> showFieldEditor(
  BuildContext context, {
  required List<FieldView> existing,
  FieldView? field,
}) {
  return showTfDialog<void>(
    context,
    barrierLabel: context.l10n.cfieldCancel,
    builder: (_) => TfDismissOnEscape(
      child: _FieldEditor(existing: existing, field: field),
    ),
  );
}

String actionLabel(AppLocalizations l10n, ButtonAction a) => switch (a) {
      ButtonAction.complete => l10n.cfieldActionComplete,
      ButtonAction.notify => l10n.cfieldActionNotify,
      ButtonAction.log => l10n.cfieldActionLog,
      ButtonAction.duplicate => l10n.cfieldActionDuplicate,
    };

class _FieldEditor extends ConsumerStatefulWidget {
  const _FieldEditor({required this.existing, this.field});

  final List<FieldView> existing;
  final FieldView? field;

  @override
  ConsumerState<_FieldEditor> createState() => _FieldEditorState();
}

class _FieldEditorState extends ConsumerState<_FieldEditor> {
  late final TextEditingController _name =
      TextEditingController(text: widget.field?.name ?? '');
  final _option = TextEditingController();
  final _buttonLabel = TextEditingController();
  late CustomFieldKind _kind = widget.field?.kind ?? CustomFieldKind.text;
  late List<String> _options = [...?widget.field?.options];
  late ButtonAction _action = widget.field?.button?.action ?? ButtonAction.log;
  late bool _onCards = widget.field?.showsOnCards ?? true;
  String? _nameError;
  String? _optionError;
  String? _labelError;
  bool _busy = false;
  bool _failed = false;

  bool get _editing => widget.field != null;

  @override
  void initState() {
    super.initState();
    _buttonLabel.text = widget.field?.button?.label ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _option.dispose();
    _buttonLabel.dispose();
    super.dispose();
  }

  void _addOption() {
    final l10n = context.l10n;
    final t = _option.text.trim();
    if (t.isEmpty) return;
    if (_options.contains(t)) {
      setState(() => _optionError = l10n.cfieldErrorOptionTaken);
      return;
    }
    setState(() {
      _options = [..._options, t];
      _option.clear();
      _optionError = null;
    });
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final nameProblem = validateFieldName(
      l10n,
      _name.text,
      widget.existing,
      exceptId: widget.field?.id,
    );
    var optionsJson = '[]';
    String? labelProblem;
    String? optionProblem;
    if (_kind == CustomFieldKind.select) {
      final pending = _option.text.trim();
      final all = [..._options, if (pending.isNotEmpty) pending];
      if (all.isEmpty) optionProblem = l10n.cfieldErrorOptionsRequired;
      optionsJson = encodeSelectOptions(all);
    } else if (_kind == CustomFieldKind.button) {
      if (_buttonLabel.text.trim().isEmpty) {
        labelProblem = l10n.cfieldErrorButtonLabel;
      }
      optionsJson =
          ButtonSpec(action: _action, label: _buttonLabel.text.trim()).encode();
    }
    if (nameProblem != null || labelProblem != null || optionProblem != null) {
      setState(() {
        _nameError = nameProblem;
        _labelError = labelProblem;
        _optionError = optionProblem;
      });
      return;
    }
    final repo = ref.read(customFieldRepositoryProvider);
    final reporter = ref.read(errorReporterProvider);
    final views = _onCards ? '[]' : '["detail"]';
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final existing = widget.field;
      if (existing == null) {
        await repo.createField(
          name: _name.text,
          fieldType: _kind.dbValue,
          optionsJson: optionsJson,
          visibleViewsJson: views,
        );
      } else {
        await repo.updateField(
          existing.id,
          name: Value(_name.text),
          optionsJson: Value(
            existing.kind == CustomFieldKind.select ||
                    existing.kind == CustomFieldKind.button
                ? optionsJson
                : existing.row.optionsJson,
          ),
          visibleViewsJson: Value(views),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'cfield.save');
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
    return TfDialog(
      title: _editing ? l10n.cfieldEditTitle : l10n.cfieldNewTitle,
      busy: _busy,
      busyLabel: l10n.cfieldSaving,
      errorText: _failed ? l10n.cfieldSaveFailed : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.cfieldNameLabel,
            errorText: _nameError,
            reserveErrorSpace: false,
            child: TfTextField(
              controller: _name,
              autofocus: true,
              hasError: _nameError != null,
              reserveErrorSpace: false,
              semanticLabel: l10n.cfieldNameLabel,
              onSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          TfFormField(
            label: l10n.cfieldTypeLabel,
            helpText: _editing ? l10n.cfieldTypeFixed : null,
            reserveErrorSpace: false,
            child: TfSelect<CustomFieldKind>(
              semanticLabel: l10n.cfieldTypeLabel,
              sheetTitle: l10n.cfieldTypeLabel,
              emptyMessage: l10n.cfieldTypeUnknown,
              value: _kind,
              options: [
                for (final k in CustomFieldKind.values)
                  TfSelectOption(value: k, label: kindLabel(l10n, k)),
              ],
              onChanged: _editing ? null : (k) => setState(() => _kind = k),
              disabledReason: _editing ? l10n.cfieldTypeFixed : null,
            ),
          ),
          if (_kind == CustomFieldKind.select) ...[
            const SizedBox(height: TfSpacing.s4),
            TfFormField(
              label: l10n.cfieldOptionsLabel,
              errorText: _optionError,
              reserveErrorSpace: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: TfSpacing.s2,
                    runSpacing: TfSpacing.s2,
                    children: [
                      for (final o in _options)
                        TfChip.removable(
                          label: o,
                          removeLabel: l10n.cfieldRemoveOption(o),
                          onRemove: () => setState(
                            () => _options = [
                              for (final x in _options)
                                if (x != o) x,
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  TfTextField(
                    controller: _option,
                    hintText: l10n.cfieldOptionHint,
                    semanticLabel: l10n.cfieldOptionHint,
                    hasError: _optionError != null,
                    reserveErrorSpace: false,
                    onSubmitted: (_) => _addOption(),
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IntrinsicWidth(
                      child: TfButton.secondary(
                        label: l10n.cfieldOptionAdd,
                        onPressed: _addOption,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_kind == CustomFieldKind.button) ...[
            const SizedBox(height: TfSpacing.s4),
            TfFormField(
              label: l10n.cfieldButtonLabel,
              errorText: _labelError,
              reserveErrorSpace: false,
              child: TfTextField(
                controller: _buttonLabel,
                hasError: _labelError != null,
                reserveErrorSpace: false,
                semanticLabel: l10n.cfieldButtonLabel,
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
            TfFormField(
              label: l10n.cfieldButtonAction,
              reserveErrorSpace: false,
              child: TfSelect<ButtonAction>(
                semanticLabel: l10n.cfieldButtonAction,
                sheetTitle: l10n.cfieldButtonAction,
                emptyMessage: l10n.cfieldTypeUnknown,
                value: _action,
                options: [
                  for (final a in ButtonAction.values)
                    TfSelectOption(value: a, label: actionLabel(l10n, a)),
                ],
                onChanged: (a) => setState(() => _action = a),
              ),
            ),
          ],
          const SizedBox(height: TfSpacing.s4),
          TfCheckbox(
            value: _onCards,
            label: l10n.cfieldShowOnCards,
            onChanged: (v) => setState(() => _onCards = v ?? true),
          ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.cfieldCancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('cfield-save'),
          label: l10n.cfieldSave,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
