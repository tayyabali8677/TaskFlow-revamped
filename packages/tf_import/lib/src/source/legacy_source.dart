/// Reading the old app's export file.
///
/// The old app writes two flavours (`docs/superpowers/plans/
/// 2026-11-01-P0-scaffold-import.md` section 2.A):
///
/// * `taskflow-backup-YYYY-MM-DD.taskflow`: pretty-printed JSON, written when
///   the browser lacks `CompressionStream`.
/// * `taskflow-backup-YYYY-MM-DD.taskflow.gz`: gzip of compact JSON.
///
/// The flavour is detected by the gzip magic bytes, never by the file
/// extension: people rename files, and a `.taskflow` that is really gzip (or
/// the reverse) must still open.
///
/// Validation here is at least as strict as the old `importAppData` (which
/// required a truthy `version` and a present `tasks`), plus an explicit
/// `version == 2` check, because mapping rules are written against exactly the
/// v2 shape and silently importing another shape would produce wrong data
/// rather than an error.
library;

import 'dart:convert';
import 'dart:io' show GZipCodec;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import '../legacy/collections.dart';

/// The class of problem a file had. Stable: the importer UI keys its message
/// off this, and tests assert it.
enum LegacyFormatKind {
  /// Zero bytes, or text that is not valid UTF-8 / JSON.
  notJson,

  /// Starts with the gzip magic bytes but does not decompress.
  notGzip,

  /// Valid JSON, but the root is not an object.
  notAnObject,

  /// No usable `version` field.
  missingVersion,

  /// `version` is present but is not 2.
  unsupportedVersion,

  /// No `tasks` collection (the old importer's own validity check).
  missingTasks,

  /// A collection key holds something other than an array.
  wrongCollectionType,

  /// A compressed file inflates past the size cap (a decompression bomb, or
  /// simply not a TaskFlow export).
  tooLarge,
}

/// Thrown for any file the importer refuses to read. Carries a kind for code
/// and a message a person can act on.
final class LegacyFormatException implements Exception {
  const LegacyFormatException(this.kind, this.message);

  final LegacyFormatKind kind;
  final String message;

  @override
  String toString() => 'LegacyFormatException(${kind.name}): $message';
}

/// Upper bound on the inflated size of a gzip export: 512 MiB. The largest
/// real exports are tens of MiB (receipt images are base64).
const int defaultMaxInflatedBytes = 512 * 1024 * 1024;

class _TooLarge implements Exception {
  const _TooLarge();
}

/// Collects inflated chunks, aborting as soon as the total passes the cap, so
/// a bomb never gets to allocate its full output.
final class _CappedSink extends ByteConversionSinkBase {
  _CappedSink(this._max);

  final int _max;
  final BytesBuilder _out = BytesBuilder(copy: false);

  @override
  void add(List<int> chunk) {
    if (_out.length + chunk.length > _max) throw const _TooLarge();
    _out.add(chunk);
  }

  @override
  void close() {}

  Uint8List take() => _out.takeBytes();
}

/// Inflates a gzip stream in chunks. Dart's decoder neither enforces a size
/// limit nor reports a damaged or multi-member stream reliably, so the cap is
/// applied here and the trailer is verified by the caller.
Uint8List _inflate(Uint8List gz, int max) {
  final sink = _CappedSink(max);
  final conversion = GZipCodec().decoder.startChunkedConversion(sink);
  conversion.add(gz);
  conversion.close();
  return sink.take();
}

/// A validated, decoded legacy export.
///
/// Holds the original bytes' SHA-256 (the identity of the file for the import
/// ledger and the archive), but not the bytes themselves; the caller already
/// has them and may be about to archive them.
final class LegacySource {
  LegacySource._({
    required this.sha256,
    required this.byteLength,
    required this.wasGzip,
    required this.version,
    required this.exportedAt,
    required Map<String, Object?> json,
  }) : _json = json;

