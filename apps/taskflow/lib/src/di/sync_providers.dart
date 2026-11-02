/// Providers for sync (P2-T16). Like `providers.dart`, this is a place that may
/// name `TaskFlowDatabase`: it builds the sync service for the working
/// database and hands features a [SyncRuntime], never the database.
///
/// Nothing here does work until sync is set up: with no stored pairing code
/// [syncRuntimeProvider] is null, no transport is opened, no server listens and
/// no socket is bound.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/tf_sync.dart';

import '../features/sync/sync_runtime.dart';
import '../features/sync/sync_settings.dart';
import '../features/sync/sync_transport.dart';
import 'data_providers.dart';
import 'platform.dart';
import 'providers.dart';

/// The stored set-up and bookkeeping of this install.
final syncSettingsStoreProvider = FutureProvider<SyncSettingsStore>((
  ref,
) async {
  return SyncSettingsStore(await ref.watch(preferenceStoreProvider.future));
});

/// Changes to the stored set-up. The running sync is rebuilt on every change.
class SyncSettingsController extends AsyncNotifier<SyncSettings> {
  @override
  Future<SyncSettings> build() async =>
      (await ref.watch(syncSettingsStoreProvider.future)).load();

  Future<SyncSettingsStore> get _store =>
      ref.read(syncSettingsStoreProvider.future);

  Future<void> _put(SyncSettings s) async {
    await (await _store).save(s);
    state = AsyncData(s);
  }

  /// Stores the set-up. After this, sync starts by itself.
  Future<void> setUp({
    required SyncTransportKind transport,
    required PairingSecret secret,
    String? folderPath,
    String? deviceName,
  }) async {
    final cur = state.value ?? SyncSettings.none;
    await _put(
      SyncSettings(
        transport: transport,
        folderPath: transport == SyncTransportKind.folder ? folderPath : null,
        secretCode: secret.code,
        deviceName: deviceName ?? cur.deviceName,
        manualPeers: cur.manualPeers,
      ),
    );
  }

  Future<void> rename(String name) async {
    final cur = state.value ?? SyncSettings.none;
    await _put(
      SyncSettings(
        transport: cur.transport,
        folderPath: cur.folderPath,
        secretCode: cur.secretCode,
        deviceName: name.trim(),
        manualPeers: cur.manualPeers,
      ),
    );
  }

  /// Adds a `host:port` address. Throws [FormatException] when it is not one.
  Future<void> addManualPeer(String text) async {
    final peer = ManualPeerAddress.parse(text);
    final cur = state.value ?? SyncSettings.none;
    if (cur.manualPeers.contains(peer)) return;
    await _put(cur.copyWith(manualPeers: [...cur.manualPeers, peer]));
  }

  Future<void> removeManualPeer(String address) async {
    final cur = state.value ?? SyncSettings.none;
    await _put(
      cur.copyWith(
        manualPeers: [
          for (final a in cur.manualPeers)
            if (a != address) a,
        ],
      ),
    );
  }

  /// Turns sync off on this device and forgets the pairing code.
  Future<void> turnOff() async {
    final store = await _store;
    await store.clear();
    state = AsyncData(await store.load());
  }
}

final syncSettingsProvider =
    AsyncNotifierProvider<SyncSettingsController, SyncSettings>(
  SyncSettingsController.new,
);

/// Opens transports. Override in tests with a fake.
final syncTransportFactoryProvider = Provider<SyncTransportFactory>(
  (ref) => const PlatformSyncTransportFactory(),
);

/// The private folder of the network transport's store.
final syncHubDirectoryProvider = Provider<Future<Directory> Function()>(
  (ref) => () async {
    final base = await getApplicationSupportDirectory();
    return Directory(p.join(base.path, 'sync-hub'));
  },
);

/// The name shown to other devices when the user has not chosen one.
final syncDefaultNameProvider = Provider<String>((ref) {
  return switch (ref.watch(platformKindProvider)) {
    TfPlatformKind.desktop => Platform.localHostname,
    TfPlatformKind.android => 'Android device',
  };
});

/// The running sync, or null while sync is not set up.
final syncRuntimeProvider = FutureProvider<SyncRuntime?>((ref) async {
  final settings = await ref.watch(syncSettingsProvider.future);
  if (!settings.isSetUp) return null;
  final db = await ref.watch(databaseProvider.future);
  final context = await ref.watch(syncContextProvider.future);
  final store = await ref.watch(syncSettingsStoreProvider.future);
  final kind = ref.watch(platformKindProvider);
  final now = ref.watch(clockProvider);
  int nowMs() => now().millisecondsSinceEpoch;

  final label = settings.deviceName.isNotEmpty
      ? settings.deviceName
      : ref.watch(syncDefaultNameProvider);
  final hub = await ref.watch(syncHubDirectoryProvider)();
  final transport = await ref.watch(syncTransportFactoryProvider).open(
        SyncTransportRequest(
          kind: settings.transport!,
          secret: PairingSecret.parse(settings.secretCode!),
          deviceId: context.deviceId.hlcDiscriminator,
          hubDirectory: hub,
          folderPath: settings.folderPath,
          manualPeers: settings.manualPeers,
        ),
      );
  try {
    final service = await SyncService.create(
      db: db,
      context: context,
      mailbox: transport.mailbox,
      wallMs: nowMs,
      label: label,
      platform: kind.deviceColumnValue,
      codec: transport.codec,
    );
    final runtime = ServiceSyncRuntime(
      service: service,
      transport: transport,
      maintenance: SyncMaintenance(db: db, service: service, nowMs: nowMs),
      kind: settings.transport!,
      nowMs: nowMs,
      label: label,
      platform: kind.deviceColumnValue,
      settings: store,
    );
    ref.onDispose(() => unawaited(runtime.close()));
    return runtime;
  } on Object {
    await transport.close();
    rethrow;
  }
});

/// The database shape version of this build, once the database is open. A
/// device with another version is told it needs an update.
final syncOwnSchemaProvider = Provider<int?>(
  (ref) => ref.watch(databaseProvider).value?.schemaVersion,
);

/// How many changed rows wait to be published, each time it changes. The
/// scheduler listens only while sync is set up.
final syncLocalWritesProvider = Provider<Stream<int> Function()>((ref) {
  return () async* {
    final db = await ref.read(databaseProvider.future);
    yield* db
        .customSelect(
          'SELECT COUNT(*) AS n FROM '
          '(SELECT 1 FROM sync_outbox GROUP BY entity_table, row_id)',
          readsFrom: {db.syncOutboxEntries},
        )
        .watch()
        .map((rows) => rows.single.read<int>('n'))
        .distinct();
  };
});
