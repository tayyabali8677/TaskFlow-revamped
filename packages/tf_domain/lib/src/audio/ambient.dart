/// Ambient sounds (P7-T32, S-49), synthesised in memory like the old app's:
/// no sound files, so nothing to license or ship. They are approximations made
/// of filtered noise, slow swells and a few short tones, not recordings: good
/// enough to mask a room, not a replacement for the real thing (decision D-11).
///
/// **Deterministic.** A seeded generator (xorshift32) makes the noise, so the
/// same sound and seed always give the same bytes. That keeps tests exact and
/// means a loop does not change between two plays.
///
/// **Loops that join.** The tail of each loop is cross-faded into its head
/// with an equal-power curve over the continuing noise stream, so the last
/// sample is followed by the first without a step. Hums and swells have a whole
/// number of cycles per loop as well.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'wav.dart';

/// The sounds of the picker, in the order of the design.
enum AmbientSound {
  rain,
  cafe,
  forest,
  brown,
  white,
  ocean;

  static AmbientSound? fromName(String? name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return null;
  }
}

/// The share of full scale the loudest sample of a loop reaches.
const int ambientPeakPermille = 800;

/// xorshift32: small, fast, and the same on every platform.
final class _Rng {
  _Rng(int seed) : _state = (seed & 0xFFFFFFFF) == 0 ? 1 : seed & 0xFFFFFFFF;

  int _state;

  /// 0 (inclusive) to 1 (exclusive).
  double next() {
    var x = _state;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _state = x;
    return x / 4294967296.0;
  }

  /// -1 to 1.
  double signed() => next() * 2 - 1;
}

/// A one-pole low-pass: `a` near 0 is dark and slow, near 1 is almost open.
final class _LowPass {
  _LowPass(this.a);

  final double a;
  double _y = 0;

  double step(double x) => _y += a * (x - _y);
}

/// Mono samples of [sound]: [seconds] (a whole number) at [sampleRate] Hz.
Int16List ambientSamples(
  AmbientSound sound, {
  int sampleRate = 22050,
  int seconds = 6,
  int seed = 1,
}) {
  if (sampleRate <= 0 || seconds <= 0) {
    throw ArgumentError('sampleRate and seconds must be positive');
  }
  final n = sampleRate * seconds;
  final fade = sampleRate ~/ 2;
  final raw = _render(sound, n + fade, sampleRate, seconds, _Rng(seed));

  // Cross-fade the continuing stream (raw[n..n+fade)) into the head.
  final loop = Float64List(n);
  for (var i = 0; i < n; i++) {
    loop[i] = raw[i];
  }
  for (var i = 0; i < fade; i++) {
    final t = (i + 0.5) / fade;
    loop[i] = raw[i] * math.sin(t * math.pi / 2) +
        raw[n + i] * math.cos(t * math.pi / 2);
  }

  var peak = 0.0;
  for (final v in loop) {
    final a = v.abs();
    if (a > peak) peak = a;
  }
  final gain = peak == 0 ? 0.0 : pcm16Max * ambientPeakPermille / 1000 / peak;
  final out = Int16List(n);
  for (var i = 0; i < n; i++) {
    out[i] = (loop[i] * gain).round();
  }
  return out;
}

/// The loop for [sound] as a mono WAV.
Uint8List ambientLoopWav(
  AmbientSound sound, {
  int sampleRate = 22050,
  int seconds = 6,
  int seed = 1,
}) =>
    encodeWavPcm16(
      sampleRate: sampleRate,
      channels: [
        ambientSamples(
          sound,
          sampleRate: sampleRate,
          seconds: seconds,
          seed: seed,
        ),
      ],
    );

Float64List _render(
  AmbientSound sound,
  int length,
  int rate,
  int seconds,
  _Rng rng,
) =>
    switch (sound) {
      AmbientSound.white => _white(length, rng),
      AmbientSound.brown => _brown(length, rng),
      AmbientSound.rain => _rain(length, rng),
      AmbientSound.cafe => _cafe(length, rate, seconds, rng),
      AmbientSound.forest => _forest(length, rate, seconds, rng),
      AmbientSound.ocean => _ocean(length, rate, seconds, rng),
    };

