/// The area form (03 O-08): name, colour, description. Shown inline in the list
/// on desktop and in a sheet on Android (S-27); the content is the same.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../projects/entity_style.dart';

const int areaNameMaxLength = 80;

/// Opens the form in a bottom sheet (Android). Resolves with the saved row.
Future<AreaRow?> showAreaSheet(BuildContext context, {AreaRow? area}) {
  final l10n = context.l10n;
  return showTfSheet<AreaRow>(
    context,
    dismissLabel: l10n.commonClose,
    title: area == null ? l10n.areasFormTitleNew : l10n.areasFormTitleEdit,
    builder: (ctx) => AreaForm(
      area: area,
      onDone: (saved) => Navigator.of(ctx).pop(saved),
      onCancel: () => Navigator.of(ctx).maybePop(),
    ),
  );
}

class AreaForm extends ConsumerStatefulWidget {
  const AreaForm({
    super.key,
    this.area,
    required this.onDone,
    required this.onCancel,
  });

  final AreaRow? area;

  /// Called with the saved row after a successful write.
  final ValueChanged<AreaRow> onDone;
  final VoidCallback onCancel;

  @override
  ConsumerState<AreaForm> createState() => _AreaFormState();
}

class _AreaFormState extends ConsumerState<AreaForm> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late String? _colour;
  String? _nameError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.area?.name ?? '');
    _description = TextEditingController(text: widget.area?.description ?? '');
    _colour = widget.area?.colour;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _name.text != (widget.area?.name ?? '') ||
      _description.text != (widget.area?.description ?? '') ||
      _colour != widget.area?.colour;

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final name = _name.text.trim();
    final error = name.isEmpty
        ? l10n.areasErrorNameRequired
        : name.length > areaNameMaxLength
            ? l10n.areasErrorNameTooLong(areaNameMaxLength)
            : null;
    setState(() => _nameError = error);
    if (error != null) return false;

    final repo = ref.read(areaRepositoryProvider);
    final description = _description.text.trim();
    final existing = widget.area;
    // New areas go last.
    final position =
        existing == null ? (await repo.list()).length : existing.position;
    if (!mounted) return false;
    setState(() => _saving = true);
    AreaRow? saved;
    final ok = await runWrite(
      context,
      ref,
      where: 'area.save',
      write: () async {
        saved = existing == null
            ? await repo.create(
                name: name,
                colour: _colour,
                description: description.isEmpty ? null : description,
                position: position,
              )
            : await repo.update(
                existing.id,
                name: Value(name),
                colour: Value(_colour),
                description: Value(description.isEmpty ? null : description),
              );
      },
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (!ok || saved == null) return false;
    widget.onDone(saved!);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TfFormField(
              label: l10n.areasFieldName,
              errorText: _nameError,
              child: TfTextField(
                controller: _name,
                autofocus: true,
                semanticLabel: l10n.areasFieldName,
                hasError: _nameError != null,
                reserveErrorSpace: false,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() => _nameError = null),
                onSubmitted: (_) => _save(),
              ),
            ),
            TfFormField(
              label: l10n.areasFieldColour,
              markerText: l10n.areasFieldOptional,
              child: TfColourField(
                value: entityColour(_colour),
                semanticLabel: l10n.areasFieldColour,
                pickerLabel: l10n.areasFieldColour,
                closeLabel: l10n.commonClose,
                hintText: l10n.projectsColourNone,
                reserveErrorSpace: false,
                nameOf: (c) => colourName(l10n, c),
                onChanged: (c) => setState(() => _colour = c.key),
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
            TfFormField(
              label: l10n.areasFieldDescription,
              markerText: l10n.areasFieldOptional,
              child: TfTextArea(
                controller: _description,
                semanticLabel: l10n.areasFieldDescription,
                reserveErrorSpace: false,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: TfSpacing.s5),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                TfButton.primary(
                  label: widget.area == null
                      ? l10n.areasFormCreate
                      : l10n.areasFormSave,
                  onPressed: _saving ? null : () => _save(),
                ),
                TfButton.secondary(
                  label: l10n.areasCancel,
                  onPressed: widget.onCancel,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
