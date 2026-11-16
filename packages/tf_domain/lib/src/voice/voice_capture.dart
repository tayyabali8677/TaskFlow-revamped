/// Voice capture (P7-T34, ST-12): the nine states and the rules between them.
/// Pure Dart.
///
/// The engine that hears speech is a platform job behind an interface in the
/// app. This file holds what must be true whatever the engine is, and can be
/// proved headless:
///
/// * the nine states ST-12 names: idle, permissionRequest, listening,
///   understanding, transcribing, review, noSpeech, permissionDenied,
///   unavailable;
/// * every transition is explicit; one the current state does not allow is
///   refused (the method returns false and nothing changes);
/// * **only [VoiceCaptureStateMachine.confirm] from review yields text.** No
///   other path produces a result, so nothing is ever saved from a transcript
///   the person has not seen and accepted;
/// * partial results are kept: if listening is interrupted (a phone call) with
///   words already heard, those words open in review, editable, instead of
///   being thrown away.
library;

/// The nine states of ST-12.
enum VoiceCaptureState {
  idle,
  permissionRequest,
  listening,
  understanding,
  transcribing,
  review,
  noSpeech,
  permissionDenied,
  unavailable,
}

/// Where the microphone permission stands.
enum VoicePermission {
  /// Never asked.
  notAsked,
  granted,

  /// Refused; the system will show the question again.
  denied,

  /// Refused with "don't ask again" (or switched off in system privacy
  /// settings): only the system settings page can undo it.
  deniedForever,
}

/// Why voice input is not available.
enum VoiceUnavailableReason {
  /// No recognition engine is part of this build.
  notInThisBuild,

  /// An engine exists but the device has nothing to recognise speech with.
  noRecognizer,

  /// The device has no microphone.
  noMicrophone,

  /// The engine failed while running.
  engineFailed,

  /// An engine is part of this build, but voice input is switched off (it
  /// is off until the person turns it on, P15-T10).
  switchedOff,

  /// Voice input is on, but the speech model has not been downloaded.
  noModel,
}

/// What this build can do with speech.
final class VoiceCapabilities {
  const VoiceCapabilities({
    this.available = false,
    this.engine,
    this.languages = const [],
    this.reason = VoiceUnavailableReason.notInThisBuild,
  });

  /// A build with no recognition engine: what ships until one is chosen and
  /// proven on a device (see `docs/superpowers/specs/2026-11-09-voice-spike.md`).
  static const VoiceCapabilities unavailable = VoiceCapabilities();

  final bool available;

  /// A short name of the engine, for the "what is listening" line.
  final String? engine;

  /// BCP 47 codes the engine can hear; empty means unknown or all.
  final List<String> languages;
  final VoiceUnavailableReason reason;
}

/// A copy of the machine's state for a screen to draw.
final class VoiceSnapshot {
  const VoiceSnapshot({
    this.state = VoiceCaptureState.idle,
    this.level = 0,
    this.elapsed = Duration.zero,
    this.partial = '',
    this.progress,
    this.transcript = '',
    this.blocked = false,
    this.reason,
  });

  final VoiceCaptureState state;

  /// Input level 0..1 while listening.
  final double level;
  final Duration elapsed;

  /// What has been understood so far, while listening or understanding.
  final String partial;

  /// 0..1 while transcribing; null when unknown.
  final double? progress;

  /// The editable text in review.
  final String transcript;

  /// In permissionDenied: only the system settings can fix it.
  final bool blocked;

  /// In unavailable: why.
  final VoiceUnavailableReason? reason;

  VoiceSnapshot copyWith({
    VoiceCaptureState? state,
    double? level,
    Duration? elapsed,
    String? partial,
    double? progress,
    bool clearProgress = false,
    String? transcript,
    bool? blocked,
    VoiceUnavailableReason? reason,
    bool clearReason = false,
  }) =>
      VoiceSnapshot(
        state: state ?? this.state,
        level: level ?? this.level,
        elapsed: elapsed ?? this.elapsed,
        partial: partial ?? this.partial,
        progress: clearProgress ? null : progress ?? this.progress,
        transcript: transcript ?? this.transcript,
        blocked: blocked ?? this.blocked,
        reason: clearReason ? null : reason ?? this.reason,
      );
}

/// The state machine. Mutable, single-owner; read [snapshot].
final class VoiceCaptureStateMachine {
  VoiceSnapshot _snapshot = const VoiceSnapshot();

  VoiceSnapshot get snapshot => _snapshot;
  VoiceCaptureState get state => _snapshot.state;

  bool _in(Set<VoiceCaptureState> states) => states.contains(_snapshot.state);

  static const _hearing = {
    VoiceCaptureState.listening,
    VoiceCaptureState.understanding,
  };

  static const _working = {
    VoiceCaptureState.listening,
    VoiceCaptureState.understanding,
    VoiceCaptureState.transcribing,
  };

