/// The third pane of the notes screen: the selected note, in the editor.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'editor/note_editor_view.dart';
import 'notes_providers.dart';

class NotePane extends ConsumerWidget {
  const NotePane({super.key, required this.noteId});

  final String? noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final id = noteId;
    if (id == null) {
      return Center(
        child: Text(
          l10n.notesPaneEmpty,
          key: const ValueKey('note-pane-empty'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(color: c.textSecondary),
        ),
      );
    }
    // Keyed by the note, so switching notes writes the old one and opens the
    // new one with a clean save state.
    return KeyedSubtree(
      key: const ValueKey('note-pane'),
      child: NoteEditorView(
        key: ValueKey('editor-$id'),
        noteId: id,
        embedded: true,
        onLeave: () => ref.read(selectedNoteProvider.notifier).select(null),
      ),
    );
  }
}
