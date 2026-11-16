/// Voice input's on switch and model check in front of the real engine
/// (ST-12, P15-T10).
///
/// Voice input is off until the person turns it on, and does nothing
/// without its downloaded model. This wrapper answers both before the real
/// engine is even made: while off it says `switchedOff`, without the model
/// `noModel`, and in both cases it never touches the microphone, so the
/// permission is asked for only when someone presses Speak with everything
/// in place. Pure Dart: tests drive it with a fake inner engine.
library;

import 'package:tf_domain/tf_domain.dart';

import 'voice_engine.dart';

final class GatedVoiceEngine implements VoiceEngine {
  GatedVoiceEngine({
    required this.enabled,
    required this.modelPath,
    required this.open,
  });

  /// Whether the person turned voice input on.
  final Future<bool> Function() enabled;

  /// The installed model's folder, or null.
  final Future<String?> Function() modelPath;

  /// Makes the real engine for a model folder.
  final VoiceEngine Function(String modelPath) open;

  VoiceEngine? _inner;
  String? _innerPath;

  /// The real engine when voice is on and the model is installed; else the
  /// reason it is not.
  Future<(VoiceEngine?, VoiceUnavailableReason?)> _ready() async {
    if (!await enabled()) return (null, VoiceUnavailableReason.switchedOff);
    final path = await modelPath();
    if (path == null) return (null, VoiceUnavailableReason.noModel);
    if (_inner == null || _innerPath != path) {
      await _inner?.cancel();
      _inner = open(path);
      _innerPath = path;
    }
    return (_inner, null);
  }

  @override
  Future<VoiceCapabilities> capabilities() async {
    final (engine, reason) = await _ready();
    if (engine == null) return VoiceCapabilities(reason: reason!);
    return engine.capabilities();
  }

  @override
  Future<VoicePermission> permission() async {
    final (engine, _) = await _ready();
    return engine == null ? VoicePermission.notAsked : engine.permission();
  }

  @override
  Future<VoicePermission> requestPermission() async {
    final (engine, _) = await _ready();
    return engine == null ? VoicePermission.denied : engine.requestPermission();
  }

  @override
  Stream<VoiceEvent> listen({String? language}) =>
      _inner?.listen(language: language) ?? const Stream.empty();

  @override
  Future<void> stopListening() async => _inner?.stopListening();

  @override
  Future<void> cancel() async => _inner?.cancel();

  @override
  Future<bool> openSettings() async => _inner?.openSettings() ?? false;
}
