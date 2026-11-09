/// Binaural beats (P7-T32, S-49): a different pure tone in each ear. The brain
/// is said to follow the difference between the two; that claim is not a
/// medical one and the app says so. What this file guarantees is the sound
/// itself: two exact sine tones, one per stereo channel, as a loop that joins
/// without a click.
///
/// **Exact loops.** Both tones have a whole number of Hz and the loop is a
/// whole number of seconds, so every cycle starts at the same phase and the
/// last sample is followed by the first without a jump. The phase of a sample
/// is taken from an integer remainder, never an accumulating float, so the
/// thousandth repeat is bit-identical to the first.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'wav.dart';

/// The five presets of the old app (`BinauralBeats.tsx`): a 200 Hz base tone in
/// the left ear and the base plus the beat in the right.
enum BinauralPreset {
  /// Beta, 14 Hz: active thinking.
  deepFocus(baseHz: 200, beatHz: 14),

  /// Gamma, 40 Hz: peak performance.
  flowState(baseHz: 200, beatHz: 40),

  /// Alpha, 8 Hz: relaxed focus.
  calmFocus(baseHz: 200, beatHz: 8),

  /// Theta, 5 Hz: meditation.
  deepRelax(baseHz: 200, beatHz: 5),

  /// Delta, 2 Hz: sleep.
  deepSleep(baseHz: 200, beatHz: 2);

  const BinauralPreset({required this.baseHz, required this.beatHz});

  /// The left ear's tone.
  final int baseHz;

  /// The difference between the ears.
  final int beatHz;

  /// The right ear's tone.
  int get rightHz => baseHz + beatHz;

  static BinauralPreset? fromName(String? name) {
    for (final p in values) {
      if (p.name == name) return p;
    }
    return null;
  }
}

/// Default loudness of a generated tone, as a share of full scale. The player
/// applies the listener's volume on top, so this only has to leave headroom.
const int defaultToneAmplitudePermille = 700;

/// [seconds] of a sine at [hz] (a whole number), as 16-bit samples.
///
/// With whole [hz] and whole [seconds] the result is a whole number of cycles.
Int16List sineSamples({
  required int hz,
  required int sampleRate,
  int seconds = 1,
  int amplitudePermille = defaultToneAmplitudePermille,
}) {
  if (hz <= 0 || sampleRate <= 0 || seconds <= 0) {
    throw ArgumentError('hz, sampleRate and seconds must be positive');
  }
  if (amplitudePermille < 0 || amplitudePermille > 1000) {
    throw ArgumentError.value(
      amplitudePermille,
      'amplitudePermille',
      'must be 0..1000',
    );
  }
  final frames = sampleRate * seconds;
  final peak = pcm16Max * amplitudePermille / 1000;
  final out = Int16List(frames);
  for (var n = 0; n < frames; n++) {
    // The phase is an exact fraction of a cycle: (hz * n) mod sampleRate over
    // sampleRate. No float error builds up over a long loop.
    final phase = (hz * n) % sampleRate;
    out[n] = (peak * math.sin(2 * math.pi * phase / sampleRate)).round();
  }
  return out;
}

/// The loop for [preset]: stereo, the base tone on the left, the base plus the
/// beat on the right, [seconds] long (a whole number, default 1).
Uint8List binauralLoopWav(
  BinauralPreset preset, {
  int sampleRate = 44100,
  int seconds = 1,
  int amplitudePermille = defaultToneAmplitudePermille,
}) =>
    encodeWavPcm16(
      sampleRate: sampleRate,
      channels: [
        sineSamples(
          hz: preset.baseHz,
          sampleRate: sampleRate,
          seconds: seconds,
          amplitudePermille: amplitudePermille,
        ),
        sineSamples(
          hz: preset.rightHz,
          sampleRate: sampleRate,
          seconds: seconds,
          amplitudePermille: amplitudePermille,
        ),
      ],
    );
