import 'dart:convert';

import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

PeerMeta meta() => PeerMeta(
      deviceId: 'dev-pc-1',
      label: 'Desk PC',
      platform: 'windows',
      schemaVersion: 2,
      protocolVersion: syncProtocolVersion,
      gcEpoch: 0,
      headSeq: 7,
      acked: {'dev-phone': hlc(9), 'dev-pc-2': hlc(4, dev: devB)},
      stateDigest: 'abc123',
      publishedWallMs: 1700000000000,
    );

void main() {
  test('round trips through json', () {
    final m = meta();
    final back = PeerMeta.fromJson(jsonDecode(jsonEncode(m.toJson())));
    expect(back, m);
  });

  test('canonical text does not depend on map insertion order', () {
    final a = meta();
    final b = PeerMeta(
      deviceId: a.deviceId,
      label: a.label,
      platform: a.platform,
      schemaVersion: a.schemaVersion,
      protocolVersion: a.protocolVersion,
      gcEpoch: a.gcEpoch,
      headSeq: a.headSeq,
      acked: Map.fromEntries(a.acked.entries.toList().reversed),
      stateDigest: a.stateDigest,
      publishedWallMs: a.publishedWallMs,
    );
    expect(a.toCanonicalJson(), b.toCanonicalJson());
  });

  test('digest is optional', () {
    final m = PeerMeta(
      deviceId: 'd1',
      label: 'x',
      platform: 'android',
      schemaVersion: 1,
      protocolVersion: 1,
      gcEpoch: 0,
      headSeq: 0,
      acked: const {},
      publishedWallMs: 0,
    );
    expect(PeerMeta.fromJson(m.toJson()).stateDigest, isNull);
  });

  test('rejects unsafe device ids (they become directory names)', () {
    for (final bad in ['', '../x', 'A', 'a/b', 'a b', 'a\\b']) {
      expect(
        () => PeerMeta(
          deviceId: bad,
          label: 'x',
          platform: 'windows',
          schemaVersion: 1,
          protocolVersion: 1,
          gcEpoch: 0,
          headSeq: 0,
          acked: const {},
          publishedWallMs: 0,
        ),
        throwsArgumentError,
        reason: bad,
      );
    }
  });

  test('rejects non canonical acked clocks and bad numbers', () {
    expect(
      () => PeerMeta(
        deviceId: 'd1',
        label: 'x',
        platform: 'windows',
        schemaVersion: 1,
        protocolVersion: 1,
        gcEpoch: 0,
        headSeq: 0,
        acked: {'d2': 'nope'},
        publishedWallMs: 0,
      ),
      throwsArgumentError,
    );
    expect(
      () => PeerMeta(
        deviceId: 'd1',
        label: 'x',
        platform: 'windows',
        schemaVersion: 0,
        protocolVersion: 1,
        gcEpoch: 0,
        headSeq: 0,
        acked: const {},
        publishedWallMs: 0,
      ),
      throwsArgumentError,
    );
  });

  test('fromJson rejects malformed documents', () {
    expect(() => PeerMeta.fromJson([]), throwsFormatException);
    final good = meta().toJson();
    for (final key in good.keys) {
      if (key == 'digest') continue;
      final broken = Map<String, Object?>.of(good)..remove(key);
      expect(() => PeerMeta.fromJson(broken), throwsFormatException,
          reason: key);
    }
  });
}
