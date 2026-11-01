/// Local-only store of what this device registered with the OS.
///
/// `reminder_registrations` is `SyncClass.localOnly`: no tracking columns, no
/// stamping, no tombstones. Rows are cache entries, deleted physically (nothing
/// replicates, so nothing can be lost). The reminder reconciler (P1-T20) owns
/// the content; the S-24 status screen reads it.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';

/// Whether the OS accepted a registration.
enum RegistrationStatus {
  registered('registered'),
  failed('failed'),
  cancelled('cancelled'),
  fired('fired');

  const RegistrationStatus(this.dbValue);

  final String dbValue;

  static RegistrationStatus fromDb(String value) => values.firstWhere(
        (s) => s.dbValue == value,
        orElse: () => throw ArgumentError.value(
            value, 'value', 'unknown registration status'),
      );
}

/// One OS registration, as the reconciler sees it.
final class ReminderRegistration {
  const ReminderRegistration({
    required this.id,
    required this.reminderId,
    required this.fireAtUtcMs,
    required this.osId,
    required this.status,
    required this.registeredAt,
    this.occurrenceDate,
    this.error,
  });

  /// Stable id of the registration (the reconciler derives it from the
  /// planned notification, so re-planning upserts rather than duplicates).
  final String id;
  final String reminderId;
  final LocalDate? occurrenceDate;
  final int fireAtUtcMs;
  final int osId;
  final RegistrationStatus status;
  final String? error;
  final int registeredAt;

  ReminderRegistration copyWith({
    RegistrationStatus? status,
    String? error,
    bool clearError = false,
  }) =>
      ReminderRegistration(
        id: id,
        reminderId: reminderId,
        occurrenceDate: occurrenceDate,
        fireAtUtcMs: fireAtUtcMs,
        osId: osId,
        status: status ?? this.status,
        error: clearError ? null : error ?? this.error,
        registeredAt: registeredAt,
      );

  @override
  bool operator ==(Object other) =>
      other is ReminderRegistration &&
      other.id == id &&
      other.reminderId == reminderId &&
      other.occurrenceDate == occurrenceDate &&
      other.fireAtUtcMs == fireAtUtcMs &&
      other.osId == osId &&
      other.status == status &&
      other.error == error &&
      other.registeredAt == registeredAt;

  @override
  int get hashCode => Object.hash(id, reminderId, occurrenceDate, fireAtUtcMs,
      osId, status, error, registeredAt);

  @override
  String toString() => 'ReminderRegistration($id, reminder $reminderId, '
      'os $osId, ${status.dbValue})';
}

/// CRUD over `reminder_registrations`.
final class ReminderRegistrationStore {
  ReminderRegistrationStore(this._db);

  final TaskFlowDatabase _db;

  static ReminderRegistration fromRow(ReminderRegistrationRow row) =>
      ReminderRegistration(
        id: row.id,
        reminderId: row.reminderId,
        occurrenceDate: row.occurrenceDate,
        fireAtUtcMs: row.fireAtUtcMs,
        osId: row.osId,
        status: RegistrationStatus.fromDb(row.status),
        error: row.error,
        registeredAt: row.registeredAt,
      );

  static ReminderRegistrationsCompanion _companion(ReminderRegistration r) =>
      ReminderRegistrationsCompanion(
        id: Value(r.id),
        reminderId: Value(r.reminderId),
        occurrenceDate: Value(r.occurrenceDate),
        fireAtUtcMs: Value(r.fireAtUtcMs),
        osId: Value(r.osId),
        status: Value(r.status.dbValue),
        error: Value(r.error),
        registeredAt: Value(r.registeredAt),
      );

  /// Inserts or replaces by id.
  Future<void> upsert(ReminderRegistration registration) => _db
      .into(_db.reminderRegistrations)
      .insertOnConflictUpdate(_companion(registration));

  Future<ReminderRegistration?> find(String id) async {
    final row = await (_db.select(_db.reminderRegistrations)
          ..where((r) => r.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : fromRow(row);
  }

  /// Sets the status (and error) of one registration. Returns whether it
  /// existed.
  Future<bool> markStatus(
    String id,
    RegistrationStatus status, {
    String? error,
  }) async {
    final changed = await (_db.update(_db.reminderRegistrations)
          ..where((r) => r.id.equals(id)))
        .write(
      ReminderRegistrationsCompanion(
        status: Value(status.dbValue),
        error: Value(error),
      ),
    );
    return changed > 0;
  }

  Future<List<ReminderRegistration>> listAll() =>
      _query().get().then((rows) => rows.map(fromRow).toList());

  Stream<List<ReminderRegistration>> watchAll() =>
      _query().watch().map((rows) => rows.map(fromRow).toList());

  Future<List<ReminderRegistration>> forReminder(String reminderId) => _query(
        where: (r) => r.reminderId.equals(reminderId),
      ).get().then((rows) => rows.map(fromRow).toList());

  /// Registrations with [status], soonest first.
  Future<List<ReminderRegistration>> byStatus(RegistrationStatus status) =>
      _query(where: (r) => r.status.equals(status.dbValue))
          .get()
          .then((rows) => rows.map(fromRow).toList());

  /// Registrations firing in [fromUtcMs]..[toUtcMs] inclusive, soonest first,
  /// optionally limited to [status].
  Future<List<ReminderRegistration>> firingBetween(
    int fromUtcMs,
    int toUtcMs, {
    RegistrationStatus? status,
  }) =>
      _query(
        where: (r) {
          final range = r.fireAtUtcMs.isBetweenValues(fromUtcMs, toUtcMs);
          return status == null
              ? range
              : range & r.status.equals(status.dbValue);
        },
      ).get().then((rows) => rows.map(fromRow).toList());

  /// Applies a reconciler pass atomically: removes [deleteIds] first (so an
  /// OS id they held can be reused), then upserts [upserts].
  Future<void> applyBatch({
    Iterable<String> deleteIds = const [],
    Iterable<ReminderRegistration> upserts = const [],
  }) {
    return _db.transaction(() async {
      for (final id in deleteIds) {
        await (_db.delete(_db.reminderRegistrations)
              ..where((r) => r.id.equals(id)))
            .go();
      }
      for (final registration in upserts) {
        await upsert(registration);
      }
    });
  }

  /// Replaces the whole table with [registrations] in one transaction.
  Future<void> replaceAll(Iterable<ReminderRegistration> registrations) {
    return _db.transaction(() async {
      await _db.delete(_db.reminderRegistrations).go();
      for (final registration in registrations) {
        await upsert(registration);
      }
    });
  }

  /// Physically removes every registration of [reminderId] (the reminder was
  /// deleted and its OS notifications cancelled). Returns the count removed.
  Future<int> deleteForReminder(String reminderId) =>
      (_db.delete(_db.reminderRegistrations)
            ..where((r) => r.reminderId.equals(reminderId)))
          .go();

  SimpleSelectStatement<$ReminderRegistrationsTable, ReminderRegistrationRow>
      _query({Expression<bool> Function($ReminderRegistrationsTable)? where}) {
    final q = _db.select(_db.reminderRegistrations);
    if (where != null) q.where(where);
    q.orderBy([
      (r) => OrderingTerm.asc(r.fireAtUtcMs),
      (r) => OrderingTerm.asc(r.id),
    ]);
    return q;
  }
}
