/// Which way a piece of user text reads.
library;

import 'package:flutter/widgets.dart';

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

/// First-strong isolate (U+2068) and pop directional isolate (U+2069).
const String _fsi = '\u2068';
const String _pdi = '\u2069';

/// [text] wrapped so it cannot reorder what surrounds it, and what surrounds it
/// cannot reorder it (P9-T04).
///
/// Put user content (a task, project or note title, a person's name) inside a
/// sentence of another direction with this: an Urdu title in an English
/// sentence, an English title in an Urdu sentence. The isolate takes its own
/// direction from the first strong letter, so the caller need not know it.
/// Use it for display only; never store the result, and do not use it where the
/// text is also matched or compared.
String tfIsolate(String text) => text.isEmpty ? text : '$_fsi$text$_pdi';

/// A line of user content (a title, a name) that reads in its own direction and
/// sits where the interface puts text.
///
/// `Text` takes its direction from the interface. An English title in an Urdu
/// interface then puts its trailing "?" or "." at the wrong end, and an Urdu
/// title in an English one does the same. This sets the paragraph direction
/// from the text ([tfContentDirection]) and keeps it hugging the interface's
/// start edge: the row does not jump from side to side as titles change script.
class TfBidiText extends StatelessWidget {
  const TfBidiText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    final ui = Directionality.of(context);
    final own = tfContentDirection(text) ?? ui;
    return Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      textDirection: own,
      // `end` of a paragraph that runs against the interface is the interface's
      // start edge.
      textAlign: own == ui ? TextAlign.start : TextAlign.end,
    );
  }
}
