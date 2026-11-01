/// Settings > Data and backup > Import (S-90 import section).
///
/// The full S-91 conflict-resolution modal is not part of P0: the importer
/// applies one fixed rule set (plan 2.G) and never asks for a strategy. What
/// S-91 shows before applying (counts, export date, version) is the review
/// step here; deferred to P1 with the strategy chooser.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_import/tf_import.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import 'confirm_dialog.dart';
import '../../../di/data_busy.dart';
import 'formatting.dart';
import 'import_controller.dart';
import 'import_views.dart';
import 'shared_widgets.dart';

class ImportSection extends ConsumerWidget {
  const ImportSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(importControllerProvider);
    final controller = ref.read(importControllerProvider.notifier);
    // Another operation (a restore, a backup) is running: every action here
    // waits. Our own work shows its progress and Cancel instead.
    final locked = ref.watch(dataBusyProvider) != null;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SubHeading(l10n.importSectionTitle),
        const SizedBox(height: TfSpacing.s4),
        switch (state) {
          ImportIdle() => _Idle(controller: controller, locked: locked),
          ImportReading() => ProgressBlock(
              title: l10n.importReading,
              caption: '',
            ),
          ImportFileError(:final kind) => _FileError(
              kind: kind,
              controller: controller,
              locked: locked,
            ),
          ImportPlanning(:final progress) => ProgressBlock(
              title: l10n.importCheckingTitle,
              caption: _progressCaption(l10n, progress),
              fraction: progress?.fraction,
              cancelLabel: l10n.importCancel,
              onCancel: controller.cancel,
            ),
          ImportReview() => _Review(
              state: state,
              controller: controller,
              locked: locked,
            ),
          ImportRunning(:final progress) => ProgressBlock(
              title: l10n.importRunningTitle,
              caption: _progressCaption(l10n, progress),
              fraction: progress?.fraction,
              cancelLabel: l10n.importCancel,
              onCancel: controller.cancel,
            ),
          ImportBlocked() => _Blocked(
              state: state,
              controller: controller,
              locked: locked,
            ),
          ImportRunFailed() => _RunFailed(controller: controller),
          ImportFinished() => _Finished(state: state, controller: controller),
        },
      ],
    );
  }
}

String _progressCaption(AppLocalizations l10n, ImportProgress? p) {
  if (p == null) return '';
  final phase = switch (p.phase) {
    ImportPhase.planning => l10n.importPhasePlanning,
    ImportPhase.archiving => l10n.importPhaseArchiving,
    ImportPhase.writing => l10n.importPhaseWriting,
    ImportPhase.reconciling => l10n.importPhaseReconciling,
    ImportPhase.committing => l10n.importPhaseCommitting,
  };
  return p.total > 0
      ? '$phase · ${l10n.importProgressCount(p.done, p.total)}'
      : phase;
}

class _Idle extends StatelessWidget {
  const _Idle({required this.controller, required this.locked});

  final ImportController controller;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.importIntro, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: TfSpacing.s5),
        TfButton.primary(
          label: l10n.importChooseButton,
          onPressed: locked
              ? null
              : () => unawaited(
                    controller.chooseFile(dialogTitle: l10n.importPickerTitle),
                  ),
        ),
      ],
    );
  }
}

class _FileError extends StatelessWidget {
  const _FileError({
    required this.kind,
    required this.controller,
    required this.locked,
  });

