/// A [VoiceEngine] driven by the test: it hears nothing by itself and reports
/// whatever the test emits.
library;

import 'dart:async';

import 'package:tf_domain/tf_domain.dart';

import 'voice_engine.dart';

final class FakeVoiceEngine implements VoiceEngine {
  FakeVoiceEngine({
    this.caps = const VoiceCapabilities(
      available: true,
      engine: 'fake',
      languages: ['en'],
    ),
    this.current = VoicePermission.granted,
    this.onRequest = VoicePermission.granted,
  });

  VoiceCapabilities caps;

  /// What [permission] answers.
  VoicePermission current;

  /// What [requestPermission] answers (and then becomes [current]).
  VoicePermission onRequest;

  /// When set, [requestPermission] waits for this to complete.
  Completer<VoicePermission>? requestGate;

  /// Every call, oldest first: `listen en`, `stop`, `cancel`, `request`,
  /// `settings`.
  final List<String> calls = [];

  /// What [openSettings] answers.
  bool canOpenSettings = true;

  StreamController<VoiceEvent>? _controller;

  /// Whether a listen stream is open.
  bool get listening => _controller != null && !_controller!.isClosed;

  /// Sends [event] to the controller, as the engine would.
  void emit(VoiceEvent event) => _controller?.add(event);

  /// Ends the stream.
  Future<void> finish() async => _controller?.close();

  @override
  Future<VoiceCapabilities> capabilities() async => caps;

  @override
  Future<VoicePermission> permission() async => current;

  @override
  Future<VoicePermission> requestPermission() async {
    calls.add('request');
    final gate = requestGate;
    final answer = gate == null ? onRequest : await gate.future;
    current = answer;
    return answer;
  }

  @override
  Stream<VoiceEvent> listen({String? language}) {
    calls.add('listen ${language ?? 'default'}');
    // Closed by [finish], or when the subscriber cancels.
    // ignore: close_sinks
    final c = _controller = StreamController<VoiceEvent>(
      onCancel: () => calls.add('unsubscribed'),
    );
    return c.stream;
  }

  @override
  Future<void> stopListening() async => calls.add('stop');

  @override
  Future<void> cancel() async => calls.add('cancel');

  @override
  Future<bool> openSettings() async {
    calls.add('settings');
    return canOpenSettings;
  }
}
