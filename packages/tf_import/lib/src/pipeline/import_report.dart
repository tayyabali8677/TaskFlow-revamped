/// The reconciliation report: what "matching counts" means (plan 2.F).
///
/// One typed object, a stable JSON form (`reportVersion: 1`, keys sorted at
/// every depth, so equal reports serialise to equal text) and a plain-language
/// summary. Money is always integer minor units.
library;

import 'dart:convert';

import '../mapping/finance/finance_reconciliation.dart';
import '../mapping/mapping_core.dart';
import 'import_plan.dart';
import 'source_archive.dart';

const int reportVersion = 1;

/// How a run ended.
enum ImportRunStatus {
  /// Committed.
  completed,

  /// An error rolled everything back.
  failed,

  /// The caller cancelled; everything was rolled back.
  cancelled,

  /// Reconciliation found a blocking MISMATCH and no override was given;
  /// everything was rolled back.
  blocked,
}

/// What went wrong in a run that did not complete.
final class ImportFailure {
  const ImportFailure(this.kind, this.message);

  /// `error`, `cancelled` or `reconciliationBlocked`.
  final String kind;
  final String message;

  Map<String, Object?> toJson() => {'kind': kind, 'message': message};

  static ImportFailure fromJson(Map<String, Object?> j) =>
      ImportFailure(j['kind']! as String, j['message']! as String);
}

/// One legacy collection (or derived kind), start to finish.
final class CollectionReport {
  CollectionReport({
    required this.key,
    required this.read,
    required this.mapped,
    required this.counts,
    this.collapsedDuplicates = 0,
    this.skippedOrphans = 0,
    this.skippedInvalid = 0,
    this.deferredToPhase,
    this.derived = false,
  });

  final String key;

  /// Rows in the file. For a derived kind, rows the mappers implied.
  final int read;

  /// Rows that became a planned destination row.
  final int mapped;

  /// What happened to the mapped rows.
  final ActionCounts counts;

  final int collapsedDuplicates;
  final int skippedOrphans;
  final int skippedInvalid;

  /// Set for collections that wait for a later phase: only [read] is real.
  final String? deferredToPhase;

  final bool derived;

  /// Every row read is accounted for (plan 2.F invariant). Always true for
  /// deferred and derived entries.
  bool get balanced =>
      deferredToPhase != null ||
      derived ||
      read ==
          counts.total + collapsedDuplicates + skippedOrphans + skippedInvalid;

  Map<String, Object?> toJson() => {
        'key': key,
        'read': read,
        'mapped': mapped,
        ...counts.toJson(),
        'collapsedDuplicates': collapsedDuplicates,
        'skippedOrphans': skippedOrphans,
        'skippedInvalid': skippedInvalid,
        'deferredToPhase': deferredToPhase,
        'derived': derived,
        'balanced': balanced,
      };

  static CollectionReport fromJson(Map<String, Object?> j) => CollectionReport(
        key: j['key']! as String,
        read: j['read']! as int,
        mapped: j['mapped']! as int,
        counts: ActionCounts.fromJson(j),
        collapsedDuplicates: j['collapsedDuplicates']! as int,
        skippedOrphans: j['skippedOrphans']! as int,
        skippedInvalid: j['skippedInvalid']! as int,
        deferredToPhase: j['deferredToPhase'] as String?,
        derived: j['derived']! as bool,
      );
}

/// One destination table after the run.
final class TableReport {
  const TableReport({
    required this.table,
    required this.planned,
    required this.live,
    required this.importedLive,
    required this.counts,
  });

  final String table;

  /// Rows this export maps to the table.
  final int planned;

  /// Live rows in the table now.
  final int live;

  /// Live rows the import ledger points at.
  final int importedLive;

  final ActionCounts counts;

  /// Live rows that did not come from the import (made in TaskFlow).
  int get otherLive => live - importedLive;

  Map<String, Object?> toJson() => {
        'table': table,
        'planned': planned,
        'live': live,
        'importedLive': importedLive,
        'otherLive': otherLive,
        ...counts.toJson(),
      };

