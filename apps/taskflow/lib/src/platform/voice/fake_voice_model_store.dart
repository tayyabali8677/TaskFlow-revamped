/// A [VoiceModelStore] driven by the test: no files, no network.
library;

import 'dart:async';

import 'voice_model.dart';
import 'voice_model_store.dart';

final class FakeVoiceModelStore implements VoiceModelStore {
  FakeVoiceModelStore({this.installed = false});

  /// Whether the model counts as installed.
  bool installed;

  /// Every call, oldest first: `download`, `cancel`, `delete`.
  final List<String> calls = [];

  StreamController<VoiceDownloadProgress>? _controller;

  bool get downloading => _controller != null && !_controller!.isClosed;

  /// Reports [received] of the model's size.
  void progress(int received, int total) =>
      _controller?.add(VoiceDownloadProgress(received, total));

  /// Ends the download as installed.
  Future<void> finish() async {
    installed = true;
    await _controller?.close();
  }

  /// Ends the download with [problem].
  Future<void> fail(VoiceDownloadProblem problem) async {
    _controller?.addError(VoiceDownloadFailed(problem));
    await _controller?.close();
  }

  @override
  Future<String?> installedPath(VoiceModelSpec spec) async =>
      installed ? '/models/${spec.id}' : null;

  @override
  Stream<VoiceDownloadProgress> download(VoiceModelSpec spec) {
    calls.add('download');
    // Closed by [finish] or [fail].
    // ignore: close_sinks
    final c = _controller = StreamController<VoiceDownloadProgress>();
    return c.stream;
  }

  @override
  Future<void> cancel() async {
    calls.add('cancel');
    await fail(VoiceDownloadProblem.cancelled);
  }

  @override
  Future<void> delete(VoiceModelSpec spec) async {
    calls.add('delete');
    installed = false;
  }
}
