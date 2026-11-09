// Focus sound made in memory (P7-T32): the WAV container, binaural tones and
// the ambient loops. Everything here is checked on the bytes, with no sound
// card: header fields, channel interleaving, the frequency of each ear by
// counting zero crossings, the join of a loop, determinism and level.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

/// Rising zero crossings per second of the loop [samples] at [rate], counting
/// the one at the join: the frequency of a clean sine.
double hertzOf(Int16List samples, int rate) {
  var crossings = 0;
  for (var i = 0; i < samples.length; i++) {
    final before = samples[(i - 1) % samples.length];
    if (before < 0 && samples[i] >= 0) crossings++;
  }
  return crossings * rate / samples.length;
}

double rms(Int16List s) {
  var sum = 0.0;
  for (final v in s) {
    sum += v * v;
  }
  return math.sqrt(sum / s.length);
}

/// Correlation of each sample with the next: near 1 for dark (low frequency)
/// sound, near 0 for white noise.
double lag1(Int16List s) {
  var num = 0.0;
  var den = 0.0;
  for (var i = 1; i < s.length; i++) {
    num += s[i - 1] * s[i];
    den += s[i] * s[i];
  }
  return num / den;
}

int maxStep(Int16List s) {
  var worst = 0;
  for (var i = 1; i < s.length; i++) {
    final d = (s[i] - s[i - 1]).abs();
    if (d > worst) worst = d;
  }
  return worst;
}

