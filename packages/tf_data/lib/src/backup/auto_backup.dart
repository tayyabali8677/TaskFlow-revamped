/// Backing up on a schedule, and the vault's listing for the UI.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:tf_domain/tf_domain.dart';

import 'auto_backup_policy.dart';
import 'backup_format.dart';
import 'backup_service.dart';
import 'backup_storage.dart';
import 'preference_store.dart';

/// What [AutoBackup.runIfDue] did.
enum AutoBackupOutcome {
  /// Switched off, not due yet, or already failed today.
  skipped,

  /// Another backup was already running.
  alreadyRunning,

  /// A backup was written and verified.
  completed,

  /// It failed; see [AutoBackup.lastFailureDate]. Nothing is thrown.
  failed,
}

/// Preference keys (stored in `device_preferences`).
abstract final class BackupPrefKeys {
  static const String enabled = 'backup.auto.enabled';
  static const String lastSuccess = 'backup.last_success';
  static const String lastFailure = 'backup.last_failure';
}

/// Runs backups into one [BackupVault] and remembers when it last succeeded.
///
/// Never throws from [runIfDue]: it is called from app start and resume, where
/// an exception would be an unhandled async error, and a failure is meant to
/// surface quietly in Settings.
final class AutoBackup {
  AutoBackup({
    required this.vault,
    required this.prefs,
    DateTime Function()? now,
    this.isBusy,
  }) : _now = now ?? DateTime.now;

  /// True while something else is rewriting or reading the whole database
  /// (an import, a restore). [runIfDue] then skips instead of overlapping it.
  final bool Function()? isBusy;

  final BackupVault vault;
  final PreferenceStore prefs;
  final DateTime Function() _now;

  Future<String>? _running;

  LocalDate get _today => LocalDate.today(clock: _now);

  /// Default ON (decision D9): only an explicit "0" turns it off.
  Future<bool> isEnabled() async =>
      (await prefs.get(BackupPrefKeys.enabled)) != '0';

  Future<void> setEnabled(bool value) =>
      prefs.set(BackupPrefKeys.enabled, value ? '1' : '0');

  Future<LocalDate?> lastSuccessDate() async {
    final text = await prefs.get(BackupPrefKeys.lastSuccess);
    return text == null ? null : LocalDate.tryParse(text);
  }

  Future<LocalDate?> lastFailureDate() async {
    final text = await prefs.get(BackupPrefKeys.lastFailure);
    return text == null ? null : LocalDate.tryParse(text);
  }

  /// Records that a good backup exists as of today and clears any failure.
  /// Used after a restore, which may have replaced what this install knew.
  Future<void> recordSuccess() async {
    await prefs.set(BackupPrefKeys.lastSuccess, _today.toString());
    await prefs.remove(BackupPrefKeys.lastFailure);
  }

  /// Backs up if the policy says one is due. Safe to call often.
  Future<AutoBackupOutcome> runIfDue() async {
    if (_running != null) return AutoBackupOutcome.alreadyRunning;
    if (isBusy?.call() ?? false) return AutoBackupOutcome.skipped;
    final today = _today;
    final due = AutoBackupPolicy.shouldRun(
      lastBackupDate: await lastSuccessDate(),
      today: today,
      enabled: await isEnabled(),
    );
    if (!due) return AutoBackupOutcome.skipped;
    // One automatic retry per day, so a persistent fault (disk full) does not
    // re-run a heavy backup on every window focus.
    if (await lastFailureDate() == today) return AutoBackupOutcome.skipped;
    try {
      await backupNow();
      return AutoBackupOutcome.completed;
    } on Object {
      return AutoBackupOutcome.failed;
    }
  }

  /// Writes, verifies and rotates a backup now. Records the outcome and
  /// rethrows a failure so a manual caller can show it. A call made while one
  /// is running joins it instead of starting a second.
  Future<String> backupNow() {
    final running = _running;
    if (running != null) return running;
    final run = _backupNow();
    _running = run;
    return run.whenComplete(() => _running = null);
  }

  Future<String> _backupNow() async {
    try {
      final name = await vault.backupNow(_now());
      await prefs.set(BackupPrefKeys.lastSuccess, _today.toString());
      await prefs.remove(BackupPrefKeys.lastFailure);
      return name;
    } on Object {
      await prefs.set(BackupPrefKeys.lastFailure, _today.toString());
      rethrow;
    }
  }
}

/// One file in the vault, for the Settings list.
final class VaultEntry {
  const VaultEntry({
    required this.name,
    required this.sizeBytes,
    required this.createdAt,
    required this.manifest,
    required this.problem,
  });

  final String name;
  final int sizeBytes;

  /// From the file when readable, otherwise parsed from the name.
  final DateTime? createdAt;
  final BackupManifest? manifest;

  /// Why verification failed, or null when the file checks out.
  final BackupErrorKind? problem;

  bool get verified => manifest != null;
}

/// Lists [vault] newest first, fully verifying each file.
Future<List<VaultEntry>> describeVault(
  BackupVault vault,
  BackupService service,
) async {
  final out = <VaultEntry>[];
  for (final name in await vault.listBackups()) {
    final Uint8List bytes;
    try {
      bytes = await vault.storage.read(name);
    } on Object {
      out.add(
        VaultEntry(
          name: name,
          sizeBytes: 0,
          createdAt: _fromName(name),
          manifest: null,
          problem: BackupErrorKind.corrupt,
        ),
      );
      continue;
    }
    try {
      final manifest = await service.inspect(bytes);
      out.add(
        VaultEntry(
          name: name,
          sizeBytes: bytes.length,
          createdAt: manifest.createdAt,
          manifest: manifest,
          problem: null,
        ),
      );
    } on BackupException catch (e) {
      out.add(
        VaultEntry(
          name: name,
          sizeBytes: bytes.length,
          createdAt: _fromName(name),
          manifest: null,
          problem: e.kind,
        ),
      );
    }
  }
  return out;
}

DateTime? _fromName(String name) {
  final m =
      RegExp(r'(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z').firstMatch(name);
  if (m == null) return null;
  int g(int i) => int.parse(m[i]!);
  return DateTime.utc(g(1), g(2), g(3), g(4), g(5), g(6));
}
