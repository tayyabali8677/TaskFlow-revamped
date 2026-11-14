/// Money as integer minor units.
///
/// The previous TaskFlow stored balances as JavaScript numbers and recomputed
/// them with repeated float addition. Two consequences, both real:
///
/// 1. Drift. Adding and subtracting floats accumulates error, so a balance
///    slowly stops matching the transactions that produced it.
/// 2. Silent corruption. `contributeToGoal` wrote `account.balance` directly
///    while `recalcBalance` recomputed it from scratch, so the next recompute
///    erased the contribution.
///
/// This type fixes the first. `double` cannot represent 0.1 exactly, so money
/// is never a `double` anywhere in TaskFlow. An amount is an integer count of
/// the currency's smallest unit: paisa for PKR, cents for USD, yen for JPY.
///
/// The second is fixed by architecture rather than by this type: balances are
/// derived from the ledger, never stored and mutated. See
/// `docs/specs/04-SYNC-READINESS.md` section 6.1.
library;

/// How many decimal places a currency uses, and how to render it.
final class Currency {
  const Currency({
    required this.code,
    required this.symbol,
    required this.decimals,
    this.symbolAfterAmount = false,
  });

  /// ISO 4217 code, for example `PKR`.
  final String code;

  /// Display symbol, for example `₨`.
  final String symbol;

  /// Number of minor units per major unit, as a power of ten.
  ///
  /// 2 for PKR and USD (100 paisa, 100 cents), 0 for JPY (no sub-unit),
  /// 3 for KWD (1000 fils). Getting this wrong by one is a factor-of-ten
  /// money bug, which is why it is data rather than a constant.
  final int decimals;

  /// Whether the symbol renders after the amount rather than before.
  final bool symbolAfterAmount;

  /// Minor units per major unit: 100 for two decimals.
  int get minorPerMajor {
    var factor = 1;
    for (var i = 0; i < decimals; i++) {
      factor *= 10;
    }
    return factor;
  }

  // The app's default. TaskFlow ships PKR first.
  static const pkr = Currency(code: 'PKR', symbol: '₨', decimals: 2);
  static const usd = Currency(code: 'USD', symbol: r'$', decimals: 2);
  static const eur = Currency(code: 'EUR', symbol: '€', decimals: 2);
  static const gbp = Currency(code: 'GBP', symbol: '£', decimals: 2);
  static const inr = Currency(code: 'INR', symbol: '₹', decimals: 2);
  static const aed = Currency(code: 'AED', symbol: 'د.إ', decimals: 2);
  static const sar = Currency(code: 'SAR', symbol: '﷼', decimals: 2);

  /// Zero-decimal currency. Included so the decimals field is exercised by
  /// something other than 2 and cannot quietly be assumed.
  static const jpy = Currency(code: 'JPY', symbol: '¥', decimals: 0);
  static const cny = Currency(code: 'CNY', symbol: '¥', decimals: 2);

  /// Three-decimal currency, the other end of the range.
  static const kwd = Currency(code: 'KWD', symbol: 'د.ك', decimals: 3);

  /// Every currency the app knows. [byCode] searches this list.
  static const List<Currency> known = [
    pkr,
    usd,
    eur,
    gbp,
    inr,
    aed,
    sar,
    jpy,
    cny,
    kwd,
  ];

  /// Looks up a currency by its ISO 4217 code.
  ///
  /// Only the code is ever persisted. [decimals] is not, because a stored
  /// decimals value could drift from the one the code implies, and a JPY
  /// amount read back as if it had two decimal places is wrong by a factor of
  /// a hundred.
  ///
  /// An unknown code throws rather than falling back to a default. Silently
  /// reinterpreting one currency as another corrupts every total it appears
  /// in, and an amount whose currency cannot be established has no meaning
  /// worth guessing at.
  static Currency byCode(String code) {
    for (final currency in known) {
      if (currency.code == code) return currency;
    }
    throw ArgumentError.value(
      code,
      'code',
      'unknown currency. Add it to Currency.known with its correct number of '
          'decimal places rather than defaulting, because the wrong decimals '
          'is a factor-of-ten error in every amount',
    );
  }

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => code;
}

/// An exact amount of money in one currency.
final class Money implements Comparable<Money> {
  /// Creates an amount directly from minor units.
  const Money(this.minorUnits, this.currency);

  /// Zero in [currency].
  const Money.zero(this.currency) : minorUnits = 0;

