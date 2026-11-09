/// The real [FocusAudioEngine], over `audioplayers` 6.8.1 (P7-T32).
///
/// The only file that imports the plugin (`architecture_test.dart`). Each layer
/// is one `AudioPlayer` set to loop. The generated WAV is written once to the
/// temporary folder and played as a device file: that works the same on
/// Android and Windows, where in-memory sources have platform caveats.
///
/// **What is and is not proven.** The plugin federates real Android and
/// Windows implementations and resolves cleanly, and this file compiles and is
/// analysed. Actual sound, volume, looping without a gap, ducking, audio focus
/// and playing on in the background are device checks (`OWNER-CHECKLIST.md`);
/// a headless run cannot hear anything.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'focus_audio_engine.dart';

/// The engine for this platform: the real one on Android and Windows, the
/// unavailable one anywhere else (the app ships on those two only).
FocusAudioEngine createPlatformAudioEngine() {
  if (Platform.isAndroid || Platform.isWindows) {
    return AudioplayersEngine();
  }
  return const UnavailableAudioEngine('audio is built for Android and Windows');
}

final class AudioplayersEngine implements FocusAudioEngine {
  AudioplayersEngine({Future<Directory> Function()? tempDir})
      : _tempDir = tempDir ?? getTemporaryDirectory;

  final Future<Directory> Function() _tempDir;
  final Map<AudioLayer, AudioPlayer> _players = {};

  @override
  AudioAvailability get availability => const AudioAvailable();

  Future<String> _fileFor(String soundId, Uint8List wav) async {
    final dir = await _tempDir();
    final file = File(p.join(dir.path, 'taskflow_focus_$soundId.wav'));
    // Rewrite when the size differs (a changed generator); the bytes of one
    // sound never change otherwise.
    if (!await file.exists() || await file.length() != wav.length) {
      await file.writeAsBytes(wav, flush: true);
    }
    return file.path;
  }

  @override
  Future<void> play(
    AudioLayer layer, {
    required String soundId,
    required Uint8List wav,
    required int volumePercent,
  }) async {
    try {
      final path = await _fileFor(soundId, wav);
      final player = _players.putIfAbsent(layer, AudioPlayer.new);
      await player.stop();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(volumePercent.clamp(0, 100) / 100);
      await player.play(DeviceFileSource(path));
    } on Object catch (error) {
      throw AudioEngineException('$error');
    }
  }

  @override
  Future<void> setVolume(AudioLayer layer, int volumePercent) async {
    final player = _players[layer];
    if (player == null) return;
    try {
      await player.setVolume(volumePercent.clamp(0, 100) / 100);
    } on Object catch (error) {
      throw AudioEngineException('$error');
    }
  }

  @override
  Future<void> stop(AudioLayer layer) async {
    final player = _players[layer];
    if (player == null) return;
    try {
      await player.stop();
    } on Object catch (error) {
      throw AudioEngineException('$error');
    }
  }

  @override
  Future<void> stopAll() async {
    Object? first;
    for (final layer in AudioLayer.values) {
      try {
        await stop(layer);
      } on Object catch (error) {
        first ??= error;
      }
    }
    if (first != null) throw AudioEngineException('$first');
  }

  @override
  Future<void> dispose() async {
    final players = _players.values.toList();
    _players.clear();
    for (final player in players) {
      try {
        await player.dispose();
      } on Object {
        // Releasing on the way out: nothing useful to do with a failure.
      }
    }
  }
}
