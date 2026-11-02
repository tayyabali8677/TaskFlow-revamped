/// Segment codec: canonical JSON lines, gzip, optional cipher, SHA-256 name.
///
/// Layout of the plain text (before gzip): a header line, then one row state
/// per line, each line canonical JSON, the text ending in a newline. The
/// newline and the header's row count are what make a truncated segment
/// detectable even if some tool re-serialised the gzip around the damage.
library;

import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import '../core/canonical_json.dart';
import '../core/peer_meta.dart';
import '../core/row_state.dart';
import 'cipher.dart';
import 'segment.dart';

/// Why a segment was refused.
enum SegmentFailure {
  /// The bytes do not hash to the name they were filed under. A partial
  /// upload, a damaged copy or a substitution. Ignore and retry later.
  hashMismatch,

  /// The cipher refused it: wrong key, wrong identity, or modified.
  cipher,

  /// Decompression failed or ended early.
  corrupt,

  /// Decoded text is larger than the codec's cap.
  tooLarge,

  /// Well-formed container, wrong content: bad header, row count, bad row, or
  /// a segment filed under another device or sequence number.
  malformed,

  /// The writer speaks a protocol this build does not. Not damage: the
  /// segment must be held until this device upgrades.
  unsupportedProtocol,
}

/// A segment could not be decoded.
final class SegmentFormatException implements Exception {
  const SegmentFormatException(this.reason, this.message);
  final SegmentFailure reason;
  final String message;

  @override
  String toString() => 'SegmentFormatException(${reason.name}): $message';
}

/// Encoded bytes and the name they must be stored under.
final class EncodedSegment {
  const EncodedSegment(this.ref, this.bytes);
  final SegmentRef ref;
  final Uint8List bytes;
}

/// Converts [Segment]s to and from stored bytes.
final class SegmentCodec {
  const SegmentCodec({
    this.cipher = const NoCipher(),
    this.maxDecodedBytes = 64 * 1024 * 1024,
  });

  /// Wraps the compressed bytes. Defaults to none.
  final SegmentCipher cipher;

  /// Largest plain text accepted, a guard against decompression bombs from a
  /// hostile or broken peer.
  final int maxDecodedBytes;

  /// Serialises [segment]. The same segment always produces the same bytes
  /// and so the same name, which makes a republish after a crash harmless.
  EncodedSegment encode(Segment segment) {
    final lines = StringBuffer()
      ..write(
        canonicalJson({
          'protocol': segment.protocolVersion,
          'schema': segment.schemaVersion,
          'device': segment.deviceId,
          'seq': segment.seq,
          'kind': segment.kind.name,
          'created': segment.createdWallMs,
          'rows': segment.rows.length,
          if (segment.acked.isNotEmpty) 'ack': segment.acked,
        }),
      )
      ..write('\n');
    for (final row in segment.rows) {
      lines
        ..write(row.toCanonicalJson())
        ..write('\n');
    }
    final packed =
        Uint8List.fromList(gzip.encode(utf8.encode(lines.toString())));
    final sealed = cipher.seal(
      packed,
      context: _context(segment.deviceId, segment.seq),
    );
    final digest = crypto.sha256.convert(sealed).toString();
    return EncodedSegment(
      SegmentRef(deviceId: segment.deviceId, seq: segment.seq, sha256: digest),
      sealed,
    );
  }

