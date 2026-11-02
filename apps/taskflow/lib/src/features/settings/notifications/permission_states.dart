/// What can stop a reminder reaching the user, each with its own remedy
/// (S-24, S-87). Both platforms promise the same thing, so nothing here says
/// one platform is lesser: the states differ only in where the fix lives.
///
///  - Permission denied (Android runtime permission; Windows: notifications
///    switched off for the app in system settings). Remedy: ask again, with a
///    rationale first, and open the system page.
///  - Exact alarms missing (Android 13+). Remedy: open the exact-alarm page.
///  - Reminders the OS refused. Remedy: try again.
///  - Android battery optimisation and Windows Focus Assist cannot be read, so
///    they are shown as advice with a shortcut, not as a detected fault.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/platform.dart';
import '../../../l10n/l10n.dart';
import '../../../notifications/notification_providers.dart';
import '../../../notifications/system_settings.dart';
import '../../reminders/reminder_reconciler.dart';
import '../../reminders/reminder_service_providers.dart';

/// A detected fault.
enum ReminderProblem { permissionDenied, exactAlarmMissing, registrationFailed }

/// Advice that cannot be detected from the app.
enum ReminderAdvice { batteryOptimisation, focusAssist }

/// The faults [status] shows, most blocking first.
List<ReminderProblem> reminderProblems(
  ReminderServiceStatus status, {
  required TfPlatformKind platform,
}) =>
    [
      if (status.blocked) ReminderProblem.permissionDenied,
      if (!status.blocked &&
          platform == TfPlatformKind.android &&
          !status.exactAlarms)
        ReminderProblem.exactAlarmMissing,
      if (status.failed > 0) ReminderProblem.registrationFailed,
    ];

/// The advice for [platform].
List<ReminderAdvice> reminderAdvice(TfPlatformKind platform) => [
      switch (platform) {
        TfPlatformKind.android => ReminderAdvice.batteryOptimisation,
        TfPlatformKind.desktop => ReminderAdvice.focusAssist,
      },
    ];

/// Banners for every fault and every piece of advice, wired to their remedies.
class PermissionStates extends ConsumerWidget {
  const PermissionStates({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(reminderStatusProvider);
    final platform = ref.watch(platformKindProvider);
    final android = platform == TfPlatformKind.android;
    final problems = reminderProblems(status, platform: platform);

    Widget banner(TfBanner b) => Padding(
          padding: const EdgeInsets.only(bottom: TfSpacing.s3),
          child: b,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final problem in problems)
          switch (problem) {
            ReminderProblem.permissionDenied => Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TfBanner(
                      key: const ValueKey('problem-permission'),
                      kind: TfBannerKind.error,
                      title: l10n.notifsPermDeniedTitle,
                      message: android
                          ? l10n.notifsPermDeniedAndroid
                          : l10n.notifsPermDeniedWindows,
                      actionLabel: l10n.notifsAllow,
                      onAction: () => _allow(context, ref),
                    ),
                    TfButton.tertiary(
                      label: l10n.notifsOpenSettings,
                      onPressed: () => _open(
                        context,
                        ref,
                        (o) => o.openNotificationSettings(),
                        android
                            ? l10n.notifsManualAndroid
                            : l10n.notifsManualWindows,
                      ),
                    ),
                  ],
                ),
              ),
            ReminderProblem.exactAlarmMissing => banner(TfBanner(
                key: const ValueKey('problem-exact'),
                kind: TfBannerKind.warning,
                title: l10n.notifsExactTitle,
                message: l10n.notifsExactBody,
                actionLabel: l10n.notifsExactAction,
                onAction: () => _open(
                  context,
                  ref,
                  (o) => o.openExactAlarmSettings(),
                  l10n.notifsManualAndroid,
                ),
              )),
            ReminderProblem.registrationFailed => banner(TfBanner(
                key: const ValueKey('problem-failed'),
                kind: TfBannerKind.error,
                title: l10n.notifsFailedTitle(status.failed),
                message: l10n.notifsFailedBody,
                actionLabel: l10n.notifsRetry,
                onAction: () =>
                    ref.read(reminderReconcilerProvider).reconcile(),
              )),
          },
        for (final advice in reminderAdvice(platform))
          switch (advice) {
            ReminderAdvice.batteryOptimisation => banner(TfBanner(
                key: const ValueKey('advice-battery'),
                title: l10n.notifsBatteryTitle,
                message: l10n.notifsBatteryBody,
                actionLabel: l10n.notifsBatteryAction,
                onAction: () => _open(
                  context,
                  ref,
                  (o) => o.openBatterySettings(),
                  l10n.notifsManualAndroidBattery,
                ),
              )),
            ReminderAdvice.focusAssist => banner(TfBanner(
                key: const ValueKey('advice-focus'),
                title: l10n.notifsFocusTitle,
                message: l10n.notifsFocusBody,
                actionLabel: l10n.notifsFocusAction,
                onAction: () => _open(
                  context,
                  ref,
                  (o) => o.openNotificationSettings(),
                  l10n.notifsManualWindows,
                ),
              )),
          },
      ],
    );
  }
}

/// Explains why the permission is asked for, then asks the system. Safe to
/// call from any screen. Re-runs the reconciler so reminders the denial had
/// blocked register at once.
Future<void> requestNotificationPermission(
  BuildContext context,
  WidgetRef ref,
) =>
    _allow(context, ref);

Future<void> _allow(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final go = await showTfConfirmDialog(
    context,
    title: l10n.notifsRationaleTitle,
    message: l10n.notifsRationaleBody,
    confirmLabel: l10n.notifsRationaleContinue,
    cancelLabel: l10n.notifsRationaleCancel,
  );
  if (!go) return;
  await ref.read(notificationSchedulerProvider).requestPermission();
  await ref.read(reminderReconcilerProvider).reconcile();
}

/// Opens a system page; when the platform cannot, says exactly where to go.
Future<void> _open(
  BuildContext context,
  WidgetRef ref,
  Future<bool> Function(SystemSettingsOpener) open,
  String manualSteps,
) async {
  final l10n = context.l10n;
  final scope = TfOverlayScope.maybeOf(context);
  final opened = await open(ref.read(systemSettingsOpenerProvider));
  if (!opened) {
    scope?.showToast(
      TfToastData(
        message: manualSteps,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.info,
      ),
    );
  }
}
