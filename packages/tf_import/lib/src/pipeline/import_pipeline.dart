/// The importer's front door: pre-flight summary, dry run, and the run itself.
///
/// A run is ONE database transaction. Everything before it (decoding,
/// mapping, archiving the original file) writes nothing to the database;
/// everything inside it either commits together or not at all. A failure, a
/// cancellation or a blocking reconciliation result rolls back and returns a
/// report with `applied == false`; a small `import_runs` row is then written
/// OUTSIDE the rolled-back transaction so the attempt is still on record.
library;

import 'dart:typed_data';

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart' hide AccountReconciliation;

import '../legacy/collections.dart';
import '../legacy/v2/legacy_dataset.dart';
import '../mapping/finance/finance_reconciliation.dart';
import '../mapping/mapping_core.dart';
import '../source/legacy_source.dart';
import 'import_plan.dart';
import 'import_planner.dart';
import 'import_report.dart';
import 'mapped_dataset.dart';
import 'pipeline_types.dart';
import 'source_archive.dart';

/// What the UI shows before the owner confirms (SCR S-91 "Data displayed"):
/// no database, no mapping, just the file.
final class ImportPreflight {
  const ImportPreflight({
    required this.sha256,
    required this.byteLength,
    required this.wasGzip,
    required this.version,
    required this.exportedAt,
    required this.counts,
    required this.importedNow,
    required this.deferred,
    required this.unknownTopLevelKeys,
  });

  factory ImportPreflight.of(LegacySource source) {
    final counts = {
      for (final k in legacyCollectionKeys) k: source.collection(k).length,
    };
    return ImportPreflight(
      sha256: source.sha256,
      byteLength: source.byteLength,
      wasGzip: source.wasGzip,
      version: source.version,
      exportedAt: source.exportedAt,
      counts: counts,
      importedNow: {for (final k in mappedCollections) k: counts[k] ?? 0},
      deferred: {
        for (final e in deferredPhase.entries)
          if ((counts[e.key] ?? 0) > 0) e.key: (counts[e.key]!, e.value),
      },
      unknownTopLevelKeys: source.unknownTopLevelKeys,
    );
  }

  final String sha256;
  final int byteLength;
  final bool wasGzip;
  final int version;
  final String? exportedAt;

  /// Rows per collection, all 49 keys.
  final Map<String, int> counts;

  /// Rows per collection this version imports.
  final Map<String, int> importedNow;

  /// Collections with rows that wait for a later phase: key to (rows, phase).
  final Map<String, (int, String)> deferred;

  final List<String> unknownTopLevelKeys;

  int get totalRows => counts.values.fold(0, (a, b) => a + b);
  int get importedRows => importedNow.values.fold(0, (a, b) => a + b);
}

/// Knobs for a pipeline.
final class ImportPipeline {
  ImportPipeline({
    required this.db,
    required this.sync,
    this.mapping = const ImportMappingOptions(),
    this.archive,
    this.progressEvery = 200,
    String Function()? newRunId,
  }) : _newRunId = newRunId ?? (() => Uuid.v7().toString());

  final TaskFlowDatabase db;
  final SyncContext sync;
  final ImportMappingOptions mapping;

  /// Where the original file is kept. Null skips archiving (tests, previews).
  final SourceArchive? archive;

  /// Progress is reported every this many rows while writing.
  final int progressEvery;

  final String Function() _newRunId;

  /// Counts straight from the file. Pure.
  ImportPreflight preflight(LegacySource source) => ImportPreflight.of(source);

