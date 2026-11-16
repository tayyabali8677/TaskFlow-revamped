/// Settings > Database health (S-95): what the database holds, how big the
/// file is, when the last backup was made, a check for damage with real
/// progress, and compacting when it is safe.
///
/// Every block reads its own provider and fails on its own, so a database that
/// is too damaged to count its rows can still be backed up from here. Nothing
/// on this page shows an exception: findings are counts, groups and advice.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/data_busy.dart';
import '../../../di/health_providers.dart';
import '../../../l10n/l10n.dart';
import '../data_backup/backup_controller.dart';
import '../data_backup/formatting.dart';
import '../settings_page.dart';
import 'health_controller.dart';
import 'table_groups.dart';

String healthGroupLabel(AppLocalizations l10n, HealthGroup g) => switch (g) {
      HealthGroup.tasks => l10n.dbhGroupTasks,
      HealthGroup.organise => l10n.dbhGroupOrganise,
      HealthGroup.time => l10n.dbhGroupTime,
      HealthGroup.habits => l10n.dbhGroupHabits,
      HealthGroup.wellness => l10n.dbhGroupWellness,
      HealthGroup.notes => l10n.dbhGroupNotes,
      HealthGroup.money => l10n.dbhGroupMoney,
      HealthGroup.system => l10n.dbhGroupSystem,
      HealthGroup.other => l10n.dbhGroupOther,
    };

class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);

    // Results of the actions arrive as one toast each.
    ref.listen<HealthNotice?>(
      healthControllerProvider.select((s) => s.notice),
      (_, notice) {
        if (notice == null) return;
        final scope = TfOverlayScope.maybeOf(context);
        final ok =
            notice == HealthNotice.backedUp || notice == HealthNotice.compacted;
        scope?.showToast(
          TfToastData(
            message: switch (notice) {
              HealthNotice.backedUp => l10n.dbhBackupDone,
              HealthNotice.backupFailed => l10n.dbhBackupFailed,
              HealthNotice.compacted => l10n.dbhCompactDone,
              HealthNotice.compactFailed => l10n.dbhCompactFailed,
            },
            dismissLabel: l10n.commonDismiss,
            kind: ok ? TfToastKind.success : TfToastKind.error,
          ),
        );
        ref.read(healthControllerProvider.notifier).clearNotice();
      },
    );

    return SettingsPage(
      listKey: const ValueKey('health-screen'),
      title: l10n.dbhTitle,
      backLabel: l10n.dbhBack,
      children: [
        Text(
          l10n.dbhIntro,
          style: theme.textTheme.bodyLarge?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s5),
        const _Overview(),
        const _Contents(),
        const _BackupBlock(),
        const _CheckBlock(),
        const _CompactBlock(),
      ],
    );
  }
}

class _Overview extends ConsumerWidget {
  const _Overview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final schema = ref.watch(schemaVersionProvider);
    final size = ref.watch(databaseFileSizeProvider);

    final Widget body;
    if (schema.hasError) {
      body = TfErrorState.component(
        title: l10n.dbhOverviewFailedTitle,
        message: l10n.dbhOverviewFailedBody,
        retryLabel: l10n.dbhRetry,
        onRetry: () {
          ref
            ..invalidate(databaseHealthProvider)
            ..invalidate(schemaVersionProvider)
            ..invalidate(databaseFileSizeProvider);
        },
      );
    } else if (schema.isLoading && !schema.hasValue) {
      body = TfSkeleton(
        semanticLabel: l10n.dbhOverviewTitle,
        child: const TfSkeletonBlock(height: 40),
      );
    } else {
      final bytes = size.asData?.value;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.dbhSchemaLine(schema.requireValue),
            style: theme.textTheme.bodyLarge,
          ),
          Text(
            size.isLoading
                ? ''
                : bytes == null
                    ? l10n.dbhSizeUnknown
                    : l10n.dbhSizeLine(formatBytes(l10n, bytes)),
            style: theme.textTheme.bodyLarge,
          ),
        ],
      );
    }
    return SettingsBlock(title: l10n.dbhOverviewTitle, child: body);
  }
}

class _Contents extends ConsumerWidget {
  const _Contents();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final counts = ref.watch(tableCountsProvider);

    final Widget body;
    if (counts.hasError) {
      body = TfErrorState.component(
        title: l10n.dbhContentsFailedTitle,
        message: l10n.dbhContentsFailedBody,
        retryLabel: l10n.dbhRetry,
        onRetry: () => ref.invalidate(tableCountsProvider),
      );
    } else if (!counts.hasValue) {
      body = TfSkeleton(
        semanticLabel: l10n.dbhContentsLoading,
        child: const Column(
          children: [
            TfSkeletonBlock(height: 16),
            SizedBox(height: TfSpacing.s3),
            TfSkeletonBlock(height: 16),
            SizedBox(height: TfSpacing.s3),
            TfSkeletonBlock(height: 16),
          ],
        ),
      );
    } else {
      final groups = groupCounts(counts.requireValue);
      body = groups.isEmpty
          ? Text(l10n.dbhContentsEmpty, style: theme.textTheme.bodyLarge)
          : Column(
              children: [
                for (final g in groups)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                healthGroupLabel(l10n, g.group),
                                style: theme.textTheme.bodyLarge,
                              ),
                              if (g.deleted > 0)
                                Text(
                                  l10n.dbhContentsDeleted(g.deleted),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: c.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: TfSpacing.s4),
                        Text(
                          l10n.dbhContentsRow(g.live),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
    }
    return SettingsBlock(title: l10n.dbhContentsTitle, child: body);
  }
}

class _BackupBlock extends ConsumerWidget {
  const _BackupBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = ref.watch(backupStatusProvider);
    final busy = ref.watch(dataBusyProvider);
    final backingUp = busy == DataOperation.backingUp;

