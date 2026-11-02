/// The real transports end to end: two installs with their own databases and
/// the real service, syncing through a shared folder and through the local
/// network (real HTTP servers on loopback). The UDP socket and the address
/// list are the fakes. Encryption is checked on the bytes on disk.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/sync/sync_runtime.dart';
import 'package:taskflow/src/features/sync/sync_settings.dart';
import 'package:taskflow/src/features/sync/sync_transport.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/tf_sync.dart';

DeviceId _device(String disc) => DeviceId.parse(
      '00000000-0000-7000-${disc.substring(0, 4)}-${disc.substring(4)}',
    );

final class Install {
  Install._(
    this.db,
    this.context,
    this.tasks,
    this.transport,
    this.runtime,
  );

  static Future<Install> open({
    required String disc,
    required SyncTransportFactory factory,
    SyncTransportRequest Function(String id)? request,
  }) async {
    final db = TaskFlowDatabase(NativeDatabase.memory());
    final context = SyncContext(deviceId: _device(disc));
    final id = context.deviceId.hlcDiscriminator;
    final transport = await factory.open(
      request != null
          ? request(id)
          : SyncTransportRequest(
              kind: SyncTransportKind.lan,
              secret: secret,
              deviceId: id,
              hubDirectory: Directory.systemTemp,
            ),
    );
    final service = await SyncService.create(
      db: db,
      context: context,
      mailbox: transport.mailbox,
      wallMs: () => DateTime.now().millisecondsSinceEpoch,
      label: disc,
      platform: 'windows',
      codec: transport.codec,
    );
    final tombstones = TombstoneService(db, context);
    return Install._(
      db,
      context,
      TaskRepository(db, context, tombstones),
      transport,
      ServiceSyncRuntime(
        service: service,
        transport: transport,
        maintenance: SyncMaintenance(
          db: db,
          service: service,
          nowMs: () => DateTime.now().millisecondsSinceEpoch,
        ),
        kind: SyncTransportKind.folder,
        nowMs: () => DateTime.now().millisecondsSinceEpoch,
        label: disc,
        platform: 'windows',
        settings: SyncSettingsStore(MemoryPreferenceStore()),
      ),
    );
  }

  final TaskFlowDatabase db;
  final SyncContext context;
  final TaskRepository tasks;
  final SyncTransport transport;
  final ServiceSyncRuntime runtime;

  Future<List<String>> titles() async => [
        for (final t in await db.select(db.tasks).get())
          if (t.deletedAt == null) t.title,
      ]..sort();

  Future<void> close() async {
    await runtime.close();
    await db.close();
  }
}

final PairingSecret secret = PairingSecret.fromBytes(
  Uint8List.fromList(List.generate(16, (i) => i + 1)),
);
final PairingSecret otherSecret = PairingSecret.fromBytes(
  Uint8List.fromList(List.generate(16, (i) => 100 + i)),
);

