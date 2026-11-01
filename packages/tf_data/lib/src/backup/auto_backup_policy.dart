/// When an automatic backup is due (decision D9: on by default, every 7 days).
library;

import 'package:tf_domain/tf_domain.dart';

/// Pure scheduling rule; mirrors the old app's `BACKUP_INTERVAL_DAYS = 7`.
abstract final class AutoBackupPolicy {
  static const int defaultIntervalDays = 7;

  /// Whether a backup should run now.
  ///
  /// Calendar days, not hours, so "every 7 days" means the same thing at 00:05
  /// as at 23:55 and across month ends. A clock that moved backwards
  /// (`today` before [lastBackupDate]) never triggers a run: the user fixed
  /// their date or the zone changed, and a backup then would only add noise.
  static bool shouldRun({
    required LocalDate? lastBackupDate,
    required LocalDate today,
    required bool enabled,
    int intervalDays = defaultIntervalDays,
  }) {
    if (!enabled) return false;
    if (lastBackupDate == null) return true;
    final elapsed = today.epochDay - lastBackupDate.epochDay;
    return elapsed >= intervalDays;
  }
}
