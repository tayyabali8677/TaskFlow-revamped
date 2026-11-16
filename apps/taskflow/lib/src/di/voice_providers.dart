/// The speech engine of voice capture (P7-T34) and its model (P15-T10).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Tests override [voiceEngineProvider] with `FakeVoiceEngine` and
/// [voiceModelStoreProvider] with `FakeVoiceModelStore`. The defaults hear
/// nothing and store nothing; `main` installs the real ones on Android
/// (`voice_real.dart`), behind the on switch and the model check.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/voice/voice_engine.dart';
import '../platform/voice/voice_model.dart';
import '../platform/voice/voice_model_store.dart';

/// Device preference: `true` once the person turned voice input on.
const String voiceEnabledKey = 'voice.enabled';

/// Device preference: ISO time the person agreed to the model download.
const String voiceConsentKey = 'voice.consent_at';

/// What can hear speech on this device.
final voiceEngineProvider = Provider<VoiceEngine>(
  (ref) => const UnavailableVoiceEngine(),
);

/// Where the speech model is kept and how it is fetched.
final voiceModelStoreProvider = Provider<VoiceModelStore>(
  (ref) => const NoVoiceModelStore(),
);

/// The model this build offers.
final voiceModelSpecProvider = Provider<VoiceModelSpec>(
  (ref) => englishStreamingModel,
);

/// Whether this build can recognise speech at all on this platform. Off by
/// default (tests, Windows); `main` turns it on for Android.
final voiceSupportedProvider = Provider<bool>((ref) => false);