  /// Creates an amount from major and minor parts, for example 12 rupees
  /// 50 paisa as `Money.of(12, 50, Currency.pkr)`.
  factory Money.of(int major, int minor, Currency currency) {
    if (minor < 0) {
      throw ArgumentError.value(minor, 'minor', 'must not be negative');
    }
    if (minor >= currency.minorPerMajor) {
      throw ArgumentError.value(
        minor,
        'minor',
        'must be < ${currency.minorPerMajor} for ${currency.code}',
      );
    }
    final magnitude = major.abs() * currency.minorPerMajor + minor;
    return Money(major < 0 ? -magnitude : magnitude, currency);
  }

  /// The amount, counted in the currency's smallest unit. Never a double.
  final int minorUnits;
  final Currency currency;

  bool get isZero => minorUnits == 0;
  bool get isNegative => minorUnits < 0;
  bool get isPositive => minorUnits > 0;

  Money get abs => Money(minorUnits.abs(), currency);
  Money operator -() => Money(-minorUnits, currency);

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits + other.minorUnits, currency);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits - other.minorUnits, currency);
  }

  /// Multiplies by a whole number. Exact.
  Money operator *(int factor) => Money(minorUnits * factor, currency);

  /// Splits into [parts] amounts that sum **exactly** back to this one.
  ///
  /// Remainders are handed out one minor unit at a time to the earliest parts,
  /// so 100 split three ways gives 34, 33, 33. A naive divide would give
  /// 33, 33, 33 and quietly lose a unit, which is how ledgers stop balancing.
  List<Money> split(int parts) {
    if (parts < 1) {
      throw ArgumentError.value(parts, 'parts', 'must be >= 1');
    }
    final base = minorUnits ~/ parts;
    var remainder = minorUnits - base * parts;

    // For a negative amount the remainder is negative too; step toward zero.
    final step = remainder.isNegative ? -1 : 1;

    return List<Money>.generate(parts, (_) {
      var value = base;
      if (remainder != 0) {
        value += step;
        remainder -= step;
      }
      return Money(value, currency);
    });
  }

  /// Distributes across [weights] so the parts sum exactly back to this amount.
  ///
  /// Used for proportional allocation, such as splitting a shared expense.
  List<Money> allocate(List<int> weights) {
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, 'weights', 'must not be empty');
    }
    if (weights.any((w) => w < 0)) {
      throw ArgumentError.value(weights, 'weights', 'must not be negative');
    }
    // BigInt: the weights themselves may be amounts, and their sum can pass
    // 2^63 (or 2^53 on the web), where an int total wraps or loses bits.
    final total =
        weights.fold<BigInt>(BigInt.zero, (a, b) => a + BigInt.from(b));
    if (total == BigInt.zero) {
      throw ArgumentError.value(weights, 'weights', 'must not sum to zero');
    }

    final parts = <int>[];
    var allocated = 0;
    for (final weight in weights) {
      // BigInt: minorUnits * weight can exceed 64 bits for large amounts.
      final share =
          (BigInt.from(minorUnits) * BigInt.from(weight) ~/ total).toInt();
      parts.add(share);
      allocated += share;
    }

    // Truncation leaves a remainder; hand it out one unit at a time, to the
    // earliest parts that have a weight. A zero-weight part never receives
    // anything.
    var remainder = minorUnits - allocated;
    final step = remainder.isNegative ? -1 : 1;
    for (var i = 0; remainder != 0; i = (i + 1) % parts.length) {
      if (weights[i] == 0) continue;
      parts[i] += step;
      remainder -= step;
    }

    return parts.map((p) => Money(p, currency)).toList(growable: false);
  }

  /// Scales by the exact ratio [numerator] / [denominator], rounding the
  /// result to a whole minor unit with [mode].
  ///
  /// This is the only way TaskFlow multiplies money by a fraction: interest,
  /// percentages, thresholds and prorating all go through it. The arithmetic
  /// is exact integer (BigInt) arithmetic, so there is no float, no
  /// intermediate overflow, and the same inputs give the same answer on every
  /// platform. The default rounding is [RoundingMode.halfAwayFromZero]
  /// ("commercial" rounding: 0.5 of a minor unit rounds away from zero, in
  /// both signs); every call that rounds should say which mode it wants.
  Money multiplyRatio(
    int numerator,
    int denominator, {
    RoundingMode mode = RoundingMode.halfAwayFromZero,
  }) {
    if (denominator == 0) {
      throw ArgumentError.value(denominator, 'denominator', 'must not be 0');
    }
    return Money(
      _roundedQuotient(
        BigInt.from(minorUnits) * BigInt.from(numerator),
        BigInt.from(denominator),
        mode,
      ),
      currency,
    );
  }

  /// The exact fraction [numerator] / [denominator] of minor units, rounded
  /// with [mode]. For calculators whose intermediate values outgrow 64 bits,
  /// such as a compound-interest payment, which must round only once, at the
  /// end.
  static Money roundedRatio(
    BigInt numerator,
    BigInt denominator,
    Currency currency, {
    RoundingMode mode = RoundingMode.halfAwayFromZero,
  }) {
    if (denominator == BigInt.zero) {
      throw ArgumentError.value(denominator, 'denominator', 'must not be 0');
    }
    return Money(_roundedQuotient(numerator, denominator, mode), currency);
  }

  /// [basisPoints] hundredths of a percent of this amount (10000 = 100%).
  Money basisPoints(
    int basisPoints, {
    RoundingMode mode = RoundingMode.halfAwayFromZero,
  }) =>
      multiplyRatio(basisPoints, 10000, mode: mode);

  /// This amount as a whole percentage of [whole], rounded with [mode]
  /// (default: down, so 99.9% reads as 99%, never 100%).
  ///
  /// [whole] must be positive and in the same currency.
  int percentOf(
    Money whole, {
    RoundingMode mode = RoundingMode.towardZero,
  }) {
    _assertSameCurrency(whole);
    if (!whole.isPositive) {
      throw ArgumentError.value(whole, 'whole', 'must be positive');
    }
    return _roundedQuotient(
      BigInt.from(minorUnits) * BigInt.from(100),
      BigInt.from(whole.minorUnits),
      mode,
    );
  }

  /// Formats compactly for chart axes and tight tiles: `₨ 1.2M`, `₨ 12.5K`.
  ///
  /// - Below 1,000 major units the exact figure is shown (decimals only when
  ///   the minor part is not zero), with no grouping.
  /// - From 1,000 up the unit is K, M, B or T (thousand, million, billion,
  ///   trillion) with one decimal, `.0` dropped.
  /// - The decimal is rounded half away from zero, and a value that rounds up
  ///   to 1000 of its unit moves to the next unit, so 999,950 is `1M`, never
  ///   `1000K`.
  /// - Integer arithmetic throughout.
  String formatCompact({bool withSymbol = true}) {
    final negative = minorUnits < 0;
    final magnitude = minorUnits.abs();
    final perMajor = currency.minorPerMajor;

    String wrap(String body) {
      final buffer = StringBuffer();
      if (negative) buffer.write('-');
      if (withSymbol && !currency.symbolAfterAmount) {
        buffer
          ..write(currency.symbol)
          ..write(' ');
      }
      buffer.write(body);
      if (withSymbol && currency.symbolAfterAmount) {
        buffer
          ..write(' ')
          ..write(currency.symbol);
      }
      return buffer.toString();
    }

    if (magnitude < 1000 * perMajor) {
      final major = magnitude ~/ perMajor;
      final minor = magnitude % perMajor;
      if (minor == 0 || currency.decimals == 0) return wrap('$major');
      return wrap('$major.${minor.toString().padLeft(currency.decimals, '0')}');
    }

    const suffixes = ['K', 'M', 'B', 'T'];
    var unitIndex = 0;
    var divisor = 1000 * perMajor; // minor units per K
    // Pick the largest unit that does not overshoot.
    while (unitIndex < suffixes.length - 1 && magnitude >= divisor * 1000) {
      divisor *= 1000;
      unitIndex++;
    }

    int tenths() {
      final whole = (magnitude ~/ divisor) * 10;
      final rest = ((magnitude % divisor) * 10 + divisor ~/ 2) ~/ divisor;
      return whole + rest;
    }

    var t = tenths();
    if (t >= 10000 && unitIndex < suffixes.length - 1) {
      // Rounded up to 1000 of this unit: move to the next one.
      divisor *= 1000;
      unitIndex++;
      t = tenths();
    }
    final text = t % 10 == 0 ? '${t ~/ 10}' : '${t ~/ 10}.${t % 10}';
    return wrap('$text${suffixes[unitIndex]}');
  }

  /// Parses a user-typed amount into exact minor units of [currency].
  ///
  /// Never goes through a `double`. What is accepted:
  ///
  /// - **Digits in any of these scripts**, normalised to ASCII: Latin,
  ///   Arabic-Indic (`٠١٢٣٤٥٦٧٨٩`), Extended Arabic-Indic as used for Urdu and
  ///   Persian (`۰۱۲۳۴۵۶۷۸۹`), Devanagari and fullwidth. Mixed scripts in one
  ///   number are fine.
  /// - **Decimal separator**: `.` or the Arabic decimal separator `٫`.
  ///   A comma is never a decimal separator: `1,5` is rejected rather than
  ///   guessed.
  /// - **Grouping**: `,`, the Arabic thousands separator `٬`, the Arabic
  ///   comma `،` or a space (including no-break and thin spaces), one kind per
  ///   number. Western groups of three (`1,234,567`) and Indian lakh/crore
  ///   groups (`12,34,567`) are both valid; anything else (`1,23`, `12,3456`)
  ///   is rejected as ambiguous.
  /// - **Sign**: a leading `-`, `+` or the Unicode minus `−`.
  /// - **The currency's own symbol or ISO code**, before or after the number
  ///   (`₨ 1,250.50`, `PKR 1250`, `1250 PKR`). Another known currency's
  ///   symbol or code is rejected.
  /// - Invisible bidirectional marks (as pasted from right-to-left text) are
  ///   ignored.
  ///
  /// Decimals: more fractional digits than [Currency.decimals] is an error
  /// (`12.345` in PKR), except that four or more digits ending in zeros are
  /// harmless (`12.5000` is `12.50`). Exactly three (`12.500`, `5.000` yen)
  /// is refused as a grouping error: it is a thousands group in Spanish and
  /// other locales, and guessing would be off by a factor of 1000. `.5` and `5.` are accepted.
  ///
  /// The result is bounded by [maxMinorUnits] so it is exact on every
  /// platform, including ones whose integers are 53 bits wide.
  ///
  /// Throws [MoneyParseException], whose [MoneyParseException.error] says why
  /// so the amount field can show a specific message.
  static Money parse(String input, Currency currency) =>
      _parseMoney(input, currency);

  /// Like [parse] but returns null instead of throwing.
  static Money? tryParse(String input, Currency currency) {
    try {
      return _parseMoney(input, currency);
    } on MoneyParseException {
      return null;
    }
  }

  /// Largest magnitude in minor units that [parse] accepts: 2^53 - 1.
  static const int maxMinorUnits = 9007199254740991;

  /// Formats for display, for example `₨ 1,250.00`.
  ///
  /// Grouping is plain thousands separators. Locale-aware grouping (the
  /// Indian lakh/crore system, for instance) is a presentation concern and
  /// belongs in `tf_ui`, not in the domain.
  String format({bool withSymbol = true, bool withGrouping = true}) {
    final negative = minorUnits < 0;
    final magnitude = minorUnits.abs();
    final factor = currency.minorPerMajor;

    final major = (magnitude ~/ factor).toString();
    final grouped = withGrouping ? _group(major) : major;

    final buffer = StringBuffer();
    if (negative) buffer.write('-');
    if (withSymbol && !currency.symbolAfterAmount) {
      buffer
        ..write(currency.symbol)
        ..write(' ');
    }
    buffer.write(grouped);
    if (currency.decimals > 0) {
      final minor =
          (magnitude % factor).toString().padLeft(currency.decimals, '0');
      buffer
        ..write('.')
        ..write(minor);
    }
    if (withSymbol && currency.symbolAfterAmount) {
      buffer
        ..write(' ')
        ..write(currency.symbol);
    }
    return buffer.toString();
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  bool operator <(Money other) => compareTo(other) < 0;
  bool operator <=(Money other) => compareTo(other) <= 0;
  bool operator >(Money other) => compareTo(other) > 0;
  bool operator >=(Money other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.minorUnits == minorUnits &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(minorUnits, currency);

  @override
  String toString() => '${format()} (${currency.code})';

  void _assertSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError(
        'Cannot combine ${currency.code} with ${other.currency.code}. '
        'Convert explicitly first; there is no implicit exchange rate.',
      );
    }
  }

  static String _group(String digits) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    final firstGroup = digits.length % 3;
    if (firstGroup > 0) buffer.write(digits.substring(0, firstGroup));
    for (var i = firstGroup; i < digits.length; i += 3) {
      if (buffer.isNotEmpty) buffer.write(',');
      buffer.write(digits.substring(i, i + 3));
    }
    return buffer.toString();
  }
}