Float64List _white(int length, _Rng rng) {
  final out = Float64List(length);
  for (var i = 0; i < length; i++) {
    out[i] = rng.signed() * 0.5;
  }
  return out;
}

/// The old app's brown noise: a leaky integral of white noise.
Float64List _brown(int length, _Rng rng) {
  final out = Float64List(length);
  var last = 0.0;
  for (var i = 0; i < length; i++) {
    last = (last + 0.02 * rng.signed()) / 1.02;
    out[i] = last * 3.5;
  }
  return out;
}

/// Hiss between a few hundred Hz and a few kHz, with the odd drop.
Float64List _rain(int length, _Rng rng) {
  final out = Float64List(length);
  final slow = _LowPass(0.04);
  final soft = _LowPass(0.45);
  var drop = 0.0;
  for (var i = 0; i < length; i++) {
    final w = rng.signed();
    final band = soft.step(w - slow.step(w));
    if (rng.next() < 0.0015) drop = 0.9 * (0.5 + rng.next());
    out[i] = band * 0.8 + drop * rng.signed() * 0.5;
    drop *= 0.992;
  }
  return out;
}

/// Low murmur, a faint 60 Hz hum and a slow swell of voices.
Float64List _cafe(int length, int rate, int seconds, _Rng rng) {
  final out = Float64List(length);
  final low = _LowPass(0.03);
  final slow = _LowPass(0.02);
  final voice = _LowPass(0.18);
  var last = 0.0;
  for (var i = 0; i < length; i++) {
    final t = i / rate;
    last = (last + 0.02 * rng.signed()) / 1.02;
    final room = low.step(last * 3.5);
    final w = rng.signed();
    final murmur = voice.step(w - slow.step(w));
    // Whole cycles per loop: 3 and 5 swells, 60 Hz hum.
    final swell = 0.55 +
        0.25 * math.sin(2 * math.pi * 3 * t / seconds) +
        0.2 * math.sin(2 * math.pi * 5 * t / seconds + 1.3);
    final hum = 0.06 * math.sin(2 * math.pi * 60 * t);
    out[i] = room * 0.7 + murmur * swell * 0.9 + hum;
  }
  return out;
}

/// Wind in leaves, and a handful of short bird-like chirps.
Float64List _forest(int length, int rate, int seconds, _Rng rng) {
  final out = Float64List(length);
  final wind = _LowPass(0.025);
  final leaves = _LowPass(0.3);
  final slow = _LowPass(0.03);
  for (var i = 0; i < length; i++) {
    final t = i / rate;
    final w = rng.signed();
    final gust = 0.55 + 0.45 * math.sin(2 * math.pi * 2 * t / seconds);
    out[i] = wind.step(w) * 3.0 * gust + leaves.step(w - slow.step(w)) * 0.35;
  }
  // Chirps: sines that glide up, each with a smooth envelope. Placed well
  // inside the loop so none straddles the join.
  final chirps = 2 * seconds;
  final span = (rate * 0.14).round();
  for (var c = 0; c < chirps; c++) {
    final start =
        ((c + 0.3 + 0.4 * rng.next()) * (length - span - rate) / chirps)
                .floor() +
            rate ~/ 10;
    final base = 2400 + (rng.next() * 1200);
    final glide = 600 + rng.next() * 900;
    for (var i = 0; i < span; i++) {
      final u = i / span;
      final env = math.sin(math.pi * u);
      final hz = base + glide * u;
      out[start + i] +=
          0.22 * env * env * math.sin(2 * math.pi * hz * i / rate);
    }
  }
  return out;
}

/// Surf: dark noise that swells and falls once per loop, with foam on the crest.
Float64List _ocean(int length, int rate, int seconds, _Rng rng) {
  final out = Float64List(length);
  final deep = _LowPass(0.05);
  final foam = _LowPass(0.35);
  final slow = _LowPass(0.04);
  var last = 0.0;
  for (var i = 0; i < length; i++) {
    final t = i / rate;
    final swell = math.pow(0.5 + 0.5 * math.sin(2 * math.pi * t / seconds), 2);
    last = (last + 0.02 * rng.signed()) / 1.02;
    final w = rng.signed();
    out[i] = deep.step(last * 3.5) * (0.25 + 0.75 * swell) +
        foam.step(w - slow.step(w)) * 0.5 * swell * swell;
  }
  return out;
}
