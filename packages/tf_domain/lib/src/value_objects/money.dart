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
    final total = weights.fold<int>(0, (a, b) => a + b);
    if (total == 0) {
      throw ArgumentError.value(weights, 'weights', 'must not sum to zero');
    }

    final parts = <int>[];
    var allocated = 0;
    for (final weight in weights) {
      final share = (minorUnits * weight) ~/ total;
      parts.add(share);
      allocated += share;
    }

    // Truncation leaves a remainder; hand it out one unit at a time.
    var remainder = minorUnits - allocated;
    final step = remainder.isNegative ? -1 : 1;
    for (var i = 0; remainder != 0; i = (i + 1) % parts.length) {
      parts[i] += step;
      remainder -= step;
    }

    return parts.map((p) => Money(p, currency)).toList(growable: false);
  }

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
