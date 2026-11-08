/// Audit: the restore reconcile marker must survive a re-read of the device's
/// own log that could not read every segment.
library;

import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import '../support/fixture.dart';
import 'support/peer.dart';

final class _FlakyOwnRead implements Mailbox {
  _FlakyOwnRead(this.inner);
  final Mailbox inner;
  bool failOwnReads = false;

  @override
  String get ownDeviceId => inner.ownDeviceId;
  @override
  Future<List<PeerMeta>> listPeers() => inner.listPeers();
  @override
  Future<void> putOwnMeta(PeerMeta meta) => inner.putOwnMeta(meta);
  @override
  Future<List<SegmentRef>> listSegments(String peerId, {int afterSeq = 0}) =>
      inner.listSegments(peerId, afterSeq: afterSeq);
  @override
  Future<Uint8List> getSegment(SegmentRef ref) {
    if (failOwnReads && ref.deviceId == ownDeviceId) {
      throw const MailboxException('half synced');
    }
    return inner.getSegment(ref);
  }

  @override
  Future<void> putOwnSegment(SegmentRef ref, Uint8List bytes) =>
      inner.putOwnSegment(ref, bytes);
  @override
  Future<void> deleteOwnSegmentsBefore(int seq) =>
      inner.deleteOwnSegmentsBefore(seq);
}

void main() {
  test('a restore keeps reading its own log until every segment was read',
      () async {
    final clock = TestClock();
    final hub = InMemoryMailboxHub(nowMs: clock.call);
    final flaky = _FlakyOwnRead(hub.mailbox(peerDiscriminators[0]));
    final a = await Peer.openWith(
      discriminator: peerDiscriminators[0],
      mailbox: flaky,
      wallMs: clock.call,
      clock: clock,
    );
    addTearDown(a.close);

    await a.tasks.create(title: 'in the backup');
    await a.service.sync();
    final backup = await BackupService(
      a.db,
      appVersion: '0.1.0+1',
      now: () => DateTime.fromMillisecondsSinceEpoch(clock.millis),
      syncContext: a.context,
    ).createBackup();

    clock.advance(const Duration(minutes: 1));
    final later = await a.tasks.create(title: 'made after the backup');
    final pushed = await a.service.sync();
    expect(pushed.pushedSeq, isNotNull); // published, so the log has it

    await BackupService(
      a.db,
      appVersion: '0.1.0+1',
      now: () => DateTime.fromMillisecondsSinceEpoch(clock.millis),
      syncContext: a.context,
    ).restore(backup);
    expect(await a.tasks.find(later.id), isNull);

    // The folder is half synced: the own segment cannot be read yet.
    flaky.failOwnReads = true;
    clock.advance(const Duration(seconds: 20));
    await a.service.sync();
    flaky.failOwnReads = false;

    clock.advance(const Duration(seconds: 20));
    await a.service.sync();
    clock.advance(const Duration(seconds: 20));
    await a.service.sync();
    expect(
      (await a.tasks.find(later.id))?.title,
      'made after the backup',
      reason: 'the published edit was never read back after the restore',
    );
  });
}
