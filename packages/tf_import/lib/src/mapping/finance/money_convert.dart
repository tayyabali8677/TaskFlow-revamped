/// Converting a legacy JS number (a double of MAJOR units) to integer minor
/// units, exactly.
///
/// ### The rule (documented, tested, versioned with the mapping version)
///
/// 1. The double is taken at its **exact binary value** (a [BigInt]
///    decomposition of the IEEE-754 bits). No `* 100` in floating point, no
///    `toStringAsFixed`, no parsing of a printed form. This is the value the
///    old app's own `toFixed(2)` rounds, so a figure the owner saw on screen
///    converts to the same figure.
/// 2. `exact * 10^decimals` is split into a whole part and a remainder. The
///    **residual** is the distance from that product to the nearest integer,
///    in minor units.
/// 3. Residual within tolerance (the larger of [floatArtefactTolerance], 1e-6
///    of a minor unit, and 4 spacings of the double) or a shortest
///    round-trip form with at most `decimals` places: a float
///    artefact of a value that really has `decimals` places (`0.1 + 0.2`,
///    `19.99`). Rounded to the nearest integer.
/// 4. Residual at or above the tolerance: the amount has sub-minor precision
///    (`10.005`). Under [SubMinorPolicy.reject] (default, plan T21) the record
///    is reported and skipped, because inventing or discarding a fraction of a
///    paisa on the owner's behalf is a decision, not a conversion. Under
///    [SubMinorPolicy.roundHalfAwayFromZero] it is rounded: exact ties
///    (representable halves such as 0.125) go away from zero, everything else
///    to nearest, judged on the exact binary value, so `1.005` (really
///    1.00499999999999989...) becomes 1.00 and `2.675` becomes 2.67, matching
///    JavaScript's `toFixed`.
/// 5. NaN, +/-Infinity, and any value whose magnitude in minor units exceeds
///    2^53 (the largest range where a double still represents every integer)
///    are rejected with a reason, never converted.
///
/// Sign is preserved: a negative opening balance is legitimate (overdraft).
/// Callers that need a positive magnitude check the sign themselves.
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:tf_domain/tf_domain.dart';

/// Largest magnitude, in minor units, that is converted: 2^53. Beyond this a
/// double cannot represent every integer, so the paisa itself is unknowable.
final BigInt maxMinorMagnitude = BigInt.one << 53;

/// Residual (in minor units) below which a fractional remainder is treated as
/// float noise rather than real sub-minor precision.
const double floatArtefactTolerance = 1e-6;

/// What to do with an amount that has real sub-minor precision.
enum SubMinorPolicy {
  /// Report and skip the record (default).
  reject,

  /// Round half away from zero on the exact value and warn.
  roundHalfAwayFromZero,
}

/// Why a number could not be converted.
enum MoneyRejection {
  notANumber('NaN'),
  infinite('Infinity'),
  outOfRange('magnitude beyond 2^53 minor units'),
  subMinorPrecision('amount has sub-minor precision');

  const MoneyRejection(this.description);
  final String description;
}

/// The outcome of one conversion: exactly one of [minor] or [rejection].
final class MoneyConversion {
  const MoneyConversion.converted(int this.minor, {this.rounded = false})
      : rejection = null;
  const MoneyConversion.rejected(MoneyRejection this.rejection)
      : minor = null,
        rounded = false;

  /// The amount in minor units, when converted.
  final int? minor;
  final MoneyRejection? rejection;

  /// True when a real sub-minor fraction was rounded away (only under
  /// [SubMinorPolicy.roundHalfAwayFromZero]); float-artefact cleanup is not
  /// "rounded".
  final bool rounded;

  bool get isConverted => minor != null;

  @override
  String toString() =>
      isConverted ? 'MoneyConversion($minor)' : 'MoneyConversion($rejection)';
}

