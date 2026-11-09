/// A [FocusAudioEngine] that records what it was asked and plays nothing, for
/// tests (and the only engine a headless run can have).
library;

import 'dart:typed_data';

import 'focus_audio_engine.dart';

/// What one layer is doing in the fake.
final class FakeLayer {
  FakeLayer({
    required this.soundId,
    required this.wav,
    required this.volumePercent,
  });

  final String soundId;
  final Uint8List wav;
  int volumePercent;
}

final class FakeAudioEngine implements FocusAudioEngine {
  FakeAudioEngine({AudioAvailability? availability})
      : availability = availability ?? const AudioAvailable();

  @override
  AudioAvailability availability;

  /// The layers that are playing now.
  final Map<AudioLayer, FakeLayer> playing = {};

  /// Every call, oldest first: `play ambient rain`, `volume binaural 40`,
  /// `stop ambient`, `stopAll`.
  final List<String> calls = [];

  /// When set, the next `play` of this layer throws once and clears itself.
  final Set<AudioLayer> failNext = {};

  /// When true every `play` throws.
  bool failAlways = false;

  bool disposed = false;

  @override
  Future<void> play(
    AudioLayer layer, {
    required String soundId,
    required Uint8List wav,
    required int volumePercent,
  }) async {
    calls.add('play ${layer.name} $soundId');
    if (failAlways || failNext.remove(layer)) {
      throw const AudioEngineException('the fake was told to fail');
    }
    playing[layer] = FakeLayer(
      soundId: soundId,
      wav: wav,
      volumePercent: volumePercent,
    );
  }

  @override
  Future<void> setVolume(AudioLayer layer, int volumePercent) async {
    calls.add('volume ${layer.name} $volumePercent');
    playing[layer]?.volumePercent = volumePercent;
  }

  @override
  Future<void> stop(AudioLayer layer) async {
    calls.add('stop ${layer.name}');
    playing.remove(layer);
  }

  @override
  Future<void> stopAll() async {
    calls.add('stopAll');
    playing.clear();
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    playing.clear();
  }
}
