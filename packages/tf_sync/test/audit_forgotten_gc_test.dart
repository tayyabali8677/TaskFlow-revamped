/// Audit: a device that was forgotten must not take part in any decision,
/// the garbage collection included.
library;

import 'package:test/test.dart';
import 'package:tf_sync/testing.dart';

const day = 86400000;

PeerMeta _meta(String id, {int schema = 1, int epoch = 0}) => PeerMeta(
      deviceId: id,
      label: 'x',
      platform: 'test',
      schemaVersion: schema,
      protocolVersion: syncProtocolVersion,
      gcEpoch: epoch,
      headSeq: 0,
      acked: const {},
      publishedWallMs: 1,
    );

void main() {
  SimWorld world() => SimWorld(
        SimConfig(
          deviceCount: 3,
          driver: EngineDriver.factory(),
          resolvesDuplicates: true,
          maxClockOffsetMs: 0,
          maxDriftPpm: 0,
        ),
        seed: 1,
      );

  for (final (name, make) in <(String, PeerMeta Function(String))>[
    ('a newer schema', (id) => _meta(id, schema: 99)),
    ('a higher gc epoch', (id) => _meta(id, epoch: 7)),
  ]) {
    test('a forgotten device with $name does not stop collection', () async {
      final w = world();
      final e0 = (w.device(0).driver as EngineDriver).engine;
      await w.device(0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'n'}));
      for (var r = 0; r < 3; r++) {
        w.time.advance(1000);
        await w.device(0).sync();
        await w.device(1).sync();
      }
      await w.device(0).exec(const DeleteOp(0, 'areas', 'a1'));
      for (var r = 0; r < 3; r++) {
        w.time.advance(1000);
        await w.device(0).sync();
        await w.device(1).sync();
      }
      // Device 2 is an abandoned phone that once ran another version.
      await w.device(2).mailbox.putOwnMeta(make(w.device(2).id));
      await e0.forgetPeer(w.device(2).id);
      w.time.advance(100 * day);
      for (var r = 0; r < 2; r++) {
        w.time.advance(1000);
        await w.device(0).sync();
        await w.device(1).sync();
      }
      final gc = await e0.runGc();
      expect(gc.skippedReason, isNull);
      expect(gc.purged, 1);
    });
  }
}