  bool _go(VoiceSnapshot next) {
    _snapshot = next;
    return true;
  }

  /// Begins from idle (or after a dead end): unavailable when the build
  /// cannot hear, a permission request when the microphone was never allowed
  /// (or was refused once), permission denied when it was refused for good,
  /// else listening.
  bool start({
    required VoiceCapabilities capabilities,
    required VoicePermission permission,
  }) {
    if (!_in(const {
      VoiceCaptureState.idle,
      VoiceCaptureState.noSpeech,
      VoiceCaptureState.permissionDenied,
      VoiceCaptureState.unavailable,
    })) {
      return false;
    }
    if (!capabilities.available) {
      return _go(VoiceSnapshot(
        state: VoiceCaptureState.unavailable,
        reason: capabilities.reason,
      ));
    }
    switch (permission) {
      case VoicePermission.notAsked:
      case VoicePermission.denied:
        return _go(
            const VoiceSnapshot(state: VoiceCaptureState.permissionRequest));
      case VoicePermission.deniedForever:
        return _go(const VoiceSnapshot(
          state: VoiceCaptureState.permissionDenied,
          blocked: true,
        ));
      case VoicePermission.granted:
        return _go(const VoiceSnapshot(state: VoiceCaptureState.listening));
    }
  }

  /// The answer to the permission question.
  bool permissionResult(VoicePermission result) {
    if (state != VoiceCaptureState.permissionRequest) return false;
    switch (result) {
      case VoicePermission.granted:
        return _go(const VoiceSnapshot(state: VoiceCaptureState.listening));
      case VoicePermission.deniedForever:
        return _go(const VoiceSnapshot(
          state: VoiceCaptureState.permissionDenied,
          blocked: true,
        ));
      case VoicePermission.denied:
      case VoicePermission.notAsked:
        return _go(
            const VoiceSnapshot(state: VoiceCaptureState.permissionDenied));
    }
  }

  /// A new input level and the time listened so far.
  bool level(double level, Duration elapsed) {
    if (!_in(_hearing)) return false;
    return _go(_snapshot.copyWith(
      level: level.clamp(0.0, 1.0).toDouble(),
      elapsed: elapsed,
    ));
  }

  /// Words understood so far. Moves listening to understanding.
  bool heard(String partial) {
    if (!_in(_hearing)) return false;
    return _go(_snapshot.copyWith(
      state: VoiceCaptureState.understanding,
      partial: partial,
    ));
  }

  /// The person stopped talking (or pressed stop): the engine now turns what
  /// it recorded into text.
  bool stop() {
    if (!_in(_hearing)) return false;
    return _go(_snapshot.copyWith(
      state: VoiceCaptureState.transcribing,
      progress: 0,
      level: 0,
    ));
  }

  /// How far transcribing is, 0..1.
  bool progress(double value) {
    if (state != VoiceCaptureState.transcribing) return false;
    return _go(_snapshot.copyWith(
      progress: value.clamp(0.0, 1.0).toDouble(),
    ));
  }

  /// The engine's final text. Blank means nothing was said.
  bool finalText(String text) {
    if (!_in(_working)) return false;
    final t = text.trim();
    if (t.isEmpty) return noSpeech();
    return _go(VoiceSnapshot(
      state: VoiceCaptureState.review,
      transcript: t,
    ));
  }

  /// Nothing was heard.
  bool noSpeech() {
    if (!_in(_working)) return false;
    return _go(const VoiceSnapshot(state: VoiceCaptureState.noSpeech));
  }

  /// Listening was cut short (an incoming call, another app took the
  /// microphone). Words already heard open in review, editable; with none,
  /// this is no speech.
  bool interrupted() {
    if (!_in(_working)) return false;
    final heard = _snapshot.partial.trim();
    if (heard.isEmpty) return noSpeech();
    return _go(VoiceSnapshot(
      state: VoiceCaptureState.review,
      transcript: heard,
    ));
  }

  /// The engine failed while running.
  bool failed() {
    if (!_in(_working)) return false;
    return _go(const VoiceSnapshot(
      state: VoiceCaptureState.unavailable,
      reason: VoiceUnavailableReason.engineFailed,
    ));
  }

  /// The person edits the text in review.
  bool edit(String text) {
    if (state != VoiceCaptureState.review) return false;
    return _go(_snapshot.copyWith(transcript: text));
  }

  /// The person accepts the text. **The only way to get a result.** Returns
  /// the trimmed text and goes back to idle; null (and no change) outside
  /// review or when the text is blank.
  String? confirm() {
    if (state != VoiceCaptureState.review) return null;
    final text = _snapshot.transcript.trim();
    if (text.isEmpty) return null;
    _snapshot = const VoiceSnapshot();
    return text;
  }

  /// Back to idle from any state: the transcript, the partial text and any
  /// dead end are dropped. Always allowed.
  void cancel() {
    _snapshot = const VoiceSnapshot();
  }
}
