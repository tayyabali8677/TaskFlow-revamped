/// The five priority levels. Frozen.
///
/// Ordered most urgent first, so `values.indexOf` is a usable sort key and
/// `compareTo` reads the way a person expects.
///
/// Colour is never the only signal for priority: each level also carries a
/// distinct glyph. See `docs/design/TOKENS.md` section 16.2.
library;

enum Priority implements Comparable<Priority> {
  veryHigh('very_high', 0),
  high('high', 1),
  medium('medium', 2),
  low('low', 3),
  veryLow('very_low', 4);

  const Priority(this.dbValue, this.rank);

  /// Stable string written to the database.
  final String dbValue;

  /// 0 is the most urgent. Lower sorts first.
  final int rank;

  @override
  int compareTo(Priority other) => rank.compareTo(other.rank);

  bool isMoreUrgentThan(Priority other) => rank < other.rank;

  static Priority fromDb(String value) => values.firstWhere(
        (p) => p.dbValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'unknown priority'),
      );
}
