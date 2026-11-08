/// Back up now, export, restore, and the auto-backup switch.
///
/// Restore is the dangerous one, so its order is fixed here and not left to
/// the widget: the file is read and fully verified first (no write), the
/// owner confirms, then the CURRENT data is backed up into the vault, and only
/// if that succeeds is anything replaced. `BackupService.restore` is one
/// transaction, so a failure leaves the data exactly as it was.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' hide FileTooLargeException;
import 'package:tf_domain/tf_domain.dart';

import '../../../di/data_providers.dart';
import '../today_refresh.dart';
import '../../../di/providers.dart' show clockProvider;
import '../../../di/data_busy.dart';
import 'file_gateway.dart';

/// What the backup list and status line show.
final class BackupStatus {
  const BackupStatus({
    required this.autoEnabled,
    required this.lastSuccess,
    required this.lastFailure,
  });

  final bool autoEnabled;
  final LocalDate? lastSuccess;
  final LocalDate? lastFailure;
}

final backupStatusProvider = FutureProvider.autoDispose<BackupStatus>((
  ref,
) async {
  final auto = await ref.watch(autoBackupProvider.future);
  return BackupStatus(
    autoEnabled: await auto.isEnabled(),
    lastSuccess: await auto.lastSuccessDate(),
    lastFailure: await auto.lastFailureDate(),
  );
});

final vaultEntriesProvider = FutureProvider.autoDispose<List<VaultEntry>>((
  ref,
) async {
  final vault = await ref.watch(backupVaultProvider.future);
  final service = await ref.watch(backupServiceProvider.future);
  return describeVault(vault, service);
});

enum BackupBusy { none, backingUp, exporting, restoring }

enum BackupNoticeKind {
  backedUp,
  backupFailed,
  exported,
  exportFailed,
  restored,
  restoreFailed,
  safetyBackupFailed,
  openFailed,
  fileTooLarge,
  rejected,
}

/// A result to tell the user about. Holds data, not text: the widget turns it
/// into a localised sentence.
final class BackupNotice {
  const BackupNotice(this.kind, {this.count, this.date, this.rejection});

  final BackupNoticeKind kind;
  final int? count;
  final DateTime? date;
  final BackupErrorKind? rejection;

  bool get isError => switch (kind) {
        BackupNoticeKind.backedUp ||
        BackupNoticeKind.exported ||
        BackupNoticeKind.restored =>
          false,
        _ => true,
      };
}

final class BackupViewState {
  const BackupViewState({this.busy = BackupBusy.none, this.notice});

  final BackupBusy busy;
  final BackupNotice? notice;

  bool get isBusy => busy != BackupBusy.none;
}

/// A backup that was read and verified, waiting for the owner to confirm.
final class PendingRestore {
  const PendingRestore(this.bytes, this.manifest);

  final Uint8List bytes;
  final BackupManifest manifest;

  int get totalRecords => manifest.counts.values.fold(0, (a, b) => a + b);
}

class BackupController extends Notifier<BackupViewState> {
  @override
  BackupViewState build() => const BackupViewState();

  void _refresh() {
    ref.invalidate(backupStatusProvider);
    ref.invalidate(vaultEntriesProvider);
  }

  /// After a restore the whole database changed under every provider: reload
  /// everything that caches data, not just the backup list.
  void _refreshAfterRestore() {
    _refresh();
    ref.invalidate(preferenceStoreProvider);
    ref.invalidate(autoBackupProvider);
    invalidateDataDependentProviders(ref);
  }

  bool get _blocked => state.isBusy || ref.read(dataBusyProvider) != null;

  /// Runs [body] only if no other whole-database operation is active. This is
  /// the guard; the buttons being disabled is only a courtesy.
  Future<void> _guarded(
    DataOperation operation,
    Future<void> Function() body,
  ) async {
    final busy = ref.read(dataBusyProvider.notifier);
    if (!busy.tryBegin(operation)) return;
    try {
      await body();
    } finally {
      busy.end(operation);
    }
  }

  void clearNotice() => state = BackupViewState(busy: state.busy);

  Future<void> setAutoEnabled(bool value) async {
    final auto = await ref.read(autoBackupProvider.future);
    await auto.setEnabled(value);
    ref.invalidate(backupStatusProvider);
  }

  Future<void> backUpNow() => _guarded(DataOperation.backingUp, _backUpNow);

  Future<void> _backUpNow() async {
    if (state.isBusy) return;
    state = const BackupViewState(busy: BackupBusy.backingUp);
    BackupNotice notice;
    try {
      final auto = await ref.read(autoBackupProvider.future);
      await auto.backupNow();
      notice = const BackupNotice(BackupNoticeKind.backedUp);
    } on Object {
      notice = const BackupNotice(BackupNoticeKind.backupFailed);
    }
    state = BackupViewState(notice: notice);
    _refresh();
  }

