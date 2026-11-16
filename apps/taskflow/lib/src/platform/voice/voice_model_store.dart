/// Where the speech model lives on the device, and how it gets there
/// (ST-12, P15-T10).
///
/// Behind [VoiceModelStore] so tests never download. [IoVoiceModelStore]
/// writes each file as `<name>.part`, checks its SHA-256 and size, and only
/// then renames it; a folder counts as installed only when every file is
/// there with the right size and the `installed` marker (written last)
/// exists. A cancelled or failed download removes what it wrote. Nothing is
/// fetched unless the person pressed Download.
library;

import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'voice_model.dart';

/// Why a download stopped.
enum VoiceDownloadProblem {
  /// No host answered.
  offline,

  /// A file did not match its checksum or size; nothing was kept.
  checksum,

  /// The device could not store the files (full, not writable).
  storage,

  /// The person cancelled.
  cancelled,
}

final class VoiceDownloadFailed implements Exception {
  const VoiceDownloadFailed(this.problem);
  final VoiceDownloadProblem problem;
}

/// Bytes received so far of [total].
final class VoiceDownloadProgress {
  const VoiceDownloadProgress(this.received, this.total);
  final int received;
  final int total;
}

abstract interface class VoiceModelStore {
  /// The folder of [spec] when it is fully installed, else null.
  Future<String?> installedPath(VoiceModelSpec spec);

  /// Downloads [spec]. The stream reports progress and ends when the model
  /// is installed; it ends with a [VoiceDownloadFailed] error otherwise.
  Stream<VoiceDownloadProgress> download(VoiceModelSpec spec);

  /// Stops a running download (its stream ends with `cancelled`).
  Future<void> cancel();

  /// Removes the model's files. Safe when nothing is installed.
  Future<void> delete(VoiceModelSpec spec);
}

/// The store a build without voice answers with: nothing is installed and
/// nothing can be downloaded. The default in tests.
final class NoVoiceModelStore implements VoiceModelStore {
  const NoVoiceModelStore();

  @override
  Future<String?> installedPath(VoiceModelSpec spec) async => null;

  @override
  Stream<VoiceDownloadProgress> download(VoiceModelSpec spec) =>
      Stream.error(const VoiceDownloadFailed(VoiceDownloadProblem.offline));

  @override
  Future<void> cancel() async {}

  @override
  Future<void> delete(VoiceModelSpec spec) async {}
}

/// Files under [root] (`<app support>/voice-models`), fetched over HTTPS.
final class IoVoiceModelStore implements VoiceModelStore {
  IoVoiceModelStore(this.root, {this.timeout = const Duration(seconds: 30)});

  final Future<Directory> Function() root;
  final Duration timeout;

  static const String _marker = 'installed';
  bool _cancelled = false;
  HttpClient? _client;

  Future<Directory> _dir(VoiceModelSpec spec) async =>
      Directory('${(await root()).path}${Platform.pathSeparator}${spec.id}');

  @override
  Future<String?> installedPath(VoiceModelSpec spec) async {
    final dir = await _dir(spec);
    if (!File('${dir.path}/$_marker').existsSync()) return null;
    for (final f in spec.files) {
      final file = File('${dir.path}/${f.name}');
      if (!file.existsSync() || file.lengthSync() != f.bytes) return null;
    }
    return dir.path;
  }

