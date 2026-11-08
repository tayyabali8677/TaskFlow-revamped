/// A short preview of a note, for list rows and cards.
library;

import 'word_count.dart';

/// Default preview length in characters (code points).
const int defaultExcerptLength = 160;

/// The ellipsis appended when a preview is cut.
const String excerptEllipsis = '…';

/// Builds a preview of [plainText] at most [maxLength] code points long,
/// ellipsis included.
///
/// - Runs of whitespace (including newlines) collapse to one space, so a
///   multi-line note previews as one line.
/// - Never splits a surrogate pair, so an emoji or a rare CJK character is
///   cut whole or not at all.
/// - If the cut would land inside a space-separated word, it backs off to the
///   previous space, unless that would discard more than the last 40 percent
///   of the preview (one very long word or an unspaced script such as
///   Chinese is simply cut at the limit).
String buildExcerpt(String plainText, {int maxLength = defaultExcerptLength}) {
  if (maxLength < 2) {
    throw ArgumentError.value(maxLength, 'maxLength', 'must be >= 2');
  }
  final collapsed = plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
  final runes = collapsed.runes.toList(growable: false);
  if (runes.length <= maxLength) return collapsed;

  var end = maxLength - 1; // room for the ellipsis
  final cutsAWord =
      end < runes.length &&
      _isSpaced(runes[end]) &&
      end > 0 &&
      _isSpaced(runes[end - 1]);
  if (cutsAWord) {
    var back = end;
    while (back > 0 && runes[back - 1] != 0x20) {
      back--;
    }
    // back is just after the previous space (or 0).
    if (back > 0 && back >= (end * 0.6).floor()) end = back - 1;
  }
  final cut = String.fromCharCodes(runes.sublist(0, end)).trimRight();
  return '$cut$excerptEllipsis';
}

bool _isSpaced(int rune) =>
    rune != 0x20 &&
    !isCjkWordRune(rune) &&
    countWords(String.fromCharCode(rune)) > 0;
