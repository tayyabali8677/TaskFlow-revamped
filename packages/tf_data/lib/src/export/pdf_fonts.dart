/// The fonts a PDF may embed beyond the built-in Helvetica (P9-T02).
///
/// `tf_data` has no Flutter and no assets, so it never loads a font itself:
/// the app reads the Noto Naskh Arabic files that `tf_ui` bundles and hands
/// the bytes here. With no [PdfFontSet] the writer keeps its P7-T39 behaviour
/// (Latin-1 only, everything else `?`).
library;

import 'dart:typed_data';

import 'package:pdf/pdf.dart';

/// Noto Naskh Arabic, regular and bold, as the bytes of the TTF files.
///
/// It covers Arabic and Urdu (including the Urdu letters ٹ ڈ ڑ ں ے ھ ہ).
/// It does not cover Chinese, Japanese or Korean: no CJK font is bundled
/// (size, decision D-14), so those scripts are still reported and shown as `?`.
final class PdfFontSet {
  PdfFontSet({required this.naskhRegular, required this.naskhBold})
      : _glyphs = TtfParser(
          ByteData.sublistView(naskhRegular),
        ).charToGlyphIndexMap;

  final Uint8List naskhRegular;
  final Uint8List naskhBold;

  final Map<int, int> _glyphs;

  /// Whether the Naskh font has a glyph for [rune]. This is the font's own
  /// character map, so a letter the font lacks is reported, not drawn as a box.
  bool canDraw(int rune) => _glyphs.containsKey(rune);
}

/// Whether the first strongly directional letter of [text] is Arabic script
/// (Arabic, Urdu): the rule for a paragraph's base direction.
bool startsRightToLeft(String text) {
  for (final c in text.runes) {
    if ((c >= 0x0600 && c <= 0x06FF) ||
        (c >= 0x0750 && c <= 0x077F) ||
        (c >= 0xFB50 && c <= 0xFDFF) ||
        (c >= 0xFE70 && c <= 0xFEFF)) {
      return true;
    }
    if ((c >= 0x41 && c <= 0x5A) ||
        (c >= 0x61 && c <= 0x7A) ||
        (c >= 0xC0 && c <= 0x24F)) {
      return false;
    }
  }
  return false;
}
