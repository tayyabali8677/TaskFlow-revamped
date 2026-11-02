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
      'The database could not be opened. Nothing was changed. The technical message is below.';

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
  String get errorGenericTitle => 'Something went wrong';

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
  String get tasksDetailTitle => 'Task';

  @override
  String get recurrenceTitle => 'Recurring tasks';

  @override
  String get remindersChannelName => 'Reminders';

  @override
  String get remindersChannelDescription => 'Task and habit reminders';

  @override
  String get searchPaletteTitle => 'Search and commands';

  @override
  String get searchPaletteBody =>
      'Search and commands arrive in a later phase.';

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
  String get dataBackupBackToSettings => 'Settings';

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
}
