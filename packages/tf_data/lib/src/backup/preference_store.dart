/// Small per-install key/value settings, backed by `device_preferences`.
///
/// Device preferences are excluded from backups and never replicate, which is
/// exactly right for "when did THIS install last back up".
library;

import 'package:tf_domain/tf_domain.dart';

import '../database.dart';

abstract interface class PreferenceStore {
  Future<String?> get(String key);
  Future<void> set(String key, String value);
  Future<void> remove(String key);
}

/// [PreferenceStore] over the `device_preferences` table.
final class DevicePreferencesStore implements PreferenceStore {
  DevicePreferencesStore(this._db, this._device);

  final TaskFlowDatabase _db;
  final DeviceId _device;

  String _id(String key) => '$_device:$key';

  @override
  Future<String?> get(String key) async {
    final row = await (_db.select(
      _db.devicePreferences,
    )..where((t) => t.id.equals(_id(key))))
        .getSingleOrNull();
    return row?.preferenceValue;
  }

  @override
  Future<void> set(String key, String value) =>
      _db.into(_db.devicePreferences).insertOnConflictUpdate(
            DevicePreferencesCompanion.insert(
              id: _id(key),
              deviceId: _device.toString(),
              preferenceKey: key,
              preferenceValue: value,
            ),
          );

  @override
  Future<void> remove(String key) => (_db.delete(
        _db.devicePreferences,
      )..where((t) => t.id.equals(_id(key))))
          .go();
}

/// In-memory [PreferenceStore] for tests.
final class MemoryPreferenceStore implements PreferenceStore {
  final Map<String, String> values = {};

  @override
  Future<String?> get(String key) async => values[key];

  @override
  Future<void> set(String key, String value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);
}
