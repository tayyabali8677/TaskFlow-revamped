// ignore_for_file: avoid_slow_async_io
/// The `dart:io` [FileStore]: blobs in a directory the app owns (the
/// application-support directory's `files/`, chosen by the app; this class is
/// only given the directory and never persists a path).
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:tf_domain/tf_domain.dart' show Uuid;

import 'file_store.dart';

final class DirectoryFileStore extends FileStore {
  DirectoryFileStore(this.root);

  /// The directory the blobs live under. Not written anywhere.
  final Directory root;

  Directory get _tmp => Directory('${root.path}${Platform.pathSeparator}.tmp');

  File _file(String key) {
    if (!isValidStorageKey(key)) {
      throw ArgumentError.value(key, 'key', 'not a storage key');
    }
    final sep = Platform.pathSeparator;
    return File(
      '${root.path}$sep${key.substring(0, 2)}$sep${key.substring(3)}',
    );
  }

  @override
  Future<StoredFile> put(Stream<List<int>> bytes) async {
    await _tmp.create(recursive: true);
    final temp = File('${_tmp.path}${Platform.pathSeparator}${Uuid.v7()}');
    final digest = StreamingDigest();
    final sink = temp.openWrite();
    try {
      await for (final chunk in bytes) {
        digest.add(chunk);
        sink.add(chunk);
      }
      await sink.flush();
      await sink.close();
    } catch (_) {
      try {
        await sink.close();
      } catch (_) {}
      if (await temp.exists()) await temp.delete();
      rethrow;
    }
    final sha = digest.close();
    final key = storageKeyFor(sha);
    final target = _file(key);
    if (await target.exists() && await target.length() == digest.size) {
      // Already stored: same bytes, nothing to rewrite. Refresh the time: the
      // blob is wanted again, so the collector must not read it as an old
      // orphan.
      await temp.delete();
      try {
        await target.setLastModified(DateTime.now());
      } on FileSystemException {
        // Gone or read-only meanwhile; the put below the caller reports it.
      }
    } else {
      await target.parent.create(recursive: true);
      await temp.rename(target.path);
    }
    return StoredFile(sha256: sha, sizeBytes: digest.size, key: key);
  }

  @override
  Future<Uint8List?> read(String key) async {
    if (!isValidStorageKey(key)) return null;
    final f = _file(key);
    return await f.exists() ? f.readAsBytes() : null;
  }

  @override
  Future<bool> exists(String key) async =>
      isValidStorageKey(key) && await _file(key).exists();

  @override
  Future<int?> sizeOf(String key) async {
    if (!isValidStorageKey(key)) return null;
    final f = _file(key);
    return await f.exists() ? f.length() : null;
  }

  @override
  Future<int?> modifiedAtMillis(String key) async {
    if (!isValidStorageKey(key)) return null;
    final f = _file(key);
    return await f.exists()
        ? (await f.lastModified()).millisecondsSinceEpoch
        : null;
  }

  @override
  Future<bool> delete(String key) async {
    if (!isValidStorageKey(key)) return false;
    final f = _file(key);
    if (!await f.exists()) return false;
    await f.delete();
    return true;
  }

  @override
  Future<List<String>> keys() async {
    if (!await root.exists()) return const [];
    final out = <String>[];
    await for (final dir in root.list()) {
      if (dir is! Directory) continue;
      final prefix = dir.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      if (prefix.length != 2) continue;
      await for (final f in dir.list()) {
        if (f is! File) continue;
        final key = '$prefix/${f.uri.pathSegments.last}';
        if (isValidStorageKey(key)) out.add(key);
      }
    }
    return out..sort();
  }

  /// Removes partial writes older than [olderThan] left by a crash. Safe to
  /// call at start-up.
  Future<int> cleanTemp({Duration olderThan = const Duration(hours: 1)}) async {
    if (!await _tmp.exists()) return 0;
    var n = 0;
    final cutoff = DateTime.now().subtract(olderThan);
    await for (final f in _tmp.list()) {
      if (f is File && (await f.lastModified()).isBefore(cutoff)) {
        await f.delete();
        n++;
      }
    }
    return n;
  }
}
