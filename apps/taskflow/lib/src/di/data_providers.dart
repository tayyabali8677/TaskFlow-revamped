/// Providers for backup, restore and import (P0-T24, P0-T26).
///
/// Like `providers.dart`, this is a place that may name `TaskFlowDatabase`:
/// widgets and controllers receive the services built here, never the
/// database. Everything that touches the file system is behind an overridable
/// provider so tests run against a temp directory or a fake.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_import/tf_import.dart';

import 'data_busy.dart';
import 'providers.dart';

/// Runs [action] with a [Directory] that is resolved on first use.
///
/// `path_provider` is asynchronous, but the storage interfaces are built
/// synchronously inside providers.
final class _LazyDirectory {
  _LazyDirectory(this._resolve);

  final Future<Directory> Function() _resolve;
  Future<Directory>? _dir;

  Future<Directory> get dir => _dir ??= _resolve();
}

Future<Directory> _supportSubdir(String name) async {
  final base = await getApplicationSupportDirectory();
  return Directory(p.join(base.path, name));
}

/// [BackupStorage] over the app-managed `backups` folder, resolved lazily.
final class AppBackupStorage implements BackupStorage {
  AppBackupStorage([Future<Directory> Function()? resolve])
      : _lazy = _LazyDirectory(resolve ?? () => _supportSubdir('backups'));

  final _LazyDirectory _lazy;

  Future<DirectoryBackupStorage> get _inner async =>
      DirectoryBackupStorage(await _lazy.dir);

  /// The folder, for display (A section 5.1 item 3: the user can see where
  /// backups live but is never asked to browse working data).
  Future<String> get path async => (await _lazy.dir).path;

  @override
  Future<void> write(String name, Uint8List bytes) async =>
      (await _inner).write(name, bytes);

  @override
  Future<List<String>> list() async => (await _inner).list();

  @override
  Future<Uint8List> read(String name) async => (await _inner).read(name);

  @override
  Future<void> delete(String name) async => (await _inner).delete(name);
}

/// [SourceArchive] over the app-managed `import-archive` folder.
final class AppSourceArchive implements SourceArchive {
  AppSourceArchive([Future<Directory> Function()? resolve])
      : _lazy =
            _LazyDirectory(resolve ?? () => _supportSubdir('import-source'));

  final _LazyDirectory _lazy;

  Future<DirectorySourceArchive> get _inner async =>
      DirectorySourceArchive(await _lazy.dir);

  @override
  Future<ArchivedSource> save(Uint8List originalBytes, String sha256) async =>
      (await _inner).save(originalBytes, sha256);

  @override
  Future<Uint8List?> load(String sha256) async => (await _inner).load(sha256);

  @override
  Future<bool> contains(String sha256) async => (await _inner).contains(sha256);
}

/// Where backups are written. Override in tests.
final backupStorageProvider = Provider<BackupStorage>((ref) {
  return AppBackupStorage();
});

/// The backup folder as text, or null when the storage is not a folder.
final backupLocationProvider = FutureProvider<String?>((ref) async {
  final storage = ref.watch(backupStorageProvider);
  return storage is AppBackupStorage ? storage.path : null;
});

/// Where the original import files are kept. Override in tests.
final sourceArchiveProvider = Provider<SourceArchive>((ref) {
  return AppSourceArchive();
});

/// The app version, recorded inside every backup.
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    return (await PackageInfo.fromPlatform()).version;
  } on Object {
    return 'unknown';
  }
});

final backupServiceProvider = FutureProvider<BackupService>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final sync = await ref.watch(syncContextProvider.future);
  final version = await ref.watch(appVersionProvider.future);
  final now = ref.watch(clockProvider);
  return BackupService(
    db,
    appVersion: version,
    now: now,
    syncContext: sync,
  );
});

final backupVaultProvider = FutureProvider<BackupVault>((ref) async {
  final service = await ref.watch(backupServiceProvider.future);
  return BackupVault(ref.watch(backupStorageProvider), service);
});

final preferenceStoreProvider = FutureProvider<PreferenceStore>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final device = await ref.watch(deviceProvider.future);
  return DevicePreferencesStore(db, device);
});

final autoBackupProvider = FutureProvider<AutoBackup>((ref) async {
  return AutoBackup(
    vault: await ref.watch(backupVaultProvider.future),
    prefs: await ref.watch(preferenceStoreProvider.future),
    now: ref.watch(clockProvider),
    isBusy: () => ref.read(dataBusyProvider) != null,
  );
});

/// The importer bound to the working database.
final importPipelineProvider = FutureProvider<ImportPipeline>((ref) async {
  return ImportPipeline(
    db: await ref.watch(databaseProvider.future),
    sync: await ref.watch(syncContextProvider.future),
    archive: ref.watch(sourceArchiveProvider),
  );
});
