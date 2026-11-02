/// State of sync for the screen and the scheduler: whether a round is running,
/// how the last one ended, and the numbers derived from it.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../di/sync_providers.dart';
import 'sync_runtime.dart';
import 'sync_settings.dart';

final class SyncState {
  const SyncState({
    this.running = false,
    this.last,
    this.lastOkMs,
    this.revision = 0,
  });

  final bool running;

  /// The last finished round in this app run.
  final SyncRunSummary? last;

  /// When a round last succeeded, remembered across restarts.
  final int? lastOkMs;

  /// Bumped when a round or the daily job finishes, so health and the lists
  /// reload.
  final int revision;

  SyncState copyWith({
    bool? running,
    SyncRunSummary? last,
    int? lastOkMs,
    int? revision,
  }) =>
      SyncState(
        running: running ?? this.running,
        last: last ?? this.last,
        lastOkMs: lastOkMs ?? this.lastOkMs,
        revision: revision ?? this.revision,
      );
}

class SyncController extends Notifier<SyncState> {
  @override
  SyncState build() {
    unawaited(_loadLastOk());
    return const SyncState();
  }

  Future<void> _loadLastOk() async {
    try {
      final ms =
          await (await ref.read(syncSettingsStoreProvider.future)).lastOkMs();
      if (ms != null && state.lastOkMs == null) {
        state = state.copyWith(lastOkMs: ms);
      }
    } on Object {
      // No database yet: the line simply stays empty.
    }
  }

  /// One round now. A no-op when sync is not set up or a round is running.
  Future<void> syncNow() async {
    if (state.running) return;
    final SyncRuntime? runtime;
    try {
      runtime = await ref.read(syncRuntimeProvider.future);
    } on Object {
      return;
    }
    if (runtime == null || state.running) return;
    state = state.copyWith(running: true);
    SyncRunSummary summary;
    try {
      summary = await runtime.run();
    } on Object {
      summary = SyncRunSummary(
        status: SyncRunStatus.failed,
        atMs: DateTime.now().millisecondsSinceEpoch,
      );
    }
    int? ok;
    if (summary.ok) {
      ok = summary.atMs;
      try {
        await (await ref.read(syncSettingsStoreProvider.future))
            .setLastOkMs(summary.atMs);
      } on Object {
        // Only the remembered time is lost.
      }
    }
    state = state.copyWith(
      running: false,
      last: summary,
      lastOkMs: ok,
      revision: state.revision + 1,
    );
  }

  /// The daily clean-up and digest check, when due.
  Future<void> maintain() async {
    try {
      final runtime = await ref.read(syncRuntimeProvider.future);
      if (runtime == null) return;
      if (await runtime.maintainIfDue() != null) {
        state = state.copyWith(revision: state.revision + 1);
      }
    } on Object {
      // Tried again at the next hourly tick.
    }
  }

  /// Tells the group to stop waiting for [peerId].
  Future<void> forgetPeer(String peerId) async {
    final runtime = await ref.read(syncRuntimeProvider.future);
    await runtime?.forgetPeer(peerId);
    state = state.copyWith(revision: state.revision + 1);
  }

  /// The comparison data of this device as text, for the clipboard.
  Future<String?> comparisonText() async {
    final runtime = await ref.read(syncRuntimeProvider.future);
    return (await runtime?.exportDigest())?.encode();
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);

/// Health numbers and peers; null while not set up.
final syncHealthProvider = FutureProvider.autoDispose<SyncHealth?>((
  ref,
) async {
  ref.watch(syncControllerProvider.select((s) => s.revision));
  return (await ref.watch(syncRuntimeProvider.future))?.health();
});

/// Replaced note versions and held-back changes.
final syncDiagnosticsProvider = FutureProvider.autoDispose<SyncDiagnostics>((
  ref,
) async {
  ref.watch(syncControllerProvider.select((s) => s.revision));
  final runtime = await ref.watch(syncRuntimeProvider.future);
  return await runtime?.diagnostics() ?? SyncDiagnostics.empty;
});

/// The daily digest checks, oldest first.
final syncDigestLogProvider = FutureProvider.autoDispose<List<DigestCheck>>((
  ref,
) async {
  ref.watch(syncControllerProvider.select((s) => s.revision));
  return (await ref.watch(syncSettingsStoreProvider.future)).digestLog();
});
