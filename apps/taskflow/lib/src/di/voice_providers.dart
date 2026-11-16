/// The speech engine of voice capture (P7-T34) and its model (P15-T10).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Tests override [voiceEngineProvider] with `FakeVoiceEngine` and
/// [voiceModelStoreProvider] with `FakeVoiceModelStore`. The defaults hear
/// nothing and store nothing; `main` installs the real ones on Android
/// (`voice_real.dart`), behind the on switch and the model check.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data_providers.dart' show preferenceStoreProvider;
import 'locale_providers.dart' show activeLocaleProvider;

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

/// Device preference: the id of the speech model chosen by hand (P16-K7);
/// absent means "the app's language".
const String voiceModelChoiceKey = 'voice.model';

/// The model chosen by hand, or null for the app's language. A stored id
/// that is not in the catalogue (a later build's) reads as null.
class VoiceModelChoice extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    try {
      final prefs = await ref.watch(preferenceStoreProvider.future);
      return voiceModelById(await prefs.get(voiceModelChoiceKey))?.id;
    } on Object {
      return null;
    }
  }

  /// Stores [id] (null: follow the app's language). Rethrows a failed
  /// write after putting the old value back.
  Future<void> choose(String? id) async {
    final before = state;
    state = AsyncData(id);
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      if (id == null) {
        await prefs.remove(voiceModelChoiceKey);
      } else {
        await prefs.set(voiceModelChoiceKey, id);
      }
    } catch (_) {
      state = before;
      rethrow;
    }
  }
}

final voiceModelChoiceProvider =
    AsyncNotifierProvider<VoiceModelChoice, String?>(VoiceModelChoice.new);

/// The model for the app's language, or null when that language has none
/// (Urdu).
final voiceAppLanguageModelProvider = Provider<VoiceModelSpec?>(
  (ref) => voiceModelForLanguage(ref.watch(activeLocaleProvider).languageCode),
);

/// The model voice input uses: the one chosen by hand, else the app
/// language's, else English (said on the voice settings page).
final voiceModelSpecProvider = Provider<VoiceModelSpec>((ref) {
  final chosen = voiceModelById(ref.watch(voiceModelChoiceProvider).value);
  return chosen ??
      ref.watch(voiceAppLanguageModelProvider) ??
      englishStreamingModel;
});

/// Whether this build can recognise speech at all on this platform. Off by
/// default (tests, Windows); `main` turns it on for Android.
final voiceSupportedProvider = Provider<bool>((ref) => false);