  @override
  Stream<VoiceDownloadProgress> download(VoiceModelSpec spec) async* {
    _cancelled = false;
    final dir = await _dir(spec);
    try {
      await dir.create(recursive: true);
    } on FileSystemException {
      throw const VoiceDownloadFailed(VoiceDownloadProblem.storage);
    }
    final total = spec.totalBytes;
    var done = 0;
    final client = _client = HttpClient()
      ..connectionTimeout = timeout
      ..userAgent = 'TaskFlow'; // l10n-ignore: an HTTP header, not UI text
    try {
      for (final f in spec.files) {
        final target = File('${dir.path}/${f.name}');
        if (target.existsSync() && target.lengthSync() == f.bytes) {
          // Kept from an earlier run that was checked before the rename.
          done += f.bytes;
          yield VoiceDownloadProgress(done, total);
          continue;
        }
        final before = done;
        await for (final got in _fetchOne(client, spec, f, target)) {
          done = before + got;
          yield VoiceDownloadProgress(done, total);
        }
      }
      await File('${dir.path}/$_marker').writeAsString('${spec.id}\n');
    } on VoiceDownloadFailed catch (e) {
      // A cancel closes the connection, which may surface as "offline".
      final problem = _cancelled ? VoiceDownloadProblem.cancelled : e.problem;
      await _wipe(dir);
      throw VoiceDownloadFailed(problem);
    } on FileSystemException {
      await _wipe(dir);
      throw const VoiceDownloadFailed(VoiceDownloadProblem.storage);
    } finally {
      client.close(force: true);
      _client = null;
    }
  }

  /// One file from the first host that answers; yields bytes received.
  Stream<int> _fetchOne(
    HttpClient client,
    VoiceModelSpec spec,
    VoiceModelFile f,
    File target,
  ) async* {
    VoiceDownloadFailed? last;
    for (final base in spec.sources) {
      if (_cancelled) {
        throw const VoiceDownloadFailed(VoiceDownloadProblem.cancelled);
      }
      final part = File('${target.path}.part');
      try {
        final request =
            await client.getUrl(spec.urlOf(base, f)).timeout(timeout);
        request.followRedirects = true;
        request.maxRedirects = 8;
        final response = await request.close().timeout(timeout);
        if (response.statusCode != 200) {
          await response.drain<void>();
          last = const VoiceDownloadFailed(VoiceDownloadProblem.offline);
          continue;
        }
        final sink = part.openWrite();
        final hashOut = _DigestSink();
        final hasher = sha256.startChunkedConversion(hashOut);
        var got = 0;
        try {
          await for (final chunk in response.timeout(timeout)) {
            if (_cancelled) {
              throw const VoiceDownloadFailed(VoiceDownloadProblem.cancelled);
            }
            got += chunk.length;
            if (got > f.bytes) {
              throw const VoiceDownloadFailed(VoiceDownloadProblem.checksum);
            }
            sink.add(chunk);
            hasher.add(chunk);
            yield got;
          }
        } finally {
          await sink.close();
        }
        hasher.close();
        if (got != f.bytes || hashOut.value.toString() != f.sha256) {
          await _delete(part);
          throw const VoiceDownloadFailed(VoiceDownloadProblem.checksum);
        }
        await part.rename(target.path);
        return;
      } on VoiceDownloadFailed {
        await _delete(part);
        rethrow;
      } on SocketException {
        await _delete(part);
        last = const VoiceDownloadFailed(VoiceDownloadProblem.offline);
      } on HttpException {
        await _delete(part);
        last = const VoiceDownloadFailed(VoiceDownloadProblem.offline);
      } on HandshakeException {
        await _delete(part);
        last = const VoiceDownloadFailed(VoiceDownloadProblem.offline);
      } on TimeoutException {
        await _delete(part);
        last = const VoiceDownloadFailed(VoiceDownloadProblem.offline);
      }
    }
    throw last ?? const VoiceDownloadFailed(VoiceDownloadProblem.offline);
  }

  @override
  Future<void> cancel() async {
    _cancelled = true;
    _client?.close(force: true);
  }

  @override
  Future<void> delete(VoiceModelSpec spec) async => _wipe(await _dir(spec));

  Future<void> _wipe(Directory dir) async {
    try {
      if (dir.existsSync()) await dir.delete(recursive: true);
    } on FileSystemException {
      // Left for the next delete.
    }
  }

  Future<void> _delete(File f) async {
    try {
      if (f.existsSync()) await f.delete();
    } on FileSystemException {
      // Left for the next run, which overwrites it.
    }
  }
}

final class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
