/// The export framework (P7-T38): what an exporter is, how a run reports
/// progress and is cancelled, and the registry of exporters.
///
/// Pure Dart. An exporter turns data into **bytes in memory**
/// ([ExportArtifact]) and never touches a file: the caller writes the bytes
/// with one save call after the build has finished. That is what makes "never
/// a partial file" hold: a build that fails or is cancelled has written
/// nothing, because there was nothing to write to yet.
library;

import 'dart:typed_data';

import '../finance/finance_analytics.dart';
import '../value_objects/local_month.dart';
import '../value_objects/money.dart';
import 'print_layout.dart';
import 'statement_print.dart';

enum ExportFormat {
  json('json', 'application/json'),
  ics('ics', 'text/calendar'),
  csv('csv', 'text/csv'),
  pdf('pdf', 'application/pdf'),
  text('txt', 'text/plain');

  const ExportFormat(this.extension, this.mimeType);
  final String extension;
  final String mimeType;
}

/// The user stopped the export. Not a failure.
final class ExportCancelled implements Exception {
  const ExportCancelled();

  @override
  String toString() => 'ExportCancelled';
}

/// A flag the running exporter polls. [throwIfCancelled] is called between
/// units of work, so a cancel takes effect at the next boundary and nothing
/// is half-built when it does.
final class ExportCancellation {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;

  void throwIfCancelled() {
    if (_cancelled) throw const ExportCancelled();
  }
}

/// How far a run is: [done] of [total] units, optionally naming the one in
/// progress ([stage], a stable key the UI maps to text).
final class ExportProgress {
  const ExportProgress({required this.done, required this.total, this.stage});

  final int done;
  final int total;
  final String? stage;

  /// 0..1, or null when the total is not known.
  double? get fraction =>
      total <= 0 ? null : (done / total).clamp(0.0, 1.0).toDouble();

  @override
  bool operator ==(Object other) =>
      other is ExportProgress &&
      other.done == done &&
      other.total == total &&
      other.stage == stage;

  @override
  int get hashCode => Object.hash(done, total, stage);

  @override
  String toString() => 'ExportProgress($done/$total, $stage)';
}

/// What a person can choose for a run.
final class ExportOptions {
  const ExportOptions({
    this.includeDeleted = false,
    this.csvUtf8Bom = false,
    this.dueLabel = 'Due',
    this.printLabels,
    this.statementAccountId,
    this.statementMonth,
    this.statementLabels,
    this.statementAsRecorded = false,
    this.statementRecordedAt,
    this.statementMonthEnd,
    this.trendCurrency,
    this.trendPeriod,
    this.trendCompareMonth,
  });

  /// JSON only: also write rows that were deleted (tombstones). Off by
  /// default: a deleted row is not part of "your data".
  final bool includeDeleted;

  /// CSV only: start the file with a UTF-8 byte order mark, for Excel.
  final bool csvUtf8Bom;

  /// ICS only: the word for "Due" in event descriptions and categories.
  final String dueLabel;

  /// Print outputs only: the words of the layouts, in the person's language.
  /// English when null.
  final PrintLabels? printLabels;

  /// Statement outputs only: which account and month to print, and the words
  /// and number format to print them with (S-68).
  final String? statementAccountId;
  final LocalMonth? statementMonth;
  final StatementLabels? statementLabels;

  /// Statement outputs only (P16): build the month as recorded at its end
  /// (`StatementBuilder.monthEndMillis`) instead of as corrected now.
  final bool statementAsRecorded;

  /// The recorded instants and the month-end instant the screen used, so
  /// the file reads exactly like the screen; null computes them from the
  /// ledger's ids and the device clock.
  final Map<String, int>? statementRecordedAt;
  final int Function(LocalMonth month)? statementMonthEnd;

  /// Trends output only (S-69): the currency and period of the trends, and
  /// the month compared with the one before it, as on the Trends screen.
  final Currency? trendCurrency;
  final FinanceTrendPeriod? trendPeriod;
  final LocalMonth? trendCompareMonth;
}

/// Everything one run gets.
final class ExportContext {
  ExportContext({
    required this.now,
    this.options = const ExportOptions(),
    ExportCancellation? cancellation,
    this.onProgress,
  }) : cancellation = cancellation ?? ExportCancellation();

  /// The wall clock, local time. File names and the `DTSTAMP` come from it.
  final DateTime now;
  final ExportOptions options;
  final ExportCancellation cancellation;
  final void Function(ExportProgress progress)? onProgress;

  void report(int done, int total, [String? stage]) =>
      onProgress?.call(ExportProgress(done: done, total: total, stage: stage));
}

/// A finished export, in memory.
final class ExportArtifact {
  const ExportArtifact({
    required this.fileName,
    required this.mimeType,
    required this.bytes,
    required this.recordCount,
    this.counts = const {},
    this.warnings = const [],
  });

  final String fileName;
  final String mimeType;
  final Uint8List bytes;

  /// The number of records written (rows, events). Zero means there was
  /// nothing to export, and the caller offers no file.
  final int recordCount;

  /// Records by kind, for the confirmation message.
  final Map<String, int> counts;

  /// Stable codes of things the person should know about the file, such as
  /// `script-arabic` (those characters could not be drawn).
  final List<String> warnings;

  bool get isEmpty => recordCount == 0;
}

typedef ExportBuild = Future<ExportArtifact> Function(ExportContext context);

/// One selectable export. [id] is stable (it is stored and tested), [titleKey]
/// is what the UI maps to text.
final class ExporterSpec {
  const ExporterSpec({
    required this.id,
    required this.format,
    required this.group,
    required this.build,
  });

  final String id;
  final ExportFormat format;

  /// The section it belongs to on the Export screen, such as `everything`,
  /// `calendar`, `spreadsheet`.
  final String group;
  final ExportBuild build;
}

/// The exporters of an app, in display order.
final class ExporterRegistry {
  ExporterRegistry([Iterable<ExporterSpec> specs = const []]) {
    specs.forEach(register);
  }

  final List<ExporterSpec> _specs = [];

  /// Adds an exporter. A second one with the same id is a programming error.
  void register(ExporterSpec spec) {
    if (_specs.any((s) => s.id == spec.id)) {
      throw ArgumentError.value(spec.id, 'id', 'already registered');
    }
    _specs.add(spec);
  }

  List<ExporterSpec> get all => List.unmodifiable(_specs);

  ExporterSpec? operator [](String id) {
    for (final s in _specs) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<ExporterSpec> inGroup(String group) => [
        for (final s in _specs)
          if (s.group == group) s
      ];

  List<ExporterSpec> ofFormat(ExportFormat format) => [
        for (final s in _specs)
          if (s.format == format) s
      ];
}

/// `taskflow-<kind>-2026-11-08.<ext>` from the local date of [now].
String exportFileName(String kind, ExportFormat format, DateTime now) {
  String p2(int n) => n.toString().padLeft(2, '0');
  final date =
      '${now.year.toString().padLeft(4, '0')}-${p2(now.month)}-${p2(now.day)}';
  return 'taskflow-$kind-$date.${format.extension}';
}
