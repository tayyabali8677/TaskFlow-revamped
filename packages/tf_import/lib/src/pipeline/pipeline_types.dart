/// Small types the UI and the runner share: progress and cancellation.
library;

/// Where a run is.
enum ImportPhase {
  /// Reading the file into typed records and mapping them (no database).
  planning,

  /// Storing the original file.
  archiving,

  /// Writing rows, in dependency order, inside the one transaction.
  writing,

  /// Reading back what was stored and reconciling balances.
  reconciling,

  /// Last checks and commit.
  committing,
}

/// One progress notification.
final class ImportProgress {
  const ImportProgress(this.phase, this.done, this.total);

  final ImportPhase phase;

  /// Rows handled so far in this phase (0 when the phase has no row count).
  final int done;

  /// Rows in this phase (0 when unknown).
  final int total;

  /// 0..1, or null when [total] is unknown. Suitable for a determinate bar.
  double? get fraction => total <= 0 ? null : (done / total).clamp(0.0, 1.0);

  @override
  String toString() => 'ImportProgress(${phase.name} $done/$total)';
}

/// Receives progress. Called synchronously from the runner; keep it cheap.
typedef ProgressSink = void Function(ImportProgress progress);

/// Asks a running import to stop. Checked between rows and once more right
/// before commit; a cancelled run rolls back and leaves the database
/// untouched.
final class CancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;
}

/// Thrown inside the runner when its [CancelToken] fires.
final class ImportCancelled implements Exception {
  const ImportCancelled();

  @override
  String toString() => 'ImportCancelled';
}
