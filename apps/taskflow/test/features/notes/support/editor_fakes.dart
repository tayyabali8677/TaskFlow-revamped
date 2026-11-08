/// Test doubles for the note editor: a plain-text controller (so most tests
/// do not need the rich text package) and a store that fails on demand.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_view.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_controller.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// A [NoteEditorController] over a plain `TextField`. Typing goes through the
/// widget (`tester.enterText`) or [type].
class PlainTestEditorController extends NoteEditorController {
  PlainTestEditorController() {
    _text.addListener(_onText);
  }

  final TextEditingController _text = TextEditingController();
  final ChangeNotifier _content = ChangeNotifier();
  final FocusNode _focus = FocusNode();
  var _loading = false;

  /// What the field holds right now, as a test sees it.
  String get text => _text.text;

  void _onText() {
    if (_loading) return;
    _content.notifyListeners();
    notifyListeners();
  }

  /// Types [value] as the person would (replaces the text).
  void type(String value) => _text.text = value;

  @override
  Listenable get contentChanges => _content;

  @override
  FocusNode get focusNode => _focus;

  @override
  String get deltaJson => deltaFromPlainText(_text.text);

  @override
  String get plainText => _text.text;

  @override
  void loadDelta(String deltaJson) {
    _loading = true;
    _text.text = NoteDocument.parse(deltaJson).plainText;
    _loading = false;
    notifyListeners();
  }

  @override
  bool get canUndo => false;
  @override
  bool get canRedo => false;
  @override
  void undo() {}
  @override
  void redo() {}
  @override
  bool isActive(NoteFormat format) => false;
  @override
  void toggle(NoteFormat format) {}
  @override
  void insertDivider() {}
  @override
  void insertCard(NoteCardKind kind, String id) =>
      _text.text = '${_text.text}taskflow://${kind.name}/$id';
  @override
  void applyLink(String url) => _text.text = '${_text.text}$url';
  @override
  bool get hasLink => false;
  @override
  String? get linkUnderSelection => null;

  @override
  Widget buildEditor(
    BuildContext context, {
    required String placeholder,
    required String semanticLabel,
    required NoteCardBuilder cardBuilder,
    bool autofocus = false,
  }) =>
      TextField(
        key: const ValueKey('plain-body'),
        controller: _text,
        focusNode: _focus,
        maxLines: null,
        decoration: InputDecoration(hintText: placeholder),
      );

  @override
  void dispose() {
    _text.dispose();
    _content.dispose();
    _focus.dispose();
    super.dispose();
  }
}

/// A store over the real one that can fail a chosen save, or all of them.
class FlakyStore implements NoteEditorStore {
  FlakyStore(this.inner);

  final NoteEditorStore inner;

  /// 1-based numbers of the saves that throw.
  final Set<int> failOn = {};
  bool failAll = false;

  /// Throw [NoteSaveRejected] (a retry cannot help) instead of a plain error.
  bool rejected = false;
  int attempts = 0;
  final List<({String title, String body, VersionReason reason})> written = [];

  @override
  Future<NoteRow?> load(String id) => inner.load(id);

  @override
  Future<void> save(
    String id, {
    required String title,
    required String body,
    VersionReason reason = VersionReason.autosave,
    String? baseBody,
  }) async {
    attempts++;
    if (failAll || failOn.contains(attempts)) {
      if (rejected) throw const NoteSaveRejected('gone');
      throw StateError('disk is full');
    }
    await inner.save(
      id,
      title: title,
      body: body,
      reason: reason,
      baseBody: baseBody,
    );
    written.add((title: title, body: body, reason: reason));
  }
}

/// Shows the editor on the first note in the database once it is known.
class FirstNoteEditor extends ConsumerStatefulWidget {
  const FirstNoteEditor({super.key});

  @override
  ConsumerState<FirstNoteEditor> createState() => _FirstNoteEditorState();
}

class _FirstNoteEditorState extends ConsumerState<FirstNoteEditor> {
  String? _id;

  @override
  void initState() {
    super.initState();
    ref.read(noteRepositoryProvider).list().then((all) {
      if (mounted) setState(() => _id = all.first.id);
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: _id == null
            ? const SizedBox.shrink()
            : NoteEditorView(noteId: _id!),
      );
}
