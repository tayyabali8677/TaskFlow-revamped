/// The seam between the note screens and the rich text package (P5-T01).
///
/// Everything the editor screen needs from a rich text editor is here: the
/// document as Delta JSON (the stored format, `delta_v1`), its plain text, the
/// toolbar commands, undo and redo, and a widget. Only `quill_note_editor.dart`
/// imports `flutter_quill`; replacing the package means writing another
/// implementation of this class, not touching the screens or the data.
library;

import 'package:flutter/widgets.dart';

/// Inline and block formats the toolbar can toggle.
enum NoteFormat {
  bold,
  italic,
  heading1,
  heading2,
  bullets,
  numbers,
  checklist,
  quote,
  code,
}

/// What a link card points at (`taskflow://note/<id>`, `taskflow://task/<id>`).
enum NoteCardKind { note, task }

/// Builds the link card shown in the document for a note or task id.
typedef NoteCardBuilder = Widget Function(
    BuildContext context, NoteCardKind kind, String id);

abstract class NoteEditorController extends ChangeNotifier {
  /// The document as Delta JSON text (what is stored in `notes.body`).
  String get deltaJson;

  /// The document's text, one line per block.
  String get plainText;

  /// Replaces the whole document without reporting a content change. Used to
  /// load the stored body; never call it while the person has unsaved typing.
  void loadDelta(String deltaJson);

  /// Notified when the person (or a command) changes the document, not when
  /// [loadDelta] does. Selection and format changes notify the controller
  /// itself instead.
  Listenable get contentChanges;

  FocusNode get focusNode;

  bool get canUndo;
  bool get canRedo;
  void undo();
  void redo();

  /// Whether [format] applies at the caret or selection.
  bool isActive(NoteFormat format);
  void toggle(NoteFormat format);

  void insertDivider();
  void insertCard(NoteCardKind kind, String id);

  /// Links the selection to [url]; with no selection the address itself is
  /// inserted as the link text. A blank [url] removes the link.
  void applyLink(String url);

  /// Whether the selection is on a link.
  bool get hasLink;

  /// The link under the selection, if any.
  String? get linkUnderSelection;

  /// The editing surface. [cardBuilder] draws link cards; [placeholder] shows
  /// in an empty document.
  Widget buildEditor(
    BuildContext context, {
    required String placeholder,
    required String semanticLabel,
    required NoteCardBuilder cardBuilder,
    bool autofocus = false,
  });
}

/// Makes a controller. A provider so tests can inject a lighter one.
typedef NoteEditorControllerFactory = NoteEditorController Function();
