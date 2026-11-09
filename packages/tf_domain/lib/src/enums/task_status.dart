/// The six task statuses. Frozen: they come from the original app's
/// `TaskStatus` type and are seeded as the defaults in a user-editable table.
///
/// The design boards at one point generated a generic project-management
/// vocabulary ("on track", "at risk", "blocked"). That is not this product's
/// vocabulary and was corrected in `docs/design/TOKENS.md` section 16.1.
library;

enum TaskStatus {
  completed('completed'),
  inProgress('in_progress'),
  pending('pending'),
  notStarted('not_started'),
  onHold('on_hold'),
  cancelled('cancelled');

  const TaskStatus(this.dbValue);

  /// Stable string written to the database. Never derive this from [name]:
  /// renaming the Dart identifier would silently rewrite stored data.
  final String dbValue;

  /// Whether this status means the work is finished with, either way.
  bool get isClosed => this == completed || this == cancelled;

  /// Whether an occurrence in this status still expects action.
  bool get isOpen => !isClosed;

  static TaskStatus fromDb(String value) => values.firstWhere(
        (s) => s.dbValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'unknown status'),
      );
}