  /// Decodes and validates [bytes].
  ///
  /// Throws [LegacyFormatException] for every way a file can be wrong; never
  /// returns a half-valid source.
  factory LegacySource.fromBytes(
    Uint8List bytes, {
    int maxInflatedBytes = defaultMaxInflatedBytes,
  }) {
    final digest = crypto.sha256.convert(bytes).toString();

    final gzipped = bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b;
    Uint8List text = bytes;
    if (gzipped) {
      try {
        text = _inflate(bytes, maxInflatedBytes);
        // dart:io's decoder returns whatever it managed to inflate from a
        // truncated or corrupt stream instead of failing, so check the gzip
        // trailer (CRC-32 and length of the uncompressed data) ourselves.
        if (!_trailerMatches(bytes, text)) {
          throw const FormatException('checksum mismatch');
        }
      } on _TooLarge {
        throw LegacyFormatException(
          LegacyFormatKind.tooLarge,
          'The file decompresses to more than '
          '${maxInflatedBytes ~/ (1024 * 1024)} MiB, which no TaskFlow export '
          'does. It is not a valid export.',
        );
      } on Object catch (e) {
        throw LegacyFormatException(
          LegacyFormatKind.notGzip,
          'The file looks compressed but could not be decompressed ($e). '
          'It may be truncated or damaged; export it again from the old app.',
        );
      }
    }

    if (text.isEmpty) {
      throw const LegacyFormatException(
        LegacyFormatKind.notJson,
        'The file is empty.',
      );
    }

    // Strip a UTF-8 byte order mark: jsonDecode rejects it, and some editors
    // add one when a file is opened and saved.
    var start = 0;
    if (text.length >= 3 &&
        text[0] == 0xEF &&
        text[1] == 0xBB &&
        text[2] == 0xBF) {
      start = 3;
    }

    final Object? decoded;
    try {
      final body = utf8.decode(
        start == 0 ? text : Uint8List.sublistView(text, start),
      );
      decoded = jsonDecode(body);
    } on FormatException catch (e) {
      throw LegacyFormatException(
        LegacyFormatKind.notJson,
        'The file is not valid JSON text (${e.message}).',
      );
    }

    if (decoded is! Map<String, Object?>) {
      throw const LegacyFormatException(
        LegacyFormatKind.notAnObject,
        'The file is JSON but not a TaskFlow export: the top level is not an '
        'object.',
      );
    }

    final version = decoded['version'];
    if (version == null || version == 0 || version == false || version == '') {
      throw const LegacyFormatException(
        LegacyFormatKind.missingVersion,
        'This is not a TaskFlow export: it has no version field.',
      );
    }
    if (version is! num || version != 2) {
      throw LegacyFormatException(
        LegacyFormatKind.unsupportedVersion,
        'This export has version $version. Only version 2 exports can be '
        'imported.',
      );
    }

    if (decoded['tasks'] == null) {
      throw const LegacyFormatException(
        LegacyFormatKind.missingTasks,
        'This is not a TaskFlow export: it has no tasks list.',
      );
    }

    for (final key in legacyCollectionKeys) {
      final value = decoded[key];
      if (value != null && value is! List<Object?>) {
        throw LegacyFormatException(
          LegacyFormatKind.wrongCollectionType,
          'The "$key" section should be a list but is '
          '${_describe(value)}.',
        );
      }
    }

    final exportedAt = decoded['exportedAt'];
    return LegacySource._(
      sha256: digest,
      byteLength: bytes.length,
      wasGzip: gzipped,
      version: version.toInt(),
      exportedAt: exportedAt is String ? exportedAt : null,
      json: decoded,
    );
  }

  /// Hex SHA-256 of the ORIGINAL bytes (before decompression).
  final String sha256;

  /// Size of the original file.
  final int byteLength;

  /// Whether the file was gzip-compressed.
  final bool wasGzip;

  /// Always 2 (anything else is rejected).
  final int version;

  /// The export's own `exportedAt`, verbatim, or null if absent/not a string.
  final String? exportedAt;

  final Map<String, Object?> _json;

  /// The rows of [key] exactly as decoded, or an empty list when the export
  /// omits it (every collection except the first five is optional).
  List<Object?> collection(String key) {
    final value = _json[key];
    return value is List<Object?> ? value : const [];
  }

  /// Whether [key] is present as a list (even an empty one).
  bool hasCollection(String key) => _json[key] is List<Object?>;

  /// The `settings` object, or null when absent or not an object.
  Map<String, Object?>? get settings {
    final value = _json['settings'];
    return value is Map<String, Object?> ? value : null;
  }

  /// Top-level keys that are neither a known collection nor `version`,
  /// `exportedAt` or `settings`. A newer export may add collections; they are
  /// reported, never silently dropped.
  List<String> get unknownTopLevelKeys {
    const container = {'version', 'exportedAt', 'settings'};
    final known = legacyCollectionKeys.toSet();
    return [
      for (final k in _json.keys)
        if (!container.contains(k) && !known.contains(k)) k,
    ]..sort();
  }

  static String _describe(Object? value) => switch (value) {
        Map<String, Object?>() => 'an object',
        String() => 'text',
        num() => 'a number',
        bool() => 'true/false',
        _ => 'something else',
      };
}

/// Whether the gzip trailer (last 8 bytes: CRC-32, then length mod 2^32, both
/// little-endian) agrees with the inflated [data].
bool _trailerMatches(Uint8List gz, Uint8List data) {
  if (gz.length < 18) return false;
  final t = gz.length - 8;
  final crc = gz[t] | gz[t + 1] << 8 | gz[t + 2] << 16 | gz[t + 3] << 24;
  final size = gz[t + 4] | gz[t + 5] << 8 | gz[t + 6] << 16 | gz[t + 7] << 24;
  return size == (data.length & 0xFFFFFFFF) && crc == _crc32(data);
}

final List<int> _crcTable = () {
  final table = List<int>.filled(256, 0);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    table[n] = c;
  }
  return table;
}();

int _crc32(Uint8List data) {
  var c = 0xFFFFFFFF;
  for (final b in data) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
