/// The importer as the UI sees it: four calls, no database types.
///
/// A thin seam over `tf_import`'s `ImportPipeline`. Tests that need to hold a
/// dry run open (to cancel it) substitute their own; everything else uses the
/// real one against an in-memory database.
library;

import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_import/tf_import.dart';

import '../../../di/data_providers.dart';
import '../../../di/platform.dart';

/// Files larger than this are decoded on a background isolate so the window
/// keeps painting (plan P0-T24).
const int isolateParseThresholdBytes = 5 * 1024 * 1024;

/// Inflate cap on Android: 128 MiB, a quarter of the desktop cap.
const int androidMaxInflatedBytes = 128 * 1024 * 1024;

abstract interface class ImportEngine {
  /// Decodes and validates [bytes]. Throws [LegacyFormatException] with a
  /// specific [LegacyFormatKind]; writes nothing.
  Future<LegacySource> parse(Uint8List bytes);

  ImportPreflight preflight(LegacySource source);

  /// What a run would do. Throws [ImportCancelled] when [cancel] fires.
  Future<ImportPlan> dryRun(
    LegacySource source, {
    ProgressSink? progress,
    CancelToken? cancel,
  });

  Future<ImportReport> run(
    LegacySource source, {
    required Uint8List originalBytes,
    ProgressSink? progress,
    CancelToken? cancel,
    bool ownerOverride = false,
  });
}

final class PipelineImportEngine implements ImportEngine {
  PipelineImportEngine(
    this._pipeline, {
    this.maxInflatedBytes = defaultMaxInflatedBytes,
  });

  final ImportPipeline _pipeline;

  /// Cap on what a gzip export may inflate to. Lower on a phone, where a
  /// decompression bomb would end in an out-of-memory kill.
  final int maxInflatedBytes;

  @override
  Future<LegacySource> parse(Uint8List bytes) {
    if (bytes.length > isolateParseThresholdBytes) {
      final cap = maxInflatedBytes;
      return Isolate.run(
        () => LegacySource.fromBytes(bytes, maxInflatedBytes: cap),
      );
    }
    return Future.sync(
      () => LegacySource.fromBytes(bytes, maxInflatedBytes: maxInflatedBytes),
    );
  }

  @override
  ImportPreflight preflight(LegacySource source) => _pipeline.preflight(source);

  @override
  Future<ImportPlan> dryRun(
    LegacySource source, {
    ProgressSink? progress,
    CancelToken? cancel,
  }) =>
      _pipeline.dryRun(source, progress: progress, cancel: cancel);

  @override
  Future<ImportReport> run(
    LegacySource source, {
    required Uint8List originalBytes,
    ProgressSink? progress,
    CancelToken? cancel,
    bool ownerOverride = false,
  }) =>
      _pipeline.run(
        source,
        originalBytes: originalBytes,
        progress: progress,
        cancel: cancel,
        ownerOverride: ownerOverride,
      );
}

/// Override in tests.
final importEngineProvider = FutureProvider<ImportEngine>((ref) async {
  final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
  return PipelineImportEngine(
    await ref.watch(importPipelineProvider.future),
    maxInflatedBytes:
        android ? androidMaxInflatedBytes : defaultMaxInflatedBytes,
  );
});
