/// The speech engine of voice capture (P7-T34).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Tests override [voiceEngineProvider] with `FakeVoiceEngine`. This
/// build has no recognition engine, so the default says, through its
/// capabilities, that nothing can be heard.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/voice/voice_engine.dart';

/// What can hear speech on this device.
final voiceEngineProvider = Provider<VoiceEngine>(
  (ref) => const UnavailableVoiceEngine(),
);
