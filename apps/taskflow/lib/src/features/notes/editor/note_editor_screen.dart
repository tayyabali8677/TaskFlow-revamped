/// One note on its own route (`/notes/:id`, S-52). The target of
/// `taskflow://note/<id>`. The editor itself is [NoteEditorView]; this adds
/// the way back.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import 'note_editor_view.dart';

class NoteEditorScreen extends StatelessWidget {
  const NoteEditorScreen({super.key, required this.noteId});

  final String noteId;

  void _back(BuildContext context) {
    final navigator = Navigator.of(context);
    // Goes through the editor's unsaved-changes guard when there is a page
    // to pop; a deep link has none, so it lands on the notes list.
    navigator.maybePop().then((popped) {
      if (!popped && context.mounted) const NotesRoute().go(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, TfSpacing.s3, gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfButton.tertiary(
              label: l10n.neditBack,
              onPressed: () => _back(context),
            ),
          ),
          Expanded(
            child: NoteEditorView(
              noteId: noteId,
              onLeave: () => _back(context),
            ),
          ),
        ],
      ),
    );
  }
}