    final Widget line;
    if (status.hasError) {
      line = TfErrorState.component(
        title: l10n.dbhBackupStatusFailedTitle,
        retryLabel: l10n.dbhRetry,
        onRetry: () => ref.invalidate(backupStatusProvider),
      );
    } else if (!status.hasValue) {
      line = TfSkeleton(
        semanticLabel: l10n.dbhBackupTitle,
        child: const TfSkeletonBlock(height: 16),
      );
    } else {
      final last = status.requireValue.lastSuccess;
      line = Text(
        last == null
            ? l10n.backupNever
            : l10n.backupLastBackup(DateTime(last.year, last.month, last.day)),
        style: theme.textTheme.bodyLarge,
      );
    }
    return SettingsBlock(
      title: l10n.dbhBackupTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          line,
          const SizedBox(height: TfSpacing.s3),
          TfButton.primary(
            label: backingUp ? l10n.dbhBackupBusy : l10n.dbhBackupNow,
            onPressed: busy != null
                ? null
                : () => ref.read(healthControllerProvider.notifier).backUpNow(),
          ),
        ],
      ),
    );
  }
}

class _CheckBlock extends ConsumerWidget {
  const _CheckBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final view = ref.watch(healthControllerProvider);
    final controller = ref.read(healthControllerProvider.notifier);
    final report = view.report;

    final children = <Widget>[];
    switch (view.phase) {
      case CheckPhase.running:
        final total = view.stepsTotal;
        children.add(
          Semantics(
            liveRegion: true,
            label: total == 0
                ? l10n.dbhCheckBusyLabel
                : l10n.dbhCheckRunning(view.stepsDone, total),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(
                    value: total == 0 ? null : view.stepsDone / total,
                    color: c.accentFill,
                    backgroundColor: c.surfaceSubtle,
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  Text(
                    total == 0
                        ? l10n.dbhCheckBusyLabel
                        : l10n.dbhCheckRunning(view.stepsDone, total),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case CheckPhase.failed:
        children.add(
          TfErrorState.component(
            title: l10n.dbhCheckFailedTitle,
            message: l10n.dbhCheckFailedBody,
            retryLabel: l10n.dbhRetry,
            onRetry: controller.runCheck,
          ),
        );
      case CheckPhase.done when report != null:
        if (report.isHealthy) {
          children.add(
            TfValidationMessage(
              kind: TfValidationKind.success,
              message: l10n.dbhCheckHealthy,
            ),
          );
        } else {
          if (report.structureProblems > 0) {
            children.add(
              TfValidationMessage(
                kind: TfValidationKind.error,
                message: l10n.dbhCheckStructure(report.structureProblems),
              ),
            );
          }
          if (report.brokenLinkCount > 0) {
            children
              ..add(
                TfValidationMessage(
                  kind: TfValidationKind.warning,
                  message: l10n.dbhCheckLinks(report.brokenLinkCount),
                ),
              )
              ..add(
                Padding(
                  padding: const EdgeInsets.only(top: TfSpacing.s2),
                  child: Text(
                    l10n.dbhCheckLinksIn(
                      view.brokenGroups
                          .map((g) => healthGroupLabel(l10n, g))
                          .join(', '),
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              )
              ..add(
                Text(
                  l10n.dbhCheckLinksAdvice,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              );
          }
        }
      default:
        break;
    }

    final running = view.phase == CheckPhase.running;
    return SettingsBlock(
      title: l10n.dbhCheckTitle,
      body: l10n.dbhCheckBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TfButton.secondary(
            label: view.phase == CheckPhase.idle
                ? l10n.dbhCheckRun
                : l10n.dbhCheckRunAgain,
            onPressed: running || view.compacting ? null : controller.runCheck,
          ),
          if (children.isNotEmpty) const SizedBox(height: TfSpacing.s3),
          ...children,
        ],
      ),
    );
  }
}

class _CompactBlock extends ConsumerWidget {
  const _CompactBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final view = ref.watch(healthControllerProvider);
    final busy = ref.watch(dataBusyProvider);
    final block = view.compactBlock(otherOperationRunning: busy != null);
    final reason = switch (block) {
      CompactBlock.none => null,
      CompactBlock.needsCheck => l10n.dbhCompactNeedsCheck,
      CompactBlock.problems => l10n.dbhCompactProblems,
      CompactBlock.busy => l10n.dbhCompactBusy,
    };

    Future<void> run() async {
      final ok = await showTfConfirmDialog(
        context,
        title: l10n.dbhCompactConfirmTitle,
        message: l10n.dbhCompactConfirmBody,
        confirmLabel: l10n.dbhCompactConfirm,
        cancelLabel: l10n.dbhCompactCancel,
      );
      if (ok) {
        await ref.read(healthControllerProvider.notifier).compact();
      }
    }

    return SettingsBlock(
      title: l10n.dbhCompactTitle,
      body: l10n.dbhCompactBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (view.compacting)
            Semantics(
              liveRegion: true,
              label: l10n.dbhCompactRunning,
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      color: c.accentFill,
                      backgroundColor: c.surfaceSubtle,
                    ),
                    const SizedBox(height: TfSpacing.s2),
                    Text(l10n.dbhCompactRunning),
                  ],
                ),
              ),
            )
          else ...[
            TfButton.secondary(
              label: l10n.dbhCompactRun,
              onPressed: block == CompactBlock.none ? run : null,
              disabledReason: reason,
            ),
            if (reason != null)
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s2),
                child: Text(
                  reason,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
