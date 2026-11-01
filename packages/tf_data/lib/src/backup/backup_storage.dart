/// Where backup files live, behind a small interface, plus the retention
/// policy.
library;

import 'dart:io';
import 'dart:typed_data';

import 'backup_format.dart';
import 'backup_service.dart';

/// Minimal file operations the backup vault needs. Implemented over a
/// directory by [DirectoryBackupStorage]; tests may fake it.
abstract interface class BackupStorage {
  /// Writes [bytes] under [name] atomically: a reader (or a crash) sees the
  /// old file or the complete new one, never a partial file.
  Future<void> write(String name, Uint8List bytes);

  /// Names of every file in the location (not paths).
  Future<List<String>> list();

  Future<Uint8List> read(String name);

  Future<void> delete(String name);
}

/// [BackupStorage] over a directory: temp file, flush to disk, rename.
class DirectoryBackupStorage implements BackupStorage {
  DirectoryBackupStorage(this.directory);

  final Directory directory;

  /// Suffix of in-flight files. Never matches [BackupVault.isBackupName].
  static const String tempSuffix = '.tmp';

  @override
  Future<void> write(String name, Uint8List bytes) async {
    await directory.create(recursive: true);
    final target = File('${directory.path}${Platform.pathSeparator}$name');
    final temp = File('${target.path}$tempSuffix');
    try {
      final raf = await temp.open(mode: FileMode.write);
      try {
        await raf.writeFrom(bytes);
        await raf.flush();
      } finally {
        await raf.close();
      }
      // Rename within one directory replaces atomically on POSIX and on
      // Windows (Dart uses MoveFileEx with replace).
      await temp.rename(target.path);
      await _syncDirectory();
    } on Object {
      if (temp.existsSync()) await temp.delete();
      rethrow;
    }
  }

  /// Best-effort fsync of the directory so the rename itself survives power
  /// loss. Not possible on every platform (Windows cannot open a directory
  /// for writing); a failure is ignored because the file content is already
  /// flushed and verified by the vault.
  Future<void> _syncDirectory() async {
    try {
      final raf = await File(directory.path).open();
      try {
        await raf.flush();
      } finally {
        await raf.close();
      }
    } on Object {
      // Unsupported here; nothing to do.
    }
  }

  @override
  Future<List<String>> list() async {
    if (!directory.existsSync()) return const [];
    return [
      await for (final e in directory.list(followLinks: false))
        if (e is File) e.uri.pathSegments.last,
    ];
  }

  @override
  Future<Uint8List> read(String name) =>
      File('${directory.path}${Platform.pathSeparator}$name').readAsBytes();

  @override
  Future<void> delete(String name) async {
    final f = File('${directory.path}${Platform.pathSeparator}$name');
    if (f.existsSync()) await f.delete();
  }
}

/// Writes, verifies and rotates backups in one [BackupStorage].
///
/// Policy (decision D9): keep the newest [keep] backups (default 4). Only
/// files this vault would have named are ever pruned, so a user's own files in
/// a chosen folder are never touched. A backup is read back and verified
/// before any older one is deleted, so a bad write can never rotate out the
/// last good backup.
final class BackupVault {
  BackupVault(this.storage, this.service, {this.keep = 4}) {
    if (keep < 1) throw ArgumentError.value(keep, 'keep', 'must be >= 1');
  }

  final BackupStorage storage;
  final BackupService service;
  final int keep;

  /// `taskflow-backup-20261101T120000Z.tfbackup`. Sorts chronologically as
  /// plain text, which is what makes rotation independent of file timestamps
  /// (copying or restoring a folder resets those).
  static String nameFor(DateTime when) {
    final u = when.toUtc();
    String p(int n, [int w = 2]) => n.toString().padLeft(w, '0');
    return 'taskflow-backup-${p(u.year, 4)}${p(u.month)}${p(u.day)}'
        'T${p(u.hour)}${p(u.minute)}${p(u.second)}Z.$backupFileExtension';
  }

  static final RegExp _name = RegExp(
    r'^taskflow-backup-\d{8}T\d{6}Z\.' '$backupFileExtension\$',
  );

  static bool isBackupName(String name) => _name.hasMatch(name);

  /// Backups in the location, newest first.
  Future<List<String>> listBackups() async {
    final names = (await storage.list()).where(isBackupName).toList()
      ..sort((a, b) => b.compareTo(a));
    return names;
  }

  /// Creates a backup, stores it atomically, verifies it, then prunes.
  ///
  /// Returns the new file's name. Throws without pruning if anything fails.
  Future<String> backupNow(DateTime now) async {
    final bytes = await service.createBackup();
    final name = nameFor(now);
    await storage.write(name, bytes);
    // Read back and fully verify: a disk that lies is found now, not at the
    // moment the user needs the file.
    await service.inspect(await storage.read(name));
    await prune(protect: name);
    return name;
  }

  /// Deletes verified backups beyond the newest [keep]. [protect] is never
  /// deleted.
  ///
  /// Only backups that pass verification count toward [keep]: a damaged file
  /// must never push the last good backup out. Damaged files are left alone
  /// (they are not ours to destroy silently; the UI marks them).
  Future<List<String>> prune({String? protect}) async {
    final all = await listBackups();
    final doomed = <String>[];
    var verified = 0;
    for (final n in all) {
      try {
        await service.inspect(await storage.read(n));
      } on Object {
        continue;
      }
      verified++;
      if (verified > keep && n != protect) doomed.add(n);
    }
    for (final n in doomed) {
      await storage.delete(n);
    }
    return doomed;
  }
}