/// Sums money, requiring a currency so an empty list still has one.
extension MoneyIterable on Iterable<Money> {
  Money sum(Currency currency) =>
      fold(Money.zero(currency), (total, item) => total + item);
}

// ── rounding ──────────────────────────────────────────────────────────────

/// How a fraction of a minor unit is resolved.
///
/// Every rounding in TaskFlow's finance code names one of these; there is no
/// implicit default hidden in an operator.
enum RoundingMode {
  /// Halves round away from zero (0.5 -> 1, -0.5 -> -1). Anything below half
  /// rounds toward zero. The default for interest and prorating.
  halfAwayFromZero,

  /// Drop the fraction (truncate toward zero). Used for percentages shown to
  /// the user, so 99.9% never reads as 100%.
  towardZero,

  /// Any non-zero fraction rounds away from zero.
  awayFromZero,

  /// Toward negative infinity.
  floor,

  /// Toward positive infinity. Used where a payment must be enough, such as a
  /// required monthly saving.
  ceil,
}

int _roundedQuotient(BigInt numerator, BigInt denominator, RoundingMode mode) {
  var n = numerator;
  var d = denominator;
  if (d.isNegative) {
    n = -n;
    d = -d;
  }
  final q = n ~/ d; // truncates toward zero
  final r = n.remainder(d);
  var result = q;
  if (r != BigInt.zero) {
    final negative = n.isNegative;
    final away = negative ? q - BigInt.one : q + BigInt.one;
    switch (mode) {
      case RoundingMode.towardZero:
        break;
      case RoundingMode.awayFromZero:
        result = away;
      case RoundingMode.floor:
        if (negative) result = away;
      case RoundingMode.ceil:
        if (!negative) result = away;
      case RoundingMode.halfAwayFromZero:
        if (r.abs() * BigInt.two >= d) result = away;
    }
  }
  if (result.abs() > BigInt.from(Money.maxMinorUnits)) {
    throw ArgumentError('amount out of range: $result');
  }
  return result.toInt();
}

