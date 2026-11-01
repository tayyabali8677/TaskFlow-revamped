/// Keeps the original export, so a later mapping version can be applied
/// without asking the owner for a new export (plan P0-T22, risk 1).
///
/// The archive stores the ORIGINAL bytes (never the decoded JSON) gzip
/// compressed under `<sha256>.taskflow.gz`, and verifies the checksum on the
/// way in and on the way out. The file implementation is pure `dart:io`; the
/// app passes a directory under its support folder.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

/// What was stored.
final class ArchivedSource {
  const ArchivedSource({
    required this.sha256,
    required this.originalBytes,
    required this.storedBytes,
    this.location,
  });

  /// Hex sha256 of the original bytes.
  final String sha256;

  /// Size of the original file.
  final int originalBytes;

  /// Size on disk (compressed).
  final int storedBytes;

  /// A path or other locator, when the implementation has one.
  final String? location;

  Map<String, Object?> toJson() => {
        'sha256': sha256,
        'originalBytes': originalBytes,
        'storedBytes': storedBytes,
        'location': location,
      };

  static ArchivedSource fromJson(Map<String, Object?> json) => ArchivedSource(
        sha256: json['sha256']! as String,
        originalBytes: json['originalBytes']! as int,
        storedBytes: json['storedBytes']! as int,
        location: json['location'] as String?,
      );
}

/// The archive failed its own integrity check.
final class SourceArchiveException implements Exception {
  const SourceArchiveException(this.message);

  final String message;

  @override
  String toString() => 'SourceArchiveException: $message';
}

/// Where original exports are kept.
abstract interface class SourceArchive {
  /// Stores [originalBytes], which must hash to [sha256]. Idempotent: saving
  /// the same file twice leaves one copy.
  Future<ArchivedSource> save(Uint8List originalBytes, String sha256);

  /// The original bytes stored under [sha256], verified, or null if absent.
  Future<Uint8List?> load(String sha256);

  /// Whether [sha256] is stored.
  Future<bool> contains(String sha256);
}

String _hex(List<int> bytes) => crypto.sha256.convert(bytes).toString();

final RegExp _sha = RegExp(r'^[0-9a-f]{64}$');

void _checkSha(String sha256) {
  if (!_sha.hasMatch(sha256)) {
    throw ArgumentError.value(sha256, 'sha256', 'not a lowercase hex sha256');
  }
}

void _checkMatch(Uint8List bytes, String sha256) {
  _checkSha(sha256);
  if (_hex(bytes) != sha256) {
    throw const SourceArchiveException(
      'The bytes do not match the checksum they were saved under.',
    );
  }
}

/// An in-memory archive, for tests and previews.
final class InMemorySourceArchive implements SourceArchive {
  final Map<String, Uint8List> _files = {};

  @override
  Future<ArchivedSource> save(Uint8List originalBytes, String sha256) async {
    _checkMatch(originalBytes, sha256);
    final gz = gzip.encode(originalBytes);
    _files[sha256] = Uint8List.fromList(gz);
    return ArchivedSource(
      sha256: sha256,
      originalBytes: originalBytes.length,
      storedBytes: gz.length,
      location: 'memory:$sha256',
    );
  }

  @override
  Future<bool> contains(String sha256) async => _files.containsKey(sha256);

  @override
  Future<Uint8List?> load(String sha256) async {
    final gz = _files[sha256];
    if (gz == null) return null;
    final bytes = Uint8List.fromList(gzip.decode(gz));
    if (_hex(bytes) != sha256) {
      throw SourceArchiveException('Archived copy of $sha256 is damaged.');
    }
    return bytes;
  }
}

/// Stores each export as `<directory>/<sha256>.taskflow.gz`.
///
/// The write goes to a temporary file, is flushed, read back and verified,
/// then renamed into place, so a crash never leaves a half-written archive
/// under a real name.
final class DirectorySourceArchive implements SourceArchive {
  DirectorySourceArchive(this.directory);

  final Directory directory;

  File _file(String sha256) =>
      File('${directory.path}${Platform.pathSeparator}$sha256.taskflow.gz');

  @override
  Future<ArchivedSource> save(Uint8List originalBytes, String sha256) async {
    _checkMatch(originalBytes, sha256);
    await directory.create(recursive: true);
    final target = _file(sha256);

    if (target.existsSync()) {
      Uint8List? existing;
      try {
        existing = await load(sha256);
      } on SourceArchiveException {
        existing = null; // damaged: replaced below
      }
      if (existing != null) {
        return ArchivedSource(
          sha256: sha256,
          originalBytes: existing.length,
          storedBytes: await target.length(),
          location: target.path,
        );
      }
    }

    final gz = gzip.encode(originalBytes);
    final temp = File('${target.path}.part');
    final handle = await temp.open(mode: FileMode.write);
    try {
      await handle.writeFrom(gz);
      await handle.flush();
    } finally {
      await handle.close();
    }
    final back = gzip.decode(await temp.readAsBytes());
    if (_hex(back) != sha256) {
      await temp.delete();
      throw const SourceArchiveException(
        'The archived copy did not read back identically; nothing kept.',
      );
    }
    await temp.rename(target.path);
    return ArchivedSource(
      sha256: sha256,
      originalBytes: originalBytes.length,
      storedBytes: gz.length,
      location: target.path,
    );
  }

  @override
  Future<bool> contains(String sha256) async {
    _checkSha(sha256);
    return _file(sha256).existsSync();
  }

  @override
  Future<Uint8List?> load(String sha256) async {
    _checkSha(sha256);
    final file = _file(sha256);
    if (!file.existsSync()) return null;
    final Uint8List bytes;
    try {
      bytes = Uint8List.fromList(gzip.decode(await file.readAsBytes()));
    } on Exception {
      throw SourceArchiveException('Archived copy of $sha256 is damaged.');
    }
    if (_hex(bytes) != sha256) {
      throw SourceArchiveException('Archived copy of $sha256 is damaged.');
    }
    return bytes;
  }
}