  /// What a run would do, without writing anything.
  Future<ImportPlan> dryRun(
    LegacySource source, {
    ProgressSink? progress,
    CancelToken? cancel,
  }) async {
    void check() {
      if (cancel != null && cancel.isCancelled) throw const ImportCancelled();
    }

    progress?.call(const ImportProgress(ImportPhase.planning, 0, 0));
    check();
    final mapped = mapDataset(LegacyDataset.parse(source), options: mapping);
    check();

    // Apply the plan for real inside a transaction that is always rolled
    // back, so balances can be reconciled over what WOULD be stored. Nothing
    // survives: not rows, not ledger entries, not task numbers.
    ImportPlan? plan;
    try {
      await db.transaction(() async {
        final writer = ImportWriter(db, sync);
        final ledger = ImportLedger(db);
        final p = plan = await ImportPlanner(ledger, writer).plan(mapped);
        check();
        await _apply(
          p,
          writer: writer,
          ledger: ledger,
          runId: 'dry-run',
          progress: progress,
          check: check,
        );
        progress?.call(const ImportProgress(ImportPhase.reconciling, 0, 0));
        final finance = await _reconcileFinance(mapped, ledger);
        final previous = await _previousCompleted(ledger);
        if (finance != null) {
          final unclean = !finance.clean;
          final same = previous?.finance != null &&
              _fingerprint(previous!.finance!.accounts) ==
                  _fingerprint(finance.accounts);
          p.blocksRun = unclean && !same;
          p.finance = FinanceReport(
            accounts: finance.accounts,
            blockedRun: true,
            overrideApplied: false,
          );
        }
        throw const _DryRunRollback();
      });
    } on _DryRunRollback {
      // Expected: the sentinel that undoes the trial run.
    }
    return plan!;
  }

  /// Imports [source].
  ///
  /// Pass [originalBytes] (the file as read from disk) whenever an [archive]
  /// is configured. [ownerOverride] lets a run commit although reconciliation
  /// found a blocking MISMATCH; the report records that it did. [today] is the
  /// reference date for the informational streak comparison.
  Future<ImportReport> run(
    LegacySource source, {
    Uint8List? originalBytes,
    ProgressSink? progress,
    CancelToken? cancel,
    bool ownerOverride = false,
    LocalDate? today,
  }) async {
    if (archive != null && originalBytes == null) {
      throw ArgumentError.value(
        originalBytes,
        'originalBytes',
        'required when a source archive is configured',
      );
    }
    final runId = _newRunId();
    final startedAt = sync.nowMillis;
    final ledger = ImportLedger(db);

    void check() {
      if (cancel != null && cancel.isCancelled) throw const ImportCancelled();
    }

    MappedDataset? mapped;
    ImportPlan? plan;
    ArchivedSource? archived;

    ImportReport? completed;
    try {
      progress?.call(const ImportProgress(ImportPhase.planning, 0, 0));
      mapped = mapDataset(LegacyDataset.parse(source), options: mapping);
      check();

      final bytes = originalBytes;
      if (archive != null && bytes != null) {
        progress?.call(const ImportProgress(ImportPhase.archiving, 0, 1));
        archived = await archive!.save(bytes, source.sha256);
        check();
      }

      final mappedNow = mapped;
      await db.transaction(() async {
        final writer = ImportWriter(db, sync);
        plan = await ImportPlanner(ledger, writer).plan(mappedNow);
        check();
        final applied = await _apply(
          plan!,
          writer: writer,
          ledger: ledger,
          runId: runId,
          progress: progress,
          check: check,
        );

        progress?.call(const ImportProgress(ImportPhase.reconciling, 0, 0));
        final finance = await _reconcileFinance(mappedNow, ledger);
        final habits = await _habitLines(
          mappedNow,
          today ??
              LocalDate.today(
                clock: () =>
                    DateTime.fromMillisecondsSinceEpoch(sync.nowMillis),
              ),
        );
        final previous = await _previousCompleted(ledger);
        final extraNotes = <String>[];
        final reapplied =
            plan!.actions.where((a) => a.action == PlanAction.reapply).length;
        final heldBack = plan!.actions
            .where((a) => a.reason == PlanReason.editedSinceMappingChange)
            .length;
        if (reapplied > 0 || heldBack > 0) {
          extraNotes.add('Mapping v$mappingVersion was applied to $reapplied '
              'unchanged row(s). $heldBack row(s) were edited in TaskFlow '
              'since they were imported, so the new mapping was NOT applied '
              'to them; nothing you changed was overwritten.');
        }
        final unclean = finance != null && !finance.clean;
        if (unclean && !ownerOverride) {
          final same = previous?.finance != null &&
              _fingerprint(previous!.finance!.accounts) ==
                  _fingerprint(finance.accounts);
          if (!same) {
            throw _BlockedByReconciliation(
              FinanceReport(
                accounts: finance.accounts,
                blockedRun: true,
                overrideApplied: false,
              ),
              habits,
            );
          }
          extraNotes.add('WARNING: still unreconciled since run '
              '${previous.runId}: the same account balances do not match '
              'the old app as they did then.');
        }
        final financeReport = finance == null
            ? null
            : FinanceReport(
                accounts: finance.accounts,
                blockedRun: true,
                overrideApplied: unclean && ownerOverride,
              );

        final report = await _buildReport(
          runId: runId,
          status: ImportRunStatus.completed,
          startedAt: startedAt,
          source: source,
          mapped: mappedNow,
          plan: plan!,
          collectionCounts: applied.collections,
          tableCounts: applied.tables,
          archive: archived,
          finance: financeReport,
          habits: habits,
          ledger: ledger,
          writer: writer,
          extraNotes: extraNotes,
        );
        progress?.call(const ImportProgress(ImportPhase.committing, 0, 0));
        check();
        await _putRun(ledger, report, 'completed');
        completed = report;
      });
      return completed!;
    } on ImportCancelled {
      return _terminal(
        ledger,
        runId,
        startedAt,
        source,
        mapped,
        plan,
        archived,
        ImportRunStatus.cancelled,
        const ImportFailure('cancelled', 'The import was cancelled.'),
      );
    } on _BlockedByReconciliation catch (b) {
      return _terminal(
        ledger,
        runId,
        startedAt,
        source,
        mapped,
        plan,
        archived,
        ImportRunStatus.blocked,
        ImportFailure(
          'reconciliationBlocked',
          '${b.finance.blocking.length} account balance(s) do not match the '
              'old app. Review the reconciliation, then import again with the '
              'owner override if the difference is understood.',
        ),
        finance: b.finance,
        habits: b.habits,
      );
    } catch (e) {
      return _terminal(
        ledger,
        runId,
        startedAt,
        source,
        mapped,
        plan,
        archived,
        ImportRunStatus.failed,
        ImportFailure(
          'error',
          'The import failed (${e.runtimeType}); nothing was saved. '
              'Details are not stored because they can contain your data.',
        ),
      );
    }
  }

