/// The folder picker (O-51) and move picker: choose a folder by its path, or
/// the top level. Used to move a note and to nest a folder on a phone, where
/// there is no drag (S-53).
library;

import 'package:flutter/widgets.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../projects/entity_style.dart';

/// What the picker returns: [id] null is the top level.
typedef FolderChoice = ({String? id});

/// Opens the picker over [tree]. Folders in [exclude] are not offered (a
/// folder cannot go inside itself or one of its subfolders). Resolves null
/// when dismissed.
Future<FolderChoice?> pickFolder(
  BuildContext anchor, {
  required FolderTree tree,
  required List<NoteFolderData> folders,
  required String title,
  Set<String> exclude = const {},
  String? current,
}) {
  final l10n = anchor.l10n;
  final labels = TfEntityPickerLabels(
    searchHint: l10n.notesPickerSearch,
    searchLabel: l10n.notesPickerSearchLabel,
    noResults: l10n.notesPickerNoResults,
    emptyOptions: l10n.notesPickerEmpty,
    pickerLabel: title,
    closeLabel: l10n.commonClose,
    loadingLabel: l10n.commonLoading,
    doneLabel: l10n.notesPickerDone,
    clearLabel: l10n.notesFolderTopLevel,
  );
  final byId = {for (final f in folders) f.id: f};
  return showTfAdaptivePicker<FolderChoice>(
    anchor,
    semanticLabel: title,
    closeLabel: l10n.commonClose,
    title: title,
    builder: (ctx, close) => TfEntityPickerPanel<String>(
      options: [
        for (final node in tree.flatten())
          if (!exclude.contains(node.id))
            TfEntityOption(
              value: node.id,
              label: tree.pathNames(node.id).join(' / '),
              color: entityColour(byId[node.id]?.colour),
            ),
      ],
      selected: [if (current != null) current],
      labels: labels,
      onChanged: (v) => close((id: v.isEmpty ? null : v.first)),
    ),
  );
}