  /// Parses stored [bytes].
  ///
  /// With [expect] (always known when reading from a mailbox listing) the hash
  /// is checked first, the cipher context is taken from it, and the decoded
  /// header must match it. Without it the cipher context is empty, which only
  /// suits [NoCipher].
  ///
  /// Throws [SegmentFormatException]; never returns partial data.
  Segment decode(Uint8List bytes, {SegmentRef? expect}) {
    if (expect != null) {
      final actual = crypto.sha256.convert(bytes).toString();
      if (actual != expect.sha256) {
        throw SegmentFormatException(
          SegmentFailure.hashMismatch,
          'Bytes hash to $actual, filed as ${expect.sha256}',
        );
      }
    }

    final Uint8List packed;
    try {
      packed = cipher.open(
        bytes,
        context: expect == null ? '' : _context(expect.deviceId, expect.seq),
      );
    } on CipherException catch (e) {
      throw SegmentFormatException(SegmentFailure.cipher, e.message);
    }

    final String text;
    try {
      text = utf8.decode(_gunzipCapped(packed));
    } on _TooLarge {
      throw SegmentFormatException(
        SegmentFailure.tooLarge,
        'Decoded text exceeds $maxDecodedBytes bytes',
      );
    } on FormatException catch (e) {
      throw SegmentFormatException(SegmentFailure.corrupt, e.message);
    } on Exception catch (e) {
      throw SegmentFormatException(SegmentFailure.corrupt, e.toString());
    }

    if (!text.endsWith('\n')) {
      throw const SegmentFormatException(
        SegmentFailure.malformed,
        'Text does not end in a newline: truncated or empty',
      );
    }
    final lines = text.substring(0, text.length - 1).split('\n');

    final Object? headerJson;
    try {
      headerJson = jsonDecode(lines.first);
    } on FormatException catch (e) {
      throw SegmentFormatException(
        SegmentFailure.malformed,
        'Header is not JSON: ${e.message}',
      );
    }
    if (headerJson is! Map<String, Object?>) {
      throw const SegmentFormatException(
        SegmentFailure.malformed,
        'Header is not an object',
      );
    }
    final protocol = headerJson['protocol'];
    if (protocol is! int) {
      throw const SegmentFormatException(
        SegmentFailure.malformed,
        'Header has no protocol',
      );
    }
    if (protocol != syncProtocolVersion) {
      throw SegmentFormatException(
        SegmentFailure.unsupportedProtocol,
        'Protocol $protocol, this build speaks $syncProtocolVersion',
      );
    }

    final Segment head;
    final int rowCount;
    try {
      rowCount = _need<int>(headerJson, 'rows');
      final kindName = _need<String>(headerJson, 'kind');
      final kind = SegmentKind.values.where((k) => k.name == kindName);
      if (kind.isEmpty) throw FormatException('Unknown kind "$kindName"');
      head = Segment(
        protocolVersion: protocol,
        schemaVersion: _need<int>(headerJson, 'schema'),
        deviceId: _need<String>(headerJson, 'device'),
        seq: _need<int>(headerJson, 'seq'),
        kind: kind.single,
        createdWallMs: _need<int>(headerJson, 'created'),
        rows: const [],
        acked: _acked(headerJson['ack']),
      );
    } on FormatException catch (e) {
      throw SegmentFormatException(SegmentFailure.malformed, e.message);
    } on ArgumentError catch (e) {
      throw SegmentFormatException(SegmentFailure.malformed, '${e.message}');
    }

    if (expect != null &&
        (head.deviceId != expect.deviceId || head.seq != expect.seq)) {
      throw SegmentFormatException(
        SegmentFailure.malformed,
        'Segment says ${head.deviceId}#${head.seq}, filed as '
        '${expect.deviceId}#${expect.seq}',
      );
    }
    if (lines.length - 1 != rowCount) {
      throw SegmentFormatException(
        SegmentFailure.malformed,
        'Header promises $rowCount rows, found ${lines.length - 1}',
      );
    }

    final rows = <RowState>[];
    for (var i = 1; i < lines.length; i++) {
      try {
        rows.add(RowState.fromJson(jsonDecode(lines[i])));
      } on FormatException catch (e) {
        throw SegmentFormatException(
          SegmentFailure.malformed,
          'Row $i: ${e.message}',
        );
      }
    }
    return Segment(
      protocolVersion: head.protocolVersion,
      schemaVersion: head.schemaVersion,
      deviceId: head.deviceId,
      seq: head.seq,
      kind: head.kind,
      createdWallMs: head.createdWallMs,
      rows: rows,
      acked: head.acked,
    );
  }

  static Map<String, String> _acked(Object? json) {
    if (json == null) return const {};
    if (json is! Map<String, Object?>) {
      throw const FormatException('"ack" must be an object');
    }
    return {
      for (final e in json.entries)
        e.key: e.value is String
            ? e.value! as String
            : throw const FormatException('"ack" values are clocks'),
    };
  }

  Uint8List _gunzipCapped(Uint8List packed) {
    final out = BytesBuilder();
    final sink = _CapSink(out, maxDecodedBytes);
    final conversion = gzip.decoder.startChunkedConversion(sink);
    conversion.add(packed);
    conversion.close();
    final plain = out.takeBytes();
    // dart:io's decoder accepts a stream whose 8 byte trailer was cut off, so
    // check the gzip ISIZE field (plain length mod 2^32) ourselves.
    if (packed.length < 8) {
      throw const FormatException('Too short to be gzip');
    }
    final t = packed.length - 4;
    final isize = packed[t] |
        (packed[t + 1] << 8) |
        (packed[t + 2] << 16) |
        (packed[t + 3] << 24);
    if (isize != (plain.length & 0xFFFFFFFF)) {
      throw const FormatException('gzip trailer does not match: truncated');
    }
    return plain;
  }

  static String _context(String deviceId, int seq) => '$deviceId/$seq';

  static T _need<T>(Map<String, Object?> json, String key) {
    final v = json[key];
    if (v is! T) throw FormatException('Header needs "$key" as $T');
    return v;
  }
}

final class _TooLarge implements Exception {
  const _TooLarge();
}

final class _CapSink extends ByteConversionSinkBase {
  _CapSink(this._out, this._cap);

  final BytesBuilder _out;
  final int _cap;

  @override
  void add(List<int> chunk) {
    if (_out.length + chunk.length > _cap) throw const _TooLarge();
    _out.add(chunk);
  }

  @override
  void close() {}
}