void main() {
  group('WAV container', () {
    test('a stereo file has the canonical 44 byte header', () {
      final left = Int16List.fromList([1, 2, 3]);
      final right = Int16List.fromList([-1, -2, -3]);
      final bytes = encodeWavPcm16(sampleRate: 8000, channels: [left, right]);
      expect(bytes.length, 44 + 3 * 2 * 2);
      final v = ByteData.sublistView(bytes);
      String tag(int o) => String.fromCharCodes(bytes, o, o + 4);
      expect(tag(0), 'RIFF');
      expect(v.getUint32(4, Endian.little), bytes.length - 8);
      expect(tag(8), 'WAVE');
      expect(tag(12), 'fmt ');
      expect(v.getUint32(16, Endian.little), 16);
      expect(v.getUint16(20, Endian.little), 1, reason: 'PCM');
      expect(v.getUint16(22, Endian.little), 2, reason: 'channels');
      expect(v.getUint32(24, Endian.little), 8000);
      expect(v.getUint32(28, Endian.little), 8000 * 2 * 2, reason: 'byte rate');
      expect(v.getUint16(32, Endian.little), 4, reason: 'block align');
      expect(v.getUint16(34, Endian.little), 16, reason: 'bits');
      expect(tag(36), 'data');
      expect(v.getUint32(40, Endian.little), 12);
    });

    test('channels are interleaved left then right', () {
      final bytes = encodeWavPcm16(sampleRate: 8000, channels: [
        Int16List.fromList([10, 20]),
        Int16List.fromList([-10, -20]),
      ]);
      final v = ByteData.sublistView(bytes);
      expect(
        [for (var i = 0; i < 4; i++) v.getInt16(44 + i * 2, Endian.little)],
        [10, -10, 20, -20],
      );
    });

    test('a mono file has one channel and half the block align', () {
      final bytes = encodeWavPcm16(
        sampleRate: 22050,
        channels: [Int16List(5)],
      );
      final v = ByteData.sublistView(bytes);
      expect(v.getUint16(22, Endian.little), 1);
      expect(v.getUint16(32, Endian.little), 2);
      expect(bytes.length, 44 + 10);
    });

    test('decoding gives back exactly what was encoded', () {
      final a = Int16List.fromList([0, 1, -1, 32767, -32768, 1234]);
      final b = Int16List.fromList([5, -5, 7, -7, 9, -9]);
      final decoded =
          decodeWavPcm16(encodeWavPcm16(sampleRate: 44100, channels: [a, b]));
      expect(decoded.sampleRate, 44100);
      expect(decoded.frames, 6);
      expect(decoded.channels[0], a);
      expect(decoded.channels[1], b);
    });

    test('an empty file is valid and has no frames', () {
      final bytes = encodeWavPcm16(sampleRate: 8000, channels: [Int16List(0)]);
      expect(bytes.length, 44);
      expect(decodeWavPcm16(bytes).frames, 0);
    });

    test('bad input is refused', () {
      expect(() => encodeWavPcm16(sampleRate: 0, channels: [Int16List(1)]),
          throwsArgumentError);
      expect(() => encodeWavPcm16(sampleRate: 8000, channels: []),
          throwsArgumentError);
      expect(
          () => encodeWavPcm16(
              sampleRate: 8000, channels: [Int16List(2), Int16List(3)]),
          throwsArgumentError);
    });

    test('decoding refuses what is not 16-bit PCM WAV', () {
      expect(() => decodeWavPcm16(Uint8List(10)), throwsFormatException);
      final bad = Uint8List(60);
      expect(() => decodeWavPcm16(bad), throwsFormatException);
      final good = encodeWavPcm16(sampleRate: 8000, channels: [Int16List(4)]);
      final truncated = Uint8List.sublistView(good, 0, 46);
      expect(() => decodeWavPcm16(truncated), throwsFormatException);
    });
  });

  group('binaural tones', () {
    test('the five old presets: a 200 Hz base and these beats', () {
      expect({
        for (final p in BinauralPreset.values) p.name: p.beatHz
      }, {
        'deepFocus': 14,
        'flowState': 40,
        'calmFocus': 8,
        'deepRelax': 5,
        'deepSleep': 2,
      });
      expect(BinauralPreset.values.every((p) => p.baseHz == 200), isTrue);
      expect(BinauralPreset.deepFocus.rightHz, 214);
      expect(BinauralPreset.fromName('deepRelax'), BinauralPreset.deepRelax);
      expect(BinauralPreset.fromName('nope'), isNull);
      expect(BinauralPreset.fromName(null), isNull);
    });

    for (final preset in BinauralPreset.values) {
      test('${preset.name}: each ear plays its own exact frequency', () {
        final wav = decodeWavPcm16(binauralLoopWav(preset));
        expect(wav.channels, hasLength(2), reason: 'stereo');
        expect(wav.sampleRate, 44100);
        expect(wav.frames, 44100);
        expect(hertzOf(wav.channels[0], wav.sampleRate), preset.baseHz);
        expect(hertzOf(wav.channels[1], wav.sampleRate), preset.rightHz);
        // The difference of the ears is the beat.
        expect(
          hertzOf(wav.channels[1], wav.sampleRate) -
              hertzOf(wav.channels[0], wav.sampleRate),
          preset.beatHz,
        );
      });

      test('${preset.name}: the loop joins without a step', () {
        final wav = decodeWavPcm16(binauralLoopWav(preset, seconds: 2));
        for (final ch in wav.channels) {
          // The step from the last sample back to the first is no bigger than
          // the biggest step inside the loop.
          final seam = (ch.first - ch.last).abs();
          expect(seam, lessThanOrEqualTo(maxStep(ch)),
              reason: 'seam $seam vs ${maxStep(ch)}');
          // A whole number of cycles: the second second repeats the first.
          final half = ch.length ~/ 2;
          for (var i = 0; i < half; i += 997) {
            expect(ch[i], ch[i + half]);
          }
        }
      });
    }

    test('the two ears differ, and begin in phase', () {
      final wav = decodeWavPcm16(binauralLoopWav(BinauralPreset.deepFocus));
      expect(wav.channels[0], isNot(wav.channels[1]));
      expect(wav.channels[0].first, 0);
      expect(wav.channels[1].first, 0);
    });

    test('the level is the amplitude asked for and never clips', () {
      for (final permille in [0, 100, 700, 1000]) {
        final ch = decodeWavPcm16(binauralLoopWav(
          BinauralPreset.calmFocus,
          amplitudePermille: permille,
        )).channels.first;
        final peak = ch.map((v) => v.abs()).reduce(math.max);
        expect(peak, closeTo(32767 * permille / 1000, 2));
        expect(peak, lessThanOrEqualTo(32767));
      }
      final tone = sineSamples(hz: 200, sampleRate: 44100);
      expect(rms(tone), closeTo(32767 * 0.7 / math.sqrt2, 40));
    });

    test('the same preset gives the same bytes every time', () {
      expect(binauralLoopWav(BinauralPreset.flowState),
          binauralLoopWav(BinauralPreset.flowState));
    });

    test('a long loop is as exact at the end as at the start', () {
      final s = sineSamples(hz: 214, sampleRate: 44100, seconds: 20);
      expect(s.length, 44100 * 20);
      for (var i = 0; i < 44100; i += 1013) {
        expect(s[i], s[i + 44100 * 19], reason: 'sample $i');
      }
    });

    test('bad input is refused', () {
      expect(() => sineSamples(hz: 0, sampleRate: 44100), throwsArgumentError);
      expect(() => sineSamples(hz: 200, sampleRate: 0), throwsArgumentError);
      expect(() => sineSamples(hz: 200, sampleRate: 44100, seconds: 0),
          throwsArgumentError);
      expect(
          () =>
              sineSamples(hz: 200, sampleRate: 44100, amplitudePermille: 1001),
          throwsArgumentError);
    });
  });

  group('ambient loops', () {
    // Short loops keep the test quick; the structure is the same.
    Int16List loop(AmbientSound s, {int seed = 1}) => ambientSamples(
          s,
          sampleRate: 8000,
          seconds: 4,
          seed: seed,
        );

    test('the picker order and names', () {
      expect(AmbientSound.values.map((s) => s.name), [
        'rain',
        'cafe',
        'forest',
        'brown',
        'white',
        'ocean',
      ]);
      expect(AmbientSound.fromName('ocean'), AmbientSound.ocean);
      expect(AmbientSound.fromName('x'), isNull);
    });

    for (final sound in AmbientSound.values) {
      test('${sound.name}: mono, the right length, loud but not clipping', () {
        final wav = decodeWavPcm16(
          ambientLoopWav(sound, sampleRate: 8000, seconds: 4),
        );
        expect(wav.channels, hasLength(1));
        expect(wav.sampleRate, 8000);
        expect(wav.frames, 32000);
        final peak = wav.channels.single.map((v) => v.abs()).reduce(math.max);
        expect(peak, closeTo(32767 * ambientPeakPermille / 1000, 2));
        expect(rms(wav.channels.single), greaterThan(500),
            reason: 'it is audible');
      });

      test(
          '${sound.name}: the same seed gives the same bytes, another does not',
          () {
        expect(ambientLoopWav(sound, sampleRate: 8000, seconds: 2),
            ambientLoopWav(sound, sampleRate: 8000, seconds: 2));
        expect(
          ambientLoopWav(sound, sampleRate: 8000, seconds: 2, seed: 7),
          isNot(ambientLoopWav(sound, sampleRate: 8000, seconds: 2)),
        );
      });

      test('${sound.name}: the loop joins without a step', () {
        final s = loop(sound);
        final seam = (s.first - s.last).abs();
        // Compared with the roughest step in the middle of the loop: a hard
        // cut would be a jump of the order of the full range.
        final inner = maxStep(Int16List.sublistView(s, 4000, 28000));
        expect(seam, lessThanOrEqualTo(inner),
            reason: 'seam $seam, loudest inner step $inner');
      });

      test('${sound.name}: no long silence, no DC drift', () {
        final s = loop(sound);
        var sum = 0;
        for (final v in s) {
          sum += v;
        }
        expect((sum / s.length).abs(), lessThan(32767 * 0.15),
            reason: 'mean is near zero');
        // Each second has sound in it.
        for (var sec = 0; sec < 4; sec++) {
          expect(
            rms(Int16List.sublistView(s, sec * 8000, (sec + 1) * 8000)),
            greaterThan(100),
            reason: 'second $sec',
          );
        }
      });
    }

    test('brown noise is darker than white: neighbours are alike', () {
      final white = lag1(loop(AmbientSound.white));
      final brown = lag1(loop(AmbientSound.brown));
      expect(white.abs(), lessThan(0.1));
      expect(brown, greaterThan(0.9));
    });

    test('white noise is flat: both halves are equally loud', () {
      final s = loop(AmbientSound.white);
      final a = rms(Int16List.sublistView(s, 0, 16000));
      final b = rms(Int16List.sublistView(s, 16000));
      expect((a - b).abs() / a, lessThan(0.1));
    });

    test('rain is brighter than the ocean', () {
      expect(lag1(loop(AmbientSound.rain)),
          lessThan(lag1(loop(AmbientSound.ocean))));
    });

    test('the ocean swells: the loudest second is well above the quietest', () {
      final s = loop(AmbientSound.ocean);
      final levels = [
        for (var i = 0; i < 4; i++)
          rms(Int16List.sublistView(s, i * 8000, (i + 1) * 8000)),
      ];
      final quiet = levels.reduce(math.min);
      final loud = levels.reduce(math.max);
      expect(loud / quiet, greaterThan(1.3));
    });

    test('the forest has chirps: short bursts above the wind', () {
      final s = loop(AmbientSound.forest);
      // Count windows of 10 ms whose level is far above the median window.
      final windows = <double>[];
      for (var i = 0; i + 80 <= s.length; i += 80) {
        windows.add(rms(Int16List.sublistView(s, i, i + 80)));
      }
      final sorted = [...windows]..sort();
      final median = sorted[sorted.length ~/ 2];
      expect(sorted.last, greaterThan(median * 1.5));
    });

    test('bad input is refused', () {
      expect(() => ambientSamples(AmbientSound.rain, sampleRate: 0),
          throwsArgumentError);
      expect(() => ambientSamples(AmbientSound.rain, seconds: 0),
          throwsArgumentError);
    });

    test('a zero seed still works (it is mapped to a nonzero state)', () {
      final a = ambientSamples(AmbientSound.white,
          sampleRate: 1000, seconds: 2, seed: 0);
      expect(rms(a), greaterThan(100));
    });
  });
}
