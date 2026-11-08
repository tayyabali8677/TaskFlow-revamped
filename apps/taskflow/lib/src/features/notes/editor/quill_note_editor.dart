/// `flutter_quill` behind [NoteEditorController] (P5-T01 decision: Quill's
/// document model is Delta, which is exactly what `notes.body` stores).
///
/// This is the only file that imports the package. The toolbar is ours (built
/// from `context.l10n` and tf_ui buttons), so the package's own strings are
/// not used; its localisation delegate is still added for the editor's
/// context menu.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as q;

import 'note_editor_controller.dart';

const String _dividerType = 'divider';

class QuillNoteEditorController extends NoteEditorController {
  QuillNoteEditorController({String? deltaJson, this.onOpenLink})
      : _quill = q.QuillController(
          document: _documentOf(deltaJson),
          selection: const TextSelection.collapsed(offset: 0),
        ),
        _focus = FocusNode(debugLabel: 'note body') {
    _watch();
    _quill.addListener(notifyListeners);
  }

  /// Called with the address of a link the person opened in the text. The
  /// host decides what may be opened (see `openableNoteLink`); without it a
  /// link does nothing.
  final void Function(String url)? onOpenLink;

  final q.QuillController _quill;
  final FocusNode _focus;
  final ChangeNotifier _content = ChangeNotifier();
  final ScrollController _scroll = ScrollController();
  var _quietUntilDocumentChanges = false;

  static q.Document _documentOf(String? deltaJson) {
    if (deltaJson == null || deltaJson.trim().isEmpty) return q.Document();
    try {
      final decoded = jsonDecode(deltaJson);
      if (decoded is List) {
        // A Delta is valid for the reader without its final newline (or as an
        // empty list); the editor's document model needs one.
        if (decoded.isEmpty) return q.Document();
        final last = decoded.last;
        final lastText = last is Map ? last['insert'] : null;
        final ops = List<Object?>.of(decoded);
        if (lastText is! String || !lastText.endsWith('\n')) {
          ops.add(<String, Object?>{'insert': '\n'});
        }
        return q.Document.fromJson(ops);
      }
    } catch (_) {
      // A body that is not Delta is shown as text, never dropped.
    }
    return q.Document()..insert(0, deltaJson);
  }

  StreamSubscription<q.DocChange>? _changes;

  void _watch() {
    _changes?.cancel();
    _changes = _quill.document.changes.listen((change) {
      if (_quietUntilDocumentChanges) return;
      _content.notifyListeners();
    });
  }

  @override
  Listenable get contentChanges => _content;

  @override
  FocusNode get focusNode => _focus;

  @override
  String get deltaJson => jsonEncode(_quill.document.toDelta().toJson());

  @override
  String get plainText => _quill.document.toPlainText().trimRight();

  @override
  void loadDelta(String deltaJson) {
    _quietUntilDocumentChanges = true;
    try {
      _quill.document = _documentOf(deltaJson);
      _watch();
      _quill.updateSelection(
        const TextSelection.collapsed(offset: 0),
        q.ChangeSource.local,
      );
    } finally {
      _quietUntilDocumentChanges = false;
    }
    notifyListeners();
  }

  @override
  bool get canUndo => _quill.hasUndo;

  @override
  bool get canRedo => _quill.hasRedo;

  @override
  void undo() => _quill.undo();

  @override
  void redo() => _quill.redo();

  q.Attribute<Object?> _attribute(NoteFormat f) => switch (f) {
        NoteFormat.bold => q.Attribute.bold,
        NoteFormat.italic => q.Attribute.italic,
        NoteFormat.heading1 => q.Attribute.h1,
        NoteFormat.heading2 => q.Attribute.h2,
        NoteFormat.bullets => q.Attribute.ul,
        NoteFormat.numbers => q.Attribute.ol,
        NoteFormat.checklist => q.Attribute.unchecked,
        NoteFormat.quote => q.Attribute.blockQuote,
        NoteFormat.code => q.Attribute.codeBlock,
      };