  // ─── Applying a plan ──────────────────────────────────────────────────

  Future<_Applied> _apply(
    ImportPlan plan, {
    required ImportWriter writer,
    required ImportLedger ledger,
    required String runId,
    required ProgressSink? progress,
    required void Function() check,
  }) async {
    final collections = <String, ActionCounts>{};
    final tables = <String, ActionCounts>{};
    final idMap = Map<String, String>.of(plan.idMap);
    String ref(String table, Object? id) {
      final s = id! as String;
      return idMap[idMapKey(table, s)] ?? s;
    }

    final total = plan.actions.length;
    progress?.call(ImportProgress(ImportPhase.writing, 0, total));

    for (var i = 0; i < total; i++) {
      check();
      final a = plan.actions[i];
      final row = a.row;
      final col =
          collections.putIfAbsent(row.legacyCollection, ActionCounts.new);
      final tab = tables.putIfAbsent(row.table, ActionCounts.new);

      void count(void Function(ActionCounts) f) {
        f(col);
        f(tab);
      }

      switch (a.action) {
        case PlanAction.unchanged:
          count((c) => c.unchanged++);
        case PlanAction.skip:
          count((c) => c.skippedDeleted++);
        case PlanAction.conflict:
          // An edit made before the mapping that fills `legacy_json` was
          // applied: the edit stays, but the export needs the carried fields,
          // so only those (and a missing category) are filled in.
          final lj = row.values['legacyJson'] as String?;
          if (a.reason == PlanReason.editedSinceMappingChange &&
              lj != null &&
              _hasLegacyJson(row.table)) {
            await writer.backfillLegacyJson(
              table: row.table,
              id: a.targetId,
              legacyJson: lj,
              category: row.values['category'] as String?,
            );
          }
          count((c) => c.conflictSkipped++);
        case PlanAction.create ||
              PlanAction.update ||
              PlanAction.reapply ||
              PlanAction.correct:
          try {
            final w = await _write(a, writer, ref);
            if (w.targetId != row.id) {
              idMap[idMapKey(row.table, row.id)] = w.targetId;
            }
            await ledger.put(
              legacyCollection: row.legacyCollection,
              legacyId: row.legacyId,
              targetTable: row.table,
              targetId: w.targetId,
              contentHash: row.contentHash,
              targetHlc: w.hlc,
              runId: runId,
              mappingVersion: mappingVersion,
            );
            switch (a.action) {
              case PlanAction.create:
                count((c) => w.wrote ? c.created++ : c.adopted++);
              case PlanAction.update:
                count((c) => w.wrote ? c.updated++ : c.unchanged++);
              case PlanAction.reapply:
                count((c) => w.wrote ? c.reapplied++ : c.unchanged++);
              default:
                count((c) => c.corrected++);
            }
          } on TombstonedRowException {
            // Deleted after planning (or an id collision with a tombstone):
            // never revived.
            count((c) => c.skippedDeleted++);
          }
      }

      if ((i + 1) % progressEvery == 0 || i + 1 == total) {
        progress?.call(ImportProgress(ImportPhase.writing, i + 1, total));
      }
    }
    return _Applied(collections, tables);
  }