// ── parsing ───────────────────────────────────────────────────────────────

/// Why an amount could not be parsed.
enum MoneyParseError {
  /// Nothing, or only whitespace and symbols.
  empty,

  /// A character that is not part of a number.
  invalidCharacter,

  /// More than one decimal separator.
  multipleDecimalPoints,

  /// More fractional digits than the currency has.
  tooManyDecimals,

  /// Grouping separators in positions that make the number ambiguous.
  invalidGrouping,

  /// Larger than [Money.maxMinorUnits].
  tooLarge,

  /// The symbol or code of a different currency.
  wrongCurrency,
}

/// Thrown by [Money.parse].
class MoneyParseException extends FormatException {
  MoneyParseException(this.error, String input)
      : super('cannot read "$input" as an amount: ${error.name}', input);

  final MoneyParseError error;
}

const Set<int> _ignorable = {
  0x200B, 0x200C, 0x200D, 0x200E, 0x200F, 0x061C, 0xFEFF, //
  0x202A, 0x202B, 0x202C, 0x202D, 0x202E, 0x2066, 0x2067, 0x2068, 0x2069,
};

const Set<int> _spaces = {
  0x20, 0x09, 0x0A, 0x0D, 0xA0, 0x2002, 0x2003, 0x2009, 0x200A, 0x202F, //
  0x3000,
};