  static TableReport fromJson(Map<String, Object?> j) => TableReport(
        table: j['table']! as String,
        planned: j['planned']! as int,
        live: j['live']! as int,
        importedLive: j['importedLive']! as int,
        counts: ActionCounts.fromJson(j),
      );
}

/// Stored versus derived streak for one habit. Informational only.
final class HabitStreakLine {
  const HabitStreakLine({
    required this.habitId,
    required this.legacyStreak,
    required this.legacyLongest,
    required this.tfCurrent,
    required this.tfLongest,
  });

  final String habitId;
  final int? legacyStreak;
  final int? legacyLongest;
  final int? tfCurrent;
  final int? tfLongest;

  bool get agrees => legacyStreak == tfCurrent && legacyLongest == tfLongest;

  Map<String, Object?> toJson() => {
        'habitId': habitId,
        'legacyStreak': legacyStreak,
        'legacyLongest': legacyLongest,
        'tfCurrent': tfCurrent,
        'tfLongest': tfLongest,
        'agrees': agrees,
      };

  static HabitStreakLine fromJson(Map<String, Object?> j) => HabitStreakLine(
        habitId: j['habitId']! as String,
        legacyStreak: j['legacyStreak'] as int?,
        legacyLongest: j['legacyLongest'] as int?,
        tfCurrent: j['tfCurrent'] as int?,
        tfLongest: j['tfLongest'] as int?,
      );
}

/// Finance reconciliation as it went into the report.
final class FinanceReport {
  const FinanceReport({
    required this.accounts,
    required this.blockedRun,
    required this.overrideApplied,
  });

  final List<AccountReconciliation> accounts;

  /// Whether this run wrote finance rows, so a blocking account stops it.
  /// A run that changed no money cannot be blocked by an old difference.
  final bool blockedRun;

  /// Whether the owner overrode a blocking result to commit anyway.
  final bool overrideApplied;

  bool get clean => accounts.every((a) => !a.blocking);

  List<AccountReconciliation> get blocking => [
        for (final a in accounts)
          if (a.blocking) a
      ];

  Map<String, Object?> toJson() => {
        'clean': clean,
        'gateApplied': blockedRun,
        'overrideApplied': overrideApplied,
        'accounts': [for (final a in accounts) a.toJson()],
      };

  static FinanceReport fromJson(Map<String, Object?> j) => FinanceReport(
        blockedRun: j['gateApplied']! as bool,
        overrideApplied: j['overrideApplied']! as bool,
        accounts: [
          for (final a in (j['accounts']! as List<Object?>))
            _accountFromJson(a! as Map<String, Object?>),
        ],
      );
}

AccountReconciliation _accountFromJson(Map<String, Object?> j) =>
    AccountReconciliation(
      legacyAccountId: j['legacyAccountId']! as String,
      newAccountId: j['newAccountId']! as String,
      storedMinor: j['legacyStoredBalanceMinor'] as int?,
      recomputedMinor: j['legacyRecomputedBalanceMinor'] as int?,
      tfMinor: j['tfBalanceMinor']! as int,
      status: AccountReconciliationStatus.values.byName(j['status']! as String),
      skippedRecordIds: [
        for (final s in (j['skippedRecordIds']! as List<Object?>)) s! as String,
      ],
    );

/// The whole report.
final class ImportReport {
  ImportReport({
    required this.runId,
    required this.status,
    required this.applied,
    required this.startedAtMillis,
    required this.finishedAtMillis,
    required this.sourceSha256,
    required this.sourceBytes,
    required this.sourceWasGzip,
    required this.sourceVersion,
    required this.sourceExportedAt,
    required this.mappingVersion,
    required this.collections,
    required this.derived,
    required this.tables,
    required this.finance,
    required this.habits,
    required this.warnings,
    required this.warningTotals,
    required this.missingFromSource,
    required this.gaps,
    required this.quirks,
    required this.notes,
    this.idCollisions = const {},
    this.archive,
    this.failure,
    this.settingsKeys,
    this.unknownTopLevelKeys = const [],
  });

  final String runId;
  final ImportRunStatus status;

