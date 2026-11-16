/// The real voice input on Android (P15-T10): the model store under the
/// app's support folder and sherpa-onnx behind the on switch and the model
/// check. Used by `main` only; tests keep the defaults or fakes.
library;

import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../platform/voice/gated_voice_engine.dart';
import '../platform/voice/sherpa_voice_engine.dart';
import '../platform/voice/voice_model_store.dart';
import 'data_providers.dart' show preferenceStoreProvider;
import 'voice_providers.dart';

List<Override> realVoiceOverrides() => [
      voiceSupportedProvider.overrideWithValue(true),
      voiceModelStoreProvider.overrideWithValue(
        IoVoiceModelStore(() async {
          final support = await getApplicationSupportDirectory();
          return Directory(p.join(support.path, 'voice-models'));
        }),
      ),
      voiceEngineProvider.overrideWith(
        (ref) => GatedVoiceEngine(
          enabled: () async {
            try {
              final prefs = await ref.read(preferenceStoreProvider.future);
              return await prefs.get(voiceEnabledKey) == 'true';
            } on Object {
              return false;
            }
          },
          modelPath: () => ref
              .read(voiceModelStoreProvider)
              .installedPath(ref.read(voiceModelSpecProvider)),
          open: (path) => SherpaVoiceEngine(
            modelPath: path,
            spec: ref.read(voiceModelSpecProvider),
          ),
        ),
      ),
    ];