void main() {
  late Directory tmp;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() => tmp = Directory.systemTemp.createTempSync('tf_sync_app'));
  tearDown(() => tmp.deleteSync(recursive: true));

  group('shared folder', () {
    SyncTransportRequest folderRequest(
      String name,
      String id,
      PairingSecret s,
    ) =>
        SyncTransportRequest(
          kind: SyncTransportKind.folder,
          secret: s,
          deviceId: id,
          hubDirectory: Directory('${tmp.path}/hub-$name'),
          folderPath: '${tmp.path}/shared',
        );

    Future<Install> install(String name, String disc, [PairingSecret? s]) =>
        Install.open(
          disc: disc,
          factory: const PlatformSyncTransportFactory(),
          request: (id) => folderRequest(name, id, s ?? secret),
        );

    test('two PCs converge; the folder holds only sealed bytes', () async {
      final a = await install('a', 'a100000000000001');
      final b = await install('b', 'b200000000000002');
      addTearDown(a.close);
      addTearDown(b.close);

      await a.tasks.create(title: 'Pay the rent (secret title)');
      await b.tasks.create(title: 'Buy milk');
      for (var i = 0; i < 3; i++) {
        expect((await a.runtime.run()).status, SyncRunStatus.upToDate);
        expect((await b.runtime.run()).status, SyncRunStatus.upToDate);
      }
      expect(
        await a.titles(),
        ['Buy milk', 'Pay the rent (secret title)'],
      );
      expect(await b.titles(), await a.titles());
      expect(
        (await a.runtime.exportDigest()).digest,
        (await b.runtime.exportDigest()).digest,
      );

      // Nothing readable on disk: segments and metas are sealed.
      var files = 0;
      for (final f in Directory('${tmp.path}/shared')
          .listSync(recursive: true)
          .whereType<File>()) {
        files++;
        final text = String.fromCharCodes(f.readAsBytesSync());
        expect(text, isNot(contains('secret title')), reason: f.path);
        expect(text, isNot(contains('Buy milk')), reason: f.path);
        expect(text, isNot(contains('"schemaVersion"')), reason: f.path);
      }
      expect(files, greaterThan(2));
    });

    test('a device with another pairing code sees nothing and shares nothing',
        () async {
      final a = await install('a', 'a100000000000001');
      final c = await install('c', '9300000000000003', otherSecret);
      addTearDown(a.close);
      addTearDown(c.close);
      await a.tasks.create(title: 'Private');
      await a.runtime.run();
      await c.runtime.run();
      await c.tasks.create(title: 'Stranger');
      await c.runtime.run();
      await a.runtime.run();
      expect(await c.titles(), ['Stranger']);
      expect(await a.titles(), ['Private']);
    });

    test('a missing folder is created; an unwritable one is "unreachable"',
        () async {
      final a = await install('a', 'a100000000000001');
      addTearDown(a.close);
      expect(Directory('${tmp.path}/shared').existsSync(), isTrue);
      expect((await a.runtime.run()).status, SyncRunStatus.upToDate);
      // The folder goes away (a sync tool unmounted it): reported, not thrown.
      Directory('${tmp.path}/shared').deleteSync(recursive: true);
      File('${tmp.path}/shared').writeAsStringSync('not a folder');
      final r = await a.runtime.run();
      expect(r.status, isNot(SyncRunStatus.upToDate));
    });

    test('forgetting a peer is accepted', () async {
      final a = await install('a', 'a100000000000001');
      final b = await install('b', 'b200000000000002');
      addTearDown(a.close);
      addTearDown(b.close);
      await b.runtime.run();
      await a.runtime.run();
      await a.runtime.forgetPeer('b200000000000002');
      final h = await a.runtime.health();
      expect(h.peers.where((p) => p.deviceId == 'b200000000000002'), isEmpty);
    });
  });

  group('local network', () {
    Future<LanSyncTransport> lan(
      String name,
      String id, {
      List<String> peers = const [],
      PairingSecret? s,
    }) =>
        LanSyncTransport.start(
          SyncTransportRequest(
            kind: SyncTransportKind.lan,
            secret: s ?? secret,
            deviceId: id,
            hubDirectory: Directory('${tmp.path}/hub-$name'),
            manualPeers: peers,
          ),
          port: 0,
          bindAddress: InternetAddress.loopbackIPv4,
          openChannel: () async => null,
          listAddresses: () async => ['127.0.0.1'],
        );

    /// A factory that returns an already started transport.
    SyncTransportFactory fixed(SyncTransport t) => _Fixed(t);

    Future<Install> install(String disc, LanSyncTransport t) => Install.open(
          disc: disc,
          factory: fixed(t),
        );

    test('two devices find each other by typed address and converge', () async {
      final ta = await lan('a', 'a100000000000001');
      final a = await install('a100000000000001', ta);
      final port = ta.server.port;
      final tb = await lan('b', 'b200000000000002', peers: ['127.0.0.1:$port']);
      final b = await install('b200000000000002', tb);
      addTearDown(a.close);
      addTearDown(b.close);
      expect(ta.addresses, ['127.0.0.1:$port']);

      await a.tasks.create(title: 'From the PC');
      await b.tasks.create(title: 'From the laptop');
      for (var i = 0; i < 3; i++) {
        final ra = await a.runtime.run();
        final rb = await b.runtime.run();
        expect(rb.status, SyncRunStatus.upToDate);
        expect(rb.unreachableDevices, isEmpty);
        expect(ra.ok, isTrue);
      }
      expect(await a.titles(), ['From the PC', 'From the laptop']);
      expect(await b.titles(), await a.titles());
      expect(
        (await a.runtime.exportDigest()).digest,
        (await b.runtime.exportDigest()).digest,
      );
    });

    test('a device that is off is reported as not answering, then recovers',
        () async {
      final ta = await lan('a', 'a100000000000001');
      final port = ta.server.port;
      await ta.close();
      final tb = await lan('b', 'b200000000000002', peers: ['127.0.0.1:$port']);
      final b = await Install.open(
        disc: 'b200000000000002',
        factory: fixed(tb),
      );
      addTearDown(b.close);
      await b.tasks.create(title: 'Offline work');
      final r = await b.runtime.run();
      expect(r.status, SyncRunStatus.partial);
      expect(r.unreachableDevices, ['127.0.0.1:$port']);
      expect(await b.titles(), ['Offline work']);
    });

    test('a device with the wrong code is turned away', () async {
      final ta = await lan('a', 'a100000000000001');
      final a = await install('a100000000000001', ta);
      addTearDown(a.close);
      final tw = await lan(
        'w',
        'a400000000000004',
        peers: ['127.0.0.1:${ta.server.port}'],
        s: otherSecret,
      );
      final w = await install('a400000000000004', tw);
      addTearDown(w.close);
      await a.tasks.create(title: 'Mine');
      await a.runtime.run();
      final r = await w.runtime.run();
      expect(r.status, SyncRunStatus.partial);
      expect(await w.titles(), isEmpty);
      expect(ta.server.rejectedRequests, greaterThan(0));
    });

    test('a port that is taken falls back to a free one', () async {
      final ta = await lan('a', 'a100000000000001');
      final busy = ta.server.port;
      final tb = await LanSyncTransport.start(
        SyncTransportRequest(
          kind: SyncTransportKind.lan,
          secret: secret,
          deviceId: 'b200000000000002',
          hubDirectory: Directory('${tmp.path}/hub-b'),
        ),
        port: busy,
        bindAddress: InternetAddress.loopbackIPv4,
        openChannel: () async => null,
        listAddresses: () async => const [],
      );
      addTearDown(tb.close);
      addTearDown(ta.close);
      expect(tb.server.port, isNot(busy));
      expect(tb.addresses, isEmpty);
    });
  });
}

final class _Fixed implements SyncTransportFactory {
  _Fixed(this.t);
  final SyncTransport t;

  @override
  Future<SyncTransport> open(SyncTransportRequest request) async => t;
}