  @override
  bool isActive(NoteFormat format) {
    final attrs = _quill.getSelectionStyle().attributes;
    final a = _attribute(format);
    if (format == NoteFormat.checklist) {
      final v = attrs[q.Attribute.list.key]?.value;
      return v == 'checked' || v == 'unchecked';
    }
    final found = attrs[a.key];
    return found != null && found.value == a.value;
  }

  @override
  void toggle(NoteFormat format) {
    final a = _attribute(format);
    final on = isActive(format);
    _quill.formatSelection(on ? q.Attribute.clone(a, null) : a);
  }

  int get _caret => _quill.selection.isValid ? _quill.selection.start : 0;

  @override
  void insertDivider() {
    final at = _caret;
    _quill.replaceText(
      at,
      _quill.selection.isValid ? _quill.selection.end - at : 0,
      const q.BlockEmbed(_dividerType, 'hr'),
      TextSelection.collapsed(offset: at + 1),
    );
  }

  @override
  void insertCard(NoteCardKind kind, String id) {
    final at = _caret;
    _quill.replaceText(
      at,
      _quill.selection.isValid ? _quill.selection.end - at : 0,
      q.Embeddable(kind.name, id),
      TextSelection.collapsed(offset: at + 1),
    );
  }

  @override
  void applyLink(String url) {
    final value = url.trim();
    if (value.isEmpty) {
      _quill.formatSelection(q.Attribute.clone(q.Attribute.link, null));
      return;
    }
    final sel = _quill.selection;
    if (!sel.isValid || sel.isCollapsed) {
      final at = _caret;
      _quill.replaceText(
        at,
        0,
        value,
        TextSelection.collapsed(offset: at + value.length),
      );
      _quill.formatText(at, value.length, q.LinkAttribute(value));
    } else {
      _quill.formatSelection(q.LinkAttribute(value));
    }
  }

  @override
  bool get hasLink => linkUnderSelection != null;

  @override
  String? get linkUnderSelection {
    final v =
        _quill.getSelectionStyle().attributes[q.Attribute.link.key]?.value;
    return v is String && v.isNotEmpty ? v : null;
  }

  @override
  Widget buildEditor(
    BuildContext context, {
    required String placeholder,
    required String semanticLabel,
    required NoteCardBuilder cardBuilder,
    bool autofocus = false,
  }) {
    return Localizations.override(
      context: context,
      delegates: const [q.FlutterQuillLocalizations.delegate],
      child: Semantics(
        label: semanticLabel,
        container: true,
        child: q.QuillEditor(
          controller: _quill,
          focusNode: _focus,
          scrollController: _scroll,
          config: q.QuillEditorConfig(
            placeholder: placeholder,
            autoFocus: autofocus,
            padding: const EdgeInsets.symmetric(vertical: 8),
            onLaunchUrl: (url) => onOpenLink?.call(url),
            // Content this build cannot draw (an image from a newer version,
            // say) stays in the document and in what is saved.
            unknownEmbedBuilder: _UnknownEmbed(),
            embedBuilders: [
              _DividerEmbed(),
              _CardEmbed(NoteCardKind.note, cardBuilder),
              _CardEmbed(NoteCardKind.task, cardBuilder),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    _quill.removeListener(notifyListeners);
    _quill.dispose();
    _content.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }
}

class _UnknownEmbed extends q.EmbedBuilder {
  @override
  String get key => 'unknown';

  @override
  Widget build(BuildContext context, q.EmbedContext embedContext) =>
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 4),
        child: Icon(Icons.extension_off_outlined, size: 18),
      );
}

class _DividerEmbed extends q.EmbedBuilder {
  @override
  String get key => _dividerType;

  @override
  Widget build(BuildContext context, q.EmbedContext embedContext) =>
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Divider(height: 1),
      );
}

class _CardEmbed extends q.EmbedBuilder {
  _CardEmbed(this.kind, this.builder);

  final NoteCardKind kind;
  final NoteCardBuilder builder;

  @override
  String get key => kind.name;

  @override
  bool get expanded => false;

  @override
  Widget build(BuildContext context, q.EmbedContext embedContext) {
    final data = embedContext.node.value.data;
    return builder(context, kind, data is String ? data : '$data');
  }
}
