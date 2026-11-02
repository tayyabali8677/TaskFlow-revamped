@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_sync/folder_mailbox.dart';
import 'package:tf_sync/tf_sync.dart';

import '../support/builders.dart';
import 'mailbox_contract.dart';

Segment _seg(String dev, int seq, {int rows = 1}) => Segment(
      protocolVersion: syncProtocolVersion,
      schemaVersion: 1,
      deviceId: dev,
      seq: seq,
      kind: SegmentKind.delta,
      createdWallMs: 1,
      rows: [
        for (var i = 0; i < rows; i++)
          row(
              id: 'r$seq-$i',
              values: {'title': 't$seq'},
              at: hlc(seq + 1, dev: dev)),
      ],
    );

PeerMeta _meta(String dev, {int head = 0}) => PeerMeta(
      deviceId: dev,
      label: dev,
      platform: 'test',
      schemaVersion: 1,
      protocolVersion: syncProtocolVersion,
      gcEpoch: 0,
      headSeq: head,
      acked: const {},
      publishedWallMs: 10,
    );

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('tf_folder_mb_'));
  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  // The contract suite creates its own mailboxes through this closure; each
  // call gets a fresh directory.
  runMailboxContract('FolderMailbox', () async {
    final dir = Directory.systemTemp.createTempSync('tf_folder_contract_');
    addTearDown(() => dir.deleteSync(recursive: true));
    return (
      a: FolderMailbox(root: dir, deviceId: devA),
      b: FolderMailbox(root: dir, deviceId: devB),
    );
  });

  group('FolderMailbox encrypted', () {
    AesGcmCipher key(int fill) => AesGcmCipher(
          Uint8List.fromList(List.filled(32, fill)),
          random: Random(fill),
        );

    test('segments and meta are unreadable on disk and open with the key',
        () async {
      final codec = SegmentCodec(cipher: key(1));
      final a = FolderMailbox(root: root, deviceId: devA, metaCipher: key(1));
      final b = FolderMailbox(root: root, deviceId: devB, metaCipher: key(1));
      final enc = codec.encode(_seg(devA, 1));
      await a.putOwnSegment(enc.ref, enc.bytes);
      await a.putOwnMeta(_meta(devA, head: 1));

      final metaRaw =
          latin1.decode(File('${root.path}/$devA/meta.json').readAsBytesSync());
      expect(metaRaw, isNot(contains('deviceId')));
      expect((await b.listPeers()).single.headSeq, 1);
      final got = await b.getSegment((await b.listSegments(devA)).single);
      expect(codec.decode(got, expect: enc.ref), _seg(devA, 1));
    });

    test('a device with another key sees no peers and cannot open segments',
        () async {
      final a = FolderMailbox(root: root, deviceId: devA, metaCipher: key(1));
      final stranger =
          FolderMailbox(root: root, deviceId: devB, metaCipher: key(2));
      final enc = SegmentCodec(cipher: key(1)).encode(_seg(devA, 1));
      await a.putOwnSegment(enc.ref, enc.bytes);
      await a.putOwnMeta(_meta(devA));
      expect(await stranger.listPeers(), isEmpty);
      final got = await stranger.getSegment(enc.ref);
      expect(
        () => SegmentCodec(cipher: key(2)).decode(got, expect: enc.ref),
        throwsA(isA<SegmentFormatException>()
            .having((e) => e.reason, 'reason', SegmentFailure.cipher)),
      );
    });

    test('a tampered meta is skipped', () async {
      final a = FolderMailbox(root: root, deviceId: devA, metaCipher: key(1));
      final b = FolderMailbox(root: root, deviceId: devB, metaCipher: key(1));
      await a.putOwnMeta(_meta(devA));
      final f = File('${root.path}/$devA/meta.json');
      final bytes = f.readAsBytesSync();
      bytes[bytes.length - 1] ^= 1;
      f.writeAsBytesSync(bytes);
      expect(await b.listPeers(), isEmpty);
    });

    test('a meta copied into another device folder does not open', () async {
      final a = FolderMailbox(root: root, deviceId: devA, metaCipher: key(1));
      final b = FolderMailbox(root: root, deviceId: devB, metaCipher: key(1));
      await a.putOwnMeta(_meta(devA));
      Directory('${root.path}/$devC').createSync();
      File('${root.path}/$devA/meta.json')
          .copySync('${root.path}/$devC/meta.json');
      expect((await b.listPeers()).map((m) => m.deviceId), [devA]);
    });
  });

  group('FolderMailbox layout and safety', () {
    const codec = SegmentCodec();

    test('uses <root>/<device>/meta.json and seg/<seq>-<sha>.seg', () async {
      final a = FolderMailbox(root: root, deviceId: devA);
      final enc = codec.encode(_seg(devA, 4));
      await a.putOwnSegment(enc.ref, enc.bytes);
      await a.putOwnMeta(_meta(devA, head: 4));
      expect(File('${root.path}/$devA/seg/${enc.ref.fileName}').existsSync(),
          isTrue);
      expect(File('${root.path}/$devA/meta.json').existsSync(), isTrue);
    });

    test('leaves no temp files behind after a write', () async {
      final a = FolderMailbox(root: root, deviceId: devA);
      final enc = codec.encode(_seg(devA, 1));
      await a.putOwnSegment(enc.ref, enc.bytes);
      await a.putOwnMeta(_meta(devA));
      final names = root
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => f.path.split(Platform.pathSeparator).last);
      expect(names.where((n) => n.endsWith('.tmp')), isEmpty);
    });

    test('a segment that stops being written half way is never listed',
        () async {
      final a = FolderMailbox(root: root, deviceId: devA);
      final b = FolderMailbox(root: root, deviceId: devB);
      final enc = codec.encode(_seg(devA, 1, rows: 8));
      final dir = Directory('${root.path}/$devA/seg')
        ..createSync(recursive: true);
      // What a sync tool leaves while it is still copying.
      File('${dir.path}/${enc.ref.fileName}').writeAsBytesSync(
        enc.bytes.sublist(0, enc.bytes.length ~/ 2),
      );
      expect(await b.listSegments(devA), isEmpty);
      await expectLater(
          b.getSegment(enc.ref), throwsA(isA<MailboxException>()));
      // The copy completes later.
      File('${dir.path}/${enc.ref.fileName}').writeAsBytesSync(enc.bytes);
      expect(await b.listSegments(devA), [enc.ref]);
      expect(await b.getSegment(enc.ref), enc.bytes);
      expect(a.ownDeviceId, devA);
    });

    test('a zero-byte or corrupted file under a valid name is ignored',
        () async {
      final b = FolderMailbox(root: root, deviceId: devB);
      final good = codec.encode(_seg(devA, 2));
      final other = codec.encode(_seg(devA, 3));
      final dir = Directory('${root.path}/$devA/seg')
        ..createSync(recursive: true);
      File('${dir.path}/${good.ref.fileName}').writeAsBytesSync(good.bytes);
      File('${dir.path}/${other.ref.fileName}').writeAsBytesSync(Uint8List(0));
      final bad = codec.encode(_seg(devA, 5));
      final flipped = Uint8List.fromList(bad.bytes)
        ..[bad.bytes.length ~/ 2] ^= 1;
      File('${dir.path}/${bad.ref.fileName}').writeAsBytesSync(flipped);
      expect(await b.listSegments(devA), [good.ref]);
    });

    test(
        'temp files, conflict copies and duplicates by other tools are ignored',
        () async {
      final b = FolderMailbox(root: root, deviceId: devB);
      final enc = codec.encode(_seg(devA, 1));
      final dir = Directory('${root.path}/$devA/seg')
        ..createSync(recursive: true);
      final name = enc.ref.fileName;
      File('${dir.path}/$name').writeAsBytesSync(enc.bytes);
      for (final junk in [
        '$name.123.tmp',
        '1-${enc.ref.sha256}.sync-conflict-20260101-120000-ABCDEFG.seg',
        '1-${enc.ref.sha256}-DESKTOP-ABC123.seg',
        '1-${enc.ref.sha256} (1).seg',
        '.syncthing.$name.tmp',
        '~syncthing~$name.tmp',
        '1-${enc.ref.sha256.toUpperCase()}.seg',
        'notes.txt',
      ]) {
        File('${dir.path}/$junk').writeAsBytesSync(enc.bytes);
      }
      expect(await b.listSegments(devA), [enc.ref]);
    });

    test('a stray folder or unsafe directory name is not a device', () async {
      final b = FolderMailbox(root: root, deviceId: devB);
      Directory('${root.path}/.stfolder').createSync();
      Directory('${root.path}/Not Safe!').createSync();
      File('${root.path}/readme.txt').writeAsStringSync('x');
      expect(await b.listPeers(), isEmpty);
      expect(await b.listSegments('Not Safe!'), isEmpty);
    });

    test('a half-synced, garbage or foreign meta.json is skipped', () async {
      final a = FolderMailbox(root: root, deviceId: devA);
      final b = FolderMailbox(root: root, deviceId: devB);
      await a.putOwnMeta(_meta(devA, head: 3));
      Directory('${root.path}/$devC').createSync();
      File('${root.path}/$devC/meta.json').writeAsStringSync('{"deviceId":"cc');
      // A meta copied into the wrong device folder must not impersonate.
      Directory('${root.path}/dddddddddddddddd').createSync();
      File('${root.path}/dddddddddddddddd/meta.json')
          .writeAsStringSync(_meta(devB).toCanonicalJson());
      final peers = await b.listPeers();
      expect(peers.map((m) => m.deviceId), [devA]);
    });

    test('a meta that is being replaced is always one whole version', () async {
      final a = FolderMailbox(root: root, deviceId: devA);
      final b = FolderMailbox(root: root, deviceId: devB);
      for (var i = 1; i <= 30; i++) {
        await a.putOwnMeta(_meta(devA, head: i));
        final seen = (await b.listPeers()).single;
        expect(seen.headSeq, i);
      }
    });

    test(
        'a file vanishing between listing and reading is not an error for list',
        () async {
      final b = FolderMailbox(root: root, deviceId: devB);
      final x = codec.encode(_seg(devA, 1));
      final y = codec.encode(_seg(devA, 2));
      final dir = Directory('${root.path}/$devA/seg')
        ..createSync(recursive: true);
      File('${dir.path}/${x.ref.fileName}').writeAsBytesSync(x.bytes);
      File('${dir.path}/${y.ref.fileName}').writeAsBytesSync(y.bytes);
      final testable = FolderMailbox(
        root: root,
        deviceId: devB,
        onBeforeRead: (path) {
          if (path.endsWith(x.ref.fileName)) File(path).deleteSync();
        },
      );
      expect(await testable.listSegments(devA), [y.ref]);
      await expectLater(
          testable.getSegment(x.ref), throwsA(isA<MailboxException>()));
      expect(b.ownDeviceId, devB);
    });

    test('a crashed write leaves a temp file that the next write replaces',
        () async {
      final a = FolderMailbox(root: root, deviceId: devA);
      final enc = codec.encode(_seg(devA, 1));
      final dir = Directory('${root.path}/$devA/seg')
        ..createSync(recursive: true);
      File('${dir.path}/${enc.ref.fileName}.99.tmp')
          .writeAsBytesSync([1, 2, 3]);
      await a.putOwnSegment(enc.ref, enc.bytes);
      expect(await a.listSegments(devA), [enc.ref]);
      await a.deleteOwnSegmentsBefore(2);
      expect(
        dir.listSync().map((e) => e.path).where((p) => p.endsWith('.tmp')),
        isEmpty,
        reason: 'compaction also sweeps own stale temp files',
      );
    });

    test('re-putting a segment whose file was truncated repairs it', () async {
      final a = FolderMailbox(root: root, deviceId: devA);
      final b = FolderMailbox(root: root, deviceId: devB);
      final enc = codec.encode(_seg(devA, 1, rows: 6));
      await a.putOwnSegment(enc.ref, enc.bytes);
      File('${root.path}/$devA/seg/${enc.ref.fileName}')
          .writeAsBytesSync(enc.bytes.sublist(0, 10));
      expect(await b.listSegments(devA), isEmpty);
      await a.putOwnSegment(enc.ref, enc.bytes);
      expect(await b.listSegments(devA), [enc.ref]);
    });

    test('putOwnSegment refuses bytes that do not match the name', () async {
      final a = FolderMailbox(root: root, deviceId: devA);
      final enc = codec.encode(_seg(devA, 1));
      await expectLater(
        a.putOwnSegment(enc.ref, Uint8List.fromList([...enc.bytes, 0])),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('a missing root is created on first write and reads as empty',
        () async {
      final nested = Directory('${root.path}/not/yet');
      final a = FolderMailbox(root: nested, deviceId: devA);
      expect(await a.listPeers(), isEmpty);
      expect(await a.listSegments(devB), isEmpty);
      final enc = codec.encode(_seg(devA, 1));
      await a.putOwnSegment(enc.ref, enc.bytes);
      expect(await a.listSegments(devA), [enc.ref]);
    });

    test('rejects an unsafe own device id', () {
      expect(
        () => FolderMailbox(root: root, deviceId: '../x'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
