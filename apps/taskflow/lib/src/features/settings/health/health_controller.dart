/// The state behind Database health (S-95): the integrity check with its real
/// progress, compacting, and "back up now".
///
/// Counts, file size and the last backup are plain providers (each fails on
/// its own); only the actions live here. Compacting is offered only when it is
/// safe, and the rule is in [HealthViewState.compactBlock], not in a widget, so
/// a test can state it.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../../di/data_busy.dart';
import '../../../di/health_providers.dart';
import '../data_backup/backup_controller.dart';
import 'table_groups.dart';

enum CheckPhase { idle, running, done, failed }

/// Why compacting is not offered right now, or [none].
enum CompactBlock { none, needsCheck, problems, busy }

enum HealthNotice {
  backedUp,
  backupFailed,
  compacted,
  compactFailed,
}

final class HealthViewState {
  const HealthViewState({
    this.phase = CheckPhase.idle,
    this.stepsDone = 0,
    this.stepsTotal = 0,
    this.report,
    this.compacting = false,
    this.notice,
  });

  final CheckPhase phase;
  final int stepsDone;
  final int stepsTotal;

  /// The newest finished check, kept until another one finishes. A check that
  /// failed to finish clears it: an old "all clear" must not outlive a check
  /// that could not confirm it.
  final IntegrityReport? report;
  final bool compacting;
  final HealthNotice? notice;

  /// The affected table groups of a report with broken links, as group keys.
  List<HealthGroup> get brokenGroups {
    final r = report;
    if (r == null) return const [];
    final groups = <HealthGroup>{
      for (final t in r.brokenLinks.keys) healthGroupOf(t),
    };
    return [
      for (final g in HealthGroup.values)
        if (groups.contains(g)) g,
    ];
  }

  /// Compacting is safe only after a check that found nothing, with nothing
  /// else working on the database.
  CompactBlock compactBlock({required bool otherOperationRunning}) {
    if (otherOperationRunning || compacting) return CompactBlock.busy;
    if (phase == CheckPhase.running) return CompactBlock.busy;
    final r = report;
    if (phase != CheckPhase.done || r == null) return CompactBlock.needsCheck;
    if (!r.isHealthy) return CompactBlock.problems;
    return CompactBlock.none;
  }

  HealthViewState copyWith({
    CheckPhase? phase,
    int? stepsDone,
    int? stepsTotal,
    Object? report = _keep,
    bool? compacting,
    Object? notice = _keep,
  }) =>
      HealthViewState(
        phase: phase ?? this.phase,
        stepsDone: stepsDone ?? this.stepsDone,
        stepsTotal: stepsTotal ?? this.stepsTotal,
        report:
            identical(report, _keep) ? this.report : report as IntegrityReport?,
        compacting: compacting ?? this.compacting,
        notice:
            identical(notice, _keep) ? this.notice : notice as HealthNotice?,
      );
}

const Object _keep = Object();

class HealthController extends Notifier<HealthViewState> {
  @override
  HealthViewState build() => const HealthViewState();

  void clearNotice() => state = state.copyWith(notice: null);

  Future<void> runCheck() async {
    if (state.phase == CheckPhase.running || state.compacting) return;
    state = state.copyWith(
      phase: CheckPhase.running,
      stepsDone: 0,
      stepsTotal: 0,
      notice: null,
    );
    try {
      final report = await ref.read(integrityRunnerProvider)((done, total) {
        state = state.copyWith(stepsDone: done, stepsTotal: total);
      });
      state = state.copyWith(phase: CheckPhase.done, report: report);
    } on Object {
      state = state.copyWith(phase: CheckPhase.failed, report: null);
    }
  }

  Future<void> compact() async {
    final block = state.compactBlock(
      otherOperationRunning: ref.read(dataBusyProvider) != null,
    );
    if (block != CompactBlock.none) return;
    state = state.copyWith(compacting: true, notice: null);
    try {
      final ran = await ref.read(compactRunnerProvider)();
      state = state.copyWith(
        compacting: false,
        notice: ran ? HealthNotice.compacted : HealthNotice.compactFailed,
      );
      if (ran) ref.invalidate(databaseFileSizeProvider);
    } on Object {
      state = state.copyWith(
        compacting: false,
        notice: HealthNotice.compactFailed,
      );
    }
  }

  /// The same backup as Data and backup's button, so the two cannot differ.
  Future<void> backUpNow() async {
    final backup = ref.read(backupControllerProvider.notifier);
    await backup.backUpNow();
    final notice = ref.read(backupControllerProvider).notice;
    state = state.copyWith(
      notice: notice == null || notice.kind != BackupNoticeKind.backedUp
          ? HealthNotice.backupFailed
          : HealthNotice.backedUp,
    );
  }
}

final healthControllerProvider =
    NotifierProvider.autoDispose<HealthController, HealthViewState>(
  HealthController.new,
);
