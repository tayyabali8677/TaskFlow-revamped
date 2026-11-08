/// Editing an amount as text, the way the numeric keypad does.
///
/// The keypad and the hardware keyboard edit the same text. This is the pure
/// part: given the text so far and a key, the text after it. The text is
/// turned into `Money` only by `Money.parse` (never a `double`), so what the
/// keypad builds is read exactly like what a person types.
///
/// Rules, all about keeping the text a legal amount of the currency:
/// * a leading zero is replaced by the next digit (`0` then `5` is `5`);
/// * a decimal point is refused for a currency without decimals, and a second
///   one is ignored; on an empty field it writes `0.`;
/// * digits past the currency's decimal places, and past [maxIntegerDigits],
///   are ignored (the field never grows an amount the ledger cannot hold).
library;

/// Most digits before the decimal point. 12 digits plus 3 decimals stay below
/// the largest amount the ledger holds (2^53 - 1 minor units), so the keypad
/// can never build an amount that is too large.
const int maxIntegerDigits = 12;

/// The decimal separators a field may already contain.
bool _isDecimalMark(String ch) => ch == '.' || ch == '٫';

/// Where the decimal mark is in [text], or -1.
int _markAt(String text) {
  for (var i = 0; i < text.length; i++) {
    if (_isDecimalMark(text[i])) return i;
  }
  return -1;
}

final class AmountEditor {
  const AmountEditor({required this.decimals});

  /// Decimal places of the currency being typed.
  final int decimals;

  /// [text] after pressing digit [d] (0 to 9).
  String digit(String text, int d) {
    assert(d >= 0 && d <= 9, 'a digit key');
    final mark = _markAt(text);
    if (mark >= 0) {
      if (text.length - mark - 1 >= decimals) return text;
      return '$text$d';
    }
    if (text == '0') return d == 0 ? text : '$d';
    if (text.length >= maxIntegerDigits) return text;
    return '$text$d';
  }

  /// [text] after pressing the decimal point.
  String decimalPoint(String text) {
    if (decimals == 0) return text;
    if (_markAt(text) >= 0) return text;
    return text.isEmpty ? '0.' : '$text.';
  }

  /// [text] after backspace.
  String backspace(String text) =>
      text.isEmpty ? text : text.substring(0, text.length - 1);

  /// The text after the clear key.
  String clear() => '';
}
