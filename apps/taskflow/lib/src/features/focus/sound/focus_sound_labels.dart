/// The words of Focus sound that depend on a value.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../../l10n/l10n.dart';

String ambientName(AppLocalizations l10n, AmbientSound s) => switch (s) {
      AmbientSound.rain => l10n.fsoundRain,
      AmbientSound.cafe => l10n.fsoundCafe,
      AmbientSound.forest => l10n.fsoundForest,
      AmbientSound.brown => l10n.fsoundBrown,
      AmbientSound.white => l10n.fsoundWhite,
      AmbientSound.ocean => l10n.fsoundOcean,
    };

String presetName(AppLocalizations l10n, BinauralPreset p) => switch (p) {
      BinauralPreset.deepFocus => l10n.fsoundPresetDeepFocus,
      BinauralPreset.flowState => l10n.fsoundPresetFlowState,
      BinauralPreset.calmFocus => l10n.fsoundPresetCalmFocus,
      BinauralPreset.deepRelax => l10n.fsoundPresetDeepRelax,
      BinauralPreset.deepSleep => l10n.fsoundPresetDeepSleep,
    };

String presetNote(AppLocalizations l10n, BinauralPreset p) => switch (p) {
      BinauralPreset.deepFocus => l10n.fsoundNoteDeepFocus,
      BinauralPreset.flowState => l10n.fsoundNoteFlowState,
      BinauralPreset.calmFocus => l10n.fsoundNoteCalmFocus,
      BinauralPreset.deepRelax => l10n.fsoundNoteDeepRelax,
      BinauralPreset.deepSleep => l10n.fsoundNoteDeepSleep,
    };

/// "Rain", "Deep Focus" or "Rain and Deep Focus"; [AppLocalizations.fsoundNothing]
/// when neither is selected.
String selectionSummary(
  AppLocalizations l10n,
  AmbientSound? ambient,
  BinauralPreset? binaural,
) {
  if (ambient != null && binaural != null) {
    return l10n.fsoundMix(
      ambientName(l10n, ambient),
      presetName(l10n, binaural),
    );
  }
  if (ambient != null) return ambientName(l10n, ambient);
  if (binaural != null) return presetName(l10n, binaural);
  return l10n.fsoundNothing;
}

/// `65` seconds as `1:05`.
String clock(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
