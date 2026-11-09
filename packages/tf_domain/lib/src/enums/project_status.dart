/// A project's lifecycle state (P1 D12). Matches the old app's
/// `Project.status` values.
enum ProjectStatus {
  active('active'),
  paused('paused'),
  completed('completed'),
  archived('archived');

  const ProjectStatus(this.dbValue);

  /// Stable string written to the database.
  final String dbValue;

  static ProjectStatus fromDb(String value) => values.firstWhere(
        (s) => s.dbValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'unknown project status'),
      );
}