  /// Whether the database changed. Only a [ImportRunStatus.completed] run is
  /// applied; every other status means nothing was saved.
  final bool applied;

  final int startedAtMillis;
  final int finishedAtMillis;

  final String sourceSha256;
  final int sourceBytes;
  final bool sourceWasGzip;
  final int sourceVersion;
  final String? sourceExportedAt;
  final int mappingVersion;

  final ArchivedSource? archive;
  final ImportFailure? failure;

  /// The 49 legacy collections in export order.
  final List<CollectionReport> collections;

  /// Rows the legacy data only implies (tags, tag links, template hosts).
  final List<CollectionReport> derived;

  final List<TableReport> tables;
  final FinanceReport? finance;
  final List<HabitStreakLine> habits;

  /// At most [maxWarnings] entries; [warningTotals] counts all of them.
  final List<MappingWarning> warnings;
  final Map<String, int> warningTotals;

  /// Ledger rows with no record in this export, per legacy collection: the
  /// count and up to [maxMissingSamples] ids. Never deleted automatically.
  final Map<String, MissingSummary> missingFromSource;

  /// Legacy fields that had a value but no column (`gap.*`), by name.
  final Map<String, int> gaps;

  /// Other counted decisions (`quirk.*`, `derived.*`).
  final Map<String, int> quirks;

  /// Plain-language facts the owner must know.
  final List<String> notes;

  /// Records skipped because two legacy ids map to one new id, per collection.
  final Map<String, int> idCollisions;

  /// Number of keys in the legacy `settings` object (not imported in P0).
  final int? settingsKeys;
  final List<String> unknownTopLevelKeys;

  static const int maxWarnings = 1000;
  static const int maxMissingSamples = 50;

  int get totalWarnings => warningTotals.values.fold(0, (a, b) => a + b);

  /// True when every collection's rows are accounted for.
  bool get balanced => collections.every((c) => c.balanced);

  Map<String, Object?> toJson() => {
        'reportVersion': reportVersion,
        'runId': runId,
        'status': status.name,
        'applied': applied,
        'startedAtMillis': startedAtMillis,
        'finishedAtMillis': finishedAtMillis,
        'source': {
          'sha256': sourceSha256,
          'bytes': sourceBytes,
          'gzip': sourceWasGzip,
          'version': sourceVersion,
          'exportedAt': sourceExportedAt,
          'settingsKeys': settingsKeys,
          'unknownTopLevelKeys': unknownTopLevelKeys,
        },
        'mappingVersion': mappingVersion,
        'archive': archive?.toJson(),
        'failure': failure?.toJson(),
        'balanced': balanced,
        'collections': [for (final c in collections) c.toJson()],
        'derived': [for (final c in derived) c.toJson()],
        'tables': [for (final t in tables) t.toJson()],
        'finance': finance?.toJson(),
        'habits': [for (final h in habits) h.toJson()],
        'warnings': [for (final w in warnings) w.toJson()],
        'warningTotals': warningTotals,
        'totalWarnings': totalWarnings,
        'missingFromSource': {
          for (final e in missingFromSource.entries) e.key: e.value.toJson(),
        },
        'gaps': gaps,
        'quirks': quirks,
        'notes': notes,
        'idCollisions': idCollisions,
      };

  /// The stable JSON text: keys sorted at every depth.
  String toJsonString({bool pretty = false}) {
    final sorted = _sortKeys(toJson());
    return pretty
        ? const JsonEncoder.withIndent('  ').convert(sorted)
        : jsonEncode(sorted);
  }

