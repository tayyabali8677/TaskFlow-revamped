/// Keeps one phone with a wrong clock from dragging the whole group forward.
library;

import 'row_state.dart';

/// A hybrid logical clock absorbs the largest time it ever sees. If a phone
/// set to the year 2031 syncs once, every device would stamp from then on
/// above 2031 and a real edit made later would lose to that phone's old ones.
/// Rows carrying a clock too far ahead of local wall time are held back
/// instead of absorbed, and shown in diagnostics.
final class SkewGuard {
  const SkewGuard({this.maxFuture = const Duration(hours: 24)});

  /// How far ahead of local wall time a remote clock may be.
  final Duration maxFuture;

  /// Wall millis encoded in the newest clock of [row].
  static int newestMillis(RowState row) =>
      int.parse(row.hlc.substring(0, 12), radix: 16);

  bool isSkewed(RowState row, int nowMs) =>
      newestMillis(row) > nowMs + maxFuture.inMilliseconds;

  /// Splits [rows] into those safe to apply and those to park.
  ({List<RowState> ok, List<RowState> skewed}) split(
    Iterable<RowState> rows,
    int nowMs,
  ) {
    final ok = <RowState>[];
    final skewed = <RowState>[];
    for (final r in rows) {
      (isSkewed(r, nowMs) ? skewed : ok).add(r);
    }
    return (ok: ok, skewed: skewed);
  }
}
