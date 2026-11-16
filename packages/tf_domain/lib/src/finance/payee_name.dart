/// How a transaction's description is read as a payee (P17-N5).
///
/// There is no payee field: the description is the only name a transaction
/// has, so "top payees" groups descriptions. The grouping is forgiving about
/// the differences that are typing noise rather than a different payee, and
/// no more than that:
///
/// * case, and runs of whitespace (a no-break space counts);
/// * invisible direction and zero-width marks that a right-to-left paste
///   carries;
/// * punctuation at either end ("Careem." is "Careem");
/// * Arabic and Urdu spelling variants of the same letter (Arabic kaf and
///   yeh against the Urdu ones), Arabic short-vowel marks and the tatweel;
/// * Arabic-Indic and Eastern Arabic-Indic numerals against ASCII ones;
/// * accents on the Latin vowels (Cafe, Cafe with an acute), but not the
///   Spanish n with a tilde, which is a different letter.
///
/// Everything else stays distinct: "Bus 5" and "Bus 50" are two payees.
abstract final class PayeeName {
  static final RegExp _invisible = RegExp(
    r'[\u200B-\u200F\u202A-\u202E\u2060\u2066-\u2069\uFEFF]',
  );
  static final RegExp _space = RegExp(r'\s+');
  static const String _edge = r'\s.,;:!\-_*\u060C\u061B\u06D4';
  static final RegExp _edges = RegExp('^[$_edge]+|[$_edge]+\$');
  static final RegExp _marks = RegExp(r'[\u064B-\u065F\u0670\u0640]');

  static const Map<String, String> _fold = {
    '\u0643': '\u06A9', // Arabic kaf to Urdu kaf
    '\u064A': '\u06CC', // Arabic yeh to Urdu yeh
    '\u0649': '\u06CC', // alef maksura to Urdu yeh
    'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c',
  };

  /// The text to show for [description]: invisible marks removed, whitespace
  /// collapsed to single spaces, punctuation trimmed from both ends. Empty
  /// when nothing is left (a payee-less transaction).
  static String tidy(String? description) => (description ?? '')
      .replaceAll(_invisible, '')
      .replaceAll(_space, ' ')
      .replaceAll(_edges, '')
      .trim();

  /// The grouping key of [description]: equal for descriptions that differ
  /// only by the noise listed in the library comment. Empty for none.
  static String key(String? description) {
    final out = StringBuffer();
    for (final rune in tidy(description).toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      if (_marks.hasMatch(ch)) continue;
      if (rune >= 0x0660 && rune <= 0x0669) {
        out.writeCharCode(0x30 + rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        out.writeCharCode(0x30 + rune - 0x06F0);
      } else {
        out.write(_fold[ch] ?? ch);
      }
    }
    return out.toString();
  }
}
