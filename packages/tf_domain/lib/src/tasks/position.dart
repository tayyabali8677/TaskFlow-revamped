/// Gap-based ordering for manually sorted lists (decision D9).
///
/// Rows carry an integer `position`. A new row goes at the end, one step past
/// the last; an insert between two neighbours takes the midpoint, so a drag
/// restamps exactly one row, which keeps sync churn small. When two
/// neighbours run out of room, [needsRebalance] says so and [rebalance]
/// hands back evenly spaced positions for the whole list.
library;

abstract final class Position {
  /// Distance between neighbours after a rebalance or an append.
  static const int step = 1024;

  /// The position of the first row in an empty list.
  static const int first = step;

  /// Position for a row placed after [last]; [first] when the list is empty.
  static int append(int? last) => last == null ? first : last + step;

  /// Position for a row placed before [firstPosition].
  static int prepend(int? firstPosition) =>
      firstPosition == null ? first : firstPosition - step;

  /// Position strictly between [before] and [after], or null when no integer
  /// fits and the list needs a [rebalance]. Either bound may be null to mean
  /// "start" or "end" of the list.
  static int? between(int? before, int? after) {
    if (before == null && after == null) return first;
    if (before == null) return prepend(after);
    if (after == null) return append(before);
    if (after - before < 2) return null;
    return before + (after - before) ~/ 2;
  }

  /// Position for inserting at [index] into [sorted] (ascending positions),
  /// or null when there is no room.
  static int? insertAt(List<int> sorted, int index) {
    if (index < 0 || index > sorted.length) {
      throw RangeError.range(index, 0, sorted.length, 'index');
    }
    return between(
      index == 0 ? null : sorted[index - 1],
      index == sorted.length ? null : sorted[index],
    );
  }

  /// Whether [sorted] has neighbours with no room left between them, or
  /// duplicates, or is out of order.
  static bool needsRebalance(List<int> sorted) {
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] - sorted[i - 1] < 2) return true;
    }
    return false;
  }

  /// Evenly spaced positions for [count] rows: step, 2*step, ...
  static List<int> rebalance(int count) =>
      List<int>.generate(count, (i) => (i + 1) * step, growable: false);
}
