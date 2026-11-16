/// Voice input's settings (ST-12, P15-T10): the on switch, the consent and
/// the model's download, progress and deletion.
///
/// * **Off by default.** Turning it on downloads nothing; the person
///   presses Download, reads what will be fetched (size, host, language,
///   what happens to audio) and agrees, and only then are files fetched.
/// * **One download at a time,** cancellable; a failed or cancelled
///   download leaves nothing behind (the store removes its files).
/// * **Delete** removes the model; voice input then says the model is
///   missing until it is downloaded again.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/data_providers.dart' show preferenceStoreProvider;
import '../../../di/providers.dart' show clockProvider;
import '../../../di/voice_providers.dart';
import '../../../platform/voice/voice_model_store.dart';

enum VoiceModelPhase { unknown, missing, downloading, installed, failed }

final class VoiceSettingsState {
  const VoiceSettingsState({
    this.loaded = false,
    this.enabled = false,
    this.phase = VoiceModelPhase.unknown,
    this.received = 0,
    this.total = 0,
    this.problem,
    this.saveFailed = false,
  });

  final bool loaded;
  final bool enabled;
  final VoiceModelPhase phase;
  final int received;
  final int total;
  final VoiceDownloadProblem? problem;

  /// The last change could not be stored; nothing changed.
  final bool saveFailed;

  double? get fraction => total <= 0 ? null : (received / total).clamp(0, 1);

  VoiceSettingsState copyWith({
    bool? loaded,
    bool? enabled,
    VoiceModelPhase? phase,
    int? received,
    int? total,
    VoiceDownloadProblem? problem,
    bool clearProblem = false,
    bool? saveFailed,
  }) =>
      VoiceSettingsState(
        loaded: loaded ?? this.loaded,
        enabled: enabled ?? this.enabled,
        phase: phase ?? this.phase,
        received: received ?? this.received,
        total: total ?? this.total,
        problem: clearProblem ? null : problem ?? this.problem,
        saveFailed: saveFailed ?? this.saveFailed,
      );
}

final voiceSettingsProvider =
    NotifierProvider<VoiceSettingsController, VoiceSettingsState>(
  VoiceSettingsController.new,
);

class VoiceSettingsController extends Notifier<VoiceSettingsState> {
  StreamSubscription<VoiceDownloadProgress>? _download;

  @override
  VoiceSettingsState build() {
    ref.onDispose(() => unawaited(_download?.cancel()));
    // Another model (a choice, or the app's language changed): read its
    // state; each model has its own folder (P16-K7).
    ref.listen(voiceModelSpecProvider, (before, now) {
      if (before?.id != now.id) unawaited(_refreshPhase());
    });
    unawaited(_restore());
    return const VoiceSettingsState();
  }

  VoiceModelStore get _store => ref.read(voiceModelStoreProvider);

  Future<void> _restore() async {
    var enabled = false;
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      enabled = await prefs.get(voiceEnabledKey) == 'true';
    } on Object {
      // Off.
    }
    final phase = await _installedPhase();
    if (!ref.mounted) return;
    state = state.copyWith(loaded: true, enabled: enabled, phase: phase);
  }

  Future<void> _refreshPhase() async {
    if (state.phase == VoiceModelPhase.downloading) return;
    state = state.copyWith(phase: VoiceModelPhase.unknown, clearProblem: true);
    final phase = await _installedPhase();
    if (ref.mounted && state.phase == VoiceModelPhase.unknown) {
      state = state.copyWith(phase: phase);
    }
  }

  /// Chooses the model by its id, or null for the app's language. Refused
  /// while a download runs (cancel it first).
  Future<void> chooseModel(String? id) async {
    if (state.phase == VoiceModelPhase.downloading) return;
    try {
      await ref.read(voiceModelChoiceProvider.notifier).choose(id);
      if (ref.mounted) state = state.copyWith(saveFailed: false);
    } on Object {
      if (ref.mounted) state = state.copyWith(saveFailed: true);
    }
  }

  Future<VoiceModelPhase> _installedPhase() async {
    try {
      final path = await _store.installedPath(ref.read(voiceModelSpecProvider));
      return path == null ? VoiceModelPhase.missing : VoiceModelPhase.installed;
    } on Object {
      return VoiceModelPhase.missing;
    }
  }

  Future<void> setEnabled(bool on) async {
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      await prefs.set(voiceEnabledKey, '$on');
    } on Object {
      if (ref.mounted) state = state.copyWith(saveFailed: true);
      return;
    }
    if (ref.mounted) state = state.copyWith(enabled: on, saveFailed: false);
  }

  /// Starts the download. Call only after the person agreed: the consent
  /// time is stored with it.
  Future<void> download() async {
    if (state.phase == VoiceModelPhase.downloading) return;
    final spec = ref.read(voiceModelSpecProvider);
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      await prefs.set(
        voiceConsentKey,
        ref.read(clockProvider)().toUtc().toIso8601String(),
      );
    } on Object {
      // The consent is in the person's tap; a lost record changes nothing.
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      phase: VoiceModelPhase.downloading,
      received: 0,
      total: spec.totalBytes,
      clearProblem: true,
    );
    final done = Completer<void>();
    _download = _store.download(spec).listen(
      (p) {
        if (ref.mounted) {
          state = state.copyWith(received: p.received, total: p.total);
        }
      },
      onError: (Object e) {
        _download = null;
        if (ref.mounted) {
          state = state.copyWith(
            phase: VoiceModelPhase.failed,
            problem: e is VoiceDownloadFailed
                ? e.problem
                : VoiceDownloadProblem.storage,
          );
        }
        if (!done.isCompleted) done.complete();
      },
      onDone: () async {
        _download = null;
        if (state.phase == VoiceModelPhase.downloading) {
          final phase = await _installedPhase();
          if (ref.mounted) {
            state = state.copyWith(
              phase: phase == VoiceModelPhase.installed
                  ? phase
                  : VoiceModelPhase.failed,
              problem: phase == VoiceModelPhase.installed
                  ? null
                  : VoiceDownloadProblem.storage,
              clearProblem: phase == VoiceModelPhase.installed,
            );
          }
        }
        if (!done.isCompleted) done.complete();
      },
      cancelOnError: true,
    );
    await done.future;
  }

  Future<void> cancel() async {
    if (state.phase != VoiceModelPhase.downloading) return;
    try {
      await _store.cancel();
    } on Object {
      // The stream still ends.
    }
  }

  Future<void> deleteModel() async {
    try {
      await _store.delete(ref.read(voiceModelSpecProvider));
    } on Object {
      // Checked again below.
    }
    final phase = await _installedPhase();
    if (ref.mounted) state = state.copyWith(phase: phase, clearProblem: true);
  }
}
