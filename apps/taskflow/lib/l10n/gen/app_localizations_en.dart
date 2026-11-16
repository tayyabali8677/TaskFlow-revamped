// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'TaskFlow';

  @override
  String get destToday => 'Today';

  @override
  String get destInbox => 'Inbox';

  @override
  String get destTasks => 'Tasks';

  @override
  String get destCalendar => 'Calendar';

  @override
  String get destProjects => 'Projects';

  @override
  String get destHabits => 'Habits';

  @override
  String get destFocus => 'Focus';

  @override
  String get destNotes => 'Notes';

  @override
  String get destFinance => 'Finance';

  @override
  String get destAnalytics => 'Analytics';

  @override
  String get destAutomations => 'Automations';

  @override
  String get destSettings => 'Settings';

  @override
  String get navMore => 'More';

  @override
  String get navPrimaryLabel => 'Main navigation';

  @override
  String get navCollapseSidebar => 'Collapse sidebar';

  @override
  String get navExpandSidebar => 'Expand sidebar';

  @override
  String navInboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks in Inbox',
      one: '$count task in Inbox',
    );
    return '$_temp0';
  }

  @override
  String get navMoreSheetTitle => 'More destinations';

  @override
  String get shellSearchHint => 'Search tasks, notes, projects';

  @override
  String get shellSearchClear => 'Clear search';

  @override
  String get shellNewAction => 'New';

  @override
  String get shellCaptureTitle => 'Quick add';

  @override
  String get shellCaptureBody => 'Quick capture arrives in a later phase.';

  @override
  String get shellCaptureClose => 'Close';

  @override
  String get todayTitle => 'Today';

  @override
  String todayDate(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get todayOverdue => 'Overdue';

  @override
  String get todayDueToday => 'Due today';

  @override
  String todayTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '$count task',
    );
    return '$_temp0';
  }

  @override
  String todayDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Due $dateString';
  }

  @override
  String get todayEmptyNewTitle => 'Your day starts here';

  @override
  String get todayEmptyNew =>
      'Today lists what is due now and what is running late. Add a task above and it shows up here.';

  @override
  String get todayEmptyNothingDueTitle => 'Nothing is due today';

  @override
  String get todayEmptyNothingDue =>
      'No task is due today and none are overdue. Tasks with a due date appear here on the day.';

  @override
  String get todayAllDoneTitle => 'All done for today';

  @override
  String get todayAllDone => 'Everything that was due is finished.';

  @override
  String get todayLoadErrorTitle => 'Today could not be loaded';

  @override
  String get todayLoadError =>
      'Your tasks are safe. Try again, and if it keeps happening restart TaskFlow.';

  @override
  String get todayRetry => 'Try again';

  @override
  String get todayQuickAddLabel => 'Add a task due today';

  @override
  String get todayQuickAddHint => 'Add a task due today';

  @override
  String get todayQuickAddButton => 'Add';

  @override
  String get todayQuickAddFailed => 'The task could not be added.';

  @override
  String get todayCompleteFailed => 'The task could not be updated.';

  @override
  String priorityLabel(String level) {
    return 'Priority: $level';
  }

  @override
  String get priorityVeryHigh => 'Very high';

  @override
  String get priorityHigh => 'High';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityVeryLow => 'Very low';

  @override
  String get placeholderComingSoon => 'This area arrives in a later phase.';

  @override
  String get settingsAboutTitle => 'About';

  @override
  String settingsVersionRow(String version) {
    return 'Version $version';
  }

  @override
  String get spikeNotifTitle => 'Notification check';

  @override
  String get spikeNotifIntro =>
      'Developer check for reminders that fire while TaskFlow is closed. Schedule one, then close the app completely.';

  @override
  String get spikeRequestPermission => 'Request permission';

  @override
  String get spikeFireIn10s => 'Remind me in 10 seconds';

  @override
  String get spikeFireIn2m => 'Remind me in 2 minutes';

  @override
  String get spikeCancelAll => 'Cancel scheduled reminders';

  @override
  String get spikeActionOpen => 'Open';

  @override
  String get spikeActionDone => 'Done';

  @override
  String get spikeReminderTitle => 'TaskFlow test reminder';

  @override
  String get spikeReminderBody =>
      'If you can read this with the app closed, scheduling works.';

  @override
  String spikePermissionResult(String result) {
    return 'Permission: $result';
  }

  @override
  String spikeScheduled(String time, int count) {
    return 'Scheduled for $time. Pending: $count.';
  }

  @override
  String spikeCancelled(int count) {
    return 'Cancelled. Pending: $count.';
  }

  @override
  String spikeActivated(String location, String action) {
    return 'Opened from a reminder: $location, action: $action';
  }

  @override
  String get spikeActionNone => 'none';

  @override
  String spikeError(String message) {
    return 'Failed: $message';
  }

  @override
  String get bootstrapErrorTitle => 'TaskFlow could not start';

  @override
  String get bootstrapErrorBody =>
      'The database could not be opened. Nothing was changed. Try again; if it keeps happening, restart your device.';

  @override
  String get routeNotFoundTitle => 'Page not found';

  @override
  String get routeUnavailableTitle => 'This is no longer available';

  @override
  String get routeUnavailableBody =>
      'It may have been deleted, or the link is out of date.';

  @override
  String get routeUnavailableGoToTasks => 'Go to Tasks';

  @override
  String get routeUnavailableGoToProjects => 'Go to Projects';

  @override
  String routeNotFoundBody(String location) {
    return 'There is no page at $location.';
  }

  @override
  String get commonClose => 'Close';

  @override
  String get commonUnsavedTitle => 'Discard your changes?';

  @override
  String get commonUnsavedMessage =>
      'You have unsaved changes. If you leave now they are lost.';

  @override
  String get commonUnsavedDiscard => 'Discard';

  @override
  String get commonUnsavedKeepEditing => 'Keep editing';

  @override
  String get commonUnsavedSave => 'Save';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonDismiss => 'Dismiss';

  @override
  String get commonBackToTasks => 'Back to Tasks';

  @override
  String get commonBackToProjects => 'Back to Projects';

  @override
  String get errorGenericTitle => 'Could not load this screen';

  @override
  String get errorGenericBody =>
      'Your data is safe. Try again, and if it keeps happening restart TaskFlow.';

  @override
  String get errorComponentTitle => 'This part could not be loaded';

  @override
  String get errorRetry => 'Try again';

  @override
  String get errorRetrying => 'Trying again';

  @override
  String get errorGoBack => 'Go back';

  @override
  String get errorWriteFailed =>
      'That change could not be saved. It was put back.';

  @override
  String get undoAction => 'Undo';

  @override
  String get undoDone => 'Undone.';

  @override
  String get undoChanged =>
      'That item was changed since, so the undo was skipped.';

  @override
  String get undoExpired => 'It is too late to undo that.';

  @override
  String get undoTagNameTaken =>
      'A tag with that name exists now, so the undo was skipped.';

  @override
  String get undoFailed => 'That change could not be undone.';

  @override
  String get recurrenceTitle => 'Recurring tasks';

  @override
  String get remindersChannelName => 'Reminders';

  @override
  String get remindersChannelDescription => 'Task and habit reminders';

  @override
  String get settingsAppearanceTitle => 'Appearance';

  @override
  String get settingsDataTitle => 'Data and backup';

  @override
  String get settingsDataRowTitle => 'Backups and import';

  @override
  String get settingsDataRowBody =>
      'Back up, restore, and bring in data from the old app.';

  @override
  String get settingsDataRowBackupFailed =>
      'The last automatic backup did not finish. Open to see details.';

  @override
  String get dataBackupBackToSettings => 'Back to Settings';

  @override
  String get dataBackupTitle => 'Data and backup';

  @override
  String get backupSectionTitle => 'Backups';

  @override
  String backupLocation(String path) {
    return 'Backups are kept on this device in $path.';
  }

  @override
  String backupKeepNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'TaskFlow keeps the newest $count backups.',
      one: 'TaskFlow keeps the newest backup.',
    );
    return '$_temp0';
  }

  @override
  String backupLastBackup(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Last backup: $dateString';
  }

  @override
  String get backupNever => 'No backup yet.';

  @override
  String backupNoticeAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Last backup $_temp0 ago.';
  }

  @override
  String backupNoticeAgeLocal(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Last backup $_temp0 ago. Your data is only on this device.';
  }

  @override
  String get backupNoticeNeverLocal =>
      'No backup yet. Your data is only on this device.';

  @override
  String get backupNoticeLater => 'Not now';

  @override
  String backupAutoLabel(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'Back up automatically every $_temp0';
  }

  @override
  String backupAutoFailed(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'The automatic backup on $dateString did not finish. TaskFlow will try again tomorrow.';
  }

  @override
  String get backupNowButton => 'Back up now';

  @override
  String get backupExportButton => 'Export to file';

  @override
  String get backupRestoreFileButton => 'Restore from file';

  @override
  String get backupBusyBackingUp => 'Backing up';

  @override
  String get backupBusyExporting => 'Preparing the export';

  @override
  String get backupBusyRestoring => 'Restoring. Do not close the app.';

  @override
  String get backupListTitle => 'Backups on this device';

  @override
  String get backupEmptyTitle => 'No backups yet';

  @override
  String get backupEmptyBody => 'Back up now to create the first one.';

  @override
  String backupEntryWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString at $timeString';
  }

  @override
  String get backupVerified => 'Verified';

  @override
  String get backupDamaged => 'Damaged';

  @override
  String get backupRestoreButton => 'Restore';

  @override
  String get backupRestoreDamagedReason =>
      'This backup is damaged and cannot be restored.';

  @override
  String get backupLoadError => 'The list of backups could not be read.';

  @override
  String sizeBytes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bytes',
      one: '1 byte',
    );
    return '$_temp0';
  }

  @override
  String sizeKilobytes(String value) {
    return '$value KB';
  }

  @override
  String sizeMegabytes(String value) {
    return '$value MB';
  }

  @override
  String get noticeBackedUp => 'Backup saved.';

  @override
  String get noticeBackupFailed =>
      'The backup could not be saved. Your data is unchanged.';

  @override
  String get noticeExported => 'Backup exported.';

  @override
  String get noticeExportFailed =>
      'The file could not be saved. Choose another location and try again.';

  @override
  String noticeRestored(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '1 record',
    );
    return 'Restored $_temp0 from the backup of $dateString.';
  }

  @override
  String get noticeRestoreFailed =>
      'The restore did not finish. Your data was not changed.';

  @override
  String get noticeSafetyFailed =>
      'Restore stopped: a backup of your current data could not be made first. Your data was not changed.';

  @override
  String get noticeOpenFailed => 'The file could not be opened.';

  @override
  String get noticeFileTooLarge =>
      'That file is too large to be a TaskFlow backup. Nothing was changed.';

  @override
  String get backupRejectCorrupt => 'This file is damaged and cannot be read.';

  @override
  String get backupRejectNotABackup => 'This is not a TaskFlow backup file.';

  @override
  String get backupRejectNewer =>
      'This backup was made by a newer version of TaskFlow. Update the app to restore it.';

  @override
  String get backupRejectChecksum =>
      'This backup failed its integrity check. The file is damaged or was edited.';

  @override
  String get backupRejectInconsistent =>
      'This backup does not fit this version of TaskFlow.';

  @override
  String get backupRejectRejected => 'This backup could not be applied.';

  @override
  String backupRejectedNothingChanged(String reason) {
    return '$reason Nothing was changed.';
  }

  @override
  String get restoreDialogTitle => 'Replace all data on this device?';

  @override
  String restoreDialogBody(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '1 record',
    );
    return 'Everything in TaskFlow on this device will be replaced with the backup from $dateString, which holds $_temp0. Anything you added or changed since then will be gone.';
  }

  @override
  String get restoreDialogSafety =>
      'Before anything is replaced, TaskFlow saves a backup of your current data automatically, so you can go back.';

  @override
  String restoreDialogTypePrompt(String word) {
    return 'Type \"$word\" to confirm';
  }

  @override
  String get restoreConfirmWord => 'restore';

  @override
  String get restoreDialogDisabledReason =>
      'Type the word above to enable this button.';

  @override
  String get restoreDialogConfirm => 'Replace all data';

  @override
  String get dialogCancel => 'Cancel';

  @override
  String get importSectionTitle => 'Import from the old TaskFlow';

  @override
  String get importIntro =>
      'Choose the export file from the old app. You see exactly what will change before anything is saved.';

  @override
  String get importChooseButton => 'Choose file';

  @override
  String get importPickerTitle => 'Choose a TaskFlow export';

  @override
  String get importReading => 'Reading the file';

  @override
  String get importErrNotJson =>
      'This file is not a TaskFlow export: it could not be read as JSON.';

  @override
  String get importErrNotGzip =>
      'This file looks compressed but could not be decompressed. It may be damaged.';

  @override
  String get importErrNotAnObject =>
      'This file is not a TaskFlow export: it does not hold a data object.';

  @override
  String get importErrMissingVersion =>
      'This file has no export version, so it is not a TaskFlow export.';

  @override
  String get importErrUnsupportedVersion =>
      'This export has a version this app cannot read. Export again from the old app.';

  @override
  String get importErrMissingTasks =>
      'This file has no tasks section, so it is not a full TaskFlow export.';

  @override
  String get importErrWrongCollectionType =>
      'A section of this file has the wrong shape. The file may be damaged.';

  @override
  String get importErrTooLarge =>
      'This file is far larger than any TaskFlow export and was not opened.';

  @override
  String get importErrUnknown => 'The file could not be opened.';

  @override
  String get importErrNothingChanged => 'Nothing was changed.';

  @override
  String get importRunFailedTitle => 'The import could not start';

  @override
  String get importRunFailedBody =>
      'Nothing was saved. Your data is unchanged. Try again, and if it keeps happening restart TaskFlow.';

  @override
  String get importChooseAnother => 'Choose another file';

  @override
  String get importCheckingTitle => 'Checking what would change';

  @override
  String get importCancel => 'Cancel';

  @override
  String get importPhasePlanning => 'Reading records';

  @override
  String get importPhaseArchiving => 'Keeping a copy of the file';

  @override
  String get importPhaseWriting => 'Saving records';

  @override
  String get importPhaseReconciling => 'Checking account balances';

  @override
  String get importPhaseCommitting => 'Finishing';

  @override
  String importProgressCount(int done, int total) {
    return '$done of $total';
  }

  @override
  String get importReviewTitle => 'Ready to import';

  @override
  String importFileLine(String name, String size) {
    return '$name, $size';
  }

  @override
  String importExportedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Exported $dateString';
  }

  @override
  String importExportVersion(int version) {
    return 'Export version $version';
  }

  @override
  String importReadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records in the file',
      one: '1 record in the file',
    );
    return '$_temp0';
  }

  @override
  String importDeferred(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records belong',
      one: '1 record belongs',
    );
    return '$_temp0 to features that arrive in a later phase. They stay in your original file and are not imported yet.';
  }

  @override
  String get importChangesTitle => 'What will change';

  @override
  String get importRecordsTitle => 'Records';

  @override
  String importCountNew(int count) {
    return '$count new';
  }

  @override
  String importCountUpdated(int count) {
    return '$count updated';
  }

  @override
  String importCountUnchanged(int count) {
    return '$count unchanged';
  }

  @override
  String importCountSkipped(int count) {
    return '$count skipped';
  }

  @override
  String importWarningsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count warnings',
      one: '1 warning',
      zero: 'No warnings',
    );
    return '$_temp0';
  }

  @override
  String importWarningsMore(int count) {
    return 'and $count more, listed in the saved report';
  }

  @override
  String importMissingFromFile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count records imported earlier are not in this file. They are kept.',
      one: '1 record imported earlier is not in this file. It is kept.',
    );
    return '$_temp0';
  }

  @override
  String get importAllUnchangedTitle => 'Everything is already imported';

  @override
  String importAllUnchangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count records',
      one: 'The 1 record',
    );
    return '$_temp0 in this file are already in TaskFlow and unchanged. There is nothing to import.';
  }

  @override
  String get importNothingNewTitle => 'Nothing new to import';

  @override
  String get importNothingNewBody =>
      'Every record in this file is already in TaskFlow, or was deleted or changed here and is left alone.';

  @override
  String get importConfirmButton => 'Import';

  @override
  String get importDoneButton => 'Done';

  @override
  String get importConfirmTitle => 'Import into TaskFlow?';

  @override
  String importConfirmBody(int created, int updated) {
    String _temp0 = intl.Intl.pluralLogic(
      created,
      locale: localeName,
      other: '$created new records',
      one: '1 new record',
    );
    String _temp1 = intl.Intl.pluralLogic(
      updated,
      locale: localeName,
      other: '$updated updated records',
      one: '1 updated record',
    );
    return '$_temp0 and $_temp1 will be saved. Your existing data stays. If anything goes wrong, nothing is saved.';
  }

  @override
  String get importRunningTitle => 'Importing';

  @override
  String get importResultDoneTitle => 'Import finished';

  @override
  String get importResultDoneBody => 'Your data is saved.';

  @override
  String get importResultFailedTitle => 'The import failed';

  @override
  String get importResultFailedBody =>
      'Nothing was saved. Your data is unchanged.';

  @override
  String get importResultCancelledTitle => 'Import cancelled';

  @override
  String get importResultCancelledBody =>
      'Nothing was saved. Your data is unchanged.';

  @override
  String get importBlockedTitle => 'Import stopped: balances do not match';

  @override
  String importBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts have balances that do not match',
      one: '1 account has a balance that does not match',
    );
    return '$_temp0 the old app. Nothing was saved.';
  }

  @override
  String get importBlockedHelp =>
      'Usually a record in the old app could not be imported exactly, for example an amount with fractions of a cent. Close this and fix it in the old app, or, if you understand the difference, import anyway.';

  @override
  String get importBlockedClose => 'Close';

  @override
  String get importOverrideButton => 'Import anyway';

  @override
  String get importOverrideTitle => 'Import despite mismatched balances?';

  @override
  String get importOverrideBody =>
      'After this import the balances marked as not matching will differ from the old app. They are saved as they are, and the report records that you chose this. This is not the recommended choice.';

  @override
  String get importOverrideAck =>
      'I understand the balances will not match the old app';

  @override
  String get importOverrideDisabledReason =>
      'Tick the box above to enable this button.';

  @override
  String get importOverrideConfirm => 'Import anyway';

  @override
  String get reconTitle => 'Account balances';

  @override
  String reconAccountFallback(int number) {
    return 'Account $number';
  }

  @override
  String get reconStatusMatch => 'Matches the old app';

  @override
  String get reconStatusDrift =>
      'Matches, but the old app\'s saved balance was off';

  @override
  String get reconStatusMismatch => 'Does not match the old app';

  @override
  String get reconStatusMismatchRounding =>
      'Does not match: rounding difference';

  @override
  String reconDetail(String tf, String old) {
    return 'TaskFlow $tf. The old app\'s records add up to $old.';
  }

  @override
  String reconDetailDrift(String tf, String stored, String old) {
    return 'TaskFlow $tf. The old app showed $stored but its own records add up to $old.';
  }

  @override
  String get reconUnknown => 'an amount that could not be worked out';

  @override
  String reconSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records for this account could not be imported.',
      one: '1 record for this account could not be imported.',
    );
    return '$_temp0';
  }

  @override
  String get reportSaveJson => 'Save report (JSON)';

  @override
  String get reportSaveText => 'Save report (text)';

  @override
  String get reportSavePickerTitle => 'Save the import report';

  @override
  String get reportSaved => 'Report saved.';

  @override
  String get reportSaveFailed => 'The report could not be saved.';

  @override
  String get tableAreas => 'Areas';

  @override
  String get tableProjects => 'Projects';

  @override
  String get tableTasks => 'Tasks';

  @override
  String get tableSubtasks => 'Subtasks';

  @override
  String get tableTags => 'Tags';

  @override
  String get tableTaskTags => 'Tag links';

  @override
  String get tableRecurrenceRules => 'Repeat rules';

  @override
  String get tableRecurrenceOverrides => 'Repeat exceptions';

  @override
  String get tableHabits => 'Habits';

  @override
  String get tableHabitCompletions => 'Habit check-ins';

  @override
  String get tableHabitSkips => 'Habit skips';

  @override
  String get tableAccounts => 'Accounts';

  @override
  String get tableFinanceCategories => 'Finance categories';

  @override
  String get tableTransactions => 'Transactions';

  @override
  String get tableTransfers => 'Transfers';

  @override
  String get tasklistTitle => 'Tasks';

  @override
  String get tasklistTabsLabel => 'Smart views';

  @override
  String get tasklistTabAll => 'All';

  @override
  String get tasklistTabInbox => 'Inbox';

  @override
  String get tasklistTabToday => 'Today';

  @override
  String get tasklistTabUpcoming => 'Upcoming';

  @override
  String get tasklistTabAnytime => 'Anytime';

  @override
  String get tasklistTabSomeday => 'Someday';

  @override
  String get tasklistSearchHint => 'Search tasks';

  @override
  String get tasklistSearchLabel => 'Search tasks in this view';

  @override
  String get tasklistSearchClear => 'Clear search';

  @override
  String get tasklistFilterProject => 'Project';

  @override
  String get tasklistFilterTag => 'Tag';

  @override
  String get tasklistFilterPriority => 'Priority';

  @override
  String get tasklistFilterStatus => 'Status';

  @override
  String tasklistFilterProjectActive(String name) {
    return 'Project: $name';
  }

  @override
  String tasklistFilterTagActive(String name) {
    return 'Tag: $name';
  }

  @override
  String tasklistFilterPriorityActive(String names) {
    return 'Priority: $names';
  }

  @override
  String tasklistFilterStatusActive(String names) {
    return 'Status: $names';
  }

  @override
  String tasklistFilterRemove(String filter) {
    return 'Remove $filter filter';
  }

  @override
  String get tasklistFilterClearAll => 'Clear filters';

  @override
  String get tasklistFilters => 'Filters';

  @override
  String tasklistFiltersCount(int count) {
    return 'Filters ($count)';
  }

  @override
  String get tasklistMoreMenu => 'More task options';

  @override
  String get tasklistNoProject => 'No project';

  @override
  String get tasklistNoTag => 'No tag';

  @override
  String get tasklistPickerSearch => 'Search';

  @override
  String get tasklistPickerSearchLabel => 'Search the list';

  @override
  String get tasklistPickerNoResults => 'Nothing matches that search.';

  @override
  String get tasklistPickerEmpty => 'There is nothing to choose yet.';

  @override
  String get tasklistPickerDone => 'Done';

  @override
  String get tasklistPickProjectLabel => 'Choose a project';

  @override
  String get tasklistPickTag => 'Choose a tag';

  @override
  String get tasklistPickPriority => 'Choose a priority';

  @override
  String get tasklistPickStatus => 'Choose a status';

  @override
  String get tasklistStatusCompleted => 'Completed';

  @override
  String get tasklistStatusInProgress => 'In progress';

  @override
  String get tasklistStatusPending => 'Pending';

  @override
  String get tasklistStatusNotStarted => 'Not started';

  @override
  String get tasklistStatusOnHold => 'On hold';

  @override
  String get tasklistStatusCancelled => 'Cancelled';

  @override
  String tasklistSortBy(String name) {
    return 'Sort: $name';
  }

  @override
  String get tasklistSortMenu => 'Sort order';

  @override
  String get tasklistSortManual => 'Manual';

  @override
  String get tasklistSortDue => 'Due date';

  @override
  String get tasklistSortPriority => 'Priority';

  @override
  String get tasklistSortTitle => 'Title';

  @override
  String get tasklistSortEdited => 'Recently edited';

  @override
  String tasklistGroupBy(String name) {
    return 'Group: $name';
  }

  @override
  String get tasklistGroupMenu => 'Grouping';

  @override
  String get tasklistGroupNone => 'None';

  @override
  String get tasklistGroupDue => 'Due date';

  @override
  String get tasklistGroupProject => 'Project';

  @override
  String get tasklistGroupPriority => 'Priority';

  @override
  String get tasklistGroupTag => 'Tag';

  @override
  String get tasklistGroupOverdue => 'Overdue';

  @override
  String get tasklistGroupToday => 'Today';

  @override
  String get tasklistGroupTomorrow => 'Tomorrow';

  @override
  String get tasklistGroupThisWeek => 'This week';

  @override
  String get tasklistGroupLater => 'Later';

  @override
  String get tasklistGroupNoDate => 'No date';

  @override
  String tasklistCollapseGroup(String name) {
    return 'Collapse $name';
  }

  @override
  String tasklistExpandGroup(String name) {
    return 'Expand $name';
  }

  @override
  String get tasklistDensityCompact => 'Use compact rows';

  @override
  String get tasklistDensityComfortable => 'Use comfortable rows';

  @override
  String get tasklistAddLabel => 'Add a task';

  @override
  String get tasklistAddButton => 'Add';

  @override
  String get tasklistAddFailed => 'The task could not be added.';

  @override
  String get tasklistAddHint => 'Add a task to your Inbox';

  @override
  String get tasklistAddHintToday => 'Add a task due today';

  @override
  String get tasklistAddHintUpcoming => 'Add a task due tomorrow';

  @override
  String get tasklistAddHintAnytime => 'Add a task for later';

  @override
  String get tasklistAddHintSomeday => 'Add a task for someday';

  @override
  String get tasklistAddHintInbox => 'Add a task to your Inbox';

  @override
  String get tasklistDueToday => 'Today';

  @override
  String get tasklistDueTomorrow => 'Tomorrow';

  @override
  String tasklistDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count days',
      one: 'In $count day',
    );
    return '$_temp0';
  }

  @override
  String tasklistDueOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days overdue',
      one: '$count day overdue',
    );
    return '$_temp0';
  }

  @override
  String tasklistEstimateH(int hours) {
    return '${hours}h';
  }

  @override
  String tasklistEstimateM(int minutes) {
    return '${minutes}m';
  }

  @override
  String tasklistEstimateHM(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String tasklistMoreTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more tags',
      one: '$count more tag',
    );
    return '$_temp0';
  }

  @override
  String tasklistSubtasksDone(int done, int total) {
    return '$done of $total subtasks done';
  }

  @override
  String get tasklistPinned => 'Pinned';

  @override
  String get tasklistCompleted => 'Completed';

  @override
  String tasklistCompleteLabel(String title) {
    return 'Complete $title';
  }

  @override
  String tasklistReopenLabel(String title) {
    return 'Reopen $title';
  }

  @override
  String tasklistSelectLabel(String title) {
    return 'Select $title';
  }

  @override
  String tasklistDragHandle(String title) {
    return 'Drag to reorder $title';
  }

  @override
  String get tasklistMore => 'More actions';

  @override
  String get tasklistRowMenu => 'Task actions';

  @override
  String get tasklistActionOpen => 'Open';

  @override
  String get tasklistActionComplete => 'Complete';

  @override
  String get tasklistActionReopen => 'Reopen';

  @override
  String get tasklistActionDue => 'Set due date';

  @override
  String get tasklistActionPriority => 'Set priority';

  @override
  String get tasklistActionProject => 'Move to project';

  @override
  String get tasklistActionTag => 'Add tag';

  @override
  String get tasklistActionPin => 'Pin';

  @override
  String get tasklistActionUnpin => 'Unpin';

  @override
  String get tasklistActionSomeday => 'Move to Someday';

  @override
  String get tasklistActionUnSomeday => 'Take out of Someday';

  @override
  String get tasklistActionDuplicate => 'Duplicate';

  @override
  String get tasklistActionMoveUp => 'Move up';

  @override
  String get tasklistActionMoveDown => 'Move down';

  @override
  String get tasklistActionSelect => 'Select';

  @override
  String get tasklistActionDelete => 'Delete';

  @override
  String get tasklistMoveUnavailable =>
      'No task in the same project to move past.';

  @override
  String get tasklistCompletedToast => 'Task completed.';

  @override
  String get tasklistReopenedToast => 'Task reopened.';

  @override
  String get tasklistPinnedToast => 'Task pinned.';

  @override
  String get tasklistUnpinned => 'Task unpinned.';

  @override
  String get tasklistDuplicated => 'Task duplicated.';

  @override
  String tasklistDueSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Due date updated for $count tasks.',
      one: 'Due date updated for $count task.',
    );
    return '$_temp0';
  }

  @override
  String tasklistPrioritySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Priority updated for $count tasks.',
      one: 'Priority updated for $count task.',
    );
    return '$_temp0';
  }

  @override
  String tasklistProjectSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Project updated for $count tasks.',
      one: 'Project updated for $count task.',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedaySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moved to Someday for $count tasks.',
      one: 'Moved to Someday for $count task.',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedayCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Taken out of Someday for $count tasks.',
      one: 'Taken out of Someday for $count task.',
    );
    return '$_temp0';
  }

  @override
  String tasklistBulkCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks completed.',
      one: '$count task completed.',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tag added for $count tasks.',
      one: 'Tag added for $count task.',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tag removed for $count tasks.',
      one: 'Tag removed for $count task.',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks deleted.',
      one: '$count task deleted.',
    );
    return '$_temp0';
  }

  @override
  String tasklistSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get tasklistSelectionClear => 'Clear selection';

  @override
  String get tasklistSelectMenu => 'Select';

  @override
  String get tasklistSelectAll => 'Select all shown';

  @override
  String get tasklistSelectInvert => 'Invert selection';

  @override
  String get tasklistSelectNone => 'Select none';

  @override
  String get tasklistBulkMore => 'More bulk actions';

  @override
  String get tasklistBulkComplete => 'Complete';

  @override
  String get tasklistBulkDue => 'Due date';

  @override
  String get tasklistBulkPriority => 'Priority';

  @override
  String get tasklistBulkProject => 'Project';

  @override
  String get tasklistBulkAddTag => 'Add tag';

  @override
  String get tasklistBulkRemoveTag => 'Remove tag';

  @override
  String get tasklistBulkSomeday => 'Someday';

  @override
  String get tasklistBulkDelete => 'Delete';

  @override
  String tasklistBulkPartial(int updated, int total, int failed) {
    return '$updated of $total updated, $failed failed';
  }

  @override
  String get tasklistCancel => 'Cancel';

  @override
  String get tasklistDeleteConfirm => 'Delete';

  @override
  String tasklistDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count tasks?',
      one: 'Delete this task?',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'These tasks and what belongs to them will be deleted. You can undo this for a short while.',
      one:
          'The task and what belongs to it will be deleted. You can undo this for a short while.',
    );
    return '$_temp0';
  }

  @override
  String get tasklistDeleteTasks => 'Tasks';

  @override
  String get tasklistDeleteSubtasks => 'Subtasks';

  @override
  String get tasklistDeleteTagLinks => 'Tag links';

  @override
  String get tasklistDeleteRules => 'Repeat rules';

  @override
  String tasklistFailTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks were not changed',
      one: '1 task was not changed',
    );
    return '$_temp0';
  }

  @override
  String get tasklistFailAllOrNothing =>
      'The change could not be saved, so none of the tasks were changed.';

  @override
  String tasklistFailSummary(int updated, int total, int failed) {
    return '$updated of $total updated, $failed failed.';
  }

  @override
  String tasklistFailRow(String title, String reason) {
    return '$title: $reason';
  }

  @override
  String get tasklistFailNotFound => 'it no longer exists';

  @override
  String get tasklistFailProject => 'the project no longer exists';

  @override
  String get tasklistFailRolledBack => 'the change was rolled back';

  @override
  String get tasklistFailUnknownTask => 'Unknown task';

  @override
  String tasklistFailMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more',
      one: 'and 1 more',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyFirstTitle => 'No tasks yet';

  @override
  String get tasklistEmptyFirst =>
      'Add your first task above, or capture one with Ctrl+N.';

  @override
  String get tasklistEmptyFirstTouch =>
      'Add your first task above, or tap the capture button.';

  @override
  String get tasklistEmptyFirstAction => 'Capture a task';

  @override
  String get tasklistEmptyNoResultsTitle => 'No tasks match';

  @override
  String get tasklistEmptyNoResults =>
      'Nothing in this view matches the search and filters.';

  @override
  String tasklistEmptyHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks are hidden by your filters.',
      one: '1 task is hidden by your filters.',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyTodayDoneTitle => 'All done for today';

  @override
  String get tasklistEmptyTodayDone => 'Everything that was due is finished.';

  @override
  String get tasklistEmptyTodayTitle => 'Nothing is due today';

  @override
  String get tasklistEmptyToday => 'No task is due today and none are overdue.';

  @override
  String get tasklistEmptyInboxTitle => 'Inbox is clear';

  @override
  String get tasklistEmptyInbox =>
      'Tasks you add without a date or project land here.';

  @override
  String get tasklistEmptyUpcomingTitle => 'Nothing coming up';

  @override
  String get tasklistEmptyUpcoming =>
      'Tasks due in the next 30 days appear here.';

  @override
  String get tasklistEmptyAnytimeTitle => 'Nothing for later';

  @override
  String get tasklistEmptyAnytime =>
      'Tasks without a near deadline appear here.';

  @override
  String get tasklistEmptySomedayTitle => 'Nothing parked';

  @override
  String get tasklistEmptySomeday =>
      'Tasks you move to Someday wait here, with no pressure.';

  @override
  String get tasklistEmptyAllTitle => 'No open tasks';

  @override
  String get tasklistEmptyAll => 'Every task you have is finished.';

  @override
  String get tasklistDatePrevMonth => 'Previous month';

  @override
  String get tasklistDateNextMonth => 'Next month';

  @override
  String get tasklistDateToday => 'Today';

  @override
  String get tasklistDateTomorrow => 'Tomorrow';

  @override
  String get tasklistDateNextWeek => 'Next week';

  @override
  String get tasklistDateWeekend => 'Weekend';

  @override
  String get tasklistDateNone => 'No date';

  @override
  String get tasklistDateHasTasks => 'has tasks';

  @override
  String get tasklistDateTodayMarker => 'today';

  @override
  String get tasklistDatePickerLabel => 'Choose a date';

  @override
  String tasklistSelectedOfVisible(int count, int visible) {
    return '$count selected of $visible shown';
  }

  @override
  String tasklistUndoPartial(int reverted, int skipped, String titles) {
    return '$reverted reverted, $skipped skipped: $titles';
  }

  @override
  String tasklistUndoSkippedTitles(String titles, int count) {
    return '$titles and $count more';
  }

  @override
  String get legacyExportTitle => 'Export for the old app';

  @override
  String get legacyExportIntro =>
      'Writes your tasks, subtasks, projects, areas and repeating tasks in the old TaskFlow web app\'s format, so you can open them there.';

  @override
  String get legacyExportMergeWarning =>
      'In the old app choose Merge, never Replace. Replace deletes everything in the old app first, including the data this file does not contain (habits, notes, money and more).';

  @override
  String get legacyExportLimits =>
      'Merge only adds and updates. Anything you deleted here stays in the old app. Repeating tasks with an end date or a count keep repeating there, because the old app has no end condition.';

  @override
  String get legacyExportButton => 'Export for the old app';

  @override
  String get legacyExportGzipButton => 'Export compressed (.gz)';

  @override
  String get legacyExportWorking => 'Preparing the export';

  @override
  String get legacyExportWorkingCaption =>
      'Reading your tasks. Nothing is changed.';

  @override
  String legacyExportSaved(
      int tasks, int subtasks, int repeating, int organisation) {
    return 'Saved $tasks tasks, $subtasks subtasks, $repeating repeating tasks and $organisation projects and areas. Import the file in the old app with Merge.';
  }

  @override
  String legacyExportEndConditions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count repeating tasks have an end condition the old app cannot keep.',
      one: '1 repeating task has an end condition the old app cannot keep.',
    );
    return '$_temp0';
  }

  @override
  String get legacyExportFailed =>
      'The export could not be saved. Your data is unchanged.';

  @override
  String get legacyExportConfirmTitle => 'Export for the old app?';

  @override
  String get legacyExportConfirmBody =>
      'In the old app choose Merge, never Replace. Replace deletes everything the old app has that this file does not contain (habits, finance, notes and more).';

  @override
  String get legacyExportConfirmFileName =>
      'The file name contains MERGE-ONLY as a reminder.';

  @override
  String legacyExportConfirmLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Last export for the old app: $dateString.';
  }

  @override
  String get legacyExportConfirmNever =>
      'You have not exported for the old app on this device yet.';

  @override
  String get legacyExportConfirmButton => 'Export, I will choose Merge';

  @override
  String get legacyExportCancel => 'Cancel export';

  @override
  String legacyExportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count rows were skipped, because they would overwrite fields in the old app.',
      one:
          '1 row was skipped, because it would overwrite fields in the old app.',
    );
    return '$_temp0';
  }

  @override
  String get reminderNotificationBody => 'Reminder';

  @override
  String get reminderActionDone => 'Mark done';

  @override
  String get reminderActionSnooze => 'Snooze 10 min';

  @override
  String get taskFormTitleNew => 'New task';

  @override
  String get taskFormTitleEdit => 'Edit task';

  @override
  String get taskFormGoneTitle => 'This task is no longer here';

  @override
  String get taskFormGoneBody =>
      'It may have been deleted. Nothing was changed.';

  @override
  String get taskFormFieldTitle => 'Title';

  @override
  String get taskFormFieldNotes => 'Notes';

  @override
  String get taskFormFieldProject => 'Project';

  @override
  String get taskFormFieldTags => 'Tags';

  @override
  String get taskFormFieldStatus => 'Status';

  @override
  String get taskFormFieldPriority => 'Priority';

  @override
  String get taskFormFieldDueDate => 'Due date';

  @override
  String get taskFormFieldDueTime => 'Due time';

  @override
  String get taskFormFieldStartDate => 'Start date';

  @override
  String get taskFormFieldEstimate => 'Estimate';

  @override
  String get taskFormFieldReminders => 'Reminders';

  @override
  String get taskFormFieldRepeat => 'Repeat';

  @override
  String get taskFormFieldSubtasks => 'Subtasks';

  @override
  String get taskFormRequired => 'Required';

  @override
  String get taskFormTitleHint => 'What needs doing?';

  @override
  String get taskFormNotesHint => 'Add notes';

  @override
  String get taskFormProjectHint => 'No project';

  @override
  String get taskFormTagsHint => 'Add tags';

  @override
  String get taskFormDateHint => 'No date';

  @override
  String get taskFormTimeHint => 'No time';

  @override
  String get taskFormEstimateHint => 'For example 1h 30m';

  @override
  String get taskFormStatusNotStarted => 'Not started';

  @override
  String get taskFormStatusInProgress => 'In progress';

  @override
  String get taskFormStatusPending => 'Pending';

  @override
  String get taskFormStatusOnHold => 'On hold';

  @override
  String get taskFormStatusCompleted => 'Completed';

  @override
  String get taskFormStatusCancelled => 'Cancelled';

  @override
  String get taskFormErrTitleBlank => 'Give the task a title.';

  @override
  String taskFormErrTitleTooLong(int max) {
    return 'Titles can be up to $max characters.';
  }

  @override
  String get taskFormErrDueBeforeStart =>
      'The due date is before the start date.';

  @override
  String get taskFormErrEstimateTooLong => 'An estimate can be up to 7 days.';

  @override
  String get taskFormErrEstimateInvalid =>
      'Enter a time such as 45m or 1h 30m.';

  @override
  String taskFormErrSubtaskTooLong(int max) {
    return 'Subtask titles can be up to $max characters.';
  }

  @override
  String get taskFormErrReminderNeedsDue => 'Set a due date for this reminder.';

  @override
  String get taskFormErrReminderIncomplete => 'Choose a date and a time.';

  @override
  String get taskFormDueTimeNeedsDate => 'Set a due date first.';

  @override
  String get taskFormSave => 'Save';

  @override
  String get taskFormSaveAndAdd => 'Save and add another';

  @override
  String get taskFormCancel => 'Cancel';

  @override
  String get taskFormSaveDisabledTitle => 'Add a title to save.';

  @override
  String get taskFormSaveDisabledFix => 'Fix the highlighted fields to save.';

  @override
  String get taskFormSaveDisabledNoChange => 'There are no changes to save.';

  @override
  String get taskFormToastCreated => 'Task added.';

  @override
  String get taskFormToastUpdated => 'Task updated.';

  @override
  String get taskFormToastDuplicated => 'Task duplicated.';

  @override
  String get taskFormToastDeleted => 'Task deleted.';

  @override
  String get taskFormSaveFailed =>
      'The task could not be saved. Your edits are still here.';

  @override
  String get taskFormProjectGone =>
      'That project no longer exists. Choose another; your edits are still here.';

  @override
  String get taskFormTagGone =>
      'A tag you picked no longer exists. Choose again; your edits are still here.';

  @override
  String get taskFormTaskDeleted =>
      'This task was deleted elsewhere, so it could not be saved.';

  @override
  String get taskFormDelete => 'Delete task';

  @override
  String get taskFormDeleteTitle => 'Delete this task?';

  @override
  String taskFormDeleteMessage(String title) {
    return 'This deletes “$title” and what belongs to it.';
  }

  @override
  String get taskFormDeleteTask => 'Task';

  @override
  String get taskFormDeleteSubtasks => 'Subtasks';

  @override
  String get taskFormDeleteTags => 'Tag links';

  @override
  String get taskFormDeleteReminders => 'Reminders';

  @override
  String get taskFormDeleteRules => 'Repeat rules';

  @override
  String get taskFormDeleteOther => 'Other items';

  @override
  String get taskFormDeleteConfirm => 'Delete';

  @override
  String get taskFormDeleteFailed => 'The task could not be deleted.';

  @override
  String get taskFormDuplicate => 'Duplicate';

  @override
  String get taskFormDuplicateDisabled => 'Save your changes first.';

  @override
  String get taskFormDuplicateFailed => 'The task could not be duplicated.';

  @override
  String get taskFormSubtaskHint => 'Add a subtask';

  @override
  String get taskFormSubtaskAdd => 'Add';

  @override
  String get taskFormSubtaskTitle => 'Subtask title';

  @override
  String get taskFormSubtaskDone => 'Done';

  @override
  String get taskFormSubtaskRemove => 'Remove subtask';

  @override
  String get taskFormSubtaskUp => 'Move subtask up';

  @override
  String get taskFormSubtaskDown => 'Move subtask down';

  @override
  String get taskFormReminderAdd => 'Add reminder';

  @override
  String get taskFormReminderRemove => 'Remove reminder';

  @override
  String get taskFormReminderAtDue => 'At due time';

  @override
  String get taskFormReminderBeforeDue => 'Before due';

  @override
  String get taskFormReminderAbsolute => 'At a set time';

  @override
  String get taskFormReminderMode => 'Reminder type';

  @override
  String get taskFormReminderOffset => 'How long before';

  @override
  String get taskFormReminderDate => 'Reminder date';

  @override
  String get taskFormReminderTime => 'Reminder time';

  @override
  String taskFormOffsetMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes before',
      one: '$count minute before',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours before',
      one: '$count hour before',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '$count day before',
    );
    return '$_temp0';
  }

  @override
  String get taskFormRepeatNone => 'Does not repeat';

  @override
  String get taskFormRepeatPaused => 'Paused';

  @override
  String get taskFormRepeatEdit => 'Edit repeat';

  @override
  String get taskFormRepeatDisabledNew =>
      'Save the task first, then set how it repeats.';

  @override
  String get taskFormRepeatDisabledLater =>
      'Editing repeats from here arrives with the recurring tasks update.';

  @override
  String get taskFormSomeday => 'Someday';

  @override
  String get taskFormPinned => 'Pinned';

  @override
  String get taskFormMoreShow => 'More options';

  @override
  String get taskFormMoreHide => 'Fewer options';

  @override
  String get taskFormProjectSearch => 'Search projects';

  @override
  String get taskFormProjectNoResults => 'No projects match.';

  @override
  String get taskFormProjectEmpty =>
      'No projects yet. Type a name to create one.';

  @override
  String get taskFormProjectPicker => 'Choose a project';

  @override
  String get taskFormProjectLoading => 'Loading projects';

  @override
  String get taskFormProjectNone => 'No project';

  @override
  String taskFormProjectCreate(String name) {
    return 'Create project “$name”';
  }

  @override
  String get taskFormProjectCreateFailed => 'The project could not be created.';

  @override
  String taskFormProjectExists(String name) {
    return 'A project called “$name” already exists.';
  }

  @override
  String get taskFormTagSearch => 'Search tags';

  @override
  String get taskFormTagNoResults => 'No tags match.';

  @override
  String get taskFormTagEmpty => 'No tags yet. Type a name to create one.';

  @override
  String get taskFormTagPicker => 'Choose tags';

  @override
  String get taskFormTagLoading => 'Loading tags';

  @override
  String taskFormTagCreate(String name) {
    return 'Create tag “$name”';
  }

  @override
  String get taskFormTagCreateFailed => 'The tag could not be created.';

  @override
  String taskFormTagExists(String name) {
    return 'A tag called “$name” already exists.';
  }

  @override
  String get taskFormPickerClose => 'Close';

  @override
  String get taskFormPickerDone => 'Done';

  @override
  String taskFormMonthTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String taskFormDayName(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.yMMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String taskFormDateValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get taskFormDatePrev => 'Previous month';

  @override
  String get taskFormDateNext => 'Next month';

  @override
  String get taskFormDateToday => 'Today';

  @override
  String get taskFormDateTomorrow => 'Tomorrow';

  @override
  String get taskFormDateNextWeek => 'Next week';

  @override
  String get taskFormDateWeekend => 'This weekend';

  @override
  String get taskFormDateClear => 'No date';

  @override
  String get taskFormDateHasTasks => 'has tasks';

  @override
  String get taskFormDateTodayMarker => 'today';

  @override
  String get taskFormDatePicker => 'Choose a date';

  @override
  String get taskFormTimeEntry => 'Time';

  @override
  String get taskFormTimeEntryHint => 'Type a time, for example 9:30';

  @override
  String get taskFormTimeInvalid => 'That is not a time.';

  @override
  String get taskFormTimeClear => 'No time';

  @override
  String get taskFormTimePicker => 'Choose a time';

  @override
  String get taskFormConflictTitle => 'This task was changed elsewhere';

  @override
  String get taskFormConflictBody =>
      'It changed after you opened it. Reload to see the latest version and drop your edits, or save yours over it.';

  @override
  String get taskFormConflictReload => 'Reload';

  @override
  String get taskFormConflictOverwrite => 'Save mine anyway';

  @override
  String get taskFormSomedayNote =>
      'Someday tasks stay out of Today and Upcoming, even with a date.';

  @override
  String get captureTitle => 'Quick capture';

  @override
  String get captureInputLabel => 'Task title';

  @override
  String get captureInputHint => 'What needs doing?';

  @override
  String get captureAdd => 'Add task';

  @override
  String get captureClose => 'Close';

  @override
  String get captureMore => 'More options';

  @override
  String get captureKeys =>
      'Enter adds and keeps this open. Ctrl+Enter adds and closes. Esc closes.';

  @override
  String get captureDueToday => 'Today';

  @override
  String get captureDueTomorrow => 'Tomorrow';

  @override
  String get captureDuePick => 'Pick a date';

  @override
  String get captureProject => 'Project';

  @override
  String get capturePriority => 'Priority';

  @override
  String get captureTags => 'Tags';

  @override
  String get captureDestinationInbox => 'Goes to your Inbox';

  @override
  String captureDestinationProject(String name) {
    return 'Goes to $name';
  }

  @override
  String get captureBlank => 'Type a title to add the task.';

  @override
  String captureAdded(String title) {
    return 'Added “$title”.';
  }

  @override
  String get captureFailed =>
      'The task could not be added. What you typed is still here.';

  @override
  String get captureSticky => 'Remember project and priority';

  @override
  String get projectsTitle => 'Projects';

  @override
  String get projectsAdd => 'Add project';

  @override
  String get projectsAreasLink => 'Areas';

  @override
  String get projectsTagsLink => 'Tags';

  @override
  String get projectsCancel => 'Cancel';

  @override
  String get projectsSearchHint => 'Search projects';

  @override
  String get projectsSearchLabel => 'Search projects';

  @override
  String get projectsClearSearch => 'Clear search';

  @override
  String get projectsFilterStatusLabel => 'Filter by status';

  @override
  String get projectsFilterAll => 'All';

  @override
  String get projectsFilterAreaLabel => 'Filter by area';

  @override
  String get projectsFilterAllAreas => 'All areas';

  @override
  String get projectsAreaNone => 'No area';

  @override
  String get projectsLayoutLabel => 'Layout';

  @override
  String get projectsLayoutCards => 'Cards';

  @override
  String get projectsLayoutList => 'List';

  @override
  String get projectsStatusActive => 'Active';

  @override
  String get projectsStatusPaused => 'Paused';

  @override
  String get projectsStatusCompleted => 'Completed';

  @override
  String get projectsStatusArchived => 'Archived';

  @override
  String projectsGroupToggle(String name) {
    return 'Show or hide $name';
  }

  @override
  String projectsGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '$count project',
    );
    return '$_temp0';
  }

  @override
  String projectsGroupAddProject(String name) {
    return 'Add a project to $name';
  }

  @override
  String get projectsGroupEmpty => 'No projects in this area yet.';

  @override
  String get projectsGroupEmptyFiltered => 'No projects here match the filter.';

  @override
  String projectsCountOpen(int count) {
    return '$count open';
  }

  @override
  String projectsCountDone(int count) {
    return '$count done';
  }

  @override
  String projectsCountOverdue(int count) {
    return '$count overdue';
  }

  @override
  String get projectsCountsNone => 'No tasks yet';

  @override
  String get projectsEmptyTitle => 'No projects yet';

  @override
  String get projectsEmptyBody =>
      'A project is a goal with tasks. Areas group projects by part of your life, such as Work or Home. A project can also have no area.';

  @override
  String get projectsEmptySetUpAreas => 'Set up areas';

  @override
  String get projectsNoResultsTitle => 'No projects match';

  @override
  String get projectsNoResultsBody => 'Try another status, area or search.';

  @override
  String get projectsNoResultsClear => 'Clear filters';

  @override
  String projectsMenuLabel(String name) {
    return 'Actions for $name';
  }

  @override
  String get projectsMenuEdit => 'Edit';

  @override
  String get projectsMenuPause => 'Pause';

  @override
  String get projectsMenuResume => 'Resume';

  @override
  String get projectsMenuComplete => 'Mark completed';

  @override
  String get projectsMenuReopen => 'Reopen';

  @override
  String get projectsMenuArchive => 'Archive';

  @override
  String get projectsMenuRestore => 'Restore';

  @override
  String get projectsMenuMoveToArea => 'Move to area';

  @override
  String get projectsMenuDelete => 'Delete project';

  @override
  String projectsToastPaused(String name) {
    return 'Paused $name.';
  }

  @override
  String projectsToastResumed(String name) {
    return 'Resumed $name.';
  }

  @override
  String projectsToastCompleted(String name) {
    return 'Marked $name completed.';
  }

  @override
  String projectsToastReopened(String name) {
    return 'Reopened $name.';
  }

  @override
  String projectsToastArchived(String name) {
    return 'Archived $name.';
  }

  @override
  String projectsToastRestored(String name) {
    return 'Restored $name.';
  }

  @override
  String projectsToastMovedNone(String name) {
    return 'Moved $name out of its area.';
  }

  @override
  String projectsToastDeleted(String name) {
    return 'Deleted $name.';
  }

  @override
  String projectsToastMoved(String name, String area) {
    return 'Moved $name to $area.';
  }

  @override
  String projectsDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get projectsDeleteMessage =>
      'This deletes the project and everything in it. You can undo it for a few minutes.';

  @override
  String get projectsDeleteMessageEmpty =>
      'This project has no tasks. You can undo the delete for a few minutes.';

  @override
  String get projectsDeleteConfirm => 'Delete project';

  @override
  String get projectsDeleteTasks => 'Tasks deleted';

  @override
  String get projectsDeleteSubtasks => 'Subtasks deleted';

  @override
  String get projectsDeleteOther =>
      'Other items deleted (reminders, repeat rules, tag links)';

  @override
  String get projectsFormTitleNew => 'New project';

  @override
  String get projectsFormTitleEdit => 'Edit project';

  @override
  String get projectsFormResize => 'Resize panel';

  @override
  String get projectsFormSave => 'Save';

  @override
  String get projectsFormCreate => 'Create project';

  @override
  String get projectsFieldName => 'Name';

  @override
  String get projectsFieldArea => 'Area';

  @override
  String get projectsFieldColour => 'Colour';

  @override
  String get projectsFieldIcon => 'Icon';

  @override
  String get projectsFieldDescription => 'Description';

  @override
  String get projectsFieldStatus => 'Status';

  @override
  String get projectsFieldOptional => 'Optional';

  @override
  String get projectsErrorNameRequired => 'Give the project a name.';

  @override
  String projectsErrorNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String get projectsErrorAreaGone =>
      'That area was deleted. Choose another, or no area.';

  @override
  String get projectsColourNone => 'Not set';

  @override
  String get projectsColourCopper => 'Copper';

  @override
  String get projectsColourBlue => 'Blue';

  @override
  String get projectsColourGreen => 'Green';

  @override
  String get projectsColourAmber => 'Amber';

  @override
  String get projectsColourPurple => 'Purple';

  @override
  String get projectsColourRed => 'Red';

  @override
  String get projectsColourSlate => 'Slate';

  @override
  String get projectsColourOlive => 'Olive';

  @override
  String get projectsColourGrey => 'Grey';

  @override
  String get projectsColourNavy => 'Navy';

  @override
  String get projectsIconNone => 'Not set';

  @override
  String get projectsIconFolder => 'Folder';

  @override
  String get projectsIconTasks => 'Tasks';

  @override
  String get projectsIconCalendar => 'Calendar';

  @override
  String get projectsIconFlag => 'Flag';

  @override
  String get projectsIconStar => 'Star';

  @override
  String get projectsIconLabel => 'Label';

  @override
  String get projectsIconCategory => 'Category';

  @override
  String get projectsIconList => 'List';

  @override
  String get projectsIconChecklist => 'Checklist';

  @override
  String get projectsIconNote => 'Note';

  @override
  String get projectsIconBook => 'Book';

  @override
  String get projectsIconBolt => 'Lightning';

  @override
  String get projectsIconInsights => 'Chart';

  @override
  String get projectsIconRun => 'Running';

  @override
  String get projectsIconWalk => 'Walking';

  @override
  String get projectsIconFire => 'Flame';

  @override
  String get projectsIconSavings => 'Savings';

  @override
  String get projectsIconWallet => 'Wallet';

  @override
  String get projectsDetailBack => 'Back to Projects';

  @override
  String get projectsDetailEdit => 'Edit project';

  @override
  String get projectsDetailTasksHeading => 'Tasks';

  @override
  String get projectsDetailShowCompleted => 'Show completed';

  @override
  String get projectsDetailAddHint => 'Add a task to this project';

  @override
  String get projectsDetailAddLabel => 'Add a task to this project';

  @override
  String get projectsDetailAddButton => 'Add task';

  @override
  String get projectsDetailAddFailed => 'The task could not be added.';

  @override
  String get projectsDetailEmptyTitle => 'No tasks in this project';

  @override
  String projectsDetailEmptyBody(String name) {
    return 'Add the first task above. It goes into $name.';
  }

  @override
  String get projectsDetailEmptyAction => 'Add a task';

  @override
  String get projectsDetailAllDoneTitle => 'Everything here is done';

  @override
  String get projectsDetailAllDoneBody =>
      'Show completed tasks to see them again.';

  @override
  String projectsDetailCheckbox(String title) {
    return 'Complete $title';
  }

  @override
  String get projectsDueToday => 'Today';

  @override
  String get projectsDueTomorrow => 'Tomorrow';

  @override
  String get projectsStartersTitle => 'Start from a template';

  @override
  String get projectsStartersBody =>
      'A ready plan with milestones and dated tasks. You choose the name and the start date before anything is created.';

  @override
  String get projectsStarterUse => 'Use';

  @override
  String projectsStarterUseLabel(String name) {
    return 'Use the $name template';
  }

  @override
  String get projectsStartersAll => 'See all templates';

  @override
  String get projectsStartersFromTemplate => 'Start from a template instead';

  @override
  String get areasTitle => 'Areas';

  @override
  String get areasBack => 'Back';

  @override
  String get areasCancel => 'Cancel';

  @override
  String get areasAdd => 'Add area';

  @override
  String get areasIntro =>
      'Areas are the parts of your life that projects belong to, such as Work or Home. A project can also have no area.';

  @override
  String get areasEmptyTitle => 'No areas yet';

  @override
  String get areasEmptyBody =>
      'An area groups related projects, for example Work, Home or Health. You can also keep projects without any area.';

  @override
  String get areasGoToAreas => 'Go to Areas';

  @override
  String areasCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '$count project',
    );
    return '$_temp0';
  }

  @override
  String areasCountOpenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open tasks',
      one: '$count open task',
    );
    return '$_temp0';
  }

  @override
  String areasMenuLabel(String name) {
    return 'Actions for $name';
  }

  @override
  String get areasMenuEdit => 'Edit';

  @override
  String get areasMenuShowProjects => 'Show in Projects';

  @override
  String get areasMenuMoveUp => 'Move up';

  @override
  String get areasMenuMoveDown => 'Move down';

  @override
  String get areasMenuDelete => 'Delete area';

  @override
  String areasMoveUpLabel(String name) {
    return 'Move $name up';
  }

  @override
  String areasMoveDownLabel(String name) {
    return 'Move $name down';
  }

  @override
  String get areasMoveFirst => 'It is already first.';

  @override
  String get areasMoveLast => 'It is already last.';

  @override
  String areasDragHandle(String name) {
    return 'Drag to reorder $name';
  }

  @override
  String get areasFormTitleNew => 'New area';

  @override
  String get areasFormTitleEdit => 'Edit area';

  @override
  String get areasFormCreate => 'Create area';

  @override
  String get areasFormSave => 'Save';

  @override
  String get areasFieldName => 'Name';

  @override
  String get areasFieldColour => 'Colour';

  @override
  String get areasFieldDescription => 'Description';

  @override
  String get areasFieldOptional => 'Optional';

  @override
  String get areasErrorNameRequired => 'Give the area a name.';

  @override
  String areasErrorNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String areasDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get areasDeleteMessage =>
      'Its projects are moved out first, into No area. Only the area is deleted: its projects and their tasks are kept.';

  @override
  String get areasDeleteMessageEmpty =>
      'This area has no projects. Only the area is deleted.';

  @override
  String get areasDeleteConfirm => 'Move projects out and delete area';

  @override
  String get areasDeleteConfirmEmpty => 'Delete area';

  @override
  String get areasDeleteProjectsKept => 'Projects moved to No area';

  @override
  String get areasDeleteTasksKept => 'Open tasks kept';

  @override
  String areasToastDeleted(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Its $count projects are now in No area.',
      one: 'Its project is now in No area.',
    );
    return 'Deleted $name. $_temp0';
  }

  @override
  String areasToastDeletedEmpty(String name) {
    return 'Deleted $name.';
  }

  @override
  String get areasDetailAddProject => 'Add project';

  @override
  String get areasDetailEdit => 'Edit area';

  @override
  String get areasDetailEmptyTitle => 'No projects in this area';

  @override
  String get areasDetailEmptyBody =>
      'Add a project here, or move an existing one with its menu.';

  @override
  String get tagsTitle => 'Tags';

  @override
  String get tagsBack => 'Back';

  @override
  String get tagsCancel => 'Cancel';

  @override
  String get tagsAddHint => 'New tag name';

  @override
  String get tagsAddLabel => 'New tag name';

  @override
  String get tagsAddButton => 'Add tag';

  @override
  String tagsUseExisting(String name) {
    return 'Keep \"$name\" instead';
  }

  @override
  String get tagsSearchHint => 'Search tags';

  @override
  String get tagsSearchLabel => 'Search tags';

  @override
  String get tagsClearSearch => 'Clear search';

  @override
  String get tagsSortLabel => 'Sort tags';

  @override
  String get tagsSortName => 'Name';

  @override
  String get tagsSortUsage => 'Most used';

  @override
  String get tagsEmptyTitle => 'No tags yet';

  @override
  String get tagsEmptyBody =>
      'Tags mark tasks across projects, such as errand or waiting. Add one above, then put it on any task.';

  @override
  String get tagsEmptyAction => 'Add a tag';

  @override
  String get tagsNoResultsTitle => 'No tags match';

  @override
  String get tagsNoResultsBody => 'Try a different search.';

  @override
  String get tagsNoResultsClear => 'Clear search';

  @override
  String tagsUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '$count task',
    );
    return '$_temp0';
  }

  @override
  String get tagsErrorNameRequired => 'Give the tag a name.';

  @override
  String tagsErrorNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String tagsErrorTaken(String name) {
    return 'A tag called \"$name\" already exists.';
  }

  @override
  String tagsErrorSimilar(String name) {
    return 'That is too close to the existing tag \"$name\".';
  }

  @override
  String tagsMenuLabel(String name) {
    return 'Actions for $name';
  }

  @override
  String get tagsMenuRename => 'Rename';

  @override
  String get tagsMenuColour => 'Change colour';

  @override
  String get tagsMenuShowTasks => 'Show tasks';

  @override
  String get tagsMenuMerge => 'Merge into another tag';

  @override
  String get tagsMenuDelete => 'Delete tag';

  @override
  String get tagsColourLabel => 'Tag colour';

  @override
  String tagsRenameLabel(String name) {
    return 'Rename $name';
  }

  @override
  String get tagsRenameSave => 'Save';

  @override
  String tagsMergeInstead(String name, String existing) {
    return 'Merge \"$name\" into \"$existing\" instead';
  }

  @override
  String tagsMergeTitle(String name) {
    return 'Merge $name';
  }

  @override
  String tagsMergeMessage(String name) {
    return 'Every task tagged $name gets the tag you choose, then $name is removed.';
  }

  @override
  String get tagsMergeTargetLabel => 'Keep this tag';

  @override
  String get tagsMergeTargetHint => 'Choose a tag';

  @override
  String tagsMergeOption(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '$count task',
    );
    return '$name ($_temp0)';
  }

  @override
  String get tagsMergeNoOthers => 'There is no other tag to merge into.';

  @override
  String tagsMergeGain(String name) {
    return 'Tasks that gain $name';
  }

  @override
  String tagsMergeAlready(String name) {
    return 'Tasks that already have $name';
  }

  @override
  String tagsMergeRemoved(String name) {
    return 'Tag $name removed';
  }

  @override
  String get tagsMergeIrreversible => 'A merge cannot be undone.';

  @override
  String get tagsMergeConfirm => 'Merge tags';

  @override
  String get tagsMergeNeedTarget => 'Choose which tag to keep first.';

  @override
  String get tagsMergeBusy => 'Merging';

  @override
  String get tagsMergeFailed => 'The merge failed and nothing was changed.';

  @override
  String tagsToastMerged(String source, String target, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks gained',
      one: '$count task gained',
    );
    return 'Merged $source into $target. $_temp0 $target.';
  }

  @override
  String tagsDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get tagsDeleteMessage =>
      'The tag is removed from every task. The tasks themselves are kept.';

  @override
  String get tagsDeleteConfirm => 'Delete tag';

  @override
  String get tagsDeleteTasks => 'Tasks losing this tag';

  @override
  String tagsToastDeleted(String name) {
    return 'Deleted $name.';
  }

  @override
  String get rruleFormTitle => 'Repeat';

  @override
  String get rruleFormTitleNew => 'New repeating task';

  @override
  String get rruleFormResize => 'Resize the panel';

  @override
  String get rruleLoadFailed => 'The repeat could not be loaded.';

  @override
  String get rruleFieldTitle => 'Task';

  @override
  String get rruleTitleHint => 'What repeats, for example Water the plants';

  @override
  String get rruleFieldFrequency => 'Repeats';

  @override
  String get rruleFreqDaily => 'Every day';

  @override
  String get rruleFreqWeekdays => 'Every weekday';

  @override
  String get rruleFreqWeekly => 'Every week';

  @override
  String get rruleFreqBiweekly => 'Every 2 weeks';

  @override
  String get rruleFreqMonthly => 'Every month';

  @override
  String get rruleFreqLastDay => 'Last day of the month';

  @override
  String get rruleFreqCustom => 'Every N days';

  @override
  String get rruleFieldInterval => 'Repeat every';

  @override
  String get rruleIntervalUnit => 'days';

  @override
  String get rruleIntervalHelp =>
      'Whole days between one occurrence and the next.';

  @override
  String get rruleFieldStart => 'First date';

  @override
  String get rruleDateHint => 'Choose a date';

  @override
  String get rruleFieldEnd => 'Ends';

  @override
  String get rruleEndNever => 'Never';

  @override
  String get rruleEndOnDate => 'On a date';

  @override
  String get rruleEndAfter => 'After a number';

  @override
  String get rruleFieldEndDate => 'Last date';

  @override
  String get rruleFieldCount => 'Number of occurrences';

  @override
  String get rruleCountUnit => 'times';

  @override
  String get rruleFieldPriority => 'Priority';

  @override
  String get rruleActiveLabel => 'Active';

  @override
  String get rruleActiveOn => 'New occurrences appear in your lists.';

  @override
  String get rruleActiveOff =>
      'Paused: no occurrences appear until you turn it back on.';

  @override
  String get rruleCancel => 'Cancel';

  @override
  String get rruleCreate => 'Create';

  @override
  String get rruleSave => 'Save';

  @override
  String get rruleDeleteButton => 'Delete task and series';

  @override
  String get rruleErrTitle => 'Give the task a name.';

  @override
  String get rruleErrInterval => 'Enter a whole number of days, 1 or more.';

  @override
  String rruleErrIntervalLarge(int max) {
    return 'Use $max days or fewer.';
  }

  @override
  String get rruleErrEndDateMissing => 'Choose the last date.';

  @override
  String get rruleErrEndBeforeStart =>
      'The last date cannot be before the first date.';

  @override
  String get rruleErrCount => 'Enter a whole number of times, 1 or more.';

  @override
  String rruleErrCountLarge(int max) {
    return 'Use $max times or fewer.';
  }

  @override
  String get rruleBannerExists =>
      'This task already repeats. Close this and open it again to edit the existing repeat.';

  @override
  String get rruleBannerGone =>
      'This repeat was deleted elsewhere, so nothing was saved.';

  @override
  String get rruleBannerTaskGone => 'This task no longer exists.';

  @override
  String get rrulePreviewTitle => 'Preview';

  @override
  String get rrulePreviewToggle => 'Show or hide the preview';

  @override
  String get rrulePreviewInvalid =>
      'Fix the marked fields to see when it repeats.';

  @override
  String rruleSentence(String description) {
    return 'This will repeat: $description.';
  }

  @override
  String get rruleNextDates => 'Next dates';

  @override
  String get rruleNoDates =>
      'No dates from today: the repeat has already ended.';

  @override
  String get rruleInToday => 'Today';

  @override
  String get rruleInTomorrow => 'Tomorrow';

  @override
  String rruleInDays(int count) {
    return 'In $count days';
  }

  @override
  String rruleDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '$count day ago',
    );
    return '$_temp0';
  }

  @override
  String rruleDateClamped(String date) {
    return '$date (last day)';
  }

  @override
  String rruleNoteShortMonth(int day) {
    return 'Months with fewer than $day days use their last day instead.';
  }

  @override
  String rruleNoteShortMonthExample(int day, String date) {
    return 'Months with fewer than $day days use their last day instead, for example $date.';
  }

  @override
  String get rruleNoteLastDay =>
      'Each occurrence falls on the last day of its month, whatever its length.';

  @override
  String rruleNoteWeekdayLater(String date) {
    return 'The first date is a weekend, so the first occurrence is $date.';
  }

  @override
  String get rruleNoteAlreadyEnded =>
      'This repeat ends before today, so it will not show up in your lists.';

  @override
  String get rruleNoteNeverEnds =>
      'It has no end, so it goes on until you pause or delete it.';

  @override
  String get rruleEveryDay => 'Every day';

  @override
  String get rruleEveryWeekday => 'Every weekday';

  @override
  String get rruleEveryWeek => 'Every week';

  @override
  String get rruleEveryTwoWeeks => 'Every 2 weeks';

  @override
  String rruleMonthlyOnDay(int day) {
    return 'Every month on day $day';
  }

  @override
  String get rruleLastDay => 'Last day of each month';

  @override
  String rruleEveryNDays(int count) {
    return 'Every $count days';
  }

  @override
  String rruleDescribeUntil(String summary, String date) {
    return '$summary, until $date';
  }

  @override
  String rruleDescribeCount(String summary, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: 'once',
    );
    return '$summary, $_temp0';
  }

  @override
  String rruleDeleteTitle(String title) {
    return 'Delete $title?';
  }

  @override
  String get rruleDeleteMessage =>
      'The repeating task and its repeat are deleted, and every occurrence you completed, skipped or changed is deleted with them. Occurrences are not tasks of their own, so nothing is kept as history. You can undo this for a few minutes.';

  @override
  String get rruleDeleteConfirm => 'Delete';

  @override
  String get rruleDeleteSeries => 'Repeating task';

  @override
  String get rruleDeleteRules => 'Repeat rules';

  @override
  String get rruleDeleteChanged => 'Completed, skipped or changed occurrences';

  @override
  String get rruleDeleteReminders => 'Reminders';

  @override
  String get rruleDeleteSubtasks => 'Subtasks';

  @override
  String rruleToastDeleted(String title) {
    return 'Deleted $title.';
  }

  @override
  String rruleToastPaused(String title) {
    return 'Paused $title.';
  }

  @override
  String rruleToastResumed(String title) {
    return 'Resumed $title.';
  }

  @override
  String get rruleListNew => 'New repeating task';

  @override
  String get rruleListEmptyTitle => 'Nothing repeats yet';

  @override
  String get rruleListEmpty =>
      'A repeating task comes back on its own: Pay rent every month on the 1st, or Water the plants every Monday. Each time it appears you can complete it, skip it or move it without changing the rest.';

  @override
  String rruleListNext(String date) {
    return 'Next: $date';
  }

  @override
  String get rruleListNoNext => 'No upcoming date';

  @override
  String rruleListMovedFrom(String date) {
    return 'Moved from $date';
  }

  @override
  String get rruleListPaused => 'Paused';

  @override
  String get rruleListEnded => 'Ended';

  @override
  String rruleListChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count occurrences changed',
      one: '$count occurrence changed',
    );
    return '$_temp0';
  }

  @override
  String rruleListEditLabel(String title) {
    return 'Edit the repeat of $title';
  }

  @override
  String rruleListActionsLabel(String title) {
    return 'Actions for $title';
  }

  @override
  String get rruleMenuEdit => 'Edit repeat';

  @override
  String get rruleMenuPause => 'Pause';

  @override
  String get rruleMenuResume => 'Resume';

  @override
  String get rruleMenuDelete => 'Delete task and series';

  @override
  String get occSectionTitle => 'Repeating';

  @override
  String occCompleteLabel(String title) {
    return 'Complete $title for this day';
  }

  @override
  String occMenuLabel(String title) {
    return 'Actions for $title';
  }

  @override
  String occTagMoved(String date) {
    return 'Moved from $date';
  }

  @override
  String get occTagChanged => 'Changed';

  @override
  String get occActionComplete => 'Complete this one';

  @override
  String get occActionSkip => 'Skip this one';

  @override
  String get occActionMove => 'Move to another day';

  @override
  String get occActionPriority => 'Priority for this one';

  @override
  String get occActionEdit => 'Edit this one';

  @override
  String get occActionClear => 'Put back to the repeat';

  @override
  String get occActionEditRepeat => 'Edit repeat';

  @override
  String get occActionMore => 'More';

  @override
  String occToastCompleted(String title) {
    return 'Completed $title for this day.';
  }

  @override
  String occToastSkipped(String title) {
    return 'Skipped $title for this day.';
  }

  @override
  String occToastMoved(String title, String date) {
    return 'Moved $title to $date.';
  }

  @override
  String occToastPriority(String title) {
    return 'Changed the priority of $title for this day.';
  }

  @override
  String occToastEdited(String title) {
    return 'Changed $title for this day.';
  }

  @override
  String occToastCleared(String title) {
    return 'Put $title back to the repeat.';
  }

  @override
  String occToastSkippedOlder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skipped $count older occurrences.',
      one: 'Skipped $count older occurrence.',
    );
    return '$_temp0';
  }

  @override
  String get occRuleGone =>
      'This repeating task was deleted, so nothing changed.';

  @override
  String occOlderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count older occurrences are overdue',
      one: '$count older occurrence is overdue',
    );
    return '$_temp0';
  }

  @override
  String occOlderBody(int days) {
    return 'Older than $days days, so they are kept out of the list.';
  }

  @override
  String get occOlderSkip => 'Skip them all';

  @override
  String occSheetTitle(String title) {
    return '$title';
  }

  @override
  String occSheetScheduled(String date) {
    return 'Scheduled for $date';
  }

  @override
  String get occSheetDate => 'Day';

  @override
  String get occSheetPriority => 'Priority';

  @override
  String get occSheetNotes => 'Note';

  @override
  String get occSheetOptional => 'Optional';

  @override
  String get occSheetHelp =>
      'These changes apply to this day only. The repeating task and its other days stay as they are.';

  @override
  String get occSheetClear => 'Put back';

  @override
  String get occSheetCancel => 'Cancel';

  @override
  String get occSheetSave => 'Save';

  @override
  String get occOlderShowAll => 'Show each one';

  @override
  String get occOlderHide => 'Hide them';

  @override
  String get occRulePaused =>
      'This repeating task is paused, so nothing changed.';

  @override
  String get rstopMenu => 'Stop repeating, keep the task';

  @override
  String get rstopHelp =>
      'The task stays, with its notes, subtasks and tags. Only the repeat and the changes to single days are removed.';

  @override
  String rstopTitle(String title) {
    return 'Stop repeating $title?';
  }

  @override
  String rstopMessage(String title) {
    return '$title becomes an ordinary task again and shows up in your task lists. Its notes, subtasks and tags are kept. You can undo this for a few minutes.';
  }

  @override
  String get rstopConfirm => 'Stop repeating';

  @override
  String get rstopRule => 'Repeat rule';

  @override
  String get rstopChanged =>
      'Completed, skipped or changed days that will be removed';

  @override
  String rstopToast(String title) {
    return '$title no longer repeats.';
  }

  @override
  String get rstopNotice =>
      'This task will repeat. It moves to the Repeating list and shows up as occurrences. Its notes, subtasks and tags stay on the task.';

  @override
  String get rstopOpenTask => 'Open task';

  @override
  String get inboxTitle => 'Inbox';

  @override
  String inboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get inboxSearchHint => 'Search inbox';

  @override
  String get inboxSearchLabel => 'Search the inbox';

  @override
  String get inboxSearchClear => 'Clear search';

  @override
  String get inboxSortLabel => 'Order by capture time';

  @override
  String get inboxSortNewest => 'Newest first';

  @override
  String get inboxSortOldest => 'Oldest first';

  @override
  String get inboxAddHint => 'Add to the inbox';

  @override
  String get inboxZeroTitle => 'Inbox zero';

  @override
  String get inboxZero =>
      'Everything you captured has a home. Nothing is waiting to be sorted.';

  @override
  String get inboxFirstTitle => 'Nothing captured yet';

  @override
  String get inboxFirst =>
      'Anything you add without a date or a project lands here, so you can sort it out later.';

  @override
  String get inboxFirstAction => 'Capture a task';

  @override
  String get inboxNoResultsTitle => 'No matches';

  @override
  String get inboxNoResults => 'No task in the inbox matches that search.';

  @override
  String inboxNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks are hidden by the search.',
      one: '$count task is hidden by the search.',
    );
    return '$_temp0';
  }

  @override
  String get inboxTriageTitle => 'Sort this task';

  @override
  String get inboxTriageIdle => 'Choose a task to sort it.';

  @override
  String inboxCapturedToday(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Captured today at $timeString';
  }

  @override
  String inboxCapturedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Captured $dateString';
  }

  @override
  String get inboxFieldProject => 'Project';

  @override
  String get inboxFieldDue => 'Due';

  @override
  String get inboxFieldPriority => 'Priority';

  @override
  String get inboxFieldTags => 'Tags';

  @override
  String get inboxAssignProject => 'Assign project';

  @override
  String get inboxDueToday => 'Today';

  @override
  String get inboxDueTomorrow => 'Tomorrow';

  @override
  String get inboxDuePick => 'Pick date';

  @override
  String get inboxDueClear => 'Clear date';

  @override
  String get inboxTag => 'Add tag';

  @override
  String get inboxSomeday => 'Move to Someday';

  @override
  String get inboxComplete => 'Complete';

  @override
  String get inboxOpen => 'Open details';

  @override
  String get inboxDelete => 'Delete';

  @override
  String get inboxKeysHint =>
      'Keys: T today, M tomorrow, D pick a date, P project, 1 to 5 priority, S Someday, C complete, J and K move.';

  @override
  String get taskdetailBreadcrumb => 'Tasks';

  @override
  String taskdetailBreadcrumbIn(String project) {
    return 'Tasks / $project';
  }

  @override
  String get taskdetailBack => 'Back to tasks';

  @override
  String get taskdetailClose => 'Close task';

  @override
  String get taskdetailEdit => 'Edit';

  @override
  String get taskdetailMore => 'More actions';

  @override
  String get taskdetailDuplicate => 'Duplicate task';

  @override
  String get taskdetailDelete => 'Delete task';

  @override
  String get taskdetailTitleHint => 'Task title';

  @override
  String get taskdetailFlags => 'Options';

  @override
  String taskdetailDueAt(String date, String time) {
    return '$date at $time';
  }

  @override
  String get taskdetailNoReminders => 'No reminders. Use Edit to add one.';

  @override
  String taskdetailReminderAt(String date, String time) {
    return '$date at $time';
  }

  @override
  String taskdetailTagRemove(String name) {
    return 'Remove tag $name';
  }

  @override
  String get taskdetailSaveFailed =>
      'That change could not be saved. It was put back.';

  @override
  String get taskdetailNotesSaved => 'Saved';

  @override
  String get taskdetailNotesUnsaved => 'Unsaved changes';

  @override
  String get taskdetailNotesSaving => 'Saving';

  @override
  String get taskdetailNotesFailed => 'Could not save the notes';

  @override
  String get taskdetailChangedElsewhere =>
      'This task was changed elsewhere. You are seeing the latest version.';

  @override
  String get taskdetailConflictTitle =>
      'This task changed while you were editing';

  @override
  String get taskdetailConflictMessage =>
      'Your unsaved text has not been saved over the new version. Keep your edits to save them on top of it, or load the latest version and drop them.';

  @override
  String get taskdetailConflictKeep => 'Keep my edits';

  @override
  String get taskdetailConflictLatest => 'Load latest';

  @override
  String get taskdetailUnsavedTitle => 'Your notes could not be saved';

  @override
  String get taskdetailUnsavedMessage =>
      'Discard the unsaved text, or keep editing and try again.';

  @override
  String get taskdetailActivity => 'Activity';

  @override
  String taskdetailCreated(String when) {
    return 'Created $when';
  }

  @override
  String taskdetailEdited(String when) {
    return 'Edited $when';
  }

  @override
  String taskdetailCompleted(String when) {
    return 'Completed $when';
  }

  @override
  String get taskdetailSubtasks => 'Subtasks';

  @override
  String taskdetailSubtaskProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get taskdetailSubtasksError => 'Subtasks could not be loaded.';

  @override
  String get taskdetailSubtaskHint => 'Add a subtask';

  @override
  String get taskdetailSubtaskAddLabel => 'New subtask title';

  @override
  String get taskdetailSubtaskAdd => 'Add';

  @override
  String get taskdetailSubtaskTitleLabel => 'Subtask title';

  @override
  String taskdetailSubtaskComplete(String title) {
    return 'Complete $title';
  }

  @override
  String taskdetailSubtaskReopen(String title) {
    return 'Reopen $title';
  }

  @override
  String taskdetailSubtaskMore(String title) {
    return 'Actions for $title';
  }

  @override
  String get taskdetailSubtaskMenu => 'Subtask actions';

  @override
  String get taskdetailSubtaskUp => 'Move up';

  @override
  String get taskdetailSubtaskDown => 'Move down';

  @override
  String get taskdetailSubtaskMoveEdge =>
      'It is already at the end of the list.';

  @override
  String get taskdetailSubtaskDelete => 'Delete subtask';

  @override
  String get taskdetailSubtaskFailed =>
      'The subtask change could not be saved.';

  @override
  String get taskdetailResize => 'Resize task panel';

  @override
  String get taskdetailDraftToast => 'Notes not saved, tap to restore';

  @override
  String get taskdetailDraftConflictToast =>
      'The task changed elsewhere, so your text was not saved. Tap to restore.';

  @override
  String get taskdetailDraftDeletedToast =>
      'The task was deleted, so your text could not be saved.';

  @override
  String get taskdetailDraftRestore => 'Restore';

  @override
  String get taskdetailDraftDiscard => 'Discard';

  @override
  String get taskdetailDraftCopy => 'Copy text';

  @override
  String get taskdetailDraftCopied => 'Copied';

  @override
  String get taskdetailDraftBanner => 'You have unsaved text from earlier.';

  @override
  String get taskdetailDeletedTitle => 'This task was deleted';

  @override
  String get taskdetailDeletedMessage =>
      'Your text could not be saved because the task was deleted elsewhere. Copy it to keep it.';

  @override
  String get notifsBack => 'Back to Settings';

  @override
  String get notifsRemindersTitle => 'Reminders';

  @override
  String get notifsRemindersIntro =>
      'Everything scheduled to notify you, in your local time.';

  @override
  String get notifsSettingsTitle => 'Notification settings';

  @override
  String get notifsSettingsIntro =>
      'Reminders are scheduled on this device. They arrive even when TaskFlow is closed.';

  @override
  String get notifsSectionTitle => 'Notifications';

  @override
  String get notifsRowSettingsTitle => 'Notification settings';

  @override
  String get notifsRowSettingsBody =>
      'Permission, quiet hours and the default reminder time';

  @override
  String get notifsRowRemindersTitle => 'Reminders';

  @override
  String get notifsRowRemindersBody => 'Everything scheduled to notify you';

  @override
  String get notifsLoading => 'Loading reminders';

  @override
  String get notifsLoadError => 'Reminders could not be loaded.';

  @override
  String get notifsEmptyTitle => 'No reminders scheduled';

  @override
  String get notifsEmptyBody =>
      'Add a reminder to a task and it shows up here.';

  @override
  String get notifsSourceTask => 'Task';

  @override
  String get notifsRepeatOnce => 'Once';

  @override
  String get notifsRepeatRepeating => 'Repeating task';

  @override
  String get notifsRepeatSnoozed => 'Snoozed';

  @override
  String notifsFireAt(DateTime date, String time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString at $time';
  }

  @override
  String get notifsStatusScheduled => 'Scheduled';

  @override
  String get notifsStatusFailed => 'Not registered';

  @override
  String get notifsErrPermissionDenied =>
      'Notifications are not allowed, so the system was not given this reminder.';

  @override
  String get notifsErrPastTime => 'The time had already passed.';

  @override
  String get notifsErrInvalidId => 'The system refused this reminder\'s id.';

  @override
  String get notifsErrIdCollision =>
      'Another reminder uses the same system id.';

  @override
  String get notifsErrPlatform => 'The system did not accept this reminder.';

  @override
  String get notifsErrCancelFailed =>
      'The system could not cancel this reminder.';

  @override
  String get notifsRetry => 'Try again';

  @override
  String get notifsChangeTime => 'Change time';

  @override
  String get notifsCancelReminder => 'Cancel reminder';

  @override
  String get notifsCancelAll => 'Cancel all';

  @override
  String get notifsTest => 'Send a test notification';

  @override
  String get notifsTestTitle => 'TaskFlow test';

  @override
  String get notifsTestBody => 'If you can read this, reminders reach you.';

  @override
  String get notifsTestSent => 'A test notification arrives in a few seconds.';

  @override
  String get notifsTestFailed =>
      'The test notification could not be scheduled. See the problems above.';

  @override
  String get notifsCancelTitle => 'Cancel this reminder?';

  @override
  String notifsCancelMessage(String title) {
    return '$title will not remind you at this time. The task stays.';
  }

  @override
  String notifsCancelMessageRepeating(String title) {
    return 'Only this day\'s reminder is cancelled. Other days of $title still remind you.';
  }

  @override
  String get notifsCancelConfirm => 'Cancel reminder';

  @override
  String get notifsKeep => 'Keep it';

  @override
  String get notifsCancelAllTitle => 'Cancel all reminders?';

  @override
  String notifsCancelAllMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This cancels the $count reminders listed here.',
      one: 'This cancels the 1 reminder listed here.',
    );
    return '$_temp0 Your tasks stay.';
  }

  @override
  String get notifsCancelAllConfirm => 'Cancel all';

  @override
  String get notifsCancelledToast => 'Reminder cancelled.';

  @override
  String get notifsCancelledAllToast => 'All reminders cancelled.';

  @override
  String get notifsPermDeniedTitle => 'Notifications are turned off';

  @override
  String get notifsPermDeniedAndroid =>
      'Android is blocking TaskFlow\'s notifications, so reminders cannot appear. Allow them to get reminders again.';

  @override
  String get notifsPermDeniedWindows =>
      'Windows notifications are turned off for TaskFlow, so reminders cannot appear. Turn them on in Windows settings.';

  @override
  String get notifsAllow => 'Allow notifications';

  @override
  String get notifsOpenSettings => 'Open system settings';

  @override
  String get notifsRationaleTitle => 'Allow reminders to notify you?';

  @override
  String get notifsRationaleBody =>
      'TaskFlow asks your system for permission so a reminder can appear when its time comes, even when the app is closed. Nothing leaves your device.';

  @override
  String get notifsRationaleContinue => 'Continue';

  @override
  String get notifsRationaleCancel => 'Not now';

  @override
  String get notifsExactTitle => 'Reminders may arrive a few minutes late';

  @override
  String get notifsExactBody =>
      'Android has not allowed exact alarms for TaskFlow. Reminders still fire, but not on the exact minute.';

  @override
  String get notifsExactAction => 'Allow exact alarms';

  @override
  String notifsFailedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders could not be set',
      one: '1 reminder could not be set',
    );
    return '$_temp0';
  }

  @override
  String get notifsFailedBody =>
      'The system did not accept them. Each one below says why.';

  @override
  String get notifsBatteryTitle => 'Some phones stop reminders to save battery';

  @override
  String get notifsBatteryBody =>
      'If reminders arrive late or not at all, exclude TaskFlow from battery optimisation.';

  @override
  String get notifsBatteryAction => 'Open battery settings';

  @override
  String get notifsFocusTitle => 'Focus assist can hold reminders back';

  @override
  String get notifsFocusBody =>
      'While Focus or Do Not Disturb is on, Windows may keep notifications out of sight. They wait in the notification centre.';

  @override
  String get notifsFocusAction => 'Open notification settings';

  @override
  String get notifsManualAndroid =>
      'Open Android Settings, then Apps, TaskFlow, Notifications.';

  @override
  String get notifsManualAndroidBattery =>
      'Open Android Settings, then Battery, and set TaskFlow to Unrestricted.';

  @override
  String get notifsManualWindows =>
      'Open Windows Settings, then System, Notifications, and turn on TaskFlow.';

  @override
  String get notifsPermissionHeading => 'Permission';

  @override
  String get notifsPermAllowed => 'Notifications are allowed.';

  @override
  String get notifsPermBlocked => 'Notifications are blocked.';

  @override
  String get notifsTypesHeading => 'What to notify about';

  @override
  String get notifsTypeTask => 'Task reminders';

  @override
  String get notifsTypeHabit => 'Habit reminders';

  @override
  String get notifsTypeStreak => 'Streak at risk';

  @override
  String get notifsTypeTrigger => 'Scheduled triggers';

  @override
  String get notifsTypeCelebration => 'Celebration sounds';

  @override
  String get notifsArrivesHabits => 'Arrives with Habits.';

  @override
  String get notifsArrivesAutomations => 'Arrives with Automations.';

  @override
  String get notifsArrivesProgression => 'Arrives with Progression.';

  @override
  String get notifsQuietHeading => 'Quiet hours';

  @override
  String get notifsQuietToggle => 'Hold reminders during quiet hours';

  @override
  String get notifsQuietHelp =>
      'A reminder that falls inside quiet hours arrives when they end.';

  @override
  String get notifsQuietFrom => 'Quiet hours start';

  @override
  String get notifsQuietTo => 'Quiet hours end';

  @override
  String get notifsQuietSame => 'Start and end must be different times.';

  @override
  String get notifsDefaultHeading => 'Default reminder';

  @override
  String get notifsDefaultHelp =>
      'Used when you add a reminder to a task that has a due date.';

  @override
  String get notifsDefaultLabel => 'Default reminder time';

  @override
  String get notifsDefaultAtDue => 'At due time';

  @override
  String get notifsSeeReminders => 'See scheduled reminders';

  @override
  String get notifsEditTitle => 'Change reminder time';

  @override
  String get notifsEditSave => 'Save';

  @override
  String get notifsEditCancel => 'Cancel';

  @override
  String get notifsEditRemove => 'Remove reminder';

  @override
  String get notifsEditIncomplete => 'Pick a date and a time.';

  @override
  String get notifsEditSavedToast => 'Reminder time changed.';

  @override
  String get notifsEmptyAction => 'Go to Tasks';

  @override
  String get paletteTitle => 'Search and commands';

  @override
  String get paletteScreenTitle => 'Search';

  @override
  String get paletteBack => 'Back';

  @override
  String get paletteInputHint => 'Search or type a command';

  @override
  String get paletteInputLabel => 'Search tasks, projects and commands';

  @override
  String get paletteClear => 'Clear search';

  @override
  String get paletteFilterLabel => 'Filter results by type';

  @override
  String get paletteFilterAll => 'All';

  @override
  String get paletteKindTask => 'Tasks';

  @override
  String get paletteKindProject => 'Projects';

  @override
  String get paletteKindArea => 'Areas';

  @override
  String get paletteKindTag => 'Tags';

  @override
  String get paletteKindSetting => 'Settings';

  @override
  String get paletteKindCommand => 'Commands';

  @override
  String get paletteSuggested => 'Suggested commands';

  @override
  String get paletteRecentSearches => 'Recent searches';

  @override
  String get paletteRecentItems => 'Recent items';

  @override
  String get paletteClearRecents => 'Clear all';

  @override
  String get paletteSearching => 'Searching';

  @override
  String paletteGroupFailed(String group) {
    return '$group could not be searched. The other results are still here.';
  }

  @override
  String paletteNoResults(String query) {
    return 'Nothing matches \"$query\".';
  }

  @override
  String get paletteNoResultsHint =>
      'Try fewer or shorter words, or set the filter to All.';

  @override
  String paletteCreateTask(String query) {
    return 'Create task \"$query\"';
  }

  @override
  String get paletteShowAll => 'Show more results';

  @override
  String get paletteTip =>
      'Use the up and down arrow keys to move, Enter to select, Tab to filter, Esc to close.';

  @override
  String get paletteActionOpen => 'Open';

  @override
  String get paletteActionComplete => 'Complete';

  @override
  String paletteCompleted(String title) {
    return '$title completed.';
  }

  @override
  String get paletteCompleteFailed => 'The task could not be completed.';

  @override
  String paletteTaskAdded(String title) {
    return 'Added \"$title\" to your Inbox.';
  }

  @override
  String get paletteTitleTooLong =>
      'That title is too long for a task. Shorten it and try again.';

  @override
  String get paletteTaskDone => 'Done';

  @override
  String paletteDueOn(String date) {
    return 'Due $date';
  }

  @override
  String get paletteCmdCreateTask => 'Create task';

  @override
  String get paletteCmdCreateTaskHint => 'Add a task to your Inbox';

  @override
  String get paletteCmdGoToday => 'Go to Today';

  @override
  String get paletteCmdGoInbox => 'Go to Inbox';

  @override
  String get paletteCmdGoTasks => 'Go to Tasks';

  @override
  String get paletteCmdGoCalendar => 'Go to Calendar';

  @override
  String get paletteCmdGoProjects => 'Go to Projects';

  @override
  String get paletteCmdGoSettings => 'Go to Settings';

  @override
  String get paletteCmdNavigation => 'Navigation';

  @override
  String get paletteCmdToggleTheme => 'Switch theme';

  @override
  String get paletteCmdToggleThemeHint => 'Between light and dark';

  @override
  String get paletteCmdExport => 'Export data';

  @override
  String get paletteCmdExportHint => 'Back up or export your data';

  @override
  String get paletteSettingBackupHint => 'Back up, restore and import';

  @override
  String get paletteKindNote => 'Notes';

  @override
  String get paletteCmdGoNotes => 'Go to Notes';

  @override
  String get paletteCmdGoReading => 'Open the reading list';

  @override
  String get paletteCmdGoRoadmap => 'Open the roadmap';

  @override
  String get paletteCmdGoDependencies => 'Open the dependency graph';

  @override
  String get paletteCmdGoWhiteboard => 'Open the whiteboard';

  @override
  String get paletteCmdGoKnowledgeGraph => 'Open the knowledge graph';

  @override
  String get paletteCmdGoTemplates => 'Open templates';

  @override
  String get syncSectionTitle => 'Sync';

  @override
  String get syncRowTitle => 'Sync between devices';

  @override
  String get syncRowBodyOff =>
      'Keep your tasks the same on your PC and your phone';

  @override
  String get syncRowBodyOn => 'On';

  @override
  String get syncBack => 'Back to Settings';

  @override
  String get syncTitle => 'Sync';

  @override
  String get syncLoadFailed => 'The sync settings could not be loaded.';

  @override
  String get syncSetupIntro =>
      'Sync keeps your tasks the same on all your devices, without any account or server. Your data goes only between your own devices and is encrypted with a pairing code that only you hold.';

  @override
  String get syncSetupNameLabel => 'Name of this device';

  @override
  String get syncSetupNameHint => 'For example Desk PC';

  @override
  String get syncSetupHowTitle => 'How should your devices connect?';

  @override
  String get syncSetupLanTitle => 'Same Wi-Fi';

  @override
  String get syncSetupLanBody =>
      'Devices on the same network find each other. Both need to be open in TaskFlow to sync.';

  @override
  String get syncSetupFolderTitle => 'Shared folder';

  @override
  String get syncSetupFolderBody =>
      'Use a folder that another tool keeps identical on your PCs, such as Syncthing or OneDrive.';

  @override
  String get syncSetupFolderAndroid =>
      'Not available on Android. Use Same Wi-Fi on your phone.';

  @override
  String get syncSetupFolderPick => 'Choose folder';

  @override
  String get syncSetupFolderDialog => 'Choose the shared sync folder';

  @override
  String get syncSetupFolderNone => 'No folder chosen yet.';

  @override
  String syncSetupFolderPicked(String path) {
    return 'Folder: $path';
  }

  @override
  String get syncSetupCodeTitle => 'Pairing code';

  @override
  String get syncSetupNewTitle => 'Start a new group';

  @override
  String get syncSetupNewBody =>
      'This is the first device. It makes a code that you enter on the others.';

  @override
  String get syncSetupJoinTitle => 'Join with a code';

  @override
  String get syncSetupJoinBody =>
      'Another device already shows a code. Enter it here.';

  @override
  String get syncSetupWarnCode =>
      'Keep this code private. Anyone who has it can read your synced data. You can show it again later in Sync.';

  @override
  String get syncSetupCodeLabel => 'Code from your other device';

  @override
  String get syncSetupCodeHint => 'Letters and digits, for example 0G4W2-...';

  @override
  String get syncSetupNeedFolder => 'Choose a folder first.';

  @override
  String get syncSetupNeedCode =>
      'Enter the code from your other device first.';

  @override
  String get syncSetupGo => 'Turn on sync';

  @override
  String get syncCodeInvalid =>
      'That code is not valid. It has 26 letters and digits; dashes and spaces do not matter.';

  @override
  String get syncCodeCopy => 'Copy';

  @override
  String get syncCodePaste => 'Paste';

  @override
  String get syncCodeCopied => 'Code copied.';

  @override
  String get syncStatusIdle => 'Ready to sync.';

  @override
  String get syncStatusRunning => 'Syncing...';

  @override
  String get syncStatusUpToDate => 'Up to date.';

  @override
  String get syncStatusPartial => 'Synced, but some devices did not answer';

  @override
  String syncStatusPartialBody(String devices) {
    return 'Not answering: $devices. They will be tried again.';
  }

  @override
  String get syncStatusUnreachable => 'Cannot reach your other devices';

  @override
  String get syncStatusUnreachableLan =>
      'Make sure the other devices are on, open in TaskFlow, and on the same Wi-Fi network. Nothing is lost; changes wait until they can be sent.';

  @override
  String get syncStatusUnreachableFolder =>
      'Make sure the folder is available and the tool that syncs it is running. Nothing is lost; changes wait until they can be sent.';

  @override
  String get syncStatusUpdate => 'Update TaskFlow on this device to sync';

  @override
  String get syncStatusUpdateBody =>
      'Another device runs a newer version. Nothing is lost; this device waits until it is updated.';

  @override
  String get syncStatusCatchingUp => 'Catching up with your other devices';

  @override
  String get syncStatusCatchingUpBody =>
      'This device was away for a long time. It is reading a fresh copy before it sends anything, so old deleted items cannot come back.';

  @override
  String get syncStatusFailed => 'Sync did not work';

  @override
  String get syncStatusFailedBody =>
      'Try Sync now again. If it keeps failing, copy the comparison data below and report it.';

  @override
  String get syncNeverSynced => 'Not synced yet.';

  @override
  String syncLastSync(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Last synced $dateString at $timeString.';
  }

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncNowRunning => 'Sync is already running.';

  @override
  String get syncClockTitle => 'Clock problem';

  @override
  String get syncClockBody =>
      'Changes from a device whose clock is more than a day ahead are held back, so one wrong clock cannot disturb the others. Correct the date and time on that device, then press Sync now. Nothing is lost while it waits.';

  @override
  String get syncDevicesTitle => 'Devices';

  @override
  String get syncThisDevice => 'This device';

  @override
  String get syncNameSave => 'Save name';

  @override
  String get syncDeviceNone =>
      'No other device yet. Set up sync on your other device with the same pairing code.';

  @override
  String syncDeviceSeen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Last seen $dateString at $timeString';
  }

  @override
  String get syncDeviceStale =>
      'Not seen for a long time. Forget it if you no longer use it.';

  @override
  String get syncDeviceNewer => 'Runs a newer version than this device.';

  @override
  String get syncDeviceOlder => 'Runs an older version. It needs an update.';

  @override
  String get syncDeviceForget => 'Forget';

  @override
  String syncForgetTitle(String name) {
    return 'Forget $name?';
  }

  @override
  String get syncForgetBody =>
      'Other devices stop waiting for it before they clean up old deletions. If it comes back after a long time it will first catch up from a fresh copy. Nothing on this device is deleted.';

  @override
  String get syncPlatformWindows => 'Windows PC';

  @override
  String get syncPlatformAndroid => 'Android phone';

  @override
  String get syncPlatformOther => 'Device';

  @override
  String get syncNearbyTitle => 'Found on this network';

  @override
  String get syncNearbyNone =>
      'No device found yet. Open TaskFlow on the other device and wait a few seconds.';

  @override
  String get syncAddressTitle => 'Add a device by address';

  @override
  String get syncAddressBody =>
      'Some Wi-Fi networks stop devices from finding each other. Type the address shown on the other device.';

  @override
  String syncMyAddresses(String addresses) {
    return 'This device can be reached at: $addresses';
  }

  @override
  String get syncAddressLabel => 'Address';

  @override
  String get syncAddressHint => '192.168.1.20:47601';

  @override
  String get syncAddressAdd => 'Add';

  @override
  String get syncAddressRemove => 'Remove';

  @override
  String get syncAddressInvalid =>
      'That is not an address like 192.168.1.20:47601.';

  @override
  String get syncCodeTitle => 'Pairing code';

  @override
  String get syncCodeBody =>
      'Enter this code on your other devices. Anyone who has it can read your synced data.';

  @override
  String get syncCodeHidden => '*****-*****-*****-*****-*****-*';

  @override
  String get syncCodeShow => 'Show';

  @override
  String get syncCodeHide => 'Hide';

  @override
  String get syncHealthTitle => 'Health';

  @override
  String get syncHealthNothingWaiting => 'Nothing waiting to be sent.';

  @override
  String syncHealthWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to be sent.',
      one: '$count change waiting to be sent.',
    );
    return '$_temp0';
  }

  @override
  String syncHealthDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count deleted items kept for safety.',
      one: '$count deleted item kept for safety.',
    );
    return '$_temp0';
  }

  @override
  String syncHealthHeldBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes from other devices held back.',
      one: '$count change from another device held back.',
    );
    return '$_temp0';
  }

  @override
  String syncHealthReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count replaced note versions kept.',
      one: '$count replaced note version kept.',
    );
    return '$_temp0';
  }

  @override
  String get syncHealthDailyNone => 'No daily check yet.';

  @override
  String syncHealthDailyMatch(int matched, int total) {
    return 'Last daily check: $matched of $total devices show the same data.';
  }

  @override
  String syncHealthDailyDiffer(int differing, int total) {
    return 'Last daily check: $differing of $total devices showed different data. That can be a delay; look again after the next sync.';
  }

  @override
  String get syncCompareCopy => 'Copy comparison data';

  @override
  String get syncCompareCopied => 'Comparison data copied.';

  @override
  String get syncAttnTitle => 'Needs a look';

  @override
  String get syncAttnNone => 'Nothing needs your attention.';

  @override
  String syncAttnRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files from other devices could not be opened.',
      one: '$count file from another device could not be opened.',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnRejectedWhy =>
      'Usually the pairing code differs between the devices. Check that every device uses the same code. Nothing was changed or deleted.';

  @override
  String syncAttnIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files were still being copied.',
      one: '$count file was still being copied.',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnIncompleteWhy =>
      'The tool that syncs the folder had not finished. It is read again at the next sync.';

  @override
  String syncAttnHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files kept for a different version.',
      one: '$count file kept for a different version.',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnHeldWhy =>
      'Another device runs a different version of TaskFlow. The changes are kept and applied once both are on the same version.';

  @override
  String syncAttnItem(String kind, String name) {
    return '$kind: $name';
  }

  @override
  String get syncKindTask => 'Task';

  @override
  String get syncKindSubtask => 'Subtask';

  @override
  String get syncKindProject => 'Project';

  @override
  String get syncKindArea => 'Area';

  @override
  String get syncKindTag => 'Tag';

  @override
  String get syncKindTaskTag => 'Tag on a task';

  @override
  String get syncKindRepeat => 'Repeat rule';

  @override
  String get syncKindRepeatException => 'Repeat exception';

  @override
  String get syncKindReminder => 'Reminder';

  @override
  String get syncKindOther => 'Item';

  @override
  String get syncFieldNotes => 'notes';

  @override
  String get syncFieldDescription => 'description';

  @override
  String get syncFieldOther => 'text';

  @override
  String syncConflictBody(String field) {
    return 'Two devices changed the $field at the same time. The later change is shown. This earlier version is kept here so you can copy it back:';
  }

  @override
  String get syncConflictEmpty => '(empty)';

  @override
  String get syncParkedClock =>
      'Sent by a device whose clock is more than a day ahead. Held back until its clock is corrected.';

  @override
  String get syncParkedMissingParent =>
      'Waiting for the project or task it belongs to. It is applied automatically when that arrives.';

  @override
  String get syncParkedAwaitingSurvivor =>
      'Waiting to be merged with a duplicate. It is applied automatically.';

  @override
  String get syncParkedQuarantine =>
      'Sent by a device that was away for a long time. Held back so deleted items cannot come back.';

  @override
  String get syncParkedConstraint =>
      'Could not be applied because it clashes with something on this device, for example the same name. It is kept and nothing was deleted.';

  @override
  String get syncOffTitle => 'Turn off sync';

  @override
  String get syncOffBody =>
      'Stops syncing on this device and forgets the pairing code. Your data stays here. Other devices keep waiting for this one for up to 83 days; use Forget on them to stop that.';

  @override
  String get syncOffButton => 'Turn off sync on this device';

  @override
  String get syncOffConfirmTitle => 'Turn off sync?';

  @override
  String get syncOffConfirmBody =>
      'This device stops syncing and forgets the pairing code. To sync again you will enter the code again.';

  @override
  String get syncOffConfirm => 'Turn off';

  @override
  String get calToday => 'Today';

  @override
  String get calAddTask => 'Add task';

  @override
  String get calPreviousWeek => 'Previous week';

  @override
  String get calNextWeek => 'Next week';

  @override
  String get calPreviousDays => 'Previous three days';

  @override
  String get calNextDays => 'Next three days';

  @override
  String get calPreviousDay => 'Previous day';

  @override
  String get calNextDay => 'Next day';

  @override
  String calRangeTitle(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString to $endString';
  }

  @override
  String calDayTitle(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.yMMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String calWeekNumber(int week) {
    return 'Week $week';
  }

  @override
  String get calFilterTasks => 'Tasks';

  @override
  String get calFilterRepeating => 'Repeating';

  @override
  String get calFilterFocus => 'Focus sessions';

  @override
  String get calMoreLabel => 'Filters and more';

  @override
  String get calAllDay => 'All day';

  @override
  String calAllDayMore(int count) {
    return '+$count more';
  }

  @override
  String get calFocusUntitled => 'Focus session';

  @override
  String calTime(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String calHour(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.j(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String calTimeRange(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.jm(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.jm(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString to $endString';
  }

  @override
  String calDayLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('E d', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String calDaySemantics(DateTime date, String isToday, int count) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.selectLogic(
      isToday,
      {
        'yes': ', today',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
      zero: 'nothing planned',
    );
    return '$dateString$_temp0, $_temp1';
  }

  @override
  String calDayTotals(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0, $time';
  }

  @override
  String calBlockLabel(String kind, String title, String range) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'focus': 'Focus session, $title, $range',
        'repeat': '$title, repeating, $range',
        'done': '$title, done, $range',
        'other': '$title, $range',
      },
    );
    return '$_temp0';
  }

  @override
  String calGridLabel(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Time grid from $dateString';
  }

  @override
  String calSlotLabel(DateTime day, DateTime time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Place on $dayString at $timeString';
  }

  @override
  String get calMoveEarlier => 'Move 15 minutes earlier';

  @override
  String get calMoveLater => 'Move 15 minutes later';

  @override
  String get calMovePreviousDay => 'Move to the previous day';

  @override
  String get calMoveNextDay => 'Move to the next day';

  @override
  String get calLonger => 'Make 15 minutes longer';

  @override
  String get calShorter => 'Make 15 minutes shorter';

  @override
  String get calStripLabel => 'Days of this week';

  @override
  String calStripWeekday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.E(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String calStripDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.d(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calEmptyPointer =>
      'Nothing is planned in this view. Drag across a day to add a block.';

  @override
  String get calEmptyTouch =>
      'Nothing is planned in this view. Tap a time to add a block.';

  @override
  String get calLoadErrorTitle => 'The calendar could not be loaded';

  @override
  String get calLoadError => 'Your tasks are safe. Try again in a moment.';

  @override
  String get calRetry => 'Try again';

  @override
  String get calCreateTitle => 'New task';

  @override
  String calCreateWhen(DateTime date, String range) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString, $range';
  }

  @override
  String get calCreateLabel => 'Task title';

  @override
  String get calCreateHint => 'What is it?';

  @override
  String get calCreateAdd => 'Add';

  @override
  String get calCreateCancel => 'Cancel';

  @override
  String get calCreateNeedsTitle => 'Type a title first.';

  @override
  String get calEditorStart => 'Starts at';

  @override
  String get calEditorLength => 'Length';

  @override
  String get calEditorLengthInvalid => 'Enter a length such as 45m or 1h 30m.';

  @override
  String get calEditorInvalid =>
      'Set a start time and a length that end before midnight.';

  @override
  String get calEditorSave => 'Save';

  @override
  String get calEditorOpen => 'Open task';

  @override
  String get calEditorComplete => 'Mark done';

  @override
  String get calEditorReopen => 'Mark not done';

  @override
  String get calEditorUnschedule => 'Take off calendar';

  @override
  String calToastScheduled(String title) {
    return 'Scheduled $title.';
  }

  @override
  String calToastMoved(String title) {
    return 'Moved $title.';
  }

  @override
  String calToastResized(String title) {
    return 'Changed the length of $title.';
  }

  @override
  String calToastUpdated(String title) {
    return 'Updated $title.';
  }

  @override
  String calToastUnscheduled(String title) {
    return 'Took $title off the calendar.';
  }

  @override
  String calToastMovedToDay(String title) {
    return 'Moved $title to another day.';
  }

  @override
  String calToastAdded(String title) {
    return 'Added $title.';
  }

  @override
  String calToastDone(String title) {
    return 'Marked $title done.';
  }

  @override
  String calToastReopened(String title) {
    return 'Marked $title not done.';
  }

  @override
  String get calModeLabel => 'Calendar view';

  @override
  String get calModeWeek => 'Week';

  @override
  String get calModeMonth => 'Month';

  @override
  String calMonthTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calPreviousMonth => 'Previous month';

  @override
  String get calNextMonth => 'Next month';

  @override
  String calMonthGridLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Month of $dateString';
  }

  @override
  String get calOverdue => 'Overdue';

  @override
  String calMonthMore(int count) {
    return '+$count more';
  }

  @override
  String calMonthCellLabel(DateTime date, String isToday, int count,
      String density, String overdue) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.selectLogic(
      isToday,
      {
        'yes': ', today',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
      zero: 'nothing planned',
    );
    String _temp2 = intl.Intl.selectLogic(
      density,
      {
        'none': '',
        'light': ', light load',
        'moderate': ', moderate load',
        'heavy': ', heavy load',
        'other': ', very heavy load',
      },
    );
    String _temp3 = intl.Intl.selectLogic(
      overdue,
      {
        'yes': ', overdue',
        'other': '',
      },
    );
    return '$dateString$_temp0, $_temp1$_temp2$_temp3';
  }

  @override
  String get calMonthEmpty =>
      'Nothing is planned this month. Select a day to add a task.';

  @override
  String calMonthSummary(String summary) {
    return 'This month: $summary';
  }

  @override
  String calDetailTitle(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calDetailEmptyTitle => 'Nothing planned';

  @override
  String get calDetailEmpty => 'Nothing on this day.';

  @override
  String get calDetailAdd => 'Add task';

  @override
  String get calDetailRepeats => 'Repeats';

  @override
  String get calDetailMove => 'Move to another day';

  @override
  String calDetailMoveTo(String title) {
    return 'Move $title to another day';
  }

  @override
  String get energyTitle => 'Energy zones';

  @override
  String get energyBack => 'Back';

  @override
  String get energyIntro =>
      'Mark the stretches of your day where your energy is high, good or low. The daily plan shows them behind your schedule.';

  @override
  String get energyLevelPeak => 'Peak energy';

  @override
  String get energyLevelGood => 'Good energy';

  @override
  String get energyLevelLow => 'Low energy';

  @override
  String get energyShortPeak => 'Peak';

  @override
  String get energyShortGood => 'Good';

  @override
  String get energyShortLow => 'Low';

  @override
  String energyZoneSemantics(String level, String range) {
    return '$level, $range';
  }

  @override
  String energyNow(String level, String range) {
    return 'Now: $level, $range';
  }

  @override
  String get energyNowNone => 'No zone covers this time of day.';

  @override
  String get energyTimelineLabel => 'Energy zones across 24 hours';

  @override
  String energyLevelField(String range) {
    return 'Energy level, $range';
  }

  @override
  String get energyStart => 'Starts';

  @override
  String get energyEnd => 'Ends';

  @override
  String energyFieldLabel(String field, String range) {
    return '$field, $range';
  }

  @override
  String energyRemove(String range) {
    return 'Remove zone $range';
  }

  @override
  String get energyAdd => 'Add zone';

  @override
  String get energyAddFull =>
      'The whole day is covered. Shorten a zone to make room.';

  @override
  String get energyUseDefault => 'Use the default profile';

  @override
  String get energyEmptyTitle => 'No energy zones yet';

  @override
  String get energyEmptyBody =>
      'Add the stretches of the day where you do your best work, or start from a sensible default: high in the morning, low in the afternoon, good in the evening.';

  @override
  String get energyProblemTitle => 'That change was not made';

  @override
  String energyOverlap(
      String levelA, String rangeA, String levelB, String rangeB) {
    return 'Zones cannot overlap: $levelA, $rangeA and $levelB, $rangeB. Nothing was changed.';
  }

  @override
  String get energyInvalidRange => 'The end must come after the start.';

  @override
  String energyToastRemoved(String level, String range) {
    return 'Removed $level, $range.';
  }

  @override
  String get energyToastReset => 'Reset to the default profile.';

  @override
  String get energyLoadErrorTitle => 'Energy zones could not be loaded';

  @override
  String get energyLoadError => 'Your zones are safe. Try again in a moment.';

  @override
  String get energyRowTitle => 'Energy zones';

  @override
  String get energyRowBody =>
      'When your energy is high or low, for planning the day';

  @override
  String get energySectionTitle => 'Planning';

  @override
  String get planTitle => 'Daily plan';

  @override
  String get planPickDay => 'Pick a day';

  @override
  String get planNow => 'Now';

  @override
  String get planEnergyLink => 'Energy zones';

  @override
  String get planFromCalendar => 'Plan this day';

  @override
  String get planCapacityTitle => 'Capacity';

  @override
  String planCapacityLine(String planned, String available) {
    return 'Planned $planned of $available';
  }

  @override
  String planCapacityWindow(String window) {
    return '$window';
  }

  @override
  String planCapacityBar(String planned, String available) {
    return '$planned planned of $available';
  }

  @override
  String planCapacityFree(String time) {
    return '$time free';
  }

  @override
  String planCapacityOver(String time) {
    return '$time over';
  }

  @override
  String get planOverCommittedTitle =>
      'You have planned more than the day holds';

  @override
  String planOverCommitted(String planned, String available) {
    return '$planned is planned and the working day has $available. Move something to another day or shorten a block.';
  }

  @override
  String planDoubleBooked(String time) {
    return '$time is double-booked: blocks overlap.';
  }

  @override
  String planPeakOver(String asked, String exists) {
    return '$asked is planned in peak-energy hours, and only $exists of them exist.';
  }

  @override
  String get planUnscheduledTitle => 'Unscheduled tasks';

  @override
  String get planSheetHandle => 'Resize the list of unscheduled tasks';

  @override
  String get planUnscheduledTabs => 'Filter by priority';

  @override
  String get planTabAll => 'All';

  @override
  String get planTabHigh => 'High';

  @override
  String get planTabMedium => 'Medium';

  @override
  String get planTabLow => 'Low';

  @override
  String get planUnscheduledEmpty => 'Nothing left to schedule for this day.';

  @override
  String get planTabEmpty => 'Nothing in this priority.';

  @override
  String planPlaceLabel(String title) {
    return 'Place $title on the day';
  }

  @override
  String get planNoEstimate => 'No estimate';

  @override
  String planOpenCandidates(int count) {
    return 'Unscheduled ($count)';
  }

  @override
  String planPlacing(String title) {
    return 'Choose a time for $title.';
  }

  @override
  String get planPlacingCancel => 'Cancel';

  @override
  String get planEmptyPointer =>
      'Nothing is scheduled yet. Drag a task from the list onto the grid, or select it and pick a time.';

  @override
  String get planEmptyTouch =>
      'Nothing is scheduled yet. Open the list, choose a task, then tap a time.';

  @override
  String get planBackToList => 'Back to the list';

  @override
  String get planLoadErrorTitle => 'The plan could not be loaded';

  @override
  String get planLoadError => 'Your tasks are safe. Try again in a moment.';

  @override
  String get viewmodeLabel => 'View';

  @override
  String get viewmodeList => 'List';

  @override
  String get viewmodeBoard => 'Board';

  @override
  String get kanbanBoardLabel => 'Task board by status';

  @override
  String get kanbanMovePrevious => 'Move to previous column';

  @override
  String get kanbanMoveNext => 'Move to next column';

  @override
  String get kanbanMoveUp => 'Move up in column';

  @override
  String get kanbanMoveDown => 'Move down in column';

  @override
  String get kanbanDropHere => 'Drop here';

  @override
  String get kanbanEmptyOpen => 'Nothing here yet.';

  @override
  String get kanbanEmptyClosed => 'Nothing closed lately.';

  @override
  String kanbanClosedNote(int days) {
    return 'Done and Cancelled show the last $days days.';
  }

  @override
  String kanbanMovedTo(String title, String column) {
    return '$title moved to $column.';
  }

  @override
  String get kanbanMoveStale =>
      'That task changed somewhere else, so it was not moved. The board shows how it is now.';

  @override
  String get kanbanMoveFailed =>
      'The task could not be moved. It stays where it was.';

  @override
  String kanbanCardLabel(String title, String column) {
    return '$title, $column';
  }

  @override
  String kanbanCardMenu(String title) {
    return 'Actions for $title';
  }

  @override
  String get kanbanMoveToColumn => 'Move to column';

  @override
  String get kanbanAddTask => 'Add task';

  @override
  String kanbanAddLabel(String column) {
    return 'New task in $column';
  }

  @override
  String get kanbanAddHint => 'Task title';

  @override
  String get kanbanAddCancel => 'Cancel adding a task';

  @override
  String get tasktableViewName => 'Table';

  @override
  String get tasktableLabel => 'Task table';

  @override
  String get tasktableColTask => 'Task';

  @override
  String get tasktableColProject => 'Project';

  @override
  String get tasktableColTags => 'Tags';

  @override
  String get tasktableColPriority => 'Priority';

  @override
  String get tasktableColDue => 'Due';

  @override
  String get tasktableColEstimate => 'Estimate';

  @override
  String get tasktableColStatus => 'Status';

  @override
  String get tasktableColSubtasks => 'Subtasks';

  @override
  String get tasktableSelectAll => 'Select all tasks';

  @override
  String tasktableHeaderAsc(String column) {
    return '$column, sorted ascending';
  }

  @override
  String tasktableHeaderDesc(String column) {
    return '$column, sorted descending';
  }

  @override
  String get tasktableWiden => 'Make the column wider';

  @override
  String get tasktableNarrow => 'Make the column narrower';

  @override
  String tasktableEditStatus(String title) {
    return 'Status of $title';
  }

  @override
  String tasktableEditPriority(String title) {
    return 'Priority of $title';
  }

  @override
  String tasktableEditEstimate(String title) {
    return 'Estimate of $title';
  }

  @override
  String get tasktableEstimateHint => 'For example 45m or 1h 30m';

  @override
  String get tasktableEstimateInvalid =>
      'Enter a length such as 45m or 1h 30m.';

  @override
  String tasktableStatusSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Status updated for $count tasks.',
      one: 'Status updated for $count task.',
    );
    return '$_temp0';
  }

  @override
  String tasktableEstimateSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Estimate updated for $count tasks.',
      one: 'Estimate updated for $count task.',
    );
    return '$_temp0';
  }

  @override
  String tasktableCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '$count task',
    );
    return '$_temp0';
  }

  @override
  String get tasktableTooNarrow =>
      'The table needs a wider window, so your tasks are shown as a list.';

  @override
  String get capparseHeading => 'Found in your text';

  @override
  String get capparseTeach =>
      'Type naturally: tomorrow at 4pm, p1 to p5, +project, @tag, #category, ~30m, every weekday.';

  @override
  String get capparseTypeDate => 'Date';

  @override
  String get capparseTypeTime => 'Time';

  @override
  String get capparseTypeEstimate => 'Estimate';

  @override
  String get capparseTypePriority => 'Priority';

  @override
  String get capparseTypeProject => 'Project';

  @override
  String get capparseTypeTag => 'Tag';

  @override
  String get capparseTypeCategory => 'Category';

  @override
  String get capparseTypeRepeat => 'Repeat';

  @override
  String get capparseStateDetected => 'found';

  @override
  String get capparseStateConfirmed => 'confirmed';

  @override
  String get capparseStateRejected => 'left as text';

  @override
  String get capparseStateChoose => 'needs your choice';

  @override
  String get capparseHintDetected =>
      'Press Enter to confirm, Delete to leave it as text.';

  @override
  String get capparseHintConfirmed => 'Press Delete to leave it as text.';

  @override
  String get capparseHintRejected => 'Press Enter to use it again.';

  @override
  String get capparseHintChoose => 'Press Enter to choose.';

  @override
  String capparseChipSemantic(
      String type, String value, String state, String hint) {
    return '$type, $value, $state. $hint';
  }

  @override
  String capparseRemove(String type) {
    return 'Leave $type as text';
  }

  @override
  String capparseNewProject(String name) {
    return 'New project $name';
  }

  @override
  String capparseCreateProject(String name) {
    return 'Create project $name';
  }

  @override
  String capparseUseReading(String value) {
    return 'Use $value';
  }

  @override
  String get capparseKeepText => 'Keep as text';

  @override
  String capparseChoiceMenu(String type) {
    return 'Choose for $type';
  }

  @override
  String capparseDestinationNew(String name) {
    return 'Goes to a new project, $name';
  }

  @override
  String get capparseNeedsTitle =>
      'Add what the task is, besides the details found above.';

  @override
  String capparseRepeatOffer(String frequency) {
    return 'Make it repeat? Found: $frequency.';
  }

  @override
  String get capparseRepeatAction => 'Set up repeat';

  @override
  String get habitsTitle => 'Habits';

  @override
  String get habitsAdd => 'Add habit';

  @override
  String habitsSummaryToday(int done, int due) {
    return '$done of $due due today are done';
  }

  @override
  String get habitsSummaryNoneDue => 'Nothing is due today';

  @override
  String habitsSummaryStreaks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active streaks',
      one: '1 active streak',
    );
    return '$_temp0';
  }

  @override
  String habitsSummaryArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archived habits',
      one: '1 archived habit',
    );
    return '$_temp0';
  }

  @override
  String get habitsSummarySeparator => ', ';

  @override
  String habitsShowArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count archived habits',
      one: 'Show 1 archived habit',
    );
    return '$_temp0';
  }

  @override
  String get habitsHideArchived => 'Hide archived habits';

  @override
  String get habitsUnarchive => 'Restore to the list';

  @override
  String get habitsAllArchived =>
      'Every habit is archived. Restore one below to track it again.';

  @override
  String get habitsColHabit => 'Habit';

  @override
  String get habitsColStreak => 'Streak';

  @override
  String get habitsColBest => 'Best';

  @override
  String get habitsColRate => 'Rate';

  @override
  String habitsColDays(int days) {
    return 'Last $days days';
  }

  @override
  String habitsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Day $count',
      zero: 'Ready for day 1',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakLine(String current, String best) {
    return 'Streak: $current, best $best';
  }

  @override
  String habitsStreakLineRest(String current, String best) {
    return 'Streak: $current, best $best. Not due today.';
  }

  @override
  String habitsRateText(int percent) {
    return '$percent%';
  }

  @override
  String habitsRateSemantics(int percent, int days) {
    return 'Completed $percent percent of the days over the last $days days';
  }

  @override
  String habitsToggleLabel(String name) {
    return 'Done today: $name';
  }

  @override
  String get habitsAtRisk => 'At risk';

  @override
  String habitsNudgeOne(String name, int day) {
    return '$name is due today. Checking it off makes it day $day of its streak.';
  }

  @override
  String habitsNudgeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count habits with a streak are due today.',
      one: '1 habit with a streak is due today.',
    );
    return '$_temp0 Checking them off keeps the streaks going.';
  }

  @override
  String get habitsNudgeHide => 'Hide for today';

  @override
  String habitsChallengeBadge(int done, int target) {
    return 'Challenge $done of $target';
  }

  @override
  String habitsStripLabel(String name, int days) {
    return '$name, the last $days days';
  }

  @override
  String habitsCellLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString, $state';
  }

  @override
  String get habitsStateDone => 'done';

  @override
  String get habitsStateSkipped => 'skipped';

  @override
  String get habitsStateMissed => 'missed';

  @override
  String get habitsStateNotScheduled => 'not scheduled';

  @override
  String get habitsStateFuture => 'to do';

  @override
  String habitsMenuLabel(String name) {
    return 'Actions for $name';
  }

  @override
  String get habitsMenuDay => 'Log or skip a day';

  @override
  String get habitsMenuEdit => 'Edit';

  @override
  String get habitsMenuMoveUp => 'Move up';

  @override
  String get habitsMenuMoveDown => 'Move down';

  @override
  String get habitsMenuArchive => 'Archive';

  @override
  String get habitsMenuDelete => 'Delete';

  @override
  String get habitsCancel => 'Cancel';

  @override
  String get habitsClose => 'Close';

  @override
  String get habitsRetry => 'Try again';

  @override
  String get habitsLoadErrorTitle => 'Your habits could not be loaded';

  @override
  String get habitsLoadError => 'Nothing was lost. Try again in a moment.';

  @override
  String get habitsEmptyTitle => 'Track habits you repeat';

  @override
  String get habitsEmptyBody =>
      'A habit is something you do on chosen days of the week. Check it off each day and its streak and rate are worked out from the days you did it.';

  @override
  String get habitsStartersTitle => 'Or start with one of these';

  @override
  String habitsStarterAdd(String name) {
    return 'Add $name';
  }

  @override
  String get habitsStarterWater => 'Drink water';

  @override
  String get habitsStarterWalk => 'Go for a walk';

  @override
  String get habitsStarterRead => 'Read';

  @override
  String get habitsStarterStretch => 'Stretch';

  @override
  String get habitsStarterJournal => 'Write in a journal';

  @override
  String habitsDayTitle(String name) {
    return 'Log a day for $name';
  }

  @override
  String get habitsDayDate => 'Day';

  @override
  String habitsDayState(String state) {
    return 'This day: $state';
  }

  @override
  String get habitsDayMarkDone => 'Mark done';

  @override
  String get habitsDayRemoveDone => 'Remove completion';

  @override
  String get habitsDaySkip => 'Skip this day';

  @override
  String get habitsDayUpdateSkip => 'Update skip';

  @override
  String get habitsDayRemoveSkip => 'Remove skip';

  @override
  String get habitsSkipReason => 'Reason';

  @override
  String get habitsSkipReasonHint => 'Travel, ill, a rest day';

  @override
  String habitsToastDone(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Marked $name done on $dateString';
  }

  @override
  String habitsToastRemoved(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Removed the completion of $name on $dateString';
  }

  @override
  String habitsToastSkipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Skipped $name on $dateString';
  }

  @override
  String habitsToastUnskipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Removed the skip of $name on $dateString';
  }

  @override
  String habitsToastArchived(String name) {
    return 'Archived $name';
  }

  @override
  String habitsToastUnarchived(String name) {
    return '$name is back in the list';
  }

  @override
  String habitsToastDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String habitsDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get habitsDeleteMessage =>
      'The habit and its history leave the list. You can undo this for a few minutes.';

  @override
  String get habitsDeleteConfirm => 'Delete habit';

  @override
  String get habitsDeleteCompletions => 'Completed days';

  @override
  String get habitsDeleteSkips => 'Skipped days';

  @override
  String get habitsDeleteChallenges => 'Challenges';

  @override
  String get habitsFormTitleNew => 'New habit';

  @override
  String get habitsFormTitleEdit => 'Edit habit';

  @override
  String get habitsFormResize => 'Resize the habit form';

  @override
  String get habitsFormCreate => 'Add habit';

  @override
  String get habitsFormMoreShow => 'More options';

  @override
  String get habitsFormMoreHide => 'Fewer options';

  @override
  String get habitsFormSave => 'Save';

  @override
  String get habitsFieldName => 'Name';

  @override
  String get habitsFieldDescription => 'Description';

  @override
  String get habitsFieldOptional => 'Optional';

  @override
  String get habitsFieldDays => 'Repeat on';

  @override
  String get habitsFieldColour => 'Colour';

  @override
  String get habitsFieldIcon => 'Icon';

  @override
  String get habitsFieldStart => 'Start date';

  @override
  String get habitsFieldReminder => 'Reminder time';

  @override
  String get habitsReminderNone => 'No reminder';

  @override
  String get habitsFieldShields => 'Shields';

  @override
  String get habitsShieldsHelp =>
      'A shield covers one missed day so it does not break the streak.';

  @override
  String get habitsFieldStack => 'Do this after';

  @override
  String get habitsStackNone => 'No habit before it';

  @override
  String get habitsStackCycle =>
      'That would make habits follow each other in a circle.';

  @override
  String get habitsErrorNameRequired => 'Give the habit a name.';

  @override
  String habitsErrorNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String get habitsErrorDaysRequired => 'Choose at least one day.';

  @override
  String get habitsMenuDetail => 'Open details';

  @override
  String get habitsMenuChallenge => 'Start a challenge';

  @override
  String get habitsRoutineLink => 'Daily routine';

  @override
  String get habitdBack => 'All habits';

  @override
  String get habitdEdit => 'Edit';

  @override
  String get habitdUnavailableAction => 'Go to Habits';

  @override
  String get habitdRetry => 'Try again';

  @override
  String get habitdChartError =>
      'This section could not be drawn. Your data is safe.';

  @override
  String get habitdFactStreak => 'Current streak';

  @override
  String get habitdFactLongest => 'Longest streak';

  @override
  String get habitdFactTotal => 'Total completions';

  @override
  String get habitdFactRate => 'Last 30 days';

  @override
  String get habitdFactBestDay => 'Best weekday';

  @override
  String get habitdFactShields => 'Shields used';

  @override
  String get habitdFactNone => 'Not yet';

  @override
  String habitdBestDayValue(String day, int done, int eligible) {
    return '$day, $done of $eligible';
  }

  @override
  String habitdShieldsValue(int used, int total) {
    return '$used of $total';
  }

  @override
  String get habitdCalendarTitle => 'Calendar';

  @override
  String get habitdYearPrev => 'Previous year';

  @override
  String get habitdYearNext => 'Next year';

  @override
  String get habitdPickDay => 'Choose a day';

  @override
  String habitdHeatmapLabel(int year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days done',
      one: '1 day done',
    );
    return '$year: $_temp0';
  }

  @override
  String get habitdCalendarEmpty =>
      'Nothing is logged for this habit yet. Check it off on the list, or choose a day above to fill in the calendar.';

  @override
  String get habitdLegendDone => 'Done';

  @override
  String get habitdLegendSkipped => 'Skipped';

  @override
  String get habitdLegendMissed => 'Missed';

  @override
  String get habitdLegendNotScheduled => 'Not scheduled';

  @override
  String get habitdWeeklyTitle => 'By week';

  @override
  String get habitdMonthlyTitle => 'By month';

  @override
  String habitdWeekShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String habitdMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String habitdBarWeek(DateTime date, int done, int eligible) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Week of $dateString: $done of $eligible days';
  }

  @override
  String habitdBarWeekNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Week of $dateString: no days to count';
  }

  @override
  String habitdBarMonth(DateTime date, int done, int eligible) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: $done of $eligible days';
  }

  @override
  String habitdBarMonthNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: no days to count';
  }

  @override
  String get habitdSkipsTitle => 'Skipped days';

  @override
  String get habitdSkipsEmpty => 'No days skipped.';

  @override
  String get habitdSkipNoReason => 'No reason given';

  @override
  String get chalTitle => 'Challenges';

  @override
  String get chalStart => 'Start a challenge';

  @override
  String get chalEmpty =>
      'No active challenge. Pick a number of days to commit to and follow your progress here.';

  @override
  String chalProgress(int done, int target) {
    return '$done of $target days';
  }

  @override
  String chalDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String chalDates(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString to $endString';
  }

  @override
  String get chalDayGridLabel => 'Days of the challenge';

  @override
  String chalDayLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString, $state';
  }

  @override
  String get chalAbandon => 'Abandon challenge';

  @override
  String chalAbandonTitle(String title) {
    return 'Abandon $title?';
  }

  @override
  String get chalAbandonMessage =>
      'It moves to your past challenges as abandoned. The days you completed stay.';

  @override
  String get chalAbandonConfirm => 'Abandon';

  @override
  String chalToastAbandoned(String title) {
    return 'Abandoned $title';
  }

  @override
  String get chalHistoryTitle => 'Past challenges';

  @override
  String get chalStatusActive => 'Active';

  @override
  String get chalStatusCompleted => 'Completed';

  @override
  String get chalStatusFailed => 'Failed';

  @override
  String get chalStatusAbandoned => 'Abandoned';

  @override
  String chalFormTitle(String habit) {
    return 'Start a challenge for $habit';
  }

  @override
  String get chalFormResize => 'Resize the challenge form';

  @override
  String get chalFormCreate => 'Start challenge';

  @override
  String get chalFieldTitle => 'Name';

  @override
  String get chalFieldTarget => 'Days to complete';

  @override
  String get chalFieldStart => 'Starts';

  @override
  String get chalFieldEnd => 'Ends';

  @override
  String chalDefaultTitle(int count) {
    return '$count-day challenge';
  }

  @override
  String get chalErrorTitle => 'Give the challenge a name.';

  @override
  String get chalErrorTarget => 'Enter a number of days from 1 to 366.';

  @override
  String get chalErrorEnd => 'The end cannot be before the start.';

  @override
  String get chalErrorWindow =>
      'The window is shorter than the number of days to complete.';

  @override
  String get routineTitle => 'Daily routine';

  @override
  String get routineAdd => 'Add item';

  @override
  String get routineHabitsLink => 'Habits';

  @override
  String get routineCancel => 'Cancel';

  @override
  String get routineRetry => 'Try again';

  @override
  String get routineLoadErrorTitle => 'Your routine could not be loaded';

  @override
  String get routineLoadError => 'Nothing was lost. Try again in a moment.';

  @override
  String get routinePrevDay => 'Previous day';

  @override
  String get routineNextDay => 'Next day';

  @override
  String get routineToday => 'Back to today';

  @override
  String routineDateLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String routineSummary(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get routineAllArchived =>
      'Every item is archived. Restore one below to use it again.';

  @override
  String get routineColToday => 'Today';

  @override
  String get routineColItem => 'Item';

  @override
  String get routineColStreak => 'Streak';

  @override
  String routineColDays(int days) {
    return 'Last $days days';
  }

  @override
  String routineStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Day $count',
      zero: 'Ready for day 1',
    );
    return '$_temp0';
  }

  @override
  String routineTargetText(int count) {
    return '$count a day';
  }

  @override
  String routineCheckLabel(String name) {
    return 'Done: $name';
  }

  @override
  String routineDecrease(String name) {
    return 'Fewer: $name';
  }

  @override
  String routineIncrease(String name) {
    return 'More: $name';
  }

  @override
  String routineValueText(int value, int target) {
    return '$value of $target';
  }

  @override
  String routineValueEdit(String name, int value, int target) {
    return 'Set the value of $name, now $value of $target';
  }

  @override
  String routineOver(int count) {
    return '$count over';
  }

  @override
  String routineHistoryCell(DateTime date, int value, int target) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: $value of $target';
  }

  @override
  String routineStripLabel(String name, int days) {
    return '$name, the last $days days';
  }

  @override
  String get routineHistoryShow => 'Show history';

  @override
  String get routineHistoryHide => 'Hide history';

  @override
  String routineMenuLabel(String name) {
    return 'Actions for $name';
  }

  @override
  String get routineMenuSetValue => 'Set value';

  @override
  String get routineMenuClear => 'Clear this day';

  @override
  String get routineMenuEdit => 'Edit';

  @override
  String get routineMenuMoveUp => 'Move up';

  @override
  String get routineMenuMoveDown => 'Move down';

  @override
  String get routineMenuArchive => 'Archive';

  @override
  String get routineMenuDelete => 'Delete';

  @override
  String routineShowArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count archived items',
      one: 'Show 1 archived item',
    );
    return '$_temp0';
  }

  @override
  String get routineHideArchived => 'Hide archived items';

  @override
  String get routineUnarchive => 'Restore to the list';

  @override
  String routineToastArchived(String name) {
    return 'Archived $name';
  }

  @override
  String routineToastUnarchived(String name) {
    return '$name is back in the list';
  }

  @override
  String routineToastDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String routineDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get routineDeleteMessage =>
      'The item and everything logged for it leave the routine. You can undo this for a few minutes.';

  @override
  String get routineDeleteConfirm => 'Delete item';

  @override
  String get routineDeleteLogs => 'Logged days';

  @override
  String get routineEmptyTitle => 'A short checklist for every day';

  @override
  String get routineEmptyBody =>
      'The routine is for small things you do every day, like taking vitamins or drinking eight glasses of water. Unlike a habit it has no weekly schedule and no skipped days: each day starts fresh. For things on chosen days with streak protection, use Habits.';

  @override
  String get routineEmptyAction => 'Add an item';

  @override
  String get routineEmptyHabits => 'Go to Habits';

  @override
  String get routineStartersTitle => 'Or start with one of these';

  @override
  String routineStarterAdd(String name) {
    return 'Add $name';
  }

  @override
  String get routineStarterWater => 'Drink water';

  @override
  String get routineStarterVitamins => 'Take vitamins';

  @override
  String get routineStarterStretch => 'Stretch';

  @override
  String get routineFormTitleNew => 'New routine item';

  @override
  String get routineFormTitleEdit => 'Edit routine item';

  @override
  String get routineFormResize => 'Resize the routine item form';

  @override
  String get routineFormCreate => 'Add item';

  @override
  String get routineFormSave => 'Save';

  @override
  String get routineFieldName => 'Name';

  @override
  String get routineFieldKind => 'Type';

  @override
  String get routineKindCheck => 'Check off';

  @override
  String get routineKindCounter => 'Counter';

  @override
  String get routineFieldTarget => 'Target per day';

  @override
  String get routineFieldIcon => 'Icon';

  @override
  String get routineFieldColour => 'Colour';

  @override
  String get routineFieldOptional => 'Optional';

  @override
  String get routineErrorNameRequired => 'Give the item a name.';

  @override
  String routineErrorNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String get routineErrorTarget => 'Enter a whole number from 1 to 9999.';

  @override
  String routineSetValueTitle(String name) {
    return 'Set $name';
  }

  @override
  String routineSetValueHint(int target) {
    return 'The target is $target a day.';
  }

  @override
  String get routineSetValueField => 'Value';

  @override
  String get routineSetValueSave => 'Save';

  @override
  String get routineErrorValue => 'Enter a whole number, 0 or more.';

  @override
  String get routineMiniTitle => 'Routine';

  @override
  String routineMiniCount(int done, int total) {
    return '$done of $total';
  }

  @override
  String get routineMiniOpen => 'Open routine';

  @override
  String get fnotifyTitleShortBreak => 'Time for a short break';

  @override
  String get fnotifyTitleLongBreak => 'Time for a long break';

  @override
  String get fnotifyTitleBreakOver => 'Break is over';

  @override
  String get fnotifyBodyWork => 'Your focus session is done.';

  @override
  String fnotifyBodyWorkTask(String task) {
    return 'You finished a focus session on $task.';
  }

  @override
  String get fnotifyBodyBreakOver => 'Ready for the next focus session?';

  @override
  String get focusTitle => 'Focus';

  @override
  String get focusHistory => 'History';

  @override
  String get focusSettings => 'Timer settings';

  @override
  String get focusPhaseWork => 'Focus';

  @override
  String get focusPhaseShortBreak => 'Short break';

  @override
  String get focusPhaseLongBreak => 'Long break';

  @override
  String get focusPhasePaused => 'Paused';

  @override
  String get focusPhaseFocusOver => 'Focus time is up';

  @override
  String get focusPhaseBreakOver => 'Break is over';

  @override
  String get focusPhaseReady => 'Ready to focus';

  @override
  String focusSemantics(String phase) {
    return '$phase';
  }

  @override
  String focusSemanticsTask(String phase, String task) {
    return '$phase, on $task';
  }

  @override
  String get focusStart => 'Start focus';

  @override
  String get focusPause => 'Pause';

  @override
  String get focusResume => 'Resume';

  @override
  String get focusSkipToBreak => 'Skip to break';

  @override
  String get focusSkipBreak => 'Skip break';

  @override
  String get focusStartBreak => 'Start the break';

  @override
  String get focusStartNextFocus => 'Start focus';

  @override
  String get focusStop => 'Stop';

  @override
  String focusCycle(int n, int total) {
    return 'Focus session $n of $total in this set';
  }

  @override
  String get focusTaskLabel => 'Task to work on';

  @override
  String get focusTaskHint => 'No task (free session)';

  @override
  String get focusPickerSearch => 'Search tasks';

  @override
  String get focusPickerSearchLabel => 'Search tasks';

  @override
  String get focusPickerNoResults => 'No task matches.';

  @override
  String get focusPickerEmpty => 'You have no open tasks.';

  @override
  String get focusPickerDone => 'Done';

  @override
  String get focusPickerClear => 'No task (free session)';

  @override
  String get focusRecoveredTitle => 'Your timer was restored';

  @override
  String focusRecoveredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'While the app was closed, $count phases finished and were recorded.',
      one: 'While the app was closed, 1 phase finished and was recorded.',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewTitle => 'A long time passed while the app was closed';

  @override
  String focusReviewBody(int sessions, String away) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: 'About $away passed, enough for $sessions focus sessions.',
      one: 'About $away passed, enough for 1 focus session.',
    );
    return '$_temp0 Count them as focus time?';
  }

  @override
  String focusReviewCredit(int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: 'Count $sessions sessions',
      one: 'Count 1 session',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewDiscard => 'End without counting';

  @override
  String focusSwitchBanner(String task) {
    return 'A session is running. Switch to $task?';
  }

  @override
  String get focusSwitchAction => 'Switch';

  @override
  String get focusReplaceTitle => 'Replace the current session?';

  @override
  String focusReplaceMessage(String task) {
    return 'The time already worked is saved. A new session starts on $task.';
  }

  @override
  String get focusReplaceMessageFree =>
      'The time already worked is saved. A new free session starts.';

  @override
  String get focusReplaceConfirm => 'Replace';

  @override
  String get focusReplaceCancel => 'Keep the current session';

  @override
  String get focusTodayTitle => 'Today';

  @override
  String get focusGoalLabel => 'Daily goal';

  @override
  String focusGoalFigure(String done, String goal) {
    return '$done of $goal';
  }

  @override
  String get focusGoalMet => 'Goal reached';

  @override
  String focusStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Focus streak: day $days',
      zero: 'Focus streak: ready for day 1',
    );
    return '$_temp0';
  }

  @override
  String focusSessionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String get focusTodaySessions => 'Today\'s sessions';

  @override
  String get focusTodayEmptyTitle => 'No sessions yet today';

  @override
  String get focusTodayEmptyBody => 'Start the timer to log your first one.';

  @override
  String get focusSessionFree => 'Free session';

  @override
  String get focusSessionStopped => 'stopped early';

  @override
  String focusSessionLine(String range, String length) {
    return '$range, $length';
  }

  @override
  String focusSessionDelete(String title) {
    return 'Delete session $title';
  }

  @override
  String focusToastDeleted(String title) {
    return 'Deleted the session $title';
  }

  @override
  String get focusSettingsTitle => 'Timer settings';

  @override
  String get focusSettingsPresets => 'Presets';

  @override
  String get focusPresetClassic => 'Classic 25 / 5 / 15';

  @override
  String get focusPresetShort => 'Short 15 / 3 / 10';

  @override
  String get focusPresetDeep => 'Deep 45 / 10 / 20';

  @override
  String get focusPresetLong => 'Long 90 / 20 / 30';

  @override
  String get focusSettingsWork => 'Focus length';

  @override
  String get focusSettingsShort => 'Short break';

  @override
  String get focusSettingsLong => 'Long break';

  @override
  String get focusSettingsEvery => 'Long break after how many sessions';

  @override
  String get focusSettingsAuto => 'Start the next phase automatically';

  @override
  String get focusSettingsAutoHelp =>
      'When off, the timer waits at zero until you continue.';

  @override
  String get focusSettingsGoal => 'Daily goal';

  @override
  String get focusSettingsInvalid =>
      'Enter a length between 1 minute and 4 hours.';

  @override
  String get focusSettingsNote => 'Changes apply to the next phase.';

  @override
  String get focusSettingsSave => 'Save';

  @override
  String get focusLoadErrorTitle => 'The timer could not be loaded';

  @override
  String get focusLoadError => 'Your session is safe. Try again in a moment.';

  @override
  String get focusRetry => 'Try again';

  @override
  String get fhistTitle => 'Focus history';

  @override
  String get fhistBack => 'Back to Focus';

  @override
  String get fhistRangeLabel => 'Range';

  @override
  String get fhistRange7 => '7 days';

  @override
  String get fhistRange30 => '30 days';

  @override
  String get fhistRange90 => '90 days';

  @override
  String get fhistTotal => 'Total focus time';

  @override
  String get fhistBestDay => 'Best day';

  @override
  String fhistBestDayValue(String time, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$time on $dateString';
  }

  @override
  String get fhistStreak => 'Current streak';

  @override
  String get fhistByTask => 'By task';

  @override
  String get fhistFreeSessions => 'Free sessions';

  @override
  String fhistDayHeading(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String fhistDayTotal(String time, String sessions) {
    return '$time in $sessions';
  }

  @override
  String get fhistEmptyTitle => 'No focus sessions yet';

  @override
  String get fhistEmptyBody => 'Sessions you finish appear here, newest first.';

  @override
  String get fhistEmptyRangeTitle => 'Nothing in this range';

  @override
  String get fhistEmptyRangeBody => 'Try a longer range.';

  @override
  String get fhistLoadErrorTitle => 'The history could not be loaded';

  @override
  String get fhistLoadError => 'Your sessions are safe. Try again in a moment.';

  @override
  String get fhistRetry => 'Try again';

  @override
  String get fminiRegion => 'Focus timer';

  @override
  String get fminiOpen => 'Open Focus';

  @override
  String get fminiPause => 'Pause focus';

  @override
  String get fminiResume => 'Resume focus';

  @override
  String get fminiStop => 'Stop focus';

  @override
  String get fminiNext => 'Start the next phase';

  @override
  String get fminiRestored => 'Session restored';

  @override
  String get fminiReview => 'Review your focus time';

  @override
  String get wellTitle => 'Wellness';

  @override
  String get wellHabitsLink => 'Habits';

  @override
  String get wellGoalsButton => 'Daily goals';

  @override
  String get wellRetry => 'Try again';

  @override
  String get wellCancel => 'Cancel';

  @override
  String get wellOptional => 'Optional';

  @override
  String get wellNone => 'None yet';

  @override
  String get wellNothingChanged => 'Nothing has changed.';

  @override
  String get wellCardMood => 'Mood';

  @override
  String get wellCardSleep => 'Sleep';

  @override
  String get wellCardWater => 'Water';

  @override
  String get wellCardSteps => 'Steps';

  @override
  String get wellCardGratitude => 'Gratitude';

  @override
  String wellCardErrorTitle(String card) {
    return '$card could not be loaded';
  }

  @override
  String get wellCardError =>
      'The other cards still work. Try again in a moment.';

  @override
  String wellTrendTitle(int days) {
    return 'Last $days days';
  }

  @override
  String wellChartDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String wellNumber(int value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString';
  }

  @override
  String wellCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String wellDurationHm(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String wellDurationHours(int hours) {
    return '${hours}h';
  }

  @override
  String wellDurationMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String get wellStatAverage => 'Average';

  @override
  String get wellStatDailyAverage => 'Daily average';

  @override
  String get wellStatStreak => 'Current streak';

  @override
  String get wellStatGoalStreak => 'Days in a row at goal';

  @override
  String wellStreakValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
      zero: 'None yet',
    );
    return '$_temp0';
  }

  @override
  String get wellPrevDay => 'Previous day';

  @override
  String get wellNextDay => 'Next day';

  @override
  String get wellToday => 'Today';

  @override
  String get wellGoalReached => 'Goal reached';

  @override
  String get wellGoalsTitle => 'Daily goals';

  @override
  String get wellGoalsResize => 'Resize the daily goals sheet';

  @override
  String get wellGoalsNote =>
      'Goals are kept on this device and are not shared with your other devices.';

  @override
  String get wellGoalWater => 'Water, glasses a day';

  @override
  String get wellGoalSteps => 'Steps a day';

  @override
  String get wellGoalSleep => 'Sleep, hours a night';

  @override
  String get wellGoalsSave => 'Save goals';

  @override
  String wellGoalsErrorNumber(int max) {
    return 'Enter a whole number from 1 to $max.';
  }

  @override
  String get wellGoalsErrorSleep =>
      'Enter hours from 1 minute to 16 hours, for example 7.5.';

  @override
  String wellWaterLabel(int count, int goal) {
    return '$count of $goal glasses';
  }

  @override
  String get wellWaterMore => 'One more glass';

  @override
  String get wellWaterLess => 'One less glass';

  @override
  String wellWaterChartLabel(int days, String average, int logged) {
    return 'Water over the last $days days: $average glasses a day on $logged logged days.';
  }

  @override
  String wellWaterChartEmpty(int days) {
    return 'No water logged in the last $days days.';
  }

  @override
  String wellStepsLabel(String count, String goal) {
    return '$count of $goal steps';
  }

  @override
  String get wellStepsField => 'Steps today';

  @override
  String get wellStepsHint => 'Type your step count';

  @override
  String get wellStepsSave => 'Save steps';

  @override
  String get wellStepsError => 'Enter a whole number of steps, 0 or more.';

  @override
  String wellStepsChartLabel(int days, String average, int logged) {
    return 'Steps over the last $days days: $average a day on $logged logged days.';
  }

  @override
  String wellStepsChartEmpty(int days) {
    return 'No steps logged in the last $days days.';
  }

  @override
  String get wellGratEmpty =>
      'Nothing written today. Note up to three things you are glad of.';

  @override
  String wellGratCount(int count, int slots) {
    return '$count of $slots written today';
  }

  @override
  String get wellGratWrite => 'Write today\'s gratitude';

  @override
  String get wellGratEdit => 'Edit today\'s lines';

  @override
  String wellGratSheetTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Gratitude for $dateString';
  }

  @override
  String get wellGratResize => 'Resize the gratitude sheet';

  @override
  String get wellGratErrorTitle => 'Gratitude could not be loaded';

  @override
  String wellGratLine(int number) {
    return 'Line $number';
  }

  @override
  String get wellGratHint => 'Something you are glad of';

  @override
  String get wellGratSave => 'Save lines';

  @override
  String wellGratChartLabel(int days, int total, int daysLogged) {
    return 'Gratitude over the last $days days: $total lines on $daysLogged days.';
  }

  @override
  String wellGratDaysValue(int logged, int days) {
    return '$logged of $days';
  }

  @override
  String get wellGratStatDays => 'Days written';

  @override
  String get moodTitle => 'Mood';

  @override
  String get moodOpen => 'Mood history';

  @override
  String get moodLevelAwful => 'Awful';

  @override
  String get moodLevelBad => 'Bad';

  @override
  String get moodLevelOkay => 'Okay';

  @override
  String get moodLevelGood => 'Good';

  @override
  String get moodLevelGreat => 'Great';

  @override
  String get moodSelectorLabel => 'How you feel';

  @override
  String get moodPromptToday => 'How do you feel today?';

  @override
  String moodPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'How did you feel on $dateString?';
  }

  @override
  String get moodNotLogged => 'Not logged yet. Choose how you feel.';

  @override
  String moodLoggedAs(String name) {
    return 'Logged as $name. Choose another level to change it.';
  }

  @override
  String get moodNoteField => 'Note';

  @override
  String get moodNoteHint => 'Add a note';

  @override
  String get moodChooseLevel => 'Choose how you feel first.';

  @override
  String get moodNothingChanged => 'Nothing has changed.';

  @override
  String get moodLog => 'Log mood';

  @override
  String get moodUpdate => 'Update mood';

  @override
  String get moodRemove => 'Remove entry';

  @override
  String get moodToastUpdated => 'Mood updated';

  @override
  String get moodToastRemoved => 'Mood removed';

  @override
  String get moodDateField => 'Day';

  @override
  String moodChartTitle(int days) {
    return 'Mood, last $days days';
  }

  @override
  String moodChartLabel(int days, String average, int logged) {
    return 'Mood over the last $days days: average $average of 5 on $logged logged days.';
  }

  @override
  String moodChartEmpty(int days) {
    return 'No mood logged in the last $days days.';
  }

  @override
  String moodAverageValue(String value) {
    return '$value of 5';
  }

  @override
  String get moodHistoryTitle => 'Entries';

  @override
  String get moodHistoryEmpty =>
      'No mood logged in the last 30 days. Log today\'s above to start.';

  @override
  String moodHistoryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String moodHistoryRow(String date, String name) {
    return '$date, $name';
  }

  @override
  String moodHistoryRowNote(String date, String name, String note) {
    return '$date, $name. $note';
  }

  @override
  String get sleepTitle => 'Sleep';

  @override
  String get sleepOpen => 'Sleep history';

  @override
  String get sleepPromptToday => 'Last night';

  @override
  String sleepPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'The night ending on $dateString';
  }

  @override
  String get sleepNotLogged => 'Last night is not logged yet.';

  @override
  String sleepLoggedAs(String duration) {
    return 'Logged: $duration. Change the times to edit it.';
  }

  @override
  String get sleepBedtime => 'Bedtime';

  @override
  String get sleepWake => 'Wake time';

  @override
  String get sleepTimeHint => 'Choose a time';

  @override
  String sleepDuration(String duration) {
    return 'Slept $duration';
  }

  @override
  String get sleepDurationUnknown =>
      'Choose both times to see how long you slept.';

  @override
  String get sleepCrossesMidnight =>
      'The night crossed midnight: you woke the next day.';

  @override
  String get sleepSameTime => 'Same time twice counts as a full 24 hours.';

  @override
  String sleepGoalMet(String goal) {
    return 'Goal of $goal met.';
  }

  @override
  String sleepGoalShort(String short, String goal) {
    return '$short under the $goal goal.';
  }

  @override
  String get sleepQualityField => 'Quality';

  @override
  String get sleepQualityHelp =>
      '1 is poor, 5 is excellent. Choose it again to clear it.';

  @override
  String get sleepNotesField => 'Notes';

  @override
  String get sleepNotesHint => 'How did you sleep?';

  @override
  String get sleepChooseTimes => 'Choose a bedtime and a wake time first.';

  @override
  String get sleepNothingChanged => 'Nothing has changed.';

  @override
  String get sleepLog => 'Log sleep';

  @override
  String get sleepUpdate => 'Update sleep';

  @override
  String get sleepRemove => 'Remove night';

  @override
  String get sleepToastUpdated => 'Sleep updated';

  @override
  String get sleepToastRemoved => 'Sleep removed';

  @override
  String get sleepDateField => 'Night ending on';

  @override
  String sleepGoalButton(String duration) {
    return 'Goal: $duration';
  }

  @override
  String sleepChartTitle(int days) {
    return 'Sleep, last $days days';
  }

  @override
  String sleepChartLabel(int days, String average, int logged) {
    return 'Sleep over the last $days days: $average a night on $logged logged nights.';
  }

  @override
  String sleepChartEmpty(int days) {
    return 'No sleep logged in the last $days days.';
  }

  @override
  String get sleepStatAverage => 'Average night';

  @override
  String get sleepStatConsistency => 'Bedtime varies by';

  @override
  String get sleepConsistencyNeedsTwo => 'Needs 2 nights';

  @override
  String get sleepHistoryTitle => 'Nights';

  @override
  String get sleepHistoryEmpty =>
      'No sleep logged in the last 30 days. Log last night above to start.';

  @override
  String sleepHistoryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String sleepHistoryRow(String date, String duration) {
    return '$date, $duration';
  }

  @override
  String sleepHistoryRowQuality(String date, String duration, int quality) {
    return '$date, $duration, quality $quality of 5';
  }

  @override
  String sleepHistoryTimes(String bed, String wake) {
    return '$bed to $wake';
  }

  @override
  String get gratTitle => 'Gratitude';

  @override
  String get gratOpen => 'Gratitude journal';

  @override
  String get gratDateField => 'Day';

  @override
  String get gratTodayTitle => 'Today';

  @override
  String gratDayTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get gratEmptyToday =>
      'Nothing written today yet. Note up to three things you are glad of.';

  @override
  String get gratEmptyDay =>
      'Nothing was written on this day. You can add lines now.';

  @override
  String gratDayCount(int count, int slots) {
    return '$count of $slots lines written.';
  }

  @override
  String gratFiguresTitle(int days) {
    return 'The last $days days';
  }

  @override
  String get gratFindTitle => 'Find an entry';

  @override
  String get gratSearchLabel => 'Search the journal';

  @override
  String get gratSearchHint => 'Search your lines';

  @override
  String get gratSearchClear => 'Clear the search';

  @override
  String gratSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines found',
      one: '1 line found',
    );
    return '$_temp0';
  }

  @override
  String gratSearchNone(String query) {
    return 'No line contains \"$query\".';
  }

  @override
  String get gratSearchErrorTitle => 'The search could not run';

  @override
  String get gratRandom => 'Show a random past entry';

  @override
  String get gratRandomNone => 'There are no earlier entries yet.';

  @override
  String gratEntryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String gratEntryLabel(String date, String text) {
    return '$date: $text. Open that day.';
  }

  @override
  String get hydrTitle => 'Water and steps';

  @override
  String get hydrOpen => 'Water and steps';

  @override
  String get hydrOpenWater => 'Water history';

  @override
  String get hydrOpenSteps => 'Steps history';

  @override
  String get hydrDateField => 'Day';

  @override
  String get hydrGoals => 'Set goals';

  @override
  String get wbrTitle => 'Weekly wellbeing report';

  @override
  String get wbrOpen => 'Weekly report';

  @override
  String get wbrPrevWeek => 'Previous week';

  @override
  String get wbrNextWeek => 'Next week';

  @override
  String get wbrThisWeek => 'This week';

  @override
  String get wbrWeekField => 'Week';

  @override
  String wbrWeekLabel(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString – $endString';
  }

  @override
  String wbrWeekLabelThisYear(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString – $endString';
  }

  @override
  String get wbrLoadErrorTitle => 'The report could not be loaded';

  @override
  String get wbrLoadError => 'Your logs are safe. Try again in a moment.';

  @override
  String get wbrEmptyTitle => 'Nothing logged this week';

  @override
  String get wbrEmptyBody =>
      'A report needs at least one log. Nothing is shown as zero, because an unlogged week is not a bad one.';

  @override
  String get wbrEmptyAction => 'Open wellness';

  @override
  String get wbrMissingTitle => 'What is missing';

  @override
  String get wbrMissingMood => 'Mood: no entries this week.';

  @override
  String get wbrMissingSleep => 'Sleep: no nights logged this week.';

  @override
  String get wbrMissingWater => 'Water: no glasses logged this week.';

  @override
  String get wbrMissingSteps => 'Steps: no step counts logged this week.';

  @override
  String get wbrMissingGratitude => 'Gratitude: no lines written this week.';

  @override
  String get wbrMoodAverage => 'Average mood';

  @override
  String get wbrSleepAverage => 'Average night';

  @override
  String get wbrSleepTotal => 'Total slept';

  @override
  String get wbrCountsTitle => 'Water and steps';

  @override
  String get wbrWaterAverage => 'Water per logged day';

  @override
  String get wbrStepsAverage => 'Steps per logged day';

  @override
  String wbrGlasses(String value) {
    return '$value glasses';
  }

  @override
  String get wbrGratitudeLines => 'Lines written';

  @override
  String get wbrLastWeek => 'Last week';

  @override
  String wbrLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return '$_temp0';
  }

  @override
  String wbrDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get wbrDaysLoggedLabel => 'Days logged';

  @override
  String wbrUp(String value) {
    return 'Up $value on last week';
  }

  @override
  String wbrDown(String value) {
    return 'Down $value on last week';
  }

  @override
  String get wbrSame => 'The same as last week';

  @override
  String get wbrNoPrevious => 'Nothing logged last week to compare with';

  @override
  String wbrFigureLabel(String label, String value, String comparison) {
    return '$label: $value. $comparison.';
  }

  @override
  String get wbrBurnoutTitle => 'Burnout risk, as of today';

  @override
  String get wbrBurnoutName => 'Burnout risk';

  @override
  String get wbrLevelLow => 'Low risk';

  @override
  String get wbrLevelModerate => 'Moderate risk';

  @override
  String get wbrLevelHigh => 'High risk';

  @override
  String get wbrLevelCritical => 'Critical risk';

  @override
  String get wbrAdviceLow => 'You are in a balanced state. Keep it up.';

  @override
  String get wbrAdviceModerate =>
      'Some strain. Take short breaks and look at the overdue tasks.';

  @override
  String get wbrAdviceHigh =>
      'High strain. Reduce your load, rest more and log your mood each day.';

  @override
  String get wbrAdviceCritical =>
      'Very high strain. Rest, talk to someone you trust and cut back on commitments.';

  @override
  String wbrRiskValue(int percent) {
    return '$percent% risk';
  }

  @override
  String wbrBalance(int score) {
    return 'Work-life balance: $score of 10';
  }

  @override
  String get wbrNotEnough => 'Not enough data to tell yet.';

  @override
  String get wbrNeedsMood => 'Mood entries from the last 7 days.';

  @override
  String get wbrNeedsSleep => 'Sleep logs from the last 7 days.';

  @override
  String get wbrNeedsFocus => 'Focus sessions from the last 14 days.';

  @override
  String get wbrFactorOverdue => 'Overdue tasks';

  @override
  String get wbrFactorMood => 'Mood';

  @override
  String get wbrFactorSleep => 'Sleep';

  @override
  String get wbrFactorFocus => 'Focus days';

  @override
  String get wbrNoData => 'No data yet';

  @override
  String wbrDetailOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks past due',
      one: '1 task past due',
      zero: 'No tasks past due',
    );
    return '$_temp0';
  }

  @override
  String wbrDetailMood(String average) {
    return 'Average $average of 5';
  }

  @override
  String wbrDetailSleep(String average) {
    return 'Average $average hours a night';
  }

  @override
  String wbrDetailFocus(int count) {
    return '$count of the last 7 days';
  }

  @override
  String get wbrScoreFine => 'Fine';

  @override
  String get wbrScoreMild => 'Mild';

  @override
  String get wbrScoreStrained => 'Strained';

  @override
  String get wbrScorePoor => 'Poor';

  @override
  String wbrFactorRow(String name, String detail, String state) {
    return '$name: $detail. $state.';
  }

  @override
  String wbrFactorNoData(String name) {
    return '$name: no data yet, left out of the total.';
  }

  @override
  String get goalsTitle => 'Goals';

  @override
  String get goalsAdd => 'Add goal';

  @override
  String get goalsCancel => 'Cancel';

  @override
  String get goalsRetry => 'Try again';

  @override
  String get goalsOptional => 'Optional';

  @override
  String goalsQuarterFirst(int year) {
    return '$year Q1';
  }

  @override
  String goalsQuarterSecond(int year) {
    return '$year Q2';
  }

  @override
  String goalsQuarterThird(int year) {
    return '$year Q3';
  }

  @override
  String goalsQuarterFourth(int year) {
    return '$year Q4';
  }

  @override
  String get goalsQuarterField => 'Quarter';

  @override
  String get goalsPrevQuarter => 'Previous quarter';

  @override
  String get goalsNextQuarter => 'Next quarter';

  @override
  String get goalsThisQuarter => 'This quarter';

  @override
  String get goalsLoadErrorTitle => 'Goals could not be loaded';

  @override
  String get goalsLoadError => 'Your goals are safe. Try again in a moment.';

  @override
  String goalsEmptyTitle(String quarter) {
    return 'No goals for $quarter yet';
  }

  @override
  String get goalsEmptyBody =>
      'A goal is something you want to reach this quarter. Give it two or three key results, which are numbers you can measure, such as books read or kilometres run. Its progress is the average of its key results, and you can link the tasks, habits and projects that serve it.';

  @override
  String get goalsEmptyAction => 'Add a goal';

  @override
  String get goalsEmptyOthers => 'Other quarters have goals:';

  @override
  String goalsGoToQuarter(String quarter, int count) {
    return '$quarter ($count)';
  }

  @override
  String get goalsCheckInTitle => 'Weekly check-in';

  @override
  String get goalsCheckInMessage =>
      'Update your key results so this quarter\'s progress stays honest.';

  @override
  String get goalsCheckInDone => 'Done for this week';

  @override
  String get goalsStatusActive => 'Active';

  @override
  String get goalsStatusAchieved => 'Achieved';

  @override
  String get goalsStatusAbandoned => 'Abandoned';

  @override
  String get goalsNoKeyResults =>
      'No key results yet, so there is no progress to show.';

  @override
  String get goalsNoKeyResultsHelp => 'Add a key result to measure this goal.';

  @override
  String goalsProgressLabel(String goal) {
    return 'Progress of $goal';
  }

  @override
  String goalsPercent(int percent) {
    return '$percent%';
  }

  @override
  String get goalsNothingLinked => 'Nothing linked yet';

  @override
  String get goalsNothingLinkedHelp =>
      'Link a task, habit or project that serves this goal.';

  @override
  String get goalsListSeparator => ', ';

  @override
  String goalsCountTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String goalsCountHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count habits',
      one: '1 habit',
    );
    return '$_temp0';
  }

  @override
  String goalsCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '1 project',
    );
    return '$_temp0';
  }

  @override
  String goalsShowKeyResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count key results',
      one: 'Show 1 key result',
    );
    return '$_temp0';
  }

  @override
  String get goalsHideKeyResults => 'Hide key results';

  @override
  String get goalsAddKeyResult => 'Add a key result';

  @override
  String get goalsKeyResultsTitle => 'Key results';

  @override
  String get goalsLinkedTitle => 'Linked work';

  @override
  String goalsOpenLabel(String goal) {
    return 'Open $goal';
  }

  @override
  String goalsMenuLabel(String goal) {
    return 'Actions for $goal';
  }

  @override
  String get goalsMenuOpen => 'Open details';

  @override
  String get goalsMenuEdit => 'Edit';

  @override
  String get goalsMenuAddKeyResult => 'Add a key result';

  @override
  String get goalsMenuLink => 'Link a task, habit or project';

  @override
  String get goalsMenuAchieved => 'Mark achieved';

  @override
  String get goalsMenuAbandon => 'Abandon';

  @override
  String get goalsMenuReopen => 'Reopen';

  @override
  String get goalsMenuDuplicate => 'Copy to the next quarter';

  @override
  String get goalsMenuDelete => 'Delete';

  @override
  String goalsKrValue(num current, num target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString of $targetString';
  }

  @override
  String goalsKrValueUnit(num current, num target, String unit) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString of $targetString $unit';
  }

  @override
  String goalsKrEditValue(String title, String value) {
    return '$title: $value. Change the value.';
  }

  @override
  String goalsKrLessFor(String title) {
    return 'Lower $title';
  }

  @override
  String goalsKrMoreFor(String title) {
    return 'Raise $title';
  }

  @override
  String goalsKrProgressLabel(String title) {
    return 'Progress of $title';
  }

  @override
  String goalsKrMenuLabel(String title) {
    return 'Actions for $title';
  }

  @override
  String get goalsKrLess => 'Lower the value';

  @override
  String get goalsKrMore => 'Raise the value';

  @override
  String get goalsKrUpdate => 'Update value';

  @override
  String goalsKrTargetLine(num target, String unit) {
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return 'Target: $targetString $unit';
  }

  @override
  String get goalsFormTitleNew => 'New goal';

  @override
  String get goalsFormTitleEdit => 'Edit goal';

  @override
  String get goalsFormResize => 'Resize the goal form';

  @override
  String get goalsFormCreate => 'Create goal';

  @override
  String get goalsFormMoreShow => 'More options';

  @override
  String get goalsFormMoreHide => 'Fewer options';

  @override
  String get goalsFormSave => 'Save';

  @override
  String get goalsFieldTitle => 'Goal';

  @override
  String get goalsFieldDescription => 'Description';

  @override
  String get goalsDescriptionHint => 'Why this goal matters';

  @override
  String get goalsFieldIcon => 'Icon';

  @override
  String get goalsFieldColour => 'Colour';

  @override
  String get goalsErrorTitleRequired => 'Give the goal a title.';

  @override
  String goalsErrorTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String get goalsErrorNumber => 'Enter a number, 0 or more.';

  @override
  String get goalsErrorTarget => 'Enter a target above 0.';

  @override
  String get goalsKrFormTitleNew => 'New key result';

  @override
  String get goalsKrFormTitleEdit => 'Edit key result';

  @override
  String get goalsKrFormResize => 'Resize the key result sheet';

  @override
  String get goalsKrAdd => 'Add key result';

  @override
  String get goalsKrFieldTitle => 'Key result';

  @override
  String get goalsKrTitleHint => 'For example, books finished';

  @override
  String get goalsKrFieldCurrent => 'Current value';

  @override
  String get goalsKrFieldTarget => 'Target value';

  @override
  String get goalsKrFieldUnit => 'Unit';

  @override
  String get goalsKrUnitHint => 'For example, books';

  @override
  String get goalsLinkTitle => 'Link to this goal';

  @override
  String get goalsLinkResize => 'Resize the link sheet';

  @override
  String get goalsLinkType => 'What to link';

  @override
  String get goalsLinkTask => 'Task';

  @override
  String get goalsLinkHabit => 'Habit';

  @override
  String get goalsLinkProject => 'Project';

  @override
  String get goalsLinkSearch => 'Search by name';

  @override
  String get goalsLinkSearchClear => 'Clear the search';

  @override
  String get goalsLinkTypeToSearch =>
      'Type part of a task\'s title to find it.';

  @override
  String get goalsLinkNone =>
      'Nothing to link here. Everything that matches is already linked.';

  @override
  String get goalsLinkErrorTitle => 'The list could not be loaded';

  @override
  String get goalsLinkError => 'Try again in a moment.';

  @override
  String goalsLinkAction(String name) {
    return 'Link $name';
  }

  @override
  String goalsUnlinkAction(String name) {
    return 'Unlink $name';
  }

  @override
  String goalsLinkDone(String name) {
    return '$name (done)';
  }

  @override
  String get goalsDetailTitle => 'Goal';

  @override
  String get goalsDetailResize => 'Resize the goal panel';

  @override
  String get goalsDetailErrorTitle => 'The goal could not be loaded';

  @override
  String get goalsDetailGone => 'This goal no longer exists.';

  @override
  String goalsDeleteTitle(String goal) {
    return 'Delete $goal?';
  }

  @override
  String get goalsDeleteMessage =>
      'The goal and what belongs to it are removed. You can undo this right after.';

  @override
  String get goalsDeleteConfirm => 'Delete goal';

  @override
  String get goalsDeleteKeyResults => 'Key results';

  @override
  String get goalsDeleteLinks => 'Links';

  @override
  String goalsToastAchieved(String goal) {
    return '$goal marked achieved';
  }

  @override
  String goalsToastAbandoned(String goal) {
    return '$goal abandoned';
  }

  @override
  String goalsToastReopened(String goal) {
    return '$goal reopened';
  }

  @override
  String goalsToastDuplicated(String goal, String quarter) {
    return '$goal copied to $quarter';
  }

  @override
  String goalsToastDeleted(String goal) {
    return '$goal deleted';
  }

  @override
  String goalsToastKeyResultDeleted(String title) {
    return '$title deleted';
  }

  @override
  String goalsToastUnlinked(String name) {
    return '$name unlinked';
  }

  @override
  String get milesTitle => 'Milestones';

  @override
  String get milesAdd => 'Add milestone';

  @override
  String get milesAllLink => 'All milestones';

  @override
  String get milesCancel => 'Cancel';

  @override
  String get milesRetry => 'Try again';

  @override
  String get milesOptional => 'Optional';

  @override
  String get milesEmpty => 'No milestones in this project';

  @override
  String get milesLoadErrorTitle => 'Milestones could not be loaded';

  @override
  String get milesLoadError =>
      'Your milestones are safe. Try again in a moment.';

  @override
  String get milesStateUpcoming => 'Upcoming';

  @override
  String get milesStateInProgress => 'In progress';

  @override
  String get milesStateCompleted => 'Completed';

  @override
  String get milesStateMissed => 'Missed';

  @override
  String get milesDueNone => 'No due date';

  @override
  String milesDueToday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Due today, $dateString';
  }

  @override
  String milesDueFuture(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'in 1 day',
    );
    return 'Due $dateString, $_temp0';
  }

  @override
  String milesDueOverdue(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days overdue',
      one: '1 day overdue',
    );
    return 'Was due $dateString, $_temp0';
  }

  @override
  String milesTimelineDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String milesTasksDone(int done, int total) {
    return '$done of $total tasks done';
  }

  @override
  String get milesNoTasks => 'No tasks linked yet';

  @override
  String milesProgressLabel(String name) {
    return 'Task progress of $name';
  }

  @override
  String milesCompleteLabel(String name) {
    return 'Complete $name';
  }

  @override
  String milesReopenLabel(String name) {
    return 'Reopen $name';
  }

  @override
  String milesMenuLabel(String name) {
    return 'Actions for $name';
  }

  @override
  String get milesMenuEdit => 'Edit';

  @override
  String get milesMenuTasks => 'Link tasks';

  @override
  String get milesMenuMoveUp => 'Move up';

  @override
  String get milesMenuMoveDown => 'Move down';

  @override
  String get milesMenuDelete => 'Delete';

  @override
  String get milesFormTitleNew => 'New milestone';

  @override
  String get milesFormTitleEdit => 'Edit milestone';

  @override
  String get milesFormResize => 'Resize the milestone form';

  @override
  String get milesFormCreate => 'Create milestone';

  @override
  String get milesFormSave => 'Save';

  @override
  String get milesFieldName => 'Name';

  @override
  String get milesFieldDescription => 'Description';

  @override
  String get milesFieldDue => 'Due date';

  @override
  String get milesDueHint => 'No date';

  @override
  String get milesErrorNameRequired => 'Give the milestone a name.';

  @override
  String milesErrorTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String milesTasksTitle(String name) {
    return 'Tasks for $name';
  }

  @override
  String get milesTasksResize => 'Resize the task panel';

  @override
  String get milesTasksHelp =>
      'Link the tasks that finish this milestone. Its progress is how many of them are done.';

  @override
  String get milesTasksEmpty => 'This project has no tasks to link yet.';

  @override
  String get milesTasksErrorTitle => 'The tasks could not be loaded';

  @override
  String milesTaskElsewhere(String name) {
    return 'Linked to $name';
  }

  @override
  String milesLinkTask(String title) {
    return 'Link $title';
  }

  @override
  String milesUnlinkTask(String title) {
    return 'Unlink $title';
  }

  @override
  String milesDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get milesDeleteMessage =>
      'The milestone is removed. Its tasks are kept and unlinked from it. You can undo this right after.';

  @override
  String get milesDeleteConfirm => 'Delete milestone';

  @override
  String get milesDeleteTasks => 'Linked tasks, kept and unlinked';

  @override
  String milesToastCompleted(String name) {
    return '$name completed';
  }

  @override
  String milesToastReopened(String name) {
    return '$name reopened';
  }

  @override
  String milesToastDeleted(String name) {
    return '$name deleted';
  }

  @override
  String get milesOverviewTitle => 'Milestones';

  @override
  String get milesProjectsLink => 'Projects';

  @override
  String get milesOverviewEmptyTitle => 'No milestones yet';

  @override
  String get milesOverviewEmptyBody =>
      'A milestone is a dated checkpoint inside a project. Add one from a project\'s page and it appears here with the others.';

  @override
  String get milesGroupMissed => 'Missed';

  @override
  String get milesGroupOpen => 'Coming up';

  @override
  String get milesGroupCompleted => 'Completed';

  @override
  String get reviewTitle => 'Weekly review';

  @override
  String get reviewSubtitle => 'Pause. Take stock. Plan the week ahead.';

  @override
  String get reviewOpenRituals => 'Daily rituals';

  @override
  String get reviewPastShow => 'Past reviews';

  @override
  String get reviewPastHide => 'Hide past reviews';

  @override
  String get reviewPrevWeek => 'Previous week';

  @override
  String get reviewNextWeek => 'Next week';

  @override
  String get reviewThisWeek => 'This week';

  @override
  String reviewWeekLabel(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString to $endString';
  }

  @override
  String get reviewStatusDraft => 'Draft';

  @override
  String reviewStatusDone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Completed $dateString';
  }

  @override
  String get reviewComplete => 'Complete review';

  @override
  String get reviewCompletedToast => 'Review saved.';

  @override
  String get reviewDiscard => 'Discard draft';

  @override
  String get reviewDiscardTitle => 'Discard this draft?';

  @override
  String get reviewDiscardBody =>
      'This deletes what you wrote for this week\'s review. The summary above stays.';

  @override
  String get reviewDiscardConfirm => 'Discard draft';

  @override
  String get reviewDiscardKeep => 'Keep draft';

  @override
  String get reviewDraftPending => 'Saving shortly';

  @override
  String get reviewDraftSaving => 'Saving';

  @override
  String get reviewDraftSaved => 'Saved';

  @override
  String get reviewDraftFailed => 'Not saved yet. Your text is still here.';

  @override
  String get reviewDraftRetry => 'Try saving again';

  @override
  String get reviewSectionError => 'This section could not be loaded';

  @override
  String get reviewSectionErrorBody =>
      'The rest of the review is unaffected. Try again in a moment.';

  @override
  String get reviewSectionRetry => 'Try again';

  @override
  String get reviewRowError => 'Your notes for this week could not be loaded';

  @override
  String get reviewNotTracked => 'Not tracked';

  @override
  String reviewPercent(int percent) {
    return '$percent%';
  }

  @override
  String reviewChange(String direction, int value) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'up': 'Up $value% on last week',
        'down': 'Down $value% on last week',
        'other': 'Same as last week',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewChangePoints(String direction, int value) {
    String _temp0 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value points',
      one: '1 point',
    );
    String _temp1 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value points',
      one: '1 point',
    );
    String _temp2 = intl.Intl.selectLogic(
      direction,
      {
        'up': 'Up $_temp0 on last week',
        'down': 'Down $_temp1 on last week',
        'other': 'Same as last week',
      },
    );
    return '$_temp2';
  }

  @override
  String get reviewGlanceTitle => 'Week at a glance';

  @override
  String get reviewGlanceCompleted => 'Tasks completed';

  @override
  String get reviewGlanceSlipped => 'Still open from this week';

  @override
  String get reviewGlanceQuiet =>
      'A quiet week: nothing was completed and nothing dated this week is still open.';

  @override
  String get reviewHabitsFocusTitle => 'Habits and focus';

  @override
  String get reviewHabitRate => 'Habit consistency';

  @override
  String reviewHabitDays(int done, int eligible) {
    return '$done of $eligible days';
  }

  @override
  String get reviewHabitNotStarted => 'No habit day has counted yet.';

  @override
  String get reviewNoHabits => 'No habits yet.';

  @override
  String get reviewFocusTime => 'Focus time';

  @override
  String get reviewWellnessTitle => 'Mood and sleep';

  @override
  String get reviewWellnessEmpty => 'No mood or sleep was logged this week.';

  @override
  String get reviewMoodAverage => 'Average mood';

  @override
  String reviewMoodValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
            locale: localeName, decimalDigits: 1);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString of 5';
  }

  @override
  String reviewMoodChange(String direction, double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
            locale: localeName, decimalDigits: 1);
    final String valueString = valueNumberFormat.format(value);

    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'up': 'Up $valueString on last week',
        'down': 'Down $valueString on last week',
        'other': 'Same as last week',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days logged',
      one: '1 day logged',
    );
    return '$_temp0';
  }

  @override
  String get reviewSleepAverage => 'Average sleep';

  @override
  String reviewNightsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nights logged',
      one: '1 night logged',
    );
    return '$_temp0';
  }

  @override
  String get reviewGoalsTitle => 'Goals this quarter';

  @override
  String get reviewGoalsEmpty => 'No goals are set for this quarter.';

  @override
  String get reviewGoalAchieved => 'Achieved';

  @override
  String get reviewGoalNoKeyResults => 'No key results yet';

  @override
  String get reviewWinsTitle => 'What got done';

  @override
  String get reviewWinsSubtitle => 'Tasks completed this week.';

  @override
  String get reviewWinsEmpty => 'Nothing was completed this week.';

  @override
  String reviewMore(int count) {
    return 'and $count more';
  }

  @override
  String get reviewGapsTitle => 'What slipped';

  @override
  String get reviewGapsSubtitle => 'Open tasks dated this week or earlier.';

  @override
  String get reviewGapsEmpty =>
      'Nothing slipped. Every task dated this week or earlier is done.';

  @override
  String reviewTaskDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String reviewCarryHint(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Chosen tasks move to $dateString.';
  }

  @override
  String get reviewCarrySelectAll => 'Select all';

  @override
  String reviewCarryAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Carry $count tasks forward',
      one: 'Carry 1 task forward',
      zero: 'Carry forward',
    );
    return '$_temp0';
  }

  @override
  String get reviewCarryDisabled => 'Choose at least one task first.';

  @override
  String reviewCarryToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moved $count tasks to $dateString.',
      one: 'Moved 1 task to $dateString.',
    );
    return '$_temp0';
  }

  @override
  String reviewCarryToastSkipped(int moved, DateTime date, int skipped) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      moved,
      locale: localeName,
      other: 'Moved $moved tasks to $dateString.',
      one: 'Moved 1 task to $dateString.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped were already closed.',
      one: '1 was already closed.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String get reviewCarryNothing =>
      'Those tasks were already closed, so nothing moved.';

  @override
  String get reviewReflectionTitle => 'Reflection';

  @override
  String get reviewReflectionSubtitle =>
      'What went well, what did not, what you learned.';

  @override
  String get reviewReflectionLabel => 'Reflection on the week';

  @override
  String get reviewReflectionHint => 'Write as much or as little as you like.';

  @override
  String get reviewPrioritiesTitle => 'Next week\'s priorities';

  @override
  String get reviewPrioritiesSubtitle => 'Up to three things that matter most.';

  @override
  String get reviewPrioritiesEmpty => 'No priorities yet.';

  @override
  String get reviewPrioritiesFull =>
      'Three priorities is the limit. Remove one to add another.';

  @override
  String get reviewPriorityField => 'New priority';

  @override
  String get reviewPriorityHint => 'What matters most next week?';

  @override
  String get reviewPriorityAdd => 'Add priority';

  @override
  String get reviewPriorityPick => 'Pick from tasks';

  @override
  String reviewPriorityRemove(String text) {
    return 'Remove priority: $text';
  }

  @override
  String get reviewPickTasksTitle => 'Pick tasks';

  @override
  String get reviewPickTasksEmpty =>
      'There are no open tasks dated up to next week.';

  @override
  String get reviewPastTitle => 'Past reviews';

  @override
  String get reviewPastEmpty => 'No completed reviews yet.';

  @override
  String get reviewPastOpen => 'Open';

  @override
  String get ritualTitle => 'Daily ritual';

  @override
  String get ritualTagline => 'A calmer start. A more intentional day.';

  @override
  String get ritualSelectorLabel => 'Choose a ritual';

  @override
  String get ritualSegmentMorning => 'Morning';

  @override
  String get ritualSegmentEvening => 'Evening';

  @override
  String get ritualSegmentWeekly => 'Weekly';

  @override
  String ritualSegmentDone(String name) {
    return '$name, done';
  }

  @override
  String get ritualOpenReview => 'Open the weekly review';

  @override
  String get ritualBack => 'Back';

  @override
  String get ritualContinue => 'Continue';

  @override
  String get ritualSkip => 'Skip for now';

  @override
  String get ritualClose => 'Save and close';

  @override
  String get ritualDiscard => 'Discard draft';

  @override
  String get ritualDiscardTitle => 'Discard this draft?';

  @override
  String get ritualDiscardBody =>
      'This deletes what you wrote in this ritual. Tasks you already moved stay where they are.';

  @override
  String get ritualDiscardConfirm => 'Discard draft';

  @override
  String get ritualDiscardKeep => 'Keep draft';

  @override
  String ritualStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String ritualRailStep(int number, String title) {
    return 'Step $number: $title';
  }

  @override
  String get ritualStepDegraded =>
      'This step could not load its tasks. You can still write it by hand.';

  @override
  String get ritualLoadErrorTitle => 'This ritual could not be loaded';

  @override
  String get ritualLoadErrorBody =>
      'Nothing you wrote is lost. Try again in a moment.';

  @override
  String get ritualRetry => 'Try again';

  @override
  String get ritualExplainerStart => 'Start';

  @override
  String get ritualDoneBody => 'Done. This is what you wrote.';

  @override
  String get ritualEdit => 'Edit answers';

  @override
  String get ritualNothingYet => 'Nothing written yet.';

  @override
  String ritualMore(int count) {
    return 'and $count more';
  }

  @override
  String ritualTasksGone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks no longer exist',
      one: '1 task no longer exists',
    );
    return '$_temp0';
  }

  @override
  String get ritualSelectAll => 'Select all';

  @override
  String get ritualMorningTitle => 'Morning ritual';

  @override
  String get ritualMorningSubtitle => 'Set your intention. Create momentum.';

  @override
  String get ritualMorningExplainer =>
      'A short plan for the day in four steps: look back at yesterday, choose the three things that matter most, set an intention, and begin. Your answers are kept as you go, so you can leave and come back.';

  @override
  String get ritualMorningFinish => 'Begin my day';

  @override
  String get ritualMorningStep1 => 'Yesterday';

  @override
  String get ritualMorningStep1Hint => 'What got done, and what was left.';

  @override
  String get ritualMorningStep2 => 'Top 3';

  @override
  String get ritualMorningStep2Hint => 'What matters most today?';

  @override
  String get ritualMorningStep3 => 'Intention';

  @override
  String get ritualMorningStep3Hint => 'How do you want to show up today?';

  @override
  String get ritualMorningStep4 => 'Begin';

  @override
  String get ritualMorningStep4Hint => 'Look it over and start the day.';

  @override
  String get ritualYesterdayEmpty =>
      'Nothing was completed or left open yesterday.';

  @override
  String ritualYesterdayDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks completed',
      one: '1 task completed',
    );
    return '$_temp0';
  }

  @override
  String ritualYesterdayOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks left open',
      one: '1 task left open',
    );
    return '$_temp0';
  }

  @override
  String get ritualYesterdayNoteLabel => 'A line about yesterday';

  @override
  String get ritualYesterdayNoteHint =>
      'Optional. Anything worth carrying into today.';

  @override
  String get ritualTopEmpty => 'No tasks chosen yet.';

  @override
  String get ritualTopPick => 'Choose tasks';

  @override
  String get ritualTopNoCandidates =>
      'No open tasks are due today or earlier. Write what matters most instead.';

  @override
  String ritualTopRemove(String title) {
    return 'Remove from Top 3: $title';
  }

  @override
  String get ritualTypedTopLabel => 'What matters most today';

  @override
  String get ritualTypedTopHint => 'Write up to three things.';

  @override
  String get ritualIntentionLabel => 'Intention for the day';

  @override
  String get ritualIntentionHint => 'Today I will...';

  @override
  String get ritualMorningSummaryTasks => 'Top 3 for today';

  @override
  String get ritualMorningSummaryTyped => 'Also on the list';

  @override
  String get ritualMorningSummaryIntention => 'Intention';

  @override
  String get ritualMorningSummaryYesterday => 'About yesterday';

  @override
  String get ritualEveningTitle => 'Evening ritual';

  @override
  String get ritualEveningSubtitle => 'Close the day with clarity.';

  @override
  String get ritualEveningExplainer =>
      'A short look back in four steps: name what went well, decide what to do with what is unfinished, reflect, and finish. Your answers are kept as you go, so you can leave and come back.';

  @override
  String get ritualEveningFinish => 'Finish the day';

  @override
  String get ritualEveningStep1 => 'Wins';

  @override
  String get ritualEveningStep1Hint => 'What went well today?';

  @override
  String get ritualEveningStep2 => 'Unfinished';

  @override
  String get ritualEveningStep2Hint =>
      'Be honest and decide what happens next.';

  @override
  String get ritualEveningStep3 => 'Reflection';

  @override
  String get ritualEveningStep3Hint => 'What did you learn today?';

  @override
  String get ritualEveningStep4 => 'Done';

  @override
  String get ritualEveningStep4Hint => 'Look it over and close the day.';

  @override
  String get ritualWinsEmpty => 'No task was completed today.';

  @override
  String ritualWinsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks completed today',
      one: '1 task completed today',
    );
    return '$_temp0';
  }

  @override
  String get ritualWinsLabel => 'Your own wins';

  @override
  String get ritualWinsHint =>
      'Optional. Anything that went well, done or not.';

  @override
  String get ritualUnfinishedEmpty => 'Nothing is left open for today.';

  @override
  String ritualMoveAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move $count tasks to tomorrow',
      one: 'Move 1 task to tomorrow',
      zero: 'Move to tomorrow',
    );
    return '$_temp0';
  }

  @override
  String get ritualMoveDisabled => 'Choose at least one task first.';

  @override
  String ritualMovedToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moved $count tasks to $dateString.',
      one: 'Moved 1 task to $dateString.',
    );
    return '$_temp0';
  }

  @override
  String ritualMovedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks moved to tomorrow',
      one: '1 task moved to tomorrow',
    );
    return '$_temp0';
  }

  @override
  String get ritualLeftOverLabel => 'Anything else left over';

  @override
  String get ritualLeftOverHint => 'Optional. A note for tomorrow.';

  @override
  String get ritualReflectionLabel => 'Reflection on the day';

  @override
  String get ritualReflectionHint => 'Write as much or as little as you like.';

  @override
  String get ritualEveningSummaryMoved => 'Moved to tomorrow';

  @override
  String get ritualEveningSummaryWins => 'Wins';

  @override
  String get ritualEveningSummaryLeftOver => 'Left over';

  @override
  String get ritualEveningSummaryReflection => 'Reflection';

  @override
  String get ritualWeeklyTitle => 'Weekly ritual';

  @override
  String get ritualWeeklySubtitle => 'Zoom out. Realign.';

  @override
  String get ritualWeeklyExplainer =>
      'The weekly review in five steps: see how the week went, deal with what slipped, reflect, choose next week\'s priorities, and finish. It is the same review as the Weekly review screen, so you can continue it there.';

  @override
  String get ritualWeeklyFinish => 'Finish the review';

  @override
  String get ritualWeeklyStep1 => 'Summary';

  @override
  String get ritualWeeklyStep1Hint => 'How the week went.';

  @override
  String get ritualWeeklyStep2 => 'Backlog';

  @override
  String get ritualWeeklyStep2Hint =>
      'What slipped, and what to carry forward.';

  @override
  String get ritualWeeklyStep3 => 'Reflect';

  @override
  String get ritualWeeklyStep3Hint => 'What you did and what you learned.';

  @override
  String get ritualWeeklyStep4 => 'Priorities';

  @override
  String get ritualWeeklyStep4Hint =>
      'What matters most next week, and your goals.';

  @override
  String get ritualWeeklyStep5 => 'Done';

  @override
  String get ritualWeeklyStep5Hint => 'Look it over and complete the review.';

  @override
  String get ritualWeeklyDoneBody => 'This week\'s review is complete.';

  @override
  String get ritualWeeklyCarried => 'Carried forward';

  @override
  String ritualWeeklyCarriedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks carried to next week',
      one: '1 task carried to next week',
    );
    return '$_temp0';
  }

  @override
  String get ritualTodayTitle => 'Rituals';

  @override
  String get ritualTodayMorning => 'Start the morning ritual';

  @override
  String get ritualTodayMorningResume => 'Resume the morning ritual';

  @override
  String get ritualTodayMorningDone => 'Morning ritual done';

  @override
  String get ritualTodayEvening => 'Start the evening ritual';

  @override
  String get ritualTodayEveningResume => 'Resume the evening ritual';

  @override
  String get ritualTodayEveningDone => 'Evening ritual done';

  @override
  String get ritualTodayWeekly => 'Weekly review';

  @override
  String get ritualTodayWeeklyResume => 'Resume the weekly review';

  @override
  String get ritualTodayWeeklyDone => 'Weekly review done';

  @override
  String get fgsChannelName => 'Focus session';

  @override
  String get fgsChannelDescription =>
      'Shows the running focus timer while TaskFlow is in the background.';

  @override
  String get fgsBodyFree => 'Free session';

  @override
  String fgsTitlePaused(String phase) {
    return '$phase, paused';
  }

  @override
  String fgsBodyPaused(String time) {
    return '$time left';
  }

  @override
  String get fgsEnd => 'End session';

  @override
  String get notesTitle => 'Notes';

  @override
  String get notesNew => 'New note';

  @override
  String get notesReadingLink => 'Reading list';

  @override
  String notesCountTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return '$_temp0';
  }

  @override
  String get notesRetry => 'Try again';

  @override
  String get notesUntitled => 'Untitled note';

  @override
  String get notesNoExcerpt => 'No text yet';

  @override
  String get notesSearchHint => 'Search notes';

  @override
  String get notesSearchLabel => 'Search notes by title and text';

  @override
  String get notesSearchClear => 'Clear search';

  @override
  String get notesTagFilterLabel => 'Filter by tag';

  @override
  String get notesTagAll => 'All tags';

  @override
  String get notesSortLabel => 'Sort notes';

  @override
  String get notesSortUpdated => 'Last edited';

  @override
  String get notesSortCreated => 'Date created';

  @override
  String get notesSortTitle => 'Title';

  @override
  String get notesLayoutGrid => 'Show as cards';

  @override
  String get notesLayoutList => 'Show as a list';

  @override
  String get notesPlaceAll => 'All notes';

  @override
  String get notesPlacePinned => 'Pinned';

  @override
  String get notesPlaceUnfiled => 'No folder';

  @override
  String get notesFoldersTitle => 'Folders';

  @override
  String get notesFoldersResize => 'Resize the folders panel';

  @override
  String get notesFoldersEmpty =>
      'No folders yet. Notes live at the top level until you make one.';

  @override
  String get notesFoldersLoadError => 'The folders could not be loaded.';

  @override
  String get notesFolderNew => 'New folder';

  @override
  String get notesFolderNewSub => 'New subfolder';

  @override
  String get notesFolderRename => 'Rename or recolour';

  @override
  String get notesFolderMove => 'Move folder';

  @override
  String get notesFolderMoveUp => 'Move up';

  @override
  String get notesFolderMoveDown => 'Move down';

  @override
  String get notesFolderDelete => 'Delete folder';

  @override
  String get notesFolderTopLevel => 'Top level';

  @override
  String get notesFolderCollapseAll => 'Collapse all folders';

  @override
  String get notesFolderExpandAll => 'Expand all folders';

  @override
  String notesFolderExpand(String name) {
    return 'Expand $name';
  }

  @override
  String notesFolderCollapse(String name) {
    return 'Collapse $name';
  }

  @override
  String notesFolderMenuLabel(String name) {
    return 'Actions for folder $name';
  }

  @override
  String notesFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return '$_temp0';
  }

  @override
  String get notesFolderCycle =>
      'A folder cannot go inside itself or one of its own subfolders.';

  @override
  String get notesFolderFormTitleNew => 'New folder';

  @override
  String get notesFolderFormTitleEdit => 'Edit folder';

  @override
  String notesFolderFormInside(String name) {
    return 'Inside $name';
  }

  @override
  String get notesFolderNameField => 'Folder name';

  @override
  String get notesFolderNameRequired => 'Give the folder a name.';

  @override
  String notesFolderNameTooLong(int max) {
    return 'Keep the name to $max characters or fewer.';
  }

  @override
  String get notesFolderColourField => 'Colour';

  @override
  String get notesFolderCreate => 'Create folder';

  @override
  String get notesFormCancel => 'Cancel';

  @override
  String get notesFormSave => 'Save';

  @override
  String notesFolderDeleteTitle(String name) {
    return 'Delete the folder $name?';
  }

  @override
  String get notesFolderDeleteBody =>
      'Only the folder is deleted. Its notes move to the top level and its subfolders move up one level. No note is deleted.';

  @override
  String get notesFolderDeleteNotesMoved => 'Notes moved to the top level';

  @override
  String get notesFolderDeleteFoldersMoved => 'Subfolders moved up one level';

  @override
  String get notesFolderDeleteConfirm => 'Delete folder';

  @override
  String get notesFolderDeleteKeep => 'Keep folder';

  @override
  String notesFolderDeletedToast(String name) {
    return 'Folder $name deleted. Its notes are at the top level.';
  }

  @override
  String get notesPickerSearch => 'Search folders';

  @override
  String get notesPickerSearchLabel => 'Search folders by name';

  @override
  String get notesPickerNoResults => 'No folder has that name.';

  @override
  String get notesPickerEmpty => 'There are no folders yet.';

  @override
  String get notesPickerDone => 'Done';

  @override
  String notesRowEdited(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Edited $dateString';
  }

  @override
  String notesRowWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return '$_temp0';
  }

  @override
  String notesRowLinkedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linked tasks',
      one: '1 linked task',
    );
    return '$_temp0';
  }

  @override
  String notesRowMoreTags(int count) {
    return '+$count';
  }

  @override
  String get notesPinnedMark => 'Pinned';

  @override
  String notesMenuLabel(String name) {
    return 'Actions for $name';
  }

  @override
  String get notesActionOpen => 'Open';

  @override
  String get notesActionPin => 'Pin';

  @override
  String get notesActionUnpin => 'Unpin';

  @override
  String get notesActionDuplicate => 'Duplicate';

  @override
  String get notesActionMove => 'Move to folder';

  @override
  String get notesActionDelete => 'Delete';

  @override
  String notesDuplicateTitle(String title) {
    return '$title (copy)';
  }

  @override
  String notesMovedToast(String folder) {
    return 'Moved to $folder.';
  }

  @override
  String notesDeleteTitle(String title) {
    return 'Delete $title?';
  }

  @override
  String get notesDeleteBody =>
      'The note leaves your notes together with its saved versions, tags and task links. You can undo this right afterwards.';

  @override
  String get notesDeleteVersions => 'Saved versions';

  @override
  String get notesDeleteConfirm => 'Delete note';

  @override
  String get notesDeleteKeep => 'Keep note';

  @override
  String get notesDeletedToast => 'Note deleted.';

  @override
  String get notesEmptyTitle => 'No notes yet';

  @override
  String get notesEmptyBody =>
      'Notes hold longer writing: meeting notes, plans, things worth remembering. Each note keeps its own saved history.';

  @override
  String get notesEmptyAction => 'Write your first note';

  @override
  String get notesEmptyPlaceTitle => 'Nothing here yet';

  @override
  String get notesEmptyPlaceBody =>
      'You have notes, but none in this place. Move a note here from its menu, or start a new one.';

  @override
  String get notesEmptyPlaceAction => 'New note here';

  @override
  String get notesEmptyPinnedTitle => 'No pinned notes';

  @override
  String get notesEmptyPinnedBody =>
      'Pin a note from its menu to keep it at the top of the list.';

  @override
  String get notesNoResultsTitle => 'No notes match';

  @override
  String notesNoResultsQuery(String query) {
    return 'Nothing matches $query here.';
  }

  @override
  String get notesNoResultsTag => 'No note here has that tag.';

  @override
  String notesNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes are hidden by the filters',
      one: '1 note is hidden by the filters',
    );
    return '$_temp0';
  }

  @override
  String get notesClearFilters => 'Clear search and tag';

  @override
  String get notesLoadErrorTitle => 'Notes could not be loaded';

  @override
  String get notesLoadError => 'Your notes did not load. Nothing was lost.';

  @override
  String get notesPaneEmpty => 'Select a note to read it here.';

  @override
  String get notesPaneGone => 'This note no longer exists.';

  @override
  String get neditTitleLabel => 'Note title';

  @override
  String get neditTitleHint => 'Title';

  @override
  String get neditBodyLabel => 'Note text';

  @override
  String get neditBodyHint => 'Start writing';

  @override
  String get neditLoadErrorTitle => 'This note could not be opened';

  @override
  String get neditLoadError => 'This note did not load. Nothing was changed.';

  @override
  String get neditChipSaving => 'Saving';

  @override
  String get neditChipDirty => 'Unsaved changes';

  @override
  String get neditChipSaved => 'Saved';

  @override
  String neditChipSavedAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Saved $timeString';
  }

  @override
  String get neditChipFailed => 'Not saved. Try again';

  @override
  String get neditSaveFailed =>
      'Your latest changes could not be saved. Your text is still here and nothing was lost.';

  @override
  String get neditSaveRejected =>
      'This note can no longer be saved. Your text is still here; copy it before you leave.';

  @override
  String get neditRetry => 'Try again';

  @override
  String get neditDeletedElsewhere =>
      'This note was deleted on another device. Your text is still here.';

  @override
  String get neditConflict =>
      'Another device changed this note at the same time. Its text was kept aside and can be restored.';

  @override
  String get neditConflictOpen => 'See saved versions';

  @override
  String get neditLeaveTitle => 'This note is not saved';

  @override
  String get neditLeaveMessage =>
      'The latest changes could not be saved. Leave now and they are lost, or try saving again.';

  @override
  String get neditLeaveDiscard => 'Leave without saving';

  @override
  String get neditToolbar => 'Formatting';

  @override
  String get neditBold => 'Bold';

  @override
  String get neditItalic => 'Italic';

  @override
  String get neditHeading1 => 'Large heading';

  @override
  String get neditHeading2 => 'Small heading';

  @override
  String get neditBullets => 'Bulleted list';

  @override
  String get neditNumbers => 'Numbered list';

  @override
  String get neditChecklist => 'Checklist';

  @override
  String get neditQuote => 'Quote';

  @override
  String get neditCode => 'Code block';

  @override
  String get neditDivider => 'Divider';

  @override
  String get neditLink => 'Link';

  @override
  String get neditInsertNote => 'Link a note';

  @override
  String get neditInsertTask => 'Link a task';

  @override
  String get neditUndo => 'Undo typing';

  @override
  String get neditRedo => 'Redo typing';

  @override
  String get neditLinkTitle => 'Add a link';

  @override
  String get neditLinkField => 'Web address';

  @override
  String get neditLinkApply => 'Apply link';

  @override
  String get neditLinkRemove => 'Remove link';

  @override
  String get neditPickerTitleNote => 'Link a note';

  @override
  String get neditPickerTitleTask => 'Link a task';

  @override
  String get neditPickerSearch => 'Search by title';

  @override
  String get neditPickerNone => 'Nothing found.';

  @override
  String get neditPickerTypeTask => 'Type to find a task.';

  @override
  String get neditPickerError =>
      'The list could not be loaded. Try again in a moment.';

  @override
  String neditCardNote(String title) {
    return 'Note: $title';
  }

  @override
  String neditCardTask(String title) {
    return 'Task: $title';
  }

  @override
  String get neditCardMissingNote => 'A note that no longer exists';

  @override
  String get neditCardMissingTask => 'A task that no longer exists';

  @override
  String get neditAddTag => 'Add tag';

  @override
  String neditRemoveTag(String name) {
    return 'Remove tag $name';
  }

  @override
  String get neditMenu => 'Note actions';

  @override
  String get neditSaveVersion => 'Save a version now';

  @override
  String get neditVersionSaved => 'Version saved.';

  @override
  String get neditHistory => 'Version history';

  @override
  String get neditRelatedTitle => 'Related';

  @override
  String get neditRelatedResize => 'Resize the related panel';

  @override
  String get neditRelatedErrorTitle => 'Related items could not be loaded';

  @override
  String get neditRelatedError => 'What this note links to did not load.';

  @override
  String get neditRelatedEmpty =>
      'Nothing is linked to this note yet. Link a note or a task from the toolbar.';

  @override
  String get neditBacklinks => 'Mentioned in';

  @override
  String get neditOutgoing => 'Links to';

  @override
  String get neditLinkedTasks => 'Linked tasks';

  @override
  String get neditBack => 'Back to notes';

  @override
  String get nverTitle => 'Version history';

  @override
  String get nverResize => 'Resize the version history panel';

  @override
  String get nverErrorTitle => 'Versions could not be loaded';

  @override
  String get nverError =>
      'The saved versions did not load. Nothing was changed.';

  @override
  String get nverEmptyTitle => 'No saved versions yet';

  @override
  String get nverEmptyBody =>
      'A version is saved while you write, when you ask for one, and before a restore.';

  @override
  String nverWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString, $timeString';
  }

  @override
  String get nverReasonAutosave => 'Saved while writing';

  @override
  String get nverReasonManual => 'Saved by you';

  @override
  String get nverReasonPreRestore => 'Kept before a restore';

  @override
  String get nverReasonConflict => 'From another device';

  @override
  String get nverReasonPending => 'From another device, not kept yet';

  @override
  String get nverRestoreTitle => 'Restore this version?';

  @override
  String get nverRestoreBody =>
      'The note goes back to this text. What it says now is saved as a version first, so you can return to it.';

  @override
  String get nverRestoreConfirm => 'Restore version';

  @override
  String get nverRestoreKeep => 'Cancel';

  @override
  String get nverRestoredToast =>
      'Version restored. The previous text is in the history.';

  @override
  String get nverKeepAsVersion => 'Keep as a version';

  @override
  String get nverRestore => 'Restore';

  @override
  String get nverDelete => 'Delete version';

  @override
  String get nverDeletedToast => 'Version deleted.';

  @override
  String get nverBack => 'Back to the list';

  @override
  String get nverCompareWith => 'Compare with';

  @override
  String get nverVsCurrent => 'The current note';

  @override
  String get nverChanges => 'Changes';

  @override
  String get nverNoBase => 'There is nothing to compare with.';

  @override
  String get nverSame => 'No difference.';

  @override
  String get nverText => 'Text of this version';

  @override
  String get nverAdded => 'Added';

  @override
  String get nverRemoved => 'Removed';

  @override
  String get readingTitle => 'Reading list';

  @override
  String get readingNew => 'Add an item';

  @override
  String get readingQueueUnavailable => 'The totals could not be read.';

  @override
  String readingQueueOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items to read',
      one: '1 item to read',
      zero: 'Nothing left to read',
    );
    return '$_temp0';
  }

  @override
  String readingQueueTime(String time) {
    return 'about $time';
  }

  @override
  String readingQueueUnestimated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count have no estimate',
      one: '1 has no estimate',
    );
    return '$_temp0';
  }

  @override
  String readingMinutes(int count) {
    return '$count min';
  }

  @override
  String readingHours(int count) {
    return '$count h';
  }

  @override
  String readingHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get readingStatusToRead => 'To read';

  @override
  String get readingStatusReading => 'Reading';

  @override
  String get readingStatusRead => 'Read';

  @override
  String get readingStatusAbandoned => 'Dropped';

  @override
  String get readingFilterAll => 'All items';

  @override
  String readingFilterStatus(String status, int count) {
    return '$status $count';
  }

  @override
  String get readingFilterPriority => 'Filter by priority';

  @override
  String get readingPriorityAny => 'Any priority';

  @override
  String get readingFilterTag => 'Filter by tag';

  @override
  String get readingSortLabel => 'Sort items';

  @override
  String get readingSortAdded => 'Date added';

  @override
  String get readingSortTitle => 'Title';

  @override
  String get readingSortPriority => 'Priority';

  @override
  String get readingSortEstimate => 'Time to read';

  @override
  String readingRated(int stars) {
    return 'Rated $stars of 5';
  }

  @override
  String readingOpenLink(String title) {
    return 'Open the link for $title';
  }

  @override
  String readingMenuLabel(String title) {
    return 'Actions for $title';
  }

  @override
  String get readingSwipeRead => 'Mark as read';

  @override
  String get readingSwipeDrop => 'Drop';

  @override
  String get readingActionEdit => 'Edit';

  @override
  String get readingActionRead => 'Mark as read';

  @override
  String readingActionMoveTo(String status) {
    return 'Move to $status';
  }

  @override
  String get readingActionConvert => 'Make a task';

  @override
  String get readingActionOpenTask => 'Open the task';

  @override
  String get readingActionDelete => 'Delete';

  @override
  String readingMovedToast(String status) {
    return 'Moved to $status.';
  }

  @override
  String readingConvertedToast(String title) {
    return 'Task created from $title.';
  }

  @override
  String get readingConvertedAlready => 'This item already has a task.';

  @override
  String get readingOpenTask => 'Open task';

  @override
  String get readingDeletedToast => 'Item deleted.';

  @override
  String get readingLinkFailed => 'The link could not be opened.';

  @override
  String readingRateTitle(String title) {
    return 'Finished $title';
  }

  @override
  String get readingRateBody => 'Add a rating if you like. You can skip it.';

  @override
  String get readingRateLabel => 'Rating';

  @override
  String get readingRateNone => 'No rating';

  @override
  String readingRateStars(int stars) {
    return '$stars';
  }

  @override
  String get readingRateSave => 'Mark as read';

  @override
  String get readingFormTitleNew => 'Add an item';

  @override
  String get readingFormTitleEdit => 'Edit item';

  @override
  String get readingFormTitle => 'Title';

  @override
  String get readingFormTitleRequired => 'Give the item a title.';

  @override
  String readingFormTitleTooLong(int max) {
    return 'Keep the title to $max characters or fewer.';
  }

  @override
  String get readingFormUrl => 'Link';

  @override
  String get readingFormOptional => 'Optional';

  @override
  String get readingFormEstimate => 'Minutes to read';

  @override
  String get readingFormEstimateInvalid =>
      'Enter a whole number of minutes, or leave it empty.';

  @override
  String get readingFormPriority => 'Priority';

  @override
  String get readingFormPriorityNone => 'No priority';

  @override
  String get readingFormNotes => 'Notes';

  @override
  String get readingFormAdd => 'Add item';

  @override
  String get readingUrlMissingScheme =>
      'This link has no https:// in front. It is saved as typed.';

  @override
  String get readingUrlUnsupported =>
      'This kind of link cannot be opened from here. It is saved as typed.';

  @override
  String get readingUrlInvalid =>
      'This does not look like a web address. It is saved as typed.';

  @override
  String get readingUrlFix => 'Add https://';

  @override
  String get readingEmptyTitle => 'Nothing to read yet';

  @override
  String get readingEmptyBody =>
      'Keep articles, links and books here, then pick what to read next.';

  @override
  String get readingEmptyAction => 'Add your first item';

  @override
  String get readingNoResultsTitle => 'No items match';

  @override
  String get readingNoResultsBody => 'No item fits the filters you chose.';

  @override
  String readingNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items are hidden by the filters',
      one: '1 item is hidden by the filters',
    );
    return '$_temp0';
  }

  @override
  String get readingClearFilters => 'Clear filters';

  @override
  String get readingLoadErrorTitle => 'The reading list could not be loaded';

  @override
  String get readingLoadError =>
      'Your reading list did not load. Nothing was lost.';

  @override
  String get templatesTitle => 'Templates';

  @override
  String get templatesNewTask => 'New task template';

  @override
  String get templatesNewProject => 'New project template';

  @override
  String get templatesKindLabel => 'Kind of template';

  @override
  String get templatesKindTask => 'Task templates';

  @override
  String get templatesKindProject => 'Project templates';

  @override
  String get templatesBuiltIn => 'Built in';

  @override
  String get templatesCustom => 'Your templates';

  @override
  String get templatesBuiltInErrorTitle =>
      'The built-in templates could not be set up';

  @override
  String get templatesBuiltInError => 'Your own templates are not affected.';

  @override
  String get templatesLoadErrorTitle => 'Templates could not be loaded';

  @override
  String get templatesLoadError =>
      'Your templates did not load. Nothing was lost.';

  @override
  String get templatesCustomEmptyTask =>
      'You have not made a task template yet. Copy a built-in one, or start a new one.';

  @override
  String get templatesCustomEmptyProject =>
      'You have not made a project template yet. Copy a built-in one, or start a new one.';

  @override
  String templatesCountTask(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String templatesCountProject(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count milestones and tasks',
      one: '1 milestone or task',
    );
    return '$_temp0';
  }

  @override
  String templatesMenuLabel(String name) {
    return 'Actions for $name';
  }

  @override
  String get templatesUse => 'Use template';

  @override
  String get templatesDuplicate => 'Make a copy';

  @override
  String get templatesEdit => 'Edit';

  @override
  String get templatesDelete => 'Delete';

  @override
  String get templatesShowItems => 'Show what it creates';

  @override
  String get templatesHideItems => 'Hide the list';

  @override
  String get templatesItemsError => 'The items could not be read.';

  @override
  String get templatesMilestoneMark => 'Milestone';

  @override
  String templatesDayOffset(int day) {
    String _temp0 = intl.Intl.pluralLogic(
      day,
      locale: localeName,
      other: '$day days after',
      one: '1 day after',
      zero: 'On the start date',
    );
    return '$_temp0';
  }

  @override
  String get templatesOptional => 'Optional';

  @override
  String templatesCopyName(String name) {
    return '$name (copy)';
  }

  @override
  String templatesDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get templatesDeleteBody =>
      'The template is removed. Tasks and projects already made from it stay as they are. You can undo this right afterwards.';

  @override
  String get templatesDeleteConfirm => 'Delete template';

  @override
  String get templatesDeleteKeep => 'Keep template';

  @override
  String get templatesDeletedToast => 'Template deleted.';

  @override
  String templatesAppliedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks created.',
      one: '1 task created.',
    );
    return '$_temp0';
  }

  @override
  String templatesAppliedProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones milestones',
      one: '1 milestone',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tasks',
      one: '1 task',
    );
    return 'Project created with $_temp0 and $_temp1.';
  }

  @override
  String get templatesOpenProject => 'Open project';

  @override
  String templatesApplyTitle(String name) {
    return 'Use $name';
  }

  @override
  String get templatesApplyBusy => 'Creating';

  @override
  String get templatesApplyFailed =>
      'The template was not applied, so nothing was added. Try again.';

  @override
  String get templatesApplyProjectName => 'Project name';

  @override
  String get templatesApplyNameRequired => 'Give the project a name.';

  @override
  String get templatesApplyStart => 'Start date';

  @override
  String get templatesApplyProject => 'Add the tasks to a project';

  @override
  String get templatesApplyNoProject => 'No project';

  @override
  String get templatesApplyArea => 'Area';

  @override
  String get templatesApplyNoArea => 'No area';

  @override
  String templatesApplyPreviewTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks will be created.',
      one: '1 task will be created.',
    );
    return '$_temp0';
  }

  @override
  String templatesApplyPreviewProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones milestones',
      one: '1 milestone',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tasks',
      one: '1 task',
    );
    return 'A project with $_temp0 and $_temp1 will be created.';
  }

  @override
  String templatesApplyRange(String from, String to) {
    return 'Dates run from $from to $to.';
  }

  @override
  String get templatesApplyConfirm => 'Create';

  @override
  String get templatesEditorTitleNewTask => 'New task template';

  @override
  String get templatesEditorTitleNewProject => 'New project template';

  @override
  String get templatesEditorTitleEdit => 'Edit template';

  @override
  String get templatesEditorName => 'Name';

  @override
  String get templatesEditorNameRequired => 'Give the template a name.';

  @override
  String templatesEditorNameTooLong(int max) {
    return 'Keep the name to $max characters or fewer.';
  }

  @override
  String get templatesEditorEmoji => 'Emoji';

  @override
  String get templatesEditorDescription => 'Description';

  @override
  String get templatesEditorItems => 'What it creates';

  @override
  String get templatesEditorNeedItem => 'Add at least one task.';

  @override
  String get templatesEditorItemTitleRequired => 'Give this one a title.';

  @override
  String get templatesEditorDayInvalid =>
      'The day must be a whole number, 0 or more.';

  @override
  String get templatesEditorEstimateInvalid =>
      'The estimate must be a whole number of minutes.';

  @override
  String templatesEditorItemTitle(int n) {
    return 'Title of task $n';
  }

  @override
  String templatesEditorMilestoneTitle(int n) {
    return 'Name of milestone $n';
  }

  @override
  String get templatesEditorItemHint => 'Task title';

  @override
  String get templatesEditorMilestoneHint => 'Milestone name';

  @override
  String templatesEditorDay(int n) {
    return 'Days after the start date, item $n';
  }

  @override
  String get templatesEditorDayHint => 'Day';

  @override
  String templatesEditorPriority(int n) {
    return 'Priority of task $n';
  }

  @override
  String get templatesEditorPriorityNone => 'No priority';

  @override
  String templatesEditorEstimate(int n) {
    return 'Minutes for task $n';
  }

  @override
  String get templatesEditorEstimateHint => 'Minutes';

  @override
  String templatesEditorMoveUp(int n) {
    return 'Move item $n up';
  }

  @override
  String templatesEditorMoveDown(int n) {
    return 'Move item $n down';
  }

  @override
  String templatesEditorRemove(int n) {
    return 'Remove item $n';
  }

  @override
  String get templatesEditorAddTask => 'Add a task';

  @override
  String get templatesEditorAddMilestone => 'Add a milestone';

  @override
  String get finSectionOverview => 'Finance';

  @override
  String get finSectionTransactions => 'Transactions';

  @override
  String get finSectionAccounts => 'Accounts';

  @override
  String get finSectionTransfers => 'Transfers';

  @override
  String get finSectionsLabel => 'Finance sections';

  @override
  String get finBackToOverview => 'Back to Finance';

  @override
  String get finLoadErrorTitle => 'Your accounts could not be loaded';

  @override
  String get finLoadError => 'Nothing was changed. Try again.';

  @override
  String get finRetry => 'Try again';

  @override
  String get finBalanceUnavailable => 'Balance unavailable';

  @override
  String get finOverviewEmptyTitle => 'Add your first account';

  @override
  String get finOverviewEmptyBody =>
      'Every transaction belongs to an account, such as cash or a bank account. Add one to start recording money.';

  @override
  String get finOverviewEmptyAction => 'Add an account';

  @override
  String get finNetWorthTitle => 'Net worth';

  @override
  String finNetWorthIn(String currency) {
    return 'In $currency';
  }

  @override
  String get finAmountEmpty => 'Enter an amount.';

  @override
  String get finAmountNotANumber =>
      'Use numbers and at most one decimal point.';

  @override
  String finAmountTooManyDecimals(String currency, int places) {
    String _temp0 = intl.Intl.pluralLogic(
      places,
      locale: localeName,
      other: '$places decimal places',
      one: '1 decimal place',
      zero: 'no decimal places',
    );
    return '$currency has at most $_temp0.';
  }

  @override
  String get finAmountBadGrouping =>
      'The commas in that amount are in the wrong places.';

  @override
  String get finAmountTooLarge => 'That amount is too large.';

  @override
  String get finAmountWrongCurrency =>
      'That amount is written in a different currency.';

  @override
  String get finAmountZero => 'The amount must be more than zero.';

  @override
  String get finAmountNegative => 'The amount cannot be negative.';

  @override
  String get finRuleNotFound =>
      'That record no longer exists. The list has been refreshed.';

  @override
  String get finRuleVoided =>
      'That record was voided. Restore it first if you want to change it.';

  @override
  String get finRuleSuperseded =>
      'That record was corrected since. Open its current version instead.';

  @override
  String get finRuleReversalOfReversal =>
      'A refund cannot be refunded. Record a new transaction instead.';

  @override
  String get finRuleAlreadyReversed =>
      'That record already has a refund. It can be refunded only once.';

  @override
  String get finRuleHasLiveReversal =>
      'That record has a refund. Void the refund first.';

  @override
  String get finRuleReversalOrphan =>
      'That refund cannot be restored while the record it refunds is voided or corrected.';

  @override
  String get finRuleUnknownAccount => 'That account no longer exists.';

  @override
  String get finRuleUnknownGoal => 'That savings goal no longer exists.';

  @override
  String get finRuleUnknownDebt => 'That debt no longer exists.';

  @override
  String get finRuleUnknownCategory => 'That category no longer exists.';

  @override
  String get finRuleInvalid =>
      'That entry is not valid. Check the amount, the date and the accounts.';

  @override
  String get finRuleCurrencyMismatch =>
      'The amount and the account use different currencies.';

  @override
  String get finRuleNoChange =>
      'Nothing that affects the money changed, so no correction was made.';

  @override
  String get finRuleOverpayment =>
      'That payment is more than what is left to pay.';

  @override
  String get finRuleAccountInUse =>
      'This account has records, so its opening balance and currency cannot change. Reconcile it to record an adjustment.';

  @override
  String get finRuleNotCurrent =>
      'That record was corrected or voided. Edit its current version.';

  @override
  String get finRuleDeleteRestricted =>
      'Records still use this, so it cannot be deleted. Archive it instead.';

  @override
  String get facctAdd => 'Add account';

  @override
  String get facctFormTitleNew => 'New account';

  @override
  String get facctFormTitleEdit => 'Edit account';

  @override
  String get facctFormResize => 'Resize the account form';

  @override
  String get facctFormSave => 'Save';

  @override
  String get facctFormCreate => 'Add account';

  @override
  String get facctCancel => 'Cancel';

  @override
  String get facctFieldName => 'Name';

  @override
  String get facctFieldKind => 'Type';

  @override
  String get facctFieldCurrency => 'Currency';

  @override
  String get facctFieldOpening => 'Opening balance';

  @override
  String get facctFieldColour => 'Colour';

  @override
  String get facctFieldOptional => 'Optional';

  @override
  String get facctNameRequired => 'Give the account a name.';

  @override
  String get facctOpeningHelp =>
      'What the account holds before your first record. It cannot be changed once the account has records.';

  @override
  String get facctOpeningLocked =>
      'Locked: this account has records. To change what it holds, reconcile it.';

  @override
  String get facctCurrencyLocked =>
      'The currency cannot change once the account has records.';

  @override
  String get facctKindCash => 'Cash';

  @override
  String get facctKindBank => 'Bank account';

  @override
  String get facctKindCard => 'Card';

  @override
  String get facctKindWallet => 'Digital wallet';

  @override
  String get facctLoadErrorTitle => 'Accounts could not be loaded';

  @override
  String get facctLoadError => 'Nothing was changed. Try again.';

  @override
  String get facctRetry => 'Try again';

  @override
  String get facctEmptyTitle => 'No accounts yet';

  @override
  String get facctEmptyBody =>
      'Everything you record belongs to an account, such as cash or a bank account. Add one to get started.';

  @override
  String get facctEmptyAction => 'Add an account';

  @override
  String facctTotalIn(String currency) {
    return 'Total in $currency';
  }

  @override
  String facctActions(String name) {
    return 'Actions for $name';
  }

  @override
  String facctKindAndCurrency(String kind, String currency) {
    return '$kind · $currency';
  }

  @override
  String facctOpeningLine(String amount) {
    return 'Opening $amount';
  }

  @override
  String get facctNoRecords => 'No records yet';

  @override
  String facctActivityLine(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '$count record',
    );
    return '$_temp0, last on $dateString';
  }

  @override
  String get facctViewTransactions => 'View transactions';

  @override
  String get facctArchivedTitle => 'Archived';

  @override
  String get facctMenuEdit => 'Edit';

  @override
  String get facctMenuReconcile => 'Reconcile';

  @override
  String get facctMenuMoveUp => 'Move up';

  @override
  String get facctMenuMoveDown => 'Move down';

  @override
  String get facctMenuArchive => 'Archive';

  @override
  String get facctMenuUnarchive => 'Unarchive';

  @override
  String get facctMenuDelete => 'Delete';

  @override
  String facctToastArchived(String name) {
    return '$name archived.';
  }

  @override
  String facctToastDeleted(String name) {
    return '$name deleted.';
  }

  @override
  String facctToastAdjusted(String amount) {
    return 'Adjustment of $amount recorded.';
  }

  @override
  String facctDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get facctDeleteBody =>
      'It has no records, so nothing is lost. You can undo this right after.';

  @override
  String get facctDeleteConfirm => 'Delete account';

  @override
  String facctBlockedTitle(String name) {
    return '$name has records';
  }

  @override
  String facctBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records use this account',
      one: '1 record uses this account',
    );
    return '$_temp0. An account with records cannot be deleted, because its history has to stay readable. Archive it instead: it leaves the pickers and keeps its history.';
  }

  @override
  String get facctBlockedArchive => 'Archive instead';

  @override
  String facctReconcileTitle(String name) {
    return 'Reconcile $name';
  }

  @override
  String get facctReconcileIntro =>
      'Enter the balance your bank or wallet shows. TaskFlow compares it with what your records add up to.';

  @override
  String get facctReconcileComputed => 'Calculated from records';

  @override
  String get facctReconcileField => 'Balance shown by the bank or wallet';

  @override
  String get facctReconcileMatches => 'It matches. Nothing to record.';

  @override
  String facctReconcileLower(String amount) {
    return 'Your records are $amount lower than you stated.';
  }

  @override
  String facctReconcileHigher(String amount) {
    return 'Your records are $amount higher than you stated.';
  }

  @override
  String get facctReconcileUnavailable =>
      'The calculated balance is unavailable, so there is nothing to compare with.';

  @override
  String get facctReconcileReason => 'Reason for the adjustment';

  @override
  String get facctReconcileReasonDefault =>
      'Reconciled with the stated balance';

  @override
  String get facctReconcileReasonRequired =>
      'Give a reason for the adjustment.';

  @override
  String get facctReconcileRecord => 'Record adjustment';

  @override
  String get facctReconcileClose => 'Close';

  @override
  String get fformTitleNew => 'New transaction';

  @override
  String get fformTitleEdit => 'Edit transaction';

  @override
  String get fformResize => 'Resize the transaction form';

  @override
  String get fformKindLabel => 'Type';

  @override
  String get fformKindExpense => 'Expense';

  @override
  String get fformKindIncome => 'Income';

  @override
  String get fformKindTransfer => 'Transfer';

  @override
  String get fformTransferInEdit =>
      'A transaction cannot be turned into a transfer. Record a transfer instead.';

  @override
  String fformFieldAmount(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get fformClearAmount => 'Clear the amount';

  @override
  String get fformFieldAccount => 'Account';

  @override
  String get fformAccountHint => 'Choose an account';

  @override
  String get fformAccountEmpty => 'No accounts yet. Add one under Accounts.';

  @override
  String get fformAccountNeeded => 'Choose an account.';

  @override
  String fformAccountOption(String name, String balance) {
    return '$name, $balance';
  }

  @override
  String fformAccountOptionUnavailable(String name) {
    return '$name, balance unavailable';
  }

  @override
  String get fformFieldCategory => 'Category';

  @override
  String get fformCategoryHint => 'Choose a category';

  @override
  String get fformCategoryEmpty => 'No categories for this type yet.';

  @override
  String get fformCategoryNeeded => 'Choose a category.';

  @override
  String get fformFrequent => 'Often used';

  @override
  String get fformFieldDate => 'Date';

  @override
  String get fformFieldDescription => 'Description';

  @override
  String get fformFieldOptional => 'Optional';

  @override
  String get fformReceipts => 'Receipts';

  @override
  String get fformReceiptAttach => 'Attach a receipt';

  @override
  String fformReceiptStaged(String name) {
    return '$name will be attached when you save.';
  }

  @override
  String fformReceiptRemove(String name) {
    return 'Remove $name';
  }

  @override
  String fformReceiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receipts attached',
      one: '1 receipt attached',
    );
    return '$_temp0';
  }

  @override
  String get fformReceiptTooLarge => 'That file is larger than 10 MB.';

  @override
  String get fformReceiptWrongType =>
      'Attach a photo (JPG, PNG, WebP or HEIC) or a PDF.';

  @override
  String get fformReceiptFailed =>
      'The transaction was saved, but the receipt could not be attached.';

  @override
  String get fformRecent => 'Use a recent one';

  @override
  String fformRecentItem(String label, String amount) {
    return '$label, $amount';
  }

  @override
  String get fformRecentNoDescription => 'No description';

  @override
  String get fformSave => 'Save';

  @override
  String get fformSaveAnother => 'Save and add another';

  @override
  String get fformCancel => 'Cancel';

  @override
  String get fformSavedAnother => 'Saved. Ready for the next one.';

  @override
  String get fformCorrectionBanner =>
      'Saving creates a correction. The original is kept in history.';

  @override
  String get fformPreviewNow => 'Balance now';

  @override
  String get fformPreviewAfter => 'Balance after saving';

  @override
  String get fformPreviewBelowZero =>
      'This leaves the account below zero. You can still save.';

  @override
  String get fformKeypadLabel => 'Amount keypad';

  @override
  String get fformKeypadDecimal => 'Decimal point';

  @override
  String get fformKeypadDecimalOff =>
      'Decimal point, not used by this currency';

  @override
  String get fformKeypadBackspace => 'Backspace, hold to clear';

  @override
  String get ftxAdd => 'Add transaction';

  @override
  String get ftxAudit => 'Audit view';

  @override
  String get ftxAuditEmptyBody =>
      'Corrected and deleted transactions appear here, with the reason and the time.';

  @override
  String get ftxAuditEmptyTitle => 'Nothing has been corrected or deleted';

  @override
  String get ftxAuditErrorTitle => 'The audit view could not be loaded';

  @override
  String get ftxAuditHistory => 'Show history';

  @override
  String get ftxAuditIntro =>
      'These transactions are not counted in your balances. They are kept so you can see what changed and when.';

  @override
  String get ftxAuditResize => 'Resize the audit view';

  @override
  String get ftxAuditRestore => 'Restore';

  @override
  String get ftxAuditTitle => 'Audit view';

  @override
  String get ftxBulkClear => 'Clear selection';

  @override
  String get ftxBulkDelete => 'Delete';

  @override
  String get ftxBulkMixedTypes =>
      'Select only income or only expense to change the category.';

  @override
  String get ftxBulkRecategorise => 'Change category';

  @override
  String ftxBulkStopped(int done, int total, String reason) {
    return 'Deleted $done of $total. Stopped: $reason';
  }

  @override
  String get ftxCancel => 'Cancel';

  @override
  String get ftxColAccount => 'Account';

  @override
  String get ftxColActions => 'Actions';

  @override
  String get ftxColAmount => 'Amount';

  @override
  String get ftxColCategory => 'Category';

  @override
  String get ftxColDate => 'Date';

  @override
  String get ftxColDescription => 'Description';

  @override
  String get ftxColRunning => 'Running net';

  @override
  String ftxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return '$_temp0';
  }

  @override
  String get ftxDeleteHasRefund =>
      'This transaction has a refund. Delete the refund first.';

  @override
  String get ftxEmptyBody =>
      'Record money you spend or receive. Every entry is kept in history, so a mistake can always be corrected.';

  @override
  String get ftxEmptyNoAccountAction => 'Add an account';

  @override
  String get ftxEmptyNoAccountBody =>
      'Every transaction belongs to an account. Add one first.';

  @override
  String get ftxEmptyNoAccountTitle => 'Add an account first';

  @override
  String get ftxEmptyTitle => 'No transactions yet';

  @override
  String get ftxFieldAccount => 'Account';

  @override
  String get ftxFieldAmount => 'Amount';

  @override
  String get ftxFieldCategory => 'Category';

  @override
  String get ftxFieldDate => 'Date';

  @override
  String get ftxFieldDescription => 'Description';

  @override
  String get ftxFieldType => 'Type';

  @override
  String get ftxFilterAccount => 'Account';

  @override
  String get ftxFilterAllAccounts => 'All accounts';

  @override
  String get ftxFilterAllCategories => 'All categories';

  @override
  String get ftxFilterAnyDate => 'Any date';

  @override
  String get ftxFilterCategory => 'Category';

  @override
  String get ftxFilterClear => 'Clear filters';

  @override
  String get ftxFilterCurrency => 'Currency';

  @override
  String get ftxFilterFrom => 'From';

  @override
  String get ftxFilterTo => 'To';

  @override
  String get ftxFilterType => 'Type';

  @override
  String get ftxFilterTypeAll => 'All';

  @override
  String get ftxFilters => 'Filters';

  @override
  String get ftxFiltersOn => 'Filters (on)';

  @override
  String get ftxGroupBy => 'Group by';

  @override
  String get ftxGroupCategory => 'Category';

  @override
  String get ftxGroupDay => 'Day';

  @override
  String get ftxGroupMonth => 'Month';

  @override
  String get ftxGroupNone => 'No grouping';

  @override
  String get ftxGroupWeek => 'Week';

  @override
  String ftxHeaderAsc(String column) {
    return '$column, sorted ascending';
  }

  @override
  String ftxHeaderDesc(String column) {
    return '$column, sorted descending';
  }

  @override
  String ftxHeadingDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String ftxHeadingMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String ftxHeadingNet(String net) {
    return 'Net $net';
  }

  @override
  String get ftxHeadingUncategorised => 'Uncategorised';

  @override
  String ftxHeadingWeek(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Week of $dateString';
  }

  @override
  String ftxHistoryChange(String field, String before, String after) {
    return '$field: $before to $after';
  }

  @override
  String get ftxHistoryChanged => 'What changed';

  @override
  String ftxHistoryCorrection(int n) {
    return 'Correction $n';
  }

  @override
  String get ftxHistoryCurrent => 'Current version';

  @override
  String get ftxHistoryErrorTitle => 'The history could not be loaded';

  @override
  String get ftxHistoryGone => 'This transaction no longer exists.';

  @override
  String ftxHistoryLine(String type, String account, String date) {
    return '$type on $account, $date';
  }

  @override
  String get ftxHistoryNotCounted => 'Not counted: it lost a concurrent edit';

  @override
  String get ftxHistoryOriginal => 'Original';

  @override
  String ftxHistoryRefundOf(String summary) {
    return 'Refund of $summary';
  }

  @override
  String ftxHistoryRefundedBy(String summary) {
    return 'Refunded by $summary';
  }

  @override
  String get ftxHistoryReplaced => 'Replaced by a correction';

  @override
  String get ftxHistoryResize => 'Resize the history';

  @override
  String get ftxHistoryTitle => 'History';

  @override
  String get ftxHistoryVoided => 'Deleted (voided)';

  @override
  String get ftxLoadError => 'Nothing was changed. Try again.';

  @override
  String get ftxLoadErrorTitle => 'Transactions could not be loaded';

  @override
  String get ftxMenuDelete => 'Delete';

  @override
  String get ftxMenuDuplicate => 'Duplicate';

  @override
  String get ftxMenuEdit => 'Edit';

  @override
  String get ftxMenuHistory => 'History';

  @override
  String get ftxMenuReverse => 'Reverse (refund)';

  @override
  String get ftxNarrow => 'Narrow column';

  @override
  String get ftxNoCategory => 'No category';

  @override
  String get ftxNoDescription => 'No description';

  @override
  String get ftxNoMatchBody => 'No transaction matches the filters.';

  @override
  String get ftxNoMatchTitle => 'Nothing matches';

  @override
  String ftxNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions are hidden by the filters',
      one: '1 transaction is hidden by the filters',
    );
    return '$_temp0';
  }

  @override
  String get ftxOptional => 'Optional';

  @override
  String get ftxRecategoriseBody =>
      'Only the category changes. No history entry is made.';

  @override
  String get ftxRecategoriseConfirm => 'Change category';

  @override
  String get ftxRecategoriseEmpty => 'No categories';

  @override
  String get ftxRecategoriseHint => 'Choose a category';

  @override
  String ftxRecategoriseTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return 'Change the category of $_temp0';
  }

  @override
  String get ftxRetry => 'Try again';

  @override
  String get ftxReverseAlready => 'This transaction was already refunded.';

  @override
  String ftxReverseBody(String summary) {
    return '$summary\n\nThis records a refund: an opposite entry on the date below. Both stay in history, linked, and cancel out. Use it when the money really came back. To fix a mistake, use Edit instead.';
  }

  @override
  String get ftxReverseConfirm => 'Record refund';

  @override
  String get ftxReverseDate => 'Refund date';

  @override
  String get ftxReverseNote => 'Note';

  @override
  String get ftxReverseOfReversal => 'A refund cannot be refunded.';

  @override
  String get ftxReverseTitle => 'Reverse this transaction?';

  @override
  String ftxRowActions(String name) {
    return 'Actions for $name';
  }

  @override
  String ftxRowMeta(String account, String category) {
    return '$account · $category';
  }

  @override
  String ftxRowSummary(String label, String amount) {
    return '$label, $amount';
  }

  @override
  String get ftxSearchClear => 'Clear search';

  @override
  String get ftxSearchHint => 'Search descriptions';

  @override
  String get ftxSearchLabel => 'Search transactions';

  @override
  String get ftxSelectAll => 'Select all transactions';

  @override
  String ftxSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String ftxSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String get ftxTableLabel => 'Transactions';

  @override
  String get ftxTagEdited => 'Edited';

  @override
  String get ftxTagEditedHint => 'Opens the history of this transaction';

  @override
  String get ftxTagReceipt => 'Has a receipt';

  @override
  String get ftxTagRefund => 'Refund';

  @override
  String get ftxTagRefundHint =>
      'Opens the refund and the transaction it refunds';

  @override
  String get ftxTagRefunded => 'Refunded';

  @override
  String get ftxTagRefundedHint => 'Opens the transaction and its refund';

  @override
  String get ftxToastCorrected =>
      'Saved as a correction. The original is kept in history.';

  @override
  String get ftxToastEdited => 'Changes saved.';

  @override
  String ftxToastRecategorised(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return 'Category changed on $_temp0.';
  }

  @override
  String get ftxToastRestored => 'Transaction restored.';

  @override
  String get ftxToastReversed => 'Refund recorded.';

  @override
  String get ftxToastSaved => 'Transaction saved.';

  @override
  String get ftxToastVoided => 'Transaction deleted. It is kept in history.';

  @override
  String ftxToastVoidedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions deleted',
      one: '1 transaction deleted',
    );
    return '$_temp0. They are kept in history.';
  }

  @override
  String get ftxTotalExpense => 'Expense';

  @override
  String get ftxTotalIncome => 'Income';

  @override
  String get ftxTotalNet => 'Net';

  @override
  String get ftxTypeExpense => 'Expense';

  @override
  String get ftxTypeIncome => 'Income';

  @override
  String get ftxUndoVoidReason => 'Undone right after entering';

  @override
  String ftxVoidBody(String summary) {
    return '$summary\n\nDeleting voids it: it stops counting toward your balance and totals, and stays in history where you can restore it.';
  }

  @override
  String ftxVoidBodyMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return 'Deleting voids $_temp0: they stop counting toward your balance and totals, and stay in history where you can restore them.';
  }

  @override
  String get ftxVoidConfirm => 'Delete';

  @override
  String get ftxVoidReason => 'Reason';

  @override
  String ftxVoidReasonLine(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get ftxVoidTitle => 'Delete this transaction?';

  @override
  String ftxVoidTitleMany(int count) {
    return 'Delete $count transactions?';
  }

  @override
  String ftxVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Voided on $dateString at $timeString';
  }

  @override
  String get ftxWiden => 'Widen column';

  @override
  String get fxferAccountEmpty => 'No accounts yet. Add one under Accounts.';

  @override
  String get fxferAccountHint => 'Choose an account';

  @override
  String fxferAccountOption(String name, String balance) {
    return '$name, $balance';
  }

  @override
  String fxferAccountOptionUnavailable(String name) {
    return '$name, balance unavailable';
  }

  @override
  String get fxferAdd => 'Add transfer';

  @override
  String get fxferAudit => 'Audit view';

  @override
  String get fxferAuditEmptyBody =>
      'Corrected and deleted transfers appear here, with the reason and the time.';

  @override
  String get fxferAuditEmptyTitle => 'Nothing has been corrected or deleted';

  @override
  String get fxferAuditErrorTitle => 'The audit view could not be loaded';

  @override
  String get fxferAuditIntro =>
      'These transfers do not move any balance. They are kept so you can see what changed and when.';

  @override
  String fxferAuditLine(String from, String to, String date) {
    return '$from to $to, $date';
  }

  @override
  String get fxferAuditNotCounted => 'Not counted: it lost a concurrent edit';

  @override
  String get fxferAuditReplaced => 'Replaced by a correction';

  @override
  String get fxferAuditResize => 'Resize the audit view';

  @override
  String get fxferAuditRestore => 'Restore';

  @override
  String get fxferAuditTitle => 'Audit view';

  @override
  String get fxferAuditVoided => 'Deleted (voided)';

  @override
  String get fxferBelowZero =>
      'This leaves the source account below zero. You can still save.';

  @override
  String get fxferCancel => 'Cancel';

  @override
  String get fxferColActions => 'Actions';

  @override
  String get fxferColAmount => 'Amount';

  @override
  String get fxferColDate => 'Date';

  @override
  String get fxferColDescription => 'Description';

  @override
  String get fxferColFee => 'Fee';

  @override
  String get fxferColFrom => 'From';

  @override
  String get fxferColTo => 'To';

  @override
  String get fxferDeleteHasReversal =>
      'This transfer has a reversal. Delete the reversal first.';

  @override
  String get fxferEmptyBody =>
      'Move money between your accounts, with an optional fee. Each transfer is kept in history.';

  @override
  String get fxferEmptyNeedAction => 'Add an account';

  @override
  String get fxferEmptyNeedBody =>
      'A transfer moves money between two accounts.';

  @override
  String get fxferEmptyNeedTitle => 'Add a second account first';

  @override
  String get fxferEmptyTitle => 'No transfers yet';

  @override
  String get fxferFeeAccountHelp =>
      'The fee is taken from this account. It is not part of the amount that arrives.';

  @override
  String fxferFeeLine(String fee, String account) {
    return 'Fee $fee, paid by $account';
  }

  @override
  String fxferFieldAmount(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get fxferFieldDate => 'Date';

  @override
  String get fxferFieldDescription => 'Description';

  @override
  String fxferFieldFee(String currency) {
    return 'Fee ($currency)';
  }

  @override
  String get fxferFieldFeeAccount => 'Account that pays the fee';

  @override
  String get fxferFieldFrom => 'From account';

  @override
  String get fxferFieldTo => 'To account';

  @override
  String get fxferFilterAccount => 'Account';

  @override
  String get fxferFilterAll => 'All accounts';

  @override
  String get fxferFilterAnyDate => 'Any date';

  @override
  String get fxferFilterClear => 'Clear filters';

  @override
  String get fxferFilterFrom => 'From';

  @override
  String get fxferFilterTo => 'To';

  @override
  String get fxferFormResize => 'Resize the transfer form';

  @override
  String get fxferFormTitleEdit => 'Edit transfer';

  @override
  String get fxferFormTitleNew => 'New transfer';

  @override
  String get fxferFromNeeded => 'Choose the account the money leaves.';

  @override
  String get fxferLoadError => 'Nothing was changed. Try again.';

  @override
  String get fxferLoadErrorTitle => 'Transfers could not be loaded';

  @override
  String get fxferMenuDelete => 'Delete';

  @override
  String get fxferMenuEdit => 'Edit';

  @override
  String get fxferMenuReverse => 'Reverse (bounced)';

  @override
  String get fxferNarrow => 'Narrow column';

  @override
  String get fxferNeedTwo =>
      'A transfer needs two accounts. Add another account first.';

  @override
  String get fxferNoMatchBody => 'No transfer matches the filters.';

  @override
  String get fxferNoMatchTitle => 'Nothing matches';

  @override
  String fxferNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transfers are hidden by the filters',
      one: '1 transfer is hidden by the filters',
    );
    return '$_temp0';
  }

  @override
  String get fxferOptional => 'Optional';

  @override
  String get fxferRetry => 'Try again';

  @override
  String get fxferReverseAlready => 'This transfer was already reversed.';

  @override
  String fxferReverseBody(String summary) {
    return '$summary\n\nThis records that the transfer bounced: the amount goes back to the source account on the date below. Both stay in history, linked. A fee stays with the bank. To fix a mistake, use Edit instead.';
  }

  @override
  String get fxferReverseConfirm => 'Record reversal';

  @override
  String get fxferReverseOfReversal => 'A reversal cannot be reversed.';

  @override
  String get fxferReverseTitle => 'Reverse this transfer?';

  @override
  String fxferRoute(String from, String to) {
    return '$from to $to';
  }

  @override
  String fxferRowActions(String name) {
    return 'Actions for $name';
  }

  @override
  String get fxferSameAccount => 'Choose two different accounts.';

  @override
  String get fxferSave => 'Save';

  @override
  String get fxferSelectAll => 'Select all transfers';

  @override
  String fxferSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get fxferSourceAfter => 'Balance of the source after saving';

  @override
  String get fxferSourceNow => 'Balance of the source now';

  @override
  String fxferSummary(String from, String to, String amount) {
    return '$from to $to, $amount';
  }

  @override
  String get fxferTableLabel => 'Transfers';

  @override
  String get fxferTagBounced => 'Reversal';

  @override
  String get fxferTagEdited => 'Edited';

  @override
  String get fxferTagEditedHint => 'Opens the audit view';

  @override
  String get fxferTagReversed => 'Reversed';

  @override
  String get fxferToEmpty => 'No other account holds this currency.';

  @override
  String get fxferToNeeded => 'Choose the account the money goes to.';

  @override
  String fxferToastBelowZero(String account, String balance) {
    return '$account is now below zero: $balance.';
  }

  @override
  String get fxferToastCorrected =>
      'Saved as a correction. The original is kept in history.';

  @override
  String get fxferToastEdited => 'Description saved.';

  @override
  String get fxferToastRestored => 'Transfer restored.';

  @override
  String get fxferToastReversed => 'Reversal recorded.';

  @override
  String get fxferToastSaved => 'Transfer saved.';

  @override
  String get fxferToastVoided => 'Transfer deleted. It is kept in history.';

  @override
  String fxferVoidBody(String summary) {
    return '$summary\n\nDeleting voids it: it stops moving money between the accounts, and stays in history where you can restore it.';
  }

  @override
  String fxferVoidReasonLine(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get fxferVoidTitle => 'Delete this transfer?';

  @override
  String fxferVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Voided on $dateString at $timeString';
  }

  @override
  String get fxferWiden => 'Widen column';

  @override
  String fcomMonthName(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '$monthString';
  }

  @override
  String get fcomMonthNext => 'Next month';

  @override
  String get fcomMonthPrevious => 'Previous month';

  @override
  String get fbudAdd => 'Set a limit';

  @override
  String get fbudAddNoCategory =>
      'Every expense category already has a limit this month.';

  @override
  String fbudBarSpoken(int percent) {
    return '$percent percent of the limit used';
  }

  @override
  String get fbudCancel => 'Cancel';

  @override
  String get fbudCategoryEmpty => 'No expense categories to choose.';

  @override
  String get fbudCategoryHint => 'Choose a category';

  @override
  String get fbudCategoryNeeded => 'Choose a category.';

  @override
  String get fbudCopy => 'Copy last month\'s limits';

  @override
  String fbudCopyBody(int count, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count limits from $from will be written into $to.',
      one: 'One limit from $from will be written into $to.',
    );
    return '$_temp0 A category that already has its own limit in $to is left as it is.';
  }

  @override
  String get fbudCopyClose => 'Close';

  @override
  String get fbudCopyConfirm => 'Copy limits';

  @override
  String fbudCopyLine(String name, String limit) {
    return '$name: $limit';
  }

  @override
  String fbudCopyMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more',
      one: 'and one more',
    );
    return '$_temp0';
  }

  @override
  String fbudCopyNothing(String from, String to) {
    return '$from has no limits of its own to copy, or $to already has its own for each of them. A limit set earlier still applies to $to.';
  }

  @override
  String fbudCopyTitle(String to) {
    return 'Copy limits into $to?';
  }

  @override
  String get fbudCurrencyLabel => 'Currency';

  @override
  String fbudEditorApplies(String month) {
    return 'This limit applies to $month and to every later month until you set another one.';
  }

  @override
  String fbudEditorInheritedNote(DateTime from, String month) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMMM(localeName);
    final String fromString = fromDateFormat.format(from);

    return '$month uses the limit set for $fromString. Saving writes a limit for $month only; $fromString stays as it was.';
  }

  @override
  String get fbudEditorResize => 'Widen panel';

  @override
  String get fbudEditorTitleEdit => 'Edit limit';

  @override
  String get fbudEditorTitleNew => 'Set a limit';

  @override
  String get fbudEmptyBody =>
      'Pick a category and the most you want to spend in it each month. Below are limits based on what you spent in the last three months.';

  @override
  String get fbudEmptyBodyNoHistory =>
      'Pick a category and the most you want to spend in it each month. Once you have a month of spending, limits are suggested here.';

  @override
  String get fbudEmptyTitle => 'No budgets yet';

  @override
  String get fbudFieldCategory => 'Category';

  @override
  String fbudFieldLimit(String currency) {
    return 'Monthly limit ($currency)';
  }

  @override
  String get fbudFieldThreshold => 'Warn me at (percent)';

  @override
  String fbudGoalAmounts(String saved, String target) {
    return '$saved of $target';
  }

  @override
  String fbudGoalBarSpoken(String name, int percent) {
    return '$name: $percent percent saved';
  }

  @override
  String fbudGoalLine(String name, int percent) {
    return '$name, $percent percent';
  }

  @override
  String get fbudHistoryClose => 'Close';

  @override
  String get fbudHistoryError => 'The history could not be read.';

  @override
  String fbudHistoryTitle(String name) {
    return '$name: last months';
  }

  @override
  String fbudInheritedFrom(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return 'Limit carried over from $monthString';
  }

  @override
  String get fbudLoadError =>
      'The budgets could not be read. Nothing is shown rather than a wrong figure.';

  @override
  String get fbudLoadErrorTitle => 'Budgets could not be loaded';

  @override
  String get fbudMenuEdit => 'Edit limit';

  @override
  String fbudMenuGoToOrigin(String origin) {
    return 'Go to $origin';
  }

  @override
  String get fbudMenuHistory => 'History';

  @override
  String get fbudMenuRemove => 'Remove limit';

  @override
  String fbudNoneThisMonth(String month) {
    return 'No limit applies to $month yet. Set one, or copy last month\'s limits.';
  }

  @override
  String fbudOverallLine(String state, int percent) {
    return '$state: $percent percent of the total limit used';
  }

  @override
  String fbudPercentAndAlert(int percent, int alert) {
    return '$percent percent used. Warns at $alert percent.';
  }

  @override
  String fbudRemoveInherited(String origin) {
    return 'This limit comes from $origin. Remove it there.';
  }

  @override
  String fbudRowActions(String name) {
    return 'Actions for $name';
  }

  @override
  String fbudRowSpoken(String name, String state, String amounts) {
    return '$name. $state. $amounts';
  }

  @override
  String get fbudSave => 'Save';

  @override
  String get fbudSavingsError => 'Savings goals could not be read.';

  @override
  String get fbudSavingsNone => 'No open savings goals in this currency.';

  @override
  String get fbudSavingsTitle => 'Savings goals';

  @override
  String fbudSetLimitFor(String name) {
    return 'Set a limit for $name';
  }

  @override
  String fbudSpentLeft(String spent, String limit, String left) {
    return 'Spent $spent of $limit. $left left.';
  }

  @override
  String fbudSpentOnly(String spent) {
    return 'Spent $spent. No limit.';
  }

  @override
  String fbudSpentOver(String spent, String limit, String over) {
    return 'Spent $spent of $limit. Over by $over.';
  }

  @override
  String get fbudStateAt => 'At the limit';

  @override
  String get fbudStateNear => 'Near the limit';

  @override
  String get fbudStateNoLimit => 'No limit set';

  @override
  String get fbudStateNoSpend => 'No spending yet';

  @override
  String get fbudStateOver => 'Over budget';

  @override
  String get fbudStateUnder => 'On track';

  @override
  String fbudSuggestLine(String name, String limit) {
    return '$name: $limit a month';
  }

  @override
  String get fbudSuggestTitle => 'Suggested from your last three months';

  @override
  String fbudSuggestUse(String name) {
    return 'Use for $name';
  }

  @override
  String fbudSummarySpoken(
      String month, String spent, String budgeted, String state) {
    return '$month: spent $spent of $budgeted. $state.';
  }

  @override
  String fbudSummaryTitle(String month) {
    return 'Budget for $month';
  }

  @override
  String get fbudThresholdHelp =>
      'The budget shows a warning once this share of the limit is spent. 1 to 100.';

  @override
  String get fbudThresholdInvalid => 'Enter a whole number from 1 to 100.';

  @override
  String get fbudTitle => 'Budgets';

  @override
  String fbudToastCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count limits copied.',
      one: 'One limit copied.',
    );
    return '$_temp0';
  }

  @override
  String get fbudToastRemoved => 'Limit removed.';

  @override
  String get fbudToastSaved => 'Limit saved.';

  @override
  String get fbudTotalBudgeted => 'Budgeted';

  @override
  String get fbudTotalOver => 'Over by';

  @override
  String get fbudTotalRemaining => 'Remaining';

  @override
  String get fbudTotalSpent => 'Spent';

  @override
  String get fbudUnbudgetedHint =>
      'Spending in categories that have no limit this month.';

  @override
  String get fbudUnbudgetedTitle => 'Spending without a limit';

  @override
  String fbudUnbudgetedTotal(String amount) {
    return 'Spending without a limit: $amount';
  }

  @override
  String get fbudUncategorised => 'No category';

  @override
  String get fbudUnknownCategory => 'Unknown category';

  @override
  String get fbudSavingsAll => 'All savings goals';

  @override
  String get fsavAccountEmpty =>
      'No account holds this currency yet. Add one under Accounts.';

  @override
  String get fsavAccountHelp =>
      'Choose where the money comes from, or goes back to. Without an account only the goal changes.';

  @override
  String fsavAccountOption(String name, String balance) {
    return '$name, $balance';
  }

  @override
  String fsavAccountOptionUnavailable(String name) {
    return '$name, balance unavailable';
  }

  @override
  String get fsavAchievedBadge => 'Marked achieved';

  @override
  String get fsavAdd => 'New goal';

  @override
  String get fsavArchivedBadge => 'Archived';

  @override
  String fsavArchivedNote(String name) {
    return '$name is archived. The record is still saved against it.';
  }

  @override
  String get fsavAuditEmpty => 'Nothing has been corrected or voided.';

  @override
  String get fsavAuditHide => 'Hide corrected and voided records';

  @override
  String fsavAuditReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get fsavAuditReplaced => 'Replaced by a correction';

  @override
  String fsavAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count corrected or voided records',
      one: 'Show 1 corrected or voided record',
      zero: 'Show corrected and voided records',
    );
    return '$_temp0';
  }

  @override
  String get fsavAuditVoided => 'Deleted (voided)';

  @override
  String fsavBelowZero(String account, String balance) {
    return '$account will be below zero: $balance. You can still save.';
  }

  @override
  String get fsavCancel => 'Cancel';

  @override
  String fsavCardActions(String name) {
    return 'Actions for $name';
  }

  @override
  String fsavCardSpoken(String name, int percent, String saved, String target) {
    return '$name: $percent percent, $saved saved of $target';
  }

  @override
  String fsavContribTitleAdd(String name) {
    return 'Add to $name';
  }

  @override
  String get fsavContribTitleEdit => 'Edit record';

  @override
  String fsavContribTitleWithdraw(String name) {
    return 'Take out of $name';
  }

  @override
  String get fsavContribute => 'Contribute';

  @override
  String get fsavCorrectionNote =>
      'Changing the amount, the account or the date saves a correction. The original is kept in history.';

  @override
  String get fsavDateHint => 'No date';

  @override
  String fsavDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String get fsavDeleteBody =>
      'A goal with no records is removed. A goal that has records cannot be deleted; archive it instead.';

  @override
  String get fsavDeleteConfirm => 'Delete goal';

  @override
  String fsavDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get fsavDueToday => 'Due today';

  @override
  String get fsavEmptyBody =>
      'A goal is an amount you are saving toward. Money you put in comes out of an account you choose, so both stay in step.';

  @override
  String get fsavEmptyTitle => 'No savings goals yet';

  @override
  String get fsavFieldAccount => 'Account';

  @override
  String fsavFieldAmount(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get fsavFieldDate => 'Date';

  @override
  String get fsavFieldEmoji => 'Emoji';

  @override
  String get fsavFieldName => 'Goal name';

  @override
  String get fsavFieldNote => 'Note';

  @override
  String fsavFieldTarget(String currency) {
    return 'Target amount ($currency)';
  }

  @override
  String get fsavFilterAchieved => 'Achieved';

  @override
  String get fsavFilterAll => 'All';

  @override
  String get fsavFilterArchived => 'Archived';

  @override
  String get fsavFilterEmpty => 'No goals in this view.';

  @override
  String get fsavFilterLabel => 'Show goals';

  @override
  String get fsavFilterOpen => 'Open';

  @override
  String get fsavFormResize => 'Widen panel';

  @override
  String get fsavFormTitleEdit => 'Edit goal';

  @override
  String get fsavFormTitleNew => 'New goal';

  @override
  String fsavFromAccount(String name) {
    return 'Account: $name';
  }

  @override
  String get fsavHistoryEmpty => 'No records yet.';

  @override
  String get fsavHistoryError => 'The history could not be read.';

  @override
  String fsavHistorySummary(String saved, String target) {
    return 'Saved $saved of $target';
  }

  @override
  String fsavHistoryTitle(String name) {
    return 'History of $name';
  }

  @override
  String get fsavKindContribution => 'Contribution';

  @override
  String get fsavKindWithdrawal => 'Withdrawal';

  @override
  String get fsavLoadError =>
      'The goals could not be read. Nothing is shown rather than a wrong figure.';

  @override
  String get fsavLoadErrorTitle => 'Savings goals could not be loaded';

  @override
  String get fsavMarkAchieved => 'Mark achieved';

  @override
  String get fsavMarkEdited => 'Edited';

  @override
  String get fsavMarkReversal => 'Reversal';

  @override
  String get fsavMarkReversed => 'Reversed';

  @override
  String get fsavMenuArchive => 'Archive';

  @override
  String get fsavMenuDelete => 'Delete goal';

  @override
  String get fsavMenuDeleteRecord => 'Delete';

  @override
  String get fsavMenuEdit => 'Edit';

  @override
  String get fsavMenuHistory => 'History';

  @override
  String get fsavMenuMarkAchieved => 'Mark achieved';

  @override
  String get fsavMenuReopen => 'Reopen';

  @override
  String get fsavMenuReverse => 'Reverse (bounced)';

  @override
  String get fsavMenuUnarchive => 'Unarchive';

  @override
  String get fsavNameNeeded => 'Give the goal a name.';

  @override
  String get fsavNoAccount => 'No account';

  @override
  String get fsavNoAccountRecord => 'No account was changed';

  @override
  String get fsavOptional => 'Optional';

  @override
  String fsavOverWithdraw(String goal) {
    return 'This takes out more than $goal holds. It is recorded, the account gets the full amount back, and the goal shows below zero.';
  }

  @override
  String fsavOverWithdrawnNote(String saved) {
    return 'More was taken out than was saved: $saved.';
  }

  @override
  String fsavOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Overdue by $days days',
      one: 'Overdue by 1 day',
    );
    return '$_temp0';
  }

  @override
  String fsavPercentShort(int percent) {
    return '$percent%';
  }

  @override
  String fsavPreviewAccount(String account, String change, String after) {
    return '$account: $change, balance after $after';
  }

  @override
  String get fsavPreviewEmpty => 'Enter an amount to see what changes.';

  @override
  String fsavPreviewGoal(String goal, String change, String after) {
    return '$goal: $change, saved after $after';
  }

  @override
  String get fsavPreviewNoAccount =>
      'No account is named, so no account changes.';

  @override
  String get fsavPreviewTitle => 'What this changes';

  @override
  String get fsavPreviewUnavailable =>
      'The account balance could not be read, so the effect on it is not shown.';

  @override
  String get fsavReachedNote => 'Target reached.';

  @override
  String fsavRecordActions(String record) {
    return 'Actions for $record';
  }

  @override
  String get fsavRecordHasReversal =>
      'This record has a reversal. Void the reversal first.';

  @override
  String fsavRecordLine(String date, String kind, String amount) {
    return '$date, $kind, $amount';
  }

  @override
  String fsavRemaining(String amount) {
    return '$amount to go';
  }

  @override
  String fsavRequiredMonthly(String amount) {
    return 'Save $amount a month to reach it in time.';
  }

  @override
  String get fsavRestore => 'Restore';

  @override
  String get fsavReverseAlready => 'This record was already reversed.';

  @override
  String fsavReverseBodyContribution(String amount, String goal) {
    return '$amount that went into $goal was returned (the transfer bounced). A linked opposite record is added; both stay in history and the account gets the money back.';
  }

  @override
  String fsavReverseBodyWithdrawal(String amount, String goal) {
    return '$amount that came out of $goal did not arrive (the transfer bounced). A linked opposite record is added; both stay in history.';
  }

  @override
  String get fsavReverseConfirm => 'Reverse';

  @override
  String get fsavReverseOfReversal =>
      'A reversal cannot be reversed. Record a new contribution instead.';

  @override
  String get fsavReverseTitle => 'Reverse this record?';

  @override
  String fsavRingSpoken(int percent) {
    return '$percent percent of the target saved';
  }

  @override
  String get fsavSave => 'Save';

  @override
  String fsavSavedOf(String saved, String target) {
    return '$saved of $target';
  }

  @override
  String fsavTargetDate(String date) {
    return 'Target date $date';
  }

  @override
  String get fsavTitle => 'Savings goals';

  @override
  String get fsavToastAchieved => 'Marked as achieved.';

  @override
  String get fsavToastArchived => 'Goal archived.';

  @override
  String fsavToastBelowZero(String account, String balance) {
    return '$account is now below zero: $balance.';
  }

  @override
  String fsavToastBoth(
      String account, String accountChange, String goal, String goalChange) {
    return 'Saved. $account $accountChange, $goal $goalChange.';
  }

  @override
  String get fsavToastCorrected =>
      'Saved as a correction. The original is kept in history.';

  @override
  String get fsavToastDeleted => 'Goal deleted.';

  @override
  String get fsavToastGoalCreated => 'Goal created.';

  @override
  String fsavToastGoalOnly(String goal, String goalChange) {
    return 'Saved. $goal $goalChange. No account was changed.';
  }

  @override
  String get fsavToastGoalSaved => 'Goal saved.';

  @override
  String get fsavToastNoteSaved => 'Note saved.';

  @override
  String get fsavToastReopened => 'Goal reopened.';

  @override
  String get fsavToastRestored => 'Record restored.';

  @override
  String get fsavToastReversed => 'Reversal recorded.';

  @override
  String get fsavToastUnarchived => 'Goal unarchived.';

  @override
  String get fsavToastVoided => 'Record deleted. It is kept in history.';

  @override
  String get fsavUndoVoidReason => 'Undone';

  @override
  String fsavVoidBody(String amount, String goal) {
    return '$amount for $goal.\n\nDeleting voids the record: it stops counting toward the goal and the account, and stays in history where you can restore it.';
  }

  @override
  String get fsavVoidConfirm => 'Delete';

  @override
  String get fsavVoidReason => 'Reason';

  @override
  String get fsavVoidTitle => 'Delete this record?';

  @override
  String get fsavWithdraw => 'Withdraw';

  @override
  String get fsavWithdrawNothing => 'Nothing is saved yet to take out.';

  @override
  String get fdebtAccountEmpty =>
      'No account holds this currency yet. Add one under Accounts.';

  @override
  String get fdebtAccountHelpIn =>
      'Choose the account the money comes into. Without an account only the debt changes.';

  @override
  String get fdebtAccountHelpOut =>
      'Choose the account the money goes out of. Without an account only the debt changes.';

  @override
  String fdebtAccountOption(String name, String balance) {
    return '$name, $balance';
  }

  @override
  String fdebtAccountOptionUnavailable(String name) {
    return '$name, balance unavailable';
  }

  @override
  String get fdebtAdd => 'New debt';

  @override
  String get fdebtAuditEmpty => 'Nothing has been corrected or voided.';

  @override
  String get fdebtAuditHide => 'Hide corrected and voided payments';

  @override
  String fdebtAuditLine(String date, String amount) {
    return '$date, $amount';
  }

  @override
  String fdebtAuditReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get fdebtAuditReplaced => 'Replaced by a correction';

  @override
  String fdebtAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count corrected or voided payments',
      one: 'Show 1 corrected or voided payment',
      zero: 'Show corrected and voided payments',
    );
    return '$_temp0';
  }

  @override
  String get fdebtAuditVoided => 'Deleted (voided)';

  @override
  String get fdebtBackToDebts => 'All debts';

  @override
  String fdebtBarSpoken(int percent) {
    return '$percent percent paid';
  }

  @override
  String fdebtBelowZero(String account, String balance) {
    return '$account will be below zero: $balance. You can still save.';
  }

  @override
  String get fdebtBorrowedChoice => 'I borrowed';

  @override
  String get fdebtCancel => 'Cancel';

  @override
  String fdebtCardActions(String name) {
    return 'Actions for $name';
  }

  @override
  String fdebtCardSpoken(String name, String original, String left) {
    return '$name: $original, $left left';
  }

  @override
  String get fdebtColAccount => 'Account';

  @override
  String get fdebtColAmount => 'Amount';

  @override
  String get fdebtColDate => 'Date';

  @override
  String get fdebtColLeft => 'Left after';

  @override
  String get fdebtColNote => 'Note';

  @override
  String get fdebtCorrectionNote =>
      'Changing the amount, the account or the date saves a correction. The original is kept in history.';

  @override
  String get fdebtCurrencyLabel => 'Currency';

  @override
  String get fdebtCurrencyLocked =>
      'The currency cannot change once the debt exists.';

  @override
  String fdebtDateLine(String date) {
    return 'Since $date';
  }

  @override
  String get fdebtDeleteBlocked =>
      'A debt with payments cannot be deleted. Mark it settled instead.';

  @override
  String get fdebtDeleteBody =>
      'A debt with no payments is removed. One that has payments cannot be deleted; mark it settled instead.';

  @override
  String get fdebtDeleteConfirm => 'Delete debt';

  @override
  String fdebtDeleteTitle(String person) {
    return 'Delete the debt with $person?';
  }

  @override
  String get fdebtDirectionBorrowed => 'Money you borrowed';

  @override
  String get fdebtDirectionLent => 'Money you lent';

  @override
  String get fdebtDirectionLocked =>
      'The direction cannot change once the debt exists.';

  @override
  String get fdebtEmptyBorrowed =>
      'Nothing borrowed. Add a debt when you borrow money.';

  @override
  String get fdebtEmptyHint =>
      'No debts yet. Add one when you lend or borrow money; payments then bring what is left down.';

  @override
  String get fdebtEmptyLent =>
      'Nothing lent out. Add a debt when you lend money.';

  @override
  String get fdebtFieldAccountIn => 'Paid into account';

  @override
  String get fdebtFieldAccountOut => 'Paid from account';

  @override
  String fdebtFieldAmount(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get fdebtFieldDate => 'Date';

  @override
  String get fdebtFieldDescription => 'What it was for';

  @override
  String get fdebtFieldDirection => 'Direction';

  @override
  String get fdebtFieldNote => 'Note';

  @override
  String get fdebtFieldPersonBorrowed => 'Borrowed from';

  @override
  String get fdebtFieldPersonLent => 'Lent to';

  @override
  String fdebtFieldRepayAmount(String currency) {
    return 'Payment ($currency)';
  }

  @override
  String get fdebtFigureLeft => 'Left';

  @override
  String get fdebtFigureOriginal => 'Original';

  @override
  String get fdebtFigurePaid => 'Paid';

  @override
  String get fdebtFilterAll => 'All';

  @override
  String get fdebtFilterLabel => 'Show debts';

  @override
  String get fdebtFilterOpen => 'Open';

  @override
  String get fdebtFilterSettled => 'Settled';

  @override
  String get fdebtFormResize => 'Widen panel';

  @override
  String get fdebtFormTitleEdit => 'Edit debt';

  @override
  String get fdebtFormTitleNew => 'New debt';

  @override
  String get fdebtGoneBody => 'It may have been deleted on another device.';

  @override
  String get fdebtGoneTitle => 'This debt no longer exists';

  @override
  String get fdebtGroupBorrowed => 'Money you borrowed';

  @override
  String get fdebtGroupLent => 'Money you lent';

  @override
  String get fdebtLeft => 'left';

  @override
  String fdebtLeftAfter(String amount) {
    return '$amount left after this';
  }

  @override
  String get fdebtLentChoice => 'I lent';

  @override
  String get fdebtLoadError =>
      'The debts could not be read. Nothing is shown rather than a wrong figure.';

  @override
  String get fdebtLoadErrorTitle => 'Debts could not be loaded';

  @override
  String get fdebtMarkEdited => 'Edited';

  @override
  String get fdebtMarkReversal => 'Reversal';

  @override
  String get fdebtMarkReversed => 'Reversed';

  @override
  String get fdebtMenuDelete => 'Delete debt';

  @override
  String get fdebtMenuDeletePayment => 'Delete';

  @override
  String get fdebtMenuEdit => 'Edit';

  @override
  String get fdebtMenuEditPayment => 'Edit';

  @override
  String get fdebtMenuReminder => 'Copy reminder note';

  @override
  String get fdebtMenuReopen => 'Reopen';

  @override
  String get fdebtMenuReverse => 'Reverse (bounced)';

  @override
  String get fdebtMenuSettle => 'Mark settled';

  @override
  String get fdebtNoAccount => 'No account';

  @override
  String get fdebtNoAccountRecord => 'No account was changed';

  @override
  String get fdebtNoMoney =>
      'Adding a debt does not move any account. Only a payment can.';

  @override
  String get fdebtNoPerson => 'No name';

  @override
  String get fdebtNoneShownBorrowed => 'No borrowed debts match this view.';

  @override
  String get fdebtNoneShownLent => 'No lent debts match this view.';

  @override
  String fdebtOfOriginal(String amount) {
    return 'of $amount';
  }

  @override
  String get fdebtOpen => 'Open';

  @override
  String get fdebtOptional => 'Optional';

  @override
  String get fdebtOriginalBelowPaid =>
      'The amount cannot be lower than what has already been paid.';

  @override
  String fdebtOverpaidNote(String amount) {
    return 'Overpaid by $amount.';
  }

  @override
  String get fdebtOverpayAllow => 'Record it anyway as an overpayment';

  @override
  String fdebtOverpayBlocked(String extra, String left) {
    return 'This is $extra more than the $left that is left. Lower the amount, or record it as an overpayment.';
  }

  @override
  String fdebtPaidLine(int percent, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments',
      one: '1 payment',
      zero: 'no payments',
    );
    return '$percent percent paid, $_temp0';
  }

  @override
  String fdebtPaymentSpoken(String date, String amount, String left) {
    return '$date: $amount, $left left after';
  }

  @override
  String fdebtPreviewAccount(String account, String change, String after) {
    return '$account: $change, balance after $after';
  }

  @override
  String get fdebtPreviewEmpty => 'Enter an amount to see what changes.';

  @override
  String get fdebtPreviewNoAccount =>
      'No account is named, so no account changes.';

  @override
  String fdebtPreviewRemaining(String person, String before, String after) {
    return '$person: $before left now, $after left after this payment';
  }

  @override
  String get fdebtPreviewTitle => 'What this changes';

  @override
  String get fdebtPreviewUnavailable =>
      'The balances could not be read, so the effect of this payment is not shown.';

  @override
  String fdebtRecordActions(String record) {
    return 'Actions for $record';
  }

  @override
  String get fdebtRecordHasReversal =>
      'This payment has a reversal. Void the reversal first.';

  @override
  String get fdebtRecordPayment => 'Record payment';

  @override
  String get fdebtReminderHint =>
      'A reminder is a note kept on this device. Nothing is sent to anyone.';

  @override
  String fdebtReminderText(String person, String amount, String date) {
    return 'Reminder for $person: $amount is still owed from $date.';
  }

  @override
  String get fdebtRepayTitleEdit => 'Edit payment';

  @override
  String get fdebtRepayTitleNew => 'Record payment';

  @override
  String get fdebtRepaymentsEmpty => 'No payments yet.';

  @override
  String get fdebtRepaymentsError => 'The payments could not be read.';

  @override
  String get fdebtRepaymentsTitle => 'Payments';

  @override
  String get fdebtRestore => 'Restore';

  @override
  String get fdebtReverseAlready => 'This payment was already reversed.';

  @override
  String fdebtReverseBody(String amount) {
    return '$amount was paid and did not arrive (the payment bounced). A linked opposite record is added; both stay in history and the debt grows back.';
  }

  @override
  String get fdebtReverseConfirm => 'Reverse';

  @override
  String get fdebtReverseOfReversal =>
      'A reversal cannot be reversed. Record a new payment instead.';

  @override
  String get fdebtReverseTitle => 'Reverse this payment?';

  @override
  String get fdebtSave => 'Save';

  @override
  String fdebtSettleBody(String left) {
    return '$left is still owed. Marking it settled stops counting it as owed. The payments stay in history.';
  }

  @override
  String get fdebtSettleConfirm => 'Mark settled';

  @override
  String get fdebtSettleTitle => 'Mark this debt settled?';

  @override
  String get fdebtSettled => 'Settled';

  @override
  String fdebtSettledForgiven(String left) {
    return 'Marked settled with $left left';
  }

  @override
  String get fdebtSortLabel => 'Sort by';

  @override
  String get fdebtSortLargest => 'Most left';

  @override
  String get fdebtSortNewest => 'Newest';

  @override
  String get fdebtSortOldest => 'Oldest';

  @override
  String get fdebtTitle => 'Debts';

  @override
  String fdebtToastBelowZero(String account, String balance) {
    return '$account is now below zero: $balance.';
  }

  @override
  String get fdebtToastCorrected =>
      'Saved as a correction. The original is kept in history.';

  @override
  String get fdebtToastCreated => 'Debt added.';

  @override
  String get fdebtToastDeleted => 'Debt deleted.';

  @override
  String get fdebtToastNoteSaved => 'Note saved.';

  @override
  String fdebtToastPaid(String amount, String account, String change) {
    return 'Payment of $amount saved. $account $change.';
  }

  @override
  String fdebtToastPaidNoAccount(String amount) {
    return 'Payment of $amount saved. No account was changed.';
  }

  @override
  String get fdebtToastReminderCopied => 'Reminder note copied.';

  @override
  String get fdebtToastReopened => 'Debt reopened.';

  @override
  String get fdebtToastRestored => 'Payment restored.';

  @override
  String get fdebtToastReversed => 'Reversal recorded.';

  @override
  String get fdebtToastSaved => 'Debt saved.';

  @override
  String get fdebtToastSettled => 'Marked settled.';

  @override
  String get fdebtToastVoided => 'Payment deleted. It is kept in history.';

  @override
  String get fdebtTotalNet => 'Net position';

  @override
  String get fdebtTotalOwedToYou => 'Owed to you';

  @override
  String get fdebtTotalYouOwe => 'You owe';

  @override
  String fdebtTotalsSpoken(String owed, String owe, String net) {
    return 'Owed to you $owed. You owe $owe. Net $net.';
  }

  @override
  String get fdebtUndoVoidReason => 'Undone';

  @override
  String fdebtVoidBody(String amount) {
    return '$amount.\n\nDeleting voids the payment: it stops counting, what is left is worked out again from the other payments, and it stays in history where you can restore it.';
  }

  @override
  String get fdebtVoidConfirm => 'Delete';

  @override
  String get fdebtVoidReason => 'Reason';

  @override
  String get fdebtVoidTitle => 'Delete this payment?';

  @override
  String get frcptAdd => 'Add receipt';

  @override
  String get frcptAddPickTitle => 'Choose a photo or PDF';

  @override
  String get frcptAllCategories => 'All categories';

  @override
  String get frcptCancel => 'Cancel';

  @override
  String get frcptChooseError => 'The transactions could not be read.';

  @override
  String get frcptChooseNoMatch => 'No transaction matches that search.';

  @override
  String get frcptChooseNone =>
      'There are no transactions to attach a receipt to yet.';

  @override
  String frcptChooseOption(String title, String date, String amount) {
    return '$title, $date, $amount';
  }

  @override
  String get frcptChooseSearch => 'Search transactions';

  @override
  String get frcptChooseTitle => 'Attach to which transaction?';

  @override
  String get frcptDamaged => 'File damaged';

  @override
  String get frcptDamagedHelp =>
      'The stored file is not the one that was added.';

  @override
  String get frcptEmptyBody =>
      'Photos and PDFs you attach to a transaction are kept here, on this device. Add one, or attach one while you record a transaction.';

  @override
  String get frcptEmptyTitle => 'No receipts stored';

  @override
  String get frcptExport => 'Export all receipts';

  @override
  String frcptExportFileName(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat('yyyy-MM-dd', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'receipts-$dateString.zip';
  }

  @override
  String get frcptExportNone => 'There are no receipt files to export.';

  @override
  String get frcptExportTooBig =>
      'The receipts are too large to export in one file. Remove some, or export a smaller set.';

  @override
  String get frcptExporting => 'Exporting...';

  @override
  String get frcptExportingReason => 'An export is already being prepared.';

  @override
  String frcptFileLine(String size) {
    return 'File: $size';
  }

  @override
  String get frcptFilterCategory => 'Category';

  @override
  String get frcptFilterClear => 'Clear filters';

  @override
  String get frcptFilterFrom => 'From date';

  @override
  String get frcptFilterTo => 'To date';

  @override
  String get frcptLoadError => 'The receipts could not be read.';

  @override
  String get frcptLoadErrorTitle => 'Receipts could not be loaded';

  @override
  String get frcptMenuOpen => 'View full size';

  @override
  String get frcptMissing => 'File missing';

  @override
  String get frcptMissingHelp =>
      'The receipt is recorded but its file is not on this device.';

  @override
  String get frcptNoMatchBody => 'No receipt matches the search and filters.';

  @override
  String get frcptNoMatchTitle => 'No matching receipts';

  @override
  String get frcptNoPreview => 'No preview';

  @override
  String frcptOpen(String receipt) {
    return 'Open full size: $receipt';
  }

  @override
  String get frcptPanelResize => 'Widen panel';

  @override
  String get frcptPdf => 'PDF';

  @override
  String get frcptRemove => 'Remove';

  @override
  String frcptRemoveBody(String transaction) {
    return 'The receipt is removed from $transaction. The transaction is not changed.';
  }

  @override
  String get frcptRemoveConfirm => 'Remove receipt';

  @override
  String get frcptRemoveTitle => 'Remove this receipt?';

  @override
  String get frcptRepair => 'Repair';

  @override
  String get frcptRepairFailed =>
      'The file was added, but it still does not match.';

  @override
  String get frcptRepairPickTitle => 'Choose the original receipt file';

  @override
  String get frcptRepairWrongFile =>
      'That is not the same file. Choose the original photo or PDF.';

  @override
  String get frcptSaveCopy => 'Save a copy';

  @override
  String get frcptSearch => 'Search receipts';

  @override
  String get frcptSearchClear => 'Clear search';

  @override
  String frcptSizeBytes(String value) {
    return '$value bytes';
  }

  @override
  String frcptSizeGb(String value) {
    return '$value GB';
  }

  @override
  String frcptSizeKb(String value) {
    return '$value KB';
  }

  @override
  String frcptSizeMb(String value) {
    return '$value MB';
  }

  @override
  String frcptStorage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receipt files using $size',
      one: '1 receipt file using $size',
      zero: 'No receipt files',
    );
    return '$_temp0';
  }

  @override
  String get frcptStorageError => 'The storage used could not be read.';

  @override
  String frcptTileActions(String title) {
    return 'Actions for $title';
  }

  @override
  String get frcptTileError => 'Could not be read';

  @override
  String frcptTileSpoken(String title, String date, String amount) {
    return '$title, $date, $amount';
  }

  @override
  String get frcptTitle => 'Receipts';

  @override
  String get frcptToastAdded => 'Receipt added.';

  @override
  String get frcptToastCopied => 'Copy saved.';

  @override
  String frcptToastExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exported $count receipts.',
      one: 'Exported 1 receipt.',
    );
    return '$_temp0';
  }

  @override
  String frcptToastExportedSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receipts',
      one: '1 receipt',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other:
          '$skipped could not be included because their files are missing or damaged.',
      one: '1 could not be included because its file is missing or damaged.',
    );
    return 'Exported $_temp0. $_temp1';
  }

  @override
  String get frcptToastRemoved => 'Receipt removed.';

  @override
  String get frcptToastRepaired => 'The file is back.';

  @override
  String get frcptTooLarge =>
      'That file is larger than 10 MB. Choose a smaller photo or PDF.';

  @override
  String get frcptTransactionChanged =>
      'That transaction was corrected or deleted. Choose its current version.';

  @override
  String frcptViewerCounter(int index, int total, String date) {
    return '$index of $total, $date';
  }

  @override
  String frcptViewerImage(String title) {
    return 'Receipt for $title';
  }

  @override
  String get frcptViewerNext => 'Next receipt';

  @override
  String get frcptViewerNoPreview =>
      'This file cannot be shown here. Save a copy to open it in another app.';

  @override
  String get frcptViewerPrevious => 'Previous receipt';

  @override
  String frcptViewerTitle(String title) {
    return 'Receipt: $title';
  }

  @override
  String get frcptWrongType =>
      'Choose a photo (JPEG, PNG, WebP, HEIC) or a PDF.';

  @override
  String get fdashAddTransaction => 'Add transaction';

  @override
  String get fdashAllAccounts => 'All accounts';

  @override
  String fdashBarsSpoken(String income, String expense) {
    return 'Income $income, spending $expense';
  }

  @override
  String get fdashBudgetsClear => 'No budget needs attention.';

  @override
  String fdashBudgetsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more',
      one: 'and 1 more',
    );
    return '$_temp0';
  }

  @override
  String get fdashBudgetsNone =>
      'No budgets for this month. Set limits to see how you are doing.';

  @override
  String fdashBudgetsOverall(String state, String spent, String budgeted) {
    return '$state: spent $spent of $budgeted';
  }

  @override
  String get fdashBudgetsTitle => 'Budgets';

  @override
  String get fdashBudgetsUnavailable => 'Budget status is unavailable.';

  @override
  String fdashChangeLess(int percent) {
    return 'Spending is down $percent% on last month.';
  }

  @override
  String fdashChangeMore(int percent) {
    return 'Spending is up $percent% on last month.';
  }

  @override
  String get fdashChangeNone => 'No spending last month to compare with.';

  @override
  String get fdashChangeSame => 'Spending is the same as last month.';

  @override
  String get fdashCurrencyLabel => 'Currency';

  @override
  String get fdashDebtsNone => 'No open debts in this currency.';

  @override
  String fdashDebtsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open debts',
      one: '1 open debt',
    );
    return '$_temp0';
  }

  @override
  String get fdashDebtsTitle => 'Debts';

  @override
  String get fdashDebtsUnavailable => 'Debts are unavailable.';

  @override
  String fdashDismissAlert(String name) {
    return 'Dismiss the alert for $name';
  }

  @override
  String fdashDonutSpoken(String list) {
    return 'Spending by category: $list.';
  }

  @override
  String get fdashExpense => 'Spent';

  @override
  String fdashGoalAmounts(String saved, String target) {
    return '$saved of $target';
  }

  @override
  String fdashGoalBarSpoken(String name, int percent) {
    return '$name: $percent percent saved';
  }

  @override
  String fdashGoalLine(String name, int percent) {
    return '$name, $percent percent';
  }

  @override
  String get fdashGoalsNone => 'No open savings goals.';

  @override
  String get fdashGoalsTitle => 'Savings goals';

  @override
  String get fdashGoalsUnavailable => 'Savings goals are unavailable.';

  @override
  String get fdashIncome => 'Income';

  @override
  String fdashMonthEmpty(String month) {
    return 'No records in $month.';
  }

  @override
  String fdashMonthTitle(String month) {
    return '$month summary';
  }

  @override
  String get fdashMonthUnavailable =>
      'The totals for this month are unavailable.';

  @override
  String fdashMoreGoals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more goals',
      one: 'and 1 more goal',
    );
    return '$_temp0';
  }

  @override
  String get fdashNet => 'Net';

  @override
  String get fdashOther => 'Other';

  @override
  String get fdashOwedToYou => 'Owed to you';

  @override
  String fdashPercent(int percent) {
    return '$percent%';
  }

  @override
  String fdashRate(int percent) {
    return 'You saved $percent% of income.';
  }

  @override
  String get fdashRateNone =>
      'No income this month, so there is no savings rate.';

  @override
  String get fdashRecentNone => 'No transactions yet.';

  @override
  String get fdashRecentTitle => 'Recent transactions';

  @override
  String get fdashRecentUnavailable => 'Recent transactions are unavailable.';

  @override
  String fdashSliceSpoken(String name, int percent) {
    return '$name $percent percent';
  }

  @override
  String get fdashSpendingNone => 'No spending this month.';

  @override
  String get fdashSpendingTitle => 'Spending by category';

  @override
  String get fdashSpendingUnavailable => 'Spending by category is unavailable.';

  @override
  String get fdashUncategorised => 'No category';

  @override
  String get fdashUnknownCategory => 'Unknown category';

  @override
  String get fdashViewBudgets => 'View budgets';

  @override
  String get fdashViewDebts => 'View debts';

  @override
  String get fdashViewGoals => 'View goals';

  @override
  String get fdashViewTransactions => 'All transactions';

  @override
  String get fdashYouOwe => 'You owe';

  @override
  String get shubSearchLabel => 'Search settings';

  @override
  String get shubSearchHint => 'Search settings';

  @override
  String get shubSearchClear => 'Clear search';

  @override
  String shubNoMatchTitle(String query) {
    return 'No setting matches \"$query\"';
  }

  @override
  String get shubNoMatchBody =>
      'Try a shorter word, such as theme, backup or reminder.';

  @override
  String get shubNoMatchClear => 'Show all settings';

  @override
  String get shubAppearanceRowTitle => 'Theme, accent and text size';

  @override
  String get shubKeywordsAppearance =>
      'appearance theme dark light mode colour color accent text size font density display';

  @override
  String get shubKeywordsNotifications =>
      'notifications alerts reminders quiet hours permission';

  @override
  String get shubKeywordsEnergy => 'energy zones focus time of day planner';

  @override
  String get shubKeywordsSync => 'sync devices pair phone computer';

  @override
  String get shubKeywordsData => 'data backup restore import export file';

  @override
  String get shubMoreTitle => 'More settings';

  @override
  String shubMoreBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more settings, such as export and database health',
      one: '1 more setting, such as export and database health',
    );
    return '$_temp0';
  }

  @override
  String get shubMoreBodyOpen => 'Shown below. Tap again to hide them.';

  @override
  String get appearTitle => 'Appearance';

  @override
  String get appearBack => 'Back to Settings';

  @override
  String get appearIntro =>
      'These choices apply to this device only. A change shows at once.';

  @override
  String get appearLoading => 'Loading your appearance settings';

  @override
  String get appearLoadFailedTitle => 'Your saved appearance could not be read';

  @override
  String get appearLoadFailedBody =>
      'TaskFlow is using the defaults for now. Your other data is not affected.';

  @override
  String get appearRetry => 'Try again';

  @override
  String get appearThemeTitle => 'Theme';

  @override
  String get appearThemeBody => 'Light, dark, or follow this device.';

  @override
  String get appearThemeLabel => 'Theme';

  @override
  String get appearThemeLight => 'Light';

  @override
  String get appearThemeDark => 'Dark';

  @override
  String get appearThemeSystem => 'System';

  @override
  String get appearDensityTitle => 'Density';

  @override
  String get appearDensityBody =>
      'Row and control spacing on a computer. Phones keep full-size touch targets. A task list you set up yourself keeps its own density.';

  @override
  String get appearDensityLabel => 'Density';

  @override
  String get appearDensityComfortable => 'Comfortable';

  @override
  String get appearDensityCompact => 'Compact';

  @override
  String get appearTextTitle => 'Text size';

  @override
  String get appearTextBody =>
      'A multiplier on the text size your device already uses.';

  @override
  String get appearTextLabel => 'Text size';

  @override
  String appearTextPercent(int percent) {
    return '$percent%';
  }

  @override
  String get appearAccentTitle => 'Accent colour';

  @override
  String get appearAccentBody =>
      'Used for buttons, highlights and progress. We adjust it where needed so text stays readable.';

  @override
  String get appearAccentTeal => 'Teal';

  @override
  String get appearAccentCopper => 'Copper';

  @override
  String get appearAccentNavy => 'Navy';

  @override
  String get appearAccentBlue => 'Blue';

  @override
  String get appearAccentGreen => 'Green';

  @override
  String get appearAccentPurple => 'Purple';

  @override
  String get appearAccentSlate => 'Slate';

  @override
  String appearAccentSelected(String name) {
    return '$name, selected';
  }

  @override
  String get appearAccentCustomLabel => 'Custom colour (hex)';

  @override
  String get appearAccentCustomHint => '#B8735A';

  @override
  String get appearAccentInvalid => 'Use six hex digits, such as #B8735A.';

  @override
  String appearAccentAdjusted(String hex) {
    return 'Adjusted to $hex so text on it stays readable.';
  }

  @override
  String get appearPreviewTitle => 'Preview';

  @override
  String get appearPreviewSemantic =>
      'Preview of the current theme, text size and accent colour';

  @override
  String get appearPreviewHeading => 'My tasks';

  @override
  String get appearPreviewTask => 'Plan the week';

  @override
  String get appearPreviewPrimary => 'Primary';

  @override
  String get appearPreviewSecondary => 'Secondary';

  @override
  String get appearReset => 'Reset to defaults';

  @override
  String get appearResetDone => 'Appearance is back to the defaults.';

  @override
  String appearSummary(String theme, String density, int percent) {
    return 'Theme: $theme. Density: $density. Text: $percent%.';
  }

  @override
  String get appearPaletteTitle => 'Colour theme';

  @override
  String get appearPaletteBody =>
      'Colours and fonts for the whole app. Light or dark and the accent colour apply on top.';

  @override
  String get appearPaletteLabel => 'Colour theme';

  @override
  String get appearPaletteGroupRecommended => 'Recommended';

  @override
  String get appearPaletteGroupCalm => 'Calm';

  @override
  String get appearPaletteGroupWarm => 'Warm';

  @override
  String get appearPaletteGroupMinimal => 'Minimal';

  @override
  String get appearPaletteGroupBold => 'Bold';

  @override
  String get appearPaletteGroupPrevious => 'Previous looks';

  @override
  String get appearPaletteGroveLine =>
      'Evergreen on warm paper, with one tangerine signal.';

  @override
  String get appearPaletteTidewaterLine =>
      'Calm teal on mint, the look built so far.';

  @override
  String get appearPaletteClassicLine => 'The first navy and copper look.';

  @override
  String get appearPaletteAlpineLedgerLine =>
      'Cool slate and glacier blue, with a saffron mark for today.';

  @override
  String get appearPaletteVelvetGraphiteLine =>
      'Graphite and plum-grey, soft and premium, with a coral touch.';

  @override
  String get appearPaletteEmberMossLine =>
      'Moss green on warm stone, with one copper ember.';

  @override
  String get appearPaletteKilnLine =>
      'Terracotta clay on sand, with sage for what is done.';

  @override
  String get appearPaletteEtchLine =>
      'Warm graphite and ink, with a single ember accent.';

  @override
  String get appearPaletteHeroLine =>
      'Command-deck navy and royal blue, with one cyan reactor signal.';

  @override
  String appearPaletteRowLabel(String name, String character) {
    return '$name. $character';
  }

  @override
  String get appearPaletteInUse => 'In use';

  @override
  String get appearPaletteSampleTitle => 'Today';

  @override
  String get appearAccentThemeDefault => 'Theme default';

  @override
  String get kbdTitle => 'Keyboard shortcuts';

  @override
  String get kbdRowTitle => 'Keyboard shortcuts';

  @override
  String get kbdRowBody => 'Every key combination, searchable.';

  @override
  String get kbdKeywords => 'keyboard shortcuts keys hotkeys keybindings';

  @override
  String get kbdSearchHint => 'Search shortcuts';

  @override
  String get kbdSearchLabel => 'Search shortcuts';

  @override
  String get kbdSearchClear => 'Clear search';

  @override
  String get kbdClose => 'Close';

  @override
  String get kbdHardwareNote =>
      'Shortcuts need a keyboard connected to this device.';

  @override
  String kbdNoMatchTitle(String query) {
    return 'No shortcut matches \"$query\"';
  }

  @override
  String get kbdNoMatchBody =>
      'Try a key name or an action, such as undo or search.';

  @override
  String get kbdGroupGlobal => 'Everywhere';

  @override
  String get kbdGroupList => 'Lists and details';

  @override
  String get kbdGroupEditor => 'Forms and editors';

  @override
  String get kbdGroupTimer => 'Timer';

  @override
  String get kbdKeyCtrl => 'Ctrl';

  @override
  String get kbdKeyCmd => 'Cmd';

  @override
  String get kbdKeyShift => 'Shift';

  @override
  String get kbdKeyAlt => 'Alt';

  @override
  String get kbdKeyEnter => 'Enter';

  @override
  String get kbdKeyEsc => 'Esc';

  @override
  String get kbdKeyDelete => 'Delete';

  @override
  String get kbdKeyBackspace => 'Backspace';

  @override
  String get kbdKeyHome => 'Home';

  @override
  String get kbdKeyEnd => 'End';

  @override
  String get kbdKeySpace => 'Space';

  @override
  String kbdRowSemantic(String action, String keys) {
    return '$action: $keys';
  }

  @override
  String get kbdDescPalette => 'Open search and commands';

  @override
  String get kbdDescCapture => 'Quick capture a task';

  @override
  String get kbdDescUndo => 'Undo the last action';

  @override
  String get kbdDescShortcutsHelp => 'Show this list';

  @override
  String get kbdDescEscape =>
      'Close the open panel, dialog or editor, or clear the selection';

  @override
  String get kbdDescListNext => 'Move to the next row';

  @override
  String get kbdDescListPrevious => 'Move to the previous row';

  @override
  String get kbdDescListExtend => 'Extend the selection while moving';

  @override
  String get kbdDescListFirst => 'Jump to the first row';

  @override
  String get kbdDescListLast => 'Jump to the last row';

  @override
  String get kbdDescListToggle => 'Select or deselect the row';

  @override
  String get kbdDescListSelectAll => 'Select every row';

  @override
  String get kbdDescListReorder => 'Move the row up or down';

  @override
  String get kbdDescListDelete => 'Delete the row or the selection';

  @override
  String get kbdDescDetailEdit => 'Edit the open task';

  @override
  String get kbdDescDetailComplete => 'Complete or reopen the open task';

  @override
  String get kbdDescDetailResize =>
      'Resize the task panel, once its edge has focus';

  @override
  String get kbdDescReceiptStep => 'Show the previous or next receipt';

  @override
  String get kbdDescGanttBar =>
      'On a timeline bar: Alt and Left or Right move its first day, Shift and Left or Right its last day (Left or Right alone moves the whole bar)';

  @override
  String get kbdDescWhiteboardUndo => 'Whiteboard: undo';

  @override
  String get kbdDescWhiteboardRedo => 'Whiteboard: redo';

  @override
  String get kbdDescWhiteboardDuplicate =>
      'Whiteboard: duplicate the selection';

  @override
  String get kbdDescFormSave => 'Save the form';

  @override
  String get kbdDescNoteLink => 'Add a link in the note';

  @override
  String get kbdDescNoteSave => 'Save a version of the note';

  @override
  String get kbdDescKeypadDigits => 'Type digits on the amount keypad';

  @override
  String get kbdDescKeypadDecimal => 'Type the decimal point';

  @override
  String get kbdDescKeypadBackspace => 'Remove the last digit';

  @override
  String get kbdDescKeypadClear => 'Clear the amount';

  @override
  String get kbdDescPaletteMove => 'Search: move through the results';

  @override
  String get kbdDescPaletteFilter => 'Search: switch the kind of result';

  @override
  String get kbdDescPaletteOpen => 'Search: open the selected result';

  @override
  String get kbdDescPaletteComplete => 'Search: complete the selected task';

  @override
  String get kbdDescInboxToday => 'Inbox: due today';

  @override
  String get kbdDescInboxTomorrow => 'Inbox: due tomorrow';

  @override
  String get kbdDescInboxDate => 'Inbox: pick a due date';

  @override
  String get kbdDescInboxProject => 'Inbox: pick a project';

  @override
  String get kbdDescInboxPriority =>
      'Inbox: set the priority, from 1 (highest) to 5';

  @override
  String get kbdDescInboxSomeday => 'Inbox: move to Someday';

  @override
  String get kbdDescInboxComplete => 'Inbox: complete';

  @override
  String get kbdDescInboxOpen => 'Inbox: open the task';

  @override
  String get kbdDescInboxSort => 'Inbox: open the sort panel for the row';

  @override
  String get kbdDescRitualStep => 'Daily ritual: previous or next step';

  @override
  String get helpTitle => 'Help';

  @override
  String get helpRowTitle => 'Help topics';

  @override
  String get helpRowBody => 'How each part of TaskFlow works.';

  @override
  String get helpKeywords => 'help guide how to topics manual faq';

  @override
  String get helpBack => 'Back to Settings';

  @override
  String get helpBackToTopics => 'All topics';

  @override
  String get helpSearchHint => 'Search help';

  @override
  String get helpSearchLabel => 'Search help';

  @override
  String get helpSearchClear => 'Clear search';

  @override
  String helpNoMatchTitle(String query) {
    return 'No help topic matches \"$query\"';
  }

  @override
  String get helpNoMatchBody =>
      'Try one word, such as backup, reminder or habit.';

  @override
  String get helpNoMatchClear => 'Show all topics';

  @override
  String get helpListLabel => 'Help topics';

  @override
  String helpOpenScreen(String screen) {
    return 'Open $screen';
  }

  @override
  String helpVersionLine(String version, String build) {
    return 'Version $version, build $build';
  }

  @override
  String get helpVersionUnavailable => 'Version information is not available.';

  @override
  String get helpShortcutsTitle => 'Keyboard shortcuts';

  @override
  String get helpShortcutsBody =>
      'Every key combination the app understands, grouped by where it works.';

  @override
  String get helpShortcutsOpen => 'Show the shortcuts';

  @override
  String get helpGroupStart => 'Getting started';

  @override
  String get helpGroupTasks => 'Tasks and planning';

  @override
  String get helpGroupLife => 'Habits, goals and wellbeing';

  @override
  String get helpGroupNotes => 'Notes';

  @override
  String get helpGroupMoney => 'Money';

  @override
  String get helpGroupData => 'Your data and settings';

  @override
  String get helpTopicLocalTitle => 'Where your data lives';

  @override
  String get helpTopicLocalBody =>
      'Everything you enter is stored in a database on this device. TaskFlow works without an internet connection, and nothing is sent anywhere unless you turn on sync yourself. Back it up from Settings so a lost device does not mean lost work.';

  @override
  String get helpTopicTodayTitle => 'Today';

  @override
  String get helpTopicTodayBody =>
      'Today gathers what is due now, what is overdue and what you planned for the day. Complete a task from the checkbox, open it to see its details, and let the list shrink as the day goes.';

  @override
  String get helpTopicCaptureTitle => 'Quick capture';

  @override
  String get helpTopicCaptureBody =>
      'Press Ctrl+N, or use the New button, to add a task in a few seconds. Type the title and, if you like, words such as a date or a priority; the chips under the field show what was understood. New tasks without a project land in the Inbox.';

  @override
  String get helpTopicSearchTitle => 'Search and commands';

  @override
  String get helpTopicSearchBody =>
      'Press Ctrl+K to search tasks, notes and projects and to run commands such as switching the theme or opening a screen. On a phone, use the search button in the bar at the bottom.';

  @override
  String get helpTopicTasksTitle => 'Tasks: list, board and table';

  @override
  String get helpTopicTasksBody =>
      'Tasks can be shown as a list, a board with columns by status, or a table you can edit in place. Filters, sorting and grouping are remembered for next time. Select several rows to change them together, and use Undo if you change your mind.';

  @override
  String get helpTopicProjectsTitle => 'Projects, areas and tags';

  @override
  String get helpTopicProjectsBody =>
      'Projects group tasks that belong to one outcome; areas group projects by part of your life; tags cut across both. Open a project to see its tasks and progress, and manage tags from the Tags page.';

  @override
  String get helpTopicRepeatTitle => 'Repeating tasks and reminders';

  @override
  String get helpTopicRepeatBody =>
      'Give a task a repeat rule and each occurrence appears when it is due; stopping the rule keeps the task you already have. Reminders fire at the time you set, with quiet hours and a default offset in the notification settings.';

  @override
  String get helpTopicCalendarTitle => 'Calendar and daily plan';

  @override
  String get helpTopicCalendarBody =>
      'The calendar shows your tasks by week or month. The daily plan lays a day out in time blocks, and energy zones tell the planner when you do your best focused work.';

  @override
  String get helpTopicFocusTitle => 'Focus timer';

  @override
  String get helpTopicFocusBody =>
      'Start a focus session on a task, work through the phase, and take the break. Sessions are saved to the focus history, and a small timer stays visible while you move around the app.';

  @override
  String get helpTopicHabitsTitle => 'Habits and routine';

  @override
  String get helpTopicHabitsBody =>
      'Track habits with streaks and challenges, and walk through a daily routine in order. Check a habit off each day it is done; a skipped day is recorded as a skip, not as a failure.';

  @override
  String get helpTopicWellnessTitle => 'Wellness';

  @override
  String get helpTopicWellnessBody =>
      'Log your mood, sleep, gratitude, water and steps, and read the weekly report that puts them side by side. Entries stay on your device like everything else.';

  @override
  String get helpTopicGoalsTitle => 'Goals and milestones';

  @override
  String get helpTopicGoalsBody =>
      'Goals hold key results you can measure; milestones mark the dates that matter on the way. The weekly review helps you look back at the week and choose what comes next.';

  @override
  String get helpTopicNotesTitle => 'Notes and reading list';

  @override
  String get helpTopicNotesBody =>
      'Notes can link to tasks and to each other, and keep earlier versions you can restore. The reading list keeps articles and books you want to get to.';

  @override
  String get helpTopicFinanceTitle => 'Finance';

  @override
  String get helpTopicFinanceBody =>
      'Record accounts, transactions and transfers, set budgets, save toward goals and track debts. A recorded amount is never edited silently: you correct it, reverse it or void it, and the history shows what happened.';

  @override
  String get helpTopicBackupTitle => 'Backups and moving your data';

  @override
  String get helpTopicBackupBody =>
      'Back up now, turn on automatic backups, export a copy to a place you choose, and restore from a backup after checking what it contains. Restoring makes a safety copy of your current data first.';

  @override
  String get helpTopicSyncTitle => 'Syncing devices';

  @override
  String get helpTopicSyncBody =>
      'Pair this device with another one to keep the same data on both. Pairing and the state of each device are on the Sync page.';

  @override
  String get helpTopicAppearanceTitle => 'Appearance';

  @override
  String get helpTopicAppearanceBody =>
      'Choose light, dark or the device setting, comfortable or compact spacing, the text size and an accent colour. These choices apply to this device only.';

  @override
  String get dbhTitle => 'Database health';

  @override
  String get dbhBack => 'Back to Settings';

  @override
  String get dbhRowTitle => 'Database health';

  @override
  String get dbhRowBody => 'Size, contents and a check for damage';

  @override
  String get dbhKeywords =>
      'database health integrity check damage vacuum compact size storage rows diagnostics';

  @override
  String get dbhIntro =>
      'A look at the file that holds your data. Nothing on this page changes your tasks, notes or amounts.';

  @override
  String get dbhHelpTitle => 'Database health';

  @override
  String get dbhHelpBody =>
      'Database health shows how much is stored, checks the file for damage and, when it is safe, compacts it. Back up first if the check reports a problem.';

  @override
  String get dbhRetry => 'Try again';

  @override
  String get dbhOverviewTitle => 'This database';

  @override
  String dbhSchemaLine(int version) {
    return 'Database version $version';
  }

  @override
  String dbhSizeLine(String size) {
    return 'File size: $size';
  }

  @override
  String get dbhSizeUnknown => 'File size: unknown';

  @override
  String get dbhOverviewFailedTitle => 'The database details could not be read';

  @override
  String get dbhOverviewFailedBody =>
      'Try again. If this keeps happening, back up your data from Data and backup.';

  @override
  String get dbhContentsTitle => 'What is stored';

  @override
  String get dbhContentsLoading => 'Counting what is stored';

  @override
  String get dbhContentsEmpty => 'Nothing is stored yet.';

  @override
  String dbhContentsRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String dbhContentsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count deleted items kept for sync',
      one: '1 deleted item kept for sync',
    );
    return '$_temp0';
  }

  @override
  String get dbhContentsFailedTitle => 'What is stored could not be counted';

  @override
  String get dbhContentsFailedBody =>
      'Try again. The rest of this page still works.';

  @override
  String get dbhGroupTasks => 'Tasks';

  @override
  String get dbhGroupOrganise => 'Projects, areas and goals';

  @override
  String get dbhGroupTime => 'Focus and planning';

  @override
  String get dbhGroupHabits => 'Habits and routine';

  @override
  String get dbhGroupWellness => 'Wellness';

  @override
  String get dbhGroupNotes => 'Notes and reading';

  @override
  String get dbhGroupMoney => 'Money and receipts';

  @override
  String get dbhGroupSystem => 'Settings and sync records';

  @override
  String get dbhGroupOther => 'Other';

  @override
  String get dbhBackupTitle => 'Backup';

  @override
  String get dbhBackupNow => 'Back up now';

  @override
  String get dbhBackupBusy => 'Backing up';

  @override
  String get dbhBackupDone => 'The backup was made.';

  @override
  String get dbhBackupFailed =>
      'The backup could not be made. Check that there is free space, then try again.';

  @override
  String get dbhBackupStatusFailedTitle =>
      'The last backup could not be looked up';

  @override
  String get dbhCheckTitle => 'Check for damage';

  @override
  String get dbhCheckBody =>
      'Looks through the whole file for damage, and for items that point at something that no longer exists. It can take a while on a large database.';

  @override
  String get dbhCheckRun => 'Run the check';

  @override
  String get dbhCheckRunAgain => 'Run the check again';

  @override
  String dbhCheckRunning(int done, int total) {
    return 'Checking, step $done of $total';
  }

  @override
  String get dbhCheckBusyLabel => 'Checking the database';

  @override
  String get dbhCheckHealthy => 'No problems were found.';

  @override
  String dbhCheckStructure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The file has $count problems.',
      one: 'The file has 1 problem.',
    );
    return '$_temp0 Back up your data now, then restart TaskFlow. If the problem stays, restore from a backup.';
  }

  @override
  String dbhCheckLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items point at something that no longer exists.',
      one: '1 item points at something that no longer exists.',
    );
    return '$_temp0';
  }

  @override
  String dbhCheckLinksIn(String groups) {
    return 'Affected: $groups';
  }

  @override
  String get dbhCheckLinksAdvice =>
      'TaskFlow keeps working, but these items may not show up. Back up your data now.';

  @override
  String get dbhCheckFailedTitle => 'The check could not finish';

  @override
  String get dbhCheckFailedBody =>
      'Try again. If it keeps failing the file may be damaged, so back up your data.';

  @override
  String get dbhCompactTitle => 'Compact the file';

  @override
  String get dbhCompactBody =>
      'Gives back the space left by deleted items. Your data is not changed. It is offered only after a check that found no problems.';

  @override
  String get dbhCompactRun => 'Compact now';

  @override
  String get dbhCompactNeedsCheck => 'Run the check first.';

  @override
  String get dbhCompactProblems =>
      'Not offered while the check reports problems.';

  @override
  String get dbhCompactBusy => 'A backup, import or restore is running.';

  @override
  String get dbhCompactConfirmTitle => 'Compact the database?';

  @override
  String get dbhCompactConfirmBody =>
      'This rewrites the database file and needs about as much free space as the file itself. Keep TaskFlow open until it finishes.';

  @override
  String get dbhCompactConfirm => 'Compact';

  @override
  String get dbhCompactCancel => 'Cancel';

  @override
  String get dbhCompactRunning => 'Compacting the database';

  @override
  String get dbhCompactDone => 'The database was compacted.';

  @override
  String get dbhCompactFailed =>
      'The database could not be compacted. Nothing was changed.';

  @override
  String get aboutTitle => 'About TaskFlow';

  @override
  String get aboutBack => 'Back to Settings';

  @override
  String get aboutRowTitle => 'About TaskFlow';

  @override
  String get aboutRowBody => 'Version, licences and diagnostics';

  @override
  String get aboutKeywords =>
      'about version build licences licenses credits diagnostics updates platform';

  @override
  String get aboutVersion => 'Version';

  @override
  String get aboutBuild => 'Build';

  @override
  String get aboutPlatform => 'Platform';

  @override
  String get aboutSchema => 'Database version';

  @override
  String get aboutUnavailable => 'Not available';

  @override
  String get aboutOsWindows => 'Windows';

  @override
  String get aboutOsLinux => 'Linux';

  @override
  String get aboutOsMac => 'macOS';

  @override
  String get aboutOsAndroid => 'Android';

  @override
  String get aboutOsOther => 'Other';

  @override
  String get aboutLoadFailedTitle => 'The version details could not be read';

  @override
  String get aboutLoadFailedBody =>
      'Try again. The rest of this page still works.';

  @override
  String get aboutRetry => 'Try again';

  @override
  String get aboutUpdatesTitle => 'Updates';

  @override
  String get aboutUpdatesDesktop =>
      'TaskFlow for Windows is installed from its installer package. Checking asks the release page whether a newer version exists. Nothing is downloaded unless you choose to.';

  @override
  String get aboutUpdatesAndroid =>
      'TaskFlow for Android is installed from an APK file. Checking asks the release page whether a newer version exists. Nothing is downloaded unless you choose to.';

  @override
  String get aboutUpdatesCheck => 'Check for updates';

  @override
  String get aboutLicencesTitle => 'Licences';

  @override
  String get aboutLicencesBody =>
      'The open-source software and fonts TaskFlow is built with.';

  @override
  String get aboutLicencesOpen => 'View licences';

  @override
  String get aboutCredits =>
      'Fonts: Inter, Tinos, Newsreader, Figtree, Fraunces, Instrument Sans, Sora, Big Shoulders Display, Noto Naskh Arabic, under the SIL Open Font License 1.1.';

  @override
  String get aboutDiagTitle => 'Diagnostics';

  @override
  String get aboutDiagBody =>
      'Copies the version, platform and database details so you can share them when asking for help. It contains none of your tasks, notes or amounts.';

  @override
  String get aboutDiagCopy => 'Copy diagnostics';

  @override
  String get aboutDiagCopied => 'Diagnostics copied.';

  @override
  String get aboutDiagFailed => 'Diagnostics could not be copied.';

  @override
  String aboutDiagText(String version, String build, String platform,
      String schema, String size) {
    return 'TaskFlow $version (build $build)\nPlatform: $platform\nDatabase version: $schema\nDatabase size: $size';
  }

  @override
  String get sysstMigratingTitle => 'Preparing your data';

  @override
  String get sysstMigratingBody =>
      'TaskFlow is updating your data. This can take a minute. Keep the app open.';

  @override
  String get sysstMigratingLabel => 'Opening the database';

  @override
  String get sysstCorruptTitle => 'TaskFlow cannot read its database';

  @override
  String get sysstCorruptBody =>
      'The database file looks damaged. Nothing has been deleted. You can restore your data from a backup, or start with an empty database and keep the damaged file aside.';

  @override
  String sysstBackupsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count backups were found in the backup folder.',
      one: '1 backup was found in the backup folder.',
      zero: 'No backups were found in the backup folder.',
    );
    return '$_temp0';
  }

  @override
  String get sysstBackupsUnknown => 'The backup folder could not be read.';

  @override
  String get sysstRestoreAction => 'Restore from a backup';

  @override
  String get sysstRestoreHint =>
      'Sets the damaged file aside, then opens Data and backup so you can choose a backup.';

  @override
  String get sysstFreshAction => 'Start with an empty database';

  @override
  String get sysstFreshConfirmTitle => 'Start with an empty database?';

  @override
  String get sysstFreshConfirmBody =>
      'The damaged file is kept next to the new database, not deleted. Anything that is not in a backup stays in that file only.';

  @override
  String get sysstFreshConfirm => 'Start empty';

  @override
  String get sysstCancel => 'Cancel';

  @override
  String get sysstRetry => 'Try again';

  @override
  String get sysstRecovering => 'Setting the damaged file aside';

  @override
  String get sysstRecoverFailed =>
      'The damaged file could not be moved. Close any other copy of TaskFlow and try again.';

  @override
  String get sysstFullTitle => 'This device is out of storage space';

  @override
  String get sysstFullBody =>
      'TaskFlow cannot open or save data until some space is free. Free some space, then try again.';

  @override
  String get sysstFullBannerTitle => 'Changes cannot be saved';

  @override
  String get sysstFullBannerBody =>
      'This device is out of storage space, so TaskFlow cannot save anything right now. Free some space, then check again.';

  @override
  String get sysstFullCheck => 'Check again';

  @override
  String get sysstFullStill =>
      'There is still no space to save. Free some space and check again.';

  @override
  String get sysstFullOk => 'Saving works again.';

  @override
  String get sysstFullHealth => 'Database health';

  @override
  String get exportTitle => 'Export your data';

  @override
  String get exportIntro =>
      'Save a copy of your data as a file. Nothing leaves this device unless you choose where to save it.';

  @override
  String exportLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Last export: $dateString';
  }

  @override
  String get exportRowTitle => 'Export your data';

  @override
  String get exportRowBody =>
      'Save a copy as JSON, a calendar file or spreadsheets';

  @override
  String get exportOverviewLoading => 'Checking what you can export';

  @override
  String get exportOverviewErrorTitle => 'Could not check your data';

  @override
  String get exportOverviewErrorBody => 'Nothing was changed. Try again.';

  @override
  String get exportRetry => 'Try again';

  @override
  String get exportEmptyTitle => 'Nothing to export yet';

  @override
  String get exportEmptyBody =>
      'Add some tasks, notes or records, then come back.';

  @override
  String get exportSectionEverything => 'Everything';

  @override
  String get exportSectionCalendar => 'Calendar';

  @override
  String get exportSectionSpreadsheets => 'Spreadsheets';

  @override
  String get exportJsonTitle => 'All your data';

  @override
  String get exportJsonBody =>
      'Every task, project, habit, note and money record in one file, as a copy you can keep. Deleted items are left out.';

  @override
  String get exportJsonIncludeDeleted => 'Include deleted items';

  @override
  String get exportButtonJson => 'Export all data';

  @override
  String get exportIcsTitle => 'Schedule';

  @override
  String get exportIcsBody =>
      'Scheduled tasks, time blocks and due dates as calendar events, for any calendar app. Times are written as local clock times, so they stay at the same hour wherever you open them.';

  @override
  String exportIcsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String get exportIcsDueWord => 'Due';

  @override
  String get exportButtonIcs => 'Export schedule';

  @override
  String get exportCsvIntro =>
      'One file per kind of record, to open in a spreadsheet. Text that begins with = + - or @ is saved with a leading apostrophe so a spreadsheet shows it as text and never runs it.';

  @override
  String get exportCsvBom =>
      'Add a byte order mark (helps Excel show accents and other scripts)';

  @override
  String get exportCsvTasks => 'Tasks';

  @override
  String get exportCsvProjects => 'Projects';

  @override
  String get exportCsvHabits => 'Habits';

  @override
  String get exportCsvNotes => 'Notes';

  @override
  String get exportCsvTransactions => 'Money records';

  @override
  String exportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String exportButtonCsv(String name) {
    return 'Export $name';
  }

  @override
  String get exportBusyReason => 'Another export or backup is running';

  @override
  String get exportNothingReason => 'There is nothing to export';

  @override
  String exportRunningTitle(String name) {
    return 'Exporting: $name';
  }

  @override
  String get exportStarting => 'Starting';

  @override
  String exportProgressCaption(int done, int total) {
    return 'Step $done of $total';
  }

  @override
  String get exportSavingCaption => 'Choose where to save the file';

  @override
  String get exportCancel => 'Cancel export';

  @override
  String exportSaved(String fileName, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return 'Saved $fileName with $_temp0.';
  }

  @override
  String get exportCancelledNotice => 'Export cancelled. No file was written.';

  @override
  String get exportNothingNotice =>
      'There was nothing to export, so no file was written.';

  @override
  String get exportFailedNotice =>
      'The export did not finish and no file was written. Try again.';

  @override
  String onboardStepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String onboardChoicesMade(int made, int total) {
    return '$made of $total choices made';
  }

  @override
  String get onboardLookTitle => 'Pick a look';

  @override
  String get onboardLookBody =>
      'TaskFlow changes as soon as you pick one. Every theme is in Settings, under Appearance.';

  @override
  String get onboardSkip => 'Skip setup';

  @override
  String get onboardSkipTitle => 'Skip setup?';

  @override
  String get onboardSkipBody =>
      'Everything stays shown and nothing is added. You can change this any time in Settings, under Modules and setup.';

  @override
  String get onboardSkipConfirm => 'Skip setup';

  @override
  String get onboardBack => 'Back';

  @override
  String get onboardNext => 'Next';

  @override
  String get onboardFinish => 'Finish';

  @override
  String get onboardWorking => 'Setting up';

  @override
  String get onboardRestore => 'Restore from a backup instead';

  @override
  String get onboardWelcomeTitle => 'Welcome to TaskFlow';

  @override
  String get onboardWelcomeBody =>
      'Tasks, time, habits, notes and money in one app, stored on your devices. Three quick choices set it up; you can change them all later.';

  @override
  String get onboardFocusTitle => 'What will you use it for?';

  @override
  String get onboardFocusWork => 'Work';

  @override
  String get onboardFocusWorkHint =>
      'Projects, a calendar, focus sessions and analytics';

  @override
  String get onboardFocusPersonal => 'Personal';

  @override
  String get onboardFocusPersonalHint => 'Habits, notes, money and a calendar';

  @override
  String get onboardFocusStudy => 'Study';

  @override
  String get onboardFocusStudyHint =>
      'A calendar, habits, focus sessions and notes';

  @override
  String get onboardModulesTitle => 'Choose what to show';

  @override
  String get onboardModulesBody =>
      'Show only the parts of TaskFlow you want in the menu. Hiding a part never deletes anything.';

  @override
  String get onboardModulesAlways =>
      'Today, Tasks and Settings are always shown.';

  @override
  String get onboardModuleInbox =>
      'Quick capture and tasks waiting to be sorted';

  @override
  String get onboardModuleCalendar =>
      'Week and month views, the daily plan and energy zones';

  @override
  String get onboardModuleProjects => 'Projects, areas, tags and milestones';

  @override
  String get onboardModuleHabits => 'Habits, daily routine, goals and wellness';

  @override
  String get onboardModuleFocus => 'Timer, focus sessions and history';

  @override
  String get onboardModuleNotes =>
      'Notes, folders, templates and the reading list';

  @override
  String get onboardModuleFinance =>
      'Accounts, transactions, budgets, savings and debts';

  @override
  String get onboardModuleAnalytics => 'Charts of your tasks, time and habits';

  @override
  String get onboardModuleAutomations =>
      'Rules that act when something happens';

  @override
  String get onboardReadyTitle => 'You are ready';

  @override
  String onboardReadySummary(int shown, int total) {
    return '$shown of $total modules are shown.';
  }

  @override
  String get onboardReadyChangeLater =>
      'Change this any time in Settings, under Modules and setup.';

  @override
  String get onboardSampleTitle => 'Sample data';

  @override
  String get onboardSampleBody =>
      'Add a small sample project with a few tasks so you can look around. You can remove it with one button.';

  @override
  String get onboardSampleToggle => 'Add sample data';

  @override
  String get onboardSampleProject => 'Sample: getting started';

  @override
  String get onboardSampleTask1 =>
      'Tick this task off to see how completing works';

  @override
  String get onboardSampleTask2 => 'Add a task of your own with the New button';

  @override
  String get onboardSampleTask3 => 'Open a task to see its details';

  @override
  String get onboardSampleTask4 => 'This one is high priority';

  @override
  String get onboardSampleTask5 =>
      'Remove the sample data when you are done looking';

  @override
  String get onboardFailed =>
      'Setup did not finish and nothing was changed. Try again.';

  @override
  String get onboardDemoBanner => 'You are looking at sample data.';

  @override
  String get onboardDemoRemove => 'Remove sample data';

  @override
  String get onboardDemoDismiss => 'Dismiss';

  @override
  String get modulesSectionTitle => 'Modules';

  @override
  String get modulesRowTitle => 'Modules and setup';

  @override
  String get modulesRowBody =>
      'Show or hide parts of the app, remove sample data, run setup again';

  @override
  String get modulesTitle => 'Modules and setup';

  @override
  String get modulesIntro =>
      'Choose which parts of TaskFlow appear in the menu.';

  @override
  String get modulesDataSafe =>
      'Hiding a module never deletes its data. Show it again and everything is there.';

  @override
  String get modulesLoading => 'Loading your choice';

  @override
  String get modulesErrorTitle => 'Could not load your choice';

  @override
  String get modulesErrorBody => 'Everything stays shown. Try again.';

  @override
  String get modulesRetry => 'Try again';

  @override
  String get modulesSaveFailed =>
      'That change could not be saved. Nothing was changed.';

  @override
  String get modulesSampleTitle => 'Sample data';

  @override
  String modulesSampleBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sample tasks are in your lists.',
      one: '1 sample task is in your lists.',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveButton => 'Remove sample data';

  @override
  String get modulesSampleRemoveTitle => 'Remove the sample data?';

  @override
  String get modulesSampleRemoveBody =>
      'Only the sample tasks are removed, and the sample project if it is empty. Anything you added stays.';

  @override
  String get modulesSampleRemoveConfirm => 'Remove';

  @override
  String modulesSampleRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count sample tasks.',
      one: 'Removed 1 sample task.',
      zero: 'No sample tasks were left to remove.',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveFailed =>
      'The sample data could not be removed.';

  @override
  String get modulesSetupTitle => 'Setup';

  @override
  String get modulesSetupBody =>
      'Go through the first-run choices again. Nothing is deleted.';

  @override
  String get modulesSetupButton => 'Run setup again';

  @override
  String get rpgTitle => 'Progress';

  @override
  String get rpgTabsLabel => 'Progress sections';

  @override
  String get rpgTabCharacter => 'Character';

  @override
  String get rpgTabCards => 'Cards';

  @override
  String get rpgTabProgram => '66-Day Reset';

  @override
  String get rpgTabAchievements => 'Achievements';

  @override
  String get rpgTabSeasons => 'Seasons';

  @override
  String get rpgTabRecords => 'Records';

  @override
  String get rpgOpenFromHabits => 'Progress';

  @override
  String get rpgLoadErrorTitle => 'Your progress could not be loaded';

  @override
  String get rpgLoadError => 'Nothing was lost. Try again.';

  @override
  String get rpgRetry => 'Try again';

  @override
  String get rpgLoading => 'Loading your progress';

  @override
  String rpgLevel(int level) {
    return 'Level $level';
  }

  @override
  String rpgXpInLevel(int current, int needed) {
    return '$current of $needed XP to the next level';
  }

  @override
  String rpgTotalXp(int xp) {
    return '$xp XP in total';
  }

  @override
  String rpgLevelBarLabel(int level) {
    return 'Progress through level $level';
  }

  @override
  String get rpgBeginningTitle => 'Your story starts here';

  @override
  String get rpgBeginningBody =>
      'You are level 1 and have no XP yet. Finish a task, tick a habit or complete a focus session and it shows up here.';

  @override
  String get rpgStatsHeading => 'Attributes';

  @override
  String get rpgStatStrength => 'Strength';

  @override
  String get rpgStatIntelligence => 'Intelligence';

  @override
  String get rpgStatDiscipline => 'Discipline';

  @override
  String get rpgStatWisdom => 'Wisdom';

  @override
  String get rpgStatFocus => 'Focus';

  @override
  String get rpgStatBlurbStrength => 'Health, fitness and physical habits.';

  @override
  String get rpgStatBlurbIntelligence => 'Learning, reading and growth.';

  @override
  String get rpgStatBlurbDiscipline =>
      'Tasks finished, habits kept and work shipped.';

  @override
  String get rpgStatBlurbWisdom => 'Planning, money and reflection.';

  @override
  String get rpgStatBlurbFocus => 'Deep work and focus sessions.';

  @override
  String rpgStatLevelXp(int level, int xp) {
    return 'Level $level · $xp XP';
  }

  @override
  String rpgStatToNext(int current, int needed) {
    return '$current of $needed XP to the next level';
  }

  @override
  String get rpgStatDetailHow => 'What earns it';

  @override
  String get rpgStatRulesFocus =>
      'Each finished focus session adds focus XP: one point for every five minutes, at least two.';

  @override
  String get rpgStatRulesDiscipline =>
      'Each habit tick adds 3 and each 66-day check-in adds 5. A completed task adds 4 when its category is not one of the others.';

  @override
  String get rpgStatRulesOther =>
      'A completed task in the matching category adds 4 XP to this attribute.';

  @override
  String get rpgStatClose => 'Close';

  @override
  String get rpgHardHeading => 'Hard mode';

  @override
  String get rpgHardOffSummary =>
      'Off. Turn it on to lose a life on every day without a completed task, habit or focus session.';

  @override
  String get rpgHardOnSummary =>
      'On. A day with no completed task, habit or focus session costs a life.';

  @override
  String rpgHardLives(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lives left',
      one: '1 life left',
    );
    return '$_temp0';
  }

  @override
  String rpgHardStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clean days in a row',
      one: '1 clean day in a row',
    );
    return '$_temp0';
  }

  @override
  String get rpgHardSwitch => 'Hard mode';

  @override
  String get rpgHardOnTitle => 'Turn on hard mode?';

  @override
  String rpgHardOnBody(int xp) {
    return 'From tomorrow, every day without a completed task, habit or focus session costs a life. When the last of your 3 lives is gone you lose $xp XP and the lives reset to 3.';
  }

  @override
  String get rpgHardOnConfirm => 'Turn on';

  @override
  String get rpgHardOffTitle => 'Turn off hard mode?';

  @override
  String get rpgHardOffBody =>
      'Lives and the clean-day streak stop counting. Days already judged stay judged.';

  @override
  String get rpgHardOffConfirm => 'Turn off';

  @override
  String get rpgHardCancel => 'Cancel';

  @override
  String get rpgHardFailed =>
      'Hard mode could not be changed. Nothing was changed.';

  @override
  String get rpgRecentHeading => 'Recent XP';

  @override
  String get rpgRecentEmpty => 'XP you earn is listed here, newest first.';

  @override
  String get rpgHistoryOpen => 'XP history';

  @override
  String get rpgHistoryEmpty => 'No XP yet.';

  @override
  String rpgAwardRow(String what, int xp, String date) {
    return '$what, $xp XP, $date';
  }

  @override
  String rpgXpGain(int xp) {
    return '+$xp XP';
  }

  @override
  String rpgXpLoss(int xp) {
    return '-$xp XP';
  }

  @override
  String get rpgKindTaskComplete => 'Task completed';

  @override
  String get rpgKindHabitComplete => 'Habit ticked';

  @override
  String get rpgKindRoutineStep => 'Routine step';

  @override
  String get rpgKindStreakDay => 'Streak day';

  @override
  String get rpgKindStreak7 => '7-day streak';

  @override
  String get rpgKindStreak30 => '30-day streak';

  @override
  String get rpgKindStreak100 => '100-day streak';

  @override
  String get rpgKindSprintComplete => 'Sprint completed';

  @override
  String get rpgKindGoalKrProgress => 'Key result progress';

  @override
  String get rpgKindFocusSession => 'Focus session';

  @override
  String get rpgKindFocus1h => 'An hour of focus';

  @override
  String get rpgKindDailyLogin => 'Daily login';

  @override
  String get rpgKindWeeklyChallenge => 'Weekly challenge';

  @override
  String get rpgKindCombo5 => 'Combo of 5';

  @override
  String get rpgKindCombo10 => 'Combo of 10';

  @override
  String get rpgKindBadgeEarned => 'Badge earned';

  @override
  String get rpgKindCardEarned => 'Card earned';

  @override
  String get rpgKindProgramCheckIn => '66-Day Reset check-in';

  @override
  String get rpgKindHardModePenalty => 'Hard mode penalty';

  @override
  String get rpgKindOther => 'Award';

  @override
  String rpgSummaryCards(int owned, int total) {
    return '$owned of $total cards';
  }

  @override
  String rpgSummaryBadges(int owned, int total) {
    return '$owned of $total badges';
  }

  @override
  String rpgSummaryShields(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count streak shields',
      one: '1 streak shield',
    );
    return '$_temp0';
  }

  @override
  String rpgSummaryCombo(int count) {
    return 'Combo today: $count';
  }

  @override
  String rpgSeasonHeading(int number) {
    return 'Season $number';
  }

  @override
  String rpgSeasonLine(int xp, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return '$xp XP, $_temp0';
  }

  @override
  String get rpgSeasonNone => 'Your first season starts with your first XP.';

  @override
  String get rpgSeeCards => 'Cards';

  @override
  String get rpgSeeBadges => 'Achievements';

  @override
  String get rpgSeeProgram => '66-Day Reset';

  @override
  String get rpgSeeSeasons => 'Seasons';

  @override
  String get rpgCelebrationsHeading => 'Celebrations';

  @override
  String get rpgCelebrationsSwitch => 'Show celebrations';

  @override
  String get rpgCelebrationsHelp =>
      'A short message when you level up or earn a badge or card. This device only. XP is earned either way.';

  @override
  String get rpgCelebrationsFailed => 'That setting could not be saved.';

  @override
  String get rcardHeading => 'Collection';

  @override
  String rcardProgressLine(int owned, int total) {
    return '$owned of $total cards';
  }

  @override
  String get rcardRarityCommon => 'Common';

  @override
  String get rcardRarityRare => 'Rare';

  @override
  String get rcardRarityEpic => 'Epic';

  @override
  String get rcardRarityLegendary => 'Legendary';

  @override
  String rcardRarityProgress(String rarity, int owned, int total) {
    return '$rarity: $owned of $total';
  }

  @override
  String get rcardFilterAll => 'All';

  @override
  String get rcardStateOwned => 'Owned';

  @override
  String get rcardStateLocked => 'Locked';

  @override
  String rcardEarnedOn(String date) {
    return 'Earned $date';
  }

  @override
  String rcardTileLabel(String name, String rarity, String state) {
    return '$name, $rarity, $state';
  }

  @override
  String get rcardHintHeading => 'How to earn it';

  @override
  String get rcardNoMatchTitle => 'No cards match';

  @override
  String get rcardNoMatchBody => 'Try another rarity or show every card.';

  @override
  String get rcardClearFilters => 'Show all cards';

  @override
  String get rcardClose => 'Close';

  @override
  String get rprogEmptyTitle => 'Build a habit in 66 days';

  @override
  String get rprogEmptyBody =>
      'Pick one thing and check in every day for 66 days. A missed day does not end it: you decide when to start again.';

  @override
  String get rprogStart => 'Start today';

  @override
  String get rprogStartFailed => 'The program could not be started.';

  @override
  String rprogDayOf(int day) {
    return 'Day $day of 66';
  }

  @override
  String rprogStatChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days checked in',
      one: '1 day checked in',
    );
    return '$_temp0';
  }

  @override
  String rprogStatMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days missed',
      one: '1 day missed',
    );
    return '$_temp0';
  }

  @override
  String rprogStatStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count day streak',
      one: '1 day streak',
    );
    return '$_temp0';
  }

  @override
  String get rprogCheckIn => 'Check in for today';

  @override
  String get rprogCheckedToday => 'Checked in today';

  @override
  String rprogCheckInTitle(int day) {
    return 'Check in for day $day';
  }

  @override
  String get rprogNoteLabel => 'Note (optional)';

  @override
  String get rprogNoteHint => 'How did today go?';

  @override
  String get rprogCheckInSave => 'Check in';

  @override
  String get rprogCancel => 'Cancel';

  @override
  String get rprogCheckInFailed => 'The check-in could not be saved.';

  @override
  String rprogEnded(int count) {
    return 'The 66 days are over: $count of 66 were checked in. Start a new program whenever you like.';
  }

  @override
  String get rprogCompleted => 'All 66 days are checked in. Well done.';

  @override
  String get rprogGridLabel => 'The 66 days';

  @override
  String rprogCellChecked(int day) {
    return 'Day $day, checked in';
  }

  @override
  String rprogCellMissed(int day) {
    return 'Day $day, missed';
  }

  @override
  String rprogCellToday(int day) {
    return 'Day $day, today, not checked in yet';
  }

  @override
  String rprogCellFuture(int day) {
    return 'Day $day, not yet';
  }

  @override
  String rprogNoteTitle(int day) {
    return 'Day $day note';
  }

  @override
  String get rprogNoteEmpty => 'No note for this day.';

  @override
  String get rprogNoteSave => 'Save note';

  @override
  String get rprogNoteSaveFailed => 'The note could not be saved.';

  @override
  String rprogResetNudge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days missed in a row.',
      one: '1 day missed in a row.',
    );
    return '$_temp0 Missing days does not end the program. If you want a clean run you can start again. Nothing resets by itself.';
  }

  @override
  String get rprogReset => 'Reset program';

  @override
  String get rprogResetTitle => 'Reset the 66-day program?';

  @override
  String rprogResetMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checked-in days',
      one: '1 checked-in day',
    );
    return 'This archives the program and its $_temp0. It cannot be undone. The XP you earned stays.';
  }

  @override
  String get rprogResetPhrase => 'reset';

  @override
  String get rprogResetField => 'Type \"reset\" to confirm';

  @override
  String get rprogResetDisabled => 'Type the word to continue';

  @override
  String get rprogResetConfirm => 'Reset';

  @override
  String get rprogResetFailed => 'The program could not be reset.';

  @override
  String get rprogHistoryHeading => 'Earlier programs';

  @override
  String rprogHistoryLine(String title, String date, int checked) {
    return '$title, started $date: $checked of 66 days';
  }

  @override
  String get rprogHistoryReset => 'Reset';

  @override
  String get rprogHistoryDone => 'Completed';

  @override
  String get rprogHistoryEnded => 'Ended';

  @override
  String rbadgeSummary(int owned, int total, int percent) {
    return '$owned of $total earned, $percent% complete';
  }

  @override
  String rbadgeTierCount(String tier, int owned, int total) {
    return '$tier: $owned of $total';
  }

  @override
  String get rbadgeTierBronze => 'Bronze';

  @override
  String get rbadgeTierSilver => 'Silver';

  @override
  String get rbadgeTierGold => 'Gold';

  @override
  String get rbadgeTierDiamond => 'Diamond';

  @override
  String get rbadgeFilterAll => 'All';

  @override
  String get rbadgeStateEarned => 'Earned';

  @override
  String get rbadgeStateNotYet => 'Not yet';

  @override
  String rbadgeTileLabel(String name, String tier, String state) {
    return '$name, $tier, $state';
  }

  @override
  String rbadgeProgress(int current, int target) {
    return '$current of $target';
  }

  @override
  String rbadgeEarnedOn(String date) {
    return 'Earned $date';
  }

  @override
  String get rbadgeCondition => 'What it takes';

  @override
  String rbadgeNeeds(String description, int target) {
    return '$description Needs $target.';
  }

  @override
  String get rbadgeNoMatchTitle => 'No badges match';

  @override
  String get rbadgeNoMatchBody => 'Try another tier or show every badge.';

  @override
  String get rbadgeClear => 'Show all badges';

  @override
  String get rbadgeClose => 'Close';

  @override
  String get rcelDismiss => 'Dismiss';

  @override
  String get rcelView => 'View';

  @override
  String get rcelRegion => 'Celebration';

  @override
  String rcelLevelUp(int level) {
    return 'Level $level';
  }

  @override
  String rcelLevelUpBody(int level) {
    return 'You reached level $level.';
  }

  @override
  String rcelBadge(String name) {
    return 'Badge earned: $name';
  }

  @override
  String get rcelBadgeUnknown => 'Badge earned';

  @override
  String rcelCard(String name) {
    return 'Card unlocked: $name';
  }

  @override
  String get rcelCardUnknown => 'Card unlocked';

  @override
  String get rcelProgram => '66-Day Reset complete';

  @override
  String get rcelProgramBody => 'All 66 days are checked in.';

  @override
  String get rcelChallenge => 'Weekly challenge complete';

  @override
  String rcelStreak(int count) {
    return '$count-day streak';
  }

  @override
  String rcelCombo(int count) {
    return 'Combo of $count';
  }

  @override
  String rcelXp(int amount) {
    return '+$amount XP';
  }

  @override
  String rcelSeasonEnded(int number, String rank) {
    return 'Season $number ended: $rank';
  }

  @override
  String get rseasonNoneTitle => 'No season yet';

  @override
  String get rseasonNoneBody =>
      'Your first 30-day season starts on the day you earn your first XP.';

  @override
  String rseasonRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String rseasonDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String rseasonXp(int xp) {
    return '$xp XP';
  }

  @override
  String rseasonTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks completed',
      one: '1 task completed',
    );
    return '$_temp0';
  }

  @override
  String get rseasonFirst =>
      'This is your first season, so there is nothing to beat yet. Every XP you earn now sets the bar for the next one.';

  @override
  String rseasonRival(int xp) {
    return 'Your best earlier season: $xp XP';
  }

  @override
  String rseasonGap(int xp) {
    return '$xp XP to beat it';
  }

  @override
  String get rseasonAhead => 'You are ahead of your best earlier season.';

  @override
  String rseasonProjected(int xp, String rank) {
    return 'On course for $xp XP, $rank';
  }

  @override
  String get rseasonHistoryHeading => 'Earlier seasons';

  @override
  String rseasonRowLabel(int number, int xp, String rank) {
    return 'Season $number, $xp XP, $rank';
  }

  @override
  String get rseasonClose => 'Close';

  @override
  String rseasonRankEarned(String rank) {
    return 'Rank earned: $rank';
  }

  @override
  String get rseasonRankHelpOpen => 'How ranks work';

  @override
  String get rseasonRankHelpTitle => 'Season ranks';

  @override
  String get rseasonRankHelpBody =>
      'A season\'s rank compares its XP with your best earlier season.';

  @override
  String rseasonRankBelow(String rank, int percent) {
    return '$rank: under $percent% of it';
  }

  @override
  String rseasonRankFrom(String rank, int percent) {
    return '$rank: $percent% or more';
  }

  @override
  String get rseasonRankFirstRule =>
      'A first season has nothing to compare with: any XP counts as 120% and no XP as 0%.';

  @override
  String get rseasonRankBronze => 'Bronze';

  @override
  String get rseasonRankSilver => 'Silver';

  @override
  String get rseasonRankGold => 'Gold';

  @override
  String get rseasonRankPlatinum => 'Platinum';

  @override
  String get rseasonRankDiamond => 'Diamond';

  @override
  String get rseasonRankLegend => 'Legend';

  @override
  String get rrecHeading => 'Personal records';

  @override
  String rrecNeeds(int min, int have) {
    return 'Records appear after $min days with completed tasks, focus sessions or habits. You have $have.';
  }

  @override
  String rrecDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String rrecTasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String get rrecMostTasks => 'Most tasks in a day';

  @override
  String rrecOnDate(String what, String date) {
    return '$what on $date';
  }

  @override
  String get rrecLongestRun => 'Longest run of active days';

  @override
  String get rrecFocusDay => 'Most focus in a day';

  @override
  String get rrecFocusWeek => 'Most focus in a week';

  @override
  String rrecMinutesOn(int minutes, String date) {
    return '$minutes min on $date';
  }

  @override
  String rrecMinutesWeek(int minutes, String date) {
    return '$minutes min, week of $date';
  }

  @override
  String get rrecWeekday => 'Most productive day of the week';

  @override
  String get rrecHour => 'Most productive hour';

  @override
  String rrecWithCount(String label, String tasks) {
    return '$label ($tasks)';
  }

  @override
  String get rrecBestMonth => 'Best month';

  @override
  String get rrecWrappedHeading => 'Year in review';

  @override
  String get rrecYearPicker => 'Year';

  @override
  String rrecWrappedNeeds(int min, int year, int have) {
    return 'Your year in review needs at least $min active days in $year. You have $have.';
  }

  @override
  String get rrecWrappedNoHistory =>
      'Nothing is recorded yet. Once you complete tasks, focus or tick habits, your year in review appears here.';

  @override
  String rrecStoryActive(String span, int year) {
    return '$span in $year';
  }

  @override
  String get rrecStoryActiveLead => 'Active days';

  @override
  String rrecStoryTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks completed',
      one: '1 task completed',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryBestDay(String date, String tasks) {
    return 'Best day: $date, $tasks';
  }

  @override
  String rrecStoryFocus(int minutes) {
    return '$minutes minutes of focus';
  }

  @override
  String rrecStoryHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count habit ticks',
      one: '1 habit tick',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryXp(int xp) {
    return '$xp XP earned';
  }

  @override
  String rrecStoryLevels(int from, int to) {
    return 'Level $from to level $to';
  }

  @override
  String rrecStoryBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count badges earned',
      one: '1 badge earned',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards unlocked',
      one: '1 card unlocked',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryRun(String span) {
    return 'Longest run: $span';
  }

  @override
  String rrecStoryMonth(String month) {
    return 'Busiest month: $month';
  }

  @override
  String rrecStoryWeekday(String day) {
    return 'Busiest day of the week: $day';
  }

  @override
  String rrecPageLabel(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get rrecNext => 'Next';

  @override
  String get rrecPrevious => 'Previous';

  @override
  String get rrecShare => 'Save as image';

  @override
  String get rrecShareTitle => 'Save your year in review';

  @override
  String rrecShareName(int year) {
    return 'taskflow-$year.png';
  }

  @override
  String get rrecShareDone => 'Image saved.';

  @override
  String get rrecShareFailed => 'The image could not be saved.';

  @override
  String get cfieldSectionTitle => 'Tasks';

  @override
  String get cfieldRowTitle => 'Custom fields';

  @override
  String get cfieldRowBody =>
      'Extra fields tasks can carry: text, numbers, ratings, clocks, places, buttons';

  @override
  String get cfieldKeywords =>
      'custom fields properties columns attributes world clock location button rating';

  @override
  String get cfieldTitle => 'Custom fields';

  @override
  String get cfieldBack => 'Back to Settings';

  @override
  String get cfieldIntro =>
      'Fields appear in every task\'s details. Deleting a field removes its values from all tasks.';

  @override
  String get cfieldEmptyTitle => 'No custom fields yet';

  @override
  String get cfieldEmptyBody =>
      'A custom field adds your own detail to tasks, such as a client name, a rating, the time in another city or a button that does something. Create one and it shows in every task.';

  @override
  String get cfieldNew => 'New field';

  @override
  String get cfieldNewTitle => 'New field';

  @override
  String get cfieldEditTitle => 'Edit field';

  @override
  String get cfieldNameLabel => 'Name';

  @override
  String get cfieldTypeLabel => 'Type';

  @override
  String get cfieldTypeFixed =>
      'The type cannot change after the field is created.';

  @override
  String get cfieldTypeText => 'Text';

  @override
  String get cfieldTypeNumber => 'Number';

  @override
  String get cfieldTypeUrl => 'Link';

  @override
  String get cfieldTypeCheckbox => 'Checkbox';

  @override
  String get cfieldTypeSelect => 'Choice';

  @override
  String get cfieldTypeRating => 'Rating';

  @override
  String get cfieldTypeDate => 'Date';

  @override
  String get cfieldTypeWorldClock => 'World clock';

  @override
  String get cfieldTypeLocation => 'Location';

  @override
  String get cfieldTypeButton => 'Button';

  @override
  String get cfieldTypeUnknown => 'Unknown type';

  @override
  String cfieldUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Used on $count tasks',
      one: 'Used on 1 task',
      zero: 'Not used',
    );
    return '$_temp0';
  }

  @override
  String cfieldEditField(String name) {
    return 'Edit $name';
  }

  @override
  String cfieldMoveUp(String name) {
    return 'Move $name up';
  }

  @override
  String cfieldMoveDown(String name) {
    return 'Move $name down';
  }

  @override
  String cfieldDeleteField(String name) {
    return 'Delete $name';
  }

  @override
  String cfieldDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get cfieldDeleteMessage =>
      'The field disappears from every task. You can undo this right after.';

  @override
  String get cfieldDeleteValues => 'Values lost';

  @override
  String get cfieldDeleteConfirm => 'Delete field';

  @override
  String get cfieldCancel => 'Cancel';

  @override
  String get cfieldSave => 'Save';

  @override
  String get cfieldSaving => 'Saving the field';

  @override
  String get cfieldSaveFailed =>
      'The field could not be saved. Nothing was changed.';

  @override
  String cfieldDeleted(String name) {
    return 'Deleted \"$name\"';
  }

  @override
  String get cfieldErrorNameRequired => 'Give the field a name.';

  @override
  String cfieldErrorNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String cfieldErrorNameTaken(String name) {
    return 'A field called \"$name\" already exists.';
  }

  @override
  String get cfieldOptionsLabel => 'Choices';

  @override
  String get cfieldOptionHint => 'Add a choice';

  @override
  String get cfieldOptionAdd => 'Add choice';

  @override
  String cfieldRemoveOption(String option) {
    return 'Remove $option';
  }

  @override
  String get cfieldErrorOptionTaken => 'That choice is already in the list.';

  @override
  String get cfieldErrorOptionsRequired => 'Add at least one choice.';

  @override
  String get cfieldButtonLabel => 'Button text';

  @override
  String get cfieldButtonAction => 'When pressed';

  @override
  String get cfieldErrorButtonLabel => 'Give the button some text.';

  @override
  String get cfieldActionComplete => 'Complete the task';

  @override
  String get cfieldActionNotify => 'Show a reminder message';

  @override
  String get cfieldActionLog => 'Count the press';

  @override
  String get cfieldActionDuplicate => 'Duplicate the task';

  @override
  String get cfieldShowOnCards => 'Show on gallery cards';

  @override
  String get cfieldPanelTitle => 'Custom fields';

  @override
  String get cfieldPanelEmpty => 'This task has no custom fields yet.';

  @override
  String get cfieldPanelManage => 'Manage custom fields';

  @override
  String get cfieldValueFailed =>
      'That value could not be saved. It was put back.';

  @override
  String cfieldValueUnreadable(String type) {
    return 'The saved value does not fit a $type field, so it is shown empty.';
  }

  @override
  String get cfieldOptionsNone => 'No choices';

  @override
  String get cfieldSelectHint => 'Pick one';

  @override
  String get cfieldErrorNumber => 'Enter a number.';

  @override
  String get cfieldErrorUrl => 'Enter a web address such as example.com.';

  @override
  String get cfieldErrorDate => 'Enter a real date.';

  @override
  String get cfieldErrorOption => 'Pick one of the choices.';

  @override
  String get cfieldErrorRange => 'Use a rating from 1 to 5.';

  @override
  String get cfieldErrorShape => 'That value is not valid for this field.';

  @override
  String cfieldRatingStar(int stars, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars',
      one: '$stars star',
    );
    return '$_temp0 for $name';
  }

  @override
  String get cfieldLocationHint => 'Address or place name';

  @override
  String get cfieldLatitude => 'Latitude';

  @override
  String get cfieldLongitude => 'Longitude';

  @override
  String get cfieldErrorLocation =>
      'Enter an address, and both coordinates or neither.';

  @override
  String get cfieldOpenInMaps => 'Open in maps';

  @override
  String get cfieldOpenInMapsNone => 'Enter a location first.';

  @override
  String get cfieldMapFailed => 'No app could open that place.';

  @override
  String cfieldButtonClicks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pressed $count times',
      one: 'Pressed once',
      zero: 'Not pressed yet',
    );
    return '$_temp0';
  }

  @override
  String cfieldButtonBroken(String name) {
    return 'The button \"$name\" is not set up. Edit the field to fix it.';
  }

  @override
  String get cfieldButtonDoneComplete => 'Task completed.';

  @override
  String get cfieldButtonDoneDuplicate => 'Task duplicated.';

  @override
  String cfieldButtonDoneNotify(String label) {
    return '$label pressed. Do not forget this one.';
  }

  @override
  String get cfieldButtonDoneLog => 'Press counted.';

  @override
  String get cfieldClockPick => 'Pick a city';

  @override
  String get cfieldClockClear => 'Remove the clock';

  @override
  String cfieldClockUnknown(String zone) {
    return 'The time zone $zone is not known on this device.';
  }

  @override
  String cfieldClockNow(String city, String time, String day, String delta) {
    return '$city: $time, $day. $delta';
  }

  @override
  String get cfieldClockSame => 'Same time as here';

  @override
  String cfieldClockAhead(String amount) {
    return '$amount ahead of here';
  }

  @override
  String cfieldClockBehind(String amount) {
    return '$amount behind here';
  }

  @override
  String cfieldClockHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '$hours hour',
    );
    return '$_temp0';
  }

  @override
  String cfieldClockMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String cfieldClockHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get peopleRowTitle => 'People';

  @override
  String get peopleRowBody => 'The people tasks can be given to';

  @override
  String get peopleKeywords =>
      'people assignees assign owner team members avatar';

  @override
  String get peopleTitle => 'People';

  @override
  String get peopleBack => 'Back to Settings';

  @override
  String get peopleIntro =>
      'Tasks can be given to a person from this list. Deleting a person keeps their tasks and leaves them unassigned.';

  @override
  String get peopleEmptyTitle => 'No people yet';

  @override
  String get peopleEmptyBody =>
      'Add the people you hand work to, then give a task to one of them from its details. You can filter the task list by person.';

  @override
  String get peopleAdd => 'Add a person';

  @override
  String get peopleAddTitle => 'Add a person';

  @override
  String get peopleEditTitle => 'Edit person';

  @override
  String get peopleNameLabel => 'Name';

  @override
  String get peopleAvatarLabel => 'Avatar';

  @override
  String get peopleAvatarHelp =>
      'One emoji or a few letters. Leave empty to use their initial.';

  @override
  String get peopleOptional => 'Optional';

  @override
  String get peopleSave => 'Save';

  @override
  String get peopleCancel => 'Cancel';

  @override
  String get peopleSaving => 'Saving';

  @override
  String get peopleSaveFailed =>
      'That could not be saved. Nothing was changed.';

  @override
  String peopleTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
      zero: 'No tasks',
    );
    return '$_temp0';
  }

  @override
  String peopleEdit(String name) {
    return 'Edit $name';
  }

  @override
  String peopleDelete(String name) {
    return 'Delete $name';
  }

  @override
  String peopleDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get peopleDeleteMessage =>
      'Their tasks stay and become unassigned. You can undo this right after.';

  @override
  String get peopleDeleteUnassigned => 'Tasks left unassigned';

  @override
  String get peopleDeleteConfirm => 'Delete person';

  @override
  String peopleDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String get peopleErrorNameRequired => 'Give the person a name.';

  @override
  String peopleErrorNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String peopleErrorNameTaken(String name) {
    return '$name is already in the list.';
  }

  @override
  String get peoplePanelTitle => 'People and effort';

  @override
  String get peopleAssigneeLabel => 'Assigned to';

  @override
  String get peopleUnassignedOption => 'Nobody';

  @override
  String get peopleNone => 'Nothing to pick';

  @override
  String get peopleNewHint => 'Add a person and assign';

  @override
  String get peopleNewAdd => 'Add';

  @override
  String get peopleManage => 'Manage people';

  @override
  String get peopleAssigned => 'Task assigned.';

  @override
  String get peopleUnassigned => 'Task unassigned.';

  @override
  String get peopleAssignFailed => 'That could not be saved. It was put back.';

  @override
  String get peoplePointsLabel => 'Story points';

  @override
  String get peoplePointsNone => 'Not estimated';

  @override
  String peoplePointsSet(int points) {
    return 'Story points set to $points.';
  }

  @override
  String get peoplePointsCleared => 'Story points cleared.';

  @override
  String get peoplePointsFailed =>
      'The story points could not be saved. They were put back.';

  @override
  String peopleVotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes',
      one: '1 vote',
      zero: 'No votes',
    );
    return '$_temp0';
  }

  @override
  String get peopleVoteAdd => 'Vote for this task';

  @override
  String get peopleVoteRemove => 'Take my vote back';

  @override
  String get peopleVoteAdded => 'Vote added.';

  @override
  String get peopleVoteRemoved => 'Vote taken back.';

  @override
  String get peopleVoteFailed =>
      'The vote could not be saved. It was put back.';

  @override
  String get peopleSortByVotes => 'Most votes first';

  @override
  String get galleryViewName => 'Gallery';

  @override
  String get galleryFieldYes => 'Yes';

  @override
  String galleryFieldRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '$count star',
    );
    return '$_temp0';
  }

  @override
  String galleryFieldLine(String name, String value) {
    return '$name: $value';
  }

  @override
  String get tfilesViewName => 'Files';

  @override
  String get tfilesKindImage => 'Images';

  @override
  String get tfilesKindDocument => 'Documents';

  @override
  String get tfilesKindAudio => 'Audio';

  @override
  String get tfilesKindVideo => 'Video';

  @override
  String get tfilesKindOther => 'Other';

  @override
  String get tfilesEmptyTitle => 'Files on tasks are not available yet';

  @override
  String get tfilesEmptyBody =>
      'This view will list the files attached to your tasks. Attaching a file to a task is not built yet, so there is nothing to show. Your tasks and their data are not affected.';

  @override
  String get tfilesNoResultsTitle => 'No files of this type';

  @override
  String tfilesNoResults(String kind) {
    return 'No $kind are attached to any task.';
  }

  @override
  String get tfilesClearFilter => 'Show all files';

  @override
  String tfilesFilterAll(int count) {
    return 'All ($count)';
  }

  @override
  String tfilesFilterKind(String kind, int count) {
    return '$kind ($count)';
  }

  @override
  String get tfilesPickOne => 'Pick a file to see its details.';

  @override
  String tfilesRowLabel(String name, String task, String size) {
    return '$name, on $task, $size';
  }

  @override
  String get tfilesPendingBadge => 'Not here yet';

  @override
  String get tfilesPendingBody =>
      'This file has not arrived on this device yet. It appears here once it has synced.';

  @override
  String get tfilesOpenTask => 'Open the task';

  @override
  String get eisenLink => 'Eisenhower matrix';

  @override
  String get eisenPaletteCommand => 'Go to the Eisenhower matrix';

  @override
  String get eisenTitle => 'Eisenhower matrix';

  @override
  String get eisenIntro =>
      'Open tasks sorted by urgency and importance. Priority decides importance and the due date decides urgency, so moving a task changes one or both.';

  @override
  String get eisenDoNow => 'Do now';

  @override
  String get eisenDoNowHint => 'Urgent and important';

  @override
  String get eisenSchedule => 'Schedule';

  @override
  String get eisenScheduleHint => 'Important, not urgent';

  @override
  String get eisenDelegate => 'Delegate';

  @override
  String get eisenDelegateHint => 'Urgent, not important';

  @override
  String get eisenEliminate => 'Eliminate';

  @override
  String get eisenEliminateHint => 'Neither urgent nor important';

  @override
  String get eisenProjectLabel => 'Project';

  @override
  String get eisenAllProjects => 'All projects';

  @override
  String get eisenNoProjects => 'Nothing to pick';

  @override
  String get eisenRules => 'Quadrant rules';

  @override
  String get eisenEmptyTitle => 'No open tasks to sort';

  @override
  String get eisenEmptyBody =>
      'The matrix sorts the tasks you still have to do. Add a task with a priority and a due date and it lands in a quadrant.';

  @override
  String get eisenEmptyAction => 'Go to Tasks';

  @override
  String get eisenQuadrantEmpty => 'Nothing here.';

  @override
  String eisenCountLabel(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
      zero: 'no tasks',
    );
    return '$name, $_temp0';
  }

  @override
  String eisenTaskMenu(String title) {
    return 'Actions for $title';
  }

  @override
  String get eisenTaskMenuLabel => 'Task actions';

  @override
  String get eisenMoveTo => 'Move to';

  @override
  String eisenMovedTo(String title, String quadrant) {
    return 'Moved \"$title\" to $quadrant.';
  }

  @override
  String get eisenMoveFailed =>
      'That move could not be saved. The task was put back.';

  @override
  String get eisenMoveStale =>
      'That task changed somewhere else, so it was not moved. Look at it again.';

  @override
  String get eisenRulesTitle => 'Quadrant rules';

  @override
  String get eisenRulesBody =>
      'Choose what counts as important and as urgent. Tasks are sorted again at once.';

  @override
  String get eisenImportantLabel => 'Important from';

  @override
  String eisenImportantOption(String priority) {
    return '$priority and above';
  }

  @override
  String get eisenUrgentLabel => 'Urgent when due within';

  @override
  String eisenUrgentOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
      zero: 'Today or overdue',
    );
    return '$_temp0';
  }

  @override
  String get eisenSave => 'Save';

  @override
  String get eisenCancel => 'Cancel';

  @override
  String get eisenSaving => 'Saving';

  @override
  String get eisenRulesFailed =>
      'The rules could not be saved. Nothing was changed.';

  @override
  String get sprintLink => 'Sprints';

  @override
  String get sprintPaletteCommand => 'Go to Sprints';

  @override
  String get sprintTitle => 'Sprints';

  @override
  String get sprintNew => 'New sprint';

  @override
  String get sprintNewTitle => 'New sprint';

  @override
  String get sprintEditTitle => 'Edit sprint';

  @override
  String get sprintEmptyTitle => 'No sprints yet';

  @override
  String get sprintEmptyBody =>
      'A sprint is a short, fixed stretch of time, usually one or two weeks, with a chosen set of tasks to finish in it. Plan one, start it, and watch the burndown to see whether you are on pace. When it ends, decide what happens to anything unfinished.';

  @override
  String get sprintPickOne => 'Pick a sprint to see its tasks and numbers.';

  @override
  String get sprintBackToList => 'All sprints';

  @override
  String get sprintPhasesLabel => 'Sprint phase';

  @override
  String get sprintPhasePlanned => 'Planning';

  @override
  String get sprintPhaseActive => 'Active';

  @override
  String get sprintPhaseCompleted => 'Completed';

  @override
  String sprintTabLabel(String phase, int count) {
    return '$phase ($count)';
  }

  @override
  String get sprintTabEmptyPlanned =>
      'No sprint is being planned. Create one to start choosing tasks.';

  @override
  String get sprintTabEmptyActive =>
      'No sprint is running. Start a planned one.';

  @override
  String get sprintTabEmptyCompleted => 'No sprint has finished yet.';

  @override
  String sprintDates(String start, String end) {
    return '$start to $end';
  }

  @override
  String sprintTileNumbers(int done, int tasks, int donePoints, int points) {
    return '$done of $tasks tasks, $donePoints of $points points';
  }

  @override
  String sprintStats(int done, int tasks, int donePoints, int points) {
    return '$done of $tasks tasks done, $donePoints of $points story points done.';
  }

  @override
  String sprintDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String sprintOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Ended $days days ago',
      one: 'Ended 1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get sprintStart => 'Start sprint';

  @override
  String get sprintComplete => 'Complete sprint';

  @override
  String get sprintEdit => 'Edit';

  @override
  String get sprintDelete => 'Delete';

  @override
  String get sprintCancel => 'Cancel';

  @override
  String get sprintSave => 'Save';

  @override
  String get sprintSaving => 'Saving the sprint';

  @override
  String get sprintSaveFailed =>
      'The sprint could not be saved. Nothing was changed.';

  @override
  String get sprintWriteFailed =>
      'That change could not be saved. It was put back.';

  @override
  String sprintStartBlocked(String name) {
    return 'Only one sprint can be active. Complete \"$name\" first.';
  }

  @override
  String get sprintStartNotPlanned =>
      'Only a sprint that is being planned can start.';

  @override
  String sprintStarted(String name) {
    return '\"$name\" started.';
  }

  @override
  String get sprintNameLabel => 'Name';

  @override
  String get sprintGoalLabel => 'Goal';

  @override
  String get sprintOptional => 'Optional';

  @override
  String get sprintStartLabel => 'Starts';

  @override
  String get sprintEndLabel => 'Ends';

  @override
  String get sprintErrorNameRequired => 'Give the sprint a name.';

  @override
  String sprintErrorNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String get sprintErrorDatesRequired => 'Choose a start and an end date.';

  @override
  String get sprintErrorEndBeforeStart =>
      'A sprint cannot end before it starts.';

  @override
  String sprintCompleteTitle(String name) {
    return 'Complete \"$name\"?';
  }

  @override
  String get sprintCompleteAllDone => 'Every task in this sprint is finished.';

  @override
  String sprintCompleteUnfinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks are not finished. What should happen to them?',
      one: '1 task is not finished. What should happen to it?',
    );
    return '$_temp0';
  }

  @override
  String get sprintCarryLabel => 'Unfinished tasks';

  @override
  String get sprintCarryNext => 'Move them to a planned sprint';

  @override
  String get sprintCarryNoNext => 'There is no planned sprint to move them to.';

  @override
  String get sprintCarryTarget => 'Move to';

  @override
  String get sprintNoneToPick => 'No planned sprint';

  @override
  String get sprintCarryBacklog =>
      'Take them out of the sprint (back to the backlog)';

  @override
  String get sprintCarryLeave => 'Leave them in this sprint, unfinished';

  @override
  String get sprintCompleteConfirm => 'Complete sprint';

  @override
  String get sprintCompleteFailed =>
      'The sprint could not be completed. Nothing was changed.';

  @override
  String sprintCompleted(String name) {
    return '\"$name\" completed.';
  }

  @override
  String sprintDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get sprintDeleteMessage =>
      'The tasks stay; only the sprint and its list go. You can undo this right after.';

  @override
  String get sprintDeleteMemberships => 'Tasks taken out of the sprint';

  @override
  String get sprintDeleteConfirm => 'Delete sprint';

  @override
  String sprintDeleted(String name) {
    return 'Deleted \"$name\".';
  }

  @override
  String get sprintBurndownTitle => 'Burndown';

  @override
  String get sprintVelocityTitle => 'Velocity';

  @override
  String get sprintTasksTitle => 'Tasks';

  @override
  String get sprintAddTasks => 'Add tasks';

  @override
  String get sprintTasksEmpty => 'No tasks yet. Add some from your open tasks.';

  @override
  String sprintTasksAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count tasks.',
      one: 'Added 1 task.',
    );
    return '$_temp0';
  }

  @override
  String sprintTaskRemoved(String title) {
    return 'Removed \"$title\" from the sprint.';
  }

  @override
  String sprintRemoveTask(String title) {
    return 'Remove $title from the sprint';
  }

  @override
  String sprintPointsFor(String title) {
    return 'Story points for $title';
  }

  @override
  String sprintPointsOption(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points points',
      one: '$points point',
    );
    return '$_temp0';
  }

  @override
  String get sprintVelocityEmpty =>
      'Complete a sprint to see how much you deliver in one.';

  @override
  String sprintVelocityRow(String name, int done, int committed) {
    return '$name: $done of $committed points';
  }

  @override
  String sprintVelocityAverage(String points) {
    return 'Average of the last three sprints: $points points.';
  }

  @override
  String get sprintPickTitle => 'Add tasks';

  @override
  String get sprintPickBody => 'Open tasks that are not in another sprint.';

  @override
  String get sprintPickSearch => 'Search tasks';

  @override
  String get sprintPickClear => 'Clear search';

  @override
  String get sprintPickEmpty => 'Every open task is already in a sprint.';

  @override
  String get sprintPickNoMatch => 'No task matches.';

  @override
  String sprintPickRow(String title, int points) {
    return '$title ($points points)';
  }

  @override
  String sprintPickAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count tasks',
      one: 'Add 1 task',
      zero: 'Add',
    );
    return '$_temp0';
  }

  @override
  String get sprintUnitPoints => 'points';

  @override
  String get sprintUnitTasks => 'tasks';

  @override
  String get sprintLegendActual => 'Remaining';

  @override
  String get sprintLegendIdeal => 'Ideal pace';

  @override
  String get sprintChartNone => 'There are no days to chart.';

  @override
  String sprintChartNotStarted(int total, String unit) {
    return 'The sprint has not started. $total $unit to do.';
  }

  @override
  String sprintChartSummary(int remaining, int total, String unit, int ideal) {
    return '$remaining of $total $unit remain; an even pace would leave $ideal.';
  }

  @override
  String get ganttViewName => 'Timeline';

  @override
  String get ganttTitle => 'Roadmap';

  @override
  String get ganttProjectsLink => 'Projects';

  @override
  String get ganttScaleLabel => 'Scale';

  @override
  String ganttScaleButton(String scale) {
    return 'Scale: $scale';
  }

  @override
  String get ganttScaleDay => 'Day';

  @override
  String get ganttScaleWeek => 'Week';

  @override
  String get ganttScaleMonth => 'Month';

  @override
  String get ganttScaleQuarter => 'Quarter';

  @override
  String ganttQuarter(int quarter) {
    return 'Q $quarter';
  }

  @override
  String get ganttGroupBy => 'Group by';

  @override
  String ganttGroupButton(String group) {
    return 'Group: $group';
  }

  @override
  String get ganttGroupNone => 'No grouping';

  @override
  String get ganttGroupProject => 'Project';

  @override
  String get ganttGroupArea => 'Area';

  @override
  String get ganttNoProject => 'No project';

  @override
  String get ganttNoArea => 'No area';

  @override
  String get ganttCriticalPath => 'Show critical path';

  @override
  String get ganttLegend =>
      'Bar colour shows status. The filled part shows progress. The vertical line is today.';

  @override
  String get ganttArrowsFailed =>
      'Dependency arrows could not be loaded. The bars are still shown.';

  @override
  String ganttCycleNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks are part of circular dependencies.',
      one: '1 task is part of a circular dependency.',
    );
    return '$_temp0';
  }

  @override
  String get ganttEmptyTitle => 'No dated tasks to plot';

  @override
  String get ganttEmptyMessage =>
      'Give a task a start or due date and it appears here as a bar.';

  @override
  String ganttSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bars',
      one: '1 bar',
    );
    return '$_temp0';
  }

  @override
  String ganttBarLabel(String title, String start, String end) {
    return '$title, $start to $end';
  }

  @override
  String get ganttBarCritical => 'On the critical path';

  @override
  String ganttGroupLabel(int count, String label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$label, $_temp0';
  }

  @override
  String get ganttActionEarlier => 'Move one day earlier';

  @override
  String get ganttActionLater => 'Move one day later';

  @override
  String get ganttActionLonger => 'End one day later';

  @override
  String get ganttActionShorter => 'End one day earlier';

  @override
  String get ganttReschedule => 'Reschedule';

  @override
  String ganttRescheduleTitle(String title) {
    return 'Reschedule $title';
  }

  @override
  String get ganttFieldStart => 'Start';

  @override
  String get ganttFieldDue => 'Due';

  @override
  String get ganttFieldDate => 'Date';

  @override
  String get ganttRangeError => 'The due date cannot be before the start date.';

  @override
  String get ganttSave => 'Save dates';

  @override
  String get ganttOpenTask => 'Open task';

  @override
  String get ganttOpenDependencies => 'Dependency graph';

  @override
  String ganttMoved(String title) {
    return 'Rescheduled $title';
  }

  @override
  String ganttMovedConflict(String title, String blocker) {
    return 'Rescheduled $title. It now overlaps $blocker, which it depends on.';
  }

  @override
  String ganttChangedElsewhere(String title) {
    return '$title was changed somewhere else. Nothing was moved.';
  }

  @override
  String get cvsZoomIn => 'Zoom in';

  @override
  String get cvsZoomOut => 'Zoom out';

  @override
  String get cvsFit => 'Fit everything on screen';

  @override
  String get cvsPrevious => 'Previous item';

  @override
  String get cvsNext => 'Next item';

  @override
  String cvsZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String get cvsMinimap => 'Overview map. Tap to move the view.';

  @override
  String get cvsMoveLeft => 'Move left';

  @override
  String get cvsMoveRight => 'Move right';

  @override
  String get cvsMoveUp => 'Move up';

  @override
  String get cvsMoveDown => 'Move down';

  @override
  String get cvsGrow => 'Make bigger';

  @override
  String get cvsShrink => 'Make smaller';

  @override
  String get cvsOpen => 'Open';

  @override
  String get cvsDelete => 'Delete';

  @override
  String get cvsLoading => 'Loading';

  @override
  String get cvsRetry => 'Try again';

  @override
  String get mmapViewName => 'Mind map';

  @override
  String get mmapCanvasLabel => 'Mind map of your tasks';

  @override
  String get mmapRoot => 'All tasks';

  @override
  String get mmapNoProject => 'No project';

  @override
  String get mmapEmptyTitle => 'Nothing to map';

  @override
  String get mmapEmptyMessage => 'Tasks you add appear here as branches.';

  @override
  String get mmapErrorTitle => 'The mind map did not load';

  @override
  String mmapSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes nodes',
      one: '1 node',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links links',
      one: '1 link',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String mmapNodeRoot(String title) {
    return '$title, all tasks';
  }

  @override
  String mmapNodeProject(String title) {
    return 'Project $title';
  }

  @override
  String mmapNodeTask(String title) {
    return 'Task $title';
  }

  @override
  String mmapNodeItem(String title) {
    return 'Checklist item $title';
  }

  @override
  String mmapNodeItemDone(String title) {
    return 'Checklist item $title, done';
  }

  @override
  String mmapNodeExpanded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count children shown',
      one: '1 child shown',
    );
    return '$_temp0';
  }

  @override
  String mmapNodeCollapsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count children hidden',
      one: '1 child hidden',
    );
    return '$_temp0';
  }

  @override
  String get mmapExpand => 'Expand';

  @override
  String get mmapCollapse => 'Collapse';

  @override
  String get mmapAddChild => 'Add child';

  @override
  String get mmapAddChildTitle => 'Add a task here';

  @override
  String get mmapAddChildHint => 'Task name';

  @override
  String get mmapCancel => 'Cancel';

  @override
  String get mmapClear => 'Clear search';

  @override
  String get mmapMoveTo => 'Move to…';

  @override
  String mmapMoveTitle(String title) {
    return 'Move $title under';
  }

  @override
  String get mmapMoveSearch => 'Search tasks';

  @override
  String get mmapMoveNone => 'No parent (top level)';

  @override
  String get mmapMoveNoMatch => 'No task matches.';

  @override
  String get mmapPickNodeFirst => 'Select a node first.';

  @override
  String get mmapPickTaskFirst => 'Select a task first.';

  @override
  String mmapMoved(String title) {
    return 'Moved $title';
  }

  @override
  String mmapCycleRefused(String title) {
    return '$title cannot go there: it would sit under itself.';
  }

  @override
  String get mmapRelationsFailed =>
      'Parent links could not be loaded. Tasks are shown without them.';

  @override
  String get mmapSaveImage => 'Save as image';

  @override
  String get mmapSaveImageTitle => 'Save the mind map as an image';

  @override
  String get mmapImageName => 'mind-map.png';

  @override
  String get mmapImageSaved => 'Image saved.';

  @override
  String get mmapImageFailed => 'The image could not be saved.';

  @override
  String get depgTitle => 'Dependencies';

  @override
  String get depgProjectsLink => 'Projects';

  @override
  String depgProjectButton(String name) {
    return 'Project: $name';
  }

  @override
  String get depgProjectMenu => 'Choose a project';

  @override
  String get depgNoProject => 'No project';

  @override
  String get depgNoTasksTitle => 'No tasks here';

  @override
  String get depgNoTasksMessage =>
      'Add tasks to this project, then say which ones wait for others.';

  @override
  String get depgEmptyTitle => 'No dependencies defined';

  @override
  String get depgEmptyMessage =>
      'A dependency says one task cannot start before another is done. Add one to see the order and the critical path.';

  @override
  String get depgAdd => 'Add dependency';

  @override
  String get depgLinksFailed => 'Dependency links could not be loaded.';

  @override
  String get depgCycleTitle => 'Circular dependency';

  @override
  String depgCycleMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count loops of tasks wait for each other, so no order is possible:',
      one: '1 loop of tasks wait for each other, so no order is possible:',
    );
    return '$_temp0';
  }

  @override
  String get depgCritical => 'Show critical path';

  @override
  String depgCriticalSummary(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Longest chain: $_temp0, $_temp1.';
  }

  @override
  String get depgCanvasLabel => 'Dependency graph';

  @override
  String get depgErrorTitle => 'The graph did not load';

  @override
  String depgSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes tasks',
      one: '1 task',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links dependencies',
      one: '1 dependency',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String depgNodeLabel(String title, String status) {
    return '$title, $status';
  }

  @override
  String depgNodeBlockedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'waits for $count tasks',
      one: 'waits for 1 task',
    );
    return '$_temp0';
  }

  @override
  String depgNodeBlocks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'blocks $count tasks',
      one: 'blocks 1 task',
    );
    return '$_temp0';
  }

  @override
  String get depgNodeCyclic => 'part of a circular dependency';

  @override
  String get depgNodeCritical => 'on the critical path';

  @override
  String get depgStatusCompleted => 'Completed';

  @override
  String get depgStatusInProgress => 'In progress';

  @override
  String get depgStatusPending => 'Pending';

  @override
  String get depgStatusNotStarted => 'Not started';

  @override
  String get depgStatusOnHold => 'On hold';

  @override
  String get depgStatusCancelled => 'Cancelled';

  @override
  String get depgBlockedByHeading => 'Waits for';

  @override
  String get depgBlocksHeading => 'Blocks';

  @override
  String get depgNone => 'None';

  @override
  String depgRemoveLabel(String title) {
    return 'Remove dependency on $title';
  }

  @override
  String get depgOpenTask => 'Open task';

  @override
  String get depgPickBlocked => 'Which task has to wait?';

  @override
  String depgPickBlocker(String title) {
    return 'What does $title wait for?';
  }

  @override
  String get depgSearch => 'Search tasks';

  @override
  String get depgClearSearch => 'Clear search';

  @override
  String get depgNoMatch => 'No task matches.';

  @override
  String depgAdded(String blocked, String blocker) {
    return '$blocked now waits for $blocker.';
  }

  @override
  String depgRemoved(String blocked, String blocker) {
    return '$blocked no longer waits for $blocker.';
  }

  @override
  String depgCycleRefused(String blocked, String blocker) {
    return '$blocked cannot wait for $blocker: $blocker already waits for it, directly or through other tasks.';
  }

  @override
  String get depgSameTask => 'A task cannot wait for itself.';

  @override
  String get depgRefused => 'That dependency could not be added.';

  @override
  String get wbTitle => 'Whiteboard';

  @override
  String get wbUntitled => 'Untitled board';

  @override
  String get wbBoardsLink => 'All boards';

  @override
  String get wbNewBoard => 'New board';

  @override
  String get wbNewBoardTitle => 'New whiteboard';

  @override
  String get wbBoardNameHint => 'Board name';

  @override
  String get wbCreate => 'Create';

  @override
  String get wbCancel => 'Cancel';

  @override
  String get wbSave => 'Save';

  @override
  String wbEdited(String date) {
    return 'Edited $date';
  }

  @override
  String get wbFirstTitle => 'No whiteboards yet';

  @override
  String get wbFirstMessage =>
      'A whiteboard holds notes, shapes, drawings and cards that point at your tasks. Make one to think something through.';

  @override
  String get wbGoneTitle => 'This board is gone';

  @override
  String get wbGoneMessage =>
      'It was deleted, perhaps on another device. Go back to the list of boards.';

  @override
  String get wbCanvasLabel => 'Whiteboard';

  @override
  String get wbEmptyTitle => 'An empty board';

  @override
  String get wbEmptyMessage =>
      'Add a note, a shape or a task card from the buttons above.';

  @override
  String get wbErrorTitle => 'The board did not load';

  @override
  String wbSummary(int elements, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      elements,
      locale: localeName,
      other: '$elements elements',
      one: '1 element',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links connectors',
      one: '1 connector',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get wbKindSticky => 'Note';

  @override
  String get wbKindText => 'Text';

  @override
  String get wbKindRectangle => 'Rectangle';

  @override
  String get wbKindRounded => 'Rounded box';

  @override
  String get wbKindEllipse => 'Ellipse';

  @override
  String get wbKindDiamond => 'Diamond';

  @override
  String get wbKindFrame => 'Frame';

  @override
  String get wbKindStroke => 'Drawing';

  @override
  String get wbKindConnector => 'Connector';

  @override
  String get wbKindCard => 'Task card';

  @override
  String get wbAddNote => 'Add note';

  @override
  String get wbAddText => 'Add text';

  @override
  String get wbAddShape => 'Add shape';

  @override
  String get wbLinkTask => 'Link a task';

  @override
  String get wbConnect => 'Connect to…';

  @override
  String get wbPenOn => 'Draw';

  @override
  String get wbPenOff => 'Stop drawing';

  @override
  String get wbColour => 'Colour';

  @override
  String get wbToneNeutral => 'Grey';

  @override
  String get wbToneGreen => 'Green';

  @override
  String get wbToneYellow => 'Yellow';

  @override
  String get wbToneBlue => 'Blue';

  @override
  String get wbToneRed => 'Red';

  @override
  String get wbFront => 'Bring to front';

  @override
  String get wbBack => 'Send to back';

  @override
  String get wbDuplicate => 'Duplicate';

  @override
  String get wbDelete => 'Delete';

  @override
  String get wbUndo => 'Undo';

  @override
  String get wbRedo => 'Redo';

  @override
  String get wbPickFirst => 'Select something on the board first.';

  @override
  String get wbSaveImage => 'Save as image';

  @override
  String get wbSaveImageTitle => 'Save the whiteboard as an image';

  @override
  String get wbImageName => 'whiteboard.png';

  @override
  String get wbImageSaved => 'Image saved.';

  @override
  String get wbImageFailed => 'The image could not be saved.';

  @override
  String get wbSaving => 'Saving…';

  @override
  String get wbSaved => 'Saved just now';

  @override
  String get wbNotSaved => 'Not saved. Your change is kept here.';

  @override
  String get wbRetry => 'Retry';

  @override
  String get wbSaveFailedToast => 'That change could not be saved.';

  @override
  String get wbChangedElsewhere =>
      'That was changed somewhere else first. Your change was not applied.';

  @override
  String get wbHistoryRefused =>
      'That step was skipped: the item was changed since.';

  @override
  String wbEditTitle(String kind) {
    return 'Edit $kind';
  }

  @override
  String get wbTextHint => 'Words';

  @override
  String wbConnectTitle(String from) {
    return 'Connect $from to';
  }

  @override
  String get wbConnectNone =>
      'There is nothing else on the board to connect to.';

  @override
  String get wbLinkTitle => 'Link a task';

  @override
  String get wbSearchTasks => 'Search tasks';

  @override
  String get wbClearSearch => 'Clear search';

  @override
  String get wbNoTask => 'No task matches.';

  @override
  String get wbTaskGone => 'Task not found';

  @override
  String get wbMoveUndo => 'Move';

  @override
  String get wbResizeUndo => 'Resize';

  @override
  String get wbEditUndo => 'Edit text';

  @override
  String get wbDuplicateUndo => 'Duplicate';

  @override
  String get wbElementsList => 'Element list';

  @override
  String get wbElementsListTitle => 'Elements on this board';

  @override
  String get wbElementsListEmpty => 'No elements on this board yet.';

  @override
  String wbElementPlace(String name, String x, String y, String w, String h) {
    return '$name, at $x, $y, size $w by $h';
  }

  @override
  String wbConnectorLine(String from, String to) {
    return 'Connector from $from to $to';
  }

  @override
  String get kgrTitle => 'Knowledge graph';

  @override
  String get kgrNotesLink => 'Notes';

  @override
  String get kgrEmptyTitle => 'No notes to connect yet';

  @override
  String get kgrEmptyMessage =>
      'Write a few notes and link them to each other, to tags or to tasks. The graph draws itself from those links.';

  @override
  String get kgrCanvasLabel => 'Knowledge graph';

  @override
  String get kgrNothingTitle => 'Nothing to show';

  @override
  String get kgrNothingMessage =>
      'Turn notes or tasks back on, or show everything.';

  @override
  String get kgrErrorTitle => 'The graph did not load';

  @override
  String kgrSummary(int nodes, int links, int orphans) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes nodes',
      one: '1 node',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links links',
      one: '1 link',
    );
    String _temp2 = intl.Intl.pluralLogic(
      orphans,
      locale: localeName,
      other: '$orphans without links',
      one: '1 without links',
    );
    return '$_temp0, $_temp1, $_temp2';
  }

  @override
  String kgrNodeNote(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links',
      one: '1 link',
    );
    return 'Note $title, $_temp0';
  }

  @override
  String kgrNodeTask(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links',
      one: '1 link',
    );
    return 'Task $title, $_temp0';
  }

  @override
  String get kgrSearchHint => 'Find a note or task';

  @override
  String get kgrSearchClear => 'Clear search';

  @override
  String get kgrFind => 'Find';

  @override
  String get kgrClusterBy => 'Group by';

  @override
  String kgrClusterButton(String cluster) {
    return 'Group: $cluster';
  }

  @override
  String get kgrClusterNone => 'No grouping';

  @override
  String get kgrClusterTag => 'Tag';

  @override
  String get kgrClusterFolder => 'Folder';

  @override
  String get kgrShowNotes => 'Show notes';

  @override
  String get kgrShowTasks => 'Show tasks';

  @override
  String get kgrOpen => 'Open';

  @override
  String get kgrNeighbours => 'Show neighbours';

  @override
  String get kgrShowAll => 'Show everything';

  @override
  String get kgrPickFirst => 'Select a note or task first.';

  @override
  String kgrLocalNote(int shown, int total) {
    return 'Showing $shown of $total nodes around the chosen one.';
  }

  @override
  String get kgrLegend =>
      'Lines show links in the text and to tasks, and notes that share a tag or a task. Dragging a node only moves it for now; the graph is drawn from your data.';

  @override
  String get anlTitle => 'Analytics';

  @override
  String get anlSubtitle =>
      'Insights from your tasks, habits, focus time and goals.';

  @override
  String get anlPeriodControl => 'Time period';

  @override
  String get anlPeriod7d => '7D';

  @override
  String get anlPeriod30d => '30D';

  @override
  String get anlPeriod90d => '90D';

  @override
  String get anlPeriod1y => '1Y';

  @override
  String get anlPeriodCustom => 'Custom';

  @override
  String anlRange(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.yMMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString to $endString';
  }

  @override
  String anlRangeShort(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString to $endString';
  }

  @override
  String anlDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String anlWeekOf(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Week of $dateString';
  }

  @override
  String anlMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String anlMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String anlHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String anlHour(int hour) {
    return '$hour:00';
  }

  @override
  String anlCountPercent(int count, int percent) {
    return '$count ($percent%)';
  }

  @override
  String get anlCustomTitle => 'Custom period';

  @override
  String get anlCustomStart => 'From';

  @override
  String get anlCustomEnd => 'To';

  @override
  String get anlCustomApply => 'Apply';

  @override
  String get anlCustomCancel => 'Cancel';

  @override
  String get anlCustomInvalid => 'The end date is before the start date.';

  @override
  String get anlChooseCharts => 'Choose charts';

  @override
  String get anlChooseTitle => 'Charts to show';

  @override
  String get anlChooseBody =>
      'Switch off the charts you do not need. The choice is kept on this device.';

  @override
  String get anlChooseShowAll => 'Show all';

  @override
  String get anlChooseDone => 'Done';

  @override
  String get anlAllHiddenTitle => 'Every chart is hidden';

  @override
  String get anlAllHiddenBody => 'Show the charts again to see your analytics.';

  @override
  String anlChartErrorTitle(String chart) {
    return '$chart could not be loaded';
  }

  @override
  String get anlChartErrorBody =>
      'The other charts are not affected. Try again.';

  @override
  String get anlNotEnoughTitle => 'Not enough data yet';

  @override
  String anlNotEnoughNeeds(String needs) {
    return 'This needs $needs.';
  }

  @override
  String get anlShowNumbers => 'Show the numbers';

  @override
  String get anlHideNumbers => 'Hide the numbers';

  @override
  String get anlScoreTitle => 'Productivity score';

  @override
  String anlScoreValue(int score) {
    return '$score out of 100';
  }

  @override
  String anlScorePartCompletion(int percent) {
    return 'Completion $percent%';
  }

  @override
  String anlScorePartOnTime(int percent) {
    return 'On time $percent%';
  }

  @override
  String anlScorePartFocus(int percent) {
    return 'Focus days $percent%';
  }

  @override
  String anlScoreUp(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'Up $points points on the previous $_temp0';
  }

  @override
  String anlScoreDown(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'Down $points points on the previous $_temp0';
  }

  @override
  String anlScoreSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'The same as the previous $_temp0';
  }

  @override
  String anlScoreNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'No score for the previous $_temp0 to compare with';
  }

  @override
  String get anlNeedsScore =>
      'tasks created or completed, or focus sessions, in this period';

  @override
  String anlDeltaUp(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'Up $percent% on the previous $_temp0';
  }

  @override
  String anlDeltaDown(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'Down $percent% on the previous $_temp0';
  }

  @override
  String anlDeltaSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'The same as the previous $_temp0';
  }

  @override
  String anlDeltaNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'No data in the previous $_temp0';
  }

  @override
  String get anlFigCompleted => 'Tasks completed';

  @override
  String get anlFigRate => 'Completion rate';

  @override
  String get anlFigRateNeeds => 'Needs a task created in this period';

  @override
  String get anlFigFocus => 'Focus time';

  @override
  String get anlFigHabits => 'Habit consistency';

  @override
  String get anlFigHabitsNeeds => 'Schedule a habit day to see this';

  @override
  String get anlFigStreak => 'Active streak';

  @override
  String get anlFigNone => 'None yet';

  @override
  String anlFigDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String anlFigLongest(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Longest $_temp0';
  }

  @override
  String get anlTrendTitle => 'Tasks created and completed';

  @override
  String get anlVelocityTitle => 'Weekly velocity';

  @override
  String get anlVelocitySubtitle => 'Tasks completed per week, last 12 weeks';

  @override
  String get anlStatusTitle => 'Tasks by status';

  @override
  String get anlPriorityTitle => 'Tasks by priority';

  @override
  String get anlTimePriorityTitle => 'Time per priority';

  @override
  String get anlTimePrioritySubtitle => 'Average time spent per task';

  @override
  String get anlEstimatesTitle => 'Estimates against time spent';

  @override
  String get anlHeatTitle => 'When you finish tasks';

  @override
  String get anlHeatSubtitle => 'Completions by weekday and hour of the day';

  @override
  String get anlBurndownTitle => 'Open tasks';

  @override
  String get anlBurndownSubtitle => 'Open tasks at the end of each day';

  @override
  String get anlTimeProjectTitle => 'Time per project';

  @override
  String get anlTimeAreaTitle => 'Time per area';

  @override
  String get anlFocusTitle => 'Focus time';

  @override
  String get anlHabitsTitle => 'Habit completion';

  @override
  String get anlMoodTitle => 'Mood and productivity';

  @override
  String get anlMoodSubtitle => 'One point per day with a mood log';

  @override
  String get anlGoalsTitle => 'Goal progress';

  @override
  String anlMonthlyTitle(String month) {
    return 'Monthly report: $month';
  }

  @override
  String get anlMonthlyChooserName => 'Monthly report';

  @override
  String get anlNeedsTrend =>
      'tasks created or completed in at least two separate parts of this period';

  @override
  String get anlNeedsVelocity =>
      'at least one task completed in the last 12 weeks';

  @override
  String get anlNeedsStatus =>
      'at least one task created, due or completed in this period';

  @override
  String get anlNeedsPriority =>
      'at least one task with a priority in this period';

  @override
  String get anlNeedsTimePriority =>
      'time tracked on tasks that have a priority';

  @override
  String get anlNeedsEstimates =>
      'tasks with both an estimate and tracked time';

  @override
  String get anlNeedsHeat =>
      'at least 5 completed tasks with a recorded time of day';

  @override
  String get anlNeedsBurndown => 'at least one open task in this period';

  @override
  String get anlNeedsTimeProject =>
      'tracked time in this period that is assigned to a project';

  @override
  String get anlNeedsTimeArea =>
      'tracked time in this period that is assigned to an area';

  @override
  String get anlNeedsFocus =>
      'at least one finished focus session in this period';

  @override
  String get anlNeedsHabits =>
      'at least one scheduled habit day in this period';

  @override
  String get anlNeedsMood =>
      'at least 3 days with a mood log and either focus time or a completed task';

  @override
  String get anlNeedsGoals =>
      'a goal with a key result, in a quarter that has started';

  @override
  String anlNeedsMonthly(String month) {
    return 'some activity in $month';
  }

  @override
  String get anlLegendCreated => 'Created';

  @override
  String get anlLegendCompleted => 'Completed';

  @override
  String get anlLegendRemaining => 'Open tasks';

  @override
  String get anlLegendIdeal => 'Ideal pace';

  @override
  String get anlLegendOver => 'Took longer than estimated';

  @override
  String get anlLegendOnTrack => 'About as estimated';

  @override
  String get anlLegendUnder => 'Faster than estimated';

  @override
  String get anlNoProject => 'No project';

  @override
  String get anlNoArea => 'No area';

  @override
  String get anlHabitGone => 'A deleted habit';

  @override
  String anlTrendSummary(int created, int completed, int rate) {
    return 'Created $created and completed $completed tasks. Of the tasks created in this period, $rate% are completed.';
  }

  @override
  String anlTrendRow(int created, int completed) {
    return '$created created, $completed completed';
  }

  @override
  String anlVelocitySummary(String average, int current) {
    return 'An average of $average tasks a week; $current so far this week.';
  }

  @override
  String anlStatusSummary(int total, String breakdown) {
    return '$total tasks: $breakdown.';
  }

  @override
  String anlTimePriorityRow(String average, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$average on average, $_temp0';
  }

  @override
  String anlEstimatesSummary(
      int total, String estimated, String spent, int accuracy) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total tasks',
      one: '1 task',
    );
    return '$_temp0 with an estimate: $estimated planned, $spent spent, accuracy $accuracy%.';
  }

  @override
  String get anlEstimatesVariance => 'Time spent against estimate';

  @override
  String get anlEstimatesNoVariance => 'Exactly as estimated';

  @override
  String anlEstimatesOver(String time) {
    return '$time over';
  }

  @override
  String anlEstimatesUnder(String time) {
    return '$time under';
  }

  @override
  String anlHeatSummary(int total, String day, String hour) {
    return '$total tasks completed. Most on $day, around $hour.';
  }

  @override
  String anlBurndownSummary(int first, int last) {
    return 'Open tasks went from $first to $last over the period.';
  }

  @override
  String anlBurndownRow(int remaining, int ideal) {
    return '$remaining open, ideal $ideal';
  }

  @override
  String anlFocusSummary(String total, int sessions, int days, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions',
      one: '1 session',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$total of focus in $_temp0 over $_temp1, $average per session.';
  }

  @override
  String get anlFocusTotal => 'Total focus time';

  @override
  String get anlFocusSessions => 'Sessions';

  @override
  String get anlFocusActiveDays => 'Days with focus';

  @override
  String get anlFocusAverageDay => 'Average on a day with focus';

  @override
  String get anlFocusBestDay => 'Best day';

  @override
  String get anlFocusBestWeekday => 'Best weekday';

  @override
  String anlHabitRow(int percent, int done, int eligible) {
    return '$percent% ($done of $eligible)';
  }

  @override
  String anlHabitsSummary(int percent, int done, int eligible) {
    return '$percent% of scheduled habit days done: $done of $eligible. Skipped days are left out.';
  }

  @override
  String get anlMoodStrongPositive =>
      'Mood and productivity rise together strongly';

  @override
  String get anlMoodModeratePositive =>
      'Mood and productivity tend to rise together';

  @override
  String get anlMoodWeak => 'Mood and productivity show little link';

  @override
  String get anlMoodModerateNegative =>
      'Productivity tends to be higher on lower-mood days';

  @override
  String get anlMoodStrongNegative =>
      'Productivity is strongly higher on lower-mood days';

  @override
  String anlMoodSummary(String strength, String r, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$strength (correlation $r) across $_temp0.';
  }

  @override
  String anlMoodRow(int mood, int productivity, String focus, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tasks',
      one: '1 task',
    );
    return 'Mood $mood, score $productivity ($focus focus, $_temp0)';
  }

  @override
  String get anlGoalOnTrack => 'on track';

  @override
  String get anlGoalBehind => 'behind';

  @override
  String anlGoalRow(int percent, String state) {
    return '$percent%, $state';
  }

  @override
  String anlGoalDetail(int progress, int time, int projected, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$progress% done, $time% of the time used, heading for $projected%, $_temp0 left';
  }

  @override
  String get anlMonthlyCreated => 'Tasks created';

  @override
  String get anlMonthlyCompleted => 'Tasks completed';

  @override
  String get anlMonthlyFocus => 'Focus';

  @override
  String anlMonthlyFocusValue(String time, int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions',
      one: '1 session',
    );
    return '$time in $_temp0';
  }

  @override
  String get anlMonthlyMood => 'Average mood';

  @override
  String anlMonthlyMoodValue(String average, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$average over $_temp0';
  }

  @override
  String get anlMonthlyHabits => 'Habits done';

  @override
  String anlMonthlyCategory(String category) {
    return 'Category: $category';
  }

  @override
  String anlMonthlySummary(int completed, int created) {
    return '$completed tasks completed and $created created.';
  }

  @override
  String anlSpokenFigure(String label, String value) {
    return '$label: $value';
  }

  @override
  String anlSpokenFigureNote(String label, String value, String note) {
    return '$label: $value. $note';
  }

  @override
  String anlSpokenScore(
      String title, String score, String parts, String compare) {
    return '$title: $score. $parts. $compare';
  }

  @override
  String get anlActivityLink => 'Activity log';

  @override
  String get anlPaletteCommand => 'Analytics';

  @override
  String get actlogTitle => 'Activity log';

  @override
  String get actlogSubtitle =>
      'What you created, completed, changed, deleted and restored on this device.';

  @override
  String get actlogCreated => 'Created';

  @override
  String get actlogCompleted => 'Completed';

  @override
  String get actlogUpdated => 'Updated';

  @override
  String get actlogDeleted => 'Deleted';

  @override
  String get actlogRestored => 'Restored';

  @override
  String get actlogTypeTask => 'Task';

  @override
  String get actlogTypeHabit => 'Habit';

  @override
  String get actlogTypeProject => 'Project';

  @override
  String get actlogTypeSprint => 'Sprint';

  @override
  String get actlogTypeOther => 'Item';

  @override
  String get actlogRangeLabel => 'How far back';

  @override
  String get actlogRange7 => '7 days';

  @override
  String get actlogRange30 => '30 days';

  @override
  String get actlogRange90 => '90 days';

  @override
  String get actlogRangeAll => 'All';

  @override
  String get actlogSearchHint => 'Search by name';

  @override
  String get actlogSearchClear => 'Clear search';

  @override
  String actlogChipCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String actlogTotal(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total entries',
      one: '1 entry',
      zero: 'No entries',
    );
    return '$_temp0';
  }

  @override
  String get actlogEmptyTitle => 'No activity recorded';

  @override
  String get actlogEmptyBody =>
      'When you create, complete, change or delete a task, a line appears here.';

  @override
  String get actlogEmptyAction => 'Go to Tasks';

  @override
  String get actlogNoMatchTitle => 'No entries match';

  @override
  String get actlogNoMatchBody =>
      'Change the filters or the search to see more.';

  @override
  String get actlogClearFilters => 'Clear filters';

  @override
  String actlogTruncated(int limit) {
    return 'Showing the newest $limit entries. Choose a shorter range to see the rest.';
  }

  @override
  String get actlogToday => 'Today';

  @override
  String get actlogYesterday => 'Yesterday';

  @override
  String actlogDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String actlogDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String actlogRow(String action, String type) {
    return '$action · $type';
  }

  @override
  String actlogTime(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String get actlogUntitled => 'Untitled';

  @override
  String get actlogGone => 'No longer exists';

  @override
  String actlogSpoken(String action, String type, String name, String time) {
    return '$action $type $name, $time';
  }

  @override
  String actlogSpokenGone(
      String action, String type, String name, String time) {
    return '$action $type $name, $time. No longer exists.';
  }

  @override
  String get actlogClearOld => 'Clear old entries';

  @override
  String get actlogClearTitle => 'Clear old entries';

  @override
  String get actlogClearBody =>
      'Removes entries from the log. The tasks, habits and projects they mention are not touched. This cannot be undone.';

  @override
  String get actlogClearAge => 'Older than';

  @override
  String actlogClearDays(int days) {
    return '$days days';
  }

  @override
  String actlogClearCount(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries from before $dateString will be removed.',
      one: '1 entry from before $dateString will be removed.',
      zero: 'Nothing is older than $dateString.',
    );
    return '$_temp0';
  }

  @override
  String get actlogClearNothing => 'There are no entries that old.';

  @override
  String get actlogClearCancel => 'Cancel';

  @override
  String get actlogClearConfirm => 'Clear entries';

  @override
  String actlogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cleared $count entries.',
      one: 'Cleared 1 entry.',
    );
    return '$_temp0';
  }

  @override
  String get actlogPaletteCommand => 'Activity log';

  @override
  String get autoTitle => 'Automations';

  @override
  String get autoSubtitle =>
      'Rules that act on your tasks for you, and reminders that fire on a schedule.';

  @override
  String get autoPaletteCommand => 'Automations';

  @override
  String get autoTabsLabel => 'Automation sections';

  @override
  String get autoTabRules => 'Rules';

  @override
  String get autoTabScheduled => 'Scheduled';

  @override
  String get autoTabLogs => 'Run log';

  @override
  String get autoCancel => 'Cancel';

  @override
  String get autoSave => 'Save';

  @override
  String get autoSaving => 'Saving';

  @override
  String get autoNoOptions => 'No options';

  @override
  String get autoUnnamed => 'Unnamed rule';

  @override
  String get autoSampleTask => 'Sample task';

  @override
  String get autoNotifyDefaultBody => 'An automation rule ran.';

  @override
  String get autoTrigStatus => 'A task changes status';

  @override
  String get autoTrigDue => 'A due date arrives';

  @override
  String get autoTrigDaysBefore => 'Some days before a due date';

  @override
  String get autoTrigTime => 'A time of day';

  @override
  String get autoTrigCompleted => 'A task is completed';

  @override
  String get autoTrigCreated => 'A task is created';

  @override
  String get autoActKindPriority => 'Change the priority';

  @override
  String get autoActKindStatus => 'Change the status';

  @override
  String get autoActKindTag => 'Add a tag';

  @override
  String get autoActKindNotify => 'Send a notification';

  @override
  String get autoActKindCreate => 'Create a task';

  @override
  String get autoActKindSection => 'Move to a section';

  @override
  String get autoActKindArchive => 'Archive the task';

  @override
  String get autoFieldPriority => 'priority';

  @override
  String get autoFieldStatus => 'status';

  @override
  String get autoFieldCategory => 'category';

  @override
  String get autoFieldTags => 'tags';

  @override
  String get autoFieldDue => 'due date';

  @override
  String get autoFieldProject => 'project';

  @override
  String get autoFieldSection => 'section';

  @override
  String get autoFieldAssignee => 'assignee';

  @override
  String get autoOpIs => 'is';

  @override
  String get autoOpIsNot => 'is not';

  @override
  String get autoOpContains => 'contains';

  @override
  String get autoOpBefore => 'is before';

  @override
  String get autoOpAfter => 'is after';

  @override
  String get autoOpEmpty => 'is empty';

  @override
  String get autoOpNotEmpty => 'is set';

  @override
  String get autoAnyStatus => 'Any status';

  @override
  String get autoDaysEvery => 'Every day';

  @override
  String get autoDaysWeekdays => 'Every weekday';

  @override
  String get autoDaysWeekend => 'Every weekend';

  @override
  String autoDaysList(String days) {
    return 'Every $days';
  }

  @override
  String get autoSumStatusAny => 'When a task\'s status changes';

  @override
  String autoSumStatusFrom(String from) {
    return 'When a task\'s status changes from $from';
  }

  @override
  String autoSumStatusTo(String to) {
    return 'When a task\'s status changes to $to';
  }

  @override
  String autoSumStatusFromTo(String from, String to) {
    return 'When a task\'s status changes from $from to $to';
  }

  @override
  String get autoSumDue => 'When a task\'s due date arrives';

  @override
  String autoSumDaysBefore(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'When a task is due in $_temp0';
  }

  @override
  String autoSumTime(String days, String time) {
    return '$days at $time';
  }

  @override
  String get autoSumCompleted => 'When a task is completed';

  @override
  String get autoSumCreated => 'When a task is created';

  @override
  String autoCondIs(String field, String value) {
    return '$field is $value';
  }

  @override
  String autoCondIsNot(String field, String value) {
    return '$field is not $value';
  }

  @override
  String autoCondContains(String field, String value) {
    return '$field contains $value';
  }

  @override
  String autoCondBefore(String field, String value) {
    return '$field is before $value';
  }

  @override
  String autoCondAfter(String field, String value) {
    return '$field is after $value';
  }

  @override
  String autoCondEmpty(String field) {
    return '$field is empty';
  }

  @override
  String autoCondSet(String field) {
    return '$field is set';
  }

  @override
  String autoCondTagsInclude(String value) {
    return 'tags include $value';
  }

  @override
  String get autoCondNoTags => 'there are no tags';

  @override
  String get autoCondHasTags => 'there are tags';

  @override
  String get autoValToday => 'today';

  @override
  String autoValInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'in $n days',
      one: 'in 1 day',
    );
    return '$_temp0';
  }

  @override
  String autoValDaysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String autoActPriority(String value) {
    return 'set the priority to $value';
  }

  @override
  String autoActStatus(String value) {
    return 'set the status to $value';
  }

  @override
  String autoActTag(String tag) {
    return 'add the tag \"$tag\"';
  }

  @override
  String get autoActNotify => 'send a notification';

  @override
  String autoActNotifyMessage(String message) {
    return 'send a notification saying \"$message\"';
  }

  @override
  String autoActCreate(String title) {
    return 'create the task \"$title\"';
  }

  @override
  String autoActCreateDue(String title, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'create the task \"$title\" due in $_temp0';
  }

  @override
  String get autoActSection => 'move it to a section';

  @override
  String get autoActArchive => 'archive it';

  @override
  String get autoNoActionYet => '(no action yet)';

  @override
  String autoSumRule(String trigger, String actions) {
    return '$trigger, then $actions.';
  }

  @override
  String autoSumRuleIf(String trigger, String conditions, String actions) {
    return '$trigger, if $conditions, then $actions.';
  }

  @override
  String get autoAndJoin => ' and ';

  @override
  String autoJoinLast(String head, String last) {
    return '$head and $last';
  }

  @override
  String get autoIssueNameEmpty => 'Give the rule a name.';

  @override
  String autoIssueNameLong(int max) {
    return 'Keep the name to $max characters.';
  }

  @override
  String get autoIssueNoActions => 'Add at least one action.';

  @override
  String autoIssueTooManyActions(int max) {
    return 'A rule can have at most $max actions.';
  }

  @override
  String autoIssueTooManyConditions(int max) {
    return 'A rule can have at most $max conditions.';
  }

  @override
  String get autoIssueDays => 'Choose a number of days between 1 and 365.';

  @override
  String get autoIssueTime => 'Choose a time of day.';

  @override
  String get autoIssueWeekday => 'Weekdays are Monday to Sunday.';

  @override
  String get autoIssueSameStatus =>
      'From and to are the same status, so this would never change.';

  @override
  String get autoIssueTimeNeedsTask =>
      'A time of day has no task, so it cannot change one. Use \"Create a task\" or \"Send a notification\".';

  @override
  String get autoIssueTimeConditions =>
      'A time of day has no task to check, so it cannot have conditions.';

  @override
  String get autoIssueOpNotAllowed =>
      'A condition uses a comparison that does not apply to its field.';

  @override
  String get autoIssueValueMissing => 'Enter a value for the condition.';

  @override
  String get autoIssueValueInvalid =>
      'A condition has a value that is not valid for its field.';

  @override
  String get autoIssueActionParam =>
      'An action is missing what it needs: a tag or a title.';

  @override
  String get autoIssueDuplicate => 'The same action appears twice.';

  @override
  String get autoIssueConflict =>
      'Two actions set the same field to different values. The last one wins.';

  @override
  String get autoLoopSelfShort => 'This rule can set itself off.';

  @override
  String get autoLoopCycleShort =>
      'This rule can set off other rules that set it off again.';

  @override
  String get autoLoopTitle => 'This rule could loop';

  @override
  String autoLoopSelf(String name) {
    return '\"$name\" can set itself off: its action causes the event that starts it. It runs once and is stopped the second time, but it probably does not do what you intend.';
  }

  @override
  String autoLoopCycle(String names) {
    return 'These rules can set each other off in a circle: $names. Each runs once and the chain is stopped, but the result depends on which runs first.';
  }

  @override
  String get autoLoopAck =>
      'I understand this rule can set itself off and want to save it anyway';

  @override
  String get autoNeedAck =>
      'Tick that you understand the loop warning to save.';

  @override
  String get autoSkipDisabled => 'The rule is switched off.';

  @override
  String get autoSkipConditions => 'The task does not meet the conditions.';

  @override
  String get autoSkipDepth =>
      'Stopped: rules had already set each other off three times in a row.';

  @override
  String get autoSkipChain =>
      'Stopped: this rule had already run in this chain, which is what a loop looks like.';

  @override
  String get autoSkipEvent => 'This rule already ran for this event.';

  @override
  String get autoSkipRuleRate => 'This rule has run too often in a short time.';

  @override
  String get autoSkipRate => 'Rules have run too often in a short time.';

  @override
  String get autoSkipNoTask => 'The event has no task for the rule to act on.';

  @override
  String get autoHealthUnknown => 'No runs yet';

  @override
  String get autoHealthHealthy => 'Healthy';

  @override
  String get autoHealthDegraded => 'Some recent runs failed';

  @override
  String get autoHealthFailing => 'Failing';

  @override
  String autoHealthLine(String health) {
    return 'Health: $health';
  }

  @override
  String get autoStatusSuccess => 'Success';

  @override
  String get autoStatusFailed => 'Failed';

  @override
  String get autoNewRule => 'New rule';

  @override
  String get autoEmptyTitle => 'No rules yet';

  @override
  String get autoEmptyBody =>
      'A rule watches for something in your tasks and does something about it, so you do not have to. For example, tag every completed task, or raise the priority of a task the day before it is due.';

  @override
  String get autoEmptyExamples => 'Start from an example';

  @override
  String autoRulesCounts(int active, int failures) {
    String _temp0 = intl.Intl.pluralLogic(
      active,
      locale: localeName,
      other: '$active rules on',
      one: '1 rule on',
    );
    String _temp1 = intl.Intl.pluralLogic(
      failures,
      locale: localeName,
      other: '$failures failures in the last 7 days',
      one: '1 failure in the last 7 days',
      zero: 'no failures in the last 7 days',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String autoFailingTitle(String name) {
    return '\"$name\" keeps failing';
  }

  @override
  String get autoFailingBody =>
      'Its last three runs all failed. Look at the run log to see why, then fix or switch off the rule.';

  @override
  String get autoViewLogs => 'View the log';

  @override
  String get autoColRule => 'Rule';

  @override
  String get autoColRuns => 'Runs';

  @override
  String get autoColLastRun => 'Last run';

  @override
  String get autoColHealth => 'Health';

  @override
  String get autoNeverRan => 'Never run';

  @override
  String autoLastRun(DateTime date, DateTime time, String status) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString, $status';
  }

  @override
  String autoRunsLine(int count, String last) {
    return 'Runs: $count. Last run: $last';
  }

  @override
  String autoTestRule(String name) {
    return 'Test $name';
  }

  @override
  String autoEditRule(String name) {
    return 'Edit $name';
  }

  @override
  String autoDuplicateRule(String name) {
    return 'Duplicate $name';
  }

  @override
  String autoMoveUp(String name) {
    return 'Move $name up';
  }

  @override
  String autoMoveDown(String name) {
    return 'Move $name down';
  }

  @override
  String autoLogsOf(String name) {
    return 'Run log of $name';
  }

  @override
  String autoDeleteRule(String name) {
    return 'Delete $name';
  }

  @override
  String autoDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get autoDeleteBody =>
      'The rule stops running. Its run log stays. You can undo this for a short while.';

  @override
  String get autoDeleteConfirm => 'Delete';

  @override
  String autoDeleted(String name) {
    return 'Deleted \"$name\".';
  }

  @override
  String autoDuplicated(String name) {
    return 'Copied \"$name\". The copy is switched off until you turn it on.';
  }

  @override
  String get autoBuilderTitleNew => 'New rule';

  @override
  String get autoBuilderTitleEdit => 'Edit rule';

  @override
  String get autoBuilderSubtitle =>
      'Choose what starts the rule, what must be true, and what happens.';

  @override
  String get autoBuilderGoneTitle => 'This rule no longer exists';

  @override
  String get autoBuilderGoneBody =>
      'It was deleted, possibly on another device.';

  @override
  String get autoBuilderBack => 'Back to automations';

  @override
  String get autoName => 'Rule name';

  @override
  String get autoNameHint => 'For example: Tag finished tasks';

  @override
  String get autoEnabled => 'Enabled';

  @override
  String get autoSecTrigger => 'Trigger';

  @override
  String get autoSecTriggerHint => 'Choose what event starts this rule.';

  @override
  String get autoSecConditions => 'Conditions';

  @override
  String get autoSecConditionsHint => 'Only run when these are true. Optional.';

  @override
  String get autoSecActions => 'Actions';

  @override
  String get autoSecActionsHint => 'Choose what happens.';

  @override
  String get autoSecReview => 'Review';

  @override
  String autoStepLabel(int step, int total, String name) {
    return 'Step $step of $total: $name';
  }

  @override
  String get autoStepBack => 'Back';

  @override
  String get autoStepNext => 'Next';

  @override
  String get autoTriggerEvent => 'Event';

  @override
  String get autoTrigFrom => 'From status';

  @override
  String get autoTrigTo => 'To status';

  @override
  String get autoTrigDays => 'Days before the due date';

  @override
  String get autoTrigAt => 'Time';

  @override
  String get autoTrigOnDays => 'On these days';

  @override
  String get autoTrigDaysHint => 'No day chosen means every day.';

  @override
  String get autoTrigDueNote =>
      'Runs on the day a task\'s due date arrives, for tasks that are still open.';

  @override
  String get autoTrigCompletedNote =>
      'Runs when a task is marked completed, wherever it was made.';

  @override
  String get autoTrigCreatedNote =>
      'Runs when a task is created on this device.';

  @override
  String get autoCondNone =>
      'No conditions: the rule runs for every task the trigger finds.';

  @override
  String get autoCondTimeNote =>
      'A time of day has no task to check, so it cannot have conditions.';

  @override
  String get autoCondAdd => 'Add a condition';

  @override
  String get autoCondAnd => 'AND';

  @override
  String get autoCondField => 'Field';

  @override
  String get autoCondOperator => 'Comparison';

  @override
  String get autoCondValue => 'Value';

  @override
  String get autoCondRemove => 'Remove this condition';

  @override
  String get autoChooseProject => 'Choose a project';

  @override
  String get autoNoProjects => 'No projects yet';

  @override
  String get autoValAheadOption => 'In some days';

  @override
  String get autoValBehindOption => 'Some days ago';

  @override
  String get autoValDateOption => 'On a date';

  @override
  String get autoValDays => 'Number of days';

  @override
  String get autoActAdd => 'Add an action';

  @override
  String get autoActKind => 'Action';

  @override
  String get autoActRemove => 'Remove this action';

  @override
  String get autoActNoSections =>
      'Moving to a section is not available: this version has no sections.';

  @override
  String get autoActNeedsTask => 'A time of day has no task to change.';

  @override
  String get autoParamPriority => 'Priority';

  @override
  String get autoParamStatus => 'Status';

  @override
  String get autoParamTag => 'Tag';

  @override
  String get autoParamMessage => 'Message';

  @override
  String get autoParamMessageHint => 'What the notification says';

  @override
  String get autoParamTitle => 'Title of the new task';

  @override
  String get autoParamDueIn => 'Due in days';

  @override
  String get autoParamDueInHint => 'Leave empty for no due date.';

  @override
  String get autoSummaryTitle => 'Rule summary';

  @override
  String get autoTestCardTitle => 'Test and validate';

  @override
  String get autoTestCardBody =>
      'See how many tasks the rule would act on, and what it would do for a sample event. Nothing is changed.';

  @override
  String autoPreviewCount(int matching, int considered) {
    String _temp0 = intl.Intl.pluralLogic(
      considered,
      locale: localeName,
      other: '$considered tasks fit',
      one: '1 task fits',
    );
    return '$_temp0 the trigger right now; the rule would act on $matching.';
  }

  @override
  String get autoPreviewTime =>
      'A time of day has no task, so there is nothing to count.';

  @override
  String get autoTestButton => 'Test the rule';

  @override
  String get autoTestNeedsValid => 'Fix the problems with the rule first.';

  @override
  String autoSaved(String name) {
    return 'Saved \"$name\".';
  }

  @override
  String get autoSaveFailed => 'The rule could not be saved.';

  @override
  String get autoRecentRuns => 'Recent runs';

  @override
  String get autoRecentNone => 'This rule has not run yet.';

  @override
  String get autoTestTitle => 'Test result';

  @override
  String get autoTestClose => 'Close';

  @override
  String autoTestEvent(String trigger, String title) {
    return 'Test event: $trigger, for the task \"$title\".';
  }

  @override
  String autoTestEventTime(String trigger, String day) {
    return 'Test event: $trigger$day.';
  }

  @override
  String autoTestOnDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return ' on $dateString';
  }

  @override
  String get autoTestSynthetic =>
      'You have no tasks, so a made-up sample task was used.';

  @override
  String autoTestWouldRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This event would run $count actions.',
      one: 'This event would run 1 action.',
    );
    return '$_temp0';
  }

  @override
  String get autoTestWouldNotRun => 'This rule would not run for this event.';

  @override
  String get autoTestThisRule => 'This rule';

  @override
  String get autoTestChanged => 'would change the task';

  @override
  String get autoTestNoChange => 'nothing to change';

  @override
  String autoTestNotify(String text) {
    return 'would notify: $text';
  }

  @override
  String get autoTestNotifyDefault => 'would notify';

  @override
  String autoTestCreated(String title) {
    return 'would create \"$title\"';
  }

  @override
  String get autoTestAlreadyCreated => 'already created';

  @override
  String get autoTestLoopGuard =>
      'Some rules were stopped to prevent a loop: they had already run in this chain.';

  @override
  String get autoTestTruncated =>
      'The test stopped early because the chain of rules was very long.';

  @override
  String get autoTestNothingWritten => 'Nothing was changed or sent.';

  @override
  String get autoLogDryRun => 'Test run';

  @override
  String get autoLogNothing => 'Nothing to change.';

  @override
  String get autoLogAlready => 'Already created.';

  @override
  String get autoLogArchived => 'Archived the task.';

  @override
  String get autoLogNotifyOff =>
      'Notifications are turned off for TaskFlow, so the notification was not shown.';

  @override
  String get autoLogNoSections =>
      'Moving to a section is not available in this version.';

  @override
  String autoLogNotified(String text) {
    return 'Notified: $text';
  }

  @override
  String autoLogTagged(String tag) {
    return 'Added the tag \"$tag\".';
  }

  @override
  String autoLogCreated(String title) {
    return 'Created the task \"$title\".';
  }

  @override
  String autoLogPriority(String value) {
    return 'Priority set to $value.';
  }

  @override
  String autoLogStatus(String value) {
    return 'Status set to $value.';
  }

  @override
  String get autoLogFailed => 'The action could not run.';

  @override
  String get autoPrimaryTitle => 'Where scheduled triggers and time rules run';

  @override
  String get autoPrimaryToggle => 'Run them on this device';

  @override
  String get autoPrimaryOn =>
      'This is the automation device: it runs rules with a time, due dates, and scheduled triggers while TaskFlow is open. Only one of your devices should.';

  @override
  String get autoPrimaryOff =>
      'Another device runs rules with a time and scheduled triggers. They will not fire here.';

  @override
  String get autoOpenOnlyNote =>
      'They fire only while TaskFlow is open on that device.';

  @override
  String get autoNotifyOffTitle => 'Notifications are turned off';

  @override
  String get autoNotifyOffBody =>
      'Triggers and notification actions cannot show anything until notifications are allowed for TaskFlow.';

  @override
  String get autoNotifyOffAction => 'Notification settings';

  @override
  String get autoSchedNew => 'New scheduled trigger';

  @override
  String get autoSchedEmptyTitle => 'No scheduled triggers';

  @override
  String get autoSchedEmptyBody =>
      'A scheduled trigger shows a message at a time you choose, every day or on the days you pick. For example, a review reminder at 17:00 on weekdays.';

  @override
  String autoSchedWhen(String frequency, String time) {
    return '$frequency at $time';
  }

  @override
  String get autoSchedNeverFired => 'Has not fired on this device';

  @override
  String autoSchedLastFired(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Last fired on this device: $dateString';
  }

  @override
  String get autoSchedNotHere =>
      'Does not fire on this device: another device runs scheduled triggers.';

  @override
  String get autoSchedNoPermission =>
      'Cannot show its message: notifications are turned off for TaskFlow.';

  @override
  String autoSchedTest(String name) {
    return 'Test $name now';
  }

  @override
  String autoSchedEdit(String name) {
    return 'Edit $name';
  }

  @override
  String autoSchedDelete(String name) {
    return 'Delete $name';
  }

  @override
  String autoSchedDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get autoSchedDeleteBody =>
      'It stops firing. You can undo this for a short while.';

  @override
  String autoSchedDeleted(String name) {
    return 'Deleted \"$name\".';
  }

  @override
  String get autoSchedTested => 'Test notification sent.';

  @override
  String get autoSchedTestFailed => 'The notification could not be sent.';

  @override
  String get autoSchedFormNew => 'New scheduled trigger';

  @override
  String get autoSchedFormEdit => 'Edit scheduled trigger';

  @override
  String get autoSchedTime => 'Time';

  @override
  String get autoSchedFrequency => 'Repeats';

  @override
  String get autoSchedChosen => 'On chosen days';

  @override
  String get autoSchedMessage => 'Message';

  @override
  String get autoSchedMessageHint => 'What the notification says';

  @override
  String get autoSchedNameRequired => 'Give the trigger a name.';

  @override
  String get autoSchedDaysRequired => 'Choose at least one day.';

  @override
  String get autoLogsRule => 'Rule';

  @override
  String get autoLogsAllRules => 'All rules';

  @override
  String get autoLogsStatus => 'Result';

  @override
  String get autoLogsAll => 'All';

  @override
  String get autoLogsClear => 'Clear old entries';

  @override
  String get autoLogsExport => 'Export log';

  @override
  String get autoLogsExportName => 'automation-log.csv';

  @override
  String get autoLogsExportNothing => 'There is nothing to export.';

  @override
  String autoLogsExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exported $count entries.',
      one: 'Exported 1 entry.',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsExportFailed => 'The log could not be exported.';

  @override
  String get autoLogsEmptyTitle => 'No automation has run yet';

  @override
  String get autoLogsEmptyBody =>
      'When a rule runs, what it did is listed here.';

  @override
  String get autoLogsNoMatchTitle => 'No entries match';

  @override
  String get autoLogsNoMatchBody =>
      'Change the rule or the result to see more.';

  @override
  String get autoLogsClearFilters => 'Clear filters';

  @override
  String autoLogsTruncated(int shown, int total) {
    return 'Showing the newest $shown of $total entries. Choose a rule to see fewer.';
  }

  @override
  String autoLogTask(String title) {
    return 'Task: $title';
  }

  @override
  String get autoLogTaskGone => 'The task no longer exists';

  @override
  String autoLogTime(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString';
  }

  @override
  String get autoLogsClearTitle => 'Clear old entries';

  @override
  String get autoLogsClearBody =>
      'Removes older entries from the run log. The last week is always kept, because rules read recent runs to avoid running twice. This cannot be undone.';

  @override
  String get autoLogsClearAge => 'Older than';

  @override
  String autoLogsClearDays(int days) {
    return '$days days';
  }

  @override
  String autoLogsClearCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries will be removed.',
      one: '1 entry will be removed.',
      zero: 'No entries are that old.',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsClearNothing => 'There are no entries that old.';

  @override
  String get autoLogsClearConfirm => 'Clear entries';

  @override
  String autoLogsCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cleared $count entries.',
      one: 'Cleared 1 entry.',
    );
    return '$_temp0';
  }

  @override
  String get autoCsvTime => 'Time';

  @override
  String get autoCsvRule => 'Rule';

  @override
  String get autoCsvStatus => 'Result';

  @override
  String get autoCsvMessage => 'What happened';

  @override
  String get autoCsvTask => 'Task id';

  @override
  String get autoTplTagDoneTitle => 'Tag finished tasks';

  @override
  String get autoTplTagDoneBody => 'When a task is completed, add a tag to it.';

  @override
  String get autoTplTagDoneTag => 'Done';

  @override
  String get autoTplDueTitle => 'Raise the priority the day before';

  @override
  String get autoTplDueBody =>
      'One day before a task is due, make it very high priority.';

  @override
  String get autoTplReviewTitle => 'Review reminder';

  @override
  String get autoTplReviewBody =>
      'On weekdays at 17:00, remind me to look over the day.';

  @override
  String get autoTplReviewMessage => 'Review your day';

  @override
  String get autoTplFollowTitle => 'Follow up on completion';

  @override
  String get autoTplFollowBody =>
      'When a task is completed, create a follow-up task due in a week.';

  @override
  String get autoTplFollowTask => 'Follow up';

  @override
  String get dashwCustomise => 'Customise';

  @override
  String get dashwDone => 'Done';

  @override
  String get dashwEditHint =>
      'Arrange the widgets on Today. Hidden widgets stay here so you can show them again.';

  @override
  String get dashwNothingTitle => 'Every widget is hidden';

  @override
  String get dashwNothingBody =>
      'Choose Customise to show them again or to add one.';

  @override
  String get dashwAdd => 'Add widget';

  @override
  String get dashwAddTitle => 'Add a widget';

  @override
  String dashwAddNamed(String name) {
    return 'Add $name';
  }

  @override
  String get dashwPanelClose => 'Close';

  @override
  String get dashwPanelResize => 'Resize the panel';

  @override
  String get dashwKindQuickAdd => 'Quick add';

  @override
  String get dashwKindRoutine => 'Routine';

  @override
  String get dashwKindTasks => 'Tasks due';

  @override
  String get dashwKindRituals => 'Daily rituals';

  @override
  String get dashwKindNumber => 'Number';

  @override
  String get dashwKindProgress => 'Progress';

  @override
  String get dashwKindCountdown => 'Countdown';

  @override
  String get dashwKindNote => 'Note';

  @override
  String get dashwKindUrl => 'Link';

  @override
  String get dashwKindFocus => 'Focus today';

  @override
  String get dashwDescQuickAdd => 'One field that adds a task due today.';

  @override
  String get dashwDescRoutine => 'Today\'s routine items with their checks.';

  @override
  String get dashwDescTasks =>
      'Overdue tasks, tasks due today and repeating tasks.';

  @override
  String get dashwDescRituals =>
      'Links to the morning, evening and weekly rituals.';

  @override
  String get dashwDescNumber =>
      'One figure: open, overdue, due today or done today.';

  @override
  String get dashwDescProgress =>
      'How much of today\'s work is done, as a bar or a ring.';

  @override
  String get dashwDescCountdown => 'Days left until a date you choose.';

  @override
  String get dashwDescNote => 'A short note that stays on Today.';

  @override
  String get dashwDescUrl =>
      'A link card that opens a web address outside the app.';

  @override
  String get dashwDescFocus =>
      'Minutes of focus so far today, against your goal.';

  @override
  String dashwMoveUp(String name) {
    return 'Move $name up';
  }

  @override
  String dashwMoveDown(String name) {
    return 'Move $name down';
  }

  @override
  String dashwConfigure(String name) {
    return 'Settings for $name';
  }

  @override
  String dashwSizeOf(String name) {
    return 'Size of $name';
  }

  @override
  String get dashwSizeSmall => 'Small';

  @override
  String get dashwSizeMedium => 'Medium';

  @override
  String get dashwSizeLarge => 'Large';

  @override
  String get dashwHide => 'Hide';

  @override
  String get dashwShow => 'Show';

  @override
  String get dashwRemove => 'Remove';

  @override
  String dashwHiddenRow(String name) {
    return '$name (hidden)';
  }

  @override
  String get dashwHidden => 'Widget hidden.';

  @override
  String get dashwShown => 'Widget shown.';

  @override
  String get dashwMoved => 'Widget moved.';

  @override
  String get dashwResized => 'Size changed.';

  @override
  String get dashwSaved => 'Widget settings saved.';

  @override
  String get dashwAdded => 'Widget added.';

  @override
  String get dashwRemoved => 'Widget removed.';

  @override
  String get dashwWriteFailed =>
      'That change could not be saved. It was put back.';

  @override
  String dashwRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get dashwRemoveMessage =>
      'The widget leaves Today on all your devices. You can undo this for a few seconds.';

  @override
  String get dashwRemoveConfirm => 'Remove widget';

  @override
  String get dashwCancel => 'Cancel';

  @override
  String get dashwSave => 'Save';

  @override
  String get dashwAddConfirm => 'Add';

  @override
  String dashwConfigTitle(String name) {
    return 'Settings: $name';
  }

  @override
  String dashwConfigAddTitle(String name) {
    return 'Add $name';
  }

  @override
  String get dashwFieldTitle => 'Title';

  @override
  String get dashwOptional => 'Optional';

  @override
  String get dashwFieldSource => 'Count';

  @override
  String get dashwSourceOpen => 'Open tasks (overdue and due today)';

  @override
  String get dashwSourceOverdue => 'Overdue tasks';

  @override
  String get dashwSourceDue => 'Due today';

  @override
  String get dashwSourceDone => 'Done today';

  @override
  String get dashwFieldStyle => 'Style';

  @override
  String get dashwStyleBar => 'Bar';

  @override
  String get dashwStyleRing => 'Ring';

  @override
  String get dashwFieldDate => 'Date';

  @override
  String get dashwDateHint => 'Choose a date';

  @override
  String get dashwFieldText => 'Text';

  @override
  String get dashwFieldUrl => 'Web address';

  @override
  String get dashwErrTitle => 'Give the countdown a title.';

  @override
  String dashwErrTitleLong(int max) {
    return 'Keep the title to $max characters or fewer.';
  }

  @override
  String get dashwErrDate => 'Choose the date to count to.';

  @override
  String get dashwErrText => 'Write something for the note.';

  @override
  String dashwErrTextLong(int max) {
    return 'Keep the note to $max characters or fewer.';
  }

  @override
  String get dashwErrUrl =>
      'Enter a web address that starts with http or https.';

  @override
  String get dashwNumberOpen => 'Open tasks';

  @override
  String get dashwNumberOverdue => 'Overdue';

  @override
  String get dashwNumberDue => 'Due today';

  @override
  String get dashwNumberDone => 'Done today';

  @override
  String dashwNumberSemantics(int count, String caption) {
    return '$count $caption';
  }

  @override
  String get dashwProgressTitle => 'Today\'s progress';

  @override
  String dashwProgressSummary(int done, int total) {
    return '$done of $total done';
  }

  @override
  String dashwProgressSemantics(int percent, String summary) {
    return '$percent percent. $summary';
  }

  @override
  String get dashwProgressNone => 'Nothing is due today.';

  @override
  String get dashwCountdownToday => 'Today';

  @override
  String dashwCountdownDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'days to go',
      one: 'day to go',
    );
    return '$_temp0';
  }

  @override
  String dashwCountdownPast(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'days ago',
      one: 'day ago',
    );
    return '$_temp0';
  }

  @override
  String get dashwCountdownUnset => 'Choose a date in the widget settings.';

  @override
  String get dashwNoteEmpty => 'Write a note in the widget settings.';

  @override
  String get dashwUrlOpen => 'Open link';

  @override
  String get dashwUrlInvalid =>
      'This address cannot be opened. Check the widget settings.';

  @override
  String get dashwUrlFailed => 'The link could not be opened.';

  @override
  String dashwFocusMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'minutes of focus',
      one: 'minute of focus',
    );
    return '$_temp0';
  }

  @override
  String dashwFocusOfGoal(int goal) {
    return 'minutes of a $goal minute goal';
  }

  @override
  String get dashwKindSummary => 'Today at a glance';

  @override
  String get dashwKindSchedule => 'Schedule';

  @override
  String get dashwKindFocusTimer => 'Focus timer';

  @override
  String get dashwKindCalendar => 'Month';

  @override
  String get dashwKindHabits => 'Habits';

  @override
  String get dashwKindProjects => 'Projects';

  @override
  String get dashwKindMoney => 'Money this month';

  @override
  String get dashwKindLevel => 'Level and XP';

  @override
  String get dashwDescSummary =>
      'The day\'s one number, its progress ring and a few quiet counts.';

  @override
  String get dashwDescSchedule =>
      'Today\'s timed tasks, planned blocks and focus sessions, with a now line.';

  @override
  String get dashwDescFocusTimer =>
      'Start or pause a focus session from Today.';

  @override
  String get dashwDescCalendar =>
      'This month, with a mark on each day that has something due.';

  @override
  String get dashwDescHabits =>
      'Today\'s habits, each with its last seven days.';

  @override
  String get dashwDescProjects =>
      'Active projects with how much of each is done.';

  @override
  String get dashwDescMoney =>
      'Income, spending, the net and budget used this month.';

  @override
  String get dashwDescLevel =>
      'Your level and XP, small and quiet. Only there if you add it.';

  @override
  String get tdashLayoutLabel => 'Today layout';

  @override
  String tdashLayoutButton(String name) {
    return 'Layout: $name';
  }

  @override
  String get tdashLayoutSimple => 'Simple';

  @override
  String get tdashLayoutBalanced => 'Balanced';

  @override
  String get tdashLayoutFull => 'Full dashboard';

  @override
  String get tdashLayoutCustom => 'Custom';

  @override
  String get tdashLayoutSimpleBody =>
      'Tasks only: the day\'s number, quick add and your list.';

  @override
  String get tdashLayoutBalancedBody =>
      'Tasks with a few side panels: schedule, focus and habits.';

  @override
  String get tdashLayoutFullBody =>
      'Every panel: projects, the month, money and more.';

  @override
  String get tdashLayoutCustomBody => 'Your own arrangement from Customise.';

  @override
  String get tdashLayoutSettingsBody =>
      'How much Today shows. Trying a preset keeps your custom layout.';

  @override
  String tdashLayoutPresetNote(String name) {
    return 'Showing the $name layout. Your custom layout is kept.';
  }

  @override
  String get tdashLayoutBackToCustom => 'Back to Custom';

  @override
  String get tdashLayoutFailed =>
      'The layout could not be saved. Nothing was changed.';

  @override
  String tdashEditPresetNote(String name) {
    return 'Today is showing the $name layout. Arranging here changes your Custom layout, and Today switches to it.';
  }

  @override
  String tdashLeadLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tasks left today',
      one: 'task left today',
    );
    return '$_temp0';
  }

  @override
  String get tdashLeadAllDone => 'Everything due today is done';

  @override
  String get tdashLeadClear => 'Nothing due today';

  @override
  String tdashLeadNext(DateTime time, String title) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Next: $timeString, $title';
  }

  @override
  String tdashLeadSemantics(int count, String caption) {
    return '$count $caption';
  }

  @override
  String tdashRingLabel(int done, int total) {
    return '$done of $total done today';
  }

  @override
  String get tdashChipsLabel => 'Today\'s counts';

  @override
  String tdashChipOverdue(int count) {
    return '$count overdue';
  }

  @override
  String tdashChipDone(int count) {
    return '$count done';
  }

  @override
  String tdashChipFocus(int minutes) {
    return '$minutes min focus';
  }

  @override
  String tdashChipPlanned(int count) {
    return '$count planned';
  }

  @override
  String get tdashLeadUnavailable =>
      'The day\'s numbers are unavailable right now.';

  @override
  String get tdashPanelOpen => 'Open';

  @override
  String tdashOpenNamed(String name) {
    return 'Open $name';
  }

  @override
  String get tdashScheduleTitle => 'Today\'s schedule';

  @override
  String get tdashScheduleEmpty => 'Nothing is planned at a set time today.';

  @override
  String get tdashSchedulePlan => 'Plan the day';

  @override
  String tdashScheduleDueAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Due at $timeString';
  }

  @override
  String tdashScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Now, $timeString';
  }

  @override
  String get tdashScheduleDoneWord => 'done';

  @override
  String tdashCalendarMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String tdashCalendarWeekday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('EEEEE', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get tdashFocusTitle => 'Focus';

  @override
  String get tdashHabitsEmpty => 'No habits are due today.';

  @override
  String get tdashHabitsNone => 'Add a habit to see it here each day.';

  @override
  String tdashHabitsMore(int count) {
    return '+$count more';
  }

  @override
  String get tdashProjectsEmpty => 'No active project has open tasks.';

  @override
  String tdashProjectLine(int done, int total) {
    return '$done of $total';
  }

  @override
  String tdashProjectSemantics(String name, int done, int total, int percent) {
    return '$name: $done of $total tasks done, $percent percent';
  }

  @override
  String get tdashMoneyIncome => 'Income';

  @override
  String get tdashMoneySpent => 'Spent';

  @override
  String get tdashMoneyNet => 'Net';

  @override
  String tdashMoneyBudget(String spent, String budgeted, int percent) {
    return '$spent of $budgeted budgeted, $percent% used';
  }

  @override
  String get tdashMoneyNoBudget => 'No budget is set this month.';

  @override
  String get tdashMoneyEmpty => 'Nothing is recorded this month yet.';

  @override
  String tdashLevelSemantics(String level, String xp) {
    return '$level. $xp';
  }

  @override
  String get tdashScheduleFocusStart => 'Focus';

  @override
  String tdashScheduleFocusStartLabel(String title) {
    return 'Start focus on $title';
  }

  @override
  String tdashScheduleFocusUntil(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Focus until $timeString';
  }

  @override
  String get tdashScheduleFocusPaused => 'Focus paused';

  @override
  String tdashCalendarGridLabel(String day) {
    return 'Days of this month. Chosen day: $day';
  }

  @override
  String get tdashCalendarOpenDay =>
      'Opens the chosen day in Calendar. Arrow keys choose another day.';

  @override
  String get studentTitle => 'Student mode';

  @override
  String get studentLink => 'Student mode';

  @override
  String get studentPaletteCommand => 'Open Student mode';

  @override
  String get studentCancel => 'Cancel';

  @override
  String get studentSave => 'Save';

  @override
  String get studentSaving => 'Saving';

  @override
  String get studentSaveFailed =>
      'That could not be saved. Nothing was changed.';

  @override
  String get studentOptional => 'Optional';

  @override
  String get studentNone => 'None';

  @override
  String get studentSetupTitle => 'Student mode is not set up yet';

  @override
  String get studentSetupMessage =>
      'Add your subjects to keep assignments, exams and study time in one place, and to see your GPA and projected grade.';

  @override
  String get studentSetupAction => 'Add your first subject';

  @override
  String get studentStudyLog => 'Log study time';

  @override
  String get studentAddSubject => 'Add subject';

  @override
  String get studentAddAssignment => 'Add assignment';

  @override
  String get studentAddExam => 'Add exam';

  @override
  String get studentGpaTitle => 'GPA';

  @override
  String get studentGpaCurrent => 'Current GPA';

  @override
  String get studentGpaNone =>
      'No grades yet. Set a subject\'s final grade to see your GPA.';

  @override
  String studentGpaSemantics(String gpa, String max) {
    return 'Current GPA $gpa out of $max';
  }

  @override
  String get studentGpaProjected => 'Projected GPA';

  @override
  String get studentCreditsCompleted => 'Credits completed';

  @override
  String get studentNextExam => 'Next exam';

  @override
  String get studentExamToday => 'Today';

  @override
  String studentExamInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'in 1 day',
    );
    return '$_temp0';
  }

  @override
  String studentExamDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get studentTrendTitle => 'GPA by semester';

  @override
  String get studentTrendEmpty =>
      'Give subjects a semester and a final grade to see how your GPA moves.';

  @override
  String studentTrendValue(String semester, String cumulative) {
    return '$semester (overall $cumulative)';
  }

  @override
  String get studentSubjectsTitle => 'Subjects';

  @override
  String get studentShowArchived => 'Show archived';

  @override
  String get studentSubjectsEmpty => 'No subjects to show.';

  @override
  String studentCreditsLine(String credits) {
    return '$credits credits';
  }

  @override
  String get studentArchivedNote => 'Archived';

  @override
  String studentGradeSemantics(String letter, String percent) {
    return 'Grade $letter, $percent';
  }

  @override
  String studentUpcomingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count upcoming assignments',
      one: '1 upcoming assignment',
    );
    return '$_temp0';
  }

  @override
  String get studentNoOverdue => 'No overdue items';

  @override
  String studentOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count overdue',
      one: '1 overdue',
    );
    return '$_temp0';
  }

  @override
  String studentStudiedTotal(String time) {
    return 'Studied $time';
  }

  @override
  String get studentEdit => 'Edit';

  @override
  String get studentArchive => 'Archive';

  @override
  String get studentUnarchive => 'Show again';

  @override
  String get studentDelete => 'Delete';

  @override
  String get studentAssignmentsTitle => 'Assignments';

  @override
  String get studentFilterAll => 'All';

  @override
  String get studentFilterOverdue => 'Overdue';

  @override
  String get studentFilterUpcoming => 'Upcoming';

  @override
  String studentFilterLabel(String name, int count) {
    return '$name $count';
  }

  @override
  String get studentAllSubjects => 'All subjects';

  @override
  String get studentFieldSubject => 'Subject';

  @override
  String get studentAssignmentsEmpty =>
      'No assignments yet. Add the first one to see what is due.';

  @override
  String get studentAssignmentsNone => 'No assignments match this filter.';

  @override
  String get studentUnknownSubject => 'Unknown subject';

  @override
  String studentDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Due $dateString';
  }

  @override
  String studentScoreOf(String percent) {
    return 'Score $percent';
  }

  @override
  String studentWeightOf(String percent) {
    return 'Weight $percent';
  }

  @override
  String get studentCreateTask => 'Create task';

  @override
  String get studentOpenTask => 'Open task';

  @override
  String get studentStandingDone => 'Done';

  @override
  String studentDaysOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days overdue',
      one: '1 day overdue',
    );
    return '$_temp0';
  }

  @override
  String get studentDueToday => 'Due today';

  @override
  String studentDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String get studentNoDueDate => 'No due date';

  @override
  String get studentExamsTitle => 'Exams';

  @override
  String get studentExamsEmpty => 'No exams yet. Add one to count down to it.';

  @override
  String studentExamLine(String subject, String title) {
    return '$subject: $title';
  }

  @override
  String get studentStudyTitle => 'Study time';

  @override
  String get studentStudyEmpty =>
      'No study time logged yet. Log a session to start the heat map.';

  @override
  String studentHeatmapSemantics(int weeks, String time) {
    return 'Study heat map for the last $weeks weeks, $time in total';
  }

  @override
  String studentMinutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String studentHoursShort(int hours) {
    return '$hours h';
  }

  @override
  String studentHoursMinutesShort(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get studentTypeHomework => 'Homework';

  @override
  String get studentTypeQuiz => 'Quiz';

  @override
  String get studentTypeExam => 'Exam';

  @override
  String get studentTypeProject => 'Project';

  @override
  String get studentTypeLab => 'Lab';

  @override
  String get studentSubjectNewTitle => 'New subject';

  @override
  String get studentSubjectEditTitle => 'Edit subject';

  @override
  String get studentAssignmentNewTitle => 'New assignment';

  @override
  String get studentAssignmentEditTitle => 'Edit assignment';

  @override
  String get studentExamNewTitle => 'New exam';

  @override
  String get studentExamEditTitle => 'Edit exam';

  @override
  String get studentFieldName => 'Name';

  @override
  String get studentFieldTeacher => 'Teacher';

  @override
  String get studentFieldCredits => 'Credits';

  @override
  String get studentFieldSemester => 'Semester';

  @override
  String get studentFieldGrade => 'Final grade';

  @override
  String get studentFieldTarget => 'Target grade';

  @override
  String get studentNoGrade => 'Not graded';

  @override
  String get studentFieldTitle => 'Title';

  @override
  String get studentFieldType => 'Type';

  @override
  String get studentFieldDue => 'Due date';

  @override
  String get studentFieldWeight => 'Weight, percent of the course';

  @override
  String get studentFieldScore => 'Score, percent';

  @override
  String get studentFieldExamDate => 'Exam date';

  @override
  String get studentFieldMinutes => 'Minutes studied';

  @override
  String get studentFieldStudyDate => 'Date';

  @override
  String get studentDateHint => 'Choose a date';

  @override
  String get studentNoSubjects => 'Add a subject first.';

  @override
  String get studentChooseSubject => 'Choose a subject';

  @override
  String get studentErrNameRequired => 'Give the subject a name.';

  @override
  String studentErrNameLong(int max) {
    return 'Keep it to $max characters or fewer.';
  }

  @override
  String get studentErrCredits =>
      'Enter credits as a number with at most one decimal, such as 3 or 3.5.';

  @override
  String get studentErrSubject => 'Choose a subject.';

  @override
  String get studentErrTitleRequired => 'Give the assignment a title.';

  @override
  String get studentErrWeight => 'Enter a weight from 0 to 100.';

  @override
  String get studentErrGrade =>
      'Enter a score as a number, such as 87 or 87.5.';

  @override
  String get studentErrExamDate => 'Choose the exam date.';

  @override
  String get studentErrMinutes => 'Enter whole minutes from 1 to 1440.';

  @override
  String get studentErrStudyDate => 'Choose the date you studied.';

  @override
  String get studentWriteFailed =>
      'That change could not be saved. It was put back.';

  @override
  String studentAssignmentDeleted(String title) {
    return 'Deleted \"$title\".';
  }

  @override
  String studentExamDeleted(String name) {
    return 'Deleted the exam \"$name\".';
  }

  @override
  String studentSubjectArchived(String name) {
    return '\"$name\" archived.';
  }

  @override
  String studentSubjectUnarchived(String name) {
    return '\"$name\" is back.';
  }

  @override
  String studentSubjectDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get studentSubjectDeleteMessage =>
      'A subject with no assignments, exams or study time is deleted. If it has any, you will be offered to archive it instead.';

  @override
  String get studentSubjectDeleteConfirm => 'Delete subject';

  @override
  String studentSubjectBlockedTitle(String name) {
    return '$name has work in it';
  }

  @override
  String get studentSubjectBlockedMessage =>
      'Assignments, exams or study time belong to this subject, so it cannot be deleted. Archive it to hide it and keep its history.';

  @override
  String studentSubjectDeleted(String name) {
    return 'Deleted \"$name\".';
  }

  @override
  String studentStudyLogged(int minutes, String subject) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Logged $minutes minutes for $subject.',
      one: 'Logged 1 minute for $subject.',
    );
    return '$_temp0';
  }

  @override
  String get fsoundTitle => 'Focus sound';

  @override
  String get fsoundSubtitle => 'Ambient sound for deeper concentration.';

  @override
  String get fsoundLink => 'Sound';

  @override
  String get fsoundPaletteCommand => 'Open Focus sound';

  @override
  String get fsoundUnavailableTitle => 'Sound is not available on this build';

  @override
  String get fsoundUnavailableBody =>
      'You can still choose your sounds here and they are remembered. Your focus timer works as usual.';

  @override
  String get fsoundProblemTitle => 'The sound could not be played';

  @override
  String get fsoundProblemBody =>
      'Your focus timer is not affected. Try again, or choose another sound.';

  @override
  String get fsoundDismiss => 'Dismiss';

  @override
  String get fsoundNowPlaying => 'Sound';

  @override
  String get fsoundNothing => 'Nothing selected';

  @override
  String fsoundMix(String first, String second) {
    return '$first and $second';
  }

  @override
  String get fsoundPlay => 'Play';

  @override
  String get fsoundStop => 'Stop';

  @override
  String get fsoundPlayNothing => 'Choose a sound first.';

  @override
  String get fsoundPlayUnavailable => 'Sound is not available on this build.';

  @override
  String fsoundTimerLeft(String time) {
    return '$time left on the sleep timer';
  }

  @override
  String get fsoundTimerEnded => 'The sleep timer stopped the sound.';

  @override
  String get fsoundVolumeAmbient => 'Ambient volume';

  @override
  String get fsoundVolumeBinaural => 'Binaural volume';

  @override
  String fsoundVolumeValue(int percent) {
    return '$percent percent';
  }

  @override
  String get fsoundAmbientTitle => 'Ambient sounds';

  @override
  String get fsoundAmbientHint =>
      'Choose a sound to focus. Choose it again to turn it off.';

  @override
  String get fsoundRain => 'Rain';

  @override
  String get fsoundCafe => 'Café';

  @override
  String get fsoundForest => 'Forest';

  @override
  String get fsoundBrown => 'Brown noise';

  @override
  String get fsoundWhite => 'White noise';

  @override
  String get fsoundOcean => 'Ocean';

  @override
  String get fsoundBinauralTitle => 'Binaural focus (optional)';

  @override
  String get fsoundBinauralIntro =>
      'Two slightly different tones, one in each ear. Optional, and not a medical treatment.';

  @override
  String get fsoundHeadphones =>
      'Use stereo headphones. Binaural tones do not work through speakers.';

  @override
  String get fsoundBinauralOff => 'Off';

  @override
  String get fsoundPresetDeepFocus => 'Deep Focus';

  @override
  String get fsoundPresetFlowState => 'Flow State';

  @override
  String get fsoundPresetCalmFocus => 'Calm Focus';

  @override
  String get fsoundPresetDeepRelax => 'Deep Relax';

  @override
  String get fsoundPresetDeepSleep => 'Deep Sleep';

  @override
  String get fsoundNoteDeepFocus => 'Beta waves, 14 Hz. Active thinking.';

  @override
  String get fsoundNoteFlowState => 'Gamma waves, 40 Hz. Peak performance.';

  @override
  String get fsoundNoteCalmFocus => 'Alpha waves, 8 Hz. Relaxed focus.';

  @override
  String get fsoundNoteDeepRelax => 'Theta waves, 5 Hz. Meditation.';

  @override
  String get fsoundNoteDeepSleep => 'Delta waves, 2 Hz. Sleep.';

  @override
  String fsoundPresetLabel(String name, String note) {
    return '$name. $note';
  }

  @override
  String get fsoundTimerTitle => 'Sleep timer and default';

  @override
  String get fsoundTimerLabel => 'Stop the sound after';

  @override
  String get fsoundTimerOff => 'Off';

  @override
  String fsoundTimerMinutes(int minutes) {
    return '$minutes minutes';
  }

  @override
  String get fsoundSaveDefault => 'Save as my default';

  @override
  String get fsoundUseDefault => 'Use my default';

  @override
  String get fsoundNoDefault => 'Save a default first.';

  @override
  String get cateditRowTitle => 'Categories';

  @override
  String get cateditRowBody => 'Rename or merge the categories on your tasks';

  @override
  String get cateditKeywords =>
      'categories category labels rename merge priorities statuses';

  @override
  String get cateditTitle => 'Categories';

  @override
  String get cateditBack => 'Back to Settings';

  @override
  String get cateditListTitle => 'Categories in use';

  @override
  String get cateditListBody =>
      'A category is the label on a task. Rename or merge one here and every task that has it changes.';

  @override
  String get cateditEmpty =>
      'No task has a category yet. Add #work to a task in quick capture and it appears here.';

  @override
  String cateditUsage(int total, int open) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total tasks',
      one: '1 task',
    );
    return '$_temp0, $open open';
  }

  @override
  String get cateditRename => 'Rename';

  @override
  String get cateditRemove => 'Remove';

  @override
  String get cateditCancel => 'Cancel';

  @override
  String get cateditSave => 'Save';

  @override
  String get cateditNameLabel => 'Name';

  @override
  String cateditRenameTitle(String name) {
    return 'Rename $name';
  }

  @override
  String cateditRenameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks change.',
      one: '1 task changes.',
    );
    return '$_temp0';
  }

  @override
  String cateditMergeNote(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$name already exists with $_temp0. These tasks will join it.';
  }

  @override
  String get cateditErrorRequired => 'Give the category a name.';

  @override
  String cateditErrorTooLong(int max) {
    return 'Keep it to $max characters or fewer.';
  }

  @override
  String cateditRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String cateditRemoveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks have this category.',
      one: '1 task has this category.',
    );
    return '$_temp0 The tasks stay; only the category changes.';
  }

  @override
  String get cateditMoveTo => 'Move these tasks to';

  @override
  String get cateditNoCategory => 'No category';

  @override
  String get cateditNoCategoryNote =>
      'Tasks with no category and no project go back to the Inbox.';

  @override
  String get cateditRemoveConfirm => 'Remove category';

  @override
  String get cateditMergeConfirm => 'Move tasks';

  @override
  String cateditRenamed(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Renamed $from to $to on $count tasks.',
      one: 'Renamed $from to $to on 1 task.',
    );
    return '$_temp0';
  }

  @override
  String cateditRemoved(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $name from $count tasks.',
      one: 'Removed $name from 1 task.',
    );
    return '$_temp0';
  }

  @override
  String cateditMerged(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moved $count tasks from $from to $to.',
      one: 'Moved 1 task from $from to $to.',
    );
    return '$_temp0';
  }

  @override
  String get cateditWriteFailed =>
      'That change could not be saved. Nothing was changed.';

  @override
  String get cateditFixedTitle => 'Priorities and statuses';

  @override
  String get cateditFixedBody =>
      'These are built in and the same for every task.';

  @override
  String get cateditPriorities => 'Priorities';

  @override
  String get cateditStatuses => 'Statuses';

  @override
  String get cateditFixedNote =>
      'Custom statuses and renaming priorities are not part of this version.';

  @override
  String get blockerTitle => 'Distraction blocker';

  @override
  String get blockerSubtitle =>
      'Keep chosen apps and sites out of the way while a focus session runs.';

  @override
  String get blockerLink => 'Distraction blocker';

  @override
  String get blockerCapTitle => 'What this build can block';

  @override
  String get blockerCapNone =>
      'Nothing. This build cannot block apps or websites.';

  @override
  String get blockerCapNoneBody =>
      'Your list is kept, and the focus lock below still works. On Android, app blocking can be turned on; on this device nothing can be blocked.';

  @override
  String get blockerCapAppsOnly =>
      'Apps you choose, while a focus session runs. Websites cannot be blocked.';

  @override
  String get blockerCapSitesOnly =>
      'Websites on this device. Apps cannot be blocked.';

  @override
  String get blockerCapBoth => 'Apps and websites on this device.';

  @override
  String get blockerPermTitle => 'Permissions needed';

  @override
  String get blockerPermBody =>
      'Blocking cannot start until these are allowed in the system settings.';

  @override
  String get blockerPermUsageAccess => 'Usage access';

  @override
  String get blockerPermUsageAccessWhy =>
      'Lets TaskFlow see which app is open.';

  @override
  String get blockerPermAccessibility => 'Accessibility';

  @override
  String get blockerPermAccessibilityWhy =>
      'Lets TaskFlow notice an app the moment it opens.';

  @override
  String get blockerPermDrawOverApps => 'Display over other apps';

  @override
  String get blockerPermDrawOverAppsWhy =>
      'Lets TaskFlow cover a blocked app with a notice and a button back.';

  @override
  String blockerPermOpen(String name) {
    return 'Open settings for $name';
  }

  @override
  String blockerPermOpenFailed(String name) {
    return 'The settings page could not be opened. Open the system settings and look for $name.';
  }

  @override
  String get blockerPermRecheck => 'Check again';

  @override
  String get blockerStatusTitle => 'Status';

  @override
  String get blockerSwitchLabel => 'Block during focus sessions';

  @override
  String get blockerSwitchUnavailable =>
      'Blocking is not available in this build.';

  @override
  String get blockerStatusUnavailable =>
      'Not blocking. This build cannot block.';

  @override
  String get blockerStatusOff => 'Off.';

  @override
  String get blockerStatusWaiting =>
      'On. Blocking starts with your next focus session.';

  @override
  String get blockerStatusNoItems =>
      'On, but the list has nothing to block yet.';

  @override
  String get blockerStatusNeedsPermission =>
      'On, but waiting for a permission.';

  @override
  String get blockerStatusBlocking => 'Blocking now.';

  @override
  String blockerStatusPaused(String time) {
    return 'Paused until $time.';
  }

  @override
  String get blockerStatusOnce => 'The next blocked item will be let through.';

  @override
  String get blockerSessionRunning => 'A focus session is running.';

  @override
  String get blockerSessionNone => 'No focus session is running.';

  @override
  String get blockerStrictLabel => 'Strict mode';

  @override
  String get blockerStrictHelp =>
      'During a session the list cannot be changed and blocking cannot be paused. This only locks this screen. It does not stop you closing the app or changing system settings.';

  @override
  String get blockerStrictUnavailable =>
      'Strict mode needs blocking, which this build cannot do.';

  @override
  String get blockerStrictLocked =>
      'Strict mode is on. The list is locked until the session ends.';

  @override
  String get blockerStrictOffLocked =>
      'Strict mode cannot be turned off during a session.';

  @override
  String get blockerLockTitle => 'Focus lock';

  @override
  String get blockerLockBody =>
      'Leaving a running focus session by going back or closing the window asks first. This works on every build.';

  @override
  String get blockerLockToggle => 'Ask before leaving a focus session';

  @override
  String get blockerLockDialogTitle => 'Leave your focus session?';

  @override
  String get blockerLockDialogBody =>
      'A session is still running. Leaving now breaks your focus.';

  @override
  String get blockerLockStay => 'Stay';

  @override
  String get blockerLockLeave => 'Leave anyway';

  @override
  String get blockerListTitle => 'Blocklist';

  @override
  String get blockerListIntro =>
      'Apps and sites to keep away during a focus session. An allowed entry is let through even when a block entry matches it.';

  @override
  String get blockerKindApp => 'App';

  @override
  String get blockerKindSite => 'Website';

  @override
  String get blockerModeBlock => 'Block';

  @override
  String get blockerModeAllow => 'Allow';

  @override
  String get blockerAddLabel => 'App or website';

  @override
  String get blockerAddHintApp => 'A program or package name, such as chrome';

  @override
  String get blockerAddHintSite => 'A site, such as youtube.com';

  @override
  String get blockerAddButton => 'Add';

  @override
  String get blockerAddEmpty => 'Type an app or a site first.';

  @override
  String get blockerAddInvalid => 'That is not a valid app name or site.';

  @override
  String get blockerAddDuplicate => 'That entry is already in the list.';

  @override
  String get blockerListEmpty =>
      'Nothing is on the list yet. Add an app or a site above.';

  @override
  String get blockerListAppsHeading => 'Apps';

  @override
  String get blockerListSitesHeading => 'Websites';

  @override
  String blockerItemAllowed(String pattern) {
    return '$pattern (allowed)';
  }

  @override
  String blockerItemRemove(String pattern) {
    return 'Remove $pattern';
  }

  @override
  String get blockerOverrideTitle => 'Let something through';

  @override
  String get blockerOverrideBody =>
      'Pause blocking for a short time, or let one blocked item through. Every use is logged.';

  @override
  String get blockerOverride5 => 'Pause 5 minutes';

  @override
  String get blockerOverride15 => 'Pause 15 minutes';

  @override
  String get blockerOverrideOnce => 'Allow once';

  @override
  String get blockerOverrideNeedsBlocking =>
      'Only available while a focus session is being blocked.';

  @override
  String get blockerOverrideStrict => 'Not available in strict mode.';

  @override
  String get blockerLogTitle => 'Override log';

  @override
  String get blockerLogEmpty => 'No overrides yet.';

  @override
  String blockerLogLine(String when, String choice) {
    return '$when: $choice';
  }

  @override
  String get blockerChoice5 => 'paused 5 minutes';

  @override
  String get blockerChoice15 => 'paused 15 minutes';

  @override
  String get blockerChoiceOnce => 'unlocked once';

  @override
  String get blockerSaveFailed =>
      'That change could not be saved. Nothing was changed.';

  @override
  String get blockerStartFailed =>
      'Blocking could not start. Your focus session is not affected.';

  @override
  String get blockerDismiss => 'Dismiss';

  @override
  String get voiceMic => 'Speak';

  @override
  String get voiceTitle => 'Voice input';

  @override
  String get voiceIdleBody =>
      'Say your task out loud. You will see the text and can change it before it is used.';

  @override
  String get voiceStart => 'Start';

  @override
  String get voiceAskingTitle => 'Waiting for the microphone permission';

  @override
  String get voiceAskingBody =>
      'Answer the question from your system. Nothing is recorded until you allow it.';

  @override
  String get voiceListening => 'Listening';

  @override
  String get voiceLevelLabel => 'Input level';

  @override
  String voiceElapsed(String time) {
    return '$time so far';
  }

  @override
  String get voiceHeardSoFar => 'Heard so far';

  @override
  String get voiceStop => 'Stop';

  @override
  String get voiceCancel => 'Cancel';

  @override
  String get voiceTranscribing => 'Writing it down';

  @override
  String get voiceProgressLabel => 'Progress';

  @override
  String get voiceReviewTitle => 'Check the text';

  @override
  String get voiceReviewLabel => 'What you said';

  @override
  String get voiceReviewHint =>
      'Change anything that is wrong. Nothing is saved until you add the task.';

  @override
  String voiceParsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count details were found. They show as chips once you use the text.',
      one: '1 detail was found. It shows as a chip once you use the text.',
    );
    return '$_temp0';
  }

  @override
  String get voiceUse => 'Use this text';

  @override
  String get voiceUseBlank => 'Type or say something first.';

  @override
  String get voiceDiscard => 'Discard';

  @override
  String get voiceAgain => 'Speak again';

  @override
  String get voiceNoSpeechTitle => 'Nothing heard';

  @override
  String get voiceNoSpeechBody =>
      'No speech was picked up. Check the microphone and try again.';

  @override
  String get voiceTryAgain => 'Try again';

  @override
  String get voiceTypeInstead => 'Type instead';

  @override
  String get voiceDeniedTitle => 'The microphone is off';

  @override
  String get voiceDeniedBody =>
      'TaskFlow cannot hear you without microphone permission.';

  @override
  String get voiceDeniedBlockedBody =>
      'Microphone access was refused for good. Turn it on in the system settings, then try again.';

  @override
  String get voiceOpenSettings => 'Open system settings';

  @override
  String get voiceAskAgain => 'Ask again';

  @override
  String get voiceOpenSettingsFailed =>
      'The settings page could not be opened. Open the system settings and allow the microphone for TaskFlow.';

  @override
  String get voiceUnavailableTitle => 'Voice input is not available';

  @override
  String get voiceUnavailableNotInBuild =>
      'This build of TaskFlow has no speech recognition. Typing works as always.';

  @override
  String get voiceUnavailableNoRecognizer =>
      'This device has nothing to recognise speech with. Typing works as always.';

  @override
  String get voiceUnavailableNoMic =>
      'This device has no microphone. Typing works as always.';

  @override
  String get voiceUnavailableFailed =>
      'Speech recognition stopped working. Typing works as always.';

  @override
  String get printSection => 'Print and share';

  @override
  String get printIntro =>
      'Documents to print or send. They are made on this device from what the app holds right now.';

  @override
  String get printFontNote =>
      'PDF files draw Latin, Arabic and Urdu text. Chinese, Japanese, Korean and other scripts show as ? in a PDF. The standup text keeps every character.';

  @override
  String get printTasksTitle => 'Task list (PDF)';

  @override
  String get printTasksBody =>
      'Every open task, grouped by project, with due dates.';

  @override
  String get printWeekTitle => 'Weekly print planner (PDF)';

  @override
  String get printWeekBody =>
      'This week, Monday first: tasks by day and time, and a strip for your habits. Printed sideways.';

  @override
  String get printDashboardTitle => 'Dashboard (PDF)';

  @override
  String get printDashboardBody => 'Today\'s figures and tasks on one page.';

  @override
  String get printStandupTitle => 'Standup (text)';

  @override
  String get printStandupBody =>
      'Done yesterday, doing today and blockers, as text you can paste into a chat.';

  @override
  String get printButtonPdf => 'Save PDF';

  @override
  String get printButtonText => 'Save text file';

  @override
  String get printButtonCopy => 'Copy text';

  @override
  String get printCopied => 'Copied the standup to the clipboard.';

  @override
  String printScriptWarning(String scripts) {
    return 'Saved with a limit: $scripts could not be drawn and show as ? in the PDF.';
  }

  @override
  String get printScriptArabic => 'Arabic and Urdu text';

  @override
  String get printScriptCjk => 'Chinese, Japanese and Korean text';

  @override
  String get printScriptOther => 'Text in other scripts';

  @override
  String get printLblTasks => 'Tasks';

  @override
  String get printLblWeek => 'Weekly planner';

  @override
  String get printLblDashboard => 'Dashboard';

  @override
  String get printLblStandup => 'Standup';

  @override
  String get printLblGenerated => 'Generated';

  @override
  String get printLblWeekOf => 'Week of';

  @override
  String get printLblInbox => 'Inbox';

  @override
  String get printLblTask => 'Task';

  @override
  String get printLblDue => 'Due';

  @override
  String get printLblPriority => 'Priority';

  @override
  String get printLblStatus => 'Status';

  @override
  String get printLblTime => 'Time';

  @override
  String get printLblHabits => 'Habits';

  @override
  String get printLblNothing => 'Nothing';

  @override
  String get printLblOpenTasks => 'Open tasks';

  @override
  String get printLblDueToday => 'Due today';

  @override
  String get printLblOverdue => 'Overdue';

  @override
  String get printLblCompletedToday => 'Completed today';

  @override
  String get printLblFocusMinutes => 'Focus minutes';

  @override
  String get printLblHabitsDone => 'Habits done';

  @override
  String get printLblToday => 'Today';

  @override
  String get printLblDoneYesterday => 'Done yesterday';

  @override
  String get printLblDoingToday => 'Doing today';

  @override
  String get printLblBlockers => 'Blockers';

  @override
  String get printLblNone => 'None';

  @override
  String get printLblDoneMark => 'x';

  @override
  String get langHubTitle => 'Language and number format';

  @override
  String langHubBody(String language, String numbers) {
    return 'Language: $language. Numbers: $numbers.';
  }

  @override
  String get langKeywords =>
      'language locale translation english urdu chinese arabic spanish espanol number format digits numerals arabic indic decimal separator';

  @override
  String get langTitle => 'App language';

  @override
  String get langBody =>
      'Choose the language TaskFlow is shown in. A change shows at once.';

  @override
  String get langLabel => 'App language';

  @override
  String get langSheetTitle => 'Choose a language';

  @override
  String get langEmpty => 'No languages are available.';

  @override
  String get langSystem => 'Follow the system';

  @override
  String langSystemNamed(String language) {
    return 'Follow the system ($language)';
  }

  @override
  String get langNumTitle => 'Number format';

  @override
  String get langNumBody =>
      'How figures are written on Today, in Student mode and in money amounts.';

  @override
  String get langNumLabel => 'Number format';

  @override
  String get langNumWestern => 'Western digits (1,234.56)';

  @override
  String get langNumNative => 'Arabic-Indic digits (١٬٢٣٤٫٥٦)';

  @override
  String get langNumShortWestern => 'Western digits';

  @override
  String get langNumShortNative => 'Arabic-Indic digits';

  @override
  String get langNumNote =>
      'Arabic-Indic digits apply in Arabic and Urdu. Other languages keep Western digits.';

  @override
  String get logbookTitle => 'Logbook';

  @override
  String get logbookIntro =>
      'Tasks you completed, newest first, grouped by the day you finished them.';

  @override
  String get logbookBack => 'Back to Tasks';

  @override
  String get logbookToday => 'Today';

  @override
  String get logbookYesterday => 'Yesterday';

  @override
  String logbookDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '$count task',
    );
    return '$_temp0';
  }

  @override
  String logbookDoneAt(String time) {
    return 'Done at $time';
  }

  @override
  String logbookDoneAtIn(String time, String project) {
    return 'Done at $time in $project';
  }

  @override
  String logbookRowLabel(String title, String detail) {
    return 'Open $title. $detail';
  }

  @override
  String get logbookEmptyTitle => 'Nothing completed yet';

  @override
  String get logbookEmptyBody =>
      'Tasks you finish appear here, newest first, so you can look back at what you got done.';

  @override
  String get logbookEmptyAction => 'Go to Tasks';

  @override
  String get logbookLoadMore => 'Show earlier tasks';

  @override
  String get logbookPaletteCommand => 'Go to Logbook';

  @override
  String get dnoteTitle => 'Today\'s note';

  @override
  String get dnoteLink => 'Today\'s note';

  @override
  String get dnoteCreatedToast => 'Created today\'s note.';

  @override
  String get dnoteErrorTitle => 'Today\'s note could not be opened';

  @override
  String get dnoteError => 'Nothing was changed. Try again.';

  @override
  String get dnoteRetry => 'Try again';

  @override
  String get dnotePaletteCommand => 'Open today\'s note';

  @override
  String get sviewTitle => 'Saved views';

  @override
  String get sviewEmptyTitle => 'No saved views yet';

  @override
  String get sviewEmptyBody =>
      'Save the current view, filters, sort and grouping under a name and bring them back in one tap. Views stay on this device.';

  @override
  String get sviewSaveCurrent => 'Save current view';

  @override
  String get sviewSaveTitle => 'Save this view';

  @override
  String get sviewSaveBody =>
      'Keeps the current view mode, filters, sort and grouping.';

  @override
  String get sviewNameField => 'View name';

  @override
  String get sviewSaveConfirm => 'Save';

  @override
  String get sviewRenameTitle => 'Rename view';

  @override
  String get sviewRenameConfirm => 'Rename';

  @override
  String get sviewCancel => 'Cancel';

  @override
  String get sviewNameRequired => 'Give the view a name.';

  @override
  String sviewNameTooLong(int max) {
    return 'Use $max characters or fewer.';
  }

  @override
  String get sviewNameTaken => 'A view with that name already exists.';

  @override
  String sviewFull(int max) {
    return 'You can keep up to $max saved views. Delete one to save another.';
  }

  @override
  String sviewSavedToast(String name) {
    return 'Saved view “$name”.';
  }

  @override
  String sviewDeletedToast(String name) {
    return 'Deleted view “$name”.';
  }

  @override
  String sviewApplyLabel(String name, String summary) {
    return 'Apply view $name. $summary';
  }

  @override
  String sviewMoreLabel(String name) {
    return 'Actions for view $name';
  }

  @override
  String get sviewRename => 'Rename';

  @override
  String get sviewDelete => 'Delete';

  @override
  String get sviewProjectGone => 'Project: deleted';

  @override
  String get sviewTagGone => 'Tag: deleted';

  @override
  String sviewSummaryText(String text) {
    return 'Text: $text';
  }

  @override
  String sviewAppliedMissingProject(String name) {
    return 'Applied “$name”. Its project no longer exists, so that filter was left out.';
  }

  @override
  String sviewAppliedMissingTag(String name) {
    return 'Applied “$name”. Its tag no longer exists, so that filter was left out.';
  }

  @override
  String sviewAppliedMissingBoth(String name) {
    return 'Applied “$name”. Its project and tag no longer exist, so those filters were left out.';
  }

  @override
  String get sviewLoadErrorTitle => 'Saved views could not load';

  @override
  String get sviewLoadError => 'Your tasks are not affected. Try again.';

  @override
  String get sviewRetry => 'Try again';

  @override
  String get sviewPaletteCommand => 'Open saved views';

  @override
  String get schedTitle => 'Schedule';

  @override
  String get schedBack => 'Back to Tasks';

  @override
  String schedIntro(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'What your repeating tasks will put on the next $_temp0.';
  }

  @override
  String get schedEmptyNoRulesTitle => 'No repeating tasks yet';

  @override
  String get schedEmptyNoRules =>
      'Make a task repeat and its coming dates appear here, day by day.';

  @override
  String get schedEmptyWindowTitle => 'Nothing scheduled';

  @override
  String schedEmptyWindow(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: 'day',
    );
    return 'No repeating task lands in the next $_temp0. Paused and ended ones are not listed.';
  }

  @override
  String get schedToday => 'Today';

  @override
  String get schedTomorrow => 'Tomorrow';

  @override
  String schedDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '$count task',
    );
    return '$_temp0';
  }

  @override
  String get schedPaletteCommand => 'Go to Schedule';

  @override
  String get heatTitle => 'Year heatmap';

  @override
  String get heatSubtitle =>
      'Tasks finished, habits ticked or minutes of focus, one square for every day.';

  @override
  String get heatOpen => 'Year view';

  @override
  String get heatBack => 'Back to Calendar';

  @override
  String get heatPaletteCommand => 'Open the year heatmap';

  @override
  String get heatYearLabel => 'Year';

  @override
  String get heatPreviousYear => 'Previous year';

  @override
  String get heatNextYear => 'Next year';

  @override
  String get heatThisYear => 'This year';

  @override
  String get heatMetricLabel => 'What to count';

  @override
  String get heatMetricAll => 'Tasks and habits';

  @override
  String get heatMetricTasks => 'Tasks';

  @override
  String get heatMetricHabits => 'Habits';

  @override
  String get heatTotal => 'Completed';

  @override
  String get heatCurrentStreak => 'Current streak';

  @override
  String get heatLongestStreak => 'Longest streak';

  @override
  String get heatBestDay => 'Best day';

  @override
  String get heatActiveDays => 'Days with a completion';

  @override
  String get heatNone => 'None yet';

  @override
  String heatDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String heatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completions',
      one: '$count completion',
    );
    return '$_temp0';
  }

  @override
  String heatBestDayValue(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completions',
      one: '$count completion',
    );
    return '$dateString, $_temp0';
  }

  @override
  String heatDayLabel(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completions',
      one: '$count completion',
      zero: 'nothing completed',
    );
    return '$dateString: $_temp0';
  }

  @override
  String heatDayBreakdown(int tasks, int habits) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tasks',
      one: '$tasks task',
    );
    String _temp1 = intl.Intl.pluralLogic(
      habits,
      locale: localeName,
      other: '$habits habit days',
      one: '$habits habit day',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get heatSelectHint =>
      'Select a day to see what was completed. With the keyboard, use the arrow keys.';

  @override
  String heatGridLabel(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completions',
      one: '$count completion',
    );
    return 'Year heatmap $year: $_temp0';
  }

  @override
  String heatMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String heatMonthLong(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get heatLegendLess => 'Less';

  @override
  String get heatLegendMore => 'More';

  @override
  String get heatShowTable => 'Show as table';

  @override
  String get heatShowGrid => 'Show as grid';

  @override
  String get heatTableCaption => 'Completions by month';

  @override
  String get heatTableMonth => 'Month';

  @override
  String get heatTableTasks => 'Tasks';

  @override
  String get heatTableHabits => 'Habits';

  @override
  String get heatTableTotal => 'Total';

  @override
  String heatEmptyTitle(String year) {
    return 'Nothing completed in $year';
  }

  @override
  String get heatEmptyBody =>
      'Finish a task or tick a habit and its day fills in here.';

  @override
  String get heatErrorTitle => 'The heatmap could not be loaded';

  @override
  String get heatErrorBody => 'Your tasks and habits are safe. Try again.';

  @override
  String get heatPeriodLabel => 'Period';

  @override
  String get heatPeriodLast12 => 'Last 12 months';

  @override
  String get heatPeriodYear => 'Pick a year';

  @override
  String heatRangeLabel(DateTime from, DateTime to) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMM(localeName);
    final String fromString = fromDateFormat.format(from);
    final intl.DateFormat toDateFormat = intl.DateFormat.yMMM(localeName);
    final String toString = toDateFormat.format(to);

    return '$fromString to $toString';
  }

  @override
  String get heatMetricFocus => 'Focus minutes';

  @override
  String get heatFocusTotal => 'Focused';

  @override
  String heatMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '$count minute',
    );
    return '$_temp0';
  }

  @override
  String heatBestDayMinutes(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '$count minute',
    );
    return '$dateString, $_temp0';
  }

  @override
  String heatFocusDayLabel(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes of focus',
      one: '$count minute of focus',
      zero: 'no focus time',
    );
    return '$dateString: $_temp0';
  }

  @override
  String get heatFocusActiveDays => 'Days with focus time';

  @override
  String heatFocusGridLabel(String period, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '$count minute',
    );
    return 'Focus heatmap $period: $_temp0';
  }

  @override
  String get heatTableCaptionFocus => 'Focus minutes by month';

  @override
  String get heatEmptyRange => 'Nothing completed in the last 12 months';

  @override
  String heatFocusEmptyTitle(String year) {
    return 'No focus time in $year';
  }

  @override
  String get heatFocusEmptyRange => 'No focus time in the last 12 months';

  @override
  String get heatFocusEmptyBody =>
      'Finish a focus session and its day fills in here.';

  @override
  String get stmtTitle => 'Statements';

  @override
  String get stmtPaletteCommand => 'Open monthly statements';

  @override
  String get stmtOpenForAccount => 'Statement';

  @override
  String get stmtAccountLabel => 'Account';

  @override
  String get stmtThisMonth => 'This month';

  @override
  String get stmtOpening => 'Opening balance';

  @override
  String get stmtClosing => 'Closing balance';

  @override
  String get stmtMoneyIn => 'Money in';

  @override
  String get stmtMoneyOut => 'Money out';

  @override
  String get stmtLinesTitle => 'Rows this month';

  @override
  String get stmtColDate => 'Date';

  @override
  String get stmtColDescription => 'Description';

  @override
  String get stmtColCategory => 'Category';

  @override
  String get stmtColChange => 'Change';

  @override
  String get stmtColBalance => 'Balance';

  @override
  String stmtDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String stmtDateAndCategory(String date, String category) {
    return '$date, $category';
  }

  @override
  String stmtRowLabel(
      String date, String description, String change, String balance) {
    return '$date, $description, change $change, balance $balance';
  }

  @override
  String stmtBalanceRowLabel(String date, String description, String balance) {
    return '$date, $description, balance $balance';
  }

  @override
  String get stmtUncategorised => 'Uncategorised';

  @override
  String get stmtKindTransfer => 'Transfer';

  @override
  String get stmtKindContribution => 'Savings contribution';

  @override
  String get stmtKindRepayment => 'Debt repayment';

  @override
  String get stmtEdited => 'edited';

  @override
  String get stmtReversal => 'reversal';

  @override
  String get stmtByCategory => 'Spending by category';

  @override
  String stmtLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voided or replaced rows are not on this statement.',
      one: '$count voided or replaced row is not on this statement.',
    );
    return '$_temp0';
  }

  @override
  String get stmtAuditLink => 'Open the audit view';

  @override
  String get stmtEmptyTitle => 'No transactions this month';

  @override
  String get stmtEmptyBody =>
      'The account had no activity. The opening and closing balance are the same.';

  @override
  String get stmtNoAccountsTitle => 'No accounts yet';

  @override
  String get stmtNoAccountsBody =>
      'Add an account and its months show up here as statements.';

  @override
  String get stmtNoAccountsAction => 'Add an account';

  @override
  String get stmtErrorTitle => 'The statement is unavailable';

  @override
  String get stmtErrorBody =>
      'The ledger could not be read, so no balance is shown. Your records are unchanged.';

  @override
  String get stmtExportPdf => 'Export PDF';

  @override
  String get stmtExportCsv => 'Export CSV';

  @override
  String get stmtExportSection => 'Monthly statement';

  @override
  String get stmtExportPdfTitle => 'Monthly statement (PDF)';

  @override
  String get stmtExportCsvTitle => 'Monthly statement (CSV)';

  @override
  String stmtExportBody(String account, String month) {
    return '$account, $month. Choose the account and month on the Statements screen.';
  }

  @override
  String get stmtExportNoAccount => 'Add an account to print a statement.';

  @override
  String get stmtExportChange => 'Choose account and month';

  @override
  String get stmtPrintTitle => 'Statement';

  @override
  String get stmtPrintPeriod => 'Period';

  @override
  String get stmtBasisLabel => 'Basis';

  @override
  String get stmtBasisCurrent => 'As corrected';

  @override
  String get stmtBasisRecorded => 'As recorded';

  @override
  String get stmtBasisCurrentNote =>
      'Balances as corrected: every correction and void made since is applied, so the closing balance is the account\'s balance at the month end today.';

  @override
  String stmtBasisRecordedNote(String month) {
    return 'Balances as recorded at the end of $month: rows entered later are left out, and rows corrected or voided since are shown as they were, marked.';
  }

  @override
  String get stmtCorrectedLater => 'corrected later';

  @override
  String get stmtVoidedLater => 'voided later';

  @override
  String stmtEnteredLater(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count rows for this month were entered after it ended and are not on this statement.',
      one:
          '$count row for this month was entered after it ended and is not on this statement.',
    );
    return '$_temp0';
  }

  @override
  String stmtCompareTitle(String month) {
    return 'Against $month';
  }

  @override
  String stmtCompareRow(String amount, String previous, String change) {
    return '$amount, against $previous ($change)';
  }

  @override
  String get stmtCompareCategories => 'Spending by category, both months';

  @override
  String get stmtPrintBasisCurrent =>
      'Basis: as corrected. Every later correction and void is applied.';

  @override
  String get stmtPrintBasisRecorded =>
      'Basis: as recorded at the end of the month. Rows entered later are left out; later corrections and voids are not applied and are marked.';

  @override
  String get stmtPrintComparison => 'Against the month before';

  @override
  String get stmtPrintDifference => 'Difference';

  @override
  String get fanlTitle => 'Trends';

  @override
  String get fanlSubtitle =>
      'How your money moved over time. Every chart has its numbers one tap away.';

  @override
  String get fanlPaletteCommand => 'Open finance trends';

  @override
  String get fanlPeriodLabel => 'Period';

  @override
  String fanlPeriodMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '$count month',
    );
    return '$_temp0';
  }

  @override
  String get fanlPeriodAll => 'All time';

  @override
  String get fanlNoAccountsTitle => 'No accounts yet';

  @override
  String get fanlNoAccountsBody =>
      'Add an account and a few transactions to see how your money moves.';

  @override
  String get fanlNoAccountsAction => 'Add an account';

  @override
  String fanlMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get fanlUncategorised => 'Uncategorised';

  @override
  String get fanlNetWorthTitle => 'Net worth over time';

  @override
  String get fanlNetWorthSubtitle =>
      'Everything you hold, at the end of each month';

  @override
  String get fanlNeedsNetWorth =>
      'at least one account and two months to compare';

  @override
  String fanlNetWorthSummary(String first, String firstMonth, String last,
      String lastMonth, String change) {
    return 'Net worth went from $first in $firstMonth to $last in $lastMonth, a change of $change.';
  }

  @override
  String get fanlCashFlowTitle => 'Income and expenses by month';

  @override
  String get fanlCashFlowSubtitle =>
      'What came in and what went out each month';

  @override
  String get fanlNeedsCashFlow =>
      'at least one income or expense in this period';

  @override
  String get fanlLegendIncome => 'Income';

  @override
  String get fanlLegendExpense => 'Expenses';

  @override
  String fanlCashFlowSummary(String income, String expense, String net) {
    return 'Income $income, expenses $expense, net $net over this period.';
  }

  @override
  String fanlCashFlowRow(String income, String expense, String net) {
    return 'Income $income, expenses $expense, net $net';
  }

  @override
  String get fanlCategoriesTitle => 'Top spending categories';

  @override
  String get fanlCategoriesSubtitle => 'Ranked by net spending in this period';

  @override
  String get fanlNeedsCategories => 'at least one expense in this period';

  @override
  String fanlShare(int percent) {
    return '$percent%';
  }

  @override
  String fanlCategoryValue(String amount, String share) {
    return '$amount ($share)';
  }

  @override
  String fanlCategoriesSummary(String category, String amount, String share) {
    return '$category is the biggest at $amount, $share of all spending.';
  }

  @override
  String get fanlTrendTitle => 'Category spending by month';

  @override
  String get fanlTrendSubtitle =>
      'The three biggest categories, month by month';

  @override
  String get fanlNeedsTrend => 'spending in at least two months';

  @override
  String fanlTrendSummary(String category, String first, String last) {
    return 'Monthly spending in the three biggest categories, led by $category, from $first to $last.';
  }

  @override
  String get fanlSavingsTitle => 'Savings rate';

  @override
  String get fanlSavingsSubtitle =>
      'The share of income you kept after spending';

  @override
  String get fanlNeedsSavings => 'some income in this period';

  @override
  String fanlSavingsSummary(String rate, String income, String expense) {
    return 'You kept $rate of your income over this period: $income in, $expense out.';
  }

  @override
  String fanlSavingsRow(String rate, String income, String expense) {
    return '$rate ($income in, $expense out)';
  }

  @override
  String get fanlSavingsNoIncome => 'No income, so no rate';

  @override
  String get fanlProjectionTitle => 'This month so far';

  @override
  String get fanlProjectionSubtitle =>
      'Where spending is heading at the pace so far';

  @override
  String get fanlNeedsProjection =>
      'spending this month and at least two days of it gone';

  @override
  String fanlProjectionEstimate(String amount, String month) {
    return 'About $amount by the end of $month';
  }

  @override
  String fanlProjectionBasis(String spent, String elapsed, String total) {
    return 'Based on $spent spent in $elapsed of $total days, at the same pace every day. Rounded, because a few days of spending are only a guide.';
  }

  @override
  String fanlProjectionTooEarly(String spent) {
    return 'Spent $spent so far. Check back after the second day for a projection.';
  }

  @override
  String get fanlProjectionRowSpent => 'Spent so far';

  @override
  String get fanlProjectionRowDays => 'Days gone';

  @override
  String fanlProjectionRowDaysValue(String elapsed, String total) {
    return '$elapsed of $total';
  }

  @override
  String get fanlProjectionRowEstimate => 'Month end at this pace (rounded)';

  @override
  String get fanlPayeesTitle => 'Top payees';

  @override
  String get fanlPayeesSubtitle =>
      'Where the money went, by the description on each expense';

  @override
  String get fanlNeedsPayees =>
      'at least one expense with a description in this period';

  @override
  String fanlPayeeValue(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments',
      one: '$count payment',
    );
    return '$amount, $_temp0';
  }

  @override
  String fanlPayeesSummary(String payee, String amount) {
    return '$payee is the biggest at $amount.';
  }

  @override
  String get fanlPatternTitle => 'Spending by weekday';

  @override
  String get fanlPatternSubtitle =>
      'Average spent on each day of the week, up to today';

  @override
  String fanlPatternSummary(DateTime weekday, String amount) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);

    return '$weekdayString has the highest average spending, $amount a day.';
  }

  @override
  String fanlPatternRow(String average, String total, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return '$average a day, $total over $_temp0';
  }

  @override
  String get fanlCompareTitle => 'Month against month';

  @override
  String get fanlCompareSubtitle =>
      'Spending in one month against the month before, by category';

  @override
  String get fanlCompareMonthLabel => 'Month to compare';

  @override
  String get fanlNeedsCompare => 'spending in this month or the month before';

  @override
  String fanlCompareSummary(String after, String spendAfter, String before,
      String spendBefore, String change) {
    return 'Spending in $after was $spendAfter, against $spendBefore in $before: $change.';
  }

  @override
  String fanlCompareMore(String amount, String percent) {
    return '$amount more ($percent)';
  }

  @override
  String fanlCompareLess(String amount, String percent) {
    return '$amount less ($percent)';
  }

  @override
  String fanlCompareMoreNoBase(String amount) {
    return '$amount more, with nothing the month before';
  }

  @override
  String get fanlCompareSame => 'the same';

  @override
  String fanlCompareRow(String before, String after) {
    return '$before then $after';
  }

  @override
  String fanlCompareNotOver(String month) {
    return '$month is not over yet, so it holds fewer days than the month before.';
  }

  @override
  String fanlDrillButton(String category) {
    return 'See $category transactions';
  }

  @override
  String get fanlExportCsv => 'Export CSV';

  @override
  String get fanlExportTitle => 'Save the trends as CSV';

  @override
  String get wkstTitle => 'First day of the week';

  @override
  String get wkstBody =>
      'Calendar weeks and months, the year heatmap and the weekday charts start on this day.';

  @override
  String wkstLanguage(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'Follow the language ($dayString)';
  }

  @override
  String wkstDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get tourWelcomeTitle => 'Welcome to TaskFlow';

  @override
  String get tourWelcomeBody =>
      'A short look at where things are. It takes about a minute, and you can stop at any step.';

  @override
  String get tourNavTitle => 'Everything has a place';

  @override
  String get tourNavBodyDesktop =>
      'The sidebar holds Today, Tasks and every module you chose. Modules you hid in Settings are not shown.';

  @override
  String get tourNavBodyAndroid =>
      'The bar at the bottom holds Today, Tasks, Calendar and Focus. More opens everything else.';

  @override
  String get tourCaptureTitle => 'Add anything fast';

  @override
  String get tourCaptureBodyDesktop =>
      'New opens quick capture. Type a task with a date or a tag, such as \"call Sam tomorrow #home\". Ctrl+N works from anywhere.';

  @override
  String get tourCaptureBodyAndroid =>
      'The add button opens quick capture. Type a task with a date or a tag, such as \"call Sam tomorrow #home\".';

  @override
  String get tourSearchTitle => 'Find and jump';

  @override
  String get tourSearchBodyDesktop =>
      'Search finds tasks, notes and screens, and runs commands. Ctrl+K opens it from anywhere.';

  @override
  String get tourSearchBodyAndroid =>
      'Search finds tasks, notes and screens, and runs commands.';

  @override
  String get tourFocusTitle => 'Focus on one thing';

  @override
  String get tourFocusBody =>
      'Focus runs a timer for the task in front of you and keeps a record of your sessions.';

  @override
  String get tourReplayTitle => 'That is the tour';

  @override
  String get tourReplayBody =>
      'You can take it again any time from Settings, Help.';

  @override
  String get tourOfferLabel => 'Guided tour offer';

  @override
  String get tourOfferTitle => 'New here?';

  @override
  String get tourOfferBody =>
      'Take a one-minute tour of where things are. You can stop at any step.';

  @override
  String get tourOfferStart => 'Take the tour';

  @override
  String get tourOfferLater => 'Not now';

  @override
  String get tourBubbleLabel => 'Guided tour';

  @override
  String tourStepCount(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get tourNotOnScreen =>
      'This part is not on screen right now, so it is not highlighted.';

  @override
  String get tourNext => 'Next';

  @override
  String get tourBack => 'Back';

  @override
  String get tourDone => 'Done';

  @override
  String get tourSkip => 'Skip tour';

  @override
  String get tourHelpStart => 'Take the guided tour';

  @override
  String get tourPaletteCommand => 'Take the guided tour';

  @override
  String get updChecking => 'Checking for a newer version…';

  @override
  String updUpToDate(String version, String build) {
    return 'You have the newest version, $version (build $build).';
  }

  @override
  String get updOffline =>
      'The release page could not be reached. Check your connection and try again.';

  @override
  String get updBadData =>
      'The release page answered, but not with version details TaskFlow can read. Nothing was changed.';

  @override
  String updServerError(int status) {
    return 'The release page answered with an error ($status). Try again later.';
  }

  @override
  String get updNoVersion =>
      'The installed version could not be read, so nothing could be compared.';

  @override
  String updAvailable(String version) {
    return 'TaskFlow $version is available';
  }

  @override
  String updPublished(String date) {
    return 'Released $date';
  }

  @override
  String get updNotesTitle => 'What changed';

  @override
  String get updNoNotes => 'This release has no notes.';

  @override
  String get updNoAsset =>
      'This release has no file for this device. See the release page.';

  @override
  String updSize(String size) {
    return 'Download size: $size';
  }

  @override
  String updChecksum(String hash) {
    return 'SHA-256: $hash';
  }

  @override
  String get updHowAndroid =>
      '\"Get the update\" opens the file in your browser. When it has downloaded, open it and Android asks before installing. Compare the SHA-256 above if you want to be sure it is the right file.';

  @override
  String get updHowDesktop =>
      '\"Get the update\" opens the installer in your browser. Run it when it has downloaded; your data stays where it is. Compare the SHA-256 above if you want to be sure it is the right file.';

  @override
  String get updGet => 'Get the update';

  @override
  String get updOpenPage => 'Open the release page';

  @override
  String get updOpenFailed =>
      'The browser could not be opened. Nothing was downloaded.';

  @override
  String updLastChecked(String when) {
    return 'Last checked $when';
  }

  @override
  String get updAutoLabel => 'Check for updates once a week';

  @override
  String get updPrivacy =>
      'A check only downloads a small version file from the release page. Nothing about you, this device or your data is sent. The weekly check is off unless you turn it on.';

  @override
  String updToast(String version) {
    return 'TaskFlow $version is available.';
  }

  @override
  String get updToastAction => 'See';

  @override
  String get updPaletteCommand => 'Check for updates';

  @override
  String get vmodelTitle => 'Voice input';

  @override
  String get vmodelBack => 'Back to Settings';

  @override
  String get vmodelRowTitle => 'Voice input';

  @override
  String get vmodelRowBody =>
      'Speak tasks into quick capture, recognised on this device';

  @override
  String get vmodelKeywords =>
      'voice speech microphone dictation speak model download offline';

  @override
  String get vmodelUnsupportedTitle => 'Not available on this device';

  @override
  String get vmodelUnsupportedBody =>
      'In this build, voice input works on Android only. Typing works as always.';

  @override
  String get vmodelSwitchTitle => 'Voice input';

  @override
  String get vmodelSwitchBody =>
      'Off until you turn it on. When it is on, Speak in quick capture listens, and you check the text before it is used.';

  @override
  String get vmodelSwitchLabel => 'Use voice input';

  @override
  String get vmodelSaveFailed =>
      'That change could not be saved. Nothing was changed.';

  @override
  String get vmodelNeedsModel =>
      'Voice input is on, but it needs the speech model below first.';

  @override
  String get vmodelModelTitle => 'Speech model';

  @override
  String vmodelModelBody(String size) {
    return 'Speech is recognised on this device by a model of $size. It is not part of the app: it is downloaded once, when you ask, from Hugging Face (or its mirror if that cannot be reached), and checked before it is used.';
  }

  @override
  String get vmodelStatusChecking => 'Checking for the model…';

  @override
  String get vmodelStatusMissing => 'Not downloaded.';

  @override
  String vmodelStatusDownloading(String received, String total) {
    return 'Downloading: $received of $total';
  }

  @override
  String vmodelStatusInstalled(String size) {
    return 'Downloaded and checked ($size). Voice input works without a connection.';
  }

  @override
  String get vmodelFailedOffline =>
      'The download could not reach the model host. Nothing was kept. Check your connection and try again.';

  @override
  String get vmodelFailedChecksum =>
      'A downloaded file did not match what was expected, so it was thrown away. Try again.';

  @override
  String get vmodelFailedStorage =>
      'The model could not be stored on this device. Free some space and try again.';

  @override
  String get vmodelFailedCancelled => 'Download cancelled. Nothing was kept.';

  @override
  String get vmodelProgressLabel => 'Download progress';

  @override
  String vmodelDownload(String size) {
    return 'Download the model ($size)';
  }

  @override
  String get vmodelCancel => 'Cancel download';

  @override
  String get vmodelDelete => 'Delete the model';

  @override
  String get vmodelConsentTitle => 'Download the speech model?';

  @override
  String get vmodelConsentConfirm => 'Download';

  @override
  String get vmodelConsentCancel => 'Not now';

  @override
  String get vmodelDeleteTitle => 'Delete the speech model?';

  @override
  String get vmodelDeleteBody =>
      'Voice input stops working until you download the model again. Your tasks are not affected.';

  @override
  String get vmodelDeleteConfirm => 'Delete';

  @override
  String get vmodelPrivacyTitle => 'What happens to your voice';

  @override
  String get vmodelPrivacyBody =>
      'Audio is turned into text on this device and then dropped. It is never saved, never sent anywhere, and nothing is ever recorded in the background. Only the words you accept are kept, as the text of a task.';

  @override
  String get vmodelPanelOff =>
      'Voice input is off. Turn it on in Settings, Voice input. Typing works as always.';

  @override
  String get vmodelPanelNoModel =>
      'Voice input needs its speech model, which is not downloaded yet. Typing works as always.';

  @override
  String get vmodelPanelOpenSettings => 'Open voice settings';

  @override
  String get vmodelPaletteCommand => 'Voice input settings';

  @override
  String get vmodelLanguageTitle => 'Language you speak';

  @override
  String get vmodelLanguageBody =>
      'Each language has its own speech model, downloaded separately when you ask.';

  @override
  String vmodelLanguageAuto(String language) {
    return 'Same as the app: $language';
  }

  @override
  String vmodelLanguageAutoFallback(String language) {
    return 'Same as the app: $language has no speech model, so English is used';
  }

  @override
  String vmodelLanguageNone(String language) {
    return 'There is no speech model for $language: sherpa-onnx, the offline engine TaskFlow uses, publishes no streaming model for it yet. Choose another language to speak, or type.';
  }

  @override
  String get vmodelLanguageLocked =>
      'Finish or cancel the download before you choose another language.';

  @override
  String vmodelUnderstandsOne(String language) {
    return 'This model understands $language.';
  }

  @override
  String get vmodelUnderstandsMulti =>
      'This model understands Arabic, Chinese, English, Indonesian, Japanese, Russian, Thai and Vietnamese. It is large because it holds them all.';

  @override
  String vmodelConsentFor(
      String language, String size, String host, String mirror) {
    return 'TaskFlow will download the $language speech model, $size, from $host (or from $mirror if that cannot be reached). Use Wi-Fi if your data is limited. After that, speech is recognised on this device: audio never leaves it and is never saved. The microphone is asked for only when you press Speak.';
  }

  @override
  String get appblockLimitsTitle => 'What app blocking can and cannot do';

  @override
  String get appblockLimitsDoes =>
      'While a focus session runs, TaskFlow checks about once a second which app is open. If it is on your list, a notice covers it with a button back to TaskFlow.';

  @override
  String get appblockLimitsDelay =>
      'A blocked app may show for a moment before the notice appears.';

  @override
  String get appblockLimitsProcess =>
      'It works while TaskFlow is running, which the focus timer keeps it doing. If Android closes TaskFlow, blocking stops.';

  @override
  String get appblockLimitsSites => 'Websites are not blocked, in any browser.';

  @override
  String get appblockLimitsEscape =>
      'It is a nudge, not a lock: you can always end the session, use an override, or take the permissions away in system settings.';

  @override
  String get appblockChoose => 'Choose apps';

  @override
  String get appblockPickerTitle => 'Choose apps to block';

  @override
  String get appblockPickerBody =>
      'Apps you switch on are blocked during focus sessions, and during your blocking schedule if you set one, while blocking is on.';

  @override
  String get appblockPickerSearch => 'Search apps';

  @override
  String get appblockPickerClear => 'Clear search';

  @override
  String get appblockPickerLoading => 'Loading apps';

  @override
  String get appblockPickerFailed =>
      'The apps on this device could not be listed. You can still type a package name in the list.';

  @override
  String get appblockPickerNoMatch => 'No app matches that search.';

  @override
  String appblockPickerRow(String label, String package) {
    return '$label ($package)';
  }

  @override
  String get appblockPickerDone => 'Done';

  @override
  String get appblockScreenTitle => 'Blocked for now';

  @override
  String get appblockScreenBody =>
      'This app is on your blocking list right now. Go back to TaskFlow, or open it there with an override.';

  @override
  String get appblockScreenBack => 'Back to TaskFlow';

  @override
  String get appblockScheduleTitle => 'Block on a schedule';

  @override
  String get appblockScheduleBody =>
      'Also block the apps on your list on these days and hours, without a focus session. Blocking must be switched on above.';

  @override
  String get appblockScheduleToggle => 'Use the schedule';

  @override
  String get appblockScheduleDays => 'Days';

  @override
  String get appblockScheduleFrom => 'From';

  @override
  String get appblockScheduleUntil => 'Until';

  @override
  String get appblockScheduleOvernight =>
      'The end is before the start, so each window runs past midnight into the next day.';

  @override
  String get appblockScheduleNoDays => 'Choose at least one day.';

  @override
  String get appblockScheduleSame =>
      'The start and the end are the same time, so the schedule blocks nothing.';

  @override
  String appblockScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'The schedule is on now, until $timeString.';
  }

  @override
  String appblockScheduleNext(String when) {
    return 'Next scheduled block: $when.';
  }

  @override
  String get appblockScheduleLimit =>
      'Scheduled blocking works only while TaskFlow is running. Outside a focus session nothing keeps it running, so Android may close it, and then nothing is blocked until you open TaskFlow again.';

  @override
  String get appblockScheduleLocked =>
      'Strict mode holds the schedule while it blocks.';
}