  final LegacyFormatKind? kind;
  final ImportController controller;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InlineNotice(
          isError: true,
          text: '${legacyFormatMessage(l10n, kind)} '
              '${l10n.importErrNothingChanged}',
        ),
        const SizedBox(height: TfSpacing.s5),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.primary(
              label: l10n.importChooseAnother,
              onPressed: locked
                  ? null
                  : () => unawaited(
                        controller.chooseFile(
                          dialogTitle: l10n.importPickerTitle,
                        ),
                      ),
            ),
            TfButton.tertiary(
              label: l10n.importBlockedClose,
              onPressed: controller.reset,
            ),
          ],
        ),
      ],
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({
    required this.state,
    required this.controller,
    required this.locked,
  });

  final ImportReview state;
  final ImportController controller;
  final bool locked;

  Future<void> _confirm(BuildContext context) async {
    final l10n = context.l10n;
    var created = 0;
    var updated = 0;
    for (final c in state.plan.tableCounts.values) {
      created += c.created;
      updated += c.updated + c.corrected;
    }
    final ok = await showConfirmDialog(
      context,
      title: l10n.importConfirmTitle,
      body: l10n.importConfirmBody(created, updated),
      confirmLabel: l10n.importConfirmButton,
    );
    if (ok) await controller.run();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final session = state.session;
    final pre = session.preflight;
    final plan = state.plan;
    final warnings = plan.mapped.warnings;
    final exported = pre.exportedAt == null
        ? null
        : DateTime.tryParse(pre.exportedAt!)?.toLocal();
    final deferredRows = pre.deferred.values.fold<int>(0, (a, b) => a + b.$1);

    final facts = <String>[
      l10n.importFileLine(session.fileName, formatBytes(l10n, pre.byteLength)),
      l10n.importReadCount(pre.totalRows),
      if (exported != null) l10n.importExportedOn(exported),
      l10n.importExportVersion(pre.version),
    ];

    final Widget headline;
    final Widget body;
    if (state.nothingToWrite) {
      headline = Text(
        state.allUnchanged
            ? l10n.importAllUnchangedTitle
            : l10n.importNothingNewTitle,
        style: theme.textTheme.titleLarge,
      );
      body = Text(
        state.allUnchanged
            ? l10n.importAllUnchangedBody(plan.actions.length)
            : l10n.importNothingNewBody,
        style: theme.textTheme.bodyLarge,
      );
    } else {
      headline =
          Text(l10n.importReviewTitle, style: theme.textTheme.titleLarge);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SubHeading(l10n.importChangesTitle),
          TableCountsList(rows: plan.tableCounts),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        headline,
        const SizedBox(height: TfSpacing.s3),
        for (final f in facts)
          Text(
            f,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        const SizedBox(height: TfSpacing.s5),
        body,
        if (!state.nothingToWrite && plan.finance != null) ...[
          const SizedBox(height: TfSpacing.s5),
          SubHeading(l10n.reconTitle),
          ReconciliationList(
            accounts: plan.finance!.accounts,
            names: session.accountNames,
          ),
        ],
        if (!state.allUnchanged) ...[
          const SizedBox(height: TfSpacing.s5),
          WarningsSummary(total: warnings.length, warnings: warnings),
        ],
        if (plan.missingFromSource.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s4),
          Text(
            l10n.importMissingFromFile(plan.missingFromSource.length),
            style: theme.textTheme.bodyMedium,
          ),
        ],
        if (deferredRows > 0) ...[
          const SizedBox(height: TfSpacing.s4),
          Text(
            l10n.importDeferred(deferredRows),
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        ],
        const SizedBox(height: TfSpacing.s6),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            if (state.nothingToWrite)
              TfButton.primary(
                label: l10n.importDoneButton,
                onPressed: controller.reset,
              )
            else ...[
              TfButton.primary(
                label: l10n.importConfirmButton,
                onPressed: locked ? null : () => unawaited(_confirm(context)),
              ),
              TfButton.tertiary(
                label: l10n.dialogCancel,
                onPressed: controller.reset,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _Blocked extends StatelessWidget {
  const _Blocked({
    required this.state,
    required this.controller,
    required this.locked,
  });

  final ImportBlocked state;
  final ImportController controller;
  final bool locked;

  Future<void> _override(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.importOverrideTitle,
      body: l10n.importOverrideBody,
      confirmLabel: l10n.importOverrideConfirm,
      destructive: true,
      acknowledgement: l10n.importOverrideAck,
      disabledReason: l10n.importOverrideDisabledReason,
    );
    if (ok) await controller.runWithOverride();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final accounts = state.finance.accounts;
    final blocking = accounts.where((a) => a.blocking).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          header: true,
          child: Text(
            l10n.importBlockedTitle,
            style: theme.textTheme.titleLarge?.copyWith(color: c.dangerText),
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(
          l10n.importBlockedBody(blocking),
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(l10n.importBlockedHelp, style: theme.textTheme.bodyMedium),
        const SizedBox(height: TfSpacing.s5),
        SubHeading(l10n.reconTitle),
        ReconciliationList(
          accounts: accounts,
          names: state.session.accountNames,
        ),
        const SizedBox(height: TfSpacing.s5),
        // The safe action is the prominent one; going on is a quiet, separate
        // choice that opens its own confirmation.
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.primary(
              label: l10n.importBlockedClose,
              onPressed: controller.reset,
            ),
            TfButton.tertiary(
              label: l10n.importOverrideButton,
              onPressed: locked ? null : () => unawaited(_override(context)),
            ),
          ],
        ),
      ],
    );
  }
}

class _RunFailed extends StatelessWidget {
  const _RunFailed({required this.controller});

  final ImportController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          header: true,
          child: Text(
            l10n.importRunFailedTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        InlineNotice(isError: true, text: l10n.importRunFailedBody),
        const SizedBox(height: TfSpacing.s5),
        TfButton.primary(
          label: l10n.importDoneButton,
          onPressed: controller.reset,
        ),
      ],
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({required this.state, required this.controller});

  final ImportFinished state;
  final ImportController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final report = state.report;
    final (title, body, isError) = switch (report.status) {
      ImportRunStatus.completed => (
          l10n.importResultDoneTitle,
          l10n.importResultDoneBody,
          false,
        ),
      ImportRunStatus.cancelled => (
          l10n.importResultCancelledTitle,
          l10n.importResultCancelledBody,
          false,
        ),
      _ => (
          l10n.importResultFailedTitle,
          l10n.importResultFailedBody,
          true,
        ),
    };
    final tableRows = {for (final t in report.tables) t.table: t.counts};
    final accounts = report.finance?.accounts ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          header: true,
          child: Text(title, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: TfSpacing.s3),
        InlineNotice(text: body, isError: isError),
        if (report.applied) ...[
          const SizedBox(height: TfSpacing.s5),
          SubHeading(l10n.importRecordsTitle),
          TableCountsList(rows: tableRows),
          if (accounts.isNotEmpty) ...[
            const SizedBox(height: TfSpacing.s5),
            SubHeading(l10n.reconTitle),
            ReconciliationList(
              accounts: accounts,
              names: state.session.accountNames,
            ),
          ],
          const SizedBox(height: TfSpacing.s5),
          WarningsSummary(
            total: report.totalWarnings,
            warnings: report.warnings,
          ),
        ],
        const SizedBox(height: TfSpacing.s6),
        SaveReportButtons(report: report),
        const SizedBox(height: TfSpacing.s5),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TfButton.primary(
            label: l10n.importDoneButton,
            onPressed: controller.reset,
          ),
        ),
      ],
    );
  }
}
