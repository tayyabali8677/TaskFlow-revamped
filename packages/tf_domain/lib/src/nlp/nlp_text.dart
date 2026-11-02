/// Text helpers shared by the parser's phrase modules.
library;

/// Maps Arabic-Indic (U+0660-0669) and Persian (U+06F0-06F9) digits to ASCII,
/// the Arabic decimal separator (U+066B) and Arabic comma (U+060C) to ".", and
/// the Arabic thousands separator (U+066C) to ",".
///
/// Unlike the form-field helper in the UI package this never removes a
/// character, so the result has the same length as [input] and an offset in
/// one is an offset in the other. The parser relies on that to report spans
/// into the original text.
String normaliseDigitsKeepLength(String input) {
  var changed = false;
  final out = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final c = input.codeUnitAt(i);
    if (c >= 0x0660 && c <= 0x0669) {
      out.writeCharCode(0x30 + c - 0x0660);
      changed = true;
    } else if (c >= 0x06F0 && c <= 0x06F9) {
      out.writeCharCode(0x30 + c - 0x06F0);
      changed = true;
    } else if (c == 0x066B || c == 0x060C) {
      out.write('.');
      changed = true;
    } else if (c == 0x066C) {
      out.write(',');
      changed = true;
    } else {
      out.writeCharCode(c);
    }
  }
  return changed ? out.toString() : input;
}

/// Start of a word: not preceded by a letter, digit or underscore.
const String wordStart = r'(?<![\p{L}\p{N}_])';

/// End of a word: not followed by a letter, digit or underscore.
const String wordEnd = r'(?![\p{L}\p{N}_])';

/// A regex alternation of [phrases], longest first so "tomorrow" is tried
/// before "to". A space in a phrase matches any whitespace run.
String alt(Iterable<String> phrases) {
  final sorted = phrases.toList()
    ..sort((a, b) {
      final byLength = b.length.compareTo(a.length);
      return byLength != 0 ? byLength : a.compareTo(b);
    });
  return '(?:${sorted.map(_escape).join('|')})';
}

String _escape(String phrase) {
  final out = StringBuffer();
  for (final r in phrase.runes) {
    final ch = String.fromCharCode(r);
    if (ch == ' ') {
      out.write(r'\s+');
    } else if (r'\^$.*+?()[]{}|/'.contains(ch)) {
      out.write('\\$ch');
    } else {
      out.write(ch);
    }
  }
  return out.toString();
}

/// Builds a Unicode, case-insensitive regex.
RegExp rx(String pattern) =>
    RegExp(pattern, unicode: true, caseSensitive: false);

/// The set of character ranges already taken by a token.
final class Claims {
  final List<({int start, int end})> _spans = [];

  /// Whether `[start, end)` touches nothing claimed so far.
  bool isFree(int start, int end) {
    for (final s in _spans) {
      if (start < s.end && s.start < end) return false;
    }
    return true;
  }

  void add(int start, int end) => _spans.add((start: start, end: end));
}
