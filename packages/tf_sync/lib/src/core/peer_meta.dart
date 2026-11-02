/// The small mutable document each device publishes about itself.
library;

import 'package:tf_domain/tf_domain.dart';

import 'canonical_json.dart';

/// Version of the wire format (segment layout, row encoding, meta layout).
/// Bumped only for incompatible changes; see the handshake rules in the P2
/// design spec.
const int syncProtocolVersion = 1;

final RegExp _safeId = RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$');

/// Whether [id] is safe as a directory or URL path segment: lowercase letters,
/// digits and dashes only, so it cannot traverse a path and cannot collide on
/// a case-insensitive file system.
bool isSafeDeviceId(String id) => _safeId.hasMatch(id);

/// What a device tells its peers: its versions, how far it has read each
/// peer's log, and a digest of its state for the daily comparison.
final class PeerMeta {
  PeerMeta({
    required this.deviceId,
    required this.label,
    required this.platform,
    required this.schemaVersion,
    required this.protocolVersion,
    required this.gcEpoch,
    required this.headSeq,
    required Map<String, String> acked,
    this.stateDigest,
    required this.publishedWallMs,
  }) : acked = Map.unmodifiable(Map.of(acked)) {
    if (!isSafeDeviceId(deviceId)) {
      throw ArgumentError.value(deviceId, 'deviceId', 'is not a safe id');
    }
    if (schemaVersion < 1) {
      throw ArgumentError.value(schemaVersion, 'schemaVersion', 'must be >= 1');
    }
    if (protocolVersion < 1) {
      throw ArgumentError.value(
        protocolVersion,
        'protocolVersion',
        'must be >= 1',
      );
    }
    if (gcEpoch < 0) {
      throw ArgumentError.value(gcEpoch, 'gcEpoch', 'is negative');
    }
    if (headSeq < 0) {
      throw ArgumentError.value(headSeq, 'headSeq', 'is negative');
    }
    if (publishedWallMs < 0) {
      throw ArgumentError.value(
          publishedWallMs, 'publishedWallMs', 'is negative');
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

  factory PeerMeta.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw FormatException('Peer meta must be an object', json);
    }
    T need<T>(String key) {
      final v = json[key];
      if (v is! T) {
        throw FormatException(
            'Peer meta needs "$key" as ${T.toString()}', json);
      }
      return v;
    }

    final acked = need<Map<String, Object?>>('acked');
    final digest = json['digest'];
    if (digest != null && digest is! String) {
      throw FormatException('"digest" must be a string', json);
    }
    try {
      return PeerMeta(
        deviceId: need<String>('device'),
        label: need<String>('label'),
        platform: need<String>('platform'),
        schemaVersion: need<int>('schema'),
        protocolVersion: need<int>('protocol'),
        gcEpoch: need<int>('epoch'),
        headSeq: need<int>('head'),
        acked: {
          for (final e in acked.entries)
            e.key: e.value is String
                ? e.value! as String
                : throw FormatException('"acked" values are clocks', json),
        },
        stateDigest: digest as String?,
        publishedWallMs: need<int>('at'),
      );
    } on ArgumentError catch (e) {
      throw FormatException('Bad peer meta: ${e.message}', json);
    }
  }

  /// Install id; also the directory name in a folder mailbox.
  final String deviceId;

  /// User visible name.
  final String label;

  /// `windows` or `android`.
  final String platform;

  /// Drift schema version of the writer: the shape of its rows.
  final int schemaVersion;

  /// [syncProtocolVersion] of the writer.
  final int protocolVersion;

  /// Garbage-collection epoch this device last saw. A device behind the group
  /// epoch is quarantined until it resyncs from a snapshot.
  final int gcEpoch;

  /// Highest segment sequence number this device has published.
  final int headSeq;

  /// For each peer, the newest clock of that peer's rows this device has
  /// applied. The minimum over active peers is the garbage-collection floor.
  final Map<String, String> acked;

  /// Digest of this device's live state, for the cross-device comparison.
  final String? stateDigest;

  /// Wall clock at publication. Display and staleness only.
  final int publishedWallMs;

  Map<String, Object?> toJson() => {
        'device': deviceId,
        'label': label,
        'platform': platform,
        'schema': schemaVersion,
        'protocol': protocolVersion,
        'epoch': gcEpoch,
        'head': headSeq,
        'acked': acked,
        if (stateDigest != null) 'digest': stateDigest,
        'at': publishedWallMs,
      };

  String toCanonicalJson() => canonicalJson(toJson());

  @override
  bool operator ==(Object other) =>
      other is PeerMeta && other.toCanonicalJson() == toCanonicalJson();

  @override
  int get hashCode => toCanonicalJson().hashCode;

  @override
  String toString() => 'PeerMeta(${toCanonicalJson()})';
}
