/// Which way a piece of user text reads.
library;

import 'package:flutter/painting.dart' show TextDirection;

/// The direction of the first strong character in [text]: right to left for
/// Arabic, Urdu, Persian, Hebrew and the other RTL scripts, left to right for
/// any other letter. Null when [text] has no letter yet (digits, spaces,
/// punctuation), so the caller keeps its ambient direction.
///
/// A task titled in Urdu typed into an English interface must start at the
/// right edge and order its punctuation as an Urdu reader expects; the
/// interface language does not decide that, the text does.
TextDirection? tfContentDirection(String text) {
  for (final rune in text.runes) {
    if (_isRtl(rune)) return TextDirection.rtl;
    if (_isLetter(rune)) return TextDirection.ltr;
  }
  return null;
}

bool _isRtl(int r) =>
    (r >= 0x0590 && r <= 0x08FF && !_isArabicDigit(r)) ||
    (r >= 0xFB1D && r <= 0xFDFF) ||
    (r >= 0xFE70 && r <= 0xFEFF) ||
    (r >= 0x10800 && r <= 0x10FFF) ||
    (r >= 0x1E800 && r <= 0x1EFFF);

// Arabic-Indic digits are weak, not strong.
bool _isArabicDigit(int r) =>
    (r >= 0x0660 && r <= 0x0669) || (r >= 0x06F0 && r <= 0x06F9);

bool _isLetter(int r) =>
    (r >= 0x41 && r <= 0x5A) ||
    (r >= 0x61 && r <= 0x7A) ||
    (r >= 0xC0 && r <= 0x24F && r != 0xD7 && r != 0xF7) ||
    (r >= 0x370 && r <= 0x58F) ||
    (r >= 0x900 && r <= 0x1FFF) ||
    (r >= 0x3040 && r <= 0xD7FF);
