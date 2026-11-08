/// The folder form (O-28): a name and an optional colour.
library;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../projects/entity_style.dart';

/// Longest folder name.
const int folderNameMaxLength = 60;

/// What the form returns.
typedef FolderFormResult = ({String name, String? colour});

/// Opens the form to create a folder (optionally named under [parentName]) or
/// to edit [folder]. Resolves null when cancelled.
Future<FolderFormResult?> showFolderForm(
  BuildContext context, {
  NoteFolderData? folder,
  String? parentName,
}) =>
    showTfDialog<FolderFormResult>(
      context,
      builder: (ctx) => _FolderForm(folder: folder, parentName: parentName),
    );

class _FolderForm extends StatefulWidget {
  const _FolderForm({this.folder, this.parentName});

  final NoteFolderData? folder;
  final String? parentName;

  @override
  State<_FolderForm> createState() => _FolderFormState();
}

class _FolderFormState extends State<_FolderForm> {
  late final TextEditingController _name =
      TextEditingController(text: widget.folder?.name ?? '');
  late String? _colour = widget.folder?.colour;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = context.l10n;
    final name = _name.text.trim();
    final error = name.isEmpty
        ? l10n.notesFolderNameRequired
        : name.length > folderNameMaxLength
            ? l10n.notesFolderNameTooLong(folderNameMaxLength)
            : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop((name: name, colour: _colour));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.folder != null;
    return TfDialog(
      title: editing
          ? l10n.notesFolderFormTitleEdit
          : l10n.notesFolderFormTitleNew,
      message: widget.parentName == null
          ? null
          : l10n.notesFolderFormInside(widget.parentName!),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TfTextField(
            controller: _name,
            autofocus: true,
            semanticLabel: l10n.notesFolderNameField,
            hintText: l10n.notesFolderNameField,
            hasError: _error != null,
            errorText: _error,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.notesFolderColourField,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: TfSpacing.s2),
          TfColourPicker(
            value: TfPaletteColour.fromKey(_colour),
            nameOf: (c) => colourName(l10n, c),
            onChanged: (c) => setState(() => _colour = c.key),
          ),
        ],
      ),
      actions: [
        TfButton.secondary(
          label: l10n.notesFormCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: editing ? l10n.notesFormSave : l10n.notesFolderCreate,
          onPressed: _submit,
        ),
      ],
    );
  }
}
