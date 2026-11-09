/// Fakes for the platform pieces of sync: the runtime (network and engine), the
/// folder dialog, the clipboard, and the stored settings.
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:taskflow/src/di/sync_providers.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/features/sync/sync_runtime.dart';
import 'package:taskflow/src/features/sync/sync_settings.dart';
import 'package:taskflow/src/features/sync/sync_transport.dart';
import 'package:taskflow/src/features/sync/sync_widgets.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/proof.dart';
import 'package:tf_sync/tf_sync.dart' show PairingSecret, ParkReason;

final PairingSecret testSecret = PairingSecret.fromBytes(
  Uint8List.fromList([for (var i = 1; i <= 16; i++) i]),
);
final String testCode = testSecret.code;

SyncHealth healthOf({
  int outbox = 0,
  int tombstones = 0,
  int parked = 0,
  int conflicts = 0,
  List<PeerHealth> peers = const [],
}) =>
    SyncHealth(
      outboxRows: outbox,
      fieldClockRows: 10,
      orphanClockRows: 0,
      tombstones: tombstones == 0 ? const {} : {'tasks': tombstones},
      mergedAway: 0,
      parked: parked == 0 ? const {} : {'missingParent': parked},
      conflicts: conflicts,
      peers: peers,
      gcEpoch: 0,
    );

/// The schema version of the database the screen tests run on. Peers default
/// to it, so they read as up to date. Bump with the schema.
const currentTestSchema = 10;

PeerHealth peerOf(
  String id,
  String label, {
  String platform = 'windows',
  bool stale = false,
  int schema = currentTestSchema,
}) =>
    PeerHealth(
      deviceId: id,
      label: label,
      platform: platform,
      schemaVersion: schema,
      lastSeenMs: DateTime(2026, 11, 1, 9, 30).millisecondsSinceEpoch,
      stale: stale,
      gcEpoch: 0,
    );

final class FakeSyncRuntime implements SyncRuntime {
  FakeSyncRuntime({
    this.kind = SyncTransportKind.lan,
    SyncHealth? health,
    this.diag = SyncDiagnostics.empty,
  }) : healthValue = health ?? healthOf();

  @override
  final SyncTransportKind kind;
  SyncHealth healthValue;
  SyncDiagnostics diag;
  SyncRunSummary next = SyncRunSummary(
    status: SyncRunStatus.upToDate,
    atMs: DateTime(2026, 11, 1, 9).millisecondsSinceEpoch,
  );
  int runs = 0;
  int maintains = 0;
  bool closed = false;
  final List<String> forgotten = [];
  List<NearbyDevice> nearbyList = const [];
  List<String> addressList = const ['192.168.1.20:47601'];

  @override
  String get deviceId => 'a100000000000001';

  @override
  List<NearbyDevice> get nearby => nearbyList;

  @override
  List<String> get addresses => addressList;

  @override
  Future<SyncRunSummary> run() async {
    runs++;
    return next;
  }

  @override
  Future<DigestCheck?> maintainIfDue() async {
    maintains++;
    return null;
  }

  @override
  Future<SyncHealth> health() async => healthValue;

  @override
  Future<SyncDiagnostics> diagnostics() async => diag;

  @override
  Future<DigestReport> exportDigest() async => DigestReport(
        deviceId: deviceId,
        label: 'Desk PC',
        platform: 'windows',
        digest: 'abc123',
        liveRows: const {'tasks': 3},
        exportedAtMs: 1,
      );

  @override
  Future<void> forgetPeer(String peerId) async => forgotten.add(peerId);

  @override
  Future<void> close() async => closed = true;
}

ConflictItem conflictOf() => const ConflictItem(
      table: 'tasks',
      column: 'notes',
      rowLabel: 'Trip plan',
      lostText: 'Book flights and hotel',
    );

ParkedItem parkedOf(ParkReason r) => ParkedItem(
      table: 'tasks',
      reason: r,
      rowLabel: 'Pay rent',
      parkedAtMs: 1,
    );

final class FakeFolderGateway implements FolderGateway {
  String? next;
  int calls = 0;

  @override
  Future<String?> pickFolder({required String dialogTitle}) async {
    calls++;
    return next;
  }
}

final class FakeClipboard implements TextClipboard {
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String t) async => text = t;
}

/// Counts opens; hands back a transport that does nothing.
final class CountingTransportFactory implements SyncTransportFactory {
  int opens = 0;

  @override
  Future<SyncTransport> open(SyncTransportRequest request) async {
    opens++;
    throw StateError('not expected in this test');
  }
}

/// Everything a Sync widget test replaces.
final class SyncFixture {
  SyncFixture({
    FakeSyncRuntime? runtime,
    SyncSettings initial = SyncSettings.none,
  })  : runtime = runtime ?? FakeSyncRuntime(),
        prefs = MemoryPreferenceStore() {
    if (initial != SyncSettings.none) {
      prefs.values.addAll({
        if (initial.transport != null)
          'sync.transport': initial.transport!.name,
        if (initial.folderPath != null) 'sync.folder': initial.folderPath!,
        if (initial.secretCode != null) 'sync.secret': initial.secretCode!,
        if (initial.deviceName.isNotEmpty) 'sync.name': initial.deviceName,
      });
    }
  }

  final FakeSyncRuntime runtime;
  final MemoryPreferenceStore prefs;
  final FakeFolderGateway folder = FakeFolderGateway();
  final FakeClipboard clipboard = FakeClipboard();

  List<Override> get overrides => [
        syncSettingsStoreProvider.overrideWith(
          (ref) async => SyncSettingsStore(prefs),
        ),
        syncRuntimeProvider.overrideWith((ref) async {
          final s = await ref.watch(syncSettingsProvider.future);
          return s.isSetUp ? runtime : null;
        }),
        syncDefaultNameProvider.overrideWithValue('Test PC'),
        folderGatewayProvider.overrideWithValue(folder),
        textClipboardProvider.overrideWithValue(clipboard),
      ];
}

final SyncSettings setUpLan = SyncSettings(
  transport: SyncTransportKind.lan,
  secretCode: testCode,
  deviceName: 'Desk PC',
);
