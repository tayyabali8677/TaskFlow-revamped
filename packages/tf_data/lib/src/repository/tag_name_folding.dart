/// Name folding for tag uniqueness. Not exported from the package barrel
/// except through [foldTagName] on `TagRepository`'s behaviour.
///
/// Two names clash when their folded forms are equal. The fold is built for
/// English plus Urdu, Persian and Arabic input, where keyboards and pasted
/// text produce visually identical names with different code points:
///
/// * trim, and collapse any run of whitespace (including NBSP) to one space;
/// * drop zero-width joiners/non-joiners, bidi marks, tatweel and Arabic
///   short-vowel marks (U+064B..U+065F, U+0670), none of which change which
///   word a reader sees;
/// * unify letter variants: yeh (U+064A, U+0649, U+06CC), kaf (U+0643,
///   U+06A9) and the heh family (U+0647, U+06C1, U+06BE, U+0629, U+06C0,
///   U+06D5);
/// * map Arabic-Indic and Persian digits to ASCII;
/// * lowercase Latin (Dart's Unicode-aware lowercasing).
///
/// Deliberately NOT folded: hamza/alef forms and distinct letters such as
/// Urdu ٹ or ڈ, which are different letters, not variants.
library;

/// The canonical comparison form of a tag name.
String foldTagName(String name) {
  final out = StringBuffer();
  for (final rune in name.runes) {
    if (_isIgnorable(rune)) continue;
    if (_isSpace(rune)) {
      out.write(' ');
      continue;
    }
    final mapped = _variants[rune];
    if (mapped != null) {
      out.writeCharCode(mapped);
    } else if (rune >= 0x0660 && rune <= 0x0669) {
      out.writeCharCode(0x30 + rune - 0x0660);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      out.writeCharCode(0x30 + rune - 0x06F0);
    } else {
      out.writeCharCode(rune);
    }
  }
  return out
      .toString()
      .toLowerCase()
      .split(' ')
      .where((p) => p.isNotEmpty)
      .join(' ');
}

bool _isIgnorable(int r) =>
    r == 0x200B || // zero width space
    r == 0x200C || // ZWNJ
    r == 0x200D || // ZWJ
    r == 0x200E ||
    r == 0x200F || // LRM, RLM
    r == 0x061C || // Arabic letter mark
    (r >= 0x202A && r <= 0x202E) ||
    (r >= 0x2066 && r <= 0x2069) ||
    r == 0xFEFF ||
    r == 0x0640 || // tatweel
    (r >= 0x064B && r <= 0x065F) ||
    r == 0x0670;

bool _isSpace(int r) =>
    r == 0x20 ||
    (r >= 0x09 && r <= 0x0D) ||
    r == 0xA0 ||
    r == 0x1680 ||
    (r >= 0x2000 && r <= 0x200A) ||
    r == 0x2028 ||
    r == 0x2029 ||
    r == 0x202F ||
    r == 0x205F ||
    r == 0x3000;

const Map<int, int> _variants = {
  // yeh -> U+064A
  0x0649: 0x064A,
  0x06CC: 0x064A,
  // kaf -> U+06A9
  0x0643: 0x06A9,
  // heh family -> U+0647
  0x06C1: 0x0647,
  0x06BE: 0x0647,
  0x0629: 0x0647,
  0x06C0: 0x0647,
  0x06D5: 0x0647,
};
