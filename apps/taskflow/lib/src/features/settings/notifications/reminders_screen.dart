/// Reminders (S-24): everything scheduled to notify, with its title, local
/// fire time, repeat and whether the system accepted it. The error states are
/// the main content: permission denied, exact alarms missing and reminders the
/// system refused each show a specific remedy (`permission_states.dart`).
///
/// Per reminder: change time, cancel (confirmed), and "try again" when the
/// system refused it. On the list: cancel all, send a test notification.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_reporter.dart';
import '../../../core/feedback/write_failed.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_router.dart';
import '../../../router/app_routes.dart';
import '../../../di/providers.dart';
import '../../reminders/reminder_reconciler.dart';
import '../../reminders/reminder_service_providers.dart';
import '../../tasks/form/form_labels.dart';
import 'permission_states.dart';
import 'reminder_editor.dart';
import 'reminder_list.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  @override
  void initState() {
    super.initState();
    // Bring permission and registration status up to date on arrival.
    // After this frame: the reconciler writes provider state, which Riverpod
    // refuses while the tree is building.
    unawaited(Future.microtask(() {
      if (mounted) return ref.read(reminderReconcilerProvider).reconcile();
    }));
  }

  Future<void> _cancel(ReminderRowData row) async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.notifsCancelTitle,
      message: row.repeating
          ? l10n.notifsCancelMessageRepeating(row.title)
          : l10n.notifsCancelMessage(row.title),
      confirmLabel: l10n.notifsCancelConfirm,
      cancelLabel: l10n.notifsKeep,
    );
    if (!confirmed || !mounted) return;
    final ok = await runWrite(
      context,
      ref,
      write: () => ref.read(reminderListActionsProvider).cancel(row),
      where: 'reminders.cancel',
    );
    if (ok) {
      scope?.showToast(TfToastData(
        message: l10n.notifsCancelledToast,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.success,
      ));
    }
  }

  Future<void> _cancelAll(List<ReminderRowData> rows) async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.notifsCancelAllTitle,
      message: l10n.notifsCancelAllMessage(rows.length),
      confirmLabel: l10n.notifsCancelAllConfirm,
      cancelLabel: l10n.notifsKeep,
    );
    if (!confirmed || !mounted) return;
    final ok = await runWrite(
      context,
      ref,
      write: () => ref.read(reminderListActionsProvider).cancelAll(rows),
      where: 'reminders.cancelAll',
    );
    if (ok) {
      scope?.showToast(TfToastData(
        message: l10n.notifsCancelledAllToast,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.success,
      ));
    }
  }

  Future<void> _change(ReminderRowData row) async {
    final spec = row.spec;
    if (spec == null) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final edit = await showReminderEditor(
      context,
      spec: spec,
      hasDueDate: row.hasDueDate,
      today: ref.read(todayProvider),
    );
    if (edit == null || !mounted) return;
    final actions = ref.read(reminderListActionsProvider);
    final ok = await runWrite(
      context,
      ref,
      write: () => switch (edit) {
        ReminderEditSave(:final spec) => actions.change(row, spec),
        ReminderEditRemove() => actions.remove(row),
      },
      where: 'reminders.change',
    );
    if (ok && edit is ReminderEditSave) {
      scope?.showToast(TfToastData(
        message: l10n.notifsEditSavedToast,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.success,
      ));
    }
  }

  Future<void> _test() async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final sent = await ref.read(reminderListActionsProvider).sendTest(
          title: l10n.notifsTestTitle,
          body: l10n.notifsTestBody,
        );
    scope?.showToast(TfToastData(
      message: sent ? l10n.notifsTestSent : l10n.notifsTestFailed,
      dismissLabel: l10n.commonDismiss,
      kind: sent ? TfToastKind.success : TfToastKind.error,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final rows = ref.watch(reminderRowsProvider);
    final list = rows.asData?.value ?? const <ReminderRowData>[];
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          key: const ValueKey('reminders-screen'),
          padding: const EdgeInsets.all(TfSpacing.s6),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TfButton.tertiary(
                label: l10n.notifsBack,
                onPressed: () =>
                    context.go(destinationPath(TfDestination.settings)),
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Semantics(
              header: true,
              child: Text(
                l10n.notifsRemindersTitle,
                style: theme.textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.notifsRemindersIntro,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: TfSpacing.s5),
            const PermissionStates(),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                TfButton.secondary(
                  key: const ValueKey('reminders-test'),
                  label: l10n.notifsTest,
                  onPressed: () => unawaited(_test()),
                ),
                TfButton.secondary(
                  key: const ValueKey('reminders-cancel-all'),
                  label: l10n.notifsCancelAll,
                  disabledReason: list.isEmpty ? l10n.notifsEmptyTitle : null,
                  onPressed: list.isEmpty ? null : () => _cancelAll(list),
                ),
                TfButton.tertiary(
                  label: l10n.notifsRowSettingsTitle,
                  onPressed: () => context.go(
                    '${destinationPath(TfDestination.settings)}/'
                    '$notificationSettingsPath',
                  ),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s5),
            rows.when(
              loading: () => TfSkeletonList(
                semanticLabel: l10n.notifsLoading,
                twoLines: true,
              ),
              error: (error, stack) {
                ref
                    .read(errorReporterProvider)
                    .report(error, stack, where: 'reminders.list');
                return TfErrorState.component(
                  title: l10n.notifsLoadError,
                  retryLabel: l10n.notifsRetry,
                  onRetry: () => ref.invalidate(reminderRowsProvider),
                );
              },
              data: (data) => data.isEmpty
                  ? TfEmptyState.firstUse(
                      title: l10n.notifsEmptyTitle,
                      message: l10n.notifsEmptyBody,
                      actionLabel: l10n.notifsEmptyAction,
                      onAction: () => const TasksRoute().go(context),
                    )
                  : Column(
                      children: [
                        for (final row in data)
                          _ReminderTile(
                            key: ValueKey('reminder-${row.registration.id}'),
                            row: row,
                            onChange: () => unawaited(_change(row)),
                            onCancel: () => unawaited(_cancel(row)),
                            onRetry: () => unawaited(
                                ref.read(reminderListActionsProvider).retry()),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

String _errorText(AppLocalizations l10n, String? code) => switch (code) {
      ReminderErrorCode.permissionDenied => l10n.notifsErrPermissionDenied,
      ReminderErrorCode.pastTime => l10n.notifsErrPastTime,
      ReminderErrorCode.invalidId => l10n.notifsErrInvalidId,
      ReminderErrorCode.idCollision => l10n.notifsErrIdCollision,
      ReminderErrorCode.cancelFailed => l10n.notifsErrCancelFailed,
      _ => l10n.notifsErrPlatform,
    };

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    super.key,
    required this.row,
    required this.onChange,
    required this.onCancel,
    required this.onRetry,
  });

  final ReminderRowData row;
  final VoidCallback onChange;
  final VoidCallback onCancel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final fire = row.fireAt;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(fire),
      alwaysUse24HourFormat: uses24Hour(context),
    );
    final repeat = row.isSnooze
        ? l10n.notifsRepeatSnoozed
        : row.repeating
            ? l10n.notifsRepeatRepeating
            : l10n.notifsRepeatOnce;
    final secondary =
        theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary);
    return Container(
      margin: const EdgeInsets.only(bottom: TfSpacing.s3),
      padding: const EdgeInsets.all(TfSpacing.s4),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.md),
        border: Border.all(color: c.borderDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.title,
            style: theme.textTheme.titleMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: TfSpacing.s1),
          row.failed
              ? TfStatusIndicator(
                  tone: TfStatusTone.cancelled,
                  label: l10n.notifsStatusFailed,
                  showGlyph: true,
                )
              : TfStatusIndicator(
                  tone: TfStatusTone.inProgress,
                  label: l10n.notifsStatusScheduled,
                ),
          const SizedBox(height: TfSpacing.s1),
          Text(l10n.notifsFireAt(fire, time), style: theme.textTheme.bodyLarge),
          Text(
            '${l10n.notifsSourceTask} · $repeat',
            style: secondary,
          ),
          if (row.failed) ...[
            const SizedBox(height: TfSpacing.s2),
            Text(
              _errorText(l10n, row.registration.error),
              style: theme.textTheme.bodyMedium?.copyWith(color: c.dangerText),
            ),
          ],
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s2,
            runSpacing: TfSpacing.s2,
            children: [
              if (row.failed)
                TfButton.secondary(
                  key: const ValueKey('reminder-retry'),
                  label: l10n.notifsRetry,
                  onPressed: onRetry,
                ),
              if (!row.isSnooze)
                TfButton.tertiary(
                  key: const ValueKey('reminder-change'),
                  label: l10n.notifsChangeTime,
                  onPressed: onChange,
                ),
              TfButton.tertiary(
                key: const ValueKey('reminder-cancel'),
                label: l10n.notifsCancelReminder,
                onPressed: onCancel,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
