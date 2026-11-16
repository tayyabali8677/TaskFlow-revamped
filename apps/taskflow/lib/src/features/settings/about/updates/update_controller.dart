/// Runs the update check (S-96, P15-T09).
///
/// * **Only when asked.** A check runs when the person presses "Check for
///   updates", or, only if they turned "Check once a week" on (off by
///   default), at most once every seven days when the app opens.
/// * **Never downloads.** A newer release is shown with its notes, size and
///   checksum; "Get the update" opens the file's address in the browser, and
///   the system installs it. Nothing is fetched in the background.
/// * **Says what happened.** Up to date, newer, offline, a server error and
///   a file that is not a release are different results with different words.
/// * **Per device.** The switch and the last check time are device
///   preferences (`updates.*`).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../di/data_providers.dart' show preferenceStoreProvider;
import '../../../../di/platform.dart';
import '../../../../di/providers.dart' show clockProvider;
import '../../../../di/update_providers.dart';
import '../../../../platform/updates/update_feed_client.dart';
import 'update_manifest.dart';

const String updatesAutoKey = 'updates.auto';
const String updatesLastCheckedKey = 'updates.last_checked';

/// How long a weekly check waits after the last one.
const Duration updateAutoInterval = Duration(days: 7);

final class UpdateCheckState {
  const UpdateCheckState({
    this.loaded = false,
    this.checking = false,
    this.result,
    this.lastChecked,
    this.autoCheck = false,
  });

  final bool loaded;
  final bool checking;
  final UpdateResult? result;
  final DateTime? lastChecked;

  /// "Check once a week". Off until the person turns it on.
  final bool autoCheck;

  UpdateCheckState copyWith({
    bool? loaded,
    bool? checking,
    UpdateResult? result,
    DateTime? lastChecked,
    bool? autoCheck,
  }) =>
      UpdateCheckState(
        loaded: loaded ?? this.loaded,
        checking: checking ?? this.checking,
        result: result ?? this.result,
        lastChecked: lastChecked ?? this.lastChecked,
        autoCheck: autoCheck ?? this.autoCheck,
      );
}

final updateCheckProvider =
    NotifierProvider<UpdateCheckController, UpdateCheckState>(
  UpdateCheckController.new,
);

class UpdateCheckController extends Notifier<UpdateCheckState> {
  Future<void>? _restoring;

  @override
  UpdateCheckState build() {
    _restoring = _restore();
    return const UpdateCheckState();
  }

  Future<void> _restore() async {
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      final auto = await prefs.get(updatesAutoKey) == 'true';
      final last =
          DateTime.tryParse(await prefs.get(updatesLastCheckedKey) ?? '');
      if (!ref.mounted) return;
      state = state.copyWith(loaded: true, autoCheck: auto, lastChecked: last);
    } on Object {
      if (ref.mounted) state = state.copyWith(loaded: true);
    }
  }

  String get _platformKey =>
      ref.read(platformKindProvider) == TfPlatformKind.android
          ? 'android'
          : 'windows';

  /// Asks the release server once. Returns what it found; a second press
  /// while one runs is ignored (null).
  Future<UpdateResult?> check() async {
    if (state.checking) return null;
    state = state.copyWith(checking: true);
    final result = await _run();
    if (!ref.mounted) return result;
    final now = ref.read(clockProvider)();
    state = UpdateCheckState(
      loaded: state.loaded,
      autoCheck: state.autoCheck,
      result: result,
      lastChecked: result is UpdateUpToDate || result is UpdateAvailable
          ? now
          : state.lastChecked,
    );
    if (result is UpdateUpToDate || result is UpdateAvailable) {
      await _save(updatesLastCheckedKey, now.toUtc().toIso8601String());
    }
    return result;
  }

  Future<UpdateResult> _run() async {
    final AppVersion? installed;
    try {
      installed = await ref.read(installedVersionProvider.future);
    } on Object {
      return const UpdateNoInstalledVersion();
    }
    if (installed == null) return const UpdateNoInstalledVersion();
    final UpdateFetch fetched;
    try {
      fetched = await ref
          .read(updateFeedClientProvider)
          .fetch(ref.read(updateFeedUrlProvider));
    } on UpdateUnreachable {
      return const UpdateOffline();
    } on Object {
      return const UpdateOffline();
    }
    if (fetched.status != 200) return UpdateServerError(fetched.status);
    return decideUpdate(
      body: fetched.body,
      installed: installed,
      platform: _platformKey,
    );
  }

  Future<void> setAutoCheck(bool on) async {
    await _restoring;
    if (await _save(updatesAutoKey, '$on') && ref.mounted) {
      state = state.copyWith(autoCheck: on);
    }
  }

  /// The weekly check, when it is on and due. Null when nothing ran.
  Future<UpdateResult?> autoCheckIfDue() async {
    await _restoring;
    if (!ref.mounted || !state.autoCheck || state.checking) return null;
    final last = state.lastChecked;
    final now = ref.read(clockProvider)();
    if (last != null && now.difference(last) < updateAutoInterval) return null;
    return check();
  }

  Future<bool> _save(String key, String value) async {
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      await prefs.set(key, value);
      return true;
    } on Object {
      return false;
    }
  }
}
