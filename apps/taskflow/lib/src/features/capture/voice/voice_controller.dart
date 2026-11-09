/// Runs one voice capture (P7-T34, ST-12): the engine on one side, the pure
/// state machine in the middle, the panel on the other.
///
/// * **Never saves.** The controller returns text only from [confirm], which
///   the state machine allows only from review. What happens to the text is
///   the caller's business (quick capture puts it in its text field, where
///   it is still just text until the person presses Add).
/// * **Never breaks the caller.** Every engine call is guarded; an engine that
///   throws becomes the unavailable state.
/// * **Auto-disposed.** Closing the panel stops the engine and drops the
///   subscription.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/voice_providers.dart';
import '../../../platform/voice/voice_engine.dart';

final voiceCaptureProvider =
    NotifierProvider.autoDispose<VoiceCaptureController, VoiceSnapshot>(
  VoiceCaptureController.new,
);

class VoiceCaptureController extends Notifier<VoiceSnapshot> {
  final VoiceCaptureStateMachine _machine = VoiceCaptureStateMachine();
  late VoiceEngine _engine;
  StreamSubscription<VoiceEvent>? _sub;

  /// Bumped by every begin and cancel, so an answer that arrives after the
  /// person moved on is ignored.
  int _generation = 0;

  @override
  VoiceSnapshot build() {
    final engine = _engine = ref.read(voiceEngineProvider);
    ref.onDispose(() {
      _generation++;
      unawaited(_sub?.cancel());
      unawaited(_quiet(engine.cancel));
    });
    return _machine.snapshot;
  }

  void _publish() {
    if (ref.mounted) state = _machine.snapshot;
  }

  /// Starts: asks what the build can do, what the permission is, asks for it
  /// when it must be asked, then listens in [language].
  Future<void> begin({String? language}) async {
    final gen = ++_generation;
    await _sub?.cancel();
    _sub = null;
    VoiceCapabilities caps;
    VoicePermission perm;
    try {
      caps = await _engine.capabilities();
      perm = caps.available
          ? await _engine.permission()
          : VoicePermission.notAsked;
    } on Object {
      caps = const VoiceCapabilities(
        reason: VoiceUnavailableReason.engineFailed,
      );
      perm = VoicePermission.notAsked;
    }
    if (gen != _generation || !ref.mounted) return;
    // A dead end can try again; a finished or running capture cannot be
    // restarted from under itself.
    if (!_machine.start(capabilities: caps, permission: perm)) return;
    _publish();
    if (_machine.state == VoiceCaptureState.permissionRequest) {
      VoicePermission answer;
      try {
        answer = await _engine.requestPermission();
      } on Object {
        answer = VoicePermission.denied;
      }
      if (gen != _generation || !ref.mounted) return;
      _machine.permissionResult(answer);
      _publish();
    }
    if (_machine.state == VoiceCaptureState.listening) {
      _listen(language, gen);
    }
  }

  void _listen(String? language, int gen) {
    _sub = _engine.listen(language: language).listen(
      (event) {
        if (gen != _generation) return;
        _apply(event);
        _publish();
      },
      onError: (Object _) {
        if (gen != _generation) return;
        _machine.failed();
        _publish();
      },
    );
  }

  void _apply(VoiceEvent event) {
    switch (event) {
      case VoiceLevelEvent(:final level, :final elapsed):
        _machine.level(level, elapsed);
      case VoicePartialEvent(:final text):
        _machine.heard(text);
      case VoiceProgressEvent(:final progress):
        _machine.progress(progress);
      case VoiceFinalEvent(:final text):
        _machine.finalText(text);
      case VoiceNoSpeechEvent():
        _machine.noSpeech();
      case VoiceInterruptedEvent():
        _machine.interrupted();
      case VoiceFailedEvent():
        _machine.failed();
    }
  }

  /// The person pressed Stop: the engine turns what it heard into text.
  Future<void> stop() async {
    if (!_machine.stop()) return;
    _publish();
    await _quiet(_engine.stopListening);
  }

  /// The person edits the transcript in review.
  void edit(String text) {
    if (_machine.edit(text)) _publish();
  }

  /// The person accepts the text. The only way out with a result.
  String? confirm() {
    final text = _machine.confirm();
    if (text != null) {
      _generation++;
      unawaited(_sub?.cancel());
      _sub = null;
      _publish();
    }
    return text;
  }

  /// Back to idle, from any state. Stops the engine.
  Future<void> cancel() async {
    _generation++;
    _machine.cancel();
    await _sub?.cancel();
    _sub = null;
    _publish();
    await _quiet(_engine.cancel);
  }

  /// Opens the system settings page for the microphone.
  Future<bool> openSettings() async {
    try {
      return await _engine.openSettings();
    } on Object {
      return false;
    }
  }

  Future<void> _quiet(Future<Object?> Function() call) async {
    try {
      await call();
    } on Object {
      // An engine failure never reaches the caller.
    }
  }
}
