/// A parsed note body and everything derived from it.
///
/// Plain text, word count, excerpt, headings, checklist progress and links are
/// all **derived** (`docs/specs/04-SYNC-READINESS.md` class 3): the
/// repository stores the body and nothing computed from it, so two devices
/// can never disagree about a word count.
library;

import 'delta_text.dart';
import 'excerpt.dart';
import 'link_extractor.dart';
import 'word_count.dart';

/// A heading found in a note, for an outline.
final class NoteHeading {
  const NoteHeading({required this.level, required this.text});
  final int level;
  final String text;
}

/// Ticked and total checklist items.
final class ChecklistProgress {
  const ChecklistProgress({required this.done, required this.total});
  final int done;
  final int total;

  bool get isComplete => total > 0 && done == total;

  /// Whole percent, rounded down; 0 when there are no items.
  int get percent => total == 0 ? 0 : done * 100 ~/ total;
}

final class NoteDocument {
  NoteDocument._(this.blocks);

  /// Parses [body] stored with [format].
  ///
  /// `delta_v1` is read as Delta JSON and a malformed body throws
  /// [FormatException]. Any other format tag is read as plain text, so a note
  /// written by a future version still shows its words rather than failing.
  factory NoteDocument.parse(String body, {String format = bodyFormatDeltaV1}) {
    if (format == bodyFormatDeltaV1) {
      return NoteDocument._(parseDeltaBlocks(body));
    }
    return NoteDocument.fromPlainText(body);
  }

  /// Like [parse] but returns null instead of throwing.
  static NoteDocument? tryParse(String body,
      {String format = bodyFormatDeltaV1}) {
    try {
      return NoteDocument.parse(body, format: format);
    } on FormatException {
      return null;
    }
  }

  factory NoteDocument.fromPlainText(String text) => NoteDocument._(
        List.unmodifiable([
          for (final line in text.replaceAll('\r\n', '\n').split('\n'))
            NoteBlock(kind: BlockKind.paragraph, text: line),
        ]),
      );

  final List<NoteBlock> blocks;

  /// The text of every block joined by newlines, trailing blank lines
  /// removed. Dividers and embeds contribute nothing.
  late final String plainText = _plainText();

  late final int wordCount = countWords(plainText);

  /// True when there is nothing to show: no text and no divider.
  late final bool isEmpty = plainText.trim().isEmpty &&
      !blocks.any((b) => b.kind == BlockKind.divider) &&
      !blocks.any((b) => b.refs.isNotEmpty);

  late final List<NoteHeading> headings = List.unmodifiable([
    for (final b in blocks)
      if (b.kind == BlockKind.heading && b.text.trim().isNotEmpty)
        NoteHeading(level: b.level, text: b.text.trim()),
  ]);

  late final ChecklistProgress checklist = () {
    var done = 0;
    var total = 0;
    for (final b in blocks) {
      if (b.kind != BlockKind.checklist) continue;
      total++;
      if (b.checked) done++;
    }
    return ChecklistProgress(done: done, total: total);
  }();

  late final NoteLinks links = extractLinks(blocks);

  String excerpt({int maxLength = defaultExcerptLength}) =>
      buildExcerpt(plainText, maxLength: maxLength);

  String _plainText() {
    final lines = <String>[
      for (final b in blocks)
        if (b.kind != BlockKind.divider) b.text,
    ];
    while (lines.isNotEmpty && lines.last.trim().isEmpty) {
      lines.removeLast();
    }
    return lines.join('\n');
  }
}
