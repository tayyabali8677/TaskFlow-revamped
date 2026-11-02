/// What one device exports so the owner can compare devices by hand (P2-T18):
/// a fingerprint of the visible data plus live row counts per table.
///
/// The app writes it (Sync settings, "Copy comparison data") and
/// `bin/conflict_script.dart verify` reads several of them. Pure data.
library;

import 'dart:convert';

/// The comparison data of one device at one moment.
final class DigestReport {
  DigestReport({
    required this.deviceId,
    required this.label,
    required this.platform,
    required this.digest,
    required Map<String, int> liveRows,
    required this.exportedAtMs,
  }) : liveRows = Map.unmodifiable(Map.of(liveRows));

  /// Marker that tells a stray JSON file apart from a report.
  static const String kind = 'taskflow-sync-digest';
  static const int version = 1;

  /// Sync id of the device (16 hex characters).
  final String deviceId;
  final String label;
  final String platform;

  /// `stateDigest` of the live rows.
  final String digest;

  /// Live (not deleted) rows per table.
  final Map<String, int> liveRows;
  final int exportedAtMs;

  Map<String, Object?> toJson() => {
        'kind': kind,
        'version': version,
        'deviceId': deviceId,
        'label': label,
        'platform': platform,
        'digest': digest,
        'liveRows': {
          for (final k in liveRows.keys.toList()..sort()) k: liveRows[k],
        },
        'exportedAtMs': exportedAtMs,
      };

  /// Pretty JSON, the form the app puts on the clipboard.
  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Reads the text [encode] made. Throws [FormatException] when it is not a
  /// report (wrong file, cut-off paste, other version).
  factory DigestReport.decode(String text) {
    final Object? j;
    try {
      j = jsonDecode(text);
    } on FormatException {
      throw const FormatException('Not a comparison report: not JSON');
    }
    if (j is! Map<String, Object?> || j['kind'] != kind) {
      throw const FormatException('Not a comparison report');
    }
    if (j['version'] != version) {
      throw FormatException('Unsupported report version ${j['version']}');
    }
    final rows = j['liveRows'];
    final id = j['deviceId'];
    final digest = j['digest'];
    final at = j['exportedAtMs'];
    if (rows is! Map<String, Object?> ||
        id is! String ||
        id.isEmpty ||
        digest is! String ||
        digest.isEmpty ||
        at is! int) {
      throw const FormatException('The report is missing fields');
    }
    return DigestReport(
      deviceId: id,
      label: j['label'] is String ? j['label']! as String : '',
      platform: j['platform'] is String ? j['platform']! as String : '',
      digest: digest,
      liveRows: {
        for (final e in rows.entries)
          if (e.value is int) e.key: e.value! as int,
      },
      exportedAtMs: at,
    );
  }

  /// Problems found comparing [reports]; empty means every device shows the
  /// same data.
  static List<String> compare(List<DigestReport> reports) {
    if (reports.length < 2) {
      return ['Need at least two reports to compare, got ${reports.length}.'];
    }
    final problems = <String>[];
    final ids = <String>{};
    for (final r in reports) {
      if (!ids.add(r.deviceId)) {
        problems.add(
          'Two reports come from the same device (${r.deviceId}); export '
          'one report from each device.',
        );
      }
    }
    final first = reports.first;
    String name(DigestReport r) =>
        r.label.isEmpty ? r.deviceId : '${r.label} (${r.deviceId})';
    for (final r in reports.skip(1)) {
      if (r.digest == first.digest) continue;
      final tables = {...first.liveRows.keys, ...r.liveRows.keys}.toList()
        ..sort();
      final diffs = [
        for (final t in tables)
          if ((first.liveRows[t] ?? 0) != (r.liveRows[t] ?? 0))
            '$t ${first.liveRows[t] ?? 0} vs ${r.liveRows[t] ?? 0}',
      ];
      final what = diffs.isEmpty
          ? 'same row counts, different values'
          : diffs.join(', ');
      problems.add('${name(r)} differs from ${name(first)}: $what.');
    }
    return problems;
  }
}
