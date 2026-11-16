/// The honest backup-age notice on Today (P13-T03).
///
/// It says what is true and nothing more: how many days ago the last backup
/// was (or that there is none), and, when sync is not set up, that the data
/// is only on this device. There is a Back up now button and a Not now
/// button. No countdown, no red, no "you will lose everything".
///
/// When it shows ([backupAgeNotice]):
/// - the last backup is at least [AutoBackupPolicy.defaultIntervalDays] days
///   old, or there is none and setup was finished at least that long ago (a
///   new install with nothing in it is not nagged on day one);
/// - and Not now was not pressed in the last interval. Not now is stored per
///   device, so the notice stays away for a week, then may come back once if
///   it is still true.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show AutoBackupPolicy;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/data_providers.dart' show preferenceStoreProvider;
import '../../../di/providers.dart';
import '../../../di/sync_providers.dart' show syncSettingsProvider;
import '../../../l10n/l10n.dart';
import '../../onboarding/onboarding_providers.dart' show onboardingCompletedKey;
import 'backup_controller.dart';

/// Device preference: the local date Not now was last pressed.
const backupNoticeDismissedKey = 'backup.notice_dismissed_on';

/// What the notice says. [days] null means there is no backup yet.
typedef BackupAgeNotice = ({int? days, bool synced});

/// Whether to show the notice, and what it says. Pure, for a fake clock.
BackupAgeNotice? backupAgeNotice({
  required LocalDate today,
  required LocalDate? lastSuccess,
  required LocalDate? setUpOn,
  required LocalDate? dismissedOn,
  required bool synced,
  int interval = AutoBackupPolicy.defaultIntervalDays,
}) {
  if (dismissedOn != null) {
    final since = dismissedOn.daysUntil(today);
    // A clock moved backwards also stays quiet.
    if (since < interval) return null;
  }
  if (lastSuccess != null) {
    final age = lastSuccess.daysUntil(today);
    if (age < interval) return null;
    return (days: age, synced: synced);
  }
  if (setUpOn == null || setUpOn.daysUntil(today) < interval) return null;
  return (days: null, synced: synced);
}

LocalDate? _localDateOf(String? iso) {
  if (iso == null) return null;
  final at = DateTime.tryParse(iso)?.toLocal();
  if (at != null) return LocalDate(at.year, at.month, at.day);
  return LocalDate.tryParse(iso);
}

/// The notice to show now, or null. Any read that fails shows nothing.
final backupAgeNoticeProvider =
    FutureProvider.autoDispose<BackupAgeNotice?>((ref) async {
  try {
    final today = ref.watch(todayProvider);
    final status = await ref.watch(backupStatusProvider.future);
    final prefs = await ref.watch(preferenceStoreProvider.future);
    final synced =
        ref.watch(syncSettingsProvider).asData?.value.isSetUp ?? false;
    return backupAgeNotice(
      today: today,
      lastSuccess: status.lastSuccess,
      setUpOn: _localDateOf(await prefs.get(onboardingCompletedKey)),
      dismissedOn: _localDateOf(await prefs.get(backupNoticeDismissedKey)),
      synced: synced,
    );
  } on Object {
    return null;
  }
});

class BackupAgeBanner extends ConsumerWidget {
  const BackupAgeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(backupAgeNoticeProvider).asData?.value;
    if (notice == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final days = notice.days;
    final message = switch ((days, notice.synced)) {
      (null, false) => l10n.backupNoticeNeverLocal,
      (null, true) => l10n.backupNever,
      (final int d, false) => l10n.backupNoticeAgeLocal(d),
      (final int d, true) => l10n.backupNoticeAge(d),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s5),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: TfBanner(
          key: const ValueKey('backup-age-notice'),
          message: message,
          actionLabel: l10n.dbhBackupNow,
          onAction: () => unawaited(
            ref.read(backupControllerProvider.notifier).backUpNow(),
          ),
          onDismiss: () => unawaited(_notNow(ref)),
          dismissLabel: l10n.backupNoticeLater,
        ),
      ),
    );
  }

  Future<void> _notNow(WidgetRef ref) async {
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      await prefs.set(
        backupNoticeDismissedKey,
        ref.read(todayProvider).toString(),
      );
    } on Object {
      // Not stored: it may show again next time, which is still honest.
    }
    ref.invalidate(backupAgeNoticeProvider);
  }
}
