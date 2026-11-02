/// A batch of row states one device publishes, and its content-addressed name.
library;

import 'package:tf_domain/tf_domain.dart' show Hlc;

import '../core/canonical_json.dart';
import '../core/peer_meta.dart';
import '../core/row_state.dart';

/// Whether a segment is an increment or a full copy of the sender's state.
enum SegmentKind {
  /// Rows changed since the sender's previous segment.
  delta,

  /// Every row the sender holds. How a new device bootstraps, and what log
  /// compaction leaves behind.
  snapshot,
}

final RegExp _hex64 = RegExp(r'^[0-9a-f]{64}$');
final RegExp _fileName = RegExp(r'^([1-9][0-9]{0,14})-([0-9a-f]{64})\.seg$');

/// Identity of a segment: writer, position in the writer's log, content hash.
///
/// The file name is `<seq>-<sha256>.seg` under the writer's directory. Because
/// the hash is part of the name, a duplicate, a replay and a half-uploaded file
/// are all harmless: only bytes matching the name are accepted.
final class SegmentRef {
  SegmentRef(
      {required this.deviceId, required this.seq, required this.sha256}) {
    if (!isSafeDeviceId(deviceId)) {
      throw ArgumentError.value(deviceId, 'deviceId', 'is not a safe id');
    }
    if (seq < 1) throw ArgumentError.value(seq, 'seq', 'must be >= 1');
    if (!_hex64.hasMatch(sha256)) {
      throw ArgumentError.value(sha256, 'sha256', 'must be 64 lowercase hex');
    }
  }

  /// Parses a directory entry. Returns null for anything that is not exactly
  /// the canonical name, which is how temp files, `.sync-conflict-` copies and
  /// other tools' leftovers are ignored.
  static SegmentRef? tryParseFileName(String deviceId, String fileName) {
    final m = _fileName.firstMatch(fileName);
    if (m == null || !isSafeDeviceId(deviceId)) return null;
    final seq = int.tryParse(m.group(1)!);
    if (seq == null || seq < 1) return null;
    return SegmentRef(deviceId: deviceId, seq: seq, sha256: m.group(2)!);
  }

  final String deviceId;
  final int seq;

  /// SHA-256 of the stored bytes, lowercase hex.
  final String sha256;

  String get fileName => '$seq-$sha256.seg';

  /// `<deviceId>/<seq>-<sha256>.seg`.
  String get path => '$deviceId/$fileName';

  @override
  bool operator ==(Object other) =>
      other is SegmentRef &&
      other.deviceId == deviceId &&
      other.seq == seq &&
      other.sha256 == sha256;

  @override
  int get hashCode => Object.hash(deviceId, seq, sha256);

  @override
  String toString() => 'SegmentRef($path)';
}

/// One published batch.
final class Segment {
  Segment({
    required this.protocolVersion,
    required this.schemaVersion,
    required this.deviceId,
    required this.seq,
    required this.kind,
    required this.createdWallMs,
    required List<RowState> rows,
    Map<String, String> acked = const {},
  })  : rows = List.unmodifiable(rows),
        acked = Map.unmodifiable(Map.of(acked)) {
    if (!isSafeDeviceId(deviceId)) {
      throw ArgumentError.value(deviceId, 'deviceId', 'is not a safe id');
    }
    if (seq < 1) throw ArgumentError.value(seq, 'seq', 'must be >= 1');
    if (schemaVersion < 1) {
      throw ArgumentError.value(schemaVersion, 'schemaVersion', 'must be >= 1');
    }
    if (createdWallMs < 0) {
      throw ArgumentError.value(createdWallMs, 'createdWallMs', 'is negative');
    }
    for (final e in this.acked.entries) {
      if (!isSafeDeviceId(e.key)) {
        throw ArgumentError.value(e.key, 'acked', 'key is not a safe id');
      }
      if (Hlc.tryParse(e.value) == null) {
        throw ArgumentError.value(e.value, 'acked', 'is not a canonical HLC');
      }
    }
  }

  /// Wire format of the writer ([syncProtocolVersion]).
  final int protocolVersion;

  /// Drift schema version of the writer: the shape of [rows].
  final int schemaVersion;

  /// Writer; also the directory the segment lives in.
  final String deviceId;

  /// Position in the writer's log, from 1.
  final int seq;

  final SegmentKind kind;

  /// Wall clock at creation. Diagnostics only.
  final int createdWallMs;

  /// What the writer knew about every device's log when it wrote a snapshot:
  /// for each device, the newest clock that device authored which the writer
  /// holds (its own included). A reader that is catching up after a garbage
  /// collection uses it to tell a row the group purged from one the writer
  /// simply had not seen yet. Empty for deltas.
  final Map<String, String> acked;

  /// Row states, in the order the writer produced them. Parents before
  /// children is the writer's job; the receiver sorts again regardless.
  final List<RowState> rows;

  @override
  bool operator ==(Object other) {
    if (other is! Segment) return false;
    if (other.protocolVersion != protocolVersion ||
        other.schemaVersion != schemaVersion ||
        other.deviceId != deviceId ||
        other.seq != seq ||
        other.kind != kind ||
        other.createdWallMs != createdWallMs ||
        other.rows.length != rows.length ||
        canonicalJson(other.acked) != canonicalJson(acked)) {
      return false;
    }
    for (var i = 0; i < rows.length; i++) {
      if (other.rows[i] != rows[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        protocolVersion,
        schemaVersion,
        deviceId,
        seq,
        kind,
        createdWallMs,
        canonicalJson(acked),
        Object.hashAll(rows),
      );

  @override
  String toString() =>
      'Segment($deviceId#$seq ${kind.name}, ${rows.length} rows)';
}
