/// The sound engine of Focus sound (P7-T32).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Tests override [focusAudioEngineProvider] with `FakeAudioEngine`;
/// anywhere the engine cannot work the platform factory hands back an engine
/// that says so, and the screen shows an honest notice instead of a dead
/// button.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/audioplayers_engine.dart';
import '../audio/focus_audio_engine.dart';

/// The engine that plays Focus sound. Closed with the container.
final focusAudioEngineProvider = Provider<FocusAudioEngine>((ref) {
  final engine = createPlatformAudioEngine();
  ref.onDispose(() => unawaited(engine.dispose()));
  return engine;
});