  static ImportReport fromJson(Map<String, Object?> j) {
    if (j['reportVersion'] != reportVersion) {
      throw FormatException('Unsupported report version ${j['reportVersion']}');
    }
    final source = j['source']! as Map<String, Object?>;
    List<T> list<T>(String key, T Function(Map<String, Object?>) f) => [
          for (final e in (j[key]! as List<Object?>))
            f(e! as Map<String, Object?>),
        ];
    Map<String, int> ints(String key) => {
          for (final e in (j[key]! as Map<String, Object?>).entries)
            e.key: e.value! as int,
        };
    final archive = j['archive'];
    final failure = j['failure'];
    final finance = j['finance'];
    return ImportReport(
      runId: j['runId']! as String,
      status: ImportRunStatus.values.byName(j['status']! as String),
      applied: j['applied']! as bool,
      startedAtMillis: j['startedAtMillis']! as int,
      finishedAtMillis: j['finishedAtMillis']! as int,
      sourceSha256: source['sha256']! as String,
      sourceBytes: source['bytes']! as int,
      sourceWasGzip: source['gzip']! as bool,
      sourceVersion: source['version']! as int,
      sourceExportedAt: source['exportedAt'] as String?,
      settingsKeys: source['settingsKeys'] as int?,
      unknownTopLevelKeys: [
        for (final k in (source['unknownTopLevelKeys']! as List<Object?>))
          k! as String,
      ],
      mappingVersion: j['mappingVersion']! as int,
      archive: archive == null
          ? null
          : ArchivedSource.fromJson(archive as Map<String, Object?>),
      failure: failure == null
          ? null
          : ImportFailure.fromJson(failure as Map<String, Object?>),
      collections: list('collections', CollectionReport.fromJson),
      derived: list('derived', CollectionReport.fromJson),
      tables: list('tables', TableReport.fromJson),
      finance: finance == null
          ? null
          : FinanceReport.fromJson(finance as Map<String, Object?>),
      habits: list('habits', HabitStreakLine.fromJson),
      warnings: list(
        'warnings',
        (w) => MappingWarning(
          collection: w['collection']! as String,
          legacyId: w['legacyId']! as String,
          code: w['code']! as String,
          message: w['message']! as String,
        ),
      ),
      warningTotals: ints('warningTotals'),
      missingFromSource: {
        for (final e
            in (j['missingFromSource']! as Map<String, Object?>).entries)
          e.key: MissingSummary.fromJson(e.value! as Map<String, Object?>),
      },
      gaps: ints('gaps'),
      quirks: ints('quirks'),
      notes: [for (final n in (j['notes']! as List<Object?>)) n! as String],
      idCollisions: ints('idCollisions'),
    );
  }

  static ImportReport fromJsonString(String text) =>
      fromJson(jsonDecode(text) as Map<String, Object?>);