  Future<_Written> _write(
    PlannedAction a,
    ImportWriter w,
    String Function(String table, Object? id) ref,
  ) async {
    final row = a.row;
    final v = row.values;
    final isNew = a.action == PlanAction.create;
    final id = isNew ? row.id : a.targetId;
    final stamp = v['legacyUpdatedAtMillis'] as int?;

    _Written plain(String hlc) => _Written(id, hlc, true);

    switch (row.table) {
      case 'areas':
        return plain(await w.upsertArea(
          id: id,
          name: v['name']! as String,
          colour: v['colour'] as String?,
          icon: v['icon'] as String?,
          position: v['position']! as int,
          archived: v['archived']! as bool,
          description: v['description'] as String?,
          legacyJson: v['legacyJson'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'projects':
        return plain(await w.upsertProject(
          id: id,
          areaId: _ref(ref, 'areas', v['areaId']),
          name: v['name']! as String,
          description: v['description'] as String?,
          colour: v['colour'] as String?,
          position: v['position']! as int,
          status: v['status']! as ProjectStatus,
          icon: v['icon'] as String?,
          legacyJson: v['legacyJson'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'tasks':
        return plain(await w.upsertTask(
          id: id,
          projectId: _ref(ref, 'projects', v['projectId']),
          title: v['title']! as String,
          notes: v['notes'] as String?,
          status: v['status']! as TaskStatus,
          priority: v['priority']! as Priority,
          dueDate: v['dueDate'] as LocalDate?,
          scheduledDate: v['scheduledDate'] as LocalDate?,
          completedAt: v['completedAt'] as int?,
          position: v['position']! as int,
          startDate: v['startDate'] as LocalDate?,
          estimateMinutes: v['estimateMinutes'] as int?,
          isPinned: (v['isPinned'] as bool?) ?? false,
          isTemplate: (v['isTemplate'] as bool?) ?? false,
          category: v['category'] as String?,
          legacyJson: v['legacyJson'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'reminders':
        return plain(await w.upsertReminder(
          id: id,
          taskId: ref('tasks', v['taskId']),
          remindDate: v['remindDate']! as LocalDate,
          remindMinute: v['remindMinute']! as int,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'subtasks':
        return plain(await w.upsertSubtask(
          id: id,
          taskId: ref('tasks', v['taskId']),
          title: v['title']! as String,
          done: v['done']! as bool,
          position: v['position']! as int,
          legacyJson: v['legacyJson'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'tags':
        final e = await w.ensureTag(
          id: id,
          name: v['name']! as String,
          colour: v['colour'] as String?,
          legacyUpdatedAtMillis: stamp,
        );
        return _Written(e.id, e.hlc, e.wrote);
      case 'task_tags':
        final taskId = ref('tasks', v['taskId']);
        final tagId = ref('tags', v['tagId']);
        var linkId = id;
        if (isNew && tagId != v['tagId']) {
          // ensureTag handed back a tag that already existed under another id.
          linkId = derivedLegacyId('taskTag', [taskId, tagId]).toString();
        }
        final e = await w.ensureTaskTag(
          id: linkId,
          taskId: taskId,
          tagId: tagId,
          legacyUpdatedAtMillis: stamp,
        );
        return _Written(e.id, e.hlc, e.wrote);
      case 'habits':
        return plain(await w.upsertHabit(
          id: id,
          name: v['name']! as String,
          colour: v['colour'] as String?,
          icon: v['icon'] as String?,
          scheduleDays: v['scheduleDays']! as String,
          startDate: v['startDate']! as LocalDate,
          shieldsAvailable: v['shieldsAvailable']! as int,
          archived: v['archived']! as bool,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'habit_completions':
        return plain(await w.upsertHabitCompletion(
          id: id,
          habitId: ref('habits', v['habitId']),
          date: v['date']! as LocalDate,
          recordedAt: v['recordedAt']! as int,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'habit_skips':
        return plain(await w.upsertHabitSkip(
          id: id,
          habitId: ref('habits', v['habitId']),
          date: v['date']! as LocalDate,
          reason: v['reason'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'recurrence_rules':
        return plain(await w.upsertRecurrenceRule(
          id: id,
          taskId: ref('tasks', v['taskId']),
          frequency: v['frequency']! as Frequency,
          interval: v['interval']! as int,
          startDate: v['startDate']! as LocalDate,
          endDate: v['endDate'] as LocalDate?,
          endAfterOccurrences: v['endAfterOccurrences'] as int?,
          pausedAt: v['pausedAt'] as int?,
          legacyJson: v['legacyJson'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'recurrence_overrides':
        return plain(await w.upsertRecurrenceOverride(
          id: id,
          ruleId: ref('recurrence_rules', v['ruleId']),
          occurrenceDate: v['occurrenceDate']! as LocalDate,
          rescheduledTo: v['rescheduledTo'] as LocalDate?,
          status: v['status'] as TaskStatus?,
          priority: v['priority'] as Priority?,
          notes: v['notes'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'accounts':
        return plain(await w.upsertAccount(
          id: id,
          name: v['name']! as String,
          kind: v['kind']! as String,
          currency: v['currency']! as Currency,
          openingBalanceMinor: v['openingBalanceMinor']! as int,
          archived: v['archived']! as bool,
          position: v['position']! as int,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'finance_categories':
        return plain(await w.upsertFinanceCategory(
          id: id,
          name: v['name']! as String,
          kind: v['kind']! as String,
          colour: v['colour'] as String?,
          icon: v['icon'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'transactions':
        final accountId = ref('accounts', v['accountId']);
        final categoryId = _ref(ref, 'finance_categories', v['categoryId']);
        if (a.action == PlanAction.correct) {
          final newId =
              correctionId('transactions', a.targetId, row.contentHash);
          final hlc = await w.supersedeTransaction(
            oldId: a.targetId,
            newId: newId,
            accountId: accountId,
            categoryId: categoryId,
            entryType: v['entryType']! as String,
            amountMinor: v['amountMinor']! as int,
            currency: v['currency']! as Currency,
            date: v['date']! as LocalDate,
            description: v['description'] as String?,
            legacyUpdatedAtMillis: stamp,
          );
          return _Written(newId, hlc, true);
        }
        return plain(await w.upsertTransaction(
          id: id,
          accountId: accountId,
          categoryId: categoryId,
          entryType: v['entryType']! as String,
          amountMinor: v['amountMinor']! as int,
          currency: v['currency']! as Currency,
          date: v['date']! as LocalDate,
          description: v['description'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
      case 'transfers':
        final from = ref('accounts', v['fromAccountId']);
        final to = ref('accounts', v['toAccountId']);
        final fee = _ref(ref, 'accounts', v['feeAccountId']);
        if (a.action == PlanAction.correct) {
          final newId = correctionId('transfers', a.targetId, row.contentHash);
          final hlc = await w.supersedeTransfer(
            oldId: a.targetId,
            newId: newId,
            fromAccountId: from,
            toAccountId: to,
            amountMinor: v['amountMinor']! as int,
            currency: v['currency']! as Currency,
            feeMinor: v['feeMinor']! as int,
            feeAccountId: fee,
            date: v['date']! as LocalDate,
            description: v['description'] as String?,
            legacyUpdatedAtMillis: stamp,
          );
          return _Written(newId, hlc, true);
        }
        return plain(await w.upsertTransfer(
          id: id,
          fromAccountId: from,
          toAccountId: to,
          amountMinor: v['amountMinor']! as int,
          currency: v['currency']! as Currency,
          feeMinor: v['feeMinor']! as int,
          feeAccountId: fee,
          date: v['date']! as LocalDate,
          description: v['description'] as String?,
          legacyUpdatedAtMillis: stamp,
        ));
    }
    throw StateError('No writer for table ${row.table}.');
  }

  static String? _ref(
    String Function(String, Object?) ref,
    String table,
    Object? id,
  ) =>
      id == null ? null : ref(table, id);

  // ─── Reconciliation ───────────────────────────────────────────────────

  Future<FinanceReconciliation?> _reconcileFinance(
    MappedDataset mapped,
    ImportLedger ledger,
  ) async {
    final data = mapped.dataset;
    if (data.financeAccounts.isEmpty) return null;

    final records = await ledger.list();
    Set<String> targets(String table) => {
          for (final r in records)
            if (r.targetTable == table) r.targetId,
        };
    final accountIds = targets('accounts');
    final stored = await ImportReadback(db).importedLedger(
      accountIds: accountIds,
      transactionIds: targets('transactions'),
      transferIds: targets('transfers'),
    );

    final tf = <String, int>{};
    for (final id in accountIds) {
      try {
        tf[id] = stored.balanceOf(id).minorUnits;
      } on ArgumentError {
        // Not live (deleted in TaskFlow): not part of this reconciliation.
      }
    }

    final live = [
      for (final a in data.financeAccounts)
        if (tf.containsKey(mapped.finance.accountIdByLegacyId[a.id])) a,
    ];
    return reconcileFinance(
      accounts: live,
      transactions: data.financeTransactions,
      transfers: data.financeTransfers,
      plan: mapped.finance,
      tfBalanceMinorByAccountId: tf,
    );
  }

  Future<List<HabitStreakLine>> _habitLines(
    MappedDataset mapped,
    LocalDate today,
  ) async {
    final legacy = mapped.habits.legacyStreaks;
    if (legacy.isEmpty) return const [];
    final facts = await ImportReadback(db).habitFacts(legacy.keys.toSet());
    final lines = <HabitStreakLine>[];
    for (final id in legacy.keys.toList()..sort()) {
      final f = facts[id];
      if (f == null) continue;
      int? current;
      int? longest;
      try {
        final days = {for (final c in f.scheduleDays.split('')) int.parse(c)};
        final schedule = days.length == 7
            ? const HabitSchedule.daily()
            : HabitSchedule.onWeekdays(days);
        final result = StreakCalculator(
          schedule: schedule,
          completions: f.completions,
          skips: f.skips,
          startedOn: f.startDate,
        ).calculate(today: today, availableShields: f.shieldsAvailable);
        current = result.current;
        longest = result.longest;
      } on Object {
        // Informational only: a habit the calculator cannot read is blank.
      }
      lines.add(HabitStreakLine(
        habitId: id,
        legacyStreak: legacy[id]!.streak,
        legacyLongest: legacy[id]!.longestStreak,
        tfCurrent: current,
        tfLongest: longest,
      ));
    }
    return lines;
  }

  Future<_PreviousRun?> _previousCompleted(ImportLedger ledger) async {
    for (final r in await ledger.listRuns()) {
      if (r.status != 'completed') continue;
      try {
        return _PreviousRun(
          r.id,
          r.mappingVersion,
          ImportReport.fromJsonString(r.reportJson).finance,
        );
      } on Object {
        return _PreviousRun(r.id, r.mappingVersion, null);
      }
    }
    return null;
  }

  static String _fingerprint(List<AccountReconciliation> accounts) {
    final parts = [
      for (final a in accounts)
        if (a.blocking) '${a.newAccountId}|${a.status.name}|${a.tfMinor}',
    ]..sort();
    return parts.join(';');
  }

  // ─── Reports ──────────────────────────────────────────────────────────

  Future<void> _putRun(
    ImportLedger ledger,
    ImportReport report,
    String dbStatus,
  ) =>
      ledger.putRun(
        id: report.runId,
        startedAt: report.startedAtMillis,
        finishedAt: report.finishedAtMillis,
        sourceSha256: report.sourceSha256,
        sourceExportedAt: report.sourceExportedAt,
        sourceVersion: report.sourceVersion,
        mappingVersion: report.mappingVersion,
        status: dbStatus,
        reportJson: report.toJsonString(),
      );

  Future<ImportReport> _terminal(
    ImportLedger ledger,
    String runId,
    int startedAt,
    LegacySource source,
    MappedDataset? mapped,
    ImportPlan? plan,
    ArchivedSource? archived,
    ImportRunStatus status,
    ImportFailure failure, {
    FinanceReport? finance,
    List<HabitStreakLine> habits = const [],
  }) async {
    ImportReport report;
    try {
      report = await _buildReport(
        runId: runId,
        status: status,
        startedAt: startedAt,
        source: source,
        mapped: mapped,
        plan: plan,
        collectionCounts: plan?.collectionCounts ?? const {},
        tableCounts: plan?.tableCounts ?? const {},
        archive: archived,
        finance: finance,
        habits: habits,
        ledger: ledger,
        writer: ImportWriter(db, sync),
        failure: failure,
      );
    } catch (_) {
      // Even the read-back failed (a broken database): report from the plan.
      report = await _buildReport(
        runId: runId,
        status: status,
        startedAt: startedAt,
        source: source,
        mapped: mapped,
        plan: plan,
        collectionCounts: plan?.collectionCounts ?? const {},
        tableCounts: plan?.tableCounts ?? const {},
        archive: archived,
        finance: null,
        habits: const [],
        ledger: null,
        writer: null,
        failure: failure,
      );
    }
    try {
      await _putRun(
        ledger,
        report,
        status == ImportRunStatus.cancelled ? 'cancelled' : 'failed',
      );
    } catch (_) {
      // The attempt could not be recorded; the report still goes back.
    }
    return report;
  }

  Future<ImportReport> _buildReport({
    required String runId,
    required ImportRunStatus status,
    required int startedAt,
    required LegacySource source,
    required MappedDataset? mapped,
    required ImportPlan? plan,
    required Map<String, ActionCounts> collectionCounts,
    required Map<String, ActionCounts> tableCounts,
    required ArchivedSource? archive,
    required FinanceReport? finance,
    required List<HabitStreakLine> habits,
    required ImportLedger? ledger,
    required ImportWriter? writer,
    ImportFailure? failure,
    List<String> extraNotes = const [],
  }) async {
    final dataset = mapped?.dataset;
    final collections = <CollectionReport>[];
    for (final key in legacyCollectionKeys) {
      final read = source.collection(key).length;
      final phase = deferredPhase[key];
      if (phase != null || dataset == null) {
        collections.add(CollectionReport(
          key: key,
          read: read,
          mapped: 0,
          counts: ActionCounts(),
          deferredToPhase: phase,
        ));
        continue;
      }
      final counters = mapped!.counters[key];
      collections.add(CollectionReport(
        key: key,
        read: read,
        mapped: counters?.mapped ?? 0,
        counts: collectionCounts[key] ?? ActionCounts(),
        collapsedDuplicates: counters?.collapsedDuplicates ?? 0,
        skippedOrphans: counters?.skippedOrphans ?? 0,
        skippedInvalid:
            (counters?.skippedInvalid ?? 0) + (dataset.nonObjectRows[key] ?? 0),
      ));
    }

    final known = legacyCollectionKeys.toSet();
    final derived = [
      for (final e
          in (collectionCounts.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key))))
        if (!known.contains(e.key))
          CollectionReport(
            key: e.key,
            read: e.value.total,
            mapped: e.value.total,
            counts: e.value,
            derived: true,
          ),
    ];

    final tables = <TableReport>[];
    if (plan != null && ledger != null && writer != null) {
      final live = await writer.liveCounts();
      final records = await ledger.list();
      final order = <String>[];
      final plannedPer = <String, int>{};
      for (final a in plan.actions) {
        if (!plannedPer.containsKey(a.row.table)) order.add(a.row.table);
        plannedPer[a.row.table] = (plannedPer[a.row.table] ?? 0) + 1;
      }
      for (final t in order) {
        final states = await ledger.targetStates(t);
        final imported = {
          for (final r in records)
            if (r.targetTable == t) r.targetId,
        }.where((id) => states[id] != null && !states[id]!.deleted).length;
        tables.add(TableReport(
          table: t,
          planned: plannedPer[t]!,
          live: live[t] ?? 0,
          importedLive: imported,
          counts: tableCounts[t] ?? ActionCounts(),
        ));
      }
    }

    final warnings = mapped?.warnings ?? const <MappingWarning>[];
    final totals = <String, int>{};
    for (final w in warnings) {
      totals[w.code] = (totals[w.code] ?? 0) + 1;
    }

    final missing = <String, MissingSummary>{};
    if (plan != null) {
      final byCollection = <String, List<String>>{};
      for (final m in plan.missingFromSource) {
        (byCollection[m.legacyCollection] ??= []).add(m.legacyId);
      }
      for (final k in byCollection.keys.toList()..sort()) {
        final ids = byCollection[k]!..sort();
        missing[k] = MissingSummary(
          ids.length,
          ids.take(ImportReport.maxMissingSamples).toList(),
        );
      }
    }

    final gaps = <String, int>{};
    final quirks = <String, int>{};
    for (final e in (mapped?.extras ?? const <String, int>{}).entries) {
      if (e.key.startsWith('gap.')) {
        gaps[e.key.substring(4)] = e.value;
      } else {
        quirks[e.key] = e.value;
      }
    }

    final notes = <String>[];
    final attachments = source.collection('attachments').length;
    if (attachments > 0) {
      notes.add('$attachments attachment rows were in the file, but the old '
          'app\'s export does not contain the files themselves: 0 bytes can '
          'be recovered.');
    }
    final unbalanced = [
      for (final c in collections)
        if (!c.balanced) c.key,
    ];
    if (unbalanced.isNotEmpty) {
      notes.add('The counts for ${unbalanced.join(', ')} do not add up. '
          'This is a bug in the importer; report it.');
    }

    final idCollisions = <String, int>{};
    for (final w in warnings) {
      if (w.code == 'id_collision') {
        idCollisions[w.collection] = (idCollisions[w.collection] ?? 0) + 1;
      }
    }

    final settings = source.settings;
    return ImportReport(
      runId: runId,
      status: status,
      applied: status == ImportRunStatus.completed,
      startedAtMillis: startedAt,
      finishedAtMillis: sync.nowMillis,
      sourceSha256: source.sha256,
      sourceBytes: source.byteLength,
      sourceWasGzip: source.wasGzip,
      sourceVersion: source.version,
      sourceExportedAt: source.exportedAt,
      mappingVersion: mappingVersion,
      archive: archive,
      failure: failure,
      collections: collections,
      derived: derived,
      tables: tables,
      finance: finance,
      habits: habits,
      warnings: warnings.take(ImportReport.maxWarnings).toList(),
      warningTotals: totals,
      missingFromSource: missing,
      gaps: gaps,
      quirks: quirks,
      notes: [...notes, ...extraNotes],
      idCollisions: idCollisions,
      settingsKeys: settings?.length,
      unknownTopLevelKeys: source.unknownTopLevelKeys,
    );
  }
}

final class _PreviousRun {
  const _PreviousRun(this.runId, this.mappingVersion, this.finance);

  final String runId;
  final int mappingVersion;
  final FinanceReport? finance;
}

final class _Written {
  const _Written(this.targetId, this.hlc, this.wrote);

  final String targetId;
  final String hlc;
  final bool wrote;
}

final class _Applied {
  const _Applied(this.collections, this.tables);

  final Map<String, ActionCounts> collections;
  final Map<String, ActionCounts> tables;
}

/// Thrown to roll back the dry run's trial transaction.
final class _DryRunRollback implements Exception {
  const _DryRunRollback();
}

final class _BlockedByReconciliation implements Exception {
  const _BlockedByReconciliation(this.finance, this.habits);

  final FinanceReport finance;
  final List<HabitStreakLine> habits;
}

bool _hasLegacyJson(String table) => const {
      'tasks',
      'projects',
      'areas',
      'subtasks',
      'recurrence_rules',
    }.contains(table);
