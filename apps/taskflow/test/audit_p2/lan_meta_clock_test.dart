/// Audit: the LAN hub copies a device's meta from a neighbour only when it is
/// newer. "Newer" must not depend on the sender's wall clock, or a device that
/// once published with a clock set far ahead is frozen at that meta for ever
/// (its later epoch, schema and acknowledgements never arrive, and the GC
/// ack floor never moves).
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/sync/sync_settings.dart';
import 'package:taskflow/src/features/sync/sync_transport.dart';
import 'package:tf_sync/folder_mailbox.dart';
import 'package:tf_sync/tf_sync.dart';

final PairingSecret secret = PairingSecret.fromBytes(
  Uint8List.fromList(List.generate(16, (i) => i + 3)),
);

PeerMeta meta(String id, {required int head, required int at, int epoch = 0}) =>
    PeerMeta(
      deviceId: id,
      label: 'x',
      platform: 'test',
      schemaVersion: 5,
      protocolVersion: syncProtocolVersion,
      gcEpoch: epoch,
      headSeq: head,
      acked: const {},
      publishedWallMs: at,
    );

void main() {
  test('a meta published while the sender clock was ahead does not freeze it',
      () async {
    final tmp = Directory.systemTemp.createTempSync('tf_audit_meta');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final keys = secret.derive();

    Future<LanSyncTransport> lan(String name, String id,
            {List<String> peers = const []}) =>
        LanSyncTransport.start(
          SyncTransportRequest(
            kind: SyncTransportKind.lan,
            secret: secret,
            deviceId: id,
            hubDirectory: Directory('${tmp.path}/hub-$name'),
            manualPeers: peers,
          ),
          port: 0,
          bindAddress: InternetAddress.loopbackIPv4,
          openChannel: () async => null,
          listAddresses: () async => ['127.0.0.1'],
        );

    final ta = await lan('a', 'a100000000000001');
    addTearDown(ta.close);
    final tb = await lan('b', 'b200000000000002',
        peers: ['127.0.0.1:${ta.server.port}']);
    addTearDown(tb.close);

    const c = 'c300000000000003';
    final hubA = Directory('${tmp.path}/hub-a');
    FolderMailbox storeA() => FolderMailbox(
          root: hubA,
          deviceId: c,
          metaCipher: AesGcmCipher.fromPairing(keys),
        );

    final now = DateTime.now().millisecondsSinceEpoch;
    const year = 365 * 86400000;
    // Device c published once with its clock a year ahead...
    await storeA().putOwnMeta(meta(c, head: 5, at: now + year));
    await tb.beforeSync();
    // ...then its clock was corrected and it published again.
    await storeA().putOwnMeta(meta(c, head: 6, at: now, epoch: 1));
    await tb.beforeSync();

    final onB = (await tb.mailbox.listPeers()).firstWhere(
      (m) => m.deviceId == c,
    );
    expect(onB.headSeq, 6, reason: 'the corrected meta never replaced it');
    expect(onB.gcEpoch, 1);
  });
}
