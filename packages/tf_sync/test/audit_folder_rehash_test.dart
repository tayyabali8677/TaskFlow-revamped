/// Audit: the LAN server and the hub exchange open a new FolderMailbox for
/// every request, so a per-instance "already verified" cache never hits and
/// each listing re-reads and re-hashes the whole log from disk.
@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_sync/folder_mailbox.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

void main() {
  test('listing an unchanged log through a new instance does not rehash it',
      () async {
    final root = Directory.systemTemp.createTempSync('tf_audit_rehash_');
    addTearDown(() => root.deleteSync(recursive: true));
    final writer = FolderMailbox(root: root, deviceId: devA);
    const codec = SegmentCodec();
    for (var seq = 1; seq <= 5; seq++) {
      final enc = codec.encode(
        Segment(
          protocolVersion: syncProtocolVersion,
          schemaVersion: 1,
          deviceId: devA,
          seq: seq,
          kind: SegmentKind.delta,
          createdWallMs: 1,
          rows: [
            row(id: 'r$seq', values: {'title': 't'}, at: hlc(seq, dev: devA)),
          ],
        ),
      );
      await writer.putOwnSegment(enc.ref, enc.bytes);
    }

    final first = FolderMailbox(root: root, deviceId: devB);
    expect((await first.listSegments(devA)).length, 5);

    final before = FolderMailbox.segmentsHashed;
    for (var i = 0; i < 3; i++) {
      final fresh = FolderMailbox(root: root, deviceId: devB);
      expect((await fresh.listSegments(devA)).length, 5);
    }
    expect(FolderMailbox.segmentsHashed, before);
  });
}