  /// A plain-language account of the run, for the report screen and for
  /// pasting into a message.
  String toSummaryText() {
    final b = StringBuffer();
    switch (status) {
      case ImportRunStatus.completed:
        b.writeln('Import finished. Your data is saved.');
      case ImportRunStatus.failed:
        b.writeln('Import failed. Nothing was saved.');
      case ImportRunStatus.cancelled:
        b.writeln('Import cancelled. Nothing was saved.');
      case ImportRunStatus.blocked:
        b.writeln('Import stopped: a balance does not match. '
            'Nothing was saved.');
    }
    if (failure != null) b.writeln(failure!.message);
    b.writeln();
    b.writeln('File: ${sourceBytes} bytes, export version $sourceVersion'
        '${sourceExportedAt == null ? '' : ', exported $sourceExportedAt'}.');
    b.writeln('Checksum: $sourceSha256');
    if (archive != null) {
      b.writeln('A copy of the original file is kept '
          '(${archive!.storedBytes} bytes, compressed).');
    }
    b.writeln('Run $runId, mapping version $mappingVersion.');
    b.writeln();

    final verb = applied ? '' : 'would be ';
    b.writeln('Records');
    for (final c in collections) {
      if (c.read == 0) continue;
      if (c.deferredToPhase != null) {
        b.writeln('  ${c.key}: ${c.read} read, not imported yet '
            '(arrives in ${c.deferredToPhase})');
        continue;
      }
      final n = c.counts;
      final parts = <String>[
        if (n.created > 0) '${n.created} ${verb}new',
        if (n.updated > 0) '${n.updated} ${verb}updated',
        if (n.reapplied > 0) '${n.reapplied} ${verb}re-applied (mapping fix)',
        if (n.corrected > 0) '${n.corrected} ${verb}corrected',
        if (n.unchanged > 0) '${n.unchanged} unchanged',
        if (n.skippedDeleted > 0) '${n.skippedDeleted} skipped (deleted here)',
        if (n.conflictSkipped > 0)
          '${n.conflictSkipped} skipped (changed here)',
        if (c.collapsedDuplicates > 0)
          '${c.collapsedDuplicates} duplicates merged',
        if (c.skippedOrphans > 0)
          '${c.skippedOrphans} skipped (parent missing)',
        if (c.skippedInvalid > 0) '${c.skippedInvalid} skipped (invalid)',
      ];
      b.writeln('  ${c.key}: ${c.read} read'
          '${parts.isEmpty ? '' : ' -> ${parts.join(', ')}'}'
          '${c.balanced ? '' : '  [COUNTS DO NOT ADD UP]'}');
    }
    final derivedLines = [
      for (final c in derived)
        if (c.counts.total > 0)
          '  ${c.key}: ${c.counts.created + c.counts.adopted} '
              '${verb}new, ${c.counts.unchanged} unchanged',
    ];
    if (derivedLines.isNotEmpty) {
      b.writeln('Derived');
      derivedLines.forEach(b.writeln);
    }
    b.writeln();

    final fin = finance;
    if (fin != null && fin.accounts.isNotEmpty) {
      b.writeln('Account balances (minor units)');
      for (final a in fin.accounts) {
        b.writeln('  ${a.legacyAccountId}: ${_statusName(a.status)}  '
            'old app stored ${a.storedMinor ?? '-'}, '
            'recomputed ${a.recomputedMinor ?? '-'}, '
            'TaskFlow ${a.tfMinor}');
        if (a.skippedRecordIds.isNotEmpty) {
          b.writeln('    not imported: ${a.skippedRecordIds.join(', ')}');
        }
      }
      if (fin.overrideApplied) {
        b.writeln('  The owner accepted the blocking result and saved anyway.');
      }
      b.writeln();
    }

    final disagree = habits.where((h) => !h.agrees).length;
    if (habits.isNotEmpty) {
      b.writeln('Habit streaks: $disagree of ${habits.length} differ from '
          'the old app\'s stored figure (informational).');
      b.writeln();
    }

    if (missingFromSource.isNotEmpty) {
      b.writeln('Imported before, absent from this file (kept, not deleted)');
      for (final e in missingFromSource.entries) {
        b.writeln('  ${e.key}: ${e.value.count}');
      }
      b.writeln();
    }
    if (idCollisions.isNotEmpty) {
      b.writeln('Legacy ids that collide (records skipped): '
          '${idCollisions.entries.map((e) => '${e.key} ${e.value}').join(', ')}.');
    }
    for (final n in notes) {
      b.writeln(n);
    }
    if (notes.isNotEmpty) b.writeln();
    b.writeln('Warnings: $totalWarnings'
        '${warningTotals.isEmpty ? '' : ' (${warningTotals.entries.map((e) => '${e.key} ${e.value}').join(', ')})'}.');
    return b.toString();
  }
}

String _statusName(AccountReconciliationStatus s) => switch (s) {
      AccountReconciliationStatus.match => 'MATCH',
      AccountReconciliationStatus.drift => 'DRIFT',
      AccountReconciliationStatus.floatDrift => 'MISMATCH (rounding)',
      AccountReconciliationStatus.mismatch => 'MISMATCH',
    };

/// Count and sample of ledger rows with no source record.
final class MissingSummary {
  const MissingSummary(this.count, this.sampleIds);

  final int count;
  final List<String> sampleIds;

  Map<String, Object?> toJson() => {'count': count, 'sampleIds': sampleIds};

  static MissingSummary fromJson(Map<String, Object?> j) => MissingSummary(
        j['count']! as int,
        [for (final s in (j['sampleIds']! as List<Object?>)) s! as String],
      );
}

Object? _sortKeys(Object? v) {
  if (v is Map<String, Object?>) {
    return {for (final k in v.keys.toList()..sort()) k: _sortKeys(v[k])};
  }
  if (v is List<Object?>) return [for (final e in v) _sortKeys(e)];
  return v;
}
