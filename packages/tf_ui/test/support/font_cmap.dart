/// A reader for the character map of a TrueType file, enough to ask "does this
/// font have a glyph for this character" in a test (P9-T02: no tofu).
///
/// Reads the `cmap` table's Unicode subtables, formats 4 (BMP) and 12 (full
/// range). Pure Dart, no Flutter.
library;

import 'dart:io';
import 'dart:typed_data';

/// The code points a font file has glyphs for.
final class FontCoverage {
  FontCoverage._(this._ranges);

  /// Reads the font at [path].
  factory FontCoverage.fromFile(String path) =>
      FontCoverage.fromBytes(File(path).readAsBytesSync());

  factory FontCoverage.fromBytes(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final tableCount = data.getUint16(4);
    int? cmapOffset;
    for (var i = 0; i < tableCount; i++) {
      final entry = 12 + i * 16;
      final tag = String.fromCharCodes(bytes.sublist(entry, entry + 4));
      if (tag == 'cmap') cmapOffset = data.getUint32(entry + 8);
    }
    if (cmapOffset == null) throw const FormatException('no cmap table');

    final ranges = <(int, int)>[];
    final subtables = data.getUint16(cmapOffset + 2);
    for (var i = 0; i < subtables; i++) {
      final rec = cmapOffset + 4 + i * 8;
      final platform = data.getUint16(rec);
      final encoding = data.getUint16(rec + 2);
      final unicode =
          platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10));
      if (!unicode) continue;
      final base = cmapOffset + data.getUint32(rec + 4);
      switch (data.getUint16(base)) {
        case 4:
          _format4(data, base, ranges);
        case 12:
          _format12(data, base, ranges);
      }
    }
    return FontCoverage._(ranges);
  }

  final List<(int, int)> _ranges;

  /// Whether the font maps [rune] to a glyph.
  bool covers(int rune) => _ranges.any((r) => rune >= r.$1 && rune <= r.$2);

  /// The characters of [text] the font cannot draw, ignoring whitespace and
  /// control characters.
  List<String> missing(String text) => [
        for (final rune in text.runes)
          if (rune > 0x20 && rune != 0xA0 && !covers(rune))
            'U+${rune.toRadixString(16).toUpperCase().padLeft(4, '0')} '
                '${String.fromCharCode(rune)}',
      ];

  static void _format4(ByteData d, int base, List<(int, int)> out) {
    final segX2 = d.getUint16(base + 6);
    final endCodes = base + 14;
    final startCodes = endCodes + segX2 + 2;
    final idDeltas = startCodes + segX2;
    final idRangeOffsets = idDeltas + segX2;
    for (var s = 0; s < segX2 ~/ 2; s++) {
      final end = d.getUint16(endCodes + s * 2);
      final start = d.getUint16(startCodes + s * 2);
      if (start == 0xFFFF) continue;
      final rangeOffset = d.getUint16(idRangeOffsets + s * 2);
      final delta = d.getInt16(idDeltas + s * 2);
      if (rangeOffset == 0) {
        // glyph = (code + delta) mod 65536; glyph 0 is .notdef.
        var runStart = -1;
        for (var c = start; c <= end; c++) {
          final glyph = (c + delta) & 0xFFFF;
          if (glyph != 0) {
            if (runStart < 0) runStart = c;
          } else if (runStart >= 0) {
            out.add((runStart, c - 1));
            runStart = -1;
          }
        }
        if (runStart >= 0) out.add((runStart, end));
      } else {
        for (var c = start; c <= end; c++) {
          final at = idRangeOffsets + s * 2 + rangeOffset + (c - start) * 2;
          if (at + 2 <= d.lengthInBytes && d.getUint16(at) != 0) {
            out.add((c, c));
          }
        }
      }
    }
  }

  static void _format12(ByteData d, int base, List<(int, int)> out) {
    final groups = d.getUint32(base + 12);
    for (var g = 0; g < groups; g++) {
      final at = base + 16 + g * 12;
      out.add((d.getUint32(at), d.getUint32(at + 4)));
    }
  }
}
