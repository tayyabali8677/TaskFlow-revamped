/// Notification settings (S-87): permission status and its remedies, what to
/// notify about, quiet hours and the default reminder time.
///
/// Task reminders are live. Habit, streak, trigger and celebration switches are
/// shown off and disabled with the reason ("Arrives with Habits."), so the
/// list is complete today and gains no surprise rows later. There is no
/// capability-difference notice: Windows and Android both deliver real
/// notifications.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/feedback/write_failed.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_router.dart';
import '../../reminders/reminder_service_providers.dart';
import '../../tasks/form/form_labels.dart';
import 'notification_settings.dart';
import 'permission_states.dart';
import 'reminder_list.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(ref.read(reminderReconcilerProvider).reconcile());
  }

  Future<void> _apply(NotificationSettings next) async {
    // An invalid quiet window is shown as an error and not saved.
    if (!next.isValid) {
      setState(() => _draftInvalid = next);
      return;
    }
    setState(() => _draftInvalid = null);
    await runWrite(
      context,
      ref,
      write: () async {
        await ref.read(notificationSettingsProvider.notifier).update(next);
      },
      where: 'notifications.settings',
    );
  }

  /// The quiet window the user is typing when it is not valid (start equals
  /// end). The stored value keeps the last good one.
  NotificationSettings? _draftInvalid;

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
    final c = TfColorSet.of(context);
    final stored = ref.watch(notificationSettingsProvider);
    final s = _draftInvalid ?? stored;
    final status = ref.watch(reminderStatusProvider);

    Widget heading(String text) => Padding(
          padding:
              const EdgeInsets.only(top: TfSpacing.s6, bottom: TfSpacing.s2),
          child: Semantics(
            header: true,
            child: Text(text, style: theme.textTheme.titleMedium),
          ),
        );

    Widget disabledType(String label, String reason) => Padding(
          padding: const EdgeInsets.only(bottom: TfSpacing.s3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TfToggle(
                value: false,
                onChanged: null,
                label: label,
                disabledReason: reason,
              ),
              Text(
                reason,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: const ValueKey('notification-settings-screen'),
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
                l10n.notifsSettingsTitle,
                style: theme.textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(l10n.notifsSettingsIntro, style: theme.textTheme.bodyLarge),
            heading(l10n.notifsPermissionHeading),
            Text(
              status.blocked ? l10n.notifsPermBlocked : l10n.notifsPermAllowed,
              key: const ValueKey('permission-line'),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: status.blocked ? c.dangerText : c.textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            const PermissionStates(),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                TfButton.secondary(
                  key: const ValueKey('settings-test'),
                  label: l10n.notifsTest,
                  onPressed: () => unawaited(_test()),
                ),
                TfButton.tertiary(
                  label: l10n.notifsSeeReminders,
                  onPressed: () => context.go(
                    '${destinationPath(TfDestination.settings)}/'
                    '$remindersPath',
                  ),
                ),
              ],
            ),
            heading(l10n.notifsTypesHeading),
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s2),
              child: TfToggle(
                key: const ValueKey('toggle-tasks'),
                value: s.taskReminders,
                label: l10n.notifsTypeTask,
                onChanged: (v) => _apply(s.copyWith(taskReminders: v)),
              ),
            ),
            disabledType(l10n.notifsTypeHabit, l10n.notifsArrivesHabits),
            disabledType(l10n.notifsTypeStreak, l10n.notifsArrivesHabits),
            disabledType(l10n.notifsTypeTrigger, l10n.notifsArrivesAutomations),
            disabledType(
                l10n.notifsTypeCelebration, l10n.notifsArrivesProgression),
            heading(l10n.notifsQuietHeading),
            TfToggle(
              key: const ValueKey('toggle-quiet'),
              value: s.quietEnabled,
              label: l10n.notifsQuietToggle,
              onChanged: (v) => _apply(s.copyWith(quietEnabled: v)),
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.notifsQuietHelp,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            if (s.quietEnabled) ...[
              const SizedBox(height: TfSpacing.s3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TfTimeField(
                      key: const ValueKey('quiet-start'),
                      value: s.quietStartMinute,
                      hintText: l10n.taskFormTimeHint,
                      semanticLabel: l10n.notifsQuietFrom,
                      labels: timePickerLabels(context),
                      is24Hour: uses24Hour(context),
                      hasError: !s.isValid,
                      reserveErrorSpace: false,
                      onChanged: (m) {
                        if (m != null) {
                          unawaited(_apply(s.copyWith(quietStartMinute: m)));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: TfSpacing.s3),
                  Expanded(
                    child: TfTimeField(
                      key: const ValueKey('quiet-end'),
                      value: s.quietEndMinute,
                      hintText: l10n.taskFormTimeHint,
                      semanticLabel: l10n.notifsQuietTo,
                      labels: timePickerLabels(context),
                      is24Hour: uses24Hour(context),
                      hasError: !s.isValid,
                      reserveErrorSpace: false,
                      onChanged: (m) {
                        if (m != null) {
                          unawaited(_apply(s.copyWith(quietEndMinute: m)));
                        }
                      },
                    ),
                  ),
                ],
              ),
              if (!s.isValid) ...[
                const SizedBox(height: TfSpacing.s2),
                TfValidationMessage(
                  key: const ValueKey('quiet-error'),
                  kind: TfValidationKind.error,
                  message: l10n.notifsQuietSame,
                ),
              ],
            ],
            heading(l10n.notifsDefaultHeading),
            Text(
              l10n.notifsDefaultHelp,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            TfSelect<int>(
              key: const ValueKey('default-offset'),
              semanticLabel: l10n.notifsDefaultLabel,
              emptyMessage: '',
              value: s.defaultOffsetMinutes,
              options: [
                for (final m in defaultReminderChoices)
                  TfSelectOption(
                    value: m,
                    label:
                        m == 0 ? l10n.notifsDefaultAtDue : offsetLabel(l10n, m),
                  ),
              ],
              reserveErrorSpace: false,
              onChanged: (m) => _apply(s.copyWith(defaultOffsetMinutes: m)),
            ),
          ],
        ),
      ),
    );
  }
}
