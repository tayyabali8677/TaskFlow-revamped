/// Search normalisation shared by every text search (tasks, notes, palette).
///
/// One function, [foldText], is applied to BOTH the indexed text and the
/// query, so the two always agree. It is pure Dart: SQLite's own folding knows
/// only ASCII (LIKE) or a fixed Latin table (FTS5), and not Arabic or Urdu.
///
/// What it does:
///
/// * Unicode lower-casing (Cyrillic, Greek and accented capitals).
/// * Latin diacritics removed (`é` to `e`, `ñ` to `n`), so Spanish text is
///   found without typing accents and typed accents still match.
/// * Arabic and Urdu: tashkeel (the short-vowel and other marks U+064B to
///   U+065F, dagger alef U+0670) and tatweel U+0640 removed; alef with hamza
///   or madda and alef wasla become bare alef; Arabic yeh, alef maksura, Farsi
///   yeh and yeh barree become one yeh; Arabic kaf and Persian keheh become one
///   kaf; teh marbuta and the Urdu and Persian heh forms become one heh.
/// * Zero-width joiner and non-joiner removed (Urdu and Persian typing
///   inserts them inconsistently).
/// * Arabic-Indic and Persian digits become ASCII digits.
///
/// CJK text is left as it is: Chinese has no case or marks, and substring
/// search (the trigram index, or [String.contains]) needs no segmentation.
library;

const Map<String, String> _latinGroups = {
  'àáâãäåāăą': 'a',
  'çćĉċč': 'c',
  'ďđ': 'd',
  'èéêëēĕėęě': 'e',
  'ĝğġģ': 'g',
  'ìíîïĩīĭį': 'i',
  'ñńņň': 'n',
  'òóôõöøōŏő': 'o',
  'ŕŗř': 'r',
  'śŝşš': 's',
  'ţťŧ': 't',
  'ùúûüũūŭůűų': 'u',
  'ýÿŷ': 'y',
  'źżž': 'z',
};

final Map<int, String> _latin = {
  for (final e in _latinGroups.entries)
    for (final r in e.key.runes) r: e.value,
};

/// What [rune] (already lower-cased) folds to: `null` to drop it, the same
/// rune's string when it is unchanged.
String? _foldLowered(int rune) {
  if (rune < 0x80) return String.fromCharCode(rune);
  // Combining marks of decomposed (NFD) text, as macOS and iOS paste it.
  if (rune >= 0x0300 && rune <= 0x036F) return null;
  // Full-width forms a Chinese input method types, and the ideographic space.
  if (rune >= 0xFF01 && rune <= 0xFF5E) {
    final ascii = rune - 0xFEE0;
    return String.fromCharCode(
        ascii >= 0x41 && ascii <= 0x5A ? ascii + 32 : ascii);
  }
  if (rune == 0x3000) return ' ';
  if ((rune >= 0x064B && rune <= 0x065F) ||
      rune == 0x0670 ||
      rune == 0x0640 ||
      rune == 0x200C ||
      rune == 0x200D) {
    return null;
  }
  switch (rune) {
    case 0x0622 || 0x0623 || 0x0625 || 0x0671:
      return 'ا';
    case 0x0649 || 0x064A || 0x06CC || 0x06D2:
      return 'ی';
    case 0x0643 || 0x06A9:
      return 'ک';
    case 0x0629 || 0x06C1 || 0x06BE || 0x06D5 || 0x06C3:
      return 'ه';
  }
  if (rune >= 0x0660 && rune <= 0x0669) {
    return String.fromCharCode(0x30 + rune - 0x0660);
  }
  if (rune >= 0x06F0 && rune <= 0x06F9) {
    return String.fromCharCode(0x30 + rune - 0x06F0);
  }
  return _latin[rune] ?? String.fromCharCode(rune);
}

String _lower(int rune) => String.fromCharCode(rune).toLowerCase();

/// Case- and variant-insensitive form of [input] for matching and sorting.
String foldText(String input) {
  final out = StringBuffer();
  for (final rune in input.runes) {
    if (rune < 0x80) {
      out.write(
        rune >= 0x41 && rune <= 0x5A
            ? String.fromCharCode(rune + 32)
            : String.fromCharCode(rune),
      );
      continue;
    }
    for (final low in _lower(rune).runes) {
      final f = _foldLowered(low);
      if (f != null) out.write(f);
    }
  }
  return out.toString();
}

/// [foldText] of a text together with where each folded code unit came from,
/// so a match found in [text] can be shown in the original.
final class FoldedText {
  FoldedText._(this.text, this._starts, this._ends, this.source);

  /// The folded text.
  final String text;

  /// The text it was made from.
  final String source;

  final List<int> _starts;
  final List<int> _ends;

  /// The range of [source] that produced the folded range `[start, end)`
  /// (`start < end`). A whole character is never split.
  (int, int) sourceRange(int start, int end) =>
      (_starts[start], _ends[end - 1]);
}

/// Folds [source] like [foldText] and remembers the offsets.
FoldedText foldWithOffsets(String source) {
  final out = StringBuffer();
  final starts = <int>[];
  final ends = <int>[];
  var offset = 0;
  for (final rune in source.runes) {
    final width = rune > 0xFFFF ? 2 : 1;
    final String piece;
    if (rune < 0x80) {
      piece = String.fromCharCode(
        rune >= 0x41 && rune <= 0x5A ? rune + 32 : rune,
      );
    } else {
      final b = StringBuffer();
      for (final low in _lower(rune).runes) {
        final f = _foldLowered(low);
        if (f != null) b.write(f);
      }
      piece = b.toString();
    }
    for (var i = 0; i < piece.length; i++) {
      starts.add(offset);
      ends.add(offset + width);
    }
    out.write(piece);
    offset += width;
  }
  return FoldedText._(out.toString(), starts, ends, source);
}
