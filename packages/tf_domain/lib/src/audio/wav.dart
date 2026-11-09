/// A WAV file built in memory (P7-T32): 16-bit PCM, any number of channels.
///
/// Pure Dart and pure functions, so the bytes can be checked in a test without
/// a sound card: the header fields, the interleaving of the channels, the
/// sample values. Nothing is read from or written to disk here.
library;

import 'dart:typed_data';

/// Bytes of a canonical RIFF/WAVE header for 16-bit PCM.
const int wavHeaderBytes = 44;

/// The largest sample value of 16-bit PCM.
const int pcm16Max = 32767;

/// A mono or multi-channel WAV from [channels] (one list of samples per
/// channel, all the same length), 16-bit signed PCM at [sampleRate] Hz.
///
/// Samples outside `-32768..32767` are clamped, never wrapped (a wrapped
/// sample is a loud click). Throws [ArgumentError] for no channels, channels
/// of different lengths or a non-positive rate.
Uint8List encodeWavPcm16({
  required int sampleRate,
  required List<Int16List> channels,
}) {
  if (sampleRate <= 0) {
    throw ArgumentError.value(sampleRate, 'sampleRate', 'must be positive');
  }
  if (channels.isEmpty) {
    throw ArgumentError.value(channels, 'channels', 'needs at least one');
  }
  final frames = channels.first.length;
  for (final c in channels) {
    if (c.length != frames) {
      throw ArgumentError.value(
        channels,
        'channels',
        'all channels need the same number of samples',
      );
    }
  }
  final count = channels.length;
  final dataBytes = frames * count * 2;
  final out = Uint8List(wavHeaderBytes + dataBytes);
  final view = ByteData.sublistView(out);

  void tag(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      out[offset + i] = text.codeUnitAt(i);
    }
  }

  tag(0, 'RIFF');
  view.setUint32(4, 36 + dataBytes, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  view.setUint32(16, 16, Endian.little); // PCM fmt chunk size
  view.setUint16(20, 1, Endian.little); // PCM
  view.setUint16(22, count, Endian.little);
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, sampleRate * count * 2, Endian.little); // byte rate
  view.setUint16(32, count * 2, Endian.little); // block align
  view.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  view.setUint32(40, dataBytes, Endian.little);

  var offset = wavHeaderBytes;
  for (var f = 0; f < frames; f++) {
    for (final c in channels) {
      view.setInt16(offset, c[f].clamp(-32768, pcm16Max), Endian.little);
      offset += 2;
    }
  }
  return out;
}

/// What [decodeWavPcm16] reads back (used by tests and by anything that wants
/// to check a generated loop).
final class DecodedWav {
  const DecodedWav({required this.sampleRate, required this.channels});

  final int sampleRate;

  /// One list of samples per channel.
  final List<Int16List> channels;

  int get frames => channels.isEmpty ? 0 : channels.first.length;
}

/// Reads a file made by [encodeWavPcm16]. Throws [FormatException] for
/// anything that is not 16-bit PCM WAV.
DecodedWav decodeWavPcm16(Uint8List bytes) {
  if (bytes.length < wavHeaderBytes) {
    throw const FormatException('too short for a WAV header');
  }
  final view = ByteData.sublistView(bytes);
  String tag(int offset) => String.fromCharCodes(bytes, offset, offset + 4);
  if (tag(0) != 'RIFF' || tag(8) != 'WAVE' || tag(12) != 'fmt ') {
    throw const FormatException('not a RIFF/WAVE file');
  }
  if (view.getUint16(20, Endian.little) != 1 ||
      view.getUint16(34, Endian.little) != 16) {
    throw const FormatException('only 16-bit PCM is supported');
  }
  if (tag(36) != 'data') throw const FormatException('no data chunk');
  final count = view.getUint16(22, Endian.little);
  final rate = view.getUint32(24, Endian.little);
  final dataBytes = view.getUint32(40, Endian.little);
  if (count == 0 || wavHeaderBytes + dataBytes > bytes.length) {
    throw const FormatException('damaged header');
  }
  final frames = dataBytes ~/ (count * 2);
  final channels = [for (var i = 0; i < count; i++) Int16List(frames)];
  var offset = wavHeaderBytes;
  for (var f = 0; f < frames; f++) {
    for (var c = 0; c < count; c++) {
      channels[c][f] = view.getInt16(offset, Endian.little);
      offset += 2;
    }
  }
  return DecodedWav(sampleRate: rate, channels: channels);
}
