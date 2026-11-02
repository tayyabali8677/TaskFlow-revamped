import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

const day = 86400000;

PeerMeta peer(
  String dev, {
  Map<String, String> acked = const {},
  int publishedAt = 0,
}) =>
    PeerMeta(
      deviceId: dev,
      label: dev,
      platform: 'test',
      schemaVersion: 1,
      protocolVersion: 1,
      gcEpoch: 0,
      headSeq: 1,
      acked: acked,
      publishedWallMs: publishedAt,
    );

/// A row deleted by [dev] at [at] ms (the clock is `hlc(at)`).
RowState tomb(int at, {String dev = devA}) {
  final live = row(
    table: 'areas',
    id: 'a$at',
    values: {'name': 'x'},
    at: hlc(1, dev: dev),
    lastDeviceId: dev,
  );
  return deleted(live, hlc(at, dev: dev), when: at, dev: dev);
}

void main() {
  group('planGc', () {
    test('own and forgotten devices are ignored', () {
      final plan = planGc(
        ownId: devA,
        peers: [peer(devA), peer(devB), peer(devC)],
        forgotten: {devC},
        nowMs: 10,
      );
      expect(plan.active.map((p) => p.deviceId), [devB]);
      expect(plan.stale, isEmpty);
    });

    test('a peer silent for more than 83 days is stale', () {
      const now = 100 * day;
      final plan = planGc(
        ownId: devA,
        peers: [
          peer(devB, publishedAt: now - 83 * day),
          peer(devC, publishedAt: now - 83 * day - 1),
        ],
        forgotten: {},
        nowMs: now,
      );
      expect(plan.active.map((p) => p.deviceId), [devB]);
      expect(plan.stale.map((p) => p.deviceId), [devC]);
      expect(plan.hasStalePeers, isTrue);
    });

    test('the windows are configurable and stale stays below retention', () {
      const p = GcPolicy();
      expect(p.staleAfter, lessThan(p.retention));
    });
  });

  group('canPurge', () {
    const now = 200 * day;

    test('a tombstone inside the retention window is never purged', () {
      final plan = planGc(ownId: devA, peers: [], forgotten: {}, nowMs: now);
      expect(plan.canPurge(tomb(now - 89 * day)), isFalse);
      expect(plan.canPurge(tomb(now - 90 * day)), isFalse);
      expect(plan.canPurge(tomb(now - 90 * day - 1)), isTrue);
    });

    test('with no peers the floor is unbounded', () {
      final plan = planGc(ownId: devA, peers: [], forgotten: {}, nowMs: now);
      expect(plan.canPurge(tomb(1000)), isTrue);
    });

    test('a live row is never purgeable', () {
      final plan = planGc(ownId: devA, peers: [], forgotten: {}, nowMs: now);
      final live = row(table: 'areas', values: {'name': 'x'}, at: hlc(1));
      expect(plan.canPurge(live), isFalse);
    });

    test('every active peer must have acknowledged the writer up to the clock',
        () {
      final t = tomb(1000, dev: devA);
      GcPlan plan(Map<String, String> bAck, Map<String, String> cAck) => planGc(
            ownId: devD,
            peers: [
              peer(devB, acked: bAck, publishedAt: now),
              peer(devC, acked: cAck, publishedAt: now),
            ],
            forgotten: {},
            nowMs: now,
          );
      final enough = {devA: hlc(1000, dev: devA)};
      final late = {devA: hlc(999, dev: devA)};
      expect(plan(enough, enough).canPurge(t), isTrue);
      expect(plan(enough, late).canPurge(t), isFalse);
      expect(plan(enough, const {}).canPurge(t), isFalse);
      // An acknowledgement of someone else's log does not count.
      expect(plan(enough, {devB: hlc(5000, dev: devB)}).canPurge(t), isFalse);
    });

    test('the writer itself need not acknowledge its own tombstone', () {
      final t = tomb(1000, dev: devB);
      final plan = planGc(
        ownId: devA,
        peers: [peer(devB, publishedAt: now)],
        forgotten: {},
        nowMs: now,
      );
      expect(plan.canPurge(t), isTrue);
    });

    test('a stale peer does not hold back collection; a forgotten one neither',
        () {
      final t = tomb(1000);
      final stale = planGc(
        ownId: devD,
        peers: [peer(devB, publishedAt: 0)],
        forgotten: {},
        nowMs: now,
      );
      expect(stale.canPurge(t), isTrue);
      final fresh = planGc(
        ownId: devD,
        peers: [peer(devB, publishedAt: now)],
        forgotten: {devB},
        nowMs: now,
      );
      expect(fresh.canPurge(t), isTrue);
    });
  });
}

const String devD = 'dddddddddddddddd';
