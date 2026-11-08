/// Where the bytes of stored files live (P6-T06).
///
/// A file (a receipt photo or PDF) is two things: a ROW in the `files` table
/// (the hash, the size, the type, a storage key; it syncs) and the BYTES,
/// which live in app storage behind a [FileStore]. The row never holds a path:
/// the key is derived from the hash (`<first two hex>/<sha256>`) and only the
/// store turns a key into a location (04-SR section 8).
///
/// The store is content addressed, so putting the same bytes twice is one blob
/// and a blob is never modified in place. Backup policy for the bytes is in
/// `docs/handoff/DECISIONS.md` (P6 data layer).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

/// The largest file the app stores (the "max 10MB" of the receipt form).
const int maxStoredFileBytes = 10 * 1024 * 1024;

/// What a [FileStore] knows about the bytes it just stored.
final class StoredFile {
  const StoredFile({
    required this.sha256,
    required this.sizeBytes,
    required this.key,
  });

  /// Lower-case hex SHA-256 of the bytes.
  final String sha256;
  final int sizeBytes;

  /// `<first two hex>/<sha256>`, see [storageKeyFor].
  final String key;

  @override
  String toString() => 'StoredFile($key, $sizeBytes bytes)';
}

/// The bytes are larger than [maxStoredFileBytes]. Nothing was stored.
final class FileTooLargeException implements Exception {
  const FileTooLargeException(this.sizeBytes,
      [this.limit = maxStoredFileBytes]);

  /// The size seen when the limit was crossed (a stream stops there, so this
  /// can be less than the whole file).
  final int sizeBytes;
  final int limit;

  @override
  String toString() => 'FileTooLargeException: more than $limit bytes '
      '(saw $sizeBytes)';
}

/// The key a blob with this SHA-256 is stored under.
String storageKeyFor(String sha256) {
  if (!_hex64.hasMatch(sha256)) {
    throw ArgumentError.value(sha256, 'sha256', 'not 64 lower-case hex digits');
  }
  return '${sha256.substring(0, 2)}/$sha256';
}

final RegExp _hex64 = RegExp(r'^[0-9a-f]{64}$');
final RegExp _key = RegExp(r'^[0-9a-f]{2}/[0-9a-f]{64}$');

/// Whether [key] has the shape [storageKeyFor] produces and its prefix matches
/// its hash. Every store checks this before touching a location, so a key
/// from a hostile row cannot name a path.
bool isValidStorageKey(String key) =>
    _key.hasMatch(key) && key.substring(0, 2) == key.substring(3, 5);

/// The SHA-256 a valid [key] names.
String sha256OfKey(String key) {
  if (!isValidStorageKey(key)) {
    throw ArgumentError.value(key, 'key', 'not a storage key');
  }
  return key.substring(3);
}

/// Lower-case hex SHA-256 of [bytes].
String sha256Hex(List<int> bytes) => crypto.sha256.convert(bytes).toString();

/// Accumulates a SHA-256 and a size while bytes stream past, and enforces the
/// size limit as it goes (so an oversized file is refused after 10 MB, not
/// after it has been read whole).
final class StreamingDigest {
  StreamingDigest() {
    _input = crypto.sha256.startChunkedConversion(
      _DigestSink((d) => _digest = d),
    );
  }

  late final ByteConversionSink _input;
  crypto.Digest? _digest;
  int _size = 0;

  int get size => _size;

  /// Adds a chunk. Throws [FileTooLargeException] when the total would pass
  /// the limit.
  void add(List<int> chunk) {
    _size += chunk.length;
    if (_size > maxStoredFileBytes) throw FileTooLargeException(_size);
    _input.add(chunk);
  }

  /// The hex digest; no more chunks may follow.
  String close() {
    _input.close();
    return _digest.toString();
  }
}

final class _DigestSink implements Sink<crypto.Digest> {
  _DigestSink(this._onValue);
  final void Function(crypto.Digest) _onValue;
  @override
  void add(crypto.Digest data) => _onValue(data);
  @override
  void close() {}
}

/// Byte storage keyed by content hash.
abstract class FileStore {
  /// Stores the bytes of [bytes] (a stream, so a large file is never held
  /// twice), returning their hash, size and key. If the same bytes are already
  /// stored, nothing is rewritten (the blob's time is refreshed). If a blob of that key exists but is damaged
  /// (wrong size), it is replaced with these bytes.
  ///
  /// Throws [FileTooLargeException] past [maxStoredFileBytes]; nothing is left
  /// behind in that case.
  Future<StoredFile> put(Stream<List<int>> bytes);

  /// [put] for bytes already in memory.
  Future<StoredFile> putBytes(Uint8List bytes) async {
    if (bytes.length > maxStoredFileBytes) {
      throw FileTooLargeException(bytes.length);
    }
    return put(Stream<List<int>>.value(bytes));
  }

  /// The bytes under [key], or null when there are none.
  Future<Uint8List?> read(String key);

  Future<bool> exists(String key);

  /// The stored size of [key], or null when there is no blob.
  Future<int?> sizeOf(String key);

  /// When the blob was written (unix millis), or null when there is none.
  Future<int?> modifiedAtMillis(String key);

  /// Removes the blob. Returns whether there was one. Callers: the garbage
  /// collector and nothing else.
  Future<bool> delete(String key);

  /// Every key in the store.
  Future<List<String>> keys();
}

/// A [FileStore] in memory: tests, and a device with no storage to use.
final class MemoryFileStore extends FileStore {
  MemoryFileStore({int Function()? clock})
      : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  final int Function() _clock;
  final Map<String, Uint8List> _blobs = {};
  final Map<String, int> _written = {};

  @override
  Future<StoredFile> put(Stream<List<int>> bytes) async {
    final digest = StreamingDigest();
    final out = BytesBuilder(copy: false);
    await for (final chunk in bytes) {
      digest.add(chunk);
      out.add(chunk);
    }
    final sha = digest.close();
    final key = storageKeyFor(sha);
    final data = out.takeBytes();
    // A put of bytes already held also refreshes the time: the blob is wanted
    // again right now, so the collector must not read it as an old orphan.
    if (_blobs[key]?.length != data.length) _blobs[key] = data;
    _written[key] = _clock();
    return StoredFile(sha256: sha, sizeBytes: data.length, key: key);
  }

  @override
  Future<Uint8List?> read(String key) async =>
      isValidStorageKey(key) ? _blobs[key] : null;

  @override
  Future<bool> exists(String key) async =>
      isValidStorageKey(key) && _blobs.containsKey(key);

  @override
  Future<int?> sizeOf(String key) async =>
      isValidStorageKey(key) ? _blobs[key]?.length : null;

  @override
  Future<int?> modifiedAtMillis(String key) async =>
      isValidStorageKey(key) ? _written[key] : null;

  @override
  Future<bool> delete(String key) async {
    if (!isValidStorageKey(key)) return false;
    _written.remove(key);
    return _blobs.remove(key) != null;
  }

  @override
  Future<List<String>> keys() async => _blobs.keys.toList()..sort();

  /// Test hook: replaces the bytes under [key] without touching the clock, the
  /// way disk damage would.
  void corrupt(String key, Uint8List bytes) => _blobs[key] = bytes;
}
