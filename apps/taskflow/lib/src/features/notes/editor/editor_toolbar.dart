/// The formatting toolbar of the note editor (S-52): every control has a
/// localised name, a tooltip through the button, and a keyboard path. On
/// Android it sits above the keyboard (the screen puts it at the bottom of the
/// resizing body); on desktop it sits above the text.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import 'note_editor_controller.dart';

class EditorToolbar extends StatelessWidget {
  const EditorToolbar({
    super.key,
    required this.controller,
    required this.onLink,
    required this.onInsertNote,
    required this.onInsertTask,
    required this.scrollable,
  });

  final NoteEditorController controller;
  final VoidCallback onLink;
  final VoidCallback onInsertNote;
  final VoidCallback onInsertTask;

  /// A single scrolling row (Android, above the keyboard) rather than a
  /// wrapping block.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        Widget fmt(NoteFormat f, IconData icon, String label) => _ToggleButton(
              icon: icon,
              label: label,
              active: controller.isActive(f),
              onPressed: () => controller.toggle(f),
            );
        final buttons = <Widget>[
          fmt(NoteFormat.bold, Icons.format_bold, l10n.neditBold),
          fmt(NoteFormat.italic, Icons.format_italic, l10n.neditItalic),
          fmt(
            NoteFormat.heading1,
            Icons.looks_one_outlined,
            l10n.neditHeading1,
          ),
          fmt(
            NoteFormat.heading2,
            Icons.looks_two_outlined,
            l10n.neditHeading2,
          ),
          fmt(
            NoteFormat.bullets,
            Icons.format_list_bulleted,
            l10n.neditBullets,
          ),
          fmt(
            NoteFormat.numbers,
            Icons.format_list_numbered,
            l10n.neditNumbers,
          ),
          fmt(NoteFormat.checklist, Icons.checklist, l10n.neditChecklist),
          fmt(NoteFormat.quote, Icons.format_quote, l10n.neditQuote),
          fmt(NoteFormat.code, Icons.code, l10n.neditCode),
          TfIconButton(
            icon: Icons.horizontal_rule,
            semanticLabel: l10n.neditDivider,
            onPressed: controller.insertDivider,
          ),
          _ToggleButton(
            icon: Icons.link,
            label: l10n.neditLink,
            active: controller.hasLink,
            onPressed: onLink,
          ),
          TfIconButton(
            icon: Icons.note_add_outlined,
            semanticLabel: l10n.neditInsertNote,
            onPressed: onInsertNote,
          ),
          TfIconButton(
            icon: Icons.task_alt,
            semanticLabel: l10n.neditInsertTask,
            onPressed: onInsertTask,
          ),
          TfIconButton(
            icon: Icons.undo,
            semanticLabel: l10n.neditUndo,
            onPressed: controller.canUndo ? controller.undo : null,
          ),
          TfIconButton(
            icon: Icons.redo,
            semanticLabel: l10n.neditRedo,
            onPressed: controller.canRedo ? controller.redo : null,
          ),
        ];
        return Semantics(
          container: true,
          label: l10n.neditToolbar,
          child: FocusTraversalGroup(
            child: scrollable
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: buttons),
                  )
                : Wrap(spacing: TfSpacing.s1, runSpacing: 0, children: buttons),
          ),
        );
      },
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      selected: active,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: active ? c.surfaceSubtle : Colors.transparent,
          borderRadius: BorderRadius.circular(TfRadius.md),
        ),
        child: TfIconButton(
          icon: icon,
          semanticLabel: label,
          onPressed: onPressed,
        ),
      ),
    );
  }
}
