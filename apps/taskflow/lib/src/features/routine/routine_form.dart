/// The routine item form (03 O-30 style) and the dialog that sets a day's
/// value by typing it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/forms/changed_value.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../di/life_providers.dart';
import '../../l10n/l10n.dart';
import '../habits/habit_labels.dart';
import '../projects/entity_style.dart';

/// Longest item name accepted.
const int routineNameMaxLength = 80;

/// Largest target a counter can have.
const int routineMaxTarget = 9999;

/// Opens the form to create an item, or to edit [item]. Resolves with the
/// saved row, or null.
Future<RoutineItemRow?> openRoutineItemForm(
  BuildContext context, {
  RoutineItemRow? item,
}) {
  final l10n = context.l10n;
  return showTfPanel<RoutineItemRow>(
    context,
    title: item == null ? l10n.routineFormTitleNew : l10n.routineFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.routineFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => RoutineItemForm(item: item),
  );
}

class RoutineItemForm extends ConsumerStatefulWidget {
  const RoutineItemForm({super.key, this.item});

  final RoutineItemRow? item;

  @override
  ConsumerState<RoutineItemForm> createState() => _RoutineItemFormState();
}

class _RoutineItemFormState extends ConsumerState<RoutineItemForm> {
  late final TextEditingController _name;
  late final TextEditingController _target;
  late String _kind;
  late String? _colour;
  late String? _icon;
  String? _nameError;
  String? _targetError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _name = TextEditingController(text: i?.name ?? '');
    _target = TextEditingController(text: '${i?.target ?? 1}');
    _kind = i?.kind ?? 'check';
    _colour = i?.colour;
    _icon = i?.icon;
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  int? get _targetValue {
    final n = int.tryParse(_target.text.trim());
    return n == null || n < 1 || n > routineMaxTarget ? null : n;
  }

  bool get _dirty {
    final i = widget.item;
    return _name.text != (i?.name ?? '') ||
        _kind != (i?.kind ?? 'check') ||
        (_kind == 'counter' && _target.text != '${i?.target ?? 1}') ||
        _colour != i?.colour ||
        _icon != i?.icon;
  }

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final name = _name.text.trim();
    final target = _kind == 'check' ? 1 : _targetValue;
    final nameError = name.isEmpty
        ? l10n.routineErrorNameRequired
        : name.length > routineNameMaxLength
            ? l10n.routineErrorNameTooLong(routineNameMaxLength)
            : null;
    final targetError = target == null ? l10n.routineErrorTarget : null;
    setState(() {
      _nameError = nameError;
      _targetError = targetError;
    });
    if (nameError != null || targetError != null) return false;

    final repo = ref.read(routineRepositoryProvider);
    final navigator = Navigator.of(context);
    final existing = widget.item;
    setState(() => _saving = true);
    RoutineItemRow? saved;
    final ok = await runWrite(
      context,
      ref,
      where: 'routine.save',
      write: () async {
        saved = existing == null
            ? await repo.createItem(
                name: name,
                kind: _kind,
                target: target!,
                icon: _icon,
                colour: _colour,
              )
            : await repo.updateItem(
                existing.id,
                name: changed(name, existing.name),
                kind: changed(_kind, existing.kind),
                target: changed(target!, existing.target),
                icon: changed(_icon, existing.icon),
                colour: changed(_colour, existing.colour),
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
    final editing = widget.item != null;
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
                  label: l10n.routineFieldName,
                  errorText: _nameError,
                  child: TfTextField(
                    controller: _name,
                    autofocus: true,
                    semanticLabel: l10n.routineFieldName,
                    hasError: _nameError != null,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _nameError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.routineFieldKind,
                  child: TfSegmentedControl<String>(
                    segments: [
                      TfSegment(value: 'check', label: l10n.routineKindCheck),
                      TfSegment(
                        value: 'counter',
                        label: l10n.routineKindCounter,
                      ),
                    ],
                    value: _kind,
                    semanticLabel: l10n.routineFieldKind,
                    onChanged: (v) => setState(() => _kind = v),
                  ),
                ),
                if (_kind == 'counter')
                  TfFormField(
                    label: l10n.routineFieldTarget,
                    errorText: _targetError,
                    child: TfTextField(
                      controller: _target,
                      semanticLabel: l10n.routineFieldTarget,
                      hasError: _targetError != null,
                      reserveErrorSpace: false,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (_) => setState(() => _targetError = null),
                    ),
                  ),
                TfFormField(
                  label: l10n.routineFieldIcon,
                  markerText: l10n.routineFieldOptional,
                  child: TfIconField(
                    value: _icon,
                    semanticLabel: l10n.routineFieldIcon,
                    pickerLabel: l10n.routineFieldIcon,
                    closeLabel: l10n.commonClose,
                    hintText: l10n.projectsIconNone,
                    reserveErrorSpace: false,
                    nameOf: (k) => habitIconName(l10n, k),
                    onChanged: (k) => setState(() => _icon = k),
                  ),
                ),
                TfFormField(
                  label: l10n.routineFieldColour,
                  markerText: l10n.routineFieldOptional,
                  child: TfColourField(
                    value: entityColour(_colour),
                    semanticLabel: l10n.routineFieldColour,
                    pickerLabel: l10n.routineFieldColour,
                    closeLabel: l10n.commonClose,
                    hintText: l10n.projectsColourNone,
                    reserveErrorSpace: false,
                    nameOf: (c) => colourName(l10n, c),
                    onChanged: (c) => setState(() => _colour = c.key),
                  ),
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: TfColorSet.of(context).borderDivider),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s4),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                children: [
                  TfButton.secondary(
                    label: l10n.routineCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  TfButton.primary(
                    label:
                        editing ? l10n.routineFormSave : l10n.routineFormCreate,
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

/// Asks for a whole number of at least 0 for [name]. Resolves with it, or null
/// when cancelled.
Future<int?> showSetValueDialog(
  BuildContext context, {
  required String name,
  required int current,
  required int target,
}) =>
    showTfDialog<int>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.commonClose,
      builder: (_) => _SetValueDialog(
        name: name,
        current: current,
        target: target,
      ),
    );

class _SetValueDialog extends StatefulWidget {
  const _SetValueDialog({
    required this.name,
    required this.current,
    required this.target,
  });

  final String name;
  final int current;
  final int target;

  @override
  State<_SetValueDialog> createState() => _SetValueDialogState();
}

class _SetValueDialogState extends State<_SetValueDialog> {
  late final TextEditingController _value =
      TextEditingController(text: '${widget.current}');
  String? _error;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _save() {
    final n = int.tryParse(_value.text.trim());
    if (n == null || n < 0 || n > routineMaxTarget * 10) {
      setState(() => _error = context.l10n.routineErrorValue);
      return;
    }
    Navigator.of(context).pop(n);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: l10n.routineSetValueTitle(widget.name),
      message: l10n.routineSetValueHint(widget.target),
      body: TfFormField(
        label: l10n.routineSetValueField,
        errorText: _error,
        reserveErrorSpace: false,
        child: TfTextField(
          controller: _value,
          autofocus: true,
          semanticLabel: l10n.routineSetValueField,
          hasError: _error != null,
          reserveErrorSpace: false,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.routineCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(label: l10n.routineSetValueSave, onPressed: _save),
      ],
    );
  }
}
