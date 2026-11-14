/// Settings > Data and backup > Backups (S-90 backup, export and restore).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/data_providers.dart';
import '../../../l10n/l10n.dart';
import 'backup_controller.dart';
import 'confirm_dialog.dart';
import '../../../di/data_busy.dart';
import 'formatting.dart';
import 'shared_widgets.dart';

class BackupSection extends ConsumerWidget {
  const BackupSection({super.key});

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    PendingRestore? pending,
  ) async {
    if (pending == null || !context.mounted) return;
    final l10n = context.l10n;
    final created = pending.manifest.createdAt.toLocal();
    final ok = await showConfirmDialog(
      context,
      title: l10n.restoreDialogTitle,
      body: l10n.restoreDialogBody(created, pending.totalRecords),
      extraParagraphs: [l10n.restoreDialogSafety],
      confirmLabel: l10n.restoreDialogConfirm,
      destructive: true,
      requiredPhrase: l10n.restoreConfirmWord,
      phrasePrompt: l10n.restoreDialogTypePrompt(l10n.restoreConfirmWord),
      disabledReason: l10n.restoreDialogDisabledReason,
    );
    if (ok) {
      await ref.read(backupControllerProvider.notifier).restore(pending);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final view = ref.watch(backupControllerProvider);
    final controller = ref.read(backupControllerProvider.notifier);
    final status = ref.watch(backupStatusProvider);
    final entries = ref.watch(vaultEntriesProvider);
    final location = ref.watch(backupLocationProvider).asData?.value;
    final busy = view.isBusy || ref.watch(dataBusyProvider) != null;

    final st = status.asData?.value;
    final lastSuccess = st?.lastSuccess;
    final lastFailure = st?.lastFailure;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SubHeading(l10n.backupSectionTitle),
        const SizedBox(height: TfSpacing.s3),
        Text(
          lastSuccess == null
              ? l10n.backupNever
              : l10n.backupLastBackup(
                  DateTime(
                      lastSuccess.year, lastSuccess.month, lastSuccess.day),
                ),
          style: theme.textTheme.bodyLarge,
        ),
        if (lastFailure != null) ...[
          const SizedBox(height: TfSpacing.s3),
          InlineNotice(
            isError: true,
            text: l10n.backupAutoFailed(
              DateTime(lastFailure.year, lastFailure.month, lastFailure.day),
            ),
          ),
        ],
        const SizedBox(height: TfSpacing.s4),
        TfToggle(
          value: st?.autoEnabled ?? true,
          label: l10n.backupAutoLabel(AutoBackupPolicy.defaultIntervalDays),
          onChanged:
              st == null || busy ? null : (v) => controller.setAutoEnabled(v),
        ),
        if (location != null) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.backupLocation(location),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.backupKeepNote(4),
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s5),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.primary(
              label: l10n.backupNowButton,
              onPressed: busy ? null : () => unawaited(controller.backUpNow()),
            ),
            TfButton.secondary(
              label: l10n.backupExportButton,
              onPressed: busy
                  ? null
                  : () => unawaited(controller.exportBackup(
                        dialogTitle: l10n.backupExportButton,
                      )),
            ),
            TfButton.secondary(
              label: l10n.backupRestoreFileButton,
              onPressed: busy
                  ? null
                  : () async {
                      final pending = await controller.pickBackupFile(
                        dialogTitle: l10n.backupRestoreFileButton,
                      );
                      if (context.mounted) {
                        await _restore(context, ref, pending);
                      }
                    },
            ),
          ],
        ),
        if (view.isBusy) ...[
          const SizedBox(height: TfSpacing.s5),
          ProgressBlock(
            title: switch (view.busy) {
              BackupBusy.backingUp => l10n.backupBusyBackingUp,
              BackupBusy.exporting => l10n.backupBusyExporting,
              _ => l10n.backupBusyRestoring,
            },
            caption: '',
          ),
        ],
        if (view.notice != null) ...[
          const SizedBox(height: TfSpacing.s5),
          InlineNotice(
            text: _noticeText(l10n, view.notice!),
            isError: view.notice!.isError,
          ),
        ],
        const SizedBox(height: TfSpacing.s6),
        SubHeading(l10n.backupListTitle),
        const SizedBox(height: TfSpacing.s3),
        entries.when(
          loading: () => SizedBox(
            height: 4,
            child: LinearProgressIndicator(semanticsLabel: l10n.commonLoading),
          ),
          error: (_, __) => Text(
            l10n.backupLoadError,
            style: theme.textTheme.bodyMedium,
          ),
          data: (list) => list.isEmpty
              ? _Empty()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in list)
                      _EntryRow(
                        entry: e,
                        onRestore: busy
                            ? null
                            : () async {
                                final pending =
                                    await controller.openVaultBackup(e.name);
                                if (context.mounted) {
                                  await _restore(context, ref, pending);
                                }
                              },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

String _noticeText(AppLocalizations l10n, BackupNotice n) => switch (n.kind) {
      BackupNoticeKind.backedUp => l10n.noticeBackedUp,
      BackupNoticeKind.backupFailed => l10n.noticeBackupFailed,
      BackupNoticeKind.exported => l10n.noticeExported,
      BackupNoticeKind.exportFailed => l10n.noticeExportFailed,
      BackupNoticeKind.restored =>
        l10n.noticeRestored(n.count ?? 0, n.date ?? DateTime.now()),
      BackupNoticeKind.restoreFailed => l10n.noticeRestoreFailed,
      BackupNoticeKind.safetyBackupFailed => l10n.noticeSafetyFailed,
      BackupNoticeKind.openFailed => l10n.noticeOpenFailed,
      BackupNoticeKind.fileTooLarge => l10n.noticeFileTooLarge,
      BackupNoticeKind.rejected => l10n.backupRejectedNothingChanged(
          backupRejectionMessage(
            l10n,
            n.rejection ?? BackupErrorKind.corrupt,
          ),
        ),
    };

class _Empty extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.backupEmptyTitle, style: theme.textTheme.bodyLarge),
        Text(
          l10n.backupEmptyBody,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: TfColorSet.of(context).textSecondary,
          ),
        ),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.onRestore});

  final VaultEntry entry;
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final when = entry.createdAt?.toLocal();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    when == null
                        ? entry.name
                        : l10n.backupEntryWhen(when, when),
                    style: theme.textTheme.bodyLarge,
                  ),
                  Text(
                    formatBytes(l10n, entry.sizeBytes),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  TfStatusIndicator(
                    tone: entry.verified
                        ? TfStatusTone.completed
                        : TfStatusTone.cancelled,
                    label: entry.verified
                        ? l10n.backupVerified
                        : l10n.backupDamaged,
                    showGlyph: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: TfSpacing.s3),
          TfButton.secondary(
            label: l10n.backupRestoreButton,
            onPressed: entry.verified ? onRestore : null,
            disabledReason:
                entry.verified ? null : l10n.backupRestoreDamagedReason,
          ),
        ],
      ),
    );
  }
}
