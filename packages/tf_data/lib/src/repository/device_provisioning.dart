/// First-launch device identity.
///
/// Every replicating row records which install wrote it, so the `device` row
/// must exist before the first write. Only the app knows its platform and a
/// sensible label, but the rule "generate once, never rewrite" is sync-layer
/// logic and lives here beside [SyncContext], not in the app.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';

/// Creates or reads this install's single `device` row.
final class DeviceProvisioning {
  DeviceProvisioning(this._db, {int Function()? wallClock})
      : _wallClock = wallClock ?? _systemWallClock;

  final TaskFlowDatabase _db;
  final int Function() _wallClock;

  static int _systemWallClock() => DateTime.now().millisecondsSinceEpoch;

  static const _platforms = {'windows', 'android'};

  /// This install's [DeviceId].
  ///
  /// On first launch generates one and writes the row (`label`, `platform`,
  /// `created_at`). On every later launch reads the existing row back and
  /// returns its id untouched: the arguments are ignored then, because
  /// changing the id would orphan the provenance of every row already stamped
  /// with the old one.
  ///
  /// Safe to call concurrently: the read-then-insert runs in a transaction, so
  /// racing callers still produce one row.
  Future<DeviceId> ensureDevice({
    required String platform,
    required String label,
  }) async {
    if (!_platforms.contains(platform)) {
      throw ArgumentError.value(
        platform,
        'platform',
        'must be one of ${_platforms.join(', ')}',
      );
    }

    return _db.transaction(() async {
      final existing = await (_db.select(_db.device)
            ..orderBy([(d) => OrderingTerm.asc(d.createdAt)])
            ..limit(1))
          .getSingleOrNull();
      if (existing != null) return DeviceId.parse(existing.id);

      final id = DeviceId.generate();
      await _db.into(_db.device).insert(
            DeviceCompanion.insert(
              id: id.toString(),
              label: label,
              platform: platform,
              createdAt: _wallClock(),
            ),
          );
      return id;
    });
  }
}
