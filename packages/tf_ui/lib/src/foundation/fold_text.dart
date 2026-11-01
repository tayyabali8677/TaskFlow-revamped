/// Folds text for matching: lower case, Latin accents removed, Arabic and
/// Persian letter variants unified, diacritics and tatweel dropped, Arabic
/// digits to ASCII. Pure, locale-free; for search and duplicate detection only,
/// never for display.
library;

import 'duration_parse.dart' show tfNormaliseDigits;

const Map<int, String> _letters = {
  0x0623: '\u0627', // alef with hamza above
  0x0625: '\u0627', // alef with hamza below
  0x0622: '\u0627', // alef with madda
  0x0671: '\u0627', // alef wasla
  0x0649: '\u064A', // alef maqsura -> yeh
  0x06CC: '\u064A', // farsi yeh
  0x06D2: '\u064A', // yeh barree (Urdu)
  0x06D3: '\u064A',
  0x0643: '\u06A9', // arabic kaf -> keheh
  0x06A9: '\u06A9',
  0x06C1: '\u0647', // heh goal (Urdu) -> heh
  0x06BE: '\u0647', // heh doachashmee
  0x0629: '\u0647', // teh marbuta -> heh
  0x06D5: '\u0647',
};

const Map<String, String> _latin = {
  '\u00E0': 'a',
  '\u00E1': 'a',
  '\u00E2': 'a',
  '\u00E3': 'a',
  '\u00E4': 'a',
  '\u00E5': 'a',
  '\u00E7': 'c',
  '\u00E8': 'e',
  '\u00E9': 'e',
  '\u00EA': 'e',
  '\u00EB': 'e',
  '\u00EC': 'i',
  '\u00ED': 'i',
  '\u00EE': 'i',
  '\u00EF': 'i',
  '\u00F1': 'n',
  '\u00F2': 'o',
  '\u00F3': 'o',
  '\u00F4': 'o',
  '\u00F5': 'o',
  '\u00F6': 'o',
  '\u00F9': 'u',
  '\u00FA': 'u',
  '\u00FB': 'u',
  '\u00FC': 'u',
};

String tfFoldText(String input) {
  final lower = tfNormaliseDigits(input).trim().toLowerCase();
  final out = StringBuffer();
  for (final r in lower.runes) {
    // Arabic marks (tashkeel U+064B-065F, superscript alef U+0670) and tatweel.
    if ((r >= 0x064B && r <= 0x065F) || r == 0x0670 || r == 0x0640) continue;
    final mapped = _letters[r];
    if (mapped != null) {
      out.write(mapped);
      continue;
    }
    final ch = String.fromCharCode(r);
    out.write(_latin[ch] ?? ch);
  }
  return out.toString();
}
