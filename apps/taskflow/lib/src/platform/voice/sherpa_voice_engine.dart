/// The real speech engine on Android (ST-12, P15-T10, decision D-13):
/// sherpa-onnx streaming recognition over the microphone, offline.
///
/// The only file that imports `sherpa_onnx` and `record`
/// (`architecture_test.dart`). Audio is read from the microphone as 16 kHz
/// mono PCM into memory, handed to the recogniser and dropped: it is never
/// written to a file and never leaves the device. Only the words are kept,
/// and only in the review field of the capture panel.
///
/// **Not verified on this machine:** loading the native library, the
/// recogniser, the microphone stream and the permission dialog need a phone
/// (OWNER-CHECKLIST, section S2). Headless tests use `FakeVoiceEngine` and
/// drive `GatedVoiceEngine` in front of it.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;
import 'package:tf_domain/tf_domain.dart';

import 'voice_engine.dart';
import 'voice_model.dart';

/// Opens the app's own page in the system settings (MainActivity).
const MethodChannel androidSystemChannel = MethodChannel('taskflow/system');

final class SherpaVoiceEngine implements VoiceEngine {
  SherpaVoiceEngine({required this.modelPath, required this.spec});

  final String modelPath;
  final VoiceModelSpec spec;

  static bool _bindingsReady = false;

  /// Nothing heard for this long: no speech.
  static const Duration _silence = Duration(seconds: 8);

  /// A capture never runs longer than this.
  static const Duration _maxLength = Duration(seconds: 60);

  static const int _rate = 16000;

  final AudioRecorder _recorder = AudioRecorder();
  sherpa.OnlineRecognizer? _recognizer;
  sherpa.OnlineStream? _stream;
  // Closed by _finishWith and cancel.
  // ignore: close_sinks
  StreamController<VoiceEvent>? _out;
  StreamSubscription<Uint8List>? _mic;
  final Stopwatch _clock = Stopwatch();
  String _text = '';

  sherpa.OnlineRecognizer _ensureRecognizer() {
    final existing = _recognizer;
    if (existing != null) return existing;
    if (!_bindingsReady) {
      sherpa.initBindings();
      _bindingsReady = true;
    }
    String path(String name) => '$modelPath/$name';
    return _recognizer = sherpa.OnlineRecognizer(
      sherpa.OnlineRecognizerConfig(
        model: sherpa.OnlineModelConfig(
          transducer: sherpa.OnlineTransducerModelConfig(
            encoder: path(spec.encoder),
            decoder: path(spec.decoder),
            joiner: path(spec.joiner),
          ),
          tokens: path(spec.tokens),
          numThreads: 2,
          debug: false,
        ),
      ),
    );
  }

  @override
  Future<VoiceCapabilities> capabilities() async {
    try {
      _ensureRecognizer();
    } on Object {
      return const VoiceCapabilities(
        reason: VoiceUnavailableReason.noRecognizer,
      );
    }
    return VoiceCapabilities(
      available: true,
      engine: 'sherpa-onnx', // l10n-ignore: an engine name, shown as is
      languages: [spec.language],
    );
  }

  @override
  Future<VoicePermission> permission() async =>
      await _recorder.hasPermission(request: false)
          ? VoicePermission.granted
          : VoicePermission.notAsked;

  @override
  Future<VoicePermission> requestPermission() async =>
      await _recorder.hasPermission()
          ? VoicePermission.granted
          : VoicePermission.denied;

  @override
  Stream<VoiceEvent> listen({String? language}) {
    // Closed by _finish or cancel.
    // ignore: close_sinks
    final out = _out = StreamController<VoiceEvent>(onCancel: cancel);
    unawaited(_start(out));
    return out.stream;
  }

  Future<void> _start(StreamController<VoiceEvent> out) async {
    try {
      final recognizer = _ensureRecognizer();
      _stream?.free();
      _stream = recognizer.createStream();
      _text = '';
      _clock
        ..reset()
        ..start();
      final audio = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _rate,
          numChannels: 1,
        ),
      );
      _mic = audio.listen(
        _onAudio,
        onError: (Object _) => _fail(const VoiceInterruptedEvent()),
        onDone: () {
          if (_out != null) unawaited(stopListening());
        },
      );
    } on Object {
      _fail(const VoiceFailedEvent());
    }
  }

  void _onAudio(Uint8List bytes) {
    final out = _out;
    final stream = _stream;
    final recognizer = _recognizer;
    if (out == null || stream == null || recognizer == null) return;
    final pcm =
        bytes.buffer.asByteData(bytes.offsetInBytes, bytes.lengthInBytes);
    final n = bytes.lengthInBytes ~/ 2;
    final samples = Float32List(n);
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      final s = pcm.getInt16(i * 2, Endian.little) / 32768.0;
      samples[i] = s;
      sum += s * s;
    }
    stream.acceptWaveform(samples: samples, sampleRate: _rate);
    while (recognizer.isReady(stream)) {
      recognizer.decode(stream);
    }
    final text = recognizer.getResult(stream).text.trim();
    final rms = n == 0 ? 0.0 : math.sqrt(sum / n);
    out.add(VoiceLevelEvent((rms * 4).clamp(0.0, 1.0), _clock.elapsed));
    if (text != _text) {
      _text = text;
      out.add(VoicePartialEvent(text));
    }
    if (recognizer.isEndpoint(stream) && _text.isNotEmpty) {
      unawaited(stopListening());
    } else if (_text.isEmpty && _clock.elapsed > _silence) {
      unawaited(_finishWith(const VoiceNoSpeechEvent()));
    } else if (_clock.elapsed > _maxLength) {
      unawaited(stopListening());
    }
  }

  @override
  Future<void> stopListening() async {
    final out = _out;
    if (out == null) return;
    await _stopMic();
    final stream = _stream;
    final recognizer = _recognizer;
    if (stream != null && recognizer != null) {
      out.add(const VoiceProgressEvent(0.5));
      stream.inputFinished();
      while (recognizer.isReady(stream)) {
        recognizer.decode(stream);
      }
      _text = recognizer.getResult(stream).text.trim();
    }
    await _finishWith(
      _text.isEmpty ? const VoiceNoSpeechEvent() : VoiceFinalEvent(_text),
    );
  }

  Future<void> _finishWith(VoiceEvent last) async {
    final out = _out;
    _out = null;
    await _stopMic();
    if (out == null) return;
    out.add(last);
    await out.close();
  }

  void _fail(VoiceEvent event) => unawaited(_finishWith(event));

  Future<void> _stopMic() async {
    _clock.stop();
    await _mic?.cancel();
    _mic = null;
    try {
      if (await _recorder.isRecording()) await _recorder.stop();
    } on Object {
      // Already stopped.
    }
  }

  @override
  Future<void> cancel() async {
    final out = _out;
    _out = null;
    await _stopMic();
    if (out != null && !out.isClosed) await out.close();
  }

  @override
  Future<bool> openSettings() async {
    try {
      return await androidSystemChannel.invokeMethod<bool>('openAppSettings') ??
          false;
    } on Object {
      return false;
    }
  }
}