/// Converts [value] (major units) to minor units of [currency].
MoneyConversion legacyNumberToMinor(
  num value, {
  Currency currency = Currency.pkr,
  SubMinorPolicy policy = SubMinorPolicy.reject,
}) {
  final scale = BigInt.from(currency.minorPerMajor);
  if (value is int) {
    return _finish(BigInt.from(value) * scale);
  }
  final d = value.toDouble();
  if (d.isNaN) return const MoneyConversion.rejected(MoneyRejection.notANumber);
  if (d.isInfinite) {
    return const MoneyConversion.rejected(MoneyRejection.infinite);
  }

  final negative = d.isNegative && d != 0;
  final (mantissa, exponent) = _decompose(d.abs());

  // |d| = mantissa * 2^exponent exactly.
  BigInt whole;
  var rounded = false;
  if (exponent >= 0) {
    whole = (mantissa * scale) << exponent;
  } else {
    final numerator = mantissa * scale;
    final shift = -exponent;
    final denominator = BigInt.one << shift;
    final q = numerator >> shift;
    final r = numerator - (q << shift);
    if (r == BigInt.zero) {
      whole = q;
    } else {
      final roundUp = (r << 1) >= denominator; // an exact half goes up
      whole = roundUp ? q + BigInt.one : q;
      final distance = roundUp ? denominator - r : r;
      // Residual in minor units, compared with a tolerance that grows with
      // the double's spacing: above ~1e8 major the spacing of a double
      // exceeds 1e-6 of a paisa, so a clean 2-dp value cannot be exact.
      final residual = distance.toDouble() / denominator.toDouble();
      final tolerance = max(
        floatArtefactTolerance,
        4 * scale.toDouble() * pow(2, exponent).toDouble(),
      );
      final isArtefact =
          residual <= tolerance || _shortestReprFits(d, currency.decimals);
      if (!isArtefact) {
        if (policy == SubMinorPolicy.reject) {
          return const MoneyConversion.rejected(
              MoneyRejection.subMinorPrecision);
        }
        rounded = true;
      }
    }
  }

  final result = _finish(negative ? -whole : whole);
  return rounded && result.isConverted
      ? MoneyConversion.converted(result.minor!, rounded: true)
      : result;
}

/// Rounds [value] to the nearest minor unit, ties away from zero, whatever the
/// residual. For the legacy *sums* (oracle balances, stored balances), which
/// carry float noise and are only ever compared, never imported. Still rejects
/// NaN, Infinity and out-of-range.
MoneyConversion legacyNumberToMinorRounded(
  num value, {
  Currency currency = Currency.pkr,
}) =>
    legacyNumberToMinor(
      value,
      currency: currency,
      policy: SubMinorPolicy.roundHalfAwayFromZero,
    );

MoneyConversion _finish(BigInt signed) {
  if (signed.abs() > maxMinorMagnitude) {
    return const MoneyConversion.rejected(MoneyRejection.outOfRange);
  }
  return MoneyConversion.converted(signed.toInt());
}

/// True when the shortest round-trip form of [d] has at most [decimals]
/// fractional digits: the value really was written with that many places.
bool _shortestReprFits(double d, int decimals) {
  final text = d.abs().toString();
  if (text.contains('e') || text.contains('E')) return false;
  final dot = text.indexOf('.');
  return dot < 0 || text.length - dot - 1 <= decimals;
}

/// Splits a finite non-negative double into `mantissa * 2^exponent`.
(BigInt, int) _decompose(double d) {
  if (d == 0) return (BigInt.zero, 0);
  final bits = (ByteData(8)..setFloat64(0, d)).getUint64(0);
  final biasedExponent = (bits >> 52) & 0x7ff;
  final fraction = bits & 0xfffffffffffff;
  if (biasedExponent == 0) {
    return (BigInt.from(fraction), -1074); // subnormal
  }
  return (BigInt.from(fraction | (1 << 52)), biasedExponent - 1075);
}