  /// Writes a fresh backup to a place the user picks.
  Future<void> exportBackup({required String dialogTitle}) => _guarded(
        DataOperation.exporting,
        () => _exportBackup(dialogTitle: dialogTitle),
      );

  Future<void> _exportBackup({required String dialogTitle}) async {
    if (state.isBusy) return;
    state = const BackupViewState(busy: BackupBusy.exporting);
    BackupNotice? notice;
    try {
      final service = await ref.read(backupServiceProvider.future);
      final clock = ref.read(clockProvider);
      final bytes = await service.createBackup();
      final today = LocalDate.today(clock: clock);
      final saved = await ref.read(fileGatewayProvider).saveFile(
            dialogTitle: dialogTitle,
            fileName: 'taskflow-backup-$today.$backupFileExtension',
            bytes: bytes,
            mimeType: 'application/octet-stream',
          );
      // Cancelling the dialog is not a failure and not news.
      if (saved) notice = const BackupNotice(BackupNoticeKind.exported);
    } on Object {
      notice = const BackupNotice(BackupNoticeKind.exportFailed);
    }
    state = BackupViewState(notice: notice);
  }

  /// Lets the user choose a backup file and verifies it. Null when they
  /// cancel or the file is not a usable backup (the notice says why).
  Future<PendingRestore?> pickBackupFile({required String dialogTitle}) async {
    if (_blocked) return null;
    final PickedFile? picked;
    try {
      picked = await ref
          .read(fileGatewayProvider)
          .pickFile(dialogTitle: dialogTitle, maxBytes: maxBackupBytes);
    } on FileTooLargeException {
      state = const BackupViewState(
        notice: BackupNotice(BackupNoticeKind.fileTooLarge),
      );
      return null;
    } on Object {
      state = const BackupViewState(
        notice: BackupNotice(BackupNoticeKind.openFailed),
      );
      return null;
    }
    if (picked == null) return null;
    return _verify(picked.bytes);
  }

  /// Reads and verifies a backup from the vault.
  Future<PendingRestore?> openVaultBackup(String name) async {
    if (_blocked) return null;
    try {
      final vault = await ref.read(backupVaultProvider.future);
      return await _verify(await vault.storage.read(name));
    } on Object {
      state = const BackupViewState(
        notice: BackupNotice(BackupNoticeKind.openFailed),
      );
      return null;
    }
  }

  Future<PendingRestore?> _verify(Uint8List bytes) async {
    try {
      final service = await ref.read(backupServiceProvider.future);
      final manifest = await service.inspect(bytes);
      state = const BackupViewState();
      return PendingRestore(bytes, manifest);
    } on BackupException catch (e) {
      state = BackupViewState(
        notice: BackupNotice(BackupNoticeKind.rejected, rejection: e.kind),
      );
      return null;
    } on Object {
      state = const BackupViewState(
        notice: BackupNotice(BackupNoticeKind.openFailed),
      );
      return null;
    }
  }

  /// Replaces all data with [pending], after backing up the current data.
  /// Call only after the owner confirmed.
  Future<void> restore(PendingRestore pending) =>
      _guarded(DataOperation.restoring, () => _restore(pending));

  Future<void> _restore(PendingRestore pending) async {
    if (state.isBusy) return;
    state = const BackupViewState(busy: BackupBusy.restoring);
    BackupNotice notice;
    try {
      final auto = await ref.read(autoBackupProvider.future);
      await auto.backupNow();
    } on Object {
      state = const BackupViewState(
        notice: BackupNotice(BackupNoticeKind.safetyBackupFailed),
      );
      _refresh();
      return;
    }
    try {
      final service = await ref.read(backupServiceProvider.future);
      final report = await service.restore(pending.bytes);
      // The restore may have replaced what this install remembers about its
      // own backups. A safety backup was taken moments ago, so say so again.
      try {
        final auto = await ref.read(autoBackupProvider.future);
        await auto.recordSuccess();
      } on Object {
        // Bookkeeping only; the restore itself succeeded.
      }
      notice = BackupNotice(
        BackupNoticeKind.restored,
        count: report.restoredCounts.values.fold<int>(0, (a, b) => a + b),
        date: pending.manifest.createdAt.toLocal(),
      );
    } on Object {
      notice = const BackupNotice(BackupNoticeKind.restoreFailed);
    }
    state = BackupViewState(notice: notice);
    _refreshAfterRestore();
  }
}

final backupControllerProvider =
    NotifierProvider<BackupController, BackupViewState>(BackupController.new);
