/// Word counting that works for the product's languages.
///
/// A note's word count is **derived, never stored** (class 3). The rule has to
/// cope with scripts that do not separate words with spaces:
///
/// - Space-separated scripts (Latin, Cyrillic, Arabic, Urdu, Hebrew, Hangul,
///   Devanagari and so on): a word is a run of letters, digits and combining
///   marks. An apostrophe, a hyphen or a zero-width (non-)joiner **between**
///   word characters stays inside the word, so "don't", "well-known" and the
///   Urdu/Persian ZWNJ compounds are one word each.
/// - Han ideographs, Hiragana and Katakana have no word spaces. Each such
///   character counts as one word, the convention word processors use for
///   CJK. A Katakana long-vowel mark in the middle of a word counts with it.
///
/// Digits in any script (ASCII, Arabic-Indic, Extended Arabic-Indic) are
/// word characters.
library;

final RegExp _wordChar = RegExp(r'[\p{L}\p{N}\p{M}]', unicode: true);

/// Characters that may join two word characters into one word.
const Set<int> _joiners = {
  0x27, // '
  0x2019, // right single quotation mark
  0x2D, // hyphen-minus
  0x2010, // hyphen
  0x200C, // zero width non-joiner
  0x200D, // zero width joiner
};

/// Whether [rune] is a Han ideograph, Hiragana or Katakana character: scripts
/// counted one character per word.
bool isCjkWordRune(int rune) =>
    (rune >= 0x4E00 && rune <= 0x9FFF) ||
    (rune >= 0x3400 && rune <= 0x4DBF) ||
    (rune >= 0x20000 && rune <= 0x323AF) ||
    (rune >= 0xF900 && rune <= 0xFAFF) ||
    (rune >= 0x3040 && rune <= 0x309F) ||
    (rune >= 0x30A0 && rune <= 0x30FF) ||
    (rune >= 0x31F0 && rune <= 0x31FF) ||
    (rune >= 0xFF66 && rune <= 0xFF9F);

bool _isWordRune(int rune) => _wordChar.hasMatch(String.fromCharCode(rune));

/// Counts the words in [text].
int countWords(String text) {
  final runes = text.runes.toList(growable: false);
  var count = 0;
  var inWord = false;

  for (var i = 0; i < runes.length; i++) {
    final rune = runes[i];
    if (isCjkWordRune(rune)) {
      count++;
      inWord = false;
    } else if (_isWordRune(rune)) {
      if (!inWord) count++;
      inWord = true;
    } else if (inWord &&
        _joiners.contains(rune) &&
        i + 1 < runes.length &&
        _isWordRune(runes[i + 1]) &&
        !isCjkWordRune(runes[i + 1])) {
      // A joiner between two word characters: stay in the word.
    } else {
      inWord = false;
    }
  }
  return count;
}
