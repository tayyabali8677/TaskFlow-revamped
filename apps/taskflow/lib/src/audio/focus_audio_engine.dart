/// The seam between Focus sound and whatever plays it (P7-T32, S-49, O-10).
///
/// The screen and the controller talk only to [FocusAudioEngine]. The real
/// implementation (`audioplayers_engine.dart`) is the one file that touches
/// the audio plugin; tests use `FakeAudioEngine`; a build where audio cannot
/// work uses [UnavailableAudioEngine], which says so honestly and plays
/// nothing.
///
/// A layer is one looping source: the ambient sound, and the binaural tones.
/// They play together and each has its own volume, which is how sounds mix.
library;

import 'dart:typed_data';

/// One looping source.
enum AudioLayer { ambient, binaural }

/// Whether this build can make sound.
sealed class AudioAvailability {
  const AudioAvailability();
}

/// Sound can play.
final class AudioAvailable extends AudioAvailability {
  const AudioAvailable();
}

/// Sound cannot play on this build. [reason] is for the log, never for the
/// person (the screen says one fixed, localised sentence).
final class AudioUnavailable extends AudioAvailability {
  const AudioUnavailable(this.reason);

  final String reason;
}

/// A sound that could not be started or changed. The controller turns it into
/// a notice; it never reaches the focus timer.
class AudioEngineException implements Exception {
  const AudioEngineException(this.message);

  final String message;

  @override
  String toString() => 'AudioEngineException: $message';
}

abstract interface class FocusAudioEngine {
  /// Whether the engine can play at all. Cheap and synchronous.
  AudioAvailability get availability;

  /// Starts [layer] looping the WAV in [wav] at [volumePercent] (0..100),
  /// replacing whatever the layer was playing. [soundId] names the source so
  /// an engine can cache what it prepared for it.
  ///
  /// Throws [AudioEngineException] when it cannot.
  Future<void> play(
    AudioLayer layer, {
    required String soundId,
    required Uint8List wav,
    required int volumePercent,
  });

  /// Changes the volume of a playing layer (0..100). Does nothing for a layer
  /// that is not playing.
  Future<void> setVolume(AudioLayer layer, int volumePercent);

  /// Stops one layer.
  Future<void> stop(AudioLayer layer);

  /// Stops every layer.
  Future<void> stopAll();

  /// Releases everything. The engine is not used again.
  Future<void> dispose();
}

/// The engine of a build with no working audio output: reports itself
/// unavailable and refuses to play.
final class UnavailableAudioEngine implements FocusAudioEngine {
  const UnavailableAudioEngine([this.reason = 'no audio engine on this build']);

  final String reason;

  @override
  AudioAvailability get availability => AudioUnavailable(reason);

  @override
  Future<void> play(
    AudioLayer layer, {
    required String soundId,
    required Uint8List wav,
    required int volumePercent,
  }) =>
      Future.error(AudioEngineException(reason));

  @override
  Future<void> setVolume(AudioLayer layer, int volumePercent) async {}

  @override
  Future<void> stop(AudioLayer layer) async {}

  @override
  Future<void> stopAll() async {}

  @override
  Future<void> dispose() async {}
}
