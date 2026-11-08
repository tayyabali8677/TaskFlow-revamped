/// Order keys that can always be inserted between two neighbours.
///
/// A whiteboard stacks its elements by a key, and "bring to front" or "put
/// between these two" must write ONE row (the moved element), so two devices
/// reordering different elements merge. An integer position cannot do that
/// without rewriting its neighbours once the gap closes; a string key can: a
/// key between `a` and `b` always exists.
///
/// Keys are non-empty strings over the digits `0-9A-Za-z` (in that byte
/// order), never ending in `0`, compared as plain strings. [between] needs no
/// state, so two devices that insert at the same place may write the same key;
/// readers break that tie by id.
library;

const String _digits =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';

/// The order-key functions.
abstract final class FractionalIndex {
  /// The smallest digit.
  static const String zero = '0';

  /// Whether [key] is a well-formed key: not empty, only digits, no trailing
  /// zero (a trailing zero would make two keys equal as numbers and unequal
  /// as strings).
  static bool isValid(String key) {
    if (key.isEmpty || key.endsWith(zero)) return false;
    for (final unit in key.codeUnits) {
      if (_digits.indexOf(String.fromCharCode(unit)) < 0) return false;
    }
    return true;
  }

  /// A key strictly between [before] and [after]. Either may be null (the
  /// start or the end of the list); both null gives the first key.
  ///
  /// Throws [ArgumentError] for an invalid key or when `before >= after`.
  static String between(String? before, String? after) {
    if (before != null && !isValid(before)) {
      throw ArgumentError.value(before, 'before', 'is not a valid key');
    }
    if (after != null && !isValid(after)) {
      throw ArgumentError.value(after, 'after', 'is not a valid key');
    }
    if (before != null && after != null && before.compareTo(after) >= 0) {
      throw ArgumentError('before ($before) must sort before after ($after)');
    }
    return _midpoint(before ?? '', after);
  }

  /// A key after [last] (the front of the stack). Null gives the first key.
  static String after(String? last) => between(last, null);

  /// A key before [first] (the back of the stack).
  static String before(String? first) => between(null, first);

  static String _midpoint(String a, String? b) {
    if (b != null) {
      // Skip the shared prefix (treating `a` as padded with zeros).
      var n = 0;
      while (n < b.length && (n < a.length ? a[n] : '0') == b[n]) {
        n++;
      }
      if (n > 0) {
        return b.substring(0, n) +
            _midpoint(a.length > n ? a.substring(n) : '', b.substring(n));
      }
    }
    final digitA = a.isEmpty ? 0 : _digits.indexOf(a[0]);
    final digitB = b == null ? _digits.length : _digits.indexOf(b[0]);
    if (digitB - digitA > 1) {
      final mid = ((digitA + digitB) / 2).round();
      return _digits[mid];
    }
    if (b != null && b.length > 1) {
      return b.substring(0, 1);
    }
    return _digits[digitA] + _midpoint(a.isEmpty ? '' : a.substring(1), null);
  }
}
