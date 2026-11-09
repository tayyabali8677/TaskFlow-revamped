/// The seam between voice capture and the operating system's speech and
/// microphone (P7-T34, plan rule O-10).
///
/// Everything that touches a microphone or a recogniser lives behind
/// [VoiceEngine]. This build ships [UnavailableVoiceEngine]: no recognition
/// package is part of it (no candidate is offline, cloud-free and provable on
/// this box; see `docs/superpowers/specs/2026-11-09-voice-spike.md`), so the
/// capture flow shows its honest "not available in this build" state and
/// offers typing. [FakeVoiceEngine] drives every other state in tests.
library;

import 'package:tf_domain/tf_domain.dart';

/// What an engine reports while it runs. The controller maps each one onto
/// the state machine.
sealed class VoiceEvent {
  const VoiceEvent();
}

/// The input level (0..1) and the time listened.
final class VoiceLevelEvent extends VoiceEvent {
  const VoiceLevelEvent(this.level, this.elapsed);
  final double level;
  final Duration elapsed;
}

/// Words understood so far.
final class VoicePartialEvent extends VoiceEvent {
  const VoicePartialEvent(this.text);
  final String text;
}

/// How far transcribing is, 0..1.
final class VoiceProgressEvent extends VoiceEvent {
  const VoiceProgressEvent(this.progress);
  final double progress;
}

/// The final text.
final class VoiceFinalEvent extends VoiceEvent {
  const VoiceFinalEvent(this.text);
  final String text;
}

/// Nothing was said.
final class VoiceNoSpeechEvent extends VoiceEvent {
  const VoiceNoSpeechEvent();
}

/// Listening was cut short (a call came in, another app took the microphone).
final class VoiceInterruptedEvent extends VoiceEvent {
  const VoiceInterruptedEvent();
}

/// The engine failed.
final class VoiceFailedEvent extends VoiceEvent {
  const VoiceFailedEvent();
}

abstract interface class VoiceEngine {
  /// What this build can hear with.
  Future<VoiceCapabilities> capabilities();

  /// The microphone permission now, without asking.
  Future<VoicePermission> permission();

  /// Asks for the microphone permission; the answer.
  Future<VoicePermission> requestPermission();

  /// Starts listening in [language] (a BCP 47 code, null for the engine's
  /// default) and reports what it hears. The stream ends when the engine is
  /// done. Cancelling the subscription stops listening.
  Stream<VoiceEvent> listen({String? language});

  /// Stops listening and turns what was recorded into text; the stream then
  /// delivers progress and a final event.
  Future<void> stopListening();

  /// Drops everything without a result.
  Future<void> cancel();

  /// Opens the system page where the microphone is allowed. False when no
  /// page could be opened.
  Future<bool> openSettings();
}

/// The shipped engine: nothing can be heard.
final class UnavailableVoiceEngine implements VoiceEngine {
  const UnavailableVoiceEngine();

  @override
  Future<VoiceCapabilities> capabilities() async =>
      VoiceCapabilities.unavailable;

  @override
  Future<VoicePermission> permission() async => VoicePermission.notAsked;

  @override
  Future<VoicePermission> requestPermission() async => VoicePermission.denied;

  @override
  Stream<VoiceEvent> listen({String? language}) => const Stream.empty();

  @override
  Future<void> stopListening() async {}

  @override
  Future<void> cancel() async {}

  @override
  Future<bool> openSettings() async => false;
}