/// ASCII digit for a decimal digit rune in a supported script, else null.
int? _asciiDigit(int rune) {
  const zeros = [0x30, 0x660, 0x6F0, 0x966, 0xFF10];
  for (final zero in zeros) {
    if (rune >= zero && rune <= zero + 9) return 0x30 + (rune - zero);
  }
  return null;
}

Money _parseMoney(String input, Currency currency) {
  // 1. Normalise to a plain ASCII-ish string.
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (_ignorable.contains(rune)) continue;
    final digit = _asciiDigit(rune);
    if (digit != null) {
      buffer.writeCharCode(digit);
    } else if (rune == 0x66B) {
      buffer.write('.');
    } else if (rune == 0x66C || rune == 0x60C) {
      buffer.write(',');
    } else if (rune == 0x2212) {
      buffer.write('-');
    } else if (_spaces.contains(rune)) {
      buffer.write(' ');
    } else {
      buffer.writeCharCode(rune);
    }
  }
  var s = buffer.toString().trim();
  if (s.isEmpty) throw MoneyParseException(MoneyParseError.empty, input);

  // 2. Sign and currency marker, either order, either side.
  var negative = false;
  var signSeen = false;
  void takeSign() {
    if (s.isEmpty || signSeen) return;
    final c = s[0];
    if (c != '-' && c != '+') return;
    negative = c == '-';
    signSeen = true;
    s = s.substring(1).trimLeft();
  }

  void stripMarker({required bool leading}) {
    for (final marker in [currency.code, currency.symbol]) {
      if (leading && s.toUpperCase().startsWith(marker.toUpperCase())) {
        s = s.substring(marker.length).trimLeft();
        return;
      }
      if (!leading && s.toUpperCase().endsWith(marker.toUpperCase())) {
        s = s.substring(0, s.length - marker.length).trimRight();
        return;
      }
    }
  }

  takeSign();
  final beforeLeading = s;
  stripMarker(leading: true);
  final leadingMarker = s != beforeLeading;
  takeSign();
  // One marker per amount: `PKR 5 PKR` is not a single amount.
  if (!leadingMarker) stripMarker(leading: false);

  // A different currency's marker is a specific, useful error.
  final upper = s.toUpperCase();
  for (final other in Currency.known) {
    if (other == currency) continue;
    if (upper.contains(other.code) ||
        (other.symbol != currency.symbol && s.contains(other.symbol))) {
      throw MoneyParseException(MoneyParseError.wrongCurrency, input);
    }
  }

  if (s.isEmpty) throw MoneyParseException(MoneyParseError.empty, input);
  if (!RegExp(r'^[0-9., ]+$').hasMatch(s)) {
    throw MoneyParseException(MoneyParseError.invalidCharacter, input);
  }

  // 3. Integer and fractional parts.
  final parts = s.split('.');
  if (parts.length > 2) {
    throw MoneyParseException(MoneyParseError.multipleDecimalPoints, input);
  }
  final integerText = parts[0].trim();
  var fraction = parts.length == 2 ? parts[1] : '';
  if (integerText.isEmpty && fraction.isEmpty) {
    throw MoneyParseException(MoneyParseError.empty, input);
  }
  if (fraction.contains(',') || fraction.contains(' ')) {
    throw MoneyParseException(MoneyParseError.invalidGrouping, input);
  }
  if (fraction.length > currency.decimals) {
    final extra = fraction.substring(currency.decimals);
    if (extra.replaceAll('0', '').isNotEmpty) {
      throw MoneyParseException(MoneyParseError.tooManyDecimals, input);
    }
    // Exactly three fraction digits (all zeros here) is how Spanish and many
    // European locales write a thousands group: `5.000` is five thousand
    // there. Reading it as five would store a thousandth of the amount, so it
    // is refused and the person is asked to retype it.
    if (fraction.length == 3) {
      throw MoneyParseException(MoneyParseError.invalidGrouping, input);
    }
    fraction = fraction.substring(0, currency.decimals);
  }

  // 4. Grouping.
  var integerDigits = integerText;
  if (integerText.contains(RegExp(r'[, ]'))) {
    final separators = integerText.replaceAll(RegExp(r'[0-9]'), '').split('');
    if (separators.toSet().length != 1) {
      throw MoneyParseException(MoneyParseError.invalidGrouping, input);
    }
    final groups = integerText.split(separators.first);
    final last = groups.last;
    final middle = groups.sublist(1, groups.length - 1);
    // A leading zero is not a thousands group: `0,500` is how a
    // comma-decimal user writes half a unit, not five hundred.
    final firstOk = groups.first.isNotEmpty &&
        groups.first.length <= 3 &&
        !groups.first.startsWith('0');
    final western = groups.skip(1).every((g) => g.length == 3);
    final indian = last.length == 3 && middle.every((g) => g.length == 2);
    if (!firstOk || !(western || indian)) {
      throw MoneyParseException(MoneyParseError.invalidGrouping, input);
    }
    integerDigits = groups.join();
  }

  // 5. Assemble minor units exactly.
  final digits = (integerDigits + fraction.padRight(currency.decimals, '0'))
      .replaceFirst(RegExp(r'^0+'), '');
  if (digits.length > 16) {
    throw MoneyParseException(MoneyParseError.tooLarge, input);
  }
  final magnitude = digits.isEmpty ? 0 : int.parse(digits);
  if (magnitude > Money.maxMinorUnits) {
    throw MoneyParseException(MoneyParseError.tooLarge, input);
  }
  return Money(negative ? -magnitude : magnitude, currency);
}
