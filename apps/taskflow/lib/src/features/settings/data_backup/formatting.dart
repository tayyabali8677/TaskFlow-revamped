/// Plain-language text for sizes, money, tables and error kinds.
///
/// Everything the user reads on the Data and backup screen comes through here
/// or through `context.l10n`; no raw JSON, enum name or exception text.
library;

import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_import/tf_import.dart';

import '../../../l10n/l10n.dart';

String formatBytes(AppLocalizations l10n, int bytes) {
  if (bytes < 1024) return l10n.sizeBytes(bytes);
  if (bytes < 1024 * 1024) {
    return l10n.sizeKilobytes((bytes / 1024).toStringAsFixed(1));
  }
  return l10n.sizeMegabytes((bytes / (1024 * 1024)).toStringAsFixed(1));
}

/// Minor units (cents) as `1,234.50`. Integer arithmetic only: money is never a
/// double (A section 1.2). The currency symbol is not known at this point.
String formatMinor(int minor) {
  final negative = minor < 0;
  final abs = minor.abs();
  final major = NumberFormat.decimalPattern('en').format(abs ~/ 100);
  final cents = (abs % 100).toString().padLeft(2, '0');
  return '${negative ? '-' : ''}$major.$cents';
}

/// The user-facing name of a destination table; unknown names fall back to
/// the table name with underscores replaced.
String tableLabel(AppLocalizations l10n, String table) => switch (table) {
      'areas' => l10n.tableAreas,
      'projects' => l10n.tableProjects,
      'tasks' => l10n.tableTasks,
      'subtasks' => l10n.tableSubtasks,
      'tags' => l10n.tableTags,
      'task_tags' => l10n.tableTaskTags,
      'recurrence_rules' => l10n.tableRecurrenceRules,
      'recurrence_overrides' => l10n.tableRecurrenceOverrides,
      'habits' => l10n.tableHabits,
      'habit_completions' => l10n.tableHabitCompletions,
      'habit_skips' => l10n.tableHabitSkips,
      'accounts' => l10n.tableAccounts,
      'finance_categories' => l10n.tableFinanceCategories,
      'transactions' => l10n.tableTransactions,
      'transfers' => l10n.tableTransfers,
      _ => table.replaceAll('_', ' '),
    };

/// Why an old-app export was rejected, as a sentence.
String legacyFormatMessage(AppLocalizations l10n, LegacyFormatKind? kind) =>
    switch (kind) {
      LegacyFormatKind.notJson => l10n.importErrNotJson,
      LegacyFormatKind.notGzip => l10n.importErrNotGzip,
      LegacyFormatKind.notAnObject => l10n.importErrNotAnObject,
      LegacyFormatKind.missingVersion => l10n.importErrMissingVersion,
      LegacyFormatKind.unsupportedVersion => l10n.importErrUnsupportedVersion,
      LegacyFormatKind.missingTasks => l10n.importErrMissingTasks,
      LegacyFormatKind.wrongCollectionType => l10n.importErrWrongCollectionType,
      LegacyFormatKind.tooLarge => l10n.importErrTooLarge,
      null => l10n.importErrUnknown,
    };

/// Why a backup file was rejected, as a sentence.
String backupRejectionMessage(AppLocalizations l10n, BackupErrorKind kind) =>
    switch (kind) {
      BackupErrorKind.corrupt => l10n.backupRejectCorrupt,
      BackupErrorKind.notABackup => l10n.backupRejectNotABackup,
      BackupErrorKind.newerVersion => l10n.backupRejectNewer,
      BackupErrorKind.checksumMismatch => l10n.backupRejectChecksum,
      BackupErrorKind.inconsistent => l10n.backupRejectInconsistent,
      BackupErrorKind.rejectedByDatabase => l10n.backupRejectRejected,
    };
