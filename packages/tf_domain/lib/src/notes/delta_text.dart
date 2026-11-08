/// A pure-Dart reader for the canonical note body format, Delta JSON.
///
/// Decision D-2 stores a note body as Delta JSON text with
/// `body_format = 'delta_v1'`. Delta is plain JSON, so this reader needs no
/// Flutter and no editor package: swapping the editor (P5-T01) cannot change
/// what word count, excerpt or link extraction see, as long as the stored
/// document stays Delta.
///
/// ### The subset understood
///
/// A body is a JSON list of ops. A text op is `{"insert": "text"}` with
/// optional `"attributes"`. Block formatting rides on the **newline** that
/// ends a line:
///
/// | Attribute on the newline | Block |
/// |---|---|
/// | `header: 1..6` | heading |
/// | `list: bullet` / `ordered` | list item (`indent: n` for nesting) |
/// | `list: checked` / `unchecked` | checklist item |
/// | `blockquote: true` | quote |
/// | `code-block: true` (or a language name) | code |
///
/// Inline `link: "<url>"` on text. Embeds are `{"insert": {"divider": "hr"}}`
/// (a block on its own), and the link cards `{"insert": {"note": "<id>"}}`
/// and `{"insert": {"task": "<id>"}}` (decision D-1b). Any other embed (an
/// image, say) is kept out of the text and ignored.
///
/// Anything that is not a list of ops, or has an op that is not a map with an
/// `insert`, is rejected with a [FormatException]: a half-read note must not
/// produce a plausible-looking word count.
library;

import 'dart:convert';

/// The `body_format` value for Delta JSON.
const String bodyFormatDeltaV1 = 'delta_v1';

/// The body of a brand new note: one empty line.
const String emptyDeltaBody = '[{"insert":"\\n"}]';

enum BlockKind {
  paragraph,
  heading,
  bullet,
  ordered,
  checklist,
  quote,
  code,
  divider,
}

/// A reference from a note to another note or a task.
final class NoteRef {
  const NoteRef(this.kind, this.id);

  /// `note` or `task`.
  final String kind;
  final String id;

  @override
  bool operator ==(Object other) =>
      other is NoteRef && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);

  @override
  String toString() => 'taskflow://$kind/$id';
}

/// One line-level block of a note.
final class NoteBlock {
  const NoteBlock({
    required this.kind,
    this.text = '',
    this.level = 0,
    this.indent = 0,
    this.checked = false,
    this.hrefs = const [],
    this.refs = const [],
  });

  final BlockKind kind;

  /// The block's visible text, without embeds.
  final String text;

  /// Heading level 1..6 for [BlockKind.heading], otherwise 0.
  final int level;

  /// Nesting depth for list items.
  final int indent;

  /// For [BlockKind.checklist]: whether the box is ticked.
  final bool checked;

  /// Every `link` attribute value in the block, in order.
  final List<String> hrefs;

  /// Link-card embeds in the block, in order.
  final List<NoteRef> refs;
}

/// Parses [body] (Delta JSON text) into blocks. Throws [FormatException] when
/// it is not a well-formed Delta.
List<NoteBlock> parseDeltaBlocks(String body) {
  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException catch (e) {
    throw FormatException('note body is not valid JSON: ${e.message}');
  }
  if (decoded is! List<Object?>) {
    throw const FormatException('note body must be a JSON list of ops');
  }
  return _parseOps(decoded);
}

/// Builds a Delta body from plain text, one paragraph per line.
String deltaFromPlainText(String text) {
  final normalised = text.replaceAll('\r\n', '\n');
  final withNewline = normalised.endsWith('\n') ? normalised : '$normalised\n';
  return jsonEncode([
    {'insert': withNewline},
  ]);
}

List<NoteBlock> _parseOps(List<Object?> ops) {
  final blocks = <NoteBlock>[];
  final text = StringBuffer();
  var hrefs = <String>[];
  var refs = <NoteRef>[];

  void endLine(Map<String, Object?> attrs) {
    final list = attrs['list'];
    final header = attrs['header'];
    final BlockKind kind;
    var level = 0;
    var checked = false;
    if (header is int && header >= 1 && header <= 6) {
      kind = BlockKind.heading;
      level = header;
    } else if (list == 'bullet') {
      kind = BlockKind.bullet;
    } else if (list == 'ordered') {
      kind = BlockKind.ordered;
    } else if (list == 'checked' || list == 'unchecked') {
      kind = BlockKind.checklist;
      checked = list == 'checked';
    } else if (attrs['blockquote'] == true) {
      kind = BlockKind.quote;
    } else if (attrs['code-block'] != null && attrs['code-block'] != false) {
      kind = BlockKind.code;
    } else {
      kind = BlockKind.paragraph;
    }
    final indent = attrs['indent'];
    blocks.add(
      NoteBlock(
        kind: kind,
        text: text.toString(),
        level: level,
        indent: indent is int && indent > 0 ? indent : 0,
        checked: checked,
        hrefs: hrefs,
        refs: refs,
      ),
    );
    text.clear();
    hrefs = <String>[];
    refs = <NoteRef>[];
  }

  bool lineHasContent() =>
      text.isNotEmpty || hrefs.isNotEmpty || refs.isNotEmpty;

  for (final op in ops) {
    if (op is! Map<String, Object?> || !op.containsKey('insert')) {
      throw FormatException('not a Delta op (${op.runtimeType})');
    }
    final insert = op['insert'];
    final rawAttrs = op['attributes'];
    final Map<String, Object?> attrs = rawAttrs is Map<String, Object?>
        ? rawAttrs
        : const <String, Object?>{};

    if (insert is String) {
      final parts = insert.split('\n');
      for (var i = 0; i < parts.length; i++) {
        final segment = parts[i];
        if (segment.isNotEmpty) {
          text.write(segment);
          final link = attrs['link'];
          if (link is String && link.isNotEmpty) hrefs.add(link);
        }
        if (i < parts.length - 1) endLine(attrs);
      }
    } else if (insert is Map<String, Object?>) {
      if (insert.containsKey('divider')) {
        if (lineHasContent()) endLine(const <String, Object?>{});
        blocks.add(const NoteBlock(kind: BlockKind.divider));
      } else if (insert['note'] is String) {
        refs.add(NoteRef('note', insert['note']! as String));
      } else if (insert['task'] is String) {
        refs.add(NoteRef('task', insert['task']! as String));
      }
      // Any other embed contributes no text.
    } else {
      throw FormatException('unsupported insert (${insert.runtimeType})');
    }
  }

  if (lineHasContent()) endLine(const <String, Object?>{});
  return List.unmodifiable(blocks);
}
