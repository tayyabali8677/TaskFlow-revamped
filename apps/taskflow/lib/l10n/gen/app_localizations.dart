import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// The product name. Shown in the window title, the sidebar wordmark and the task switcher.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow'**
  String get appName;

  /// Navigation label for the twelve shell destinations (00-STAGE-A-DECISIONS section 2.2).
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get destToday;

  /// No description provided for @destInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get destInbox;

  /// No description provided for @destTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get destTasks;

  /// No description provided for @destCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get destCalendar;

  /// No description provided for @destProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get destProjects;

  /// No description provided for @destHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get destHabits;

  /// No description provided for @destFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get destFocus;

  /// No description provided for @destNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get destNotes;

  /// No description provided for @destFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get destFinance;

  /// No description provided for @destAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get destAnalytics;

  /// No description provided for @destAutomations.
  ///
  /// In en, this message translates to:
  /// **'Automations'**
  String get destAutomations;

  /// No description provided for @destSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get destSettings;

  /// Android bottom navigation item that opens the sheet listing the other destinations.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @navPrimaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Main navigation'**
  String get navPrimaryLabel;

  /// Tooltip and accessible name of the desktop sidebar toggle while the sidebar is expanded.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get navCollapseSidebar;

  /// No description provided for @navExpandSidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get navExpandSidebar;

  /// Accessible name of the quiet count beside Inbox in the sidebar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} task in Inbox} other{{count} tasks in Inbox}}'**
  String navInboxCount(int count);

  /// No description provided for @navMoreSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'More destinations'**
  String get navMoreSheetTitle;

  /// No description provided for @shellSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks, notes, projects'**
  String get shellSearchHint;

  /// No description provided for @shellSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get shellSearchClear;

  /// No description provided for @shellNewAction.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get shellNewAction;

  /// Placeholder panel opened by the New button and the Android add button until quick capture exists.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get shellCaptureTitle;

  /// No description provided for @shellCaptureBody.
  ///
  /// In en, this message translates to:
  /// **'Quick capture arrives in a later phase.'**
  String get shellCaptureBody;

  /// No description provided for @shellCaptureClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get shellCaptureClose;

  /// No description provided for @todayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayTitle;

  /// The long date shown beside the Today heading, for example Sunday, November 1.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String todayDate(DateTime date);

  /// No description provided for @todayOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get todayOverdue;

  /// No description provided for @todayDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get todayDueToday;

  /// Quiet count beside a section heading on Today.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} task} other{{count} tasks}}'**
  String todayTaskCount(int count);

  /// Due date on an overdue Today row, for example Due Oct 28.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String todayDueOn(DateTime date);

  /// No description provided for @todayEmptyNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Your day starts here'**
  String get todayEmptyNewTitle;

  /// No description provided for @todayEmptyNew.
  ///
  /// In en, this message translates to:
  /// **'Today lists what is due now and what is running late. Add a task above and it shows up here.'**
  String get todayEmptyNew;

  /// No description provided for @todayEmptyNothingDueTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing is due today'**
  String get todayEmptyNothingDueTitle;

  /// No description provided for @todayEmptyNothingDue.
  ///
  /// In en, this message translates to:
  /// **'No task is due today and none are overdue. Tasks with a due date appear here on the day.'**
  String get todayEmptyNothingDue;

  /// No description provided for @todayAllDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'All done for today'**
  String get todayAllDoneTitle;

  /// No description provided for @todayAllDone.
  ///
  /// In en, this message translates to:
  /// **'Everything that was due is finished.'**
  String get todayAllDone;

  /// No description provided for @todayLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Today could not be loaded'**
  String get todayLoadErrorTitle;

  /// No description provided for @todayLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your tasks are safe. Try again, and if it keeps happening restart TaskFlow.'**
  String get todayLoadError;

  /// No description provided for @todayRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get todayRetry;

  /// No description provided for @todayQuickAddLabel.
  ///
  /// In en, this message translates to:
  /// **'Add a task due today'**
  String get todayQuickAddLabel;

  /// No description provided for @todayQuickAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add a task due today'**
  String get todayQuickAddHint;

  /// No description provided for @todayQuickAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get todayQuickAddButton;

  /// No description provided for @todayQuickAddFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be added.'**
  String get todayQuickAddFailed;

  /// No description provided for @todayCompleteFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be updated.'**
  String get todayCompleteFailed;

  /// No description provided for @priorityLabel.
  ///
  /// In en, this message translates to:
  /// **'Priority: {level}'**
  String priorityLabel(String level);

  /// No description provided for @priorityVeryHigh.
  ///
  /// In en, this message translates to:
  /// **'Very high'**
  String get priorityVeryHigh;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get priorityHigh;

  /// No description provided for @priorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get priorityMedium;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get priorityLow;

  /// No description provided for @priorityVeryLow.
  ///
  /// In en, this message translates to:
  /// **'Very low'**
  String get priorityVeryLow;

  /// No description provided for @placeholderComingSoon.
  ///
  /// In en, this message translates to:
  /// **'This area arrives in a later phase.'**
  String get placeholderComingSoon;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAboutTitle;

  /// Row in Settings > About. Long-pressing it opens the developer notification check (P0 spike).
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersionRow(String version);

  /// No description provided for @spikeNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification check'**
  String get spikeNotifTitle;

  /// No description provided for @spikeNotifIntro.
  ///
  /// In en, this message translates to:
  /// **'Developer check for reminders that fire while TaskFlow is closed. Schedule one, then close the app completely.'**
  String get spikeNotifIntro;

  /// No description provided for @spikeRequestPermission.
  ///
  /// In en, this message translates to:
  /// **'Request permission'**
  String get spikeRequestPermission;

  /// No description provided for @spikeFireIn10s.
  ///
  /// In en, this message translates to:
  /// **'Remind me in 10 seconds'**
  String get spikeFireIn10s;

  /// No description provided for @spikeFireIn2m.
  ///
  /// In en, this message translates to:
  /// **'Remind me in 2 minutes'**
  String get spikeFireIn2m;

  /// No description provided for @spikeCancelAll.
  ///
  /// In en, this message translates to:
  /// **'Cancel scheduled reminders'**
  String get spikeCancelAll;

  /// No description provided for @spikeActionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get spikeActionOpen;

  /// No description provided for @spikeActionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get spikeActionDone;

  /// No description provided for @spikeReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow test reminder'**
  String get spikeReminderTitle;

  /// No description provided for @spikeReminderBody.
  ///
  /// In en, this message translates to:
  /// **'If you can read this with the app closed, scheduling works.'**
  String get spikeReminderBody;

  /// No description provided for @spikePermissionResult.
  ///
  /// In en, this message translates to:
  /// **'Permission: {result}'**
  String spikePermissionResult(String result);

  /// No description provided for @spikeScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for {time}. Pending: {count}.'**
  String spikeScheduled(String time, int count);

  /// No description provided for @spikeCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. Pending: {count}.'**
  String spikeCancelled(int count);

  /// No description provided for @spikeActivated.
  ///
  /// In en, this message translates to:
  /// **'Opened from a reminder: {location}, action: {action}'**
  String spikeActivated(String location, String action);

  /// No description provided for @spikeActionNone.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get spikeActionNone;

  /// No description provided for @spikeError.
  ///
  /// In en, this message translates to:
  /// **'Failed: {message}'**
  String spikeError(String message);

  /// No description provided for @bootstrapErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow could not start'**
  String get bootstrapErrorTitle;

  /// No description provided for @bootstrapErrorBody.
  ///
  /// In en, this message translates to:
  /// **'The database could not be opened. Nothing was changed. Try again; if it keeps happening, restart your device.'**
  String get bootstrapErrorBody;

  /// No description provided for @routeNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get routeNotFoundTitle;

  /// No description provided for @routeUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'This is no longer available'**
  String get routeUnavailableTitle;

  /// No description provided for @routeUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted, or the link is out of date.'**
  String get routeUnavailableBody;

  /// No description provided for @routeUnavailableGoToTasks.
  ///
  /// In en, this message translates to:
  /// **'Go to Tasks'**
  String get routeUnavailableGoToTasks;

  /// No description provided for @routeUnavailableGoToProjects.
  ///
  /// In en, this message translates to:
  /// **'Go to Projects'**
  String get routeUnavailableGoToProjects;

  /// No description provided for @routeNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'There is no page at {location}.'**
  String routeNotFoundBody(String location);

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get commonUnsavedTitle;

  /// No description provided for @commonUnsavedMessage.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. If you leave now they are lost.'**
  String get commonUnsavedMessage;

  /// No description provided for @commonUnsavedDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get commonUnsavedDiscard;

  /// No description provided for @commonUnsavedKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get commonUnsavedKeepEditing;

  /// No description provided for @commonUnsavedSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonUnsavedSave;

  /// Accessible name of a skeleton placeholder while data loads.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// Accessible name of the close button on every toast.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get commonDismiss;

  /// Shown by ErrorBoundary for any provider error. It never includes the exception text.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorGenericTitle;

  /// No description provided for @errorGenericBody.
  ///
  /// In en, this message translates to:
  /// **'Your data is safe. Try again, and if it keeps happening restart TaskFlow.'**
  String get errorGenericBody;

  /// No description provided for @errorComponentTitle.
  ///
  /// In en, this message translates to:
  /// **'This part could not be loaded'**
  String get errorComponentTitle;

  /// No description provided for @errorRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get errorRetry;

  /// No description provided for @errorRetrying.
  ///
  /// In en, this message translates to:
  /// **'Trying again'**
  String get errorRetrying;

  /// No description provided for @errorGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get errorGoBack;

  /// Error toast after an optimistic edit failed and the screen reverted it.
  ///
  /// In en, this message translates to:
  /// **'That change could not be saved. It was put back.'**
  String get errorWriteFailed;

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// No description provided for @undoDone.
  ///
  /// In en, this message translates to:
  /// **'Undone.'**
  String get undoDone;

  /// No description provided for @undoChanged.
  ///
  /// In en, this message translates to:
  /// **'That item was changed since, so the undo was skipped.'**
  String get undoChanged;

  /// No description provided for @undoExpired.
  ///
  /// In en, this message translates to:
  /// **'It is too late to undo that.'**
  String get undoExpired;

  /// Warning toast when undoing a tag delete is refused because a live tag has the same name.
  ///
  /// In en, this message translates to:
  /// **'A tag with that name exists now, so the undo was skipped.'**
  String get undoTagNameTaken;

  /// Error toast when the closure behind an Undo button throws.
  ///
  /// In en, this message translates to:
  /// **'That change could not be undone.'**
  String get undoFailed;

  /// No description provided for @recurrenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Recurring tasks'**
  String get recurrenceTitle;

  /// Name of the Android notification channel, shown in system settings.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersChannelName;

  /// No description provided for @remindersChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Task and habit reminders'**
  String get remindersChannelDescription;

  /// No description provided for @settingsAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearanceTitle;

  /// No description provided for @settingsDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Data and backup'**
  String get settingsDataTitle;

  /// No description provided for @settingsDataRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups and import'**
  String get settingsDataRowTitle;

  /// No description provided for @settingsDataRowBody.
  ///
  /// In en, this message translates to:
  /// **'Back up, restore, and bring in data from the old app.'**
  String get settingsDataRowBody;

  /// No description provided for @settingsDataRowBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'The last automatic backup did not finish. Open to see details.'**
  String get settingsDataRowBackupFailed;

  /// No description provided for @dataBackupBackToSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get dataBackupBackToSettings;

  /// No description provided for @dataBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Data and backup'**
  String get dataBackupTitle;

  /// No description provided for @backupSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backupSectionTitle;

  /// No description provided for @backupLocation.
  ///
  /// In en, this message translates to:
  /// **'Backups are kept on this device in {path}.'**
  String backupLocation(String path);

  /// No description provided for @backupKeepNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{TaskFlow keeps the newest backup.} other{TaskFlow keeps the newest {count} backups.}}'**
  String backupKeepNote(int count);

  /// Date of the newest backup, for example Oct 28, 2026.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}'**
  String backupLastBackup(DateTime date);

  /// No description provided for @backupNever.
  ///
  /// In en, this message translates to:
  /// **'No backup yet.'**
  String get backupNever;

  /// No description provided for @backupAutoLabel.
  ///
  /// In en, this message translates to:
  /// **'Back up automatically every {days, plural, =1{day} other{{days} days}}'**
  String backupAutoLabel(int days);

  /// Dates are short, for example Oct 28, 2026; times follow the locale, for example 9:05 AM.
  ///
  /// In en, this message translates to:
  /// **'The automatic backup on {date} did not finish. TaskFlow will try again tomorrow.'**
  String backupAutoFailed(DateTime date);

  /// No description provided for @backupNowButton.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNowButton;

  /// No description provided for @backupExportButton.
  ///
  /// In en, this message translates to:
  /// **'Export to file'**
  String get backupExportButton;

  /// No description provided for @backupRestoreFileButton.
  ///
  /// In en, this message translates to:
  /// **'Restore from file'**
  String get backupRestoreFileButton;

  /// No description provided for @backupBusyBackingUp.
  ///
  /// In en, this message translates to:
  /// **'Backing up'**
  String get backupBusyBackingUp;

  /// No description provided for @backupBusyExporting.
  ///
  /// In en, this message translates to:
  /// **'Preparing the export'**
  String get backupBusyExporting;

  /// No description provided for @backupBusyRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring. Do not close the app.'**
  String get backupBusyRestoring;

  /// No description provided for @backupListTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups on this device'**
  String get backupListTitle;

  /// No description provided for @backupEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No backups yet'**
  String get backupEmptyTitle;

  /// No description provided for @backupEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Back up now to create the first one.'**
  String get backupEmptyBody;

  /// Dates are short, for example Oct 28, 2026; times follow the locale, for example 9:05 AM.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String backupEntryWhen(DateTime date, DateTime time);

  /// No description provided for @backupVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get backupVerified;

  /// No description provided for @backupDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get backupDamaged;

  /// No description provided for @backupRestoreButton.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreButton;

  /// No description provided for @backupRestoreDamagedReason.
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged and cannot be restored.'**
  String get backupRestoreDamagedReason;

  /// No description provided for @backupLoadError.
  ///
  /// In en, this message translates to:
  /// **'The list of backups could not be read.'**
  String get backupLoadError;

  /// No description provided for @sizeBytes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 byte} other{{count} bytes}}'**
  String sizeBytes(int count);

  /// No description provided for @sizeKilobytes.
  ///
  /// In en, this message translates to:
  /// **'{value} KB'**
  String sizeKilobytes(String value);

  /// No description provided for @sizeMegabytes.
  ///
  /// In en, this message translates to:
  /// **'{value} MB'**
  String sizeMegabytes(String value);

  /// No description provided for @noticeBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Backup saved.'**
  String get noticeBackedUp;

  /// No description provided for @noticeBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be saved. Your data is unchanged.'**
  String get noticeBackupFailed;

  /// No description provided for @noticeExported.
  ///
  /// In en, this message translates to:
  /// **'Backup exported.'**
  String get noticeExported;

  /// No description provided for @noticeExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved. Choose another location and try again.'**
  String get noticeExportFailed;

  /// Dates are short, for example Oct 28, 2026; times follow the locale, for example 9:05 AM.
  ///
  /// In en, this message translates to:
  /// **'Restored {count, plural, =1{1 record} other{{count} records}} from the backup of {date}.'**
  String noticeRestored(int count, DateTime date);

  /// No description provided for @noticeRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'The restore did not finish. Your data was not changed.'**
  String get noticeRestoreFailed;

  /// No description provided for @noticeSafetyFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore stopped: a backup of your current data could not be made first. Your data was not changed.'**
  String get noticeSafetyFailed;

  /// No description provided for @noticeOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened.'**
  String get noticeOpenFailed;

  /// No description provided for @noticeFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too large to be a TaskFlow backup. Nothing was changed.'**
  String get noticeFileTooLarge;

  /// No description provided for @backupRejectCorrupt.
  ///
  /// In en, this message translates to:
  /// **'This file is damaged and cannot be read.'**
  String get backupRejectCorrupt;

  /// No description provided for @backupRejectNotABackup.
  ///
  /// In en, this message translates to:
  /// **'This is not a TaskFlow backup file.'**
  String get backupRejectNotABackup;

  /// No description provided for @backupRejectNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of TaskFlow. Update the app to restore it.'**
  String get backupRejectNewer;

  /// No description provided for @backupRejectChecksum.
  ///
  /// In en, this message translates to:
  /// **'This backup failed its integrity check. The file is damaged or was edited.'**
  String get backupRejectChecksum;

  /// No description provided for @backupRejectInconsistent.
  ///
  /// In en, this message translates to:
  /// **'This backup does not fit this version of TaskFlow.'**
  String get backupRejectInconsistent;

  /// No description provided for @backupRejectRejected.
  ///
  /// In en, this message translates to:
  /// **'This backup could not be applied.'**
  String get backupRejectRejected;

  /// No description provided for @backupRejectedNothingChanged.
  ///
  /// In en, this message translates to:
  /// **'{reason} Nothing was changed.'**
  String backupRejectedNothingChanged(String reason);

  /// No description provided for @restoreDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace all data on this device?'**
  String get restoreDialogTitle;

  /// Dates are short, for example Oct 28, 2026; times follow the locale, for example 9:05 AM.
  ///
  /// In en, this message translates to:
  /// **'Everything in TaskFlow on this device will be replaced with the backup from {date}, which holds {count, plural, =1{1 record} other{{count} records}}. Anything you added or changed since then will be gone.'**
  String restoreDialogBody(DateTime date, int count);

  /// No description provided for @restoreDialogSafety.
  ///
  /// In en, this message translates to:
  /// **'Before anything is replaced, TaskFlow saves a backup of your current data automatically, so you can go back.'**
  String get restoreDialogSafety;

  /// No description provided for @restoreDialogTypePrompt.
  ///
  /// In en, this message translates to:
  /// **'Type \"{word}\" to confirm'**
  String restoreDialogTypePrompt(String word);

  /// No description provided for @restoreConfirmWord.
  ///
  /// In en, this message translates to:
  /// **'restore'**
  String get restoreConfirmWord;

  /// No description provided for @restoreDialogDisabledReason.
  ///
  /// In en, this message translates to:
  /// **'Type the word above to enable this button.'**
  String get restoreDialogDisabledReason;

  /// No description provided for @restoreDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace all data'**
  String get restoreDialogConfirm;

  /// No description provided for @dialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dialogCancel;

  /// No description provided for @importSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Import from the old TaskFlow'**
  String get importSectionTitle;

  /// No description provided for @importIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose the export file from the old app. You see exactly what will change before anything is saved.'**
  String get importIntro;

  /// No description provided for @importChooseButton.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get importChooseButton;

  /// No description provided for @importPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a TaskFlow export'**
  String get importPickerTitle;

  /// No description provided for @importReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the file'**
  String get importReading;

  /// No description provided for @importErrNotJson.
  ///
  /// In en, this message translates to:
  /// **'This file is not a TaskFlow export: it could not be read as JSON.'**
  String get importErrNotJson;

  /// No description provided for @importErrNotGzip.
  ///
  /// In en, this message translates to:
  /// **'This file looks compressed but could not be decompressed. It may be damaged.'**
  String get importErrNotGzip;

  /// No description provided for @importErrNotAnObject.
  ///
  /// In en, this message translates to:
  /// **'This file is not a TaskFlow export: it does not hold a data object.'**
  String get importErrNotAnObject;

  /// No description provided for @importErrMissingVersion.
  ///
  /// In en, this message translates to:
  /// **'This file has no export version, so it is not a TaskFlow export.'**
  String get importErrMissingVersion;

  /// No description provided for @importErrUnsupportedVersion.
  ///
  /// In en, this message translates to:
  /// **'This export has a version this app cannot read. Export again from the old app.'**
  String get importErrUnsupportedVersion;

  /// No description provided for @importErrMissingTasks.
  ///
  /// In en, this message translates to:
  /// **'This file has no tasks section, so it is not a full TaskFlow export.'**
  String get importErrMissingTasks;

  /// No description provided for @importErrWrongCollectionType.
  ///
  /// In en, this message translates to:
  /// **'A section of this file has the wrong shape. The file may be damaged.'**
  String get importErrWrongCollectionType;

  /// No description provided for @importErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This file is far larger than any TaskFlow export and was not opened.'**
  String get importErrTooLarge;

  /// No description provided for @importErrUnknown.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened.'**
  String get importErrUnknown;

  /// No description provided for @importErrNothingChanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed.'**
  String get importErrNothingChanged;

  /// No description provided for @importRunFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The import could not start'**
  String get importRunFailedTitle;

  /// No description provided for @importRunFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was saved. Your data is unchanged. Try again, and if it keeps happening restart TaskFlow.'**
  String get importRunFailedBody;

  /// No description provided for @importChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another file'**
  String get importChooseAnother;

  /// No description provided for @importCheckingTitle.
  ///
  /// In en, this message translates to:
  /// **'Checking what would change'**
  String get importCheckingTitle;

  /// No description provided for @importCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get importCancel;

  /// No description provided for @importPhasePlanning.
  ///
  /// In en, this message translates to:
  /// **'Reading records'**
  String get importPhasePlanning;

  /// No description provided for @importPhaseArchiving.
  ///
  /// In en, this message translates to:
  /// **'Keeping a copy of the file'**
  String get importPhaseArchiving;

  /// No description provided for @importPhaseWriting.
  ///
  /// In en, this message translates to:
  /// **'Saving records'**
  String get importPhaseWriting;

  /// No description provided for @importPhaseReconciling.
  ///
  /// In en, this message translates to:
  /// **'Checking account balances'**
  String get importPhaseReconciling;

  /// No description provided for @importPhaseCommitting.
  ///
  /// In en, this message translates to:
  /// **'Finishing'**
  String get importPhaseCommitting;

  /// No description provided for @importProgressCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String importProgressCount(int done, int total);

  /// No description provided for @importReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to import'**
  String get importReviewTitle;

  /// No description provided for @importFileLine.
  ///
  /// In en, this message translates to:
  /// **'{name}, {size}'**
  String importFileLine(String name, String size);

  /// Dates are short, for example Oct 28, 2026; times follow the locale, for example 9:05 AM.
  ///
  /// In en, this message translates to:
  /// **'Exported {date}'**
  String importExportedOn(DateTime date);

  /// No description provided for @importExportVersion.
  ///
  /// In en, this message translates to:
  /// **'Export version {version}'**
  String importExportVersion(int version);

  /// No description provided for @importReadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record in the file} other{{count} records in the file}}'**
  String importReadCount(int count);

  /// No description provided for @importDeferred.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record belongs} other{{count} records belong}} to features that arrive in a later phase. They stay in your original file and are not imported yet.'**
  String importDeferred(int count);

  /// No description provided for @importChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'What will change'**
  String get importChangesTitle;

  /// No description provided for @importRecordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get importRecordsTitle;

  /// No description provided for @importCountNew.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String importCountNew(int count);

  /// No description provided for @importCountUpdated.
  ///
  /// In en, this message translates to:
  /// **'{count} updated'**
  String importCountUpdated(int count);

  /// No description provided for @importCountUnchanged.
  ///
  /// In en, this message translates to:
  /// **'{count} unchanged'**
  String importCountUnchanged(int count);

  /// No description provided for @importCountSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped'**
  String importCountSkipped(int count);

  /// No description provided for @importWarningsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No warnings} =1{1 warning} other{{count} warnings}}'**
  String importWarningsCount(int count);

  /// No description provided for @importWarningsMore.
  ///
  /// In en, this message translates to:
  /// **'and {count} more, listed in the saved report'**
  String importWarningsMore(int count);

  /// No description provided for @importMissingFromFile.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record imported earlier is not in this file. It is kept.} other{{count} records imported earlier are not in this file. They are kept.}}'**
  String importMissingFromFile(int count);

  /// No description provided for @importAllUnchangedTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything is already imported'**
  String get importAllUnchangedTitle;

  /// No description provided for @importAllUnchangedBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The 1 record} other{All {count} records}} in this file are already in TaskFlow and unchanged. There is nothing to import.'**
  String importAllUnchangedBody(int count);

  /// No description provided for @importNothingNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing new to import'**
  String get importNothingNewTitle;

  /// No description provided for @importNothingNewBody.
  ///
  /// In en, this message translates to:
  /// **'Every record in this file is already in TaskFlow, or was deleted or changed here and is left alone.'**
  String get importNothingNewBody;

  /// No description provided for @importConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importConfirmButton;

  /// No description provided for @importDoneButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get importDoneButton;

  /// No description provided for @importConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Import into TaskFlow?'**
  String get importConfirmTitle;

  /// No description provided for @importConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{created, plural, =1{1 new record} other{{created} new records}} and {updated, plural, =1{1 updated record} other{{updated} updated records}} will be saved. Your existing data stays. If anything goes wrong, nothing is saved.'**
  String importConfirmBody(int created, int updated);

  /// No description provided for @importRunningTitle.
  ///
  /// In en, this message translates to:
  /// **'Importing'**
  String get importRunningTitle;

  /// No description provided for @importResultDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Import finished'**
  String get importResultDoneTitle;

  /// No description provided for @importResultDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Your data is saved.'**
  String get importResultDoneBody;

  /// No description provided for @importResultFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The import failed'**
  String get importResultFailedTitle;

  /// No description provided for @importResultFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was saved. Your data is unchanged.'**
  String get importResultFailedBody;

  /// No description provided for @importResultCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Import cancelled'**
  String get importResultCancelledTitle;

  /// No description provided for @importResultCancelledBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was saved. Your data is unchanged.'**
  String get importResultCancelledBody;

  /// No description provided for @importBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Import stopped: balances do not match'**
  String get importBlockedTitle;

  /// No description provided for @importBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account has a balance that does not match} other{{count} accounts have balances that do not match}} the old app. Nothing was saved.'**
  String importBlockedBody(int count);

  /// No description provided for @importBlockedHelp.
  ///
  /// In en, this message translates to:
  /// **'Usually a record in the old app could not be imported exactly, for example an amount with fractions of a cent. Close this and fix it in the old app, or, if you understand the difference, import anyway.'**
  String get importBlockedHelp;

  /// No description provided for @importBlockedClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get importBlockedClose;

  /// No description provided for @importOverrideButton.
  ///
  /// In en, this message translates to:
  /// **'Import anyway'**
  String get importOverrideButton;

  /// No description provided for @importOverrideTitle.
  ///
  /// In en, this message translates to:
  /// **'Import despite mismatched balances?'**
  String get importOverrideTitle;

  /// No description provided for @importOverrideBody.
  ///
  /// In en, this message translates to:
  /// **'After this import the balances marked as not matching will differ from the old app. They are saved as they are, and the report records that you chose this. This is not the recommended choice.'**
  String get importOverrideBody;

  /// No description provided for @importOverrideAck.
  ///
  /// In en, this message translates to:
  /// **'I understand the balances will not match the old app'**
  String get importOverrideAck;

  /// No description provided for @importOverrideDisabledReason.
  ///
  /// In en, this message translates to:
  /// **'Tick the box above to enable this button.'**
  String get importOverrideDisabledReason;

  /// No description provided for @importOverrideConfirm.
  ///
  /// In en, this message translates to:
  /// **'Import anyway'**
  String get importOverrideConfirm;

  /// No description provided for @reconTitle.
  ///
  /// In en, this message translates to:
  /// **'Account balances'**
  String get reconTitle;

  /// No description provided for @reconAccountFallback.
  ///
  /// In en, this message translates to:
  /// **'Account {number}'**
  String reconAccountFallback(int number);

  /// No description provided for @reconStatusMatch.
  ///
  /// In en, this message translates to:
  /// **'Matches the old app'**
  String get reconStatusMatch;

  /// No description provided for @reconStatusDrift.
  ///
  /// In en, this message translates to:
  /// **'Matches, but the old app\'s saved balance was off'**
  String get reconStatusDrift;

  /// No description provided for @reconStatusMismatch.
  ///
  /// In en, this message translates to:
  /// **'Does not match the old app'**
  String get reconStatusMismatch;

  /// No description provided for @reconStatusMismatchRounding.
  ///
  /// In en, this message translates to:
  /// **'Does not match: rounding difference'**
  String get reconStatusMismatchRounding;

  /// No description provided for @reconDetail.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow {tf}. The old app\'s records add up to {old}.'**
  String reconDetail(String tf, String old);

  /// No description provided for @reconDetailDrift.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow {tf}. The old app showed {stored} but its own records add up to {old}.'**
  String reconDetailDrift(String tf, String stored, String old);

  /// No description provided for @reconUnknown.
  ///
  /// In en, this message translates to:
  /// **'an amount that could not be worked out'**
  String get reconUnknown;

  /// No description provided for @reconSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record for this account could not be imported.} other{{count} records for this account could not be imported.}}'**
  String reconSkipped(int count);

  /// No description provided for @reportSaveJson.
  ///
  /// In en, this message translates to:
  /// **'Save report (JSON)'**
  String get reportSaveJson;

  /// No description provided for @reportSaveText.
  ///
  /// In en, this message translates to:
  /// **'Save report (text)'**
  String get reportSaveText;

  /// No description provided for @reportSavePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the import report'**
  String get reportSavePickerTitle;

  /// No description provided for @reportSaved.
  ///
  /// In en, this message translates to:
  /// **'Report saved.'**
  String get reportSaved;

  /// No description provided for @reportSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The report could not be saved.'**
  String get reportSaveFailed;

  /// No description provided for @tableAreas.
  ///
  /// In en, this message translates to:
  /// **'Areas'**
  String get tableAreas;

  /// No description provided for @tableProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get tableProjects;

  /// No description provided for @tableTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tableTasks;

  /// No description provided for @tableSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get tableSubtasks;

  /// No description provided for @tableTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tableTags;

  /// No description provided for @tableTaskTags.
  ///
  /// In en, this message translates to:
  /// **'Tag links'**
  String get tableTaskTags;

  /// No description provided for @tableRecurrenceRules.
  ///
  /// In en, this message translates to:
  /// **'Repeat rules'**
  String get tableRecurrenceRules;

  /// No description provided for @tableRecurrenceOverrides.
  ///
  /// In en, this message translates to:
  /// **'Repeat exceptions'**
  String get tableRecurrenceOverrides;

  /// No description provided for @tableHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get tableHabits;

  /// No description provided for @tableHabitCompletions.
  ///
  /// In en, this message translates to:
  /// **'Habit check-ins'**
  String get tableHabitCompletions;

  /// No description provided for @tableHabitSkips.
  ///
  /// In en, this message translates to:
  /// **'Habit skips'**
  String get tableHabitSkips;

  /// No description provided for @tableAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get tableAccounts;

  /// No description provided for @tableFinanceCategories.
  ///
  /// In en, this message translates to:
  /// **'Finance categories'**
  String get tableFinanceCategories;

  /// No description provided for @tableTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get tableTransactions;

  /// No description provided for @tableTransfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get tableTransfers;

  /// No description provided for @tasklistTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasklistTitle;

  /// No description provided for @tasklistTabsLabel.
  ///
  /// In en, this message translates to:
  /// **'Smart views'**
  String get tasklistTabsLabel;

  /// No description provided for @tasklistTabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tasklistTabAll;

  /// No description provided for @tasklistTabInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get tasklistTabInbox;

  /// No description provided for @tasklistTabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasklistTabToday;

  /// No description provided for @tasklistTabUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get tasklistTabUpcoming;

  /// No description provided for @tasklistTabAnytime.
  ///
  /// In en, this message translates to:
  /// **'Anytime'**
  String get tasklistTabAnytime;

  /// No description provided for @tasklistTabSomeday.
  ///
  /// In en, this message translates to:
  /// **'Someday'**
  String get tasklistTabSomeday;

  /// No description provided for @tasklistSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get tasklistSearchHint;

  /// No description provided for @tasklistSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search tasks in this view'**
  String get tasklistSearchLabel;

  /// No description provided for @tasklistSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get tasklistSearchClear;

  /// No description provided for @tasklistFilterProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get tasklistFilterProject;

  /// No description provided for @tasklistFilterTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get tasklistFilterTag;

  /// No description provided for @tasklistFilterPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get tasklistFilterPriority;

  /// No description provided for @tasklistFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get tasklistFilterStatus;

  /// No description provided for @tasklistFilterProjectActive.
  ///
  /// In en, this message translates to:
  /// **'Project: {name}'**
  String tasklistFilterProjectActive(String name);

  /// No description provided for @tasklistFilterTagActive.
  ///
  /// In en, this message translates to:
  /// **'Tag: {name}'**
  String tasklistFilterTagActive(String name);

  /// No description provided for @tasklistFilterPriorityActive.
  ///
  /// In en, this message translates to:
  /// **'Priority: {names}'**
  String tasklistFilterPriorityActive(String names);

  /// No description provided for @tasklistFilterStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Status: {names}'**
  String tasklistFilterStatusActive(String names);

  /// No description provided for @tasklistFilterRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {filter} filter'**
  String tasklistFilterRemove(String filter);

  /// No description provided for @tasklistFilterClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get tasklistFilterClearAll;

  /// No description provided for @tasklistNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get tasklistNoProject;

  /// No description provided for @tasklistNoTag.
  ///
  /// In en, this message translates to:
  /// **'No tag'**
  String get tasklistNoTag;

  /// No description provided for @tasklistPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get tasklistPickerSearch;

  /// No description provided for @tasklistPickerSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search the list'**
  String get tasklistPickerSearchLabel;

  /// No description provided for @tasklistPickerNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that search.'**
  String get tasklistPickerNoResults;

  /// No description provided for @tasklistPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to choose yet.'**
  String get tasklistPickerEmpty;

  /// No description provided for @tasklistPickerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tasklistPickerDone;

  /// No description provided for @tasklistPickProjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose a project'**
  String get tasklistPickProjectLabel;

  /// No description provided for @tasklistPickTag.
  ///
  /// In en, this message translates to:
  /// **'Choose a tag'**
  String get tasklistPickTag;

  /// No description provided for @tasklistPickPriority.
  ///
  /// In en, this message translates to:
  /// **'Choose a priority'**
  String get tasklistPickPriority;

  /// No description provided for @tasklistPickStatus.
  ///
  /// In en, this message translates to:
  /// **'Choose a status'**
  String get tasklistPickStatus;

  /// No description provided for @tasklistStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tasklistStatusCompleted;

  /// No description provided for @tasklistStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get tasklistStatusInProgress;

  /// No description provided for @tasklistStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get tasklistStatusPending;

  /// No description provided for @tasklistStatusNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get tasklistStatusNotStarted;

  /// No description provided for @tasklistStatusOnHold.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get tasklistStatusOnHold;

  /// No description provided for @tasklistStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tasklistStatusCancelled;

  /// No description provided for @tasklistSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort: {name}'**
  String tasklistSortBy(String name);

  /// No description provided for @tasklistSortMenu.
  ///
  /// In en, this message translates to:
  /// **'Sort order'**
  String get tasklistSortMenu;

  /// No description provided for @tasklistSortManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get tasklistSortManual;

  /// No description provided for @tasklistSortDue.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get tasklistSortDue;

  /// No description provided for @tasklistSortPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get tasklistSortPriority;

  /// No description provided for @tasklistSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get tasklistSortTitle;

  /// No description provided for @tasklistSortEdited.
  ///
  /// In en, this message translates to:
  /// **'Recently edited'**
  String get tasklistSortEdited;

  /// No description provided for @tasklistGroupBy.
  ///
  /// In en, this message translates to:
  /// **'Group: {name}'**
  String tasklistGroupBy(String name);

  /// No description provided for @tasklistGroupMenu.
  ///
  /// In en, this message translates to:
  /// **'Grouping'**
  String get tasklistGroupMenu;

  /// No description provided for @tasklistGroupNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get tasklistGroupNone;

  /// No description provided for @tasklistGroupDue.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get tasklistGroupDue;

  /// No description provided for @tasklistGroupProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get tasklistGroupProject;

  /// No description provided for @tasklistGroupPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get tasklistGroupPriority;

  /// No description provided for @tasklistGroupTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get tasklistGroupTag;

  /// No description provided for @tasklistGroupOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get tasklistGroupOverdue;

  /// No description provided for @tasklistGroupToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasklistGroupToday;

  /// No description provided for @tasklistGroupTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tasklistGroupTomorrow;

  /// No description provided for @tasklistGroupThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get tasklistGroupThisWeek;

  /// No description provided for @tasklistGroupLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get tasklistGroupLater;

  /// No description provided for @tasklistGroupNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get tasklistGroupNoDate;

  /// No description provided for @tasklistCollapseGroup.
  ///
  /// In en, this message translates to:
  /// **'Collapse {name}'**
  String tasklistCollapseGroup(String name);

  /// No description provided for @tasklistExpandGroup.
  ///
  /// In en, this message translates to:
  /// **'Expand {name}'**
  String tasklistExpandGroup(String name);

  /// No description provided for @tasklistDensityCompact.
  ///
  /// In en, this message translates to:
  /// **'Use compact rows'**
  String get tasklistDensityCompact;

  /// No description provided for @tasklistDensityComfortable.
  ///
  /// In en, this message translates to:
  /// **'Use comfortable rows'**
  String get tasklistDensityComfortable;

  /// No description provided for @tasklistAddLabel.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get tasklistAddLabel;

  /// No description provided for @tasklistAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get tasklistAddButton;

  /// No description provided for @tasklistAddFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be added.'**
  String get tasklistAddFailed;

  /// No description provided for @tasklistAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add a task to your Inbox'**
  String get tasklistAddHint;

  /// No description provided for @tasklistAddHintToday.
  ///
  /// In en, this message translates to:
  /// **'Add a task due today'**
  String get tasklistAddHintToday;

  /// No description provided for @tasklistAddHintUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Add a task due tomorrow'**
  String get tasklistAddHintUpcoming;

  /// No description provided for @tasklistAddHintAnytime.
  ///
  /// In en, this message translates to:
  /// **'Add a task for later'**
  String get tasklistAddHintAnytime;

  /// No description provided for @tasklistAddHintSomeday.
  ///
  /// In en, this message translates to:
  /// **'Add a task for someday'**
  String get tasklistAddHintSomeday;

  /// No description provided for @tasklistAddHintInbox.
  ///
  /// In en, this message translates to:
  /// **'Add a task to your Inbox'**
  String get tasklistAddHintInbox;

  /// No description provided for @tasklistDueToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasklistDueToday;

  /// No description provided for @tasklistDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tasklistDueTomorrow;

  /// No description provided for @tasklistDueInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{In {count} day} other{In {count} days}}'**
  String tasklistDueInDays(int count);

  /// No description provided for @tasklistDueOverdue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day overdue} other{{count} days overdue}}'**
  String tasklistDueOverdue(int count);

  /// No description provided for @tasklistEstimateH.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String tasklistEstimateH(int hours);

  /// No description provided for @tasklistEstimateM.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String tasklistEstimateM(int minutes);

  /// No description provided for @tasklistEstimateHM.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String tasklistEstimateHM(int hours, int minutes);

  /// No description provided for @tasklistMoreTags.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} more tag} other{{count} more tags}}'**
  String tasklistMoreTags(int count);

  /// No description provided for @tasklistSubtasksDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} subtasks done'**
  String tasklistSubtasksDone(int done, int total);

  /// No description provided for @tasklistPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get tasklistPinned;

  /// No description provided for @tasklistCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tasklistCompleted;

  /// No description provided for @tasklistCompleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Complete {title}'**
  String tasklistCompleteLabel(String title);

  /// No description provided for @tasklistReopenLabel.
  ///
  /// In en, this message translates to:
  /// **'Reopen {title}'**
  String tasklistReopenLabel(String title);

  /// No description provided for @tasklistSelectLabel.
  ///
  /// In en, this message translates to:
  /// **'Select {title}'**
  String tasklistSelectLabel(String title);

  /// No description provided for @tasklistDragHandle.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder {title}'**
  String tasklistDragHandle(String title);

  /// No description provided for @tasklistMore.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get tasklistMore;

  /// No description provided for @tasklistRowMenu.
  ///
  /// In en, this message translates to:
  /// **'Task actions'**
  String get tasklistRowMenu;

  /// No description provided for @tasklistActionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tasklistActionOpen;

  /// No description provided for @tasklistActionComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get tasklistActionComplete;

  /// No description provided for @tasklistActionReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get tasklistActionReopen;

  /// No description provided for @tasklistActionDue.
  ///
  /// In en, this message translates to:
  /// **'Set due date'**
  String get tasklistActionDue;

  /// No description provided for @tasklistActionPriority.
  ///
  /// In en, this message translates to:
  /// **'Set priority'**
  String get tasklistActionPriority;

  /// No description provided for @tasklistActionProject.
  ///
  /// In en, this message translates to:
  /// **'Move to project'**
  String get tasklistActionProject;

  /// No description provided for @tasklistActionTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get tasklistActionTag;

  /// No description provided for @tasklistActionPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get tasklistActionPin;

  /// No description provided for @tasklistActionUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get tasklistActionUnpin;

  /// No description provided for @tasklistActionSomeday.
  ///
  /// In en, this message translates to:
  /// **'Move to Someday'**
  String get tasklistActionSomeday;

  /// No description provided for @tasklistActionUnSomeday.
  ///
  /// In en, this message translates to:
  /// **'Take out of Someday'**
  String get tasklistActionUnSomeday;

  /// No description provided for @tasklistActionDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get tasklistActionDuplicate;

  /// No description provided for @tasklistActionMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get tasklistActionMoveUp;

  /// No description provided for @tasklistActionMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get tasklistActionMoveDown;

  /// No description provided for @tasklistActionSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get tasklistActionSelect;

  /// No description provided for @tasklistActionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get tasklistActionDelete;

  /// No description provided for @tasklistMoveUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No task in the same project to move past.'**
  String get tasklistMoveUnavailable;

  /// No description provided for @tasklistCompletedToast.
  ///
  /// In en, this message translates to:
  /// **'Task completed.'**
  String get tasklistCompletedToast;

  /// No description provided for @tasklistReopenedToast.
  ///
  /// In en, this message translates to:
  /// **'Task reopened.'**
  String get tasklistReopenedToast;

  /// No description provided for @tasklistPinnedToast.
  ///
  /// In en, this message translates to:
  /// **'Task pinned.'**
  String get tasklistPinnedToast;

  /// No description provided for @tasklistUnpinned.
  ///
  /// In en, this message translates to:
  /// **'Task unpinned.'**
  String get tasklistUnpinned;

  /// No description provided for @tasklistDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Task duplicated.'**
  String get tasklistDuplicated;

  /// No description provided for @tasklistDueSet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Due date updated for {count} task.} other{Due date updated for {count} tasks.}}'**
  String tasklistDueSet(int count);

  /// No description provided for @tasklistPrioritySet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Priority updated for {count} task.} other{Priority updated for {count} tasks.}}'**
  String tasklistPrioritySet(int count);

  /// No description provided for @tasklistProjectSet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Project updated for {count} task.} other{Project updated for {count} tasks.}}'**
  String tasklistProjectSet(int count);

  /// No description provided for @tasklistSomedaySet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Moved to Someday for {count} task.} other{Moved to Someday for {count} tasks.}}'**
  String tasklistSomedaySet(int count);

  /// No description provided for @tasklistSomedayCleared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Taken out of Someday for {count} task.} other{Taken out of Someday for {count} tasks.}}'**
  String tasklistSomedayCleared(int count);

  /// No description provided for @tasklistBulkCompleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} task completed.} other{{count} tasks completed.}}'**
  String tasklistBulkCompleted(int count);

  /// No description provided for @tasklistTagAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Tag added for {count} task.} other{Tag added for {count} tasks.}}'**
  String tasklistTagAdded(int count);

  /// No description provided for @tasklistTagRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Tag removed for {count} task.} other{Tag removed for {count} tasks.}}'**
  String tasklistTagRemoved(int count);

  /// No description provided for @tasklistDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} task deleted.} other{{count} tasks deleted.}}'**
  String tasklistDeleted(int count);

  /// No description provided for @tasklistSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String tasklistSelectedCount(int count);

  /// No description provided for @tasklistSelectionClear.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get tasklistSelectionClear;

  /// No description provided for @tasklistSelectMenu.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get tasklistSelectMenu;

  /// No description provided for @tasklistSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all shown'**
  String get tasklistSelectAll;

  /// No description provided for @tasklistSelectInvert.
  ///
  /// In en, this message translates to:
  /// **'Invert selection'**
  String get tasklistSelectInvert;

  /// No description provided for @tasklistSelectNone.
  ///
  /// In en, this message translates to:
  /// **'Select none'**
  String get tasklistSelectNone;

  /// No description provided for @tasklistBulkMore.
  ///
  /// In en, this message translates to:
  /// **'More bulk actions'**
  String get tasklistBulkMore;

  /// No description provided for @tasklistBulkComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get tasklistBulkComplete;

  /// No description provided for @tasklistBulkDue.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get tasklistBulkDue;

  /// No description provided for @tasklistBulkPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get tasklistBulkPriority;

  /// No description provided for @tasklistBulkProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get tasklistBulkProject;

  /// No description provided for @tasklistBulkAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get tasklistBulkAddTag;

  /// No description provided for @tasklistBulkRemoveTag.
  ///
  /// In en, this message translates to:
  /// **'Remove tag'**
  String get tasklistBulkRemoveTag;

  /// No description provided for @tasklistBulkSomeday.
  ///
  /// In en, this message translates to:
  /// **'Someday'**
  String get tasklistBulkSomeday;

  /// No description provided for @tasklistBulkDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get tasklistBulkDelete;

  /// No description provided for @tasklistBulkPartial.
  ///
  /// In en, this message translates to:
  /// **'{updated} of {total} updated, {failed} failed'**
  String tasklistBulkPartial(int updated, int total, int failed);

  /// No description provided for @tasklistCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get tasklistCancel;

  /// No description provided for @tasklistDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get tasklistDeleteConfirm;

  /// No description provided for @tasklistDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Delete this task?} other{Delete {count} tasks?}}'**
  String tasklistDeleteTitle(int count);

  /// No description provided for @tasklistDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The task and what belongs to it will be deleted. You can undo this for a short while.} other{These tasks and what belongs to them will be deleted. You can undo this for a short while.}}'**
  String tasklistDeleteMessage(int count);

  /// No description provided for @tasklistDeleteTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasklistDeleteTasks;

  /// No description provided for @tasklistDeleteSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get tasklistDeleteSubtasks;

  /// No description provided for @tasklistDeleteTagLinks.
  ///
  /// In en, this message translates to:
  /// **'Tag links'**
  String get tasklistDeleteTagLinks;

  /// No description provided for @tasklistDeleteRules.
  ///
  /// In en, this message translates to:
  /// **'Repeat rules'**
  String get tasklistDeleteRules;

  /// No description provided for @tasklistFailTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task was not changed} other{{count} tasks were not changed}}'**
  String tasklistFailTitle(int count);

  /// No description provided for @tasklistFailAllOrNothing.
  ///
  /// In en, this message translates to:
  /// **'The change could not be saved, so none of the tasks were changed.'**
  String get tasklistFailAllOrNothing;

  /// No description provided for @tasklistFailSummary.
  ///
  /// In en, this message translates to:
  /// **'{updated} of {total} updated, {failed} failed.'**
  String tasklistFailSummary(int updated, int total, int failed);

  /// No description provided for @tasklistFailRow.
  ///
  /// In en, this message translates to:
  /// **'{title}: {reason}'**
  String tasklistFailRow(String title, String reason);

  /// No description provided for @tasklistFailNotFound.
  ///
  /// In en, this message translates to:
  /// **'it no longer exists'**
  String get tasklistFailNotFound;

  /// No description provided for @tasklistFailProject.
  ///
  /// In en, this message translates to:
  /// **'the project no longer exists'**
  String get tasklistFailProject;

  /// No description provided for @tasklistFailRolledBack.
  ///
  /// In en, this message translates to:
  /// **'the change was rolled back'**
  String get tasklistFailRolledBack;

  /// No description provided for @tasklistFailUnknownTask.
  ///
  /// In en, this message translates to:
  /// **'Unknown task'**
  String get tasklistFailUnknownTask;

  /// No description provided for @tasklistFailMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{and 1 more} other{and {count} more}}'**
  String tasklistFailMore(int count);

  /// No description provided for @tasklistEmptyFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get tasklistEmptyFirstTitle;

  /// No description provided for @tasklistEmptyFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your first task above, or capture one with Ctrl+N.'**
  String get tasklistEmptyFirst;

  /// No description provided for @tasklistEmptyFirstAction.
  ///
  /// In en, this message translates to:
  /// **'Capture a task'**
  String get tasklistEmptyFirstAction;

  /// No description provided for @tasklistEmptyNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No tasks match'**
  String get tasklistEmptyNoResultsTitle;

  /// No description provided for @tasklistEmptyNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this view matches the search and filters.'**
  String get tasklistEmptyNoResults;

  /// No description provided for @tasklistEmptyHidden.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task is hidden by your filters.} other{{count} tasks are hidden by your filters.}}'**
  String tasklistEmptyHidden(int count);

  /// No description provided for @tasklistEmptyTodayDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'All done for today'**
  String get tasklistEmptyTodayDoneTitle;

  /// No description provided for @tasklistEmptyTodayDone.
  ///
  /// In en, this message translates to:
  /// **'Everything that was due is finished.'**
  String get tasklistEmptyTodayDone;

  /// No description provided for @tasklistEmptyTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing is due today'**
  String get tasklistEmptyTodayTitle;

  /// No description provided for @tasklistEmptyToday.
  ///
  /// In en, this message translates to:
  /// **'No task is due today and none are overdue.'**
  String get tasklistEmptyToday;

  /// No description provided for @tasklistEmptyInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Inbox is clear'**
  String get tasklistEmptyInboxTitle;

  /// No description provided for @tasklistEmptyInbox.
  ///
  /// In en, this message translates to:
  /// **'Tasks you add without a date or project land here.'**
  String get tasklistEmptyInbox;

  /// No description provided for @tasklistEmptyUpcomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing coming up'**
  String get tasklistEmptyUpcomingTitle;

  /// No description provided for @tasklistEmptyUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Tasks due in the next 30 days appear here.'**
  String get tasklistEmptyUpcoming;

  /// No description provided for @tasklistEmptyAnytimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing for later'**
  String get tasklistEmptyAnytimeTitle;

  /// No description provided for @tasklistEmptyAnytime.
  ///
  /// In en, this message translates to:
  /// **'Tasks without a near deadline appear here.'**
  String get tasklistEmptyAnytime;

  /// No description provided for @tasklistEmptySomedayTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing parked'**
  String get tasklistEmptySomedayTitle;

  /// No description provided for @tasklistEmptySomeday.
  ///
  /// In en, this message translates to:
  /// **'Tasks you move to Someday wait here, with no pressure.'**
  String get tasklistEmptySomeday;

  /// No description provided for @tasklistEmptyAllTitle.
  ///
  /// In en, this message translates to:
  /// **'No open tasks'**
  String get tasklistEmptyAllTitle;

  /// No description provided for @tasklistEmptyAll.
  ///
  /// In en, this message translates to:
  /// **'Every task you have is finished.'**
  String get tasklistEmptyAll;

  /// No description provided for @tasklistDatePrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get tasklistDatePrevMonth;

  /// No description provided for @tasklistDateNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get tasklistDateNextMonth;

  /// No description provided for @tasklistDateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasklistDateToday;

  /// No description provided for @tasklistDateTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tasklistDateTomorrow;

  /// No description provided for @tasklistDateNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get tasklistDateNextWeek;

  /// No description provided for @tasklistDateWeekend.
  ///
  /// In en, this message translates to:
  /// **'Weekend'**
  String get tasklistDateWeekend;

  /// No description provided for @tasklistDateNone.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get tasklistDateNone;

  /// No description provided for @tasklistDateHasTasks.
  ///
  /// In en, this message translates to:
  /// **'has tasks'**
  String get tasklistDateHasTasks;

  /// No description provided for @tasklistDateTodayMarker.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get tasklistDateTodayMarker;

  /// No description provided for @tasklistDatePickerLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get tasklistDatePickerLabel;

  /// Selection toolbar title: how many are selected and how many rows are visible (collapsed groups excluded).
  ///
  /// In en, this message translates to:
  /// **'{count} selected of {visible} shown'**
  String tasklistSelectedOfVisible(int count, int visible);

  /// Toast after an Undo that left some tasks alone because they were changed since; titles names the skipped ones.
  ///
  /// In en, this message translates to:
  /// **'{reverted} reverted, {skipped} skipped: {titles}'**
  String tasklistUndoPartial(int reverted, int skipped, String titles);

  /// No description provided for @tasklistUndoSkippedTitles.
  ///
  /// In en, this message translates to:
  /// **'{titles} and {count} more'**
  String tasklistUndoSkippedTitles(String titles, int count);

  /// No description provided for @legacyExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export for the old app'**
  String get legacyExportTitle;

  /// No description provided for @legacyExportIntro.
  ///
  /// In en, this message translates to:
  /// **'Writes your tasks, subtasks, projects, areas and repeating tasks in the old TaskFlow web app\'s format, so you can open them there.'**
  String get legacyExportIntro;

  /// No description provided for @legacyExportMergeWarning.
  ///
  /// In en, this message translates to:
  /// **'In the old app choose Merge, never Replace. Replace deletes everything in the old app first, including the data this file does not contain (habits, notes, money and more).'**
  String get legacyExportMergeWarning;

  /// No description provided for @legacyExportLimits.
  ///
  /// In en, this message translates to:
  /// **'Merge only adds and updates. Anything you deleted here stays in the old app. Repeating tasks with an end date or a count keep repeating there, because the old app has no end condition.'**
  String get legacyExportLimits;

  /// No description provided for @legacyExportButton.
  ///
  /// In en, this message translates to:
  /// **'Export for the old app'**
  String get legacyExportButton;

  /// No description provided for @legacyExportGzipButton.
  ///
  /// In en, this message translates to:
  /// **'Export compressed (.gz)'**
  String get legacyExportGzipButton;

  /// No description provided for @legacyExportWorking.
  ///
  /// In en, this message translates to:
  /// **'Preparing the export'**
  String get legacyExportWorking;

  /// No description provided for @legacyExportWorkingCaption.
  ///
  /// In en, this message translates to:
  /// **'Reading your tasks. Nothing is changed.'**
  String get legacyExportWorkingCaption;

  /// No description provided for @legacyExportSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {tasks} tasks, {subtasks} subtasks, {repeating} repeating tasks and {organisation} projects and areas. Import the file in the old app with Merge.'**
  String legacyExportSaved(
      int tasks, int subtasks, int repeating, int organisation);

  /// No description provided for @legacyExportEndConditions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 repeating task has an end condition the old app cannot keep.} other{{count} repeating tasks have an end condition the old app cannot keep.}}'**
  String legacyExportEndConditions(int count);

  /// No description provided for @legacyExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The export could not be saved. Your data is unchanged.'**
  String get legacyExportFailed;

  /// No description provided for @legacyExportConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Export for the old app?'**
  String get legacyExportConfirmTitle;

  /// No description provided for @legacyExportConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'In the old app choose Merge, never Replace. Replace deletes everything the old app has that this file does not contain (habits, finance, notes and more).'**
  String get legacyExportConfirmBody;

  /// No description provided for @legacyExportConfirmFileName.
  ///
  /// In en, this message translates to:
  /// **'The file name contains MERGE-ONLY as a reminder.'**
  String get legacyExportConfirmFileName;

  /// Dates are short, for example Oct 28, 2026.
  ///
  /// In en, this message translates to:
  /// **'Last export for the old app: {date}.'**
  String legacyExportConfirmLast(DateTime date);

  /// No description provided for @legacyExportConfirmNever.
  ///
  /// In en, this message translates to:
  /// **'You have not exported for the old app on this device yet.'**
  String get legacyExportConfirmNever;

  /// No description provided for @legacyExportConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Export, I will choose Merge'**
  String get legacyExportConfirmButton;

  /// No description provided for @legacyExportCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel export'**
  String get legacyExportCancel;

  /// No description provided for @legacyExportSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 row was skipped, because it would overwrite fields in the old app.} other{{count} rows were skipped, because they would overwrite fields in the old app.}}'**
  String legacyExportSkipped(int count);

  /// Body of a task reminder notification; the title is the task name.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminderNotificationBody;

  /// No description provided for @reminderActionDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get reminderActionDone;

  /// No description provided for @reminderActionSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze 10 min'**
  String get reminderActionSnooze;

  /// No description provided for @taskFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get taskFormTitleNew;

  /// No description provided for @taskFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get taskFormTitleEdit;

  /// No description provided for @taskFormGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This task is no longer here'**
  String get taskFormGoneTitle;

  /// No description provided for @taskFormGoneBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted. Nothing was changed.'**
  String get taskFormGoneBody;

  /// No description provided for @taskFormFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get taskFormFieldTitle;

  /// No description provided for @taskFormFieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get taskFormFieldNotes;

  /// No description provided for @taskFormFieldProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get taskFormFieldProject;

  /// No description provided for @taskFormFieldTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get taskFormFieldTags;

  /// No description provided for @taskFormFieldStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get taskFormFieldStatus;

  /// No description provided for @taskFormFieldPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get taskFormFieldPriority;

  /// No description provided for @taskFormFieldDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get taskFormFieldDueDate;

  /// No description provided for @taskFormFieldDueTime.
  ///
  /// In en, this message translates to:
  /// **'Due time'**
  String get taskFormFieldDueTime;

  /// No description provided for @taskFormFieldStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get taskFormFieldStartDate;

  /// No description provided for @taskFormFieldEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get taskFormFieldEstimate;

  /// No description provided for @taskFormFieldReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get taskFormFieldReminders;

  /// No description provided for @taskFormFieldRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get taskFormFieldRepeat;

  /// No description provided for @taskFormFieldSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get taskFormFieldSubtasks;

  /// No description provided for @taskFormRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get taskFormRequired;

  /// No description provided for @taskFormTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What needs doing?'**
  String get taskFormTitleHint;

  /// No description provided for @taskFormNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Add notes'**
  String get taskFormNotesHint;

  /// No description provided for @taskFormProjectHint.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get taskFormProjectHint;

  /// No description provided for @taskFormTagsHint.
  ///
  /// In en, this message translates to:
  /// **'Add tags'**
  String get taskFormTagsHint;

  /// No description provided for @taskFormDateHint.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get taskFormDateHint;

  /// No description provided for @taskFormTimeHint.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get taskFormTimeHint;

  /// No description provided for @taskFormEstimateHint.
  ///
  /// In en, this message translates to:
  /// **'For example 1h 30m'**
  String get taskFormEstimateHint;

  /// No description provided for @taskFormStatusNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get taskFormStatusNotStarted;

  /// No description provided for @taskFormStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get taskFormStatusInProgress;

  /// No description provided for @taskFormStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get taskFormStatusPending;

  /// No description provided for @taskFormStatusOnHold.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get taskFormStatusOnHold;

  /// No description provided for @taskFormStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get taskFormStatusCompleted;

  /// No description provided for @taskFormStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get taskFormStatusCancelled;

  /// No description provided for @taskFormErrTitleBlank.
  ///
  /// In en, this message translates to:
  /// **'Give the task a title.'**
  String get taskFormErrTitleBlank;

  /// No description provided for @taskFormErrTitleTooLong.
  ///
  /// In en, this message translates to:
  /// **'Titles can be up to {max} characters.'**
  String taskFormErrTitleTooLong(int max);

  /// No description provided for @taskFormErrDueBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The due date is before the start date.'**
  String get taskFormErrDueBeforeStart;

  /// No description provided for @taskFormErrEstimateTooLong.
  ///
  /// In en, this message translates to:
  /// **'An estimate can be up to 7 days.'**
  String get taskFormErrEstimateTooLong;

  /// No description provided for @taskFormErrEstimateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a time such as 45m or 1h 30m.'**
  String get taskFormErrEstimateInvalid;

  /// No description provided for @taskFormErrSubtaskTooLong.
  ///
  /// In en, this message translates to:
  /// **'Subtask titles can be up to {max} characters.'**
  String taskFormErrSubtaskTooLong(int max);

  /// No description provided for @taskFormErrReminderNeedsDue.
  ///
  /// In en, this message translates to:
  /// **'Set a due date for this reminder.'**
  String get taskFormErrReminderNeedsDue;

  /// No description provided for @taskFormErrReminderIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Choose a date and a time.'**
  String get taskFormErrReminderIncomplete;

  /// No description provided for @taskFormDueTimeNeedsDate.
  ///
  /// In en, this message translates to:
  /// **'Set a due date first.'**
  String get taskFormDueTimeNeedsDate;

  /// No description provided for @taskFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get taskFormSave;

  /// No description provided for @taskFormSaveAndAdd.
  ///
  /// In en, this message translates to:
  /// **'Save and add another'**
  String get taskFormSaveAndAdd;

  /// No description provided for @taskFormCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get taskFormCancel;

  /// No description provided for @taskFormSaveDisabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a title to save.'**
  String get taskFormSaveDisabledTitle;

  /// No description provided for @taskFormSaveDisabledFix.
  ///
  /// In en, this message translates to:
  /// **'Fix the highlighted fields to save.'**
  String get taskFormSaveDisabledFix;

  /// No description provided for @taskFormSaveDisabledNoChange.
  ///
  /// In en, this message translates to:
  /// **'There are no changes to save.'**
  String get taskFormSaveDisabledNoChange;

  /// No description provided for @taskFormToastCreated.
  ///
  /// In en, this message translates to:
  /// **'Task added.'**
  String get taskFormToastCreated;

  /// No description provided for @taskFormToastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Task updated.'**
  String get taskFormToastUpdated;

  /// No description provided for @taskFormToastDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Task duplicated.'**
  String get taskFormToastDuplicated;

  /// No description provided for @taskFormToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Task deleted.'**
  String get taskFormToastDeleted;

  /// No description provided for @taskFormSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be saved. Your edits are still here.'**
  String get taskFormSaveFailed;

  /// No description provided for @taskFormProjectGone.
  ///
  /// In en, this message translates to:
  /// **'That project no longer exists. Choose another; your edits are still here.'**
  String get taskFormProjectGone;

  /// No description provided for @taskFormTagGone.
  ///
  /// In en, this message translates to:
  /// **'A tag you picked no longer exists. Choose again; your edits are still here.'**
  String get taskFormTagGone;

  /// No description provided for @taskFormTaskDeleted.
  ///
  /// In en, this message translates to:
  /// **'This task was deleted elsewhere, so it could not be saved.'**
  String get taskFormTaskDeleted;

  /// No description provided for @taskFormDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get taskFormDelete;

  /// No description provided for @taskFormDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this task?'**
  String get taskFormDeleteTitle;

  /// No description provided for @taskFormDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'This deletes “{title}” and what belongs to it.'**
  String taskFormDeleteMessage(String title);

  /// No description provided for @taskFormDeleteTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get taskFormDeleteTask;

  /// No description provided for @taskFormDeleteSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get taskFormDeleteSubtasks;

  /// No description provided for @taskFormDeleteTags.
  ///
  /// In en, this message translates to:
  /// **'Tag links'**
  String get taskFormDeleteTags;

  /// No description provided for @taskFormDeleteReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get taskFormDeleteReminders;

  /// No description provided for @taskFormDeleteRules.
  ///
  /// In en, this message translates to:
  /// **'Repeat rules'**
  String get taskFormDeleteRules;

  /// No description provided for @taskFormDeleteOther.
  ///
  /// In en, this message translates to:
  /// **'Other items'**
  String get taskFormDeleteOther;

  /// No description provided for @taskFormDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get taskFormDeleteConfirm;

  /// No description provided for @taskFormDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be deleted.'**
  String get taskFormDeleteFailed;

  /// No description provided for @taskFormDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get taskFormDuplicate;

  /// No description provided for @taskFormDuplicateDisabled.
  ///
  /// In en, this message translates to:
  /// **'Save your changes first.'**
  String get taskFormDuplicateDisabled;

  /// No description provided for @taskFormDuplicateFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be duplicated.'**
  String get taskFormDuplicateFailed;

  /// No description provided for @taskFormSubtaskHint.
  ///
  /// In en, this message translates to:
  /// **'Add a subtask'**
  String get taskFormSubtaskHint;

  /// No description provided for @taskFormSubtaskAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get taskFormSubtaskAdd;

  /// No description provided for @taskFormSubtaskTitle.
  ///
  /// In en, this message translates to:
  /// **'Subtask title'**
  String get taskFormSubtaskTitle;

  /// No description provided for @taskFormSubtaskDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get taskFormSubtaskDone;

  /// No description provided for @taskFormSubtaskRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove subtask'**
  String get taskFormSubtaskRemove;

  /// No description provided for @taskFormSubtaskUp.
  ///
  /// In en, this message translates to:
  /// **'Move subtask up'**
  String get taskFormSubtaskUp;

  /// No description provided for @taskFormSubtaskDown.
  ///
  /// In en, this message translates to:
  /// **'Move subtask down'**
  String get taskFormSubtaskDown;

  /// No description provided for @taskFormReminderAdd.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get taskFormReminderAdd;

  /// No description provided for @taskFormReminderRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove reminder'**
  String get taskFormReminderRemove;

  /// No description provided for @taskFormReminderAtDue.
  ///
  /// In en, this message translates to:
  /// **'At due time'**
  String get taskFormReminderAtDue;

  /// No description provided for @taskFormReminderBeforeDue.
  ///
  /// In en, this message translates to:
  /// **'Before due'**
  String get taskFormReminderBeforeDue;

  /// No description provided for @taskFormReminderAbsolute.
  ///
  /// In en, this message translates to:
  /// **'At a set time'**
  String get taskFormReminderAbsolute;

  /// No description provided for @taskFormReminderMode.
  ///
  /// In en, this message translates to:
  /// **'Reminder type'**
  String get taskFormReminderMode;

  /// No description provided for @taskFormReminderOffset.
  ///
  /// In en, this message translates to:
  /// **'How long before'**
  String get taskFormReminderOffset;

  /// No description provided for @taskFormReminderDate.
  ///
  /// In en, this message translates to:
  /// **'Reminder date'**
  String get taskFormReminderDate;

  /// No description provided for @taskFormReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get taskFormReminderTime;

  /// No description provided for @taskFormOffsetMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} minute before} other{{count} minutes before}}'**
  String taskFormOffsetMinutes(int count);

  /// No description provided for @taskFormOffsetHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} hour before} other{{count} hours before}}'**
  String taskFormOffsetHours(int count);

  /// No description provided for @taskFormOffsetDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day before} other{{count} days before}}'**
  String taskFormOffsetDays(int count);

  /// No description provided for @taskFormRepeatNone.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get taskFormRepeatNone;

  /// No description provided for @taskFormRepeatPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get taskFormRepeatPaused;

  /// No description provided for @taskFormRepeatEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit repeat'**
  String get taskFormRepeatEdit;

  /// No description provided for @taskFormRepeatDisabledNew.
  ///
  /// In en, this message translates to:
  /// **'Save the task first, then set how it repeats.'**
  String get taskFormRepeatDisabledNew;

  /// No description provided for @taskFormRepeatDisabledLater.
  ///
  /// In en, this message translates to:
  /// **'Editing repeats from here arrives with the recurring tasks update.'**
  String get taskFormRepeatDisabledLater;

  /// No description provided for @taskFormSomeday.
  ///
  /// In en, this message translates to:
  /// **'Someday'**
  String get taskFormSomeday;

  /// No description provided for @taskFormPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get taskFormPinned;

  /// No description provided for @taskFormMoreShow.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get taskFormMoreShow;

  /// No description provided for @taskFormMoreHide.
  ///
  /// In en, this message translates to:
  /// **'Fewer options'**
  String get taskFormMoreHide;

  /// No description provided for @taskFormProjectSearch.
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get taskFormProjectSearch;

  /// No description provided for @taskFormProjectNoResults.
  ///
  /// In en, this message translates to:
  /// **'No projects match.'**
  String get taskFormProjectNoResults;

  /// No description provided for @taskFormProjectEmpty.
  ///
  /// In en, this message translates to:
  /// **'No projects yet. Type a name to create one.'**
  String get taskFormProjectEmpty;

  /// No description provided for @taskFormProjectPicker.
  ///
  /// In en, this message translates to:
  /// **'Choose a project'**
  String get taskFormProjectPicker;

  /// No description provided for @taskFormProjectLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading projects'**
  String get taskFormProjectLoading;

  /// No description provided for @taskFormProjectNone.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get taskFormProjectNone;

  /// No description provided for @taskFormProjectCreate.
  ///
  /// In en, this message translates to:
  /// **'Create project “{name}”'**
  String taskFormProjectCreate(String name);

  /// No description provided for @taskFormProjectCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'The project could not be created.'**
  String get taskFormProjectCreateFailed;

  /// No description provided for @taskFormProjectExists.
  ///
  /// In en, this message translates to:
  /// **'A project called “{name}” already exists.'**
  String taskFormProjectExists(String name);

  /// No description provided for @taskFormTagSearch.
  ///
  /// In en, this message translates to:
  /// **'Search tags'**
  String get taskFormTagSearch;

  /// No description provided for @taskFormTagNoResults.
  ///
  /// In en, this message translates to:
  /// **'No tags match.'**
  String get taskFormTagNoResults;

  /// No description provided for @taskFormTagEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Type a name to create one.'**
  String get taskFormTagEmpty;

  /// No description provided for @taskFormTagPicker.
  ///
  /// In en, this message translates to:
  /// **'Choose tags'**
  String get taskFormTagPicker;

  /// No description provided for @taskFormTagLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading tags'**
  String get taskFormTagLoading;

  /// No description provided for @taskFormTagCreate.
  ///
  /// In en, this message translates to:
  /// **'Create tag “{name}”'**
  String taskFormTagCreate(String name);

  /// No description provided for @taskFormTagCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'The tag could not be created.'**
  String get taskFormTagCreateFailed;

  /// No description provided for @taskFormTagExists.
  ///
  /// In en, this message translates to:
  /// **'A tag called “{name}” already exists.'**
  String taskFormTagExists(String name);

  /// No description provided for @taskFormPickerClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get taskFormPickerClose;

  /// No description provided for @taskFormPickerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get taskFormPickerDone;

  /// Calendar heading, for example November 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String taskFormMonthTitle(DateTime date);

  /// Full date read aloud, for example Sunday, November 1, 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String taskFormDayName(DateTime date);

  /// Date shown in a field, for example Sun, Nov 1, 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String taskFormDateValue(DateTime date);

  /// No description provided for @taskFormDatePrev.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get taskFormDatePrev;

  /// No description provided for @taskFormDateNext.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get taskFormDateNext;

  /// No description provided for @taskFormDateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get taskFormDateToday;

  /// No description provided for @taskFormDateTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get taskFormDateTomorrow;

  /// No description provided for @taskFormDateNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get taskFormDateNextWeek;

  /// No description provided for @taskFormDateWeekend.
  ///
  /// In en, this message translates to:
  /// **'This weekend'**
  String get taskFormDateWeekend;

  /// No description provided for @taskFormDateClear.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get taskFormDateClear;

  /// No description provided for @taskFormDateHasTasks.
  ///
  /// In en, this message translates to:
  /// **'has tasks'**
  String get taskFormDateHasTasks;

  /// No description provided for @taskFormDateTodayMarker.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get taskFormDateTodayMarker;

  /// No description provided for @taskFormDatePicker.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get taskFormDatePicker;

  /// No description provided for @taskFormTimeEntry.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get taskFormTimeEntry;

  /// No description provided for @taskFormTimeEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Type a time, for example 9:30'**
  String get taskFormTimeEntryHint;

  /// No description provided for @taskFormTimeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That is not a time.'**
  String get taskFormTimeInvalid;

  /// No description provided for @taskFormTimeClear.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get taskFormTimeClear;

  /// No description provided for @taskFormTimePicker.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get taskFormTimePicker;

  /// No description provided for @taskFormConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'This task was changed elsewhere'**
  String get taskFormConflictTitle;

  /// No description provided for @taskFormConflictBody.
  ///
  /// In en, this message translates to:
  /// **'It changed after you opened it. Reload to see the latest version and drop your edits, or save yours over it.'**
  String get taskFormConflictBody;

  /// No description provided for @taskFormConflictReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get taskFormConflictReload;

  /// No description provided for @taskFormConflictOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Save mine anyway'**
  String get taskFormConflictOverwrite;

  /// No description provided for @taskFormSomedayNote.
  ///
  /// In en, this message translates to:
  /// **'Someday tasks stay out of Today and Upcoming, even with a date.'**
  String get taskFormSomedayNote;

  /// No description provided for @captureTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick capture'**
  String get captureTitle;

  /// No description provided for @captureInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Task title'**
  String get captureInputLabel;

  /// No description provided for @captureInputHint.
  ///
  /// In en, this message translates to:
  /// **'What needs doing?'**
  String get captureInputHint;

  /// No description provided for @captureAdd.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get captureAdd;

  /// No description provided for @captureClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get captureClose;

  /// No description provided for @captureMore.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get captureMore;

  /// No description provided for @captureKeys.
  ///
  /// In en, this message translates to:
  /// **'Enter adds and keeps this open. Ctrl+Enter adds and closes. Esc closes.'**
  String get captureKeys;

  /// No description provided for @captureDueToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get captureDueToday;

  /// No description provided for @captureDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get captureDueTomorrow;

  /// No description provided for @captureDuePick.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get captureDuePick;

  /// No description provided for @captureProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get captureProject;

  /// No description provided for @capturePriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get capturePriority;

  /// No description provided for @captureTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get captureTags;

  /// No description provided for @captureDestinationInbox.
  ///
  /// In en, this message translates to:
  /// **'Goes to your Inbox'**
  String get captureDestinationInbox;

  /// No description provided for @captureDestinationProject.
  ///
  /// In en, this message translates to:
  /// **'Goes to {name}'**
  String captureDestinationProject(String name);

  /// No description provided for @captureBlank.
  ///
  /// In en, this message translates to:
  /// **'Type a title to add the task.'**
  String get captureBlank;

  /// No description provided for @captureAdded.
  ///
  /// In en, this message translates to:
  /// **'Added “{title}”.'**
  String captureAdded(String title);

  /// No description provided for @captureFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be added. What you typed is still here.'**
  String get captureFailed;

  /// No description provided for @captureSticky.
  ///
  /// In en, this message translates to:
  /// **'Remember project and priority'**
  String get captureSticky;

  /// No description provided for @projectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsTitle;

  /// No description provided for @projectsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add project'**
  String get projectsAdd;

  /// No description provided for @projectsAreasLink.
  ///
  /// In en, this message translates to:
  /// **'Areas'**
  String get projectsAreasLink;

  /// No description provided for @projectsTagsLink.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get projectsTagsLink;

  /// No description provided for @projectsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get projectsCancel;

  /// No description provided for @projectsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get projectsSearchHint;

  /// No description provided for @projectsSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get projectsSearchLabel;

  /// No description provided for @projectsClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get projectsClearSearch;

  /// No description provided for @projectsFilterStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter by status'**
  String get projectsFilterStatusLabel;

  /// No description provided for @projectsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get projectsFilterAll;

  /// No description provided for @projectsFilterAreaLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter by area'**
  String get projectsFilterAreaLabel;

  /// No description provided for @projectsFilterAllAreas.
  ///
  /// In en, this message translates to:
  /// **'All areas'**
  String get projectsFilterAllAreas;

  /// No description provided for @projectsAreaNone.
  ///
  /// In en, this message translates to:
  /// **'No area'**
  String get projectsAreaNone;

  /// No description provided for @projectsLayoutLabel.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get projectsLayoutLabel;

  /// No description provided for @projectsLayoutCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get projectsLayoutCards;

  /// No description provided for @projectsLayoutList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get projectsLayoutList;

  /// No description provided for @projectsStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get projectsStatusActive;

  /// No description provided for @projectsStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get projectsStatusPaused;

  /// No description provided for @projectsStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get projectsStatusCompleted;

  /// No description provided for @projectsStatusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get projectsStatusArchived;

  /// No description provided for @projectsGroupToggle.
  ///
  /// In en, this message translates to:
  /// **'Show or hide {name}'**
  String projectsGroupToggle(String name);

  /// No description provided for @projectsGroupCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} project} other{{count} projects}}'**
  String projectsGroupCount(int count);

  /// No description provided for @projectsGroupAddProject.
  ///
  /// In en, this message translates to:
  /// **'Add a project to {name}'**
  String projectsGroupAddProject(String name);

  /// No description provided for @projectsGroupEmpty.
  ///
  /// In en, this message translates to:
  /// **'No projects in this area yet.'**
  String get projectsGroupEmpty;

  /// No description provided for @projectsGroupEmptyFiltered.
  ///
  /// In en, this message translates to:
  /// **'No projects here match the filter.'**
  String get projectsGroupEmptyFiltered;

  /// No description provided for @projectsCountOpen.
  ///
  /// In en, this message translates to:
  /// **'{count} open'**
  String projectsCountOpen(int count);

  /// No description provided for @projectsCountDone.
  ///
  /// In en, this message translates to:
  /// **'{count} done'**
  String projectsCountDone(int count);

  /// No description provided for @projectsCountOverdue.
  ///
  /// In en, this message translates to:
  /// **'{count} overdue'**
  String projectsCountOverdue(int count);

  /// No description provided for @projectsCountsNone.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get projectsCountsNone;

  /// No description provided for @projectsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get projectsEmptyTitle;

  /// No description provided for @projectsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A project is a goal with tasks. Areas group projects by part of your life, such as Work or Home. A project can also have no area.'**
  String get projectsEmptyBody;

  /// No description provided for @projectsEmptySetUpAreas.
  ///
  /// In en, this message translates to:
  /// **'Set up areas'**
  String get projectsEmptySetUpAreas;

  /// No description provided for @projectsNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects match'**
  String get projectsNoResultsTitle;

  /// No description provided for @projectsNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try another status, area or search.'**
  String get projectsNoResultsBody;

  /// No description provided for @projectsNoResultsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get projectsNoResultsClear;

  /// No description provided for @projectsMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String projectsMenuLabel(String name);

  /// No description provided for @projectsMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get projectsMenuEdit;

  /// No description provided for @projectsMenuPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get projectsMenuPause;

  /// No description provided for @projectsMenuResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get projectsMenuResume;

  /// No description provided for @projectsMenuComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark completed'**
  String get projectsMenuComplete;

  /// No description provided for @projectsMenuReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get projectsMenuReopen;

  /// No description provided for @projectsMenuArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get projectsMenuArchive;

  /// No description provided for @projectsMenuRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get projectsMenuRestore;

  /// No description provided for @projectsMenuMoveToArea.
  ///
  /// In en, this message translates to:
  /// **'Move to area'**
  String get projectsMenuMoveToArea;

  /// No description provided for @projectsMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete project'**
  String get projectsMenuDelete;

  /// No description provided for @projectsToastPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused {name}.'**
  String projectsToastPaused(String name);

  /// No description provided for @projectsToastResumed.
  ///
  /// In en, this message translates to:
  /// **'Resumed {name}.'**
  String projectsToastResumed(String name);

  /// No description provided for @projectsToastCompleted.
  ///
  /// In en, this message translates to:
  /// **'Marked {name} completed.'**
  String projectsToastCompleted(String name);

  /// No description provided for @projectsToastReopened.
  ///
  /// In en, this message translates to:
  /// **'Reopened {name}.'**
  String projectsToastReopened(String name);

  /// No description provided for @projectsToastArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived {name}.'**
  String projectsToastArchived(String name);

  /// No description provided for @projectsToastRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored {name}.'**
  String projectsToastRestored(String name);

  /// No description provided for @projectsToastMovedNone.
  ///
  /// In en, this message translates to:
  /// **'Moved {name} out of its area.'**
  String projectsToastMovedNone(String name);

  /// No description provided for @projectsToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}.'**
  String projectsToastDeleted(String name);

  /// No description provided for @projectsToastMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved {name} to {area}.'**
  String projectsToastMoved(String name, String area);

  /// No description provided for @projectsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String projectsDeleteTitle(String name);

  /// No description provided for @projectsDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'This deletes the project and everything in it. You can undo it for a few minutes.'**
  String get projectsDeleteMessage;

  /// No description provided for @projectsDeleteMessageEmpty.
  ///
  /// In en, this message translates to:
  /// **'This project has no tasks. You can undo the delete for a few minutes.'**
  String get projectsDeleteMessageEmpty;

  /// No description provided for @projectsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete project'**
  String get projectsDeleteConfirm;

  /// No description provided for @projectsDeleteTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks deleted'**
  String get projectsDeleteTasks;

  /// No description provided for @projectsDeleteSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks deleted'**
  String get projectsDeleteSubtasks;

  /// No description provided for @projectsDeleteOther.
  ///
  /// In en, this message translates to:
  /// **'Other items deleted (reminders, repeat rules, tag links)'**
  String get projectsDeleteOther;

  /// No description provided for @projectsFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectsFormTitleNew;

  /// No description provided for @projectsFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get projectsFormTitleEdit;

  /// No description provided for @projectsFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize panel'**
  String get projectsFormResize;

  /// No description provided for @projectsFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get projectsFormSave;

  /// No description provided for @projectsFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Create project'**
  String get projectsFormCreate;

  /// No description provided for @projectsFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get projectsFieldName;

  /// No description provided for @projectsFieldArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get projectsFieldArea;

  /// No description provided for @projectsFieldColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get projectsFieldColour;

  /// No description provided for @projectsFieldIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get projectsFieldIcon;

  /// No description provided for @projectsFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get projectsFieldDescription;

  /// No description provided for @projectsFieldStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get projectsFieldStatus;

  /// No description provided for @projectsFieldOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get projectsFieldOptional;

  /// No description provided for @projectsErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the project a name.'**
  String get projectsErrorNameRequired;

  /// No description provided for @projectsErrorNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String projectsErrorNameTooLong(int max);

  /// No description provided for @projectsErrorAreaGone.
  ///
  /// In en, this message translates to:
  /// **'That area was deleted. Choose another, or no area.'**
  String get projectsErrorAreaGone;

  /// No description provided for @projectsColourNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get projectsColourNone;

  /// No description provided for @projectsColourCopper.
  ///
  /// In en, this message translates to:
  /// **'Copper'**
  String get projectsColourCopper;

  /// No description provided for @projectsColourBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get projectsColourBlue;

  /// No description provided for @projectsColourGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get projectsColourGreen;

  /// No description provided for @projectsColourAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get projectsColourAmber;

  /// No description provided for @projectsColourPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get projectsColourPurple;

  /// No description provided for @projectsColourRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get projectsColourRed;

  /// No description provided for @projectsColourSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get projectsColourSlate;

  /// No description provided for @projectsColourOlive.
  ///
  /// In en, this message translates to:
  /// **'Olive'**
  String get projectsColourOlive;

  /// No description provided for @projectsColourGrey.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get projectsColourGrey;

  /// No description provided for @projectsColourNavy.
  ///
  /// In en, this message translates to:
  /// **'Navy'**
  String get projectsColourNavy;

  /// No description provided for @projectsIconNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get projectsIconNone;

  /// No description provided for @projectsIconFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get projectsIconFolder;

  /// No description provided for @projectsIconTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get projectsIconTasks;

  /// No description provided for @projectsIconCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get projectsIconCalendar;

  /// No description provided for @projectsIconFlag.
  ///
  /// In en, this message translates to:
  /// **'Flag'**
  String get projectsIconFlag;

  /// No description provided for @projectsIconStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get projectsIconStar;

  /// No description provided for @projectsIconLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get projectsIconLabel;

  /// No description provided for @projectsIconCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get projectsIconCategory;

  /// No description provided for @projectsIconList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get projectsIconList;

  /// No description provided for @projectsIconChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get projectsIconChecklist;

  /// No description provided for @projectsIconNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get projectsIconNote;

  /// No description provided for @projectsIconBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get projectsIconBook;

  /// No description provided for @projectsIconBolt.
  ///
  /// In en, this message translates to:
  /// **'Lightning'**
  String get projectsIconBolt;

  /// No description provided for @projectsIconInsights.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get projectsIconInsights;

  /// No description provided for @projectsIconRun.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get projectsIconRun;

  /// No description provided for @projectsIconWalk.
  ///
  /// In en, this message translates to:
  /// **'Walking'**
  String get projectsIconWalk;

  /// No description provided for @projectsIconFire.
  ///
  /// In en, this message translates to:
  /// **'Flame'**
  String get projectsIconFire;

  /// No description provided for @projectsIconSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get projectsIconSavings;

  /// No description provided for @projectsIconWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get projectsIconWallet;

  /// No description provided for @projectsDetailBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Projects'**
  String get projectsDetailBack;

  /// No description provided for @projectsDetailEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get projectsDetailEdit;

  /// No description provided for @projectsDetailTasksHeading.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get projectsDetailTasksHeading;

  /// No description provided for @projectsDetailShowCompleted.
  ///
  /// In en, this message translates to:
  /// **'Show completed'**
  String get projectsDetailShowCompleted;

  /// No description provided for @projectsDetailAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add a task to this project'**
  String get projectsDetailAddHint;

  /// No description provided for @projectsDetailAddLabel.
  ///
  /// In en, this message translates to:
  /// **'Add a task to this project'**
  String get projectsDetailAddLabel;

  /// No description provided for @projectsDetailAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get projectsDetailAddButton;

  /// No description provided for @projectsDetailAddFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be added.'**
  String get projectsDetailAddFailed;

  /// No description provided for @projectsDetailEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No tasks in this project'**
  String get projectsDetailEmptyTitle;

  /// No description provided for @projectsDetailEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add the first task above. It goes into {name}.'**
  String projectsDetailEmptyBody(String name);

  /// No description provided for @projectsDetailEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get projectsDetailEmptyAction;

  /// No description provided for @projectsDetailAllDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything here is done'**
  String get projectsDetailAllDoneTitle;

  /// No description provided for @projectsDetailAllDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Show completed tasks to see them again.'**
  String get projectsDetailAllDoneBody;

  /// No description provided for @projectsDetailCheckbox.
  ///
  /// In en, this message translates to:
  /// **'Complete {title}'**
  String projectsDetailCheckbox(String title);

  /// No description provided for @projectsDueToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get projectsDueToday;

  /// No description provided for @projectsDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get projectsDueTomorrow;

  /// No description provided for @areasTitle.
  ///
  /// In en, this message translates to:
  /// **'Areas'**
  String get areasTitle;

  /// No description provided for @areasBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get areasBack;

  /// No description provided for @areasCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get areasCancel;

  /// No description provided for @areasAdd.
  ///
  /// In en, this message translates to:
  /// **'Add area'**
  String get areasAdd;

  /// No description provided for @areasIntro.
  ///
  /// In en, this message translates to:
  /// **'Areas are the parts of your life that projects belong to, such as Work or Home. A project can also have no area.'**
  String get areasIntro;

  /// No description provided for @areasEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No areas yet'**
  String get areasEmptyTitle;

  /// No description provided for @areasEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'An area groups related projects, for example Work, Home or Health. You can also keep projects without any area.'**
  String get areasEmptyBody;

  /// No description provided for @areasGoToAreas.
  ///
  /// In en, this message translates to:
  /// **'Go to Areas'**
  String get areasGoToAreas;

  /// No description provided for @areasCountProjects.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} project} other{{count} projects}}'**
  String areasCountProjects(int count);

  /// No description provided for @areasCountOpenTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} open task} other{{count} open tasks}}'**
  String areasCountOpenTasks(int count);

  /// No description provided for @areasMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String areasMenuLabel(String name);

  /// No description provided for @areasMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get areasMenuEdit;

  /// No description provided for @areasMenuShowProjects.
  ///
  /// In en, this message translates to:
  /// **'Show in Projects'**
  String get areasMenuShowProjects;

  /// No description provided for @areasMenuMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get areasMenuMoveUp;

  /// No description provided for @areasMenuMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get areasMenuMoveDown;

  /// No description provided for @areasMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete area'**
  String get areasMenuDelete;

  /// No description provided for @areasMoveUpLabel.
  ///
  /// In en, this message translates to:
  /// **'Move {name} up'**
  String areasMoveUpLabel(String name);

  /// No description provided for @areasMoveDownLabel.
  ///
  /// In en, this message translates to:
  /// **'Move {name} down'**
  String areasMoveDownLabel(String name);

  /// No description provided for @areasMoveFirst.
  ///
  /// In en, this message translates to:
  /// **'It is already first.'**
  String get areasMoveFirst;

  /// No description provided for @areasMoveLast.
  ///
  /// In en, this message translates to:
  /// **'It is already last.'**
  String get areasMoveLast;

  /// No description provided for @areasDragHandle.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder {name}'**
  String areasDragHandle(String name);

  /// No description provided for @areasFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New area'**
  String get areasFormTitleNew;

  /// No description provided for @areasFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit area'**
  String get areasFormTitleEdit;

  /// No description provided for @areasFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Create area'**
  String get areasFormCreate;

  /// No description provided for @areasFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get areasFormSave;

  /// No description provided for @areasFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get areasFieldName;

  /// No description provided for @areasFieldColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get areasFieldColour;

  /// No description provided for @areasFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get areasFieldDescription;

  /// No description provided for @areasFieldOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get areasFieldOptional;

  /// No description provided for @areasErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the area a name.'**
  String get areasErrorNameRequired;

  /// No description provided for @areasErrorNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String areasErrorNameTooLong(int max);

  /// No description provided for @areasDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String areasDeleteTitle(String name);

  /// No description provided for @areasDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Its projects are moved out first, into No area. Only the area is deleted: its projects and their tasks are kept.'**
  String get areasDeleteMessage;

  /// No description provided for @areasDeleteMessageEmpty.
  ///
  /// In en, this message translates to:
  /// **'This area has no projects. Only the area is deleted.'**
  String get areasDeleteMessageEmpty;

  /// No description provided for @areasDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move projects out and delete area'**
  String get areasDeleteConfirm;

  /// No description provided for @areasDeleteConfirmEmpty.
  ///
  /// In en, this message translates to:
  /// **'Delete area'**
  String get areasDeleteConfirmEmpty;

  /// No description provided for @areasDeleteProjectsKept.
  ///
  /// In en, this message translates to:
  /// **'Projects moved to No area'**
  String get areasDeleteProjectsKept;

  /// No description provided for @areasDeleteTasksKept.
  ///
  /// In en, this message translates to:
  /// **'Open tasks kept'**
  String get areasDeleteTasksKept;

  /// No description provided for @areasToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}. {count, plural, one{Its project is now in No area.} other{Its {count} projects are now in No area.}}'**
  String areasToastDeleted(String name, int count);

  /// No description provided for @areasToastDeletedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}.'**
  String areasToastDeletedEmpty(String name);

  /// No description provided for @areasDetailAddProject.
  ///
  /// In en, this message translates to:
  /// **'Add project'**
  String get areasDetailAddProject;

  /// No description provided for @areasDetailEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit area'**
  String get areasDetailEdit;

  /// No description provided for @areasDetailEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects in this area'**
  String get areasDetailEmptyTitle;

  /// No description provided for @areasDetailEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add a project here, or move an existing one with its menu.'**
  String get areasDetailEmptyBody;

  /// No description provided for @tagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsTitle;

  /// No description provided for @tagsBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tagsBack;

  /// No description provided for @tagsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get tagsCancel;

  /// No description provided for @tagsAddHint.
  ///
  /// In en, this message translates to:
  /// **'New tag name'**
  String get tagsAddHint;

  /// No description provided for @tagsAddLabel.
  ///
  /// In en, this message translates to:
  /// **'New tag name'**
  String get tagsAddLabel;

  /// No description provided for @tagsAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get tagsAddButton;

  /// No description provided for @tagsUseExisting.
  ///
  /// In en, this message translates to:
  /// **'Keep \"{name}\" instead'**
  String tagsUseExisting(String name);

  /// No description provided for @tagsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tags'**
  String get tagsSearchHint;

  /// No description provided for @tagsSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search tags'**
  String get tagsSearchLabel;

  /// No description provided for @tagsClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get tagsClearSearch;

  /// No description provided for @tagsSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort tags'**
  String get tagsSortLabel;

  /// No description provided for @tagsSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get tagsSortName;

  /// No description provided for @tagsSortUsage.
  ///
  /// In en, this message translates to:
  /// **'Most used'**
  String get tagsSortUsage;

  /// No description provided for @tagsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No tags yet'**
  String get tagsEmptyTitle;

  /// No description provided for @tagsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tags mark tasks across projects, such as errand or waiting. Add one above, then put it on any task.'**
  String get tagsEmptyBody;

  /// No description provided for @tagsEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get tagsEmptyAction;

  /// No description provided for @tagsNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No tags match'**
  String get tagsNoResultsTitle;

  /// No description provided for @tagsNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search.'**
  String get tagsNoResultsBody;

  /// No description provided for @tagsNoResultsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get tagsNoResultsClear;

  /// No description provided for @tagsUsage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} task} other{{count} tasks}}'**
  String tagsUsage(int count);

  /// No description provided for @tagsErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the tag a name.'**
  String get tagsErrorNameRequired;

  /// No description provided for @tagsErrorNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String tagsErrorNameTooLong(int max);

  /// No description provided for @tagsErrorTaken.
  ///
  /// In en, this message translates to:
  /// **'A tag called \"{name}\" already exists.'**
  String tagsErrorTaken(String name);

  /// No description provided for @tagsErrorSimilar.
  ///
  /// In en, this message translates to:
  /// **'That is too close to the existing tag \"{name}\".'**
  String tagsErrorSimilar(String name);

  /// No description provided for @tagsMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String tagsMenuLabel(String name);

  /// No description provided for @tagsMenuRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get tagsMenuRename;

  /// No description provided for @tagsMenuColour.
  ///
  /// In en, this message translates to:
  /// **'Change colour'**
  String get tagsMenuColour;

  /// No description provided for @tagsMenuShowTasks.
  ///
  /// In en, this message translates to:
  /// **'Show tasks'**
  String get tagsMenuShowTasks;

  /// No description provided for @tagsMenuMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge into another tag'**
  String get tagsMenuMerge;

  /// No description provided for @tagsMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete tag'**
  String get tagsMenuDelete;

  /// No description provided for @tagsColourLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag colour'**
  String get tagsColourLabel;

  /// No description provided for @tagsRenameLabel.
  ///
  /// In en, this message translates to:
  /// **'Rename {name}'**
  String tagsRenameLabel(String name);

  /// No description provided for @tagsRenameSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get tagsRenameSave;

  /// No description provided for @tagsMergeInstead.
  ///
  /// In en, this message translates to:
  /// **'Merge \"{name}\" into \"{existing}\" instead'**
  String tagsMergeInstead(String name, String existing);

  /// No description provided for @tagsMergeTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge {name}'**
  String tagsMergeTitle(String name);

  /// No description provided for @tagsMergeMessage.
  ///
  /// In en, this message translates to:
  /// **'Every task tagged {name} gets the tag you choose, then {name} is removed.'**
  String tagsMergeMessage(String name);

  /// No description provided for @tagsMergeTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Keep this tag'**
  String get tagsMergeTargetLabel;

  /// No description provided for @tagsMergeTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a tag'**
  String get tagsMergeTargetHint;

  /// No description provided for @tagsMergeOption.
  ///
  /// In en, this message translates to:
  /// **'{name} ({count, plural, one{{count} task} other{{count} tasks}})'**
  String tagsMergeOption(String name, int count);

  /// No description provided for @tagsMergeNoOthers.
  ///
  /// In en, this message translates to:
  /// **'There is no other tag to merge into.'**
  String get tagsMergeNoOthers;

  /// No description provided for @tagsMergeGain.
  ///
  /// In en, this message translates to:
  /// **'Tasks that gain {name}'**
  String tagsMergeGain(String name);

  /// No description provided for @tagsMergeAlready.
  ///
  /// In en, this message translates to:
  /// **'Tasks that already have {name}'**
  String tagsMergeAlready(String name);

  /// No description provided for @tagsMergeRemoved.
  ///
  /// In en, this message translates to:
  /// **'Tag {name} removed'**
  String tagsMergeRemoved(String name);

  /// No description provided for @tagsMergeIrreversible.
  ///
  /// In en, this message translates to:
  /// **'A merge cannot be undone.'**
  String get tagsMergeIrreversible;

  /// No description provided for @tagsMergeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Merge tags'**
  String get tagsMergeConfirm;

  /// No description provided for @tagsMergeNeedTarget.
  ///
  /// In en, this message translates to:
  /// **'Choose which tag to keep first.'**
  String get tagsMergeNeedTarget;

  /// No description provided for @tagsMergeBusy.
  ///
  /// In en, this message translates to:
  /// **'Merging'**
  String get tagsMergeBusy;

  /// No description provided for @tagsMergeFailed.
  ///
  /// In en, this message translates to:
  /// **'The merge failed and nothing was changed.'**
  String get tagsMergeFailed;

  /// No description provided for @tagsToastMerged.
  ///
  /// In en, this message translates to:
  /// **'Merged {source} into {target}. {count, plural, one{{count} task gained} other{{count} tasks gained}} {target}.'**
  String tagsToastMerged(String source, String target, int count);

  /// No description provided for @tagsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String tagsDeleteTitle(String name);

  /// No description provided for @tagsDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The tag is removed from every task. The tasks themselves are kept.'**
  String get tagsDeleteMessage;

  /// No description provided for @tagsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete tag'**
  String get tagsDeleteConfirm;

  /// No description provided for @tagsDeleteTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks losing this tag'**
  String get tagsDeleteTasks;

  /// No description provided for @tagsToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}.'**
  String tagsToastDeleted(String name);

  /// No description provided for @rruleFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get rruleFormTitle;

  /// No description provided for @rruleFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New repeating task'**
  String get rruleFormTitleNew;

  /// No description provided for @rruleFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the panel'**
  String get rruleFormResize;

  /// No description provided for @rruleLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The repeat could not be loaded.'**
  String get rruleLoadFailed;

  /// No description provided for @rruleFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get rruleFieldTitle;

  /// No description provided for @rruleTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What repeats, for example Water the plants'**
  String get rruleTitleHint;

  /// No description provided for @rruleFieldFrequency.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get rruleFieldFrequency;

  /// No description provided for @rruleFreqDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get rruleFreqDaily;

  /// No description provided for @rruleFreqWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Every weekday'**
  String get rruleFreqWeekdays;

  /// No description provided for @rruleFreqWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get rruleFreqWeekly;

  /// No description provided for @rruleFreqBiweekly.
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get rruleFreqBiweekly;

  /// No description provided for @rruleFreqMonthly.
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get rruleFreqMonthly;

  /// No description provided for @rruleFreqLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day of the month'**
  String get rruleFreqLastDay;

  /// No description provided for @rruleFreqCustom.
  ///
  /// In en, this message translates to:
  /// **'Every N days'**
  String get rruleFreqCustom;

  /// No description provided for @rruleFieldInterval.
  ///
  /// In en, this message translates to:
  /// **'Repeat every'**
  String get rruleFieldInterval;

  /// No description provided for @rruleIntervalUnit.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get rruleIntervalUnit;

  /// No description provided for @rruleIntervalHelp.
  ///
  /// In en, this message translates to:
  /// **'Whole days between one occurrence and the next.'**
  String get rruleIntervalHelp;

  /// No description provided for @rruleFieldStart.
  ///
  /// In en, this message translates to:
  /// **'First date'**
  String get rruleFieldStart;

  /// No description provided for @rruleDateHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get rruleDateHint;

  /// No description provided for @rruleFieldEnd.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get rruleFieldEnd;

  /// No description provided for @rruleEndNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get rruleEndNever;

  /// No description provided for @rruleEndOnDate.
  ///
  /// In en, this message translates to:
  /// **'On a date'**
  String get rruleEndOnDate;

  /// No description provided for @rruleEndAfter.
  ///
  /// In en, this message translates to:
  /// **'After a number'**
  String get rruleEndAfter;

  /// No description provided for @rruleFieldEndDate.
  ///
  /// In en, this message translates to:
  /// **'Last date'**
  String get rruleFieldEndDate;

  /// No description provided for @rruleFieldCount.
  ///
  /// In en, this message translates to:
  /// **'Number of occurrences'**
  String get rruleFieldCount;

  /// No description provided for @rruleCountUnit.
  ///
  /// In en, this message translates to:
  /// **'times'**
  String get rruleCountUnit;

  /// No description provided for @rruleFieldPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get rruleFieldPriority;

  /// No description provided for @rruleActiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get rruleActiveLabel;

  /// No description provided for @rruleActiveOn.
  ///
  /// In en, this message translates to:
  /// **'New occurrences appear in your lists.'**
  String get rruleActiveOn;

  /// No description provided for @rruleActiveOff.
  ///
  /// In en, this message translates to:
  /// **'Paused: no occurrences appear until you turn it back on.'**
  String get rruleActiveOff;

  /// No description provided for @rruleCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get rruleCancel;

  /// No description provided for @rruleCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get rruleCreate;

  /// No description provided for @rruleSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get rruleSave;

  /// No description provided for @rruleDeleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete task and series'**
  String get rruleDeleteButton;

  /// No description provided for @rruleErrTitle.
  ///
  /// In en, this message translates to:
  /// **'Give the task a name.'**
  String get rruleErrTitle;

  /// No description provided for @rruleErrInterval.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of days, 1 or more.'**
  String get rruleErrInterval;

  /// No description provided for @rruleErrIntervalLarge.
  ///
  /// In en, this message translates to:
  /// **'Use {max} days or fewer.'**
  String rruleErrIntervalLarge(int max);

  /// No description provided for @rruleErrEndDateMissing.
  ///
  /// In en, this message translates to:
  /// **'Choose the last date.'**
  String get rruleErrEndDateMissing;

  /// No description provided for @rruleErrEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The last date cannot be before the first date.'**
  String get rruleErrEndBeforeStart;

  /// No description provided for @rruleErrCount.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of times, 1 or more.'**
  String get rruleErrCount;

  /// No description provided for @rruleErrCountLarge.
  ///
  /// In en, this message translates to:
  /// **'Use {max} times or fewer.'**
  String rruleErrCountLarge(int max);

  /// No description provided for @rruleBannerExists.
  ///
  /// In en, this message translates to:
  /// **'This task already repeats. Close this and open it again to edit the existing repeat.'**
  String get rruleBannerExists;

  /// No description provided for @rruleBannerGone.
  ///
  /// In en, this message translates to:
  /// **'This repeat was deleted elsewhere, so nothing was saved.'**
  String get rruleBannerGone;

  /// No description provided for @rruleBannerTaskGone.
  ///
  /// In en, this message translates to:
  /// **'This task no longer exists.'**
  String get rruleBannerTaskGone;

  /// No description provided for @rrulePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get rrulePreviewTitle;

  /// No description provided for @rrulePreviewToggle.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the preview'**
  String get rrulePreviewToggle;

  /// No description provided for @rrulePreviewInvalid.
  ///
  /// In en, this message translates to:
  /// **'Fix the marked fields to see when it repeats.'**
  String get rrulePreviewInvalid;

  /// No description provided for @rruleSentence.
  ///
  /// In en, this message translates to:
  /// **'This will repeat: {description}.'**
  String rruleSentence(String description);

  /// No description provided for @rruleNextDates.
  ///
  /// In en, this message translates to:
  /// **'Next dates'**
  String get rruleNextDates;

  /// No description provided for @rruleNoDates.
  ///
  /// In en, this message translates to:
  /// **'No dates from today: the repeat has already ended.'**
  String get rruleNoDates;

  /// No description provided for @rruleInToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get rruleInToday;

  /// No description provided for @rruleInTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get rruleInTomorrow;

  /// No description provided for @rruleInDays.
  ///
  /// In en, this message translates to:
  /// **'In {count} days'**
  String rruleInDays(int count);

  /// No description provided for @rruleDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day ago} other{{count} days ago}}'**
  String rruleDaysAgo(int count);

  /// No description provided for @rruleDateClamped.
  ///
  /// In en, this message translates to:
  /// **'{date} (last day)'**
  String rruleDateClamped(String date);

  /// No description provided for @rruleNoteShortMonth.
  ///
  /// In en, this message translates to:
  /// **'Months with fewer than {day} days use their last day instead.'**
  String rruleNoteShortMonth(int day);

  /// No description provided for @rruleNoteShortMonthExample.
  ///
  /// In en, this message translates to:
  /// **'Months with fewer than {day} days use their last day instead, for example {date}.'**
  String rruleNoteShortMonthExample(int day, String date);

  /// No description provided for @rruleNoteLastDay.
  ///
  /// In en, this message translates to:
  /// **'Each occurrence falls on the last day of its month, whatever its length.'**
  String get rruleNoteLastDay;

  /// No description provided for @rruleNoteWeekdayLater.
  ///
  /// In en, this message translates to:
  /// **'The first date is a weekend, so the first occurrence is {date}.'**
  String rruleNoteWeekdayLater(String date);

  /// No description provided for @rruleNoteAlreadyEnded.
  ///
  /// In en, this message translates to:
  /// **'This repeat ends before today, so it will not show up in your lists.'**
  String get rruleNoteAlreadyEnded;

  /// No description provided for @rruleNoteNeverEnds.
  ///
  /// In en, this message translates to:
  /// **'It has no end, so it goes on until you pause or delete it.'**
  String get rruleNoteNeverEnds;

  /// No description provided for @rruleEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get rruleEveryDay;

  /// No description provided for @rruleEveryWeekday.
  ///
  /// In en, this message translates to:
  /// **'Every weekday'**
  String get rruleEveryWeekday;

  /// No description provided for @rruleEveryWeek.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get rruleEveryWeek;

  /// No description provided for @rruleEveryTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get rruleEveryTwoWeeks;

  /// No description provided for @rruleMonthlyOnDay.
  ///
  /// In en, this message translates to:
  /// **'Every month on day {day}'**
  String rruleMonthlyOnDay(int day);

  /// No description provided for @rruleLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day of each month'**
  String get rruleLastDay;

  /// No description provided for @rruleEveryNDays.
  ///
  /// In en, this message translates to:
  /// **'Every {count} days'**
  String rruleEveryNDays(int count);

  /// No description provided for @rruleDescribeUntil.
  ///
  /// In en, this message translates to:
  /// **'{summary}, until {date}'**
  String rruleDescribeUntil(String summary, String date);

  /// No description provided for @rruleDescribeCount.
  ///
  /// In en, this message translates to:
  /// **'{summary}, {count, plural, one{once} other{{count} times}}'**
  String rruleDescribeCount(String summary, int count);

  /// No description provided for @rruleDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {title}?'**
  String rruleDeleteTitle(String title);

  /// No description provided for @rruleDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The repeating task and its repeat are deleted, and every occurrence you completed, skipped or changed is deleted with them. Occurrences are not tasks of their own, so nothing is kept as history. You can undo this for a few minutes.'**
  String get rruleDeleteMessage;

  /// No description provided for @rruleDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get rruleDeleteConfirm;

  /// No description provided for @rruleDeleteSeries.
  ///
  /// In en, this message translates to:
  /// **'Repeating task'**
  String get rruleDeleteSeries;

  /// No description provided for @rruleDeleteRules.
  ///
  /// In en, this message translates to:
  /// **'Repeat rules'**
  String get rruleDeleteRules;

  /// No description provided for @rruleDeleteChanged.
  ///
  /// In en, this message translates to:
  /// **'Completed, skipped or changed occurrences'**
  String get rruleDeleteChanged;

  /// No description provided for @rruleDeleteReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get rruleDeleteReminders;

  /// No description provided for @rruleDeleteSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get rruleDeleteSubtasks;

  /// No description provided for @rruleToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {title}.'**
  String rruleToastDeleted(String title);

  /// No description provided for @rruleToastPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused {title}.'**
  String rruleToastPaused(String title);

  /// No description provided for @rruleToastResumed.
  ///
  /// In en, this message translates to:
  /// **'Resumed {title}.'**
  String rruleToastResumed(String title);

  /// No description provided for @rruleListNew.
  ///
  /// In en, this message translates to:
  /// **'New repeating task'**
  String get rruleListNew;

  /// No description provided for @rruleListEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing repeats yet'**
  String get rruleListEmptyTitle;

  /// No description provided for @rruleListEmpty.
  ///
  /// In en, this message translates to:
  /// **'A repeating task comes back on its own: Pay rent every month on the 1st, or Water the plants every Monday. Each time it appears you can complete it, skip it or move it without changing the rest.'**
  String get rruleListEmpty;

  /// No description provided for @rruleListNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {date}'**
  String rruleListNext(String date);

  /// No description provided for @rruleListNoNext.
  ///
  /// In en, this message translates to:
  /// **'No upcoming date'**
  String get rruleListNoNext;

  /// No description provided for @rruleListMovedFrom.
  ///
  /// In en, this message translates to:
  /// **'Moved from {date}'**
  String rruleListMovedFrom(String date);

  /// No description provided for @rruleListPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get rruleListPaused;

  /// No description provided for @rruleListEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get rruleListEnded;

  /// No description provided for @rruleListChanged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} occurrence changed} other{{count} occurrences changed}}'**
  String rruleListChanged(int count);

  /// No description provided for @rruleListEditLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit the repeat of {title}'**
  String rruleListEditLabel(String title);

  /// No description provided for @rruleListActionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {title}'**
  String rruleListActionsLabel(String title);

  /// No description provided for @rruleMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit repeat'**
  String get rruleMenuEdit;

  /// No description provided for @rruleMenuPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get rruleMenuPause;

  /// No description provided for @rruleMenuResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get rruleMenuResume;

  /// No description provided for @rruleMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete task and series'**
  String get rruleMenuDelete;

  /// No description provided for @occSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeating'**
  String get occSectionTitle;

  /// No description provided for @occCompleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Complete {title} for this day'**
  String occCompleteLabel(String title);

  /// No description provided for @occMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {title}'**
  String occMenuLabel(String title);

  /// No description provided for @occTagMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved from {date}'**
  String occTagMoved(String date);

  /// No description provided for @occTagChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get occTagChanged;

  /// No description provided for @occActionComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete this one'**
  String get occActionComplete;

  /// No description provided for @occActionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip this one'**
  String get occActionSkip;

  /// No description provided for @occActionMove.
  ///
  /// In en, this message translates to:
  /// **'Move to another day'**
  String get occActionMove;

  /// No description provided for @occActionPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority for this one'**
  String get occActionPriority;

  /// No description provided for @occActionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit this one'**
  String get occActionEdit;

  /// No description provided for @occActionClear.
  ///
  /// In en, this message translates to:
  /// **'Put back to the repeat'**
  String get occActionClear;

  /// No description provided for @occActionEditRepeat.
  ///
  /// In en, this message translates to:
  /// **'Edit repeat'**
  String get occActionEditRepeat;

  /// No description provided for @occActionMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get occActionMore;

  /// No description provided for @occToastCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed {title} for this day.'**
  String occToastCompleted(String title);

  /// No description provided for @occToastSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped {title} for this day.'**
  String occToastSkipped(String title);

  /// No description provided for @occToastMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved {title} to {date}.'**
  String occToastMoved(String title, String date);

  /// No description provided for @occToastPriority.
  ///
  /// In en, this message translates to:
  /// **'Changed the priority of {title} for this day.'**
  String occToastPriority(String title);

  /// No description provided for @occToastEdited.
  ///
  /// In en, this message translates to:
  /// **'Changed {title} for this day.'**
  String occToastEdited(String title);

  /// No description provided for @occToastCleared.
  ///
  /// In en, this message translates to:
  /// **'Put {title} back to the repeat.'**
  String occToastCleared(String title);

  /// No description provided for @occToastSkippedOlder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Skipped {count} older occurrence.} other{Skipped {count} older occurrences.}}'**
  String occToastSkippedOlder(int count);

  /// No description provided for @occRuleGone.
  ///
  /// In en, this message translates to:
  /// **'This repeating task was deleted, so nothing changed.'**
  String get occRuleGone;

  /// No description provided for @occOlderTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} older occurrence is overdue} other{{count} older occurrences are overdue}}'**
  String occOlderTitle(int count);

  /// No description provided for @occOlderBody.
  ///
  /// In en, this message translates to:
  /// **'Older than {days} days, so they are kept out of the list.'**
  String occOlderBody(int days);

  /// No description provided for @occOlderSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip them all'**
  String get occOlderSkip;

  /// No description provided for @occSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String occSheetTitle(String title);

  /// No description provided for @occSheetScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for {date}'**
  String occSheetScheduled(String date);

  /// No description provided for @occSheetDate.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get occSheetDate;

  /// No description provided for @occSheetPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get occSheetPriority;

  /// No description provided for @occSheetNotes.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get occSheetNotes;

  /// No description provided for @occSheetOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get occSheetOptional;

  /// No description provided for @occSheetHelp.
  ///
  /// In en, this message translates to:
  /// **'These changes apply to this day only. The repeating task and its other days stay as they are.'**
  String get occSheetHelp;

  /// No description provided for @occSheetClear.
  ///
  /// In en, this message translates to:
  /// **'Put back'**
  String get occSheetClear;

  /// No description provided for @occSheetCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get occSheetCancel;

  /// No description provided for @occSheetSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get occSheetSave;

  /// No description provided for @occOlderShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show each one'**
  String get occOlderShowAll;

  /// No description provided for @occOlderHide.
  ///
  /// In en, this message translates to:
  /// **'Hide them'**
  String get occOlderHide;

  /// No description provided for @occRulePaused.
  ///
  /// In en, this message translates to:
  /// **'This repeating task is paused, so nothing changed.'**
  String get occRulePaused;

  /// No description provided for @rstopMenu.
  ///
  /// In en, this message translates to:
  /// **'Stop repeating, keep the task'**
  String get rstopMenu;

  /// No description provided for @rstopHelp.
  ///
  /// In en, this message translates to:
  /// **'The task stays, with its notes, subtasks and tags. Only the repeat and the changes to single days are removed.'**
  String get rstopHelp;

  /// No description provided for @rstopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop repeating {title}?'**
  String rstopTitle(String title);

  /// No description provided for @rstopMessage.
  ///
  /// In en, this message translates to:
  /// **'{title} becomes an ordinary task again and shows up in your task lists. Its notes, subtasks and tags are kept. You can undo this for a few minutes.'**
  String rstopMessage(String title);

  /// No description provided for @rstopConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop repeating'**
  String get rstopConfirm;

  /// No description provided for @rstopRule.
  ///
  /// In en, this message translates to:
  /// **'Repeat rule'**
  String get rstopRule;

  /// No description provided for @rstopChanged.
  ///
  /// In en, this message translates to:
  /// **'Completed, skipped or changed days that will be removed'**
  String get rstopChanged;

  /// No description provided for @rstopToast.
  ///
  /// In en, this message translates to:
  /// **'{title} no longer repeats.'**
  String rstopToast(String title);

  /// No description provided for @rstopNotice.
  ///
  /// In en, this message translates to:
  /// **'This task will repeat. It moves to the Repeating list and shows up as occurrences. Its notes, subtasks and tags stay on the task.'**
  String get rstopNotice;

  /// No description provided for @rstopOpenTask.
  ///
  /// In en, this message translates to:
  /// **'Open task'**
  String get rstopOpenTask;

  /// No description provided for @inboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get inboxTitle;

  /// No description provided for @inboxCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item} other{{count} items}}'**
  String inboxCount(int count);

  /// No description provided for @inboxSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search inbox'**
  String get inboxSearchHint;

  /// No description provided for @inboxSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search the inbox'**
  String get inboxSearchLabel;

  /// No description provided for @inboxSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get inboxSearchClear;

  /// No description provided for @inboxSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Order by capture time'**
  String get inboxSortLabel;

  /// No description provided for @inboxSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get inboxSortNewest;

  /// No description provided for @inboxSortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get inboxSortOldest;

  /// No description provided for @inboxAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add to the inbox'**
  String get inboxAddHint;

  /// No description provided for @inboxZeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Inbox zero'**
  String get inboxZeroTitle;

  /// No description provided for @inboxZero.
  ///
  /// In en, this message translates to:
  /// **'Everything you captured has a home. Nothing is waiting to be sorted.'**
  String get inboxZero;

  /// No description provided for @inboxFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing captured yet'**
  String get inboxFirstTitle;

  /// No description provided for @inboxFirst.
  ///
  /// In en, this message translates to:
  /// **'Anything you add without a date or a project lands here, so you can sort it out later.'**
  String get inboxFirst;

  /// No description provided for @inboxFirstAction.
  ///
  /// In en, this message translates to:
  /// **'Capture a task'**
  String get inboxFirstAction;

  /// No description provided for @inboxNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get inboxNoResultsTitle;

  /// No description provided for @inboxNoResults.
  ///
  /// In en, this message translates to:
  /// **'No task in the inbox matches that search.'**
  String get inboxNoResults;

  /// No description provided for @inboxNoResultsTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} task is hidden by the search.} other{{count} tasks are hidden by the search.}}'**
  String inboxNoResultsTotal(int count);

  /// No description provided for @inboxTriageTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort this task'**
  String get inboxTriageTitle;

  /// No description provided for @inboxTriageIdle.
  ///
  /// In en, this message translates to:
  /// **'Choose a task to sort it.'**
  String get inboxTriageIdle;

  /// Time of day the task was captured, for example 10:24 AM.
  ///
  /// In en, this message translates to:
  /// **'Captured today at {time}'**
  String inboxCapturedToday(DateTime time);

  /// Date the task was captured, for example Nov 1, 2026.
  ///
  /// In en, this message translates to:
  /// **'Captured {date}'**
  String inboxCapturedOn(DateTime date);

  /// No description provided for @inboxFieldProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get inboxFieldProject;

  /// No description provided for @inboxFieldDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get inboxFieldDue;

  /// No description provided for @inboxFieldPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get inboxFieldPriority;

  /// No description provided for @inboxFieldTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get inboxFieldTags;

  /// No description provided for @inboxAssignProject.
  ///
  /// In en, this message translates to:
  /// **'Assign project'**
  String get inboxAssignProject;

  /// No description provided for @inboxDueToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get inboxDueToday;

  /// No description provided for @inboxDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get inboxDueTomorrow;

  /// No description provided for @inboxDuePick.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get inboxDuePick;

  /// No description provided for @inboxDueClear.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get inboxDueClear;

  /// No description provided for @inboxTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get inboxTag;

  /// No description provided for @inboxSomeday.
  ///
  /// In en, this message translates to:
  /// **'Move to Someday'**
  String get inboxSomeday;

  /// No description provided for @inboxComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get inboxComplete;

  /// No description provided for @inboxOpen.
  ///
  /// In en, this message translates to:
  /// **'Open details'**
  String get inboxOpen;

  /// No description provided for @inboxDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get inboxDelete;

  /// No description provided for @inboxKeysHint.
  ///
  /// In en, this message translates to:
  /// **'Keys: T today, M tomorrow, D pick a date, P project, 1 to 5 priority, S Someday, C complete, J and K move.'**
  String get inboxKeysHint;

  /// No description provided for @taskdetailBreadcrumb.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get taskdetailBreadcrumb;

  /// No description provided for @taskdetailBreadcrumbIn.
  ///
  /// In en, this message translates to:
  /// **'Tasks / {project}'**
  String taskdetailBreadcrumbIn(String project);

  /// No description provided for @taskdetailBack.
  ///
  /// In en, this message translates to:
  /// **'Back to tasks'**
  String get taskdetailBack;

  /// No description provided for @taskdetailClose.
  ///
  /// In en, this message translates to:
  /// **'Close task'**
  String get taskdetailClose;

  /// No description provided for @taskdetailEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get taskdetailEdit;

  /// No description provided for @taskdetailMore.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get taskdetailMore;

  /// No description provided for @taskdetailDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate task'**
  String get taskdetailDuplicate;

  /// No description provided for @taskdetailDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get taskdetailDelete;

  /// No description provided for @taskdetailTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Task title'**
  String get taskdetailTitleHint;

  /// No description provided for @taskdetailFlags.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get taskdetailFlags;

  /// No description provided for @taskdetailDueAt.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String taskdetailDueAt(String date, String time);

  /// No description provided for @taskdetailNoReminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders. Use Edit to add one.'**
  String get taskdetailNoReminders;

  /// No description provided for @taskdetailReminderAt.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String taskdetailReminderAt(String date, String time);

  /// No description provided for @taskdetailTagRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove tag {name}'**
  String taskdetailTagRemove(String name);

  /// No description provided for @taskdetailSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'That change could not be saved. It was put back.'**
  String get taskdetailSaveFailed;

  /// No description provided for @taskdetailNotesSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get taskdetailNotesSaved;

  /// No description provided for @taskdetailNotesUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get taskdetailNotesUnsaved;

  /// No description provided for @taskdetailNotesSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get taskdetailNotesSaving;

  /// No description provided for @taskdetailNotesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the notes'**
  String get taskdetailNotesFailed;

  /// No description provided for @taskdetailChangedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'This task was changed elsewhere. You are seeing the latest version.'**
  String get taskdetailChangedElsewhere;

  /// No description provided for @taskdetailConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'This task changed while you were editing'**
  String get taskdetailConflictTitle;

  /// No description provided for @taskdetailConflictMessage.
  ///
  /// In en, this message translates to:
  /// **'Your unsaved text has not been saved over the new version. Keep your edits to save them on top of it, or load the latest version and drop them.'**
  String get taskdetailConflictMessage;

  /// No description provided for @taskdetailConflictKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep my edits'**
  String get taskdetailConflictKeep;

  /// No description provided for @taskdetailConflictLatest.
  ///
  /// In en, this message translates to:
  /// **'Load latest'**
  String get taskdetailConflictLatest;

  /// No description provided for @taskdetailUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your notes could not be saved'**
  String get taskdetailUnsavedTitle;

  /// No description provided for @taskdetailUnsavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Discard the unsaved text, or keep editing and try again.'**
  String get taskdetailUnsavedMessage;

  /// No description provided for @taskdetailActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get taskdetailActivity;

  /// No description provided for @taskdetailCreated.
  ///
  /// In en, this message translates to:
  /// **'Created {when}'**
  String taskdetailCreated(String when);

  /// No description provided for @taskdetailEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited {when}'**
  String taskdetailEdited(String when);

  /// No description provided for @taskdetailCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed {when}'**
  String taskdetailCompleted(String when);

  /// No description provided for @taskdetailSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get taskdetailSubtasks;

  /// No description provided for @taskdetailSubtaskProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String taskdetailSubtaskProgress(int done, int total);

  /// No description provided for @taskdetailSubtasksError.
  ///
  /// In en, this message translates to:
  /// **'Subtasks could not be loaded.'**
  String get taskdetailSubtasksError;

  /// No description provided for @taskdetailSubtaskHint.
  ///
  /// In en, this message translates to:
  /// **'Add a subtask'**
  String get taskdetailSubtaskHint;

  /// No description provided for @taskdetailSubtaskAddLabel.
  ///
  /// In en, this message translates to:
  /// **'New subtask title'**
  String get taskdetailSubtaskAddLabel;

  /// No description provided for @taskdetailSubtaskAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get taskdetailSubtaskAdd;

  /// No description provided for @taskdetailSubtaskTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtask title'**
  String get taskdetailSubtaskTitleLabel;

  /// No description provided for @taskdetailSubtaskComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete {title}'**
  String taskdetailSubtaskComplete(String title);

  /// No description provided for @taskdetailSubtaskReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen {title}'**
  String taskdetailSubtaskReopen(String title);

  /// No description provided for @taskdetailSubtaskMore.
  ///
  /// In en, this message translates to:
  /// **'Actions for {title}'**
  String taskdetailSubtaskMore(String title);

  /// No description provided for @taskdetailSubtaskMenu.
  ///
  /// In en, this message translates to:
  /// **'Subtask actions'**
  String get taskdetailSubtaskMenu;

  /// No description provided for @taskdetailSubtaskUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get taskdetailSubtaskUp;

  /// No description provided for @taskdetailSubtaskDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get taskdetailSubtaskDown;

  /// No description provided for @taskdetailSubtaskMoveEdge.
  ///
  /// In en, this message translates to:
  /// **'It is already at the end of the list.'**
  String get taskdetailSubtaskMoveEdge;

  /// No description provided for @taskdetailSubtaskDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete subtask'**
  String get taskdetailSubtaskDelete;

  /// No description provided for @taskdetailSubtaskFailed.
  ///
  /// In en, this message translates to:
  /// **'The subtask change could not be saved.'**
  String get taskdetailSubtaskFailed;

  /// No description provided for @taskdetailResize.
  ///
  /// In en, this message translates to:
  /// **'Resize task panel'**
  String get taskdetailResize;

  /// No description provided for @taskdetailDraftToast.
  ///
  /// In en, this message translates to:
  /// **'Notes not saved, tap to restore'**
  String get taskdetailDraftToast;

  /// No description provided for @taskdetailDraftConflictToast.
  ///
  /// In en, this message translates to:
  /// **'The task changed elsewhere, so your text was not saved. Tap to restore.'**
  String get taskdetailDraftConflictToast;

  /// No description provided for @taskdetailDraftDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'The task was deleted, so your text could not be saved.'**
  String get taskdetailDraftDeletedToast;

  /// No description provided for @taskdetailDraftRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get taskdetailDraftRestore;

  /// No description provided for @taskdetailDraftDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get taskdetailDraftDiscard;

  /// No description provided for @taskdetailDraftCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get taskdetailDraftCopy;

  /// No description provided for @taskdetailDraftCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get taskdetailDraftCopied;

  /// No description provided for @taskdetailDraftBanner.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved text from earlier.'**
  String get taskdetailDraftBanner;

  /// No description provided for @taskdetailDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'This task was deleted'**
  String get taskdetailDeletedTitle;

  /// No description provided for @taskdetailDeletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your text could not be saved because the task was deleted elsewhere. Copy it to keep it.'**
  String get taskdetailDeletedMessage;

  /// No description provided for @notifsBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Settings'**
  String get notifsBack;

  /// No description provided for @notifsRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get notifsRemindersTitle;

  /// No description provided for @notifsRemindersIntro.
  ///
  /// In en, this message translates to:
  /// **'Everything scheduled to notify you, in your local time.'**
  String get notifsRemindersIntro;

  /// No description provided for @notifsSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notifsSettingsTitle;

  /// No description provided for @notifsSettingsIntro.
  ///
  /// In en, this message translates to:
  /// **'Reminders are scheduled on this device. They arrive even when TaskFlow is closed.'**
  String get notifsSettingsIntro;

  /// No description provided for @notifsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifsSectionTitle;

  /// No description provided for @notifsRowSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notifsRowSettingsTitle;

  /// No description provided for @notifsRowSettingsBody.
  ///
  /// In en, this message translates to:
  /// **'Permission, quiet hours and the default reminder time'**
  String get notifsRowSettingsBody;

  /// No description provided for @notifsRowRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get notifsRowRemindersTitle;

  /// No description provided for @notifsRowRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'Everything scheduled to notify you'**
  String get notifsRowRemindersBody;

  /// No description provided for @notifsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading reminders'**
  String get notifsLoading;

  /// No description provided for @notifsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Reminders could not be loaded.'**
  String get notifsLoadError;

  /// No description provided for @notifsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No reminders scheduled'**
  String get notifsEmptyTitle;

  /// No description provided for @notifsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add a reminder to a task and it shows up here.'**
  String get notifsEmptyBody;

  /// No description provided for @notifsSourceTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get notifsSourceTask;

  /// No description provided for @notifsRepeatOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get notifsRepeatOnce;

  /// No description provided for @notifsRepeatRepeating.
  ///
  /// In en, this message translates to:
  /// **'Repeating task'**
  String get notifsRepeatRepeating;

  /// No description provided for @notifsRepeatSnoozed.
  ///
  /// In en, this message translates to:
  /// **'Snoozed'**
  String get notifsRepeatSnoozed;

  /// When a reminder fires: date such as Sun, Nov 1, 2026, then the time such as 09:30.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String notifsFireAt(DateTime date, String time);

  /// No description provided for @notifsStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get notifsStatusScheduled;

  /// No description provided for @notifsStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Not registered'**
  String get notifsStatusFailed;

  /// No description provided for @notifsErrPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are not allowed, so the system was not given this reminder.'**
  String get notifsErrPermissionDenied;

  /// No description provided for @notifsErrPastTime.
  ///
  /// In en, this message translates to:
  /// **'The time had already passed.'**
  String get notifsErrPastTime;

  /// No description provided for @notifsErrInvalidId.
  ///
  /// In en, this message translates to:
  /// **'The system refused this reminder\'s id.'**
  String get notifsErrInvalidId;

  /// No description provided for @notifsErrIdCollision.
  ///
  /// In en, this message translates to:
  /// **'Another reminder uses the same system id.'**
  String get notifsErrIdCollision;

  /// No description provided for @notifsErrPlatform.
  ///
  /// In en, this message translates to:
  /// **'The system did not accept this reminder.'**
  String get notifsErrPlatform;

  /// No description provided for @notifsErrCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'The system could not cancel this reminder.'**
  String get notifsErrCancelFailed;

  /// No description provided for @notifsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get notifsRetry;

  /// No description provided for @notifsChangeTime.
  ///
  /// In en, this message translates to:
  /// **'Change time'**
  String get notifsChangeTime;

  /// No description provided for @notifsCancelReminder.
  ///
  /// In en, this message translates to:
  /// **'Cancel reminder'**
  String get notifsCancelReminder;

  /// No description provided for @notifsCancelAll.
  ///
  /// In en, this message translates to:
  /// **'Cancel all'**
  String get notifsCancelAll;

  /// No description provided for @notifsTest.
  ///
  /// In en, this message translates to:
  /// **'Send a test notification'**
  String get notifsTest;

  /// No description provided for @notifsTestTitle.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow test'**
  String get notifsTestTitle;

  /// No description provided for @notifsTestBody.
  ///
  /// In en, this message translates to:
  /// **'If you can read this, reminders reach you.'**
  String get notifsTestBody;

  /// No description provided for @notifsTestSent.
  ///
  /// In en, this message translates to:
  /// **'A test notification arrives in a few seconds.'**
  String get notifsTestSent;

  /// No description provided for @notifsTestFailed.
  ///
  /// In en, this message translates to:
  /// **'The test notification could not be scheduled. See the problems above.'**
  String get notifsTestFailed;

  /// No description provided for @notifsCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this reminder?'**
  String get notifsCancelTitle;

  /// No description provided for @notifsCancelMessage.
  ///
  /// In en, this message translates to:
  /// **'{title} will not remind you at this time. The task stays.'**
  String notifsCancelMessage(String title);

  /// No description provided for @notifsCancelMessageRepeating.
  ///
  /// In en, this message translates to:
  /// **'Only this day\'s reminder is cancelled. Other days of {title} still remind you.'**
  String notifsCancelMessageRepeating(String title);

  /// No description provided for @notifsCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel reminder'**
  String get notifsCancelConfirm;

  /// No description provided for @notifsKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get notifsKeep;

  /// No description provided for @notifsCancelAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel all reminders?'**
  String get notifsCancelAllTitle;

  /// No description provided for @notifsCancelAllMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{This cancels the 1 reminder listed here.} other{This cancels the {count} reminders listed here.}} Your tasks stay.'**
  String notifsCancelAllMessage(int count);

  /// No description provided for @notifsCancelAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel all'**
  String get notifsCancelAllConfirm;

  /// No description provided for @notifsCancelledToast.
  ///
  /// In en, this message translates to:
  /// **'Reminder cancelled.'**
  String get notifsCancelledToast;

  /// No description provided for @notifsCancelledAllToast.
  ///
  /// In en, this message translates to:
  /// **'All reminders cancelled.'**
  String get notifsCancelledAllToast;

  /// No description provided for @notifsPermDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off'**
  String get notifsPermDeniedTitle;

  /// No description provided for @notifsPermDeniedAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android is blocking TaskFlow\'s notifications, so reminders cannot appear. Allow them to get reminders again.'**
  String get notifsPermDeniedAndroid;

  /// No description provided for @notifsPermDeniedWindows.
  ///
  /// In en, this message translates to:
  /// **'Windows notifications are turned off for TaskFlow, so reminders cannot appear. Turn them on in Windows settings.'**
  String get notifsPermDeniedWindows;

  /// No description provided for @notifsAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get notifsAllow;

  /// No description provided for @notifsOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get notifsOpenSettings;

  /// No description provided for @notifsRationaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow reminders to notify you?'**
  String get notifsRationaleTitle;

  /// No description provided for @notifsRationaleBody.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow asks your system for permission so a reminder can appear when its time comes, even when the app is closed. Nothing leaves your device.'**
  String get notifsRationaleBody;

  /// No description provided for @notifsRationaleContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get notifsRationaleContinue;

  /// No description provided for @notifsRationaleCancel.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notifsRationaleCancel;

  /// No description provided for @notifsExactTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders may arrive a few minutes late'**
  String get notifsExactTitle;

  /// No description provided for @notifsExactBody.
  ///
  /// In en, this message translates to:
  /// **'Android has not allowed exact alarms for TaskFlow. Reminders still fire, but not on the exact minute.'**
  String get notifsExactBody;

  /// No description provided for @notifsExactAction.
  ///
  /// In en, this message translates to:
  /// **'Allow exact alarms'**
  String get notifsExactAction;

  /// No description provided for @notifsFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 reminder could not be set} other{{count} reminders could not be set}}'**
  String notifsFailedTitle(int count);

  /// No description provided for @notifsFailedBody.
  ///
  /// In en, this message translates to:
  /// **'The system did not accept them. Each one below says why.'**
  String get notifsFailedBody;

  /// No description provided for @notifsBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Some phones stop reminders to save battery'**
  String get notifsBatteryTitle;

  /// No description provided for @notifsBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'If reminders arrive late or not at all, exclude TaskFlow from battery optimisation.'**
  String get notifsBatteryBody;

  /// No description provided for @notifsBatteryAction.
  ///
  /// In en, this message translates to:
  /// **'Open battery settings'**
  String get notifsBatteryAction;

  /// No description provided for @notifsFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus assist can hold reminders back'**
  String get notifsFocusTitle;

  /// No description provided for @notifsFocusBody.
  ///
  /// In en, this message translates to:
  /// **'While Focus or Do Not Disturb is on, Windows may keep notifications out of sight. They wait in the notification centre.'**
  String get notifsFocusBody;

  /// No description provided for @notifsFocusAction.
  ///
  /// In en, this message translates to:
  /// **'Open notification settings'**
  String get notifsFocusAction;

  /// No description provided for @notifsManualAndroid.
  ///
  /// In en, this message translates to:
  /// **'Open Android Settings, then Apps, TaskFlow, Notifications.'**
  String get notifsManualAndroid;

  /// No description provided for @notifsManualAndroidBattery.
  ///
  /// In en, this message translates to:
  /// **'Open Android Settings, then Battery, and set TaskFlow to Unrestricted.'**
  String get notifsManualAndroidBattery;

  /// No description provided for @notifsManualWindows.
  ///
  /// In en, this message translates to:
  /// **'Open Windows Settings, then System, Notifications, and turn on TaskFlow.'**
  String get notifsManualWindows;

  /// No description provided for @notifsPermissionHeading.
  ///
  /// In en, this message translates to:
  /// **'Permission'**
  String get notifsPermissionHeading;

  /// No description provided for @notifsPermAllowed.
  ///
  /// In en, this message translates to:
  /// **'Notifications are allowed.'**
  String get notifsPermAllowed;

  /// No description provided for @notifsPermBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked.'**
  String get notifsPermBlocked;

  /// No description provided for @notifsTypesHeading.
  ///
  /// In en, this message translates to:
  /// **'What to notify about'**
  String get notifsTypesHeading;

  /// No description provided for @notifsTypeTask.
  ///
  /// In en, this message translates to:
  /// **'Task reminders'**
  String get notifsTypeTask;

  /// No description provided for @notifsTypeHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit reminders'**
  String get notifsTypeHabit;

  /// No description provided for @notifsTypeStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak at risk'**
  String get notifsTypeStreak;

  /// No description provided for @notifsTypeTrigger.
  ///
  /// In en, this message translates to:
  /// **'Scheduled triggers'**
  String get notifsTypeTrigger;

  /// No description provided for @notifsTypeCelebration.
  ///
  /// In en, this message translates to:
  /// **'Celebration sounds'**
  String get notifsTypeCelebration;

  /// No description provided for @notifsArrivesHabits.
  ///
  /// In en, this message translates to:
  /// **'Arrives with Habits.'**
  String get notifsArrivesHabits;

  /// No description provided for @notifsArrivesAutomations.
  ///
  /// In en, this message translates to:
  /// **'Arrives with Automations.'**
  String get notifsArrivesAutomations;

  /// No description provided for @notifsArrivesProgression.
  ///
  /// In en, this message translates to:
  /// **'Arrives with Progression.'**
  String get notifsArrivesProgression;

  /// No description provided for @notifsQuietHeading.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get notifsQuietHeading;

  /// No description provided for @notifsQuietToggle.
  ///
  /// In en, this message translates to:
  /// **'Hold reminders during quiet hours'**
  String get notifsQuietToggle;

  /// No description provided for @notifsQuietHelp.
  ///
  /// In en, this message translates to:
  /// **'A reminder that falls inside quiet hours arrives when they end.'**
  String get notifsQuietHelp;

  /// No description provided for @notifsQuietFrom.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours start'**
  String get notifsQuietFrom;

  /// No description provided for @notifsQuietTo.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours end'**
  String get notifsQuietTo;

  /// No description provided for @notifsQuietSame.
  ///
  /// In en, this message translates to:
  /// **'Start and end must be different times.'**
  String get notifsQuietSame;

  /// No description provided for @notifsDefaultHeading.
  ///
  /// In en, this message translates to:
  /// **'Default reminder'**
  String get notifsDefaultHeading;

  /// No description provided for @notifsDefaultHelp.
  ///
  /// In en, this message translates to:
  /// **'Used when you add a reminder to a task that has a due date.'**
  String get notifsDefaultHelp;

  /// No description provided for @notifsDefaultLabel.
  ///
  /// In en, this message translates to:
  /// **'Default reminder time'**
  String get notifsDefaultLabel;

  /// No description provided for @notifsDefaultAtDue.
  ///
  /// In en, this message translates to:
  /// **'At due time'**
  String get notifsDefaultAtDue;

  /// No description provided for @notifsSeeReminders.
  ///
  /// In en, this message translates to:
  /// **'See scheduled reminders'**
  String get notifsSeeReminders;

  /// No description provided for @notifsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Change reminder time'**
  String get notifsEditTitle;

  /// No description provided for @notifsEditSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get notifsEditSave;

  /// No description provided for @notifsEditCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get notifsEditCancel;

  /// No description provided for @notifsEditRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove reminder'**
  String get notifsEditRemove;

  /// No description provided for @notifsEditIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Pick a date and a time.'**
  String get notifsEditIncomplete;

  /// No description provided for @notifsEditSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Reminder time changed.'**
  String get notifsEditSavedToast;

  /// No description provided for @notifsEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Go to Tasks'**
  String get notifsEmptyAction;

  /// No description provided for @paletteTitle.
  ///
  /// In en, this message translates to:
  /// **'Search and commands'**
  String get paletteTitle;

  /// No description provided for @paletteScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get paletteScreenTitle;

  /// No description provided for @paletteBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get paletteBack;

  /// No description provided for @paletteInputHint.
  ///
  /// In en, this message translates to:
  /// **'Search or type a command'**
  String get paletteInputHint;

  /// No description provided for @paletteInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Search tasks, projects and commands'**
  String get paletteInputLabel;

  /// No description provided for @paletteClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get paletteClear;

  /// No description provided for @paletteFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter results by type'**
  String get paletteFilterLabel;

  /// No description provided for @paletteFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get paletteFilterAll;

  /// No description provided for @paletteKindTask.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get paletteKindTask;

  /// No description provided for @paletteKindProject.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get paletteKindProject;

  /// No description provided for @paletteKindArea.
  ///
  /// In en, this message translates to:
  /// **'Areas'**
  String get paletteKindArea;

  /// No description provided for @paletteKindTag.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get paletteKindTag;

  /// No description provided for @paletteKindSetting.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get paletteKindSetting;

  /// No description provided for @paletteKindCommand.
  ///
  /// In en, this message translates to:
  /// **'Commands'**
  String get paletteKindCommand;

  /// No description provided for @paletteSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested commands'**
  String get paletteSuggested;

  /// No description provided for @paletteRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get paletteRecentSearches;

  /// No description provided for @paletteRecentItems.
  ///
  /// In en, this message translates to:
  /// **'Recent items'**
  String get paletteRecentItems;

  /// No description provided for @paletteClearRecents.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get paletteClearRecents;

  /// No description provided for @paletteSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching'**
  String get paletteSearching;

  /// No description provided for @paletteGroupFailed.
  ///
  /// In en, this message translates to:
  /// **'{group} could not be searched. The other results are still here.'**
  String paletteGroupFailed(String group);

  /// No description provided for @paletteNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches \"{query}\".'**
  String paletteNoResults(String query);

  /// No description provided for @paletteNoResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Try fewer or shorter words, or set the filter to All.'**
  String get paletteNoResultsHint;

  /// No description provided for @paletteCreateTask.
  ///
  /// In en, this message translates to:
  /// **'Create task \"{query}\"'**
  String paletteCreateTask(String query);

  /// No description provided for @paletteShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show more results'**
  String get paletteShowAll;

  /// No description provided for @paletteTip.
  ///
  /// In en, this message translates to:
  /// **'Use the up and down arrow keys to move, Enter to select, Tab to filter, Esc to close.'**
  String get paletteTip;

  /// No description provided for @paletteActionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get paletteActionOpen;

  /// No description provided for @paletteActionComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get paletteActionComplete;

  /// No description provided for @paletteCompleted.
  ///
  /// In en, this message translates to:
  /// **'{title} completed.'**
  String paletteCompleted(String title);

  /// No description provided for @paletteCompleteFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be completed.'**
  String get paletteCompleteFailed;

  /// No description provided for @paletteTaskAdded.
  ///
  /// In en, this message translates to:
  /// **'Added \"{title}\" to your Inbox.'**
  String paletteTaskAdded(String title);

  /// No description provided for @paletteTitleTooLong.
  ///
  /// In en, this message translates to:
  /// **'That title is too long for a task. Shorten it and try again.'**
  String get paletteTitleTooLong;

  /// No description provided for @paletteTaskDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get paletteTaskDone;

  /// No description provided for @paletteDueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String paletteDueOn(String date);

  /// No description provided for @paletteCmdCreateTask.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get paletteCmdCreateTask;

  /// No description provided for @paletteCmdCreateTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Add a task to your Inbox'**
  String get paletteCmdCreateTaskHint;

  /// No description provided for @paletteCmdGoToday.
  ///
  /// In en, this message translates to:
  /// **'Go to Today'**
  String get paletteCmdGoToday;

  /// No description provided for @paletteCmdGoInbox.
  ///
  /// In en, this message translates to:
  /// **'Go to Inbox'**
  String get paletteCmdGoInbox;

  /// No description provided for @paletteCmdGoTasks.
  ///
  /// In en, this message translates to:
  /// **'Go to Tasks'**
  String get paletteCmdGoTasks;

  /// No description provided for @paletteCmdGoCalendar.
  ///
  /// In en, this message translates to:
  /// **'Go to Calendar'**
  String get paletteCmdGoCalendar;

  /// No description provided for @paletteCmdGoProjects.
  ///
  /// In en, this message translates to:
  /// **'Go to Projects'**
  String get paletteCmdGoProjects;

  /// No description provided for @paletteCmdGoSettings.
  ///
  /// In en, this message translates to:
  /// **'Go to Settings'**
  String get paletteCmdGoSettings;

  /// No description provided for @paletteCmdNavigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get paletteCmdNavigation;

  /// No description provided for @paletteCmdToggleTheme.
  ///
  /// In en, this message translates to:
  /// **'Switch theme'**
  String get paletteCmdToggleTheme;

  /// No description provided for @paletteCmdToggleThemeHint.
  ///
  /// In en, this message translates to:
  /// **'Between light and dark'**
  String get paletteCmdToggleThemeHint;

  /// No description provided for @paletteCmdExport.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get paletteCmdExport;

  /// No description provided for @paletteCmdExportHint.
  ///
  /// In en, this message translates to:
  /// **'Back up or export your data'**
  String get paletteCmdExportHint;

  /// No description provided for @paletteSettingBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Back up, restore and import'**
  String get paletteSettingBackupHint;

  /// No description provided for @paletteKindNote.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get paletteKindNote;

  /// No description provided for @paletteCmdGoNotes.
  ///
  /// In en, this message translates to:
  /// **'Go to Notes'**
  String get paletteCmdGoNotes;

  /// No description provided for @paletteCmdGoReading.
  ///
  /// In en, this message translates to:
  /// **'Open the reading list'**
  String get paletteCmdGoReading;

  /// No description provided for @paletteCmdGoRoadmap.
  ///
  /// In en, this message translates to:
  /// **'Open the roadmap'**
  String get paletteCmdGoRoadmap;

  /// No description provided for @paletteCmdGoDependencies.
  ///
  /// In en, this message translates to:
  /// **'Open the dependency graph'**
  String get paletteCmdGoDependencies;

  /// No description provided for @paletteCmdGoWhiteboard.
  ///
  /// In en, this message translates to:
  /// **'Open the whiteboard'**
  String get paletteCmdGoWhiteboard;

  /// No description provided for @paletteCmdGoKnowledgeGraph.
  ///
  /// In en, this message translates to:
  /// **'Open the knowledge graph'**
  String get paletteCmdGoKnowledgeGraph;

  /// No description provided for @paletteCmdGoTemplates.
  ///
  /// In en, this message translates to:
  /// **'Open templates'**
  String get paletteCmdGoTemplates;

  /// No description provided for @syncSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncSectionTitle;

  /// No description provided for @syncRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync between devices'**
  String get syncRowTitle;

  /// No description provided for @syncRowBodyOff.
  ///
  /// In en, this message translates to:
  /// **'Keep your tasks the same on your PC and your phone'**
  String get syncRowBodyOff;

  /// No description provided for @syncRowBodyOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get syncRowBodyOn;

  /// No description provided for @syncBack.
  ///
  /// In en, this message translates to:
  /// **'Back to settings'**
  String get syncBack;

  /// No description provided for @syncTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncTitle;

  /// No description provided for @syncLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The sync settings could not be loaded.'**
  String get syncLoadFailed;

  /// No description provided for @syncSetupIntro.
  ///
  /// In en, this message translates to:
  /// **'Sync keeps your tasks the same on all your devices, without any account or server. Your data goes only between your own devices and is encrypted with a pairing code that only you hold.'**
  String get syncSetupIntro;

  /// No description provided for @syncSetupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name of this device'**
  String get syncSetupNameLabel;

  /// No description provided for @syncSetupNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example Desk PC'**
  String get syncSetupNameHint;

  /// No description provided for @syncSetupHowTitle.
  ///
  /// In en, this message translates to:
  /// **'How should your devices connect?'**
  String get syncSetupHowTitle;

  /// No description provided for @syncSetupLanTitle.
  ///
  /// In en, this message translates to:
  /// **'Same Wi-Fi'**
  String get syncSetupLanTitle;

  /// No description provided for @syncSetupLanBody.
  ///
  /// In en, this message translates to:
  /// **'Devices on the same network find each other. Both need to be open in TaskFlow to sync.'**
  String get syncSetupLanBody;

  /// No description provided for @syncSetupFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared folder'**
  String get syncSetupFolderTitle;

  /// No description provided for @syncSetupFolderBody.
  ///
  /// In en, this message translates to:
  /// **'Use a folder that another tool keeps identical on your PCs, such as Syncthing or OneDrive.'**
  String get syncSetupFolderBody;

  /// No description provided for @syncSetupFolderAndroid.
  ///
  /// In en, this message translates to:
  /// **'Not available on Android. Use Same Wi-Fi on your phone.'**
  String get syncSetupFolderAndroid;

  /// No description provided for @syncSetupFolderPick.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get syncSetupFolderPick;

  /// No description provided for @syncSetupFolderDialog.
  ///
  /// In en, this message translates to:
  /// **'Choose the shared sync folder'**
  String get syncSetupFolderDialog;

  /// No description provided for @syncSetupFolderNone.
  ///
  /// In en, this message translates to:
  /// **'No folder chosen yet.'**
  String get syncSetupFolderNone;

  /// No description provided for @syncSetupFolderPicked.
  ///
  /// In en, this message translates to:
  /// **'Folder: {path}'**
  String syncSetupFolderPicked(String path);

  /// No description provided for @syncSetupCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Pairing code'**
  String get syncSetupCodeTitle;

  /// No description provided for @syncSetupNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new group'**
  String get syncSetupNewTitle;

  /// No description provided for @syncSetupNewBody.
  ///
  /// In en, this message translates to:
  /// **'This is the first device. It makes a code that you enter on the others.'**
  String get syncSetupNewBody;

  /// No description provided for @syncSetupJoinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join with a code'**
  String get syncSetupJoinTitle;

  /// No description provided for @syncSetupJoinBody.
  ///
  /// In en, this message translates to:
  /// **'Another device already shows a code. Enter it here.'**
  String get syncSetupJoinBody;

  /// No description provided for @syncSetupWarnCode.
  ///
  /// In en, this message translates to:
  /// **'Keep this code private. Anyone who has it can read your synced data. You can show it again later in Sync.'**
  String get syncSetupWarnCode;

  /// No description provided for @syncSetupCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code from your other device'**
  String get syncSetupCodeLabel;

  /// No description provided for @syncSetupCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Letters and digits, for example 0G4W2-...'**
  String get syncSetupCodeHint;

  /// No description provided for @syncSetupNeedFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder first.'**
  String get syncSetupNeedFolder;

  /// No description provided for @syncSetupNeedCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from your other device first.'**
  String get syncSetupNeedCode;

  /// No description provided for @syncSetupGo.
  ///
  /// In en, this message translates to:
  /// **'Turn on sync'**
  String get syncSetupGo;

  /// No description provided for @syncCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is not valid. It has 26 letters and digits; dashes and spaces do not matter.'**
  String get syncCodeInvalid;

  /// No description provided for @syncCodeCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get syncCodeCopy;

  /// No description provided for @syncCodePaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get syncCodePaste;

  /// No description provided for @syncCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied.'**
  String get syncCodeCopied;

  /// No description provided for @syncStatusIdle.
  ///
  /// In en, this message translates to:
  /// **'Ready to sync.'**
  String get syncStatusIdle;

  /// No description provided for @syncStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncStatusRunning;

  /// No description provided for @syncStatusUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date.'**
  String get syncStatusUpToDate;

  /// No description provided for @syncStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Synced, but some devices did not answer'**
  String get syncStatusPartial;

  /// No description provided for @syncStatusPartialBody.
  ///
  /// In en, this message translates to:
  /// **'Not answering: {devices}. They will be tried again.'**
  String syncStatusPartialBody(String devices);

  /// No description provided for @syncStatusUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach your other devices'**
  String get syncStatusUnreachable;

  /// No description provided for @syncStatusUnreachableLan.
  ///
  /// In en, this message translates to:
  /// **'Make sure the other devices are on, open in TaskFlow, and on the same Wi-Fi network. Nothing is lost; changes wait until they can be sent.'**
  String get syncStatusUnreachableLan;

  /// No description provided for @syncStatusUnreachableFolder.
  ///
  /// In en, this message translates to:
  /// **'Make sure the folder is available and the tool that syncs it is running. Nothing is lost; changes wait until they can be sent.'**
  String get syncStatusUnreachableFolder;

  /// No description provided for @syncStatusUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update TaskFlow on this device to sync'**
  String get syncStatusUpdate;

  /// No description provided for @syncStatusUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'Another device runs a newer version. Nothing is lost; this device waits until it is updated.'**
  String get syncStatusUpdateBody;

  /// No description provided for @syncStatusCatchingUp.
  ///
  /// In en, this message translates to:
  /// **'Catching up with your other devices'**
  String get syncStatusCatchingUp;

  /// No description provided for @syncStatusCatchingUpBody.
  ///
  /// In en, this message translates to:
  /// **'This device was away for a long time. It is reading a fresh copy before it sends anything, so old deleted items cannot come back.'**
  String get syncStatusCatchingUpBody;

  /// No description provided for @syncStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync did not work'**
  String get syncStatusFailed;

  /// No description provided for @syncStatusFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Try Sync now again. If it keeps failing, copy the comparison data below and report it.'**
  String get syncStatusFailedBody;

  /// No description provided for @syncNeverSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet.'**
  String get syncNeverSynced;

  /// Date such as Nov 2 and time such as 9:41 AM, both of the same moment.
  ///
  /// In en, this message translates to:
  /// **'Last synced {date} at {time}.'**
  String syncLastSync(DateTime date, DateTime time);

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncNowRunning.
  ///
  /// In en, this message translates to:
  /// **'Sync is already running.'**
  String get syncNowRunning;

  /// No description provided for @syncClockTitle.
  ///
  /// In en, this message translates to:
  /// **'Clock problem'**
  String get syncClockTitle;

  /// No description provided for @syncClockBody.
  ///
  /// In en, this message translates to:
  /// **'Changes from a device whose clock is more than a day ahead are held back, so one wrong clock cannot disturb the others. Correct the date and time on that device, then press Sync now. Nothing is lost while it waits.'**
  String get syncClockBody;

  /// No description provided for @syncDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get syncDevicesTitle;

  /// No description provided for @syncThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get syncThisDevice;

  /// No description provided for @syncNameSave.
  ///
  /// In en, this message translates to:
  /// **'Save name'**
  String get syncNameSave;

  /// No description provided for @syncDeviceNone.
  ///
  /// In en, this message translates to:
  /// **'No other device yet. Set up sync on your other device with the same pairing code.'**
  String get syncDeviceNone;

  /// Date such as Nov 2 and time such as 9:41 AM, both of the same moment.
  ///
  /// In en, this message translates to:
  /// **'Last seen {date} at {time}'**
  String syncDeviceSeen(DateTime date, DateTime time);

  /// No description provided for @syncDeviceStale.
  ///
  /// In en, this message translates to:
  /// **'Not seen for a long time. Forget it if you no longer use it.'**
  String get syncDeviceStale;

  /// No description provided for @syncDeviceNewer.
  ///
  /// In en, this message translates to:
  /// **'Runs a newer version than this device.'**
  String get syncDeviceNewer;

  /// No description provided for @syncDeviceOlder.
  ///
  /// In en, this message translates to:
  /// **'Runs an older version. It needs an update.'**
  String get syncDeviceOlder;

  /// No description provided for @syncDeviceForget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get syncDeviceForget;

  /// No description provided for @syncForgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Forget {name}?'**
  String syncForgetTitle(String name);

  /// No description provided for @syncForgetBody.
  ///
  /// In en, this message translates to:
  /// **'Other devices stop waiting for it before they clean up old deletions. If it comes back after a long time it will first catch up from a fresh copy. Nothing on this device is deleted.'**
  String get syncForgetBody;

  /// No description provided for @syncPlatformWindows.
  ///
  /// In en, this message translates to:
  /// **'Windows PC'**
  String get syncPlatformWindows;

  /// No description provided for @syncPlatformAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android phone'**
  String get syncPlatformAndroid;

  /// No description provided for @syncPlatformOther.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get syncPlatformOther;

  /// No description provided for @syncNearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Found on this network'**
  String get syncNearbyTitle;

  /// No description provided for @syncNearbyNone.
  ///
  /// In en, this message translates to:
  /// **'No device found yet. Open TaskFlow on the other device and wait a few seconds.'**
  String get syncNearbyNone;

  /// No description provided for @syncAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a device by address'**
  String get syncAddressTitle;

  /// No description provided for @syncAddressBody.
  ///
  /// In en, this message translates to:
  /// **'Some Wi-Fi networks stop devices from finding each other. Type the address shown on the other device.'**
  String get syncAddressBody;

  /// No description provided for @syncMyAddresses.
  ///
  /// In en, this message translates to:
  /// **'This device can be reached at: {addresses}'**
  String syncMyAddresses(String addresses);

  /// No description provided for @syncAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get syncAddressLabel;

  /// No description provided for @syncAddressHint.
  ///
  /// In en, this message translates to:
  /// **'192.168.1.20:47601'**
  String get syncAddressHint;

  /// No description provided for @syncAddressAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get syncAddressAdd;

  /// No description provided for @syncAddressRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get syncAddressRemove;

  /// No description provided for @syncAddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'That is not an address like 192.168.1.20:47601.'**
  String get syncAddressInvalid;

  /// No description provided for @syncCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Pairing code'**
  String get syncCodeTitle;

  /// No description provided for @syncCodeBody.
  ///
  /// In en, this message translates to:
  /// **'Enter this code on your other devices. Anyone who has it can read your synced data.'**
  String get syncCodeBody;

  /// No description provided for @syncCodeHidden.
  ///
  /// In en, this message translates to:
  /// **'*****-*****-*****-*****-*****-*'**
  String get syncCodeHidden;

  /// No description provided for @syncCodeShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get syncCodeShow;

  /// No description provided for @syncCodeHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get syncCodeHide;

  /// No description provided for @syncHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get syncHealthTitle;

  /// No description provided for @syncHealthNothingWaiting.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting to be sent.'**
  String get syncHealthNothingWaiting;

  /// No description provided for @syncHealthWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} change waiting to be sent.} other{{count} changes waiting to be sent.}}'**
  String syncHealthWaiting(int count);

  /// No description provided for @syncHealthDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} deleted item kept for safety.} other{{count} deleted items kept for safety.}}'**
  String syncHealthDeleted(int count);

  /// No description provided for @syncHealthHeldBack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} change from another device held back.} other{{count} changes from other devices held back.}}'**
  String syncHealthHeldBack(int count);

  /// No description provided for @syncHealthReplaced.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} replaced note version kept.} other{{count} replaced note versions kept.}}'**
  String syncHealthReplaced(int count);

  /// No description provided for @syncHealthDailyNone.
  ///
  /// In en, this message translates to:
  /// **'No daily check yet.'**
  String get syncHealthDailyNone;

  /// No description provided for @syncHealthDailyMatch.
  ///
  /// In en, this message translates to:
  /// **'Last daily check: {matched} of {total} devices show the same data.'**
  String syncHealthDailyMatch(int matched, int total);

  /// No description provided for @syncHealthDailyDiffer.
  ///
  /// In en, this message translates to:
  /// **'Last daily check: {differing} of {total} devices showed different data. That can be a delay; look again after the next sync.'**
  String syncHealthDailyDiffer(int differing, int total);

  /// No description provided for @syncCompareCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy comparison data'**
  String get syncCompareCopy;

  /// No description provided for @syncCompareCopied.
  ///
  /// In en, this message translates to:
  /// **'Comparison data copied.'**
  String get syncCompareCopied;

  /// No description provided for @syncAttnTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs a look'**
  String get syncAttnTitle;

  /// No description provided for @syncAttnNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs your attention.'**
  String get syncAttnNone;

  /// No description provided for @syncAttnRejected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} file from another device could not be opened.} other{{count} files from other devices could not be opened.}}'**
  String syncAttnRejected(int count);

  /// No description provided for @syncAttnRejectedWhy.
  ///
  /// In en, this message translates to:
  /// **'Usually the pairing code differs between the devices. Check that every device uses the same code. Nothing was changed or deleted.'**
  String get syncAttnRejectedWhy;

  /// No description provided for @syncAttnIncomplete.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} file was still being copied.} other{{count} files were still being copied.}}'**
  String syncAttnIncomplete(int count);

  /// No description provided for @syncAttnIncompleteWhy.
  ///
  /// In en, this message translates to:
  /// **'The tool that syncs the folder had not finished. It is read again at the next sync.'**
  String get syncAttnIncompleteWhy;

  /// No description provided for @syncAttnHeld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} file kept for a different version.} other{{count} files kept for a different version.}}'**
  String syncAttnHeld(int count);

  /// No description provided for @syncAttnHeldWhy.
  ///
  /// In en, this message translates to:
  /// **'Another device runs a different version of TaskFlow. The changes are kept and applied once both are on the same version.'**
  String get syncAttnHeldWhy;

  /// No description provided for @syncAttnItem.
  ///
  /// In en, this message translates to:
  /// **'{kind}: {name}'**
  String syncAttnItem(String kind, String name);

  /// No description provided for @syncKindTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get syncKindTask;

  /// No description provided for @syncKindSubtask.
  ///
  /// In en, this message translates to:
  /// **'Subtask'**
  String get syncKindSubtask;

  /// No description provided for @syncKindProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get syncKindProject;

  /// No description provided for @syncKindArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get syncKindArea;

  /// No description provided for @syncKindTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get syncKindTag;

  /// No description provided for @syncKindTaskTag.
  ///
  /// In en, this message translates to:
  /// **'Tag on a task'**
  String get syncKindTaskTag;

  /// No description provided for @syncKindRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat rule'**
  String get syncKindRepeat;

  /// No description provided for @syncKindRepeatException.
  ///
  /// In en, this message translates to:
  /// **'Repeat exception'**
  String get syncKindRepeatException;

  /// No description provided for @syncKindReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get syncKindReminder;

  /// No description provided for @syncKindOther.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get syncKindOther;

  /// No description provided for @syncFieldNotes.
  ///
  /// In en, this message translates to:
  /// **'notes'**
  String get syncFieldNotes;

  /// No description provided for @syncFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'description'**
  String get syncFieldDescription;

  /// No description provided for @syncFieldOther.
  ///
  /// In en, this message translates to:
  /// **'text'**
  String get syncFieldOther;

  /// No description provided for @syncConflictBody.
  ///
  /// In en, this message translates to:
  /// **'Two devices changed the {field} at the same time. The later change is shown. This earlier version is kept here so you can copy it back:'**
  String syncConflictBody(String field);

  /// No description provided for @syncConflictEmpty.
  ///
  /// In en, this message translates to:
  /// **'(empty)'**
  String get syncConflictEmpty;

  /// No description provided for @syncParkedClock.
  ///
  /// In en, this message translates to:
  /// **'Sent by a device whose clock is more than a day ahead. Held back until its clock is corrected.'**
  String get syncParkedClock;

  /// No description provided for @syncParkedMissingParent.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the project or task it belongs to. It is applied automatically when that arrives.'**
  String get syncParkedMissingParent;

  /// No description provided for @syncParkedAwaitingSurvivor.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be merged with a duplicate. It is applied automatically.'**
  String get syncParkedAwaitingSurvivor;

  /// No description provided for @syncParkedQuarantine.
  ///
  /// In en, this message translates to:
  /// **'Sent by a device that was away for a long time. Held back so deleted items cannot come back.'**
  String get syncParkedQuarantine;

  /// No description provided for @syncParkedConstraint.
  ///
  /// In en, this message translates to:
  /// **'Could not be applied because it clashes with something on this device, for example the same name. It is kept and nothing was deleted.'**
  String get syncParkedConstraint;

  /// No description provided for @syncOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off sync'**
  String get syncOffTitle;

  /// No description provided for @syncOffBody.
  ///
  /// In en, this message translates to:
  /// **'Stops syncing on this device and forgets the pairing code. Your data stays here. Other devices keep waiting for this one for up to 83 days; use Forget on them to stop that.'**
  String get syncOffBody;

  /// No description provided for @syncOffButton.
  ///
  /// In en, this message translates to:
  /// **'Turn off sync on this device'**
  String get syncOffButton;

  /// No description provided for @syncOffConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off sync?'**
  String get syncOffConfirmTitle;

  /// No description provided for @syncOffConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This device stops syncing and forgets the pairing code. To sync again you will enter the code again.'**
  String get syncOffConfirmBody;

  /// No description provided for @syncOffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get syncOffConfirm;

  /// No description provided for @calToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calToday;

  /// No description provided for @calAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get calAddTask;

  /// No description provided for @calPreviousWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get calPreviousWeek;

  /// No description provided for @calNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get calNextWeek;

  /// No description provided for @calPreviousDays.
  ///
  /// In en, this message translates to:
  /// **'Previous three days'**
  String get calPreviousDays;

  /// No description provided for @calNextDays.
  ///
  /// In en, this message translates to:
  /// **'Next three days'**
  String get calNextDays;

  /// No description provided for @calPreviousDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get calPreviousDay;

  /// No description provided for @calNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get calNextDay;

  /// Title of the week or three-day view, for example Nov 2 to Nov 8, 2026.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String calRangeTitle(DateTime start, DateTime end);

  /// Title of the single-day view, for example Monday, November 2, 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String calDayTitle(DateTime date);

  /// No description provided for @calWeekNumber.
  ///
  /// In en, this message translates to:
  /// **'Week {week}'**
  String calWeekNumber(int week);

  /// No description provided for @calFilterTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get calFilterTasks;

  /// No description provided for @calFilterRepeating.
  ///
  /// In en, this message translates to:
  /// **'Repeating'**
  String get calFilterRepeating;

  /// No description provided for @calFilterFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus sessions'**
  String get calFilterFocus;

  /// No description provided for @calAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get calAllDay;

  /// No description provided for @calAllDayMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String calAllDayMore(int count);

  /// No description provided for @calFocusUntitled.
  ///
  /// In en, this message translates to:
  /// **'Focus session'**
  String get calFocusUntitled;

  /// A time of day, for example 9:30 AM.
  ///
  /// In en, this message translates to:
  /// **'{time}'**
  String calTime(DateTime time);

  /// A whole hour on the time axis, for example 9 AM.
  ///
  /// In en, this message translates to:
  /// **'{time}'**
  String calHour(DateTime time);

  /// The time span of a block, for example 9:00 AM to 10:30 AM.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String calTimeRange(DateTime start, DateTime end);

  /// Column heading of a day, for example Mon 2.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String calDayLabel(DateTime date);

  /// Spoken name of a day column or day cell.
  ///
  /// In en, this message translates to:
  /// **'{date}{isToday, select, yes{, today} other{}}, {count, plural, =0{nothing planned} one{1 task} other{{count} tasks}}'**
  String calDaySemantics(DateTime date, String isToday, int count);

  /// Quiet second line of a day heading: how many tasks and how much scheduled time, for example 3 tasks, 4h.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task} other{{count} tasks}}, {time}'**
  String calDayTotals(int count, String time);

  /// Spoken name of a block on the time grid.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, focus{Focus session, {title}, {range}} repeat{{title}, repeating, {range}} done{{title}, done, {range}} other{{title}, {range}}}'**
  String calBlockLabel(String kind, String title, String range);

  /// Spoken name of the whole time grid.
  ///
  /// In en, this message translates to:
  /// **'Time grid from {date}'**
  String calGridLabel(DateTime date);

  /// Name of an empty time slot in place mode, for example Place on Monday at 10:30 AM.
  ///
  /// In en, this message translates to:
  /// **'Place on {day} at {time}'**
  String calSlotLabel(DateTime day, DateTime time);

  /// No description provided for @calMoveEarlier.
  ///
  /// In en, this message translates to:
  /// **'Move 15 minutes earlier'**
  String get calMoveEarlier;

  /// No description provided for @calMoveLater.
  ///
  /// In en, this message translates to:
  /// **'Move 15 minutes later'**
  String get calMoveLater;

  /// No description provided for @calMovePreviousDay.
  ///
  /// In en, this message translates to:
  /// **'Move to the previous day'**
  String get calMovePreviousDay;

  /// No description provided for @calMoveNextDay.
  ///
  /// In en, this message translates to:
  /// **'Move to the next day'**
  String get calMoveNextDay;

  /// No description provided for @calLonger.
  ///
  /// In en, this message translates to:
  /// **'Make 15 minutes longer'**
  String get calLonger;

  /// No description provided for @calShorter.
  ///
  /// In en, this message translates to:
  /// **'Make 15 minutes shorter'**
  String get calShorter;

  /// No description provided for @calStripLabel.
  ///
  /// In en, this message translates to:
  /// **'Days of this week'**
  String get calStripLabel;

  /// Short weekday name above a day number, for example Mon.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String calStripWeekday(DateTime date);

  /// A day number in the week strip, for example 2.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String calStripDay(DateTime date);

  /// No description provided for @calEmptyPointer.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned in this view. Drag across a day to add a block.'**
  String get calEmptyPointer;

  /// No description provided for @calEmptyTouch.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned in this view. Tap a time to add a block.'**
  String get calEmptyTouch;

  /// No description provided for @calLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The calendar could not be loaded'**
  String get calLoadErrorTitle;

  /// No description provided for @calLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your tasks are safe. Try again in a moment.'**
  String get calLoadError;

  /// No description provided for @calRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get calRetry;

  /// No description provided for @calCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get calCreateTitle;

  /// When the new task will be placed, for example Mon, Nov 2, 9:00 AM to 10:00 AM.
  ///
  /// In en, this message translates to:
  /// **'{date}, {range}'**
  String calCreateWhen(DateTime date, String range);

  /// No description provided for @calCreateLabel.
  ///
  /// In en, this message translates to:
  /// **'Task title'**
  String get calCreateLabel;

  /// No description provided for @calCreateHint.
  ///
  /// In en, this message translates to:
  /// **'What is it?'**
  String get calCreateHint;

  /// No description provided for @calCreateAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get calCreateAdd;

  /// No description provided for @calCreateCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get calCreateCancel;

  /// No description provided for @calCreateNeedsTitle.
  ///
  /// In en, this message translates to:
  /// **'Type a title first.'**
  String get calCreateNeedsTitle;

  /// No description provided for @calEditorStart.
  ///
  /// In en, this message translates to:
  /// **'Starts at'**
  String get calEditorStart;

  /// No description provided for @calEditorLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get calEditorLength;

  /// No description provided for @calEditorLengthInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a length such as 45m or 1h 30m.'**
  String get calEditorLengthInvalid;

  /// No description provided for @calEditorInvalid.
  ///
  /// In en, this message translates to:
  /// **'Set a start time and a length that end before midnight.'**
  String get calEditorInvalid;

  /// No description provided for @calEditorSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get calEditorSave;

  /// No description provided for @calEditorOpen.
  ///
  /// In en, this message translates to:
  /// **'Open task'**
  String get calEditorOpen;

  /// No description provided for @calEditorComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get calEditorComplete;

  /// No description provided for @calEditorReopen.
  ///
  /// In en, this message translates to:
  /// **'Mark not done'**
  String get calEditorReopen;

  /// No description provided for @calEditorUnschedule.
  ///
  /// In en, this message translates to:
  /// **'Take off calendar'**
  String get calEditorUnschedule;

  /// No description provided for @calToastScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled {title}.'**
  String calToastScheduled(String title);

  /// No description provided for @calToastMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved {title}.'**
  String calToastMoved(String title);

  /// No description provided for @calToastResized.
  ///
  /// In en, this message translates to:
  /// **'Changed the length of {title}.'**
  String calToastResized(String title);

  /// No description provided for @calToastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {title}.'**
  String calToastUpdated(String title);

  /// No description provided for @calToastUnscheduled.
  ///
  /// In en, this message translates to:
  /// **'Took {title} off the calendar.'**
  String calToastUnscheduled(String title);

  /// No description provided for @calToastMovedToDay.
  ///
  /// In en, this message translates to:
  /// **'Moved {title} to another day.'**
  String calToastMovedToDay(String title);

  /// No description provided for @calToastAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {title}.'**
  String calToastAdded(String title);

  /// No description provided for @calToastDone.
  ///
  /// In en, this message translates to:
  /// **'Marked {title} done.'**
  String calToastDone(String title);

  /// No description provided for @calToastReopened.
  ///
  /// In en, this message translates to:
  /// **'Marked {title} not done.'**
  String calToastReopened(String title);

  /// No description provided for @calModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Calendar view'**
  String get calModeLabel;

  /// No description provided for @calModeWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get calModeWeek;

  /// No description provided for @calModeMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get calModeMonth;

  /// Title of the month view, for example November 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String calMonthTitle(DateTime date);

  /// No description provided for @calPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calPreviousMonth;

  /// No description provided for @calNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calNextMonth;

  /// Spoken name of the month grid, for example Month of November 2026.
  ///
  /// In en, this message translates to:
  /// **'Month of {date}'**
  String calMonthGridLabel(DateTime date);

  /// No description provided for @calOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get calOverdue;

  /// No description provided for @calMonthMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String calMonthMore(int count);

  /// Spoken name of a day in the month grid: the date, how many tasks, how heavy the day is, and whether work is overdue.
  ///
  /// In en, this message translates to:
  /// **'{date}{isToday, select, yes{, today} other{}}, {count, plural, =0{nothing planned} one{1 task} other{{count} tasks}}{density, select, none{} light{, light load} moderate{, moderate load} heavy{, heavy load} other{, very heavy load}}{overdue, select, yes{, overdue} other{}}'**
  String calMonthCellLabel(
      DateTime date, String isToday, int count, String density, String overdue);

  /// No description provided for @calMonthEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned this month. Select a day to add a task.'**
  String get calMonthEmpty;

  /// No description provided for @calMonthSummary.
  ///
  /// In en, this message translates to:
  /// **'This month: {summary}'**
  String calMonthSummary(String summary);

  /// Heading of the selected day, for example Tuesday, November 3.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String calDetailTitle(DateTime date);

  /// No description provided for @calDetailEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned'**
  String get calDetailEmptyTitle;

  /// No description provided for @calDetailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this day.'**
  String get calDetailEmpty;

  /// No description provided for @calDetailAdd.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get calDetailAdd;

  /// No description provided for @calDetailRepeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get calDetailRepeats;

  /// No description provided for @calDetailMove.
  ///
  /// In en, this message translates to:
  /// **'Move to another day'**
  String get calDetailMove;

  /// No description provided for @calDetailMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move {title} to another day'**
  String calDetailMoveTo(String title);

  /// No description provided for @energyTitle.
  ///
  /// In en, this message translates to:
  /// **'Energy zones'**
  String get energyTitle;

  /// No description provided for @energyBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get energyBack;

  /// No description provided for @energyIntro.
  ///
  /// In en, this message translates to:
  /// **'Mark the stretches of your day where your energy is high, good or low. The daily plan shows them behind your schedule.'**
  String get energyIntro;

  /// No description provided for @energyLevelPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak energy'**
  String get energyLevelPeak;

  /// No description provided for @energyLevelGood.
  ///
  /// In en, this message translates to:
  /// **'Good energy'**
  String get energyLevelGood;

  /// No description provided for @energyLevelLow.
  ///
  /// In en, this message translates to:
  /// **'Low energy'**
  String get energyLevelLow;

  /// No description provided for @energyShortPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak'**
  String get energyShortPeak;

  /// No description provided for @energyShortGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get energyShortGood;

  /// No description provided for @energyShortLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get energyShortLow;

  /// Spoken name of an energy zone, for example Peak energy, 6:00 AM to 12:00 PM.
  ///
  /// In en, this message translates to:
  /// **'{level}, {range}'**
  String energyZoneSemantics(String level, String range);

  /// No description provided for @energyNow.
  ///
  /// In en, this message translates to:
  /// **'Now: {level}, {range}'**
  String energyNow(String level, String range);

  /// No description provided for @energyNowNone.
  ///
  /// In en, this message translates to:
  /// **'No zone covers this time of day.'**
  String get energyNowNone;

  /// No description provided for @energyTimelineLabel.
  ///
  /// In en, this message translates to:
  /// **'Energy zones across 24 hours'**
  String get energyTimelineLabel;

  /// No description provided for @energyLevelField.
  ///
  /// In en, this message translates to:
  /// **'Energy level, {range}'**
  String energyLevelField(String range);

  /// No description provided for @energyStart.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get energyStart;

  /// No description provided for @energyEnd.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get energyEnd;

  /// No description provided for @energyFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'{field}, {range}'**
  String energyFieldLabel(String field, String range);

  /// No description provided for @energyRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove zone {range}'**
  String energyRemove(String range);

  /// No description provided for @energyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add zone'**
  String get energyAdd;

  /// No description provided for @energyAddFull.
  ///
  /// In en, this message translates to:
  /// **'The whole day is covered. Shorten a zone to make room.'**
  String get energyAddFull;

  /// No description provided for @energyUseDefault.
  ///
  /// In en, this message translates to:
  /// **'Use the default profile'**
  String get energyUseDefault;

  /// No description provided for @energyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No energy zones yet'**
  String get energyEmptyTitle;

  /// No description provided for @energyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add the stretches of the day where you do your best work, or start from a sensible default: high in the morning, low in the afternoon, good in the evening.'**
  String get energyEmptyBody;

  /// No description provided for @energyProblemTitle.
  ///
  /// In en, this message translates to:
  /// **'That change was not made'**
  String get energyProblemTitle;

  /// No description provided for @energyOverlap.
  ///
  /// In en, this message translates to:
  /// **'Zones cannot overlap: {levelA}, {rangeA} and {levelB}, {rangeB}. Nothing was changed.'**
  String energyOverlap(
      String levelA, String rangeA, String levelB, String rangeB);

  /// No description provided for @energyInvalidRange.
  ///
  /// In en, this message translates to:
  /// **'The end must come after the start.'**
  String get energyInvalidRange;

  /// No description provided for @energyToastRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {level}, {range}.'**
  String energyToastRemoved(String level, String range);

  /// No description provided for @energyToastReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to the default profile.'**
  String get energyToastReset;

  /// No description provided for @energyLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Energy zones could not be loaded'**
  String get energyLoadErrorTitle;

  /// No description provided for @energyLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your zones are safe. Try again in a moment.'**
  String get energyLoadError;

  /// No description provided for @energyRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Energy zones'**
  String get energyRowTitle;

  /// No description provided for @energyRowBody.
  ///
  /// In en, this message translates to:
  /// **'When your energy is high or low, for planning the day'**
  String get energyRowBody;

  /// No description provided for @energySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Planning'**
  String get energySectionTitle;

  /// No description provided for @planTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily plan'**
  String get planTitle;

  /// No description provided for @planPickDay.
  ///
  /// In en, this message translates to:
  /// **'Pick a day'**
  String get planPickDay;

  /// No description provided for @planNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get planNow;

  /// No description provided for @planEnergyLink.
  ///
  /// In en, this message translates to:
  /// **'Energy zones'**
  String get planEnergyLink;

  /// No description provided for @planFromCalendar.
  ///
  /// In en, this message translates to:
  /// **'Plan this day'**
  String get planFromCalendar;

  /// No description provided for @planCapacityTitle.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get planCapacityTitle;

  /// No description provided for @planCapacityLine.
  ///
  /// In en, this message translates to:
  /// **'Planned {planned} of {available}'**
  String planCapacityLine(String planned, String available);

  /// The working window the capacity is measured against, for example 9:00 AM to 5:00 PM.
  ///
  /// In en, this message translates to:
  /// **'{window}'**
  String planCapacityWindow(String window);

  /// No description provided for @planCapacityBar.
  ///
  /// In en, this message translates to:
  /// **'{planned} planned of {available}'**
  String planCapacityBar(String planned, String available);

  /// No description provided for @planCapacityFree.
  ///
  /// In en, this message translates to:
  /// **'{time} free'**
  String planCapacityFree(String time);

  /// No description provided for @planCapacityOver.
  ///
  /// In en, this message translates to:
  /// **'{time} over'**
  String planCapacityOver(String time);

  /// No description provided for @planOverCommittedTitle.
  ///
  /// In en, this message translates to:
  /// **'You have planned more than the day holds'**
  String get planOverCommittedTitle;

  /// No description provided for @planOverCommitted.
  ///
  /// In en, this message translates to:
  /// **'{planned} is planned and the working day has {available}. Move something to another day or shorten a block.'**
  String planOverCommitted(String planned, String available);

  /// No description provided for @planDoubleBooked.
  ///
  /// In en, this message translates to:
  /// **'{time} is double-booked: blocks overlap.'**
  String planDoubleBooked(String time);

  /// No description provided for @planPeakOver.
  ///
  /// In en, this message translates to:
  /// **'{asked} is planned in peak-energy hours, and only {exists} of them exist.'**
  String planPeakOver(String asked, String exists);

  /// No description provided for @planUnscheduledTitle.
  ///
  /// In en, this message translates to:
  /// **'Unscheduled tasks'**
  String get planUnscheduledTitle;

  /// No description provided for @planSheetHandle.
  ///
  /// In en, this message translates to:
  /// **'Resize the list of unscheduled tasks'**
  String get planSheetHandle;

  /// No description provided for @planUnscheduledTabs.
  ///
  /// In en, this message translates to:
  /// **'Filter by priority'**
  String get planUnscheduledTabs;

  /// No description provided for @planTabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get planTabAll;

  /// No description provided for @planTabHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get planTabHigh;

  /// No description provided for @planTabMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get planTabMedium;

  /// No description provided for @planTabLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get planTabLow;

  /// No description provided for @planUnscheduledEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to schedule for this day.'**
  String get planUnscheduledEmpty;

  /// No description provided for @planTabEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this priority.'**
  String get planTabEmpty;

  /// No description provided for @planPlaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Place {title} on the day'**
  String planPlaceLabel(String title);

  /// No description provided for @planNoEstimate.
  ///
  /// In en, this message translates to:
  /// **'No estimate'**
  String get planNoEstimate;

  /// No description provided for @planOpenCandidates.
  ///
  /// In en, this message translates to:
  /// **'Unscheduled ({count})'**
  String planOpenCandidates(int count);

  /// No description provided for @planPlacing.
  ///
  /// In en, this message translates to:
  /// **'Choose a time for {title}.'**
  String planPlacing(String title);

  /// No description provided for @planPlacingCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get planPlacingCancel;

  /// No description provided for @planEmptyPointer.
  ///
  /// In en, this message translates to:
  /// **'Nothing is scheduled yet. Drag a task from the list onto the grid, or select it and pick a time.'**
  String get planEmptyPointer;

  /// No description provided for @planEmptyTouch.
  ///
  /// In en, this message translates to:
  /// **'Nothing is scheduled yet. Open the list, choose a task, then tap a time.'**
  String get planEmptyTouch;

  /// No description provided for @planBackToList.
  ///
  /// In en, this message translates to:
  /// **'Back to the list'**
  String get planBackToList;

  /// No description provided for @planLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The plan could not be loaded'**
  String get planLoadErrorTitle;

  /// No description provided for @planLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your tasks are safe. Try again in a moment.'**
  String get planLoadError;

  /// Name of the switch that chooses how the Tasks workspace shows its tasks.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewmodeLabel;

  /// No description provided for @viewmodeList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get viewmodeList;

  /// No description provided for @viewmodeBoard.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get viewmodeBoard;

  /// No description provided for @kanbanBoardLabel.
  ///
  /// In en, this message translates to:
  /// **'Task board by status'**
  String get kanbanBoardLabel;

  /// No description provided for @kanbanMovePrevious.
  ///
  /// In en, this message translates to:
  /// **'Move to previous column'**
  String get kanbanMovePrevious;

  /// No description provided for @kanbanMoveNext.
  ///
  /// In en, this message translates to:
  /// **'Move to next column'**
  String get kanbanMoveNext;

  /// No description provided for @kanbanMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up in column'**
  String get kanbanMoveUp;

  /// No description provided for @kanbanMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down in column'**
  String get kanbanMoveDown;

  /// No description provided for @kanbanDropHere.
  ///
  /// In en, this message translates to:
  /// **'Drop here'**
  String get kanbanDropHere;

  /// No description provided for @kanbanEmptyOpen.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get kanbanEmptyOpen;

  /// No description provided for @kanbanEmptyClosed.
  ///
  /// In en, this message translates to:
  /// **'Nothing closed lately.'**
  String get kanbanEmptyClosed;

  /// No description provided for @kanbanClosedNote.
  ///
  /// In en, this message translates to:
  /// **'Done and Cancelled show the last {days} days.'**
  String kanbanClosedNote(int days);

  /// No description provided for @kanbanMovedTo.
  ///
  /// In en, this message translates to:
  /// **'{title} moved to {column}.'**
  String kanbanMovedTo(String title, String column);

  /// No description provided for @kanbanMoveStale.
  ///
  /// In en, this message translates to:
  /// **'That task changed somewhere else, so it was not moved. The board shows how it is now.'**
  String get kanbanMoveStale;

  /// No description provided for @kanbanMoveFailed.
  ///
  /// In en, this message translates to:
  /// **'The task could not be moved. It stays where it was.'**
  String get kanbanMoveFailed;

  /// No description provided for @kanbanCardLabel.
  ///
  /// In en, this message translates to:
  /// **'{title}, {column}'**
  String kanbanCardLabel(String title, String column);

  /// No description provided for @kanbanCardMenu.
  ///
  /// In en, this message translates to:
  /// **'Actions for {title}'**
  String kanbanCardMenu(String title);

  /// No description provided for @kanbanMoveToColumn.
  ///
  /// In en, this message translates to:
  /// **'Move to column'**
  String get kanbanMoveToColumn;

  /// No description provided for @kanbanAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get kanbanAddTask;

  /// No description provided for @kanbanAddLabel.
  ///
  /// In en, this message translates to:
  /// **'New task in {column}'**
  String kanbanAddLabel(String column);

  /// No description provided for @kanbanAddHint.
  ///
  /// In en, this message translates to:
  /// **'Task title'**
  String get kanbanAddHint;

  /// No description provided for @kanbanAddCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel adding a task'**
  String get kanbanAddCancel;

  /// No description provided for @tasktableViewName.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get tasktableViewName;

  /// No description provided for @tasktableLabel.
  ///
  /// In en, this message translates to:
  /// **'Task table'**
  String get tasktableLabel;

  /// No description provided for @tasktableColTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get tasktableColTask;

  /// No description provided for @tasktableColProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get tasktableColProject;

  /// No description provided for @tasktableColTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tasktableColTags;

  /// No description provided for @tasktableColPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get tasktableColPriority;

  /// No description provided for @tasktableColDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get tasktableColDue;

  /// No description provided for @tasktableColEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get tasktableColEstimate;

  /// No description provided for @tasktableColStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get tasktableColStatus;

  /// No description provided for @tasktableColSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get tasktableColSubtasks;

  /// No description provided for @tasktableSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all tasks'**
  String get tasktableSelectAll;

  /// No description provided for @tasktableHeaderAsc.
  ///
  /// In en, this message translates to:
  /// **'{column}, sorted ascending'**
  String tasktableHeaderAsc(String column);

  /// No description provided for @tasktableHeaderDesc.
  ///
  /// In en, this message translates to:
  /// **'{column}, sorted descending'**
  String tasktableHeaderDesc(String column);

  /// No description provided for @tasktableWiden.
  ///
  /// In en, this message translates to:
  /// **'Make the column wider'**
  String get tasktableWiden;

  /// No description provided for @tasktableNarrow.
  ///
  /// In en, this message translates to:
  /// **'Make the column narrower'**
  String get tasktableNarrow;

  /// No description provided for @tasktableEditStatus.
  ///
  /// In en, this message translates to:
  /// **'Status of {title}'**
  String tasktableEditStatus(String title);

  /// No description provided for @tasktableEditPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority of {title}'**
  String tasktableEditPriority(String title);

  /// No description provided for @tasktableEditEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate of {title}'**
  String tasktableEditEstimate(String title);

  /// No description provided for @tasktableEstimateHint.
  ///
  /// In en, this message translates to:
  /// **'For example 45m or 1h 30m'**
  String get tasktableEstimateHint;

  /// No description provided for @tasktableEstimateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a length such as 45m or 1h 30m.'**
  String get tasktableEstimateInvalid;

  /// No description provided for @tasktableStatusSet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Status updated for {count} task.} other{Status updated for {count} tasks.}}'**
  String tasktableStatusSet(int count);

  /// No description provided for @tasktableEstimateSet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Estimate updated for {count} task.} other{Estimate updated for {count} tasks.}}'**
  String tasktableEstimateSet(int count);

  /// No description provided for @tasktableCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} task} other{{count} tasks}}'**
  String tasktableCount(int count);

  /// No description provided for @tasktableTooNarrow.
  ///
  /// In en, this message translates to:
  /// **'The table needs a wider window, so your tasks are shown as a list.'**
  String get tasktableTooNarrow;

  /// No description provided for @capparseHeading.
  ///
  /// In en, this message translates to:
  /// **'Found in your text'**
  String get capparseHeading;

  /// No description provided for @capparseTeach.
  ///
  /// In en, this message translates to:
  /// **'Type naturally: tomorrow at 4pm, p1 to p5, +project, @tag, #category, ~30m, every weekday.'**
  String get capparseTeach;

  /// No description provided for @capparseTypeDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get capparseTypeDate;

  /// No description provided for @capparseTypeTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get capparseTypeTime;

  /// No description provided for @capparseTypeEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get capparseTypeEstimate;

  /// No description provided for @capparseTypePriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get capparseTypePriority;

  /// No description provided for @capparseTypeProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get capparseTypeProject;

  /// No description provided for @capparseTypeTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get capparseTypeTag;

  /// No description provided for @capparseTypeCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get capparseTypeCategory;

  /// No description provided for @capparseTypeRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get capparseTypeRepeat;

  /// No description provided for @capparseStateDetected.
  ///
  /// In en, this message translates to:
  /// **'found'**
  String get capparseStateDetected;

  /// No description provided for @capparseStateConfirmed.
  ///
  /// In en, this message translates to:
  /// **'confirmed'**
  String get capparseStateConfirmed;

  /// No description provided for @capparseStateRejected.
  ///
  /// In en, this message translates to:
  /// **'left as text'**
  String get capparseStateRejected;

  /// No description provided for @capparseStateChoose.
  ///
  /// In en, this message translates to:
  /// **'needs your choice'**
  String get capparseStateChoose;

  /// No description provided for @capparseHintDetected.
  ///
  /// In en, this message translates to:
  /// **'Press Enter to confirm, Delete to leave it as text.'**
  String get capparseHintDetected;

  /// No description provided for @capparseHintConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Press Delete to leave it as text.'**
  String get capparseHintConfirmed;

  /// No description provided for @capparseHintRejected.
  ///
  /// In en, this message translates to:
  /// **'Press Enter to use it again.'**
  String get capparseHintRejected;

  /// No description provided for @capparseHintChoose.
  ///
  /// In en, this message translates to:
  /// **'Press Enter to choose.'**
  String get capparseHintChoose;

  /// Spoken name of a parse chip, for example: Date, Tomorrow, found. Press Enter to confirm, Delete to leave it as text.
  ///
  /// In en, this message translates to:
  /// **'{type}, {value}, {state}. {hint}'**
  String capparseChipSemantic(
      String type, String value, String state, String hint);

  /// No description provided for @capparseRemove.
  ///
  /// In en, this message translates to:
  /// **'Leave {type} as text'**
  String capparseRemove(String type);

  /// No description provided for @capparseNewProject.
  ///
  /// In en, this message translates to:
  /// **'New project {name}'**
  String capparseNewProject(String name);

  /// No description provided for @capparseCreateProject.
  ///
  /// In en, this message translates to:
  /// **'Create project {name}'**
  String capparseCreateProject(String name);

  /// No description provided for @capparseUseReading.
  ///
  /// In en, this message translates to:
  /// **'Use {value}'**
  String capparseUseReading(String value);

  /// No description provided for @capparseKeepText.
  ///
  /// In en, this message translates to:
  /// **'Keep as text'**
  String get capparseKeepText;

  /// No description provided for @capparseChoiceMenu.
  ///
  /// In en, this message translates to:
  /// **'Choose for {type}'**
  String capparseChoiceMenu(String type);

  /// No description provided for @capparseDestinationNew.
  ///
  /// In en, this message translates to:
  /// **'Goes to a new project, {name}'**
  String capparseDestinationNew(String name);

  /// No description provided for @capparseNeedsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add what the task is, besides the details found above.'**
  String get capparseNeedsTitle;

  /// No description provided for @capparseRepeatOffer.
  ///
  /// In en, this message translates to:
  /// **'Make it repeat? Found: {frequency}.'**
  String capparseRepeatOffer(String frequency);

  /// No description provided for @capparseRepeatAction.
  ///
  /// In en, this message translates to:
  /// **'Set up repeat'**
  String get capparseRepeatAction;

  /// No description provided for @habitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get habitsTitle;

  /// No description provided for @habitsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add habit'**
  String get habitsAdd;

  /// No description provided for @habitsSummaryToday.
  ///
  /// In en, this message translates to:
  /// **'{done} of {due} due today are done'**
  String habitsSummaryToday(int done, int due);

  /// No description provided for @habitsSummaryNoneDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing is due today'**
  String get habitsSummaryNoneDue;

  /// No description provided for @habitsSummaryStreaks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 active streak} other{{count} active streaks}}'**
  String habitsSummaryStreaks(int count);

  /// No description provided for @habitsSummaryArchived.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 archived habit} other{{count} archived habits}}'**
  String habitsSummaryArchived(int count);

  /// No description provided for @habitsSummarySeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get habitsSummarySeparator;

  /// No description provided for @habitsShowArchived.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Show 1 archived habit} other{Show {count} archived habits}}'**
  String habitsShowArchived(int count);

  /// No description provided for @habitsHideArchived.
  ///
  /// In en, this message translates to:
  /// **'Hide archived habits'**
  String get habitsHideArchived;

  /// No description provided for @habitsUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore to the list'**
  String get habitsUnarchive;

  /// No description provided for @habitsAllArchived.
  ///
  /// In en, this message translates to:
  /// **'Every habit is archived. Restore one below to track it again.'**
  String get habitsAllArchived;

  /// No description provided for @habitsColHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get habitsColHabit;

  /// No description provided for @habitsColStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get habitsColStreak;

  /// No description provided for @habitsColBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get habitsColBest;

  /// No description provided for @habitsColRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get habitsColRate;

  /// No description provided for @habitsColDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String habitsColDays(int days);

  /// No description provided for @habitsDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String habitsDays(int count);

  /// No description provided for @habitsStreakLine.
  ///
  /// In en, this message translates to:
  /// **'Streak {current}, best {best}'**
  String habitsStreakLine(String current, String best);

  /// No description provided for @habitsStreakLineRest.
  ///
  /// In en, this message translates to:
  /// **'Streak {current}, best {best}. Not due today.'**
  String habitsStreakLineRest(String current, String best);

  /// No description provided for @habitsRateText.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String habitsRateText(int percent);

  /// No description provided for @habitsRateSemantics.
  ///
  /// In en, this message translates to:
  /// **'Completed {percent} percent of the days over the last {days} days'**
  String habitsRateSemantics(int percent, int days);

  /// No description provided for @habitsToggleLabel.
  ///
  /// In en, this message translates to:
  /// **'Done today: {name}'**
  String habitsToggleLabel(String name);

  /// No description provided for @habitsAtRisk.
  ///
  /// In en, this message translates to:
  /// **'At risk'**
  String get habitsAtRisk;

  /// No description provided for @habitsChallengeBadge.
  ///
  /// In en, this message translates to:
  /// **'Challenge {done} of {target}'**
  String habitsChallengeBadge(int done, int target);

  /// No description provided for @habitsStripLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, the last {days} days'**
  String habitsStripLabel(String name, int days);

  /// One day of a habit strip as read aloud, for example Mon, Nov 2, done.
  ///
  /// In en, this message translates to:
  /// **'{date}, {state}'**
  String habitsCellLabel(DateTime date, String state);

  /// No description provided for @habitsStateDone.
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get habitsStateDone;

  /// No description provided for @habitsStateSkipped.
  ///
  /// In en, this message translates to:
  /// **'skipped'**
  String get habitsStateSkipped;

  /// No description provided for @habitsStateMissed.
  ///
  /// In en, this message translates to:
  /// **'missed'**
  String get habitsStateMissed;

  /// No description provided for @habitsStateNotScheduled.
  ///
  /// In en, this message translates to:
  /// **'not scheduled'**
  String get habitsStateNotScheduled;

  /// No description provided for @habitsStateFuture.
  ///
  /// In en, this message translates to:
  /// **'to do'**
  String get habitsStateFuture;

  /// No description provided for @habitsMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String habitsMenuLabel(String name);

  /// No description provided for @habitsMenuDay.
  ///
  /// In en, this message translates to:
  /// **'Log or skip a day'**
  String get habitsMenuDay;

  /// No description provided for @habitsMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get habitsMenuEdit;

  /// No description provided for @habitsMenuMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get habitsMenuMoveUp;

  /// No description provided for @habitsMenuMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get habitsMenuMoveDown;

  /// No description provided for @habitsMenuArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get habitsMenuArchive;

  /// No description provided for @habitsMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get habitsMenuDelete;

  /// No description provided for @habitsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get habitsCancel;

  /// No description provided for @habitsClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get habitsClose;

  /// No description provided for @habitsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get habitsRetry;

  /// No description provided for @habitsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your habits could not be loaded'**
  String get habitsLoadErrorTitle;

  /// No description provided for @habitsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Nothing was lost. Try again in a moment.'**
  String get habitsLoadError;

  /// No description provided for @habitsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Habits you repeat, counted for you'**
  String get habitsEmptyTitle;

  /// No description provided for @habitsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A habit is something you do on chosen days of the week. Check it off each day and its streak and rate are worked out from the days you did it.'**
  String get habitsEmptyBody;

  /// No description provided for @habitsStartersTitle.
  ///
  /// In en, this message translates to:
  /// **'Or start with one of these'**
  String get habitsStartersTitle;

  /// No description provided for @habitsStarterAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {name}'**
  String habitsStarterAdd(String name);

  /// No description provided for @habitsStarterWater.
  ///
  /// In en, this message translates to:
  /// **'Drink water'**
  String get habitsStarterWater;

  /// No description provided for @habitsStarterWalk.
  ///
  /// In en, this message translates to:
  /// **'Go for a walk'**
  String get habitsStarterWalk;

  /// No description provided for @habitsStarterRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get habitsStarterRead;

  /// No description provided for @habitsStarterStretch.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get habitsStarterStretch;

  /// No description provided for @habitsStarterJournal.
  ///
  /// In en, this message translates to:
  /// **'Write in a journal'**
  String get habitsStarterJournal;

  /// No description provided for @habitsDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Log a day for {name}'**
  String habitsDayTitle(String name);

  /// No description provided for @habitsDayDate.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get habitsDayDate;

  /// No description provided for @habitsDayState.
  ///
  /// In en, this message translates to:
  /// **'This day: {state}'**
  String habitsDayState(String state);

  /// No description provided for @habitsDayMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get habitsDayMarkDone;

  /// No description provided for @habitsDayRemoveDone.
  ///
  /// In en, this message translates to:
  /// **'Remove completion'**
  String get habitsDayRemoveDone;

  /// No description provided for @habitsDaySkip.
  ///
  /// In en, this message translates to:
  /// **'Skip this day'**
  String get habitsDaySkip;

  /// No description provided for @habitsDayUpdateSkip.
  ///
  /// In en, this message translates to:
  /// **'Update skip'**
  String get habitsDayUpdateSkip;

  /// No description provided for @habitsDayRemoveSkip.
  ///
  /// In en, this message translates to:
  /// **'Remove skip'**
  String get habitsDayRemoveSkip;

  /// No description provided for @habitsSkipReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get habitsSkipReason;

  /// No description provided for @habitsSkipReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Travel, ill, a rest day'**
  String get habitsSkipReasonHint;

  /// Toast after logging a past day. The date reads like Nov 2.
  ///
  /// In en, this message translates to:
  /// **'Marked {name} done on {date}'**
  String habitsToastDone(String name, DateTime date);

  /// Toast after removing a past completion. The date reads like Nov 2.
  ///
  /// In en, this message translates to:
  /// **'Removed the completion of {name} on {date}'**
  String habitsToastRemoved(String name, DateTime date);

  /// Toast after skipping a day. The date reads like Nov 2.
  ///
  /// In en, this message translates to:
  /// **'Skipped {name} on {date}'**
  String habitsToastSkipped(String name, DateTime date);

  /// Toast after taking a skip back. The date reads like Nov 2.
  ///
  /// In en, this message translates to:
  /// **'Removed the skip of {name} on {date}'**
  String habitsToastUnskipped(String name, DateTime date);

  /// No description provided for @habitsToastArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived {name}'**
  String habitsToastArchived(String name);

  /// No description provided for @habitsToastUnarchived.
  ///
  /// In en, this message translates to:
  /// **'{name} is back in the list'**
  String habitsToastUnarchived(String name);

  /// No description provided for @habitsToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String habitsToastDeleted(String name);

  /// No description provided for @habitsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String habitsDeleteTitle(String name);

  /// No description provided for @habitsDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The habit and its history leave the list. You can undo this for a few minutes.'**
  String get habitsDeleteMessage;

  /// No description provided for @habitsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete habit'**
  String get habitsDeleteConfirm;

  /// No description provided for @habitsDeleteCompletions.
  ///
  /// In en, this message translates to:
  /// **'Completed days'**
  String get habitsDeleteCompletions;

  /// No description provided for @habitsDeleteSkips.
  ///
  /// In en, this message translates to:
  /// **'Skipped days'**
  String get habitsDeleteSkips;

  /// No description provided for @habitsDeleteChallenges.
  ///
  /// In en, this message translates to:
  /// **'Challenges'**
  String get habitsDeleteChallenges;

  /// No description provided for @habitsFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get habitsFormTitleNew;

  /// No description provided for @habitsFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit habit'**
  String get habitsFormTitleEdit;

  /// No description provided for @habitsFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the habit form'**
  String get habitsFormResize;

  /// No description provided for @habitsFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Add habit'**
  String get habitsFormCreate;

  /// No description provided for @habitsFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get habitsFormSave;

  /// No description provided for @habitsFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get habitsFieldName;

  /// No description provided for @habitsFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get habitsFieldDescription;

  /// No description provided for @habitsFieldOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get habitsFieldOptional;

  /// No description provided for @habitsFieldDays.
  ///
  /// In en, this message translates to:
  /// **'Repeat on'**
  String get habitsFieldDays;

  /// No description provided for @habitsFieldColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get habitsFieldColour;

  /// No description provided for @habitsFieldIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get habitsFieldIcon;

  /// No description provided for @habitsFieldStart.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get habitsFieldStart;

  /// No description provided for @habitsFieldReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get habitsFieldReminder;

  /// No description provided for @habitsReminderNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get habitsReminderNone;

  /// No description provided for @habitsFieldShields.
  ///
  /// In en, this message translates to:
  /// **'Shields'**
  String get habitsFieldShields;

  /// No description provided for @habitsShieldsHelp.
  ///
  /// In en, this message translates to:
  /// **'A shield covers one missed day so it does not break the streak.'**
  String get habitsShieldsHelp;

  /// No description provided for @habitsFieldStack.
  ///
  /// In en, this message translates to:
  /// **'Do this after'**
  String get habitsFieldStack;

  /// No description provided for @habitsStackNone.
  ///
  /// In en, this message translates to:
  /// **'No habit before it'**
  String get habitsStackNone;

  /// No description provided for @habitsStackCycle.
  ///
  /// In en, this message translates to:
  /// **'That would make habits follow each other in a circle.'**
  String get habitsStackCycle;

  /// No description provided for @habitsErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the habit a name.'**
  String get habitsErrorNameRequired;

  /// No description provided for @habitsErrorNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String habitsErrorNameTooLong(int max);

  /// No description provided for @habitsErrorDaysRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day.'**
  String get habitsErrorDaysRequired;

  /// No description provided for @habitsMenuDetail.
  ///
  /// In en, this message translates to:
  /// **'Open details'**
  String get habitsMenuDetail;

  /// No description provided for @habitsMenuChallenge.
  ///
  /// In en, this message translates to:
  /// **'Start a challenge'**
  String get habitsMenuChallenge;

  /// No description provided for @habitsRoutineLink.
  ///
  /// In en, this message translates to:
  /// **'Daily routine'**
  String get habitsRoutineLink;

  /// No description provided for @habitdBack.
  ///
  /// In en, this message translates to:
  /// **'All habits'**
  String get habitdBack;

  /// No description provided for @habitdEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get habitdEdit;

  /// No description provided for @habitdUnavailableAction.
  ///
  /// In en, this message translates to:
  /// **'Go to Habits'**
  String get habitdUnavailableAction;

  /// No description provided for @habitdRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get habitdRetry;

  /// No description provided for @habitdChartError.
  ///
  /// In en, this message translates to:
  /// **'This section could not be drawn. Your data is safe.'**
  String get habitdChartError;

  /// No description provided for @habitdFactStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get habitdFactStreak;

  /// No description provided for @habitdFactLongest.
  ///
  /// In en, this message translates to:
  /// **'Longest streak'**
  String get habitdFactLongest;

  /// No description provided for @habitdFactTotal.
  ///
  /// In en, this message translates to:
  /// **'Total completions'**
  String get habitdFactTotal;

  /// No description provided for @habitdFactRate.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get habitdFactRate;

  /// No description provided for @habitdFactBestDay.
  ///
  /// In en, this message translates to:
  /// **'Best weekday'**
  String get habitdFactBestDay;

  /// No description provided for @habitdFactShields.
  ///
  /// In en, this message translates to:
  /// **'Shields used'**
  String get habitdFactShields;

  /// No description provided for @habitdFactNone.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get habitdFactNone;

  /// No description provided for @habitdBestDayValue.
  ///
  /// In en, this message translates to:
  /// **'{day}, {done} of {eligible}'**
  String habitdBestDayValue(String day, int done, int eligible);

  /// No description provided for @habitdShieldsValue.
  ///
  /// In en, this message translates to:
  /// **'{used} of {total}'**
  String habitdShieldsValue(int used, int total);

  /// No description provided for @habitdCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get habitdCalendarTitle;

  /// No description provided for @habitdYearPrev.
  ///
  /// In en, this message translates to:
  /// **'Previous year'**
  String get habitdYearPrev;

  /// No description provided for @habitdYearNext.
  ///
  /// In en, this message translates to:
  /// **'Next year'**
  String get habitdYearNext;

  /// No description provided for @habitdPickDay.
  ///
  /// In en, this message translates to:
  /// **'Choose a day'**
  String get habitdPickDay;

  /// No description provided for @habitdHeatmapLabel.
  ///
  /// In en, this message translates to:
  /// **'{year}: {count, plural, one{1 day done} other{{count} days done}}'**
  String habitdHeatmapLabel(int year, int count);

  /// No description provided for @habitdCalendarEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is logged for this habit yet. Check it off on the list, or choose a day above to fill in the calendar.'**
  String get habitdCalendarEmpty;

  /// No description provided for @habitdLegendDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get habitdLegendDone;

  /// No description provided for @habitdLegendSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get habitdLegendSkipped;

  /// No description provided for @habitdLegendMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get habitdLegendMissed;

  /// No description provided for @habitdLegendNotScheduled.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get habitdLegendNotScheduled;

  /// No description provided for @habitdWeeklyTitle.
  ///
  /// In en, this message translates to:
  /// **'By week'**
  String get habitdWeeklyTitle;

  /// No description provided for @habitdMonthlyTitle.
  ///
  /// In en, this message translates to:
  /// **'By month'**
  String get habitdMonthlyTitle;

  /// Label under a weekly bar: the first day of the week, for example Nov 2.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String habitdWeekShort(DateTime date);

  /// Label under a monthly bar, for example Nov.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String habitdMonthShort(DateTime date);

  /// A weekly bar as read aloud. The date reads like Nov 2.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}: {done} of {eligible} days'**
  String habitdBarWeek(DateTime date, int done, int eligible);

  /// An empty weekly bar as read aloud. The date reads like Nov 2.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}: no days to count'**
  String habitdBarWeekNone(DateTime date);

  /// A monthly bar as read aloud. The date reads like November 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}: {done} of {eligible} days'**
  String habitdBarMonth(DateTime date, int done, int eligible);

  /// An empty monthly bar as read aloud. The date reads like November 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}: no days to count'**
  String habitdBarMonthNone(DateTime date);

  /// No description provided for @habitdSkipsTitle.
  ///
  /// In en, this message translates to:
  /// **'Skipped days'**
  String get habitdSkipsTitle;

  /// No description provided for @habitdSkipsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No days skipped.'**
  String get habitdSkipsEmpty;

  /// No description provided for @habitdSkipNoReason.
  ///
  /// In en, this message translates to:
  /// **'No reason given'**
  String get habitdSkipNoReason;

  /// No description provided for @chalTitle.
  ///
  /// In en, this message translates to:
  /// **'Challenges'**
  String get chalTitle;

  /// No description provided for @chalStart.
  ///
  /// In en, this message translates to:
  /// **'Start a challenge'**
  String get chalStart;

  /// No description provided for @chalEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active challenge. Pick a number of days to commit to and follow your progress here.'**
  String get chalEmpty;

  /// No description provided for @chalProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {target} days'**
  String chalProgress(int done, int target);

  /// No description provided for @chalDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day left} other{{count} days left}}'**
  String chalDaysLeft(int count);

  /// The window of a challenge. Each date reads like Nov 2.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String chalDates(DateTime start, DateTime end);

  /// No description provided for @chalDayGridLabel.
  ///
  /// In en, this message translates to:
  /// **'Days of the challenge'**
  String get chalDayGridLabel;

  /// One day of a challenge as read aloud, for example Mon, Nov 2, done.
  ///
  /// In en, this message translates to:
  /// **'{date}, {state}'**
  String chalDayLabel(DateTime date, String state);

  /// No description provided for @chalAbandon.
  ///
  /// In en, this message translates to:
  /// **'Abandon challenge'**
  String get chalAbandon;

  /// No description provided for @chalAbandonTitle.
  ///
  /// In en, this message translates to:
  /// **'Abandon {title}?'**
  String chalAbandonTitle(String title);

  /// No description provided for @chalAbandonMessage.
  ///
  /// In en, this message translates to:
  /// **'It moves to your past challenges as abandoned. The days you completed stay.'**
  String get chalAbandonMessage;

  /// No description provided for @chalAbandonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Abandon'**
  String get chalAbandonConfirm;

  /// No description provided for @chalToastAbandoned.
  ///
  /// In en, this message translates to:
  /// **'Abandoned {title}'**
  String chalToastAbandoned(String title);

  /// No description provided for @chalHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Past challenges'**
  String get chalHistoryTitle;

  /// No description provided for @chalStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get chalStatusActive;

  /// No description provided for @chalStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get chalStatusCompleted;

  /// No description provided for @chalStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get chalStatusFailed;

  /// No description provided for @chalStatusAbandoned.
  ///
  /// In en, this message translates to:
  /// **'Abandoned'**
  String get chalStatusAbandoned;

  /// No description provided for @chalFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a challenge for {habit}'**
  String chalFormTitle(String habit);

  /// No description provided for @chalFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the challenge form'**
  String get chalFormResize;

  /// No description provided for @chalFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Start challenge'**
  String get chalFormCreate;

  /// No description provided for @chalFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get chalFieldTitle;

  /// No description provided for @chalFieldTarget.
  ///
  /// In en, this message translates to:
  /// **'Days to complete'**
  String get chalFieldTarget;

  /// No description provided for @chalFieldStart.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get chalFieldStart;

  /// No description provided for @chalFieldEnd.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get chalFieldEnd;

  /// No description provided for @chalDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'{count}-day challenge'**
  String chalDefaultTitle(int count);

  /// No description provided for @chalErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Give the challenge a name.'**
  String get chalErrorTitle;

  /// No description provided for @chalErrorTarget.
  ///
  /// In en, this message translates to:
  /// **'Enter a number of days from 1 to 366.'**
  String get chalErrorTarget;

  /// No description provided for @chalErrorEnd.
  ///
  /// In en, this message translates to:
  /// **'The end cannot be before the start.'**
  String get chalErrorEnd;

  /// No description provided for @chalErrorWindow.
  ///
  /// In en, this message translates to:
  /// **'The window is shorter than the number of days to complete.'**
  String get chalErrorWindow;

  /// No description provided for @routineTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily routine'**
  String get routineTitle;

  /// No description provided for @routineAdd.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get routineAdd;

  /// No description provided for @routineHabitsLink.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get routineHabitsLink;

  /// No description provided for @routineCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get routineCancel;

  /// No description provided for @routineRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get routineRetry;

  /// No description provided for @routineLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your routine could not be loaded'**
  String get routineLoadErrorTitle;

  /// No description provided for @routineLoadError.
  ///
  /// In en, this message translates to:
  /// **'Nothing was lost. Try again in a moment.'**
  String get routineLoadError;

  /// No description provided for @routinePrevDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get routinePrevDay;

  /// No description provided for @routineNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get routineNextDay;

  /// No description provided for @routineToday.
  ///
  /// In en, this message translates to:
  /// **'Back to today'**
  String get routineToday;

  /// The day the routine shows, for example Sun, Nov 1, 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String routineDateLabel(DateTime date);

  /// No description provided for @routineSummary.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String routineSummary(int done, int total);

  /// No description provided for @routineAllArchived.
  ///
  /// In en, this message translates to:
  /// **'Every item is archived. Restore one below to use it again.'**
  String get routineAllArchived;

  /// No description provided for @routineColToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get routineColToday;

  /// No description provided for @routineColItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get routineColItem;

  /// No description provided for @routineColStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get routineColStreak;

  /// No description provided for @routineColDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String routineColDays(int days);

  /// No description provided for @routineStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String routineStreakDays(int count);

  /// No description provided for @routineTargetText.
  ///
  /// In en, this message translates to:
  /// **'{count} a day'**
  String routineTargetText(int count);

  /// No description provided for @routineCheckLabel.
  ///
  /// In en, this message translates to:
  /// **'Done: {name}'**
  String routineCheckLabel(String name);

  /// No description provided for @routineDecrease.
  ///
  /// In en, this message translates to:
  /// **'Fewer: {name}'**
  String routineDecrease(String name);

  /// No description provided for @routineIncrease.
  ///
  /// In en, this message translates to:
  /// **'More: {name}'**
  String routineIncrease(String name);

  /// No description provided for @routineValueText.
  ///
  /// In en, this message translates to:
  /// **'{value} of {target}'**
  String routineValueText(int value, int target);

  /// No description provided for @routineValueEdit.
  ///
  /// In en, this message translates to:
  /// **'Set the value of {name}, now {value} of {target}'**
  String routineValueEdit(String name, int value, int target);

  /// No description provided for @routineOver.
  ///
  /// In en, this message translates to:
  /// **'{count} over'**
  String routineOver(int count);

  /// One day of an item's history as read aloud. The date reads like Nov 2.
  ///
  /// In en, this message translates to:
  /// **'{date}: {value} of {target}'**
  String routineHistoryCell(DateTime date, int value, int target);

  /// No description provided for @routineStripLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, the last {days} days'**
  String routineStripLabel(String name, int days);

  /// No description provided for @routineHistoryShow.
  ///
  /// In en, this message translates to:
  /// **'Show history'**
  String get routineHistoryShow;

  /// No description provided for @routineHistoryHide.
  ///
  /// In en, this message translates to:
  /// **'Hide history'**
  String get routineHistoryHide;

  /// No description provided for @routineMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String routineMenuLabel(String name);

  /// No description provided for @routineMenuSetValue.
  ///
  /// In en, this message translates to:
  /// **'Set value'**
  String get routineMenuSetValue;

  /// No description provided for @routineMenuClear.
  ///
  /// In en, this message translates to:
  /// **'Clear this day'**
  String get routineMenuClear;

  /// No description provided for @routineMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get routineMenuEdit;

  /// No description provided for @routineMenuMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get routineMenuMoveUp;

  /// No description provided for @routineMenuMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get routineMenuMoveDown;

  /// No description provided for @routineMenuArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get routineMenuArchive;

  /// No description provided for @routineMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get routineMenuDelete;

  /// No description provided for @routineShowArchived.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Show 1 archived item} other{Show {count} archived items}}'**
  String routineShowArchived(int count);

  /// No description provided for @routineHideArchived.
  ///
  /// In en, this message translates to:
  /// **'Hide archived items'**
  String get routineHideArchived;

  /// No description provided for @routineUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore to the list'**
  String get routineUnarchive;

  /// No description provided for @routineToastArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived {name}'**
  String routineToastArchived(String name);

  /// No description provided for @routineToastUnarchived.
  ///
  /// In en, this message translates to:
  /// **'{name} is back in the list'**
  String routineToastUnarchived(String name);

  /// No description provided for @routineToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String routineToastDeleted(String name);

  /// No description provided for @routineDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String routineDeleteTitle(String name);

  /// No description provided for @routineDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The item and everything logged for it leave the routine. You can undo this for a few minutes.'**
  String get routineDeleteMessage;

  /// No description provided for @routineDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete item'**
  String get routineDeleteConfirm;

  /// No description provided for @routineDeleteLogs.
  ///
  /// In en, this message translates to:
  /// **'Logged days'**
  String get routineDeleteLogs;

  /// No description provided for @routineEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'A short checklist for every day'**
  String get routineEmptyTitle;

  /// No description provided for @routineEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The routine is for small things you do every day, like taking vitamins or drinking eight glasses of water. Unlike a habit it has no weekly schedule and no skipped days: each day starts fresh. For things on chosen days with streak protection, use Habits.'**
  String get routineEmptyBody;

  /// No description provided for @routineEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add an item'**
  String get routineEmptyAction;

  /// No description provided for @routineEmptyHabits.
  ///
  /// In en, this message translates to:
  /// **'Go to Habits'**
  String get routineEmptyHabits;

  /// No description provided for @routineStartersTitle.
  ///
  /// In en, this message translates to:
  /// **'Or start with one of these'**
  String get routineStartersTitle;

  /// No description provided for @routineStarterAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {name}'**
  String routineStarterAdd(String name);

  /// No description provided for @routineStarterWater.
  ///
  /// In en, this message translates to:
  /// **'Drink water'**
  String get routineStarterWater;

  /// No description provided for @routineStarterVitamins.
  ///
  /// In en, this message translates to:
  /// **'Take vitamins'**
  String get routineStarterVitamins;

  /// No description provided for @routineStarterStretch.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get routineStarterStretch;

  /// No description provided for @routineFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New routine item'**
  String get routineFormTitleNew;

  /// No description provided for @routineFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit routine item'**
  String get routineFormTitleEdit;

  /// No description provided for @routineFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the routine item form'**
  String get routineFormResize;

  /// No description provided for @routineFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get routineFormCreate;

  /// No description provided for @routineFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get routineFormSave;

  /// No description provided for @routineFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get routineFieldName;

  /// No description provided for @routineFieldKind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get routineFieldKind;

  /// No description provided for @routineKindCheck.
  ///
  /// In en, this message translates to:
  /// **'Check off'**
  String get routineKindCheck;

  /// No description provided for @routineKindCounter.
  ///
  /// In en, this message translates to:
  /// **'Counter'**
  String get routineKindCounter;

  /// No description provided for @routineFieldTarget.
  ///
  /// In en, this message translates to:
  /// **'Target per day'**
  String get routineFieldTarget;

  /// No description provided for @routineFieldIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get routineFieldIcon;

  /// No description provided for @routineFieldColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get routineFieldColour;

  /// No description provided for @routineFieldOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get routineFieldOptional;

  /// No description provided for @routineErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the item a name.'**
  String get routineErrorNameRequired;

  /// No description provided for @routineErrorNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String routineErrorNameTooLong(int max);

  /// No description provided for @routineErrorTarget.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 9999.'**
  String get routineErrorTarget;

  /// No description provided for @routineSetValueTitle.
  ///
  /// In en, this message translates to:
  /// **'Set {name}'**
  String routineSetValueTitle(String name);

  /// No description provided for @routineSetValueHint.
  ///
  /// In en, this message translates to:
  /// **'The target is {target} a day.'**
  String routineSetValueHint(int target);

  /// No description provided for @routineSetValueField.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get routineSetValueField;

  /// No description provided for @routineSetValueSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get routineSetValueSave;

  /// No description provided for @routineErrorValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number, 0 or more.'**
  String get routineErrorValue;

  /// No description provided for @routineMiniTitle.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get routineMiniTitle;

  /// No description provided for @routineMiniCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String routineMiniCount(int done, int total);

  /// No description provided for @routineMiniOpen.
  ///
  /// In en, this message translates to:
  /// **'Open routine'**
  String get routineMiniOpen;

  /// No description provided for @fnotifyTitleShortBreak.
  ///
  /// In en, this message translates to:
  /// **'Time for a short break'**
  String get fnotifyTitleShortBreak;

  /// No description provided for @fnotifyTitleLongBreak.
  ///
  /// In en, this message translates to:
  /// **'Time for a long break'**
  String get fnotifyTitleLongBreak;

  /// No description provided for @fnotifyTitleBreakOver.
  ///
  /// In en, this message translates to:
  /// **'Break is over'**
  String get fnotifyTitleBreakOver;

  /// No description provided for @fnotifyBodyWork.
  ///
  /// In en, this message translates to:
  /// **'Your focus session is done.'**
  String get fnotifyBodyWork;

  /// Notification text when a focus session ends; {task} is the task title.
  ///
  /// In en, this message translates to:
  /// **'You finished a focus session on {task}.'**
  String fnotifyBodyWorkTask(String task);

  /// No description provided for @fnotifyBodyBreakOver.
  ///
  /// In en, this message translates to:
  /// **'Ready for the next focus session?'**
  String get fnotifyBodyBreakOver;

  /// No description provided for @focusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focusTitle;

  /// No description provided for @focusHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get focusHistory;

  /// No description provided for @focusSettings.
  ///
  /// In en, this message translates to:
  /// **'Timer settings'**
  String get focusSettings;

  /// No description provided for @focusPhaseWork.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focusPhaseWork;

  /// No description provided for @focusPhaseShortBreak.
  ///
  /// In en, this message translates to:
  /// **'Short break'**
  String get focusPhaseShortBreak;

  /// No description provided for @focusPhaseLongBreak.
  ///
  /// In en, this message translates to:
  /// **'Long break'**
  String get focusPhaseLongBreak;

  /// No description provided for @focusPhasePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get focusPhasePaused;

  /// No description provided for @focusPhaseFocusOver.
  ///
  /// In en, this message translates to:
  /// **'Focus time is up'**
  String get focusPhaseFocusOver;

  /// No description provided for @focusPhaseBreakOver.
  ///
  /// In en, this message translates to:
  /// **'Break is over'**
  String get focusPhaseBreakOver;

  /// No description provided for @focusPhaseReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to focus'**
  String get focusPhaseReady;

  /// Screen reader name of the timer when no task is chosen; {phase} is the phase or state, for example Focus.
  ///
  /// In en, this message translates to:
  /// **'{phase}'**
  String focusSemantics(String phase);

  /// Screen reader name of the timer with a task; for example Focus, on Write the report.
  ///
  /// In en, this message translates to:
  /// **'{phase}, on {task}'**
  String focusSemanticsTask(String phase, String task);

  /// No description provided for @focusStart.
  ///
  /// In en, this message translates to:
  /// **'Start focus'**
  String get focusStart;

  /// No description provided for @focusPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get focusPause;

  /// No description provided for @focusResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get focusResume;

  /// No description provided for @focusSkipToBreak.
  ///
  /// In en, this message translates to:
  /// **'Skip to break'**
  String get focusSkipToBreak;

  /// No description provided for @focusSkipBreak.
  ///
  /// In en, this message translates to:
  /// **'Skip break'**
  String get focusSkipBreak;

  /// No description provided for @focusStartBreak.
  ///
  /// In en, this message translates to:
  /// **'Start the break'**
  String get focusStartBreak;

  /// No description provided for @focusStartNextFocus.
  ///
  /// In en, this message translates to:
  /// **'Start focus'**
  String get focusStartNextFocus;

  /// No description provided for @focusStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get focusStop;

  /// No description provided for @focusCycle.
  ///
  /// In en, this message translates to:
  /// **'Focus session {n} of {total} in this set'**
  String focusCycle(int n, int total);

  /// No description provided for @focusTaskLabel.
  ///
  /// In en, this message translates to:
  /// **'Task to work on'**
  String get focusTaskLabel;

  /// No description provided for @focusTaskHint.
  ///
  /// In en, this message translates to:
  /// **'No task (free session)'**
  String get focusTaskHint;

  /// No description provided for @focusPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get focusPickerSearch;

  /// No description provided for @focusPickerSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get focusPickerSearchLabel;

  /// No description provided for @focusPickerNoResults.
  ///
  /// In en, this message translates to:
  /// **'No task matches.'**
  String get focusPickerNoResults;

  /// No description provided for @focusPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no open tasks.'**
  String get focusPickerEmpty;

  /// No description provided for @focusPickerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get focusPickerDone;

  /// No description provided for @focusPickerClear.
  ///
  /// In en, this message translates to:
  /// **'No task (free session)'**
  String get focusPickerClear;

  /// No description provided for @focusRecoveredTitle.
  ///
  /// In en, this message translates to:
  /// **'Your timer was restored'**
  String get focusRecoveredTitle;

  /// No description provided for @focusRecoveredBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{While the app was closed, 1 phase finished and was recorded.} other{While the app was closed, {count} phases finished and were recorded.}}'**
  String focusRecoveredBody(int count);

  /// No description provided for @focusReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'A long time passed while the app was closed'**
  String get focusReviewTitle;

  /// No description provided for @focusReviewBody.
  ///
  /// In en, this message translates to:
  /// **'{sessions, plural, one{About {away} passed, enough for 1 focus session.} other{About {away} passed, enough for {sessions} focus sessions.}} Count them as focus time?'**
  String focusReviewBody(int sessions, String away);

  /// No description provided for @focusReviewCredit.
  ///
  /// In en, this message translates to:
  /// **'{sessions, plural, one{Count 1 session} other{Count {sessions} sessions}}'**
  String focusReviewCredit(int sessions);

  /// No description provided for @focusReviewDiscard.
  ///
  /// In en, this message translates to:
  /// **'End without counting'**
  String get focusReviewDiscard;

  /// No description provided for @focusSwitchBanner.
  ///
  /// In en, this message translates to:
  /// **'A session is running. Switch to {task}?'**
  String focusSwitchBanner(String task);

  /// No description provided for @focusSwitchAction.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get focusSwitchAction;

  /// No description provided for @focusReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace the current session?'**
  String get focusReplaceTitle;

  /// No description provided for @focusReplaceMessage.
  ///
  /// In en, this message translates to:
  /// **'The time already worked is saved. A new session starts on {task}.'**
  String focusReplaceMessage(String task);

  /// No description provided for @focusReplaceMessageFree.
  ///
  /// In en, this message translates to:
  /// **'The time already worked is saved. A new free session starts.'**
  String get focusReplaceMessageFree;

  /// No description provided for @focusReplaceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get focusReplaceConfirm;

  /// No description provided for @focusReplaceCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep the current session'**
  String get focusReplaceCancel;

  /// No description provided for @focusTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get focusTodayTitle;

  /// No description provided for @focusGoalLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get focusGoalLabel;

  /// Focus time today against the daily goal, for example 45m of 2h.
  ///
  /// In en, this message translates to:
  /// **'{done} of {goal}'**
  String focusGoalFigure(String done, String goal);

  /// No description provided for @focusGoalMet.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get focusGoalMet;

  /// No description provided for @focusStreak.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day streak} other{{days} day streak}}'**
  String focusStreak(int days);

  /// No description provided for @focusSessionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 session} other{{count} sessions}}'**
  String focusSessionsCount(int count);

  /// No description provided for @focusTodaySessions.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sessions'**
  String get focusTodaySessions;

  /// No description provided for @focusTodayEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No sessions yet today'**
  String get focusTodayEmptyTitle;

  /// No description provided for @focusTodayEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Start the timer to log your first one.'**
  String get focusTodayEmptyBody;

  /// No description provided for @focusSessionFree.
  ///
  /// In en, this message translates to:
  /// **'Free session'**
  String get focusSessionFree;

  /// No description provided for @focusSessionStopped.
  ///
  /// In en, this message translates to:
  /// **'stopped early'**
  String get focusSessionStopped;

  /// Under a session: when it ran and for how long, for example 9:00 AM to 9:25 AM, 25m.
  ///
  /// In en, this message translates to:
  /// **'{range}, {length}'**
  String focusSessionLine(String range, String length);

  /// No description provided for @focusSessionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete session {title}'**
  String focusSessionDelete(String title);

  /// No description provided for @focusToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted the session {title}'**
  String focusToastDeleted(String title);

  /// No description provided for @focusSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Timer settings'**
  String get focusSettingsTitle;

  /// No description provided for @focusSettingsPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get focusSettingsPresets;

  /// No description provided for @focusPresetClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic 25 / 5 / 15'**
  String get focusPresetClassic;

  /// No description provided for @focusPresetShort.
  ///
  /// In en, this message translates to:
  /// **'Short 15 / 3 / 10'**
  String get focusPresetShort;

  /// No description provided for @focusPresetDeep.
  ///
  /// In en, this message translates to:
  /// **'Deep 45 / 10 / 20'**
  String get focusPresetDeep;

  /// No description provided for @focusPresetLong.
  ///
  /// In en, this message translates to:
  /// **'Long 90 / 20 / 30'**
  String get focusPresetLong;

  /// No description provided for @focusSettingsWork.
  ///
  /// In en, this message translates to:
  /// **'Focus length'**
  String get focusSettingsWork;

  /// No description provided for @focusSettingsShort.
  ///
  /// In en, this message translates to:
  /// **'Short break'**
  String get focusSettingsShort;

  /// No description provided for @focusSettingsLong.
  ///
  /// In en, this message translates to:
  /// **'Long break'**
  String get focusSettingsLong;

  /// No description provided for @focusSettingsEvery.
  ///
  /// In en, this message translates to:
  /// **'Long break after how many sessions'**
  String get focusSettingsEvery;

  /// No description provided for @focusSettingsAuto.
  ///
  /// In en, this message translates to:
  /// **'Start the next phase automatically'**
  String get focusSettingsAuto;

  /// No description provided for @focusSettingsAutoHelp.
  ///
  /// In en, this message translates to:
  /// **'When off, the timer waits at zero until you continue.'**
  String get focusSettingsAutoHelp;

  /// No description provided for @focusSettingsGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get focusSettingsGoal;

  /// No description provided for @focusSettingsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a length between 1 minute and 4 hours.'**
  String get focusSettingsInvalid;

  /// No description provided for @focusSettingsNote.
  ///
  /// In en, this message translates to:
  /// **'Changes apply to the next phase.'**
  String get focusSettingsNote;

  /// No description provided for @focusSettingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get focusSettingsSave;

  /// No description provided for @focusLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The timer could not be loaded'**
  String get focusLoadErrorTitle;

  /// No description provided for @focusLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your session is safe. Try again in a moment.'**
  String get focusLoadError;

  /// No description provided for @focusRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get focusRetry;

  /// No description provided for @fhistTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus history'**
  String get fhistTitle;

  /// No description provided for @fhistBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Focus'**
  String get fhistBack;

  /// No description provided for @fhistRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get fhistRangeLabel;

  /// No description provided for @fhistRange7.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get fhistRange7;

  /// No description provided for @fhistRange30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get fhistRange30;

  /// No description provided for @fhistRange90.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get fhistRange90;

  /// No description provided for @fhistTotal.
  ///
  /// In en, this message translates to:
  /// **'Total focus time'**
  String get fhistTotal;

  /// No description provided for @fhistBestDay.
  ///
  /// In en, this message translates to:
  /// **'Best day'**
  String get fhistBestDay;

  /// The day with the most focus time, for example 3h on Mon, Nov 2.
  ///
  /// In en, this message translates to:
  /// **'{time} on {date}'**
  String fhistBestDayValue(String time, DateTime date);

  /// No description provided for @fhistStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get fhistStreak;

  /// No description provided for @fhistByTask.
  ///
  /// In en, this message translates to:
  /// **'By task'**
  String get fhistByTask;

  /// No description provided for @fhistFreeSessions.
  ///
  /// In en, this message translates to:
  /// **'Free sessions'**
  String get fhistFreeSessions;

  /// Heading of one day in the history, for example Mon, Nov 2.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String fhistDayHeading(DateTime date);

  /// A day's total, for example 1h 15m in 3 sessions.
  ///
  /// In en, this message translates to:
  /// **'{time} in {sessions}'**
  String fhistDayTotal(String time, String sessions);

  /// No description provided for @fhistEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No focus sessions yet'**
  String get fhistEmptyTitle;

  /// No description provided for @fhistEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Sessions you finish appear here, newest first.'**
  String get fhistEmptyBody;

  /// No description provided for @fhistEmptyRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this range'**
  String get fhistEmptyRangeTitle;

  /// No description provided for @fhistEmptyRangeBody.
  ///
  /// In en, this message translates to:
  /// **'Try a longer range.'**
  String get fhistEmptyRangeBody;

  /// No description provided for @fhistLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The history could not be loaded'**
  String get fhistLoadErrorTitle;

  /// No description provided for @fhistLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your sessions are safe. Try again in a moment.'**
  String get fhistLoadError;

  /// No description provided for @fhistRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get fhistRetry;

  /// No description provided for @fminiRegion.
  ///
  /// In en, this message translates to:
  /// **'Focus timer'**
  String get fminiRegion;

  /// No description provided for @fminiOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Focus'**
  String get fminiOpen;

  /// No description provided for @fminiPause.
  ///
  /// In en, this message translates to:
  /// **'Pause focus'**
  String get fminiPause;

  /// No description provided for @fminiResume.
  ///
  /// In en, this message translates to:
  /// **'Resume focus'**
  String get fminiResume;

  /// No description provided for @fminiStop.
  ///
  /// In en, this message translates to:
  /// **'Stop focus'**
  String get fminiStop;

  /// No description provided for @fminiNext.
  ///
  /// In en, this message translates to:
  /// **'Start the next phase'**
  String get fminiNext;

  /// No description provided for @fminiRestored.
  ///
  /// In en, this message translates to:
  /// **'Session restored'**
  String get fminiRestored;

  /// No description provided for @fminiReview.
  ///
  /// In en, this message translates to:
  /// **'Review your focus time'**
  String get fminiReview;

  /// No description provided for @wellTitle.
  ///
  /// In en, this message translates to:
  /// **'Wellness'**
  String get wellTitle;

  /// No description provided for @wellHabitsLink.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get wellHabitsLink;

  /// No description provided for @wellGoalsButton.
  ///
  /// In en, this message translates to:
  /// **'Daily goals'**
  String get wellGoalsButton;

  /// No description provided for @wellRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get wellRetry;

  /// No description provided for @wellCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get wellCancel;

  /// No description provided for @wellOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get wellOptional;

  /// No description provided for @wellNone.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get wellNone;

  /// No description provided for @wellNothingChanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing has changed.'**
  String get wellNothingChanged;

  /// No description provided for @wellCardMood.
  ///
  /// In en, this message translates to:
  /// **'Mood'**
  String get wellCardMood;

  /// No description provided for @wellCardSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get wellCardSleep;

  /// No description provided for @wellCardWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get wellCardWater;

  /// No description provided for @wellCardSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get wellCardSteps;

  /// No description provided for @wellCardGratitude.
  ///
  /// In en, this message translates to:
  /// **'Gratitude'**
  String get wellCardGratitude;

  /// No description provided for @wellCardErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'{card} could not be loaded'**
  String wellCardErrorTitle(String card);

  /// No description provided for @wellCardError.
  ///
  /// In en, this message translates to:
  /// **'The other cards still work. Try again in a moment.'**
  String get wellCardError;

  /// No description provided for @wellTrendTitle.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String wellTrendTitle(int days);

  /// A date under the end of a chart, for example Nov 1.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String wellChartDate(DateTime date);

  /// A whole number grouped for the locale, for example 7,842.
  ///
  /// In en, this message translates to:
  /// **'{value}'**
  String wellNumber(int value);

  /// No description provided for @wellCount.
  ///
  /// In en, this message translates to:
  /// **'{count}/{max}'**
  String wellCount(int count, int max);

  /// No description provided for @wellDurationHm.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String wellDurationHm(int hours, int minutes);

  /// No description provided for @wellDurationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String wellDurationHours(int hours);

  /// No description provided for @wellDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String wellDurationMinutes(int minutes);

  /// No description provided for @wellStatAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get wellStatAverage;

  /// No description provided for @wellStatDailyAverage.
  ///
  /// In en, this message translates to:
  /// **'Daily average'**
  String get wellStatDailyAverage;

  /// No description provided for @wellStatStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get wellStatStreak;

  /// No description provided for @wellStatGoalStreak.
  ///
  /// In en, this message translates to:
  /// **'Days in a row at goal'**
  String get wellStatGoalStreak;

  /// No description provided for @wellStreakValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None yet} one{1 day} other{{count} days}}'**
  String wellStreakValue(int count);

  /// No description provided for @wellPrevDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get wellPrevDay;

  /// No description provided for @wellNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get wellNextDay;

  /// No description provided for @wellToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get wellToday;

  /// No description provided for @wellGoalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get wellGoalReached;

  /// No description provided for @wellGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily goals'**
  String get wellGoalsTitle;

  /// No description provided for @wellGoalsResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the daily goals sheet'**
  String get wellGoalsResize;

  /// No description provided for @wellGoalsNote.
  ///
  /// In en, this message translates to:
  /// **'Goals are kept on this device and are not shared with your other devices.'**
  String get wellGoalsNote;

  /// No description provided for @wellGoalWater.
  ///
  /// In en, this message translates to:
  /// **'Water, glasses a day'**
  String get wellGoalWater;

  /// No description provided for @wellGoalSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps a day'**
  String get wellGoalSteps;

  /// No description provided for @wellGoalSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep, hours a night'**
  String get wellGoalSleep;

  /// No description provided for @wellGoalsSave.
  ///
  /// In en, this message translates to:
  /// **'Save goals'**
  String get wellGoalsSave;

  /// No description provided for @wellGoalsErrorNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to {max}.'**
  String wellGoalsErrorNumber(int max);

  /// No description provided for @wellGoalsErrorSleep.
  ///
  /// In en, this message translates to:
  /// **'Enter hours from 1 minute to 16 hours, for example 7.5.'**
  String get wellGoalsErrorSleep;

  /// No description provided for @wellWaterLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} of {goal} glasses'**
  String wellWaterLabel(int count, int goal);

  /// No description provided for @wellWaterMore.
  ///
  /// In en, this message translates to:
  /// **'One more glass'**
  String get wellWaterMore;

  /// No description provided for @wellWaterLess.
  ///
  /// In en, this message translates to:
  /// **'One less glass'**
  String get wellWaterLess;

  /// No description provided for @wellWaterChartLabel.
  ///
  /// In en, this message translates to:
  /// **'Water over the last {days} days: {average} glasses a day on {logged} logged days.'**
  String wellWaterChartLabel(int days, String average, int logged);

  /// No description provided for @wellWaterChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No water logged in the last {days} days.'**
  String wellWaterChartEmpty(int days);

  /// No description provided for @wellStepsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} of {goal} steps'**
  String wellStepsLabel(String count, String goal);

  /// No description provided for @wellStepsField.
  ///
  /// In en, this message translates to:
  /// **'Steps today'**
  String get wellStepsField;

  /// No description provided for @wellStepsHint.
  ///
  /// In en, this message translates to:
  /// **'Type your step count'**
  String get wellStepsHint;

  /// No description provided for @wellStepsSave.
  ///
  /// In en, this message translates to:
  /// **'Save steps'**
  String get wellStepsSave;

  /// No description provided for @wellStepsError.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of steps, 0 or more.'**
  String get wellStepsError;

  /// No description provided for @wellStepsChartLabel.
  ///
  /// In en, this message translates to:
  /// **'Steps over the last {days} days: {average} a day on {logged} logged days.'**
  String wellStepsChartLabel(int days, String average, int logged);

  /// No description provided for @wellStepsChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No steps logged in the last {days} days.'**
  String wellStepsChartEmpty(int days);

  /// No description provided for @wellGratEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing written today. Note up to three things you are glad of.'**
  String get wellGratEmpty;

  /// No description provided for @wellGratCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {slots} written today'**
  String wellGratCount(int count, int slots);

  /// No description provided for @wellGratWrite.
  ///
  /// In en, this message translates to:
  /// **'Write today\'s gratitude'**
  String get wellGratWrite;

  /// No description provided for @wellGratEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit today\'s lines'**
  String get wellGratEdit;

  /// Title of the gratitude sheet, for example Gratitude for Sun, Nov 1, 2026.
  ///
  /// In en, this message translates to:
  /// **'Gratitude for {date}'**
  String wellGratSheetTitle(DateTime date);

  /// No description provided for @wellGratResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the gratitude sheet'**
  String get wellGratResize;

  /// No description provided for @wellGratErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Gratitude could not be loaded'**
  String get wellGratErrorTitle;

  /// No description provided for @wellGratLine.
  ///
  /// In en, this message translates to:
  /// **'Line {number}'**
  String wellGratLine(int number);

  /// No description provided for @wellGratHint.
  ///
  /// In en, this message translates to:
  /// **'Something you are glad of'**
  String get wellGratHint;

  /// No description provided for @wellGratSave.
  ///
  /// In en, this message translates to:
  /// **'Save lines'**
  String get wellGratSave;

  /// No description provided for @wellGratChartLabel.
  ///
  /// In en, this message translates to:
  /// **'Gratitude over the last {days} days: {total} lines on {daysLogged} days.'**
  String wellGratChartLabel(int days, int total, int daysLogged);

  /// No description provided for @wellGratDaysValue.
  ///
  /// In en, this message translates to:
  /// **'{logged} of {days}'**
  String wellGratDaysValue(int logged, int days);

  /// No description provided for @wellGratStatDays.
  ///
  /// In en, this message translates to:
  /// **'Days written'**
  String get wellGratStatDays;

  /// No description provided for @moodTitle.
  ///
  /// In en, this message translates to:
  /// **'Mood'**
  String get moodTitle;

  /// No description provided for @moodOpen.
  ///
  /// In en, this message translates to:
  /// **'Mood history'**
  String get moodOpen;

  /// No description provided for @moodLevelAwful.
  ///
  /// In en, this message translates to:
  /// **'Awful'**
  String get moodLevelAwful;

  /// No description provided for @moodLevelBad.
  ///
  /// In en, this message translates to:
  /// **'Bad'**
  String get moodLevelBad;

  /// No description provided for @moodLevelOkay.
  ///
  /// In en, this message translates to:
  /// **'Okay'**
  String get moodLevelOkay;

  /// No description provided for @moodLevelGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get moodLevelGood;

  /// No description provided for @moodLevelGreat.
  ///
  /// In en, this message translates to:
  /// **'Great'**
  String get moodLevelGreat;

  /// No description provided for @moodSelectorLabel.
  ///
  /// In en, this message translates to:
  /// **'How you feel'**
  String get moodSelectorLabel;

  /// No description provided for @moodPromptToday.
  ///
  /// In en, this message translates to:
  /// **'How do you feel today?'**
  String get moodPromptToday;

  /// Card title for a past day, for example How did you feel on Sat, Oct 31?
  ///
  /// In en, this message translates to:
  /// **'How did you feel on {date}?'**
  String moodPromptDate(DateTime date);

  /// No description provided for @moodNotLogged.
  ///
  /// In en, this message translates to:
  /// **'Not logged yet. Choose how you feel.'**
  String get moodNotLogged;

  /// No description provided for @moodLoggedAs.
  ///
  /// In en, this message translates to:
  /// **'Logged as {name}. Choose another level to change it.'**
  String moodLoggedAs(String name);

  /// No description provided for @moodNoteField.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get moodNoteField;

  /// No description provided for @moodNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get moodNoteHint;

  /// No description provided for @moodChooseLevel.
  ///
  /// In en, this message translates to:
  /// **'Choose how you feel first.'**
  String get moodChooseLevel;

  /// No description provided for @moodNothingChanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing has changed.'**
  String get moodNothingChanged;

  /// No description provided for @moodLog.
  ///
  /// In en, this message translates to:
  /// **'Log mood'**
  String get moodLog;

  /// No description provided for @moodUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update mood'**
  String get moodUpdate;

  /// No description provided for @moodRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove entry'**
  String get moodRemove;

  /// No description provided for @moodToastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Mood updated'**
  String get moodToastUpdated;

  /// No description provided for @moodToastRemoved.
  ///
  /// In en, this message translates to:
  /// **'Mood removed'**
  String get moodToastRemoved;

  /// No description provided for @moodDateField.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get moodDateField;

  /// No description provided for @moodChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Mood, last {days} days'**
  String moodChartTitle(int days);

  /// No description provided for @moodChartLabel.
  ///
  /// In en, this message translates to:
  /// **'Mood over the last {days} days: average {average} of 5 on {logged} logged days.'**
  String moodChartLabel(int days, String average, int logged);

  /// No description provided for @moodChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No mood logged in the last {days} days.'**
  String moodChartEmpty(int days);

  /// No description provided for @moodAverageValue.
  ///
  /// In en, this message translates to:
  /// **'{value} of 5'**
  String moodAverageValue(String value);

  /// No description provided for @moodHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get moodHistoryTitle;

  /// No description provided for @moodHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No mood logged in the last 30 days. Log today\'s above to start.'**
  String get moodHistoryEmpty;

  /// A day in the mood list, for example Sat, Oct 31.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String moodHistoryDate(DateTime date);

  /// No description provided for @moodHistoryRow.
  ///
  /// In en, this message translates to:
  /// **'{date}, {name}'**
  String moodHistoryRow(String date, String name);

  /// No description provided for @moodHistoryRowNote.
  ///
  /// In en, this message translates to:
  /// **'{date}, {name}. {note}'**
  String moodHistoryRowNote(String date, String name, String note);

  /// No description provided for @sleepTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get sleepTitle;

  /// No description provided for @sleepOpen.
  ///
  /// In en, this message translates to:
  /// **'Sleep history'**
  String get sleepOpen;

  /// No description provided for @sleepPromptToday.
  ///
  /// In en, this message translates to:
  /// **'Last night'**
  String get sleepPromptToday;

  /// Card title for a past night, for example The night ending on Sat, Oct 31.
  ///
  /// In en, this message translates to:
  /// **'The night ending on {date}'**
  String sleepPromptDate(DateTime date);

  /// No description provided for @sleepNotLogged.
  ///
  /// In en, this message translates to:
  /// **'Last night is not logged yet.'**
  String get sleepNotLogged;

  /// No description provided for @sleepLoggedAs.
  ///
  /// In en, this message translates to:
  /// **'Logged: {duration}. Change the times to edit it.'**
  String sleepLoggedAs(String duration);

  /// No description provided for @sleepBedtime.
  ///
  /// In en, this message translates to:
  /// **'Bedtime'**
  String get sleepBedtime;

  /// No description provided for @sleepWake.
  ///
  /// In en, this message translates to:
  /// **'Wake time'**
  String get sleepWake;

  /// No description provided for @sleepTimeHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get sleepTimeHint;

  /// No description provided for @sleepDuration.
  ///
  /// In en, this message translates to:
  /// **'Slept {duration}'**
  String sleepDuration(String duration);

  /// No description provided for @sleepDurationUnknown.
  ///
  /// In en, this message translates to:
  /// **'Choose both times to see how long you slept.'**
  String get sleepDurationUnknown;

  /// No description provided for @sleepCrossesMidnight.
  ///
  /// In en, this message translates to:
  /// **'The night crossed midnight: you woke the next day.'**
  String get sleepCrossesMidnight;

  /// No description provided for @sleepSameTime.
  ///
  /// In en, this message translates to:
  /// **'Same time twice counts as a full 24 hours.'**
  String get sleepSameTime;

  /// No description provided for @sleepGoalMet.
  ///
  /// In en, this message translates to:
  /// **'Goal of {goal} met.'**
  String sleepGoalMet(String goal);

  /// No description provided for @sleepGoalShort.
  ///
  /// In en, this message translates to:
  /// **'{short} under the {goal} goal.'**
  String sleepGoalShort(String short, String goal);

  /// No description provided for @sleepQualityField.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get sleepQualityField;

  /// No description provided for @sleepQualityHelp.
  ///
  /// In en, this message translates to:
  /// **'1 is poor, 5 is excellent. Choose it again to clear it.'**
  String get sleepQualityHelp;

  /// No description provided for @sleepNotesField.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get sleepNotesField;

  /// No description provided for @sleepNotesHint.
  ///
  /// In en, this message translates to:
  /// **'How did you sleep?'**
  String get sleepNotesHint;

  /// No description provided for @sleepChooseTimes.
  ///
  /// In en, this message translates to:
  /// **'Choose a bedtime and a wake time first.'**
  String get sleepChooseTimes;

  /// No description provided for @sleepNothingChanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing has changed.'**
  String get sleepNothingChanged;

  /// No description provided for @sleepLog.
  ///
  /// In en, this message translates to:
  /// **'Log sleep'**
  String get sleepLog;

  /// No description provided for @sleepUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update sleep'**
  String get sleepUpdate;

  /// No description provided for @sleepRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove night'**
  String get sleepRemove;

  /// No description provided for @sleepToastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Sleep updated'**
  String get sleepToastUpdated;

  /// No description provided for @sleepToastRemoved.
  ///
  /// In en, this message translates to:
  /// **'Sleep removed'**
  String get sleepToastRemoved;

  /// No description provided for @sleepDateField.
  ///
  /// In en, this message translates to:
  /// **'Night ending on'**
  String get sleepDateField;

  /// No description provided for @sleepGoalButton.
  ///
  /// In en, this message translates to:
  /// **'Goal: {duration}'**
  String sleepGoalButton(String duration);

  /// No description provided for @sleepChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep, last {days} days'**
  String sleepChartTitle(int days);

  /// No description provided for @sleepChartLabel.
  ///
  /// In en, this message translates to:
  /// **'Sleep over the last {days} days: {average} a night on {logged} logged nights.'**
  String sleepChartLabel(int days, String average, int logged);

  /// No description provided for @sleepChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sleep logged in the last {days} days.'**
  String sleepChartEmpty(int days);

  /// No description provided for @sleepStatAverage.
  ///
  /// In en, this message translates to:
  /// **'Average night'**
  String get sleepStatAverage;

  /// No description provided for @sleepStatConsistency.
  ///
  /// In en, this message translates to:
  /// **'Bedtime varies by'**
  String get sleepStatConsistency;

  /// No description provided for @sleepConsistencyNeedsTwo.
  ///
  /// In en, this message translates to:
  /// **'Needs 2 nights'**
  String get sleepConsistencyNeedsTwo;

  /// No description provided for @sleepHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Nights'**
  String get sleepHistoryTitle;

  /// No description provided for @sleepHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sleep logged in the last 30 days. Log last night above to start.'**
  String get sleepHistoryEmpty;

  /// The day a night ended in the sleep list, for example Sat, Oct 31.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String sleepHistoryDate(DateTime date);

  /// No description provided for @sleepHistoryRow.
  ///
  /// In en, this message translates to:
  /// **'{date}, {duration}'**
  String sleepHistoryRow(String date, String duration);

  /// No description provided for @sleepHistoryRowQuality.
  ///
  /// In en, this message translates to:
  /// **'{date}, {duration}, quality {quality} of 5'**
  String sleepHistoryRowQuality(String date, String duration, int quality);

  /// No description provided for @sleepHistoryTimes.
  ///
  /// In en, this message translates to:
  /// **'{bed} to {wake}'**
  String sleepHistoryTimes(String bed, String wake);

  /// No description provided for @gratTitle.
  ///
  /// In en, this message translates to:
  /// **'Gratitude'**
  String get gratTitle;

  /// No description provided for @gratOpen.
  ///
  /// In en, this message translates to:
  /// **'Gratitude journal'**
  String get gratOpen;

  /// No description provided for @gratDateField.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get gratDateField;

  /// No description provided for @gratTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get gratTodayTitle;

  /// Card title for a past day of the journal, for example Sat, Oct 31, 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String gratDayTitle(DateTime date);

  /// No description provided for @gratEmptyToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing written today yet. Note up to three things you are glad of.'**
  String get gratEmptyToday;

  /// No description provided for @gratEmptyDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written on this day. You can add lines now.'**
  String get gratEmptyDay;

  /// No description provided for @gratDayCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {slots} lines written.'**
  String gratDayCount(int count, int slots);

  /// No description provided for @gratFiguresTitle.
  ///
  /// In en, this message translates to:
  /// **'The last {days} days'**
  String gratFiguresTitle(int days);

  /// No description provided for @gratFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Find an entry'**
  String get gratFindTitle;

  /// No description provided for @gratSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search the journal'**
  String get gratSearchLabel;

  /// No description provided for @gratSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search your lines'**
  String get gratSearchHint;

  /// No description provided for @gratSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get gratSearchClear;

  /// No description provided for @gratSearchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 line found} other{{count} lines found}}'**
  String gratSearchCount(int count);

  /// No description provided for @gratSearchNone.
  ///
  /// In en, this message translates to:
  /// **'No line contains \"{query}\".'**
  String gratSearchNone(String query);

  /// No description provided for @gratSearchErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The search could not run'**
  String get gratSearchErrorTitle;

  /// No description provided for @gratRandom.
  ///
  /// In en, this message translates to:
  /// **'Show a random past entry'**
  String get gratRandom;

  /// No description provided for @gratRandomNone.
  ///
  /// In en, this message translates to:
  /// **'There are no earlier entries yet.'**
  String get gratRandomNone;

  /// The day of a journal line, for example Sat, Oct 31.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String gratEntryDate(DateTime date);

  /// No description provided for @gratEntryLabel.
  ///
  /// In en, this message translates to:
  /// **'{date}: {text}. Open that day.'**
  String gratEntryLabel(String date, String text);

  /// No description provided for @hydrTitle.
  ///
  /// In en, this message translates to:
  /// **'Water and steps'**
  String get hydrTitle;

  /// No description provided for @hydrOpen.
  ///
  /// In en, this message translates to:
  /// **'Water and steps'**
  String get hydrOpen;

  /// No description provided for @hydrOpenWater.
  ///
  /// In en, this message translates to:
  /// **'Water history'**
  String get hydrOpenWater;

  /// No description provided for @hydrOpenSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps history'**
  String get hydrOpenSteps;

  /// No description provided for @hydrDateField.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get hydrDateField;

  /// No description provided for @hydrGoals.
  ///
  /// In en, this message translates to:
  /// **'Set goals'**
  String get hydrGoals;

  /// No description provided for @wbrTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly wellbeing report'**
  String get wbrTitle;

  /// No description provided for @wbrOpen.
  ///
  /// In en, this message translates to:
  /// **'Weekly report'**
  String get wbrOpen;

  /// No description provided for @wbrPrevWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get wbrPrevWeek;

  /// No description provided for @wbrNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get wbrNextWeek;

  /// No description provided for @wbrThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get wbrThisWeek;

  /// No description provided for @wbrWeekField.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get wbrWeekField;

  /// A week as Monday to Sunday, for example Oct 26 to Nov 1, 2026.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String wbrWeekLabel(DateTime start, DateTime end);

  /// No description provided for @wbrLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The report could not be loaded'**
  String get wbrLoadErrorTitle;

  /// No description provided for @wbrLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your logs are safe. Try again in a moment.'**
  String get wbrLoadError;

  /// No description provided for @wbrEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged this week'**
  String get wbrEmptyTitle;

  /// No description provided for @wbrEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A report needs at least one log. Nothing is shown as zero, because an unlogged week is not a bad one.'**
  String get wbrEmptyBody;

  /// No description provided for @wbrEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Open wellness'**
  String get wbrEmptyAction;

  /// No description provided for @wbrMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'What is missing'**
  String get wbrMissingTitle;

  /// No description provided for @wbrMissingMood.
  ///
  /// In en, this message translates to:
  /// **'Mood: no entries this week.'**
  String get wbrMissingMood;

  /// No description provided for @wbrMissingSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep: no nights logged this week.'**
  String get wbrMissingSleep;

  /// No description provided for @wbrMissingWater.
  ///
  /// In en, this message translates to:
  /// **'Water: no glasses logged this week.'**
  String get wbrMissingWater;

  /// No description provided for @wbrMissingSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps: no step counts logged this week.'**
  String get wbrMissingSteps;

  /// No description provided for @wbrMissingGratitude.
  ///
  /// In en, this message translates to:
  /// **'Gratitude: no lines written this week.'**
  String get wbrMissingGratitude;

  /// No description provided for @wbrMoodAverage.
  ///
  /// In en, this message translates to:
  /// **'Average mood'**
  String get wbrMoodAverage;

  /// No description provided for @wbrSleepAverage.
  ///
  /// In en, this message translates to:
  /// **'Average night'**
  String get wbrSleepAverage;

  /// No description provided for @wbrSleepTotal.
  ///
  /// In en, this message translates to:
  /// **'Total slept'**
  String get wbrSleepTotal;

  /// No description provided for @wbrCountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Water and steps'**
  String get wbrCountsTitle;

  /// No description provided for @wbrWaterAverage.
  ///
  /// In en, this message translates to:
  /// **'Water per logged day'**
  String get wbrWaterAverage;

  /// No description provided for @wbrStepsAverage.
  ///
  /// In en, this message translates to:
  /// **'Steps per logged day'**
  String get wbrStepsAverage;

  /// No description provided for @wbrGlasses.
  ///
  /// In en, this message translates to:
  /// **'{value} glasses'**
  String wbrGlasses(String value);

  /// No description provided for @wbrGratitudeLines.
  ///
  /// In en, this message translates to:
  /// **'Lines written'**
  String get wbrGratitudeLines;

  /// No description provided for @wbrLastWeek.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get wbrLastWeek;

  /// No description provided for @wbrLines.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 line} other{{count} lines}}'**
  String wbrLines(int count);

  /// No description provided for @wbrDaysLogged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String wbrDaysLogged(int count);

  /// No description provided for @wbrDaysLoggedLabel.
  ///
  /// In en, this message translates to:
  /// **'Days logged'**
  String get wbrDaysLoggedLabel;

  /// No description provided for @wbrUp.
  ///
  /// In en, this message translates to:
  /// **'Up {value} on last week'**
  String wbrUp(String value);

  /// No description provided for @wbrDown.
  ///
  /// In en, this message translates to:
  /// **'Down {value} on last week'**
  String wbrDown(String value);

  /// No description provided for @wbrSame.
  ///
  /// In en, this message translates to:
  /// **'The same as last week'**
  String get wbrSame;

  /// No description provided for @wbrNoPrevious.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged last week to compare with'**
  String get wbrNoPrevious;

  /// No description provided for @wbrFigureLabel.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}. {comparison}.'**
  String wbrFigureLabel(String label, String value, String comparison);

  /// No description provided for @wbrBurnoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Burnout risk, as of today'**
  String get wbrBurnoutTitle;

  /// No description provided for @wbrBurnoutName.
  ///
  /// In en, this message translates to:
  /// **'Burnout risk'**
  String get wbrBurnoutName;

  /// No description provided for @wbrLevelLow.
  ///
  /// In en, this message translates to:
  /// **'Low risk'**
  String get wbrLevelLow;

  /// No description provided for @wbrLevelModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate risk'**
  String get wbrLevelModerate;

  /// No description provided for @wbrLevelHigh.
  ///
  /// In en, this message translates to:
  /// **'High risk'**
  String get wbrLevelHigh;

  /// No description provided for @wbrLevelCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical risk'**
  String get wbrLevelCritical;

  /// No description provided for @wbrAdviceLow.
  ///
  /// In en, this message translates to:
  /// **'You are in a balanced state. Keep it up.'**
  String get wbrAdviceLow;

  /// No description provided for @wbrAdviceModerate.
  ///
  /// In en, this message translates to:
  /// **'Some strain. Take short breaks and look at the overdue tasks.'**
  String get wbrAdviceModerate;

  /// No description provided for @wbrAdviceHigh.
  ///
  /// In en, this message translates to:
  /// **'High strain. Reduce your load, rest more and log your mood each day.'**
  String get wbrAdviceHigh;

  /// No description provided for @wbrAdviceCritical.
  ///
  /// In en, this message translates to:
  /// **'Very high strain. Rest, talk to someone you trust and cut back on commitments.'**
  String get wbrAdviceCritical;

  /// No description provided for @wbrRiskValue.
  ///
  /// In en, this message translates to:
  /// **'{percent}% risk'**
  String wbrRiskValue(int percent);

  /// No description provided for @wbrBalance.
  ///
  /// In en, this message translates to:
  /// **'Work-life balance: {score} of 10'**
  String wbrBalance(int score);

  /// No description provided for @wbrNotEnough.
  ///
  /// In en, this message translates to:
  /// **'Not enough data to tell yet.'**
  String get wbrNotEnough;

  /// No description provided for @wbrNeedsMood.
  ///
  /// In en, this message translates to:
  /// **'Mood entries from the last 7 days.'**
  String get wbrNeedsMood;

  /// No description provided for @wbrNeedsSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep logs from the last 7 days.'**
  String get wbrNeedsSleep;

  /// No description provided for @wbrNeedsFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus sessions from the last 14 days.'**
  String get wbrNeedsFocus;

  /// No description provided for @wbrFactorOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue tasks'**
  String get wbrFactorOverdue;

  /// No description provided for @wbrFactorMood.
  ///
  /// In en, this message translates to:
  /// **'Mood'**
  String get wbrFactorMood;

  /// No description provided for @wbrFactorSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get wbrFactorSleep;

  /// No description provided for @wbrFactorFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus days'**
  String get wbrFactorFocus;

  /// No description provided for @wbrNoData.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get wbrNoData;

  /// No description provided for @wbrDetailOverdue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tasks past due} one{1 task past due} other{{count} tasks past due}}'**
  String wbrDetailOverdue(int count);

  /// No description provided for @wbrDetailMood.
  ///
  /// In en, this message translates to:
  /// **'Average {average} of 5'**
  String wbrDetailMood(String average);

  /// No description provided for @wbrDetailSleep.
  ///
  /// In en, this message translates to:
  /// **'Average {average} hours a night'**
  String wbrDetailSleep(String average);

  /// No description provided for @wbrDetailFocus.
  ///
  /// In en, this message translates to:
  /// **'{count} of the last 7 days'**
  String wbrDetailFocus(int count);

  /// No description provided for @wbrScoreFine.
  ///
  /// In en, this message translates to:
  /// **'Fine'**
  String get wbrScoreFine;

  /// No description provided for @wbrScoreMild.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get wbrScoreMild;

  /// No description provided for @wbrScoreStrained.
  ///
  /// In en, this message translates to:
  /// **'Strained'**
  String get wbrScoreStrained;

  /// No description provided for @wbrScorePoor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get wbrScorePoor;

  /// No description provided for @wbrFactorRow.
  ///
  /// In en, this message translates to:
  /// **'{name}: {detail}. {state}.'**
  String wbrFactorRow(String name, String detail, String state);

  /// No description provided for @wbrFactorNoData.
  ///
  /// In en, this message translates to:
  /// **'{name}: no data yet, left out of the total.'**
  String wbrFactorNoData(String name);

  /// No description provided for @goalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goalsTitle;

  /// No description provided for @goalsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add goal'**
  String get goalsAdd;

  /// No description provided for @goalsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get goalsCancel;

  /// No description provided for @goalsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get goalsRetry;

  /// No description provided for @goalsOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get goalsOptional;

  /// No description provided for @goalsQuarterFirst.
  ///
  /// In en, this message translates to:
  /// **'{year} Q1'**
  String goalsQuarterFirst(int year);

  /// No description provided for @goalsQuarterSecond.
  ///
  /// In en, this message translates to:
  /// **'{year} Q2'**
  String goalsQuarterSecond(int year);

  /// No description provided for @goalsQuarterThird.
  ///
  /// In en, this message translates to:
  /// **'{year} Q3'**
  String goalsQuarterThird(int year);

  /// No description provided for @goalsQuarterFourth.
  ///
  /// In en, this message translates to:
  /// **'{year} Q4'**
  String goalsQuarterFourth(int year);

  /// No description provided for @goalsQuarterField.
  ///
  /// In en, this message translates to:
  /// **'Quarter'**
  String get goalsQuarterField;

  /// No description provided for @goalsPrevQuarter.
  ///
  /// In en, this message translates to:
  /// **'Previous quarter'**
  String get goalsPrevQuarter;

  /// No description provided for @goalsNextQuarter.
  ///
  /// In en, this message translates to:
  /// **'Next quarter'**
  String get goalsNextQuarter;

  /// No description provided for @goalsThisQuarter.
  ///
  /// In en, this message translates to:
  /// **'This quarter'**
  String get goalsThisQuarter;

  /// No description provided for @goalsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Goals could not be loaded'**
  String get goalsLoadErrorTitle;

  /// No description provided for @goalsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your goals are safe. Try again in a moment.'**
  String get goalsLoadError;

  /// No description provided for @goalsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No goals for {quarter} yet'**
  String goalsEmptyTitle(String quarter);

  /// No description provided for @goalsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A goal is something you want to reach this quarter. Give it two or three key results, which are numbers you can measure, such as books read or kilometres run. Its progress is the average of its key results, and you can link the tasks, habits and projects that serve it.'**
  String get goalsEmptyBody;

  /// No description provided for @goalsEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add a goal'**
  String get goalsEmptyAction;

  /// No description provided for @goalsEmptyOthers.
  ///
  /// In en, this message translates to:
  /// **'Other quarters have goals:'**
  String get goalsEmptyOthers;

  /// No description provided for @goalsGoToQuarter.
  ///
  /// In en, this message translates to:
  /// **'{quarter} ({count})'**
  String goalsGoToQuarter(String quarter, int count);

  /// No description provided for @goalsCheckInTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly check-in'**
  String get goalsCheckInTitle;

  /// No description provided for @goalsCheckInMessage.
  ///
  /// In en, this message translates to:
  /// **'Update your key results so this quarter\'s progress stays honest.'**
  String get goalsCheckInMessage;

  /// No description provided for @goalsCheckInDone.
  ///
  /// In en, this message translates to:
  /// **'Done for this week'**
  String get goalsCheckInDone;

  /// No description provided for @goalsStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get goalsStatusActive;

  /// No description provided for @goalsStatusAchieved.
  ///
  /// In en, this message translates to:
  /// **'Achieved'**
  String get goalsStatusAchieved;

  /// No description provided for @goalsStatusAbandoned.
  ///
  /// In en, this message translates to:
  /// **'Abandoned'**
  String get goalsStatusAbandoned;

  /// No description provided for @goalsNoKeyResults.
  ///
  /// In en, this message translates to:
  /// **'No key results yet, so there is no progress to show.'**
  String get goalsNoKeyResults;

  /// No description provided for @goalsNoKeyResultsHelp.
  ///
  /// In en, this message translates to:
  /// **'Add a key result to measure this goal.'**
  String get goalsNoKeyResultsHelp;

  /// No description provided for @goalsProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Progress of {goal}'**
  String goalsProgressLabel(String goal);

  /// No description provided for @goalsPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String goalsPercent(int percent);

  /// No description provided for @goalsNothingLinked.
  ///
  /// In en, this message translates to:
  /// **'Nothing linked yet'**
  String get goalsNothingLinked;

  /// No description provided for @goalsNothingLinkedHelp.
  ///
  /// In en, this message translates to:
  /// **'Link a task, habit or project that serves this goal.'**
  String get goalsNothingLinkedHelp;

  /// No description provided for @goalsListSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get goalsListSeparator;

  /// No description provided for @goalsCountTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task} other{{count} tasks}}'**
  String goalsCountTasks(int count);

  /// No description provided for @goalsCountHabits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 habit} other{{count} habits}}'**
  String goalsCountHabits(int count);

  /// No description provided for @goalsCountProjects.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 project} other{{count} projects}}'**
  String goalsCountProjects(int count);

  /// No description provided for @goalsShowKeyResults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Show 1 key result} other{Show {count} key results}}'**
  String goalsShowKeyResults(int count);

  /// No description provided for @goalsHideKeyResults.
  ///
  /// In en, this message translates to:
  /// **'Hide key results'**
  String get goalsHideKeyResults;

  /// No description provided for @goalsAddKeyResult.
  ///
  /// In en, this message translates to:
  /// **'Add a key result'**
  String get goalsAddKeyResult;

  /// No description provided for @goalsKeyResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Key results'**
  String get goalsKeyResultsTitle;

  /// No description provided for @goalsLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked work'**
  String get goalsLinkedTitle;

  /// No description provided for @goalsOpenLabel.
  ///
  /// In en, this message translates to:
  /// **'Open {goal}'**
  String goalsOpenLabel(String goal);

  /// No description provided for @goalsMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {goal}'**
  String goalsMenuLabel(String goal);

  /// No description provided for @goalsMenuOpen.
  ///
  /// In en, this message translates to:
  /// **'Open details'**
  String get goalsMenuOpen;

  /// No description provided for @goalsMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get goalsMenuEdit;

  /// No description provided for @goalsMenuAddKeyResult.
  ///
  /// In en, this message translates to:
  /// **'Add a key result'**
  String get goalsMenuAddKeyResult;

  /// No description provided for @goalsMenuLink.
  ///
  /// In en, this message translates to:
  /// **'Link a task, habit or project'**
  String get goalsMenuLink;

  /// No description provided for @goalsMenuAchieved.
  ///
  /// In en, this message translates to:
  /// **'Mark achieved'**
  String get goalsMenuAchieved;

  /// No description provided for @goalsMenuAbandon.
  ///
  /// In en, this message translates to:
  /// **'Abandon'**
  String get goalsMenuAbandon;

  /// No description provided for @goalsMenuReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get goalsMenuReopen;

  /// No description provided for @goalsMenuDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Copy to the next quarter'**
  String get goalsMenuDuplicate;

  /// No description provided for @goalsMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get goalsMenuDelete;

  /// No description provided for @goalsKrValue.
  ///
  /// In en, this message translates to:
  /// **'{current} of {target}'**
  String goalsKrValue(num current, num target);

  /// No description provided for @goalsKrValueUnit.
  ///
  /// In en, this message translates to:
  /// **'{current} of {target} {unit}'**
  String goalsKrValueUnit(num current, num target, String unit);

  /// No description provided for @goalsKrEditValue.
  ///
  /// In en, this message translates to:
  /// **'{title}: {value}. Change the value.'**
  String goalsKrEditValue(String title, String value);

  /// No description provided for @goalsKrLessFor.
  ///
  /// In en, this message translates to:
  /// **'Lower {title}'**
  String goalsKrLessFor(String title);

  /// No description provided for @goalsKrMoreFor.
  ///
  /// In en, this message translates to:
  /// **'Raise {title}'**
  String goalsKrMoreFor(String title);

  /// No description provided for @goalsKrProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Progress of {title}'**
  String goalsKrProgressLabel(String title);

  /// No description provided for @goalsKrMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {title}'**
  String goalsKrMenuLabel(String title);

  /// No description provided for @goalsKrLess.
  ///
  /// In en, this message translates to:
  /// **'Lower the value'**
  String get goalsKrLess;

  /// No description provided for @goalsKrMore.
  ///
  /// In en, this message translates to:
  /// **'Raise the value'**
  String get goalsKrMore;

  /// No description provided for @goalsKrUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update value'**
  String get goalsKrUpdate;

  /// No description provided for @goalsKrTargetLine.
  ///
  /// In en, this message translates to:
  /// **'Target: {target} {unit}'**
  String goalsKrTargetLine(num target, String unit);

  /// No description provided for @goalsFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get goalsFormTitleNew;

  /// No description provided for @goalsFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get goalsFormTitleEdit;

  /// No description provided for @goalsFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the goal form'**
  String get goalsFormResize;

  /// No description provided for @goalsFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Create goal'**
  String get goalsFormCreate;

  /// No description provided for @goalsFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get goalsFormSave;

  /// No description provided for @goalsFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get goalsFieldTitle;

  /// No description provided for @goalsFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get goalsFieldDescription;

  /// No description provided for @goalsDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Why this goal matters'**
  String get goalsDescriptionHint;

  /// No description provided for @goalsFieldIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get goalsFieldIcon;

  /// No description provided for @goalsFieldColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get goalsFieldColour;

  /// No description provided for @goalsErrorTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the goal a title.'**
  String get goalsErrorTitleRequired;

  /// No description provided for @goalsErrorTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String goalsErrorTooLong(int max);

  /// No description provided for @goalsErrorNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number, 0 or more.'**
  String get goalsErrorNumber;

  /// No description provided for @goalsErrorTarget.
  ///
  /// In en, this message translates to:
  /// **'Enter a target above 0.'**
  String get goalsErrorTarget;

  /// No description provided for @goalsKrFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New key result'**
  String get goalsKrFormTitleNew;

  /// No description provided for @goalsKrFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit key result'**
  String get goalsKrFormTitleEdit;

  /// No description provided for @goalsKrFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the key result sheet'**
  String get goalsKrFormResize;

  /// No description provided for @goalsKrAdd.
  ///
  /// In en, this message translates to:
  /// **'Add key result'**
  String get goalsKrAdd;

  /// No description provided for @goalsKrFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Key result'**
  String get goalsKrFieldTitle;

  /// No description provided for @goalsKrTitleHint.
  ///
  /// In en, this message translates to:
  /// **'For example, books finished'**
  String get goalsKrTitleHint;

  /// No description provided for @goalsKrFieldCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current value'**
  String get goalsKrFieldCurrent;

  /// No description provided for @goalsKrFieldTarget.
  ///
  /// In en, this message translates to:
  /// **'Target value'**
  String get goalsKrFieldTarget;

  /// No description provided for @goalsKrFieldUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get goalsKrFieldUnit;

  /// No description provided for @goalsKrUnitHint.
  ///
  /// In en, this message translates to:
  /// **'For example, books'**
  String get goalsKrUnitHint;

  /// No description provided for @goalsLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link to this goal'**
  String get goalsLinkTitle;

  /// No description provided for @goalsLinkResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the link sheet'**
  String get goalsLinkResize;

  /// No description provided for @goalsLinkType.
  ///
  /// In en, this message translates to:
  /// **'What to link'**
  String get goalsLinkType;

  /// No description provided for @goalsLinkTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get goalsLinkTask;

  /// No description provided for @goalsLinkHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get goalsLinkHabit;

  /// No description provided for @goalsLinkProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get goalsLinkProject;

  /// No description provided for @goalsLinkSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get goalsLinkSearch;

  /// No description provided for @goalsLinkSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get goalsLinkSearchClear;

  /// No description provided for @goalsLinkTypeToSearch.
  ///
  /// In en, this message translates to:
  /// **'Type part of a task\'s title to find it.'**
  String get goalsLinkTypeToSearch;

  /// No description provided for @goalsLinkNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing to link here. Everything that matches is already linked.'**
  String get goalsLinkNone;

  /// No description provided for @goalsLinkErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The list could not be loaded'**
  String get goalsLinkErrorTitle;

  /// No description provided for @goalsLinkError.
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get goalsLinkError;

  /// No description provided for @goalsLinkAction.
  ///
  /// In en, this message translates to:
  /// **'Link {name}'**
  String goalsLinkAction(String name);

  /// No description provided for @goalsUnlinkAction.
  ///
  /// In en, this message translates to:
  /// **'Unlink {name}'**
  String goalsUnlinkAction(String name);

  /// No description provided for @goalsLinkDone.
  ///
  /// In en, this message translates to:
  /// **'{name} (done)'**
  String goalsLinkDone(String name);

  /// No description provided for @goalsDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get goalsDetailTitle;

  /// No description provided for @goalsDetailResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the goal panel'**
  String get goalsDetailResize;

  /// No description provided for @goalsDetailErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The goal could not be loaded'**
  String get goalsDetailErrorTitle;

  /// No description provided for @goalsDetailGone.
  ///
  /// In en, this message translates to:
  /// **'This goal no longer exists.'**
  String get goalsDetailGone;

  /// No description provided for @goalsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {goal}?'**
  String goalsDeleteTitle(String goal);

  /// No description provided for @goalsDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The goal and what belongs to it are removed. You can undo this right after.'**
  String get goalsDeleteMessage;

  /// No description provided for @goalsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get goalsDeleteConfirm;

  /// No description provided for @goalsDeleteKeyResults.
  ///
  /// In en, this message translates to:
  /// **'Key results'**
  String get goalsDeleteKeyResults;

  /// No description provided for @goalsDeleteLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get goalsDeleteLinks;

  /// No description provided for @goalsToastAchieved.
  ///
  /// In en, this message translates to:
  /// **'{goal} marked achieved'**
  String goalsToastAchieved(String goal);

  /// No description provided for @goalsToastAbandoned.
  ///
  /// In en, this message translates to:
  /// **'{goal} abandoned'**
  String goalsToastAbandoned(String goal);

  /// No description provided for @goalsToastReopened.
  ///
  /// In en, this message translates to:
  /// **'{goal} reopened'**
  String goalsToastReopened(String goal);

  /// No description provided for @goalsToastDuplicated.
  ///
  /// In en, this message translates to:
  /// **'{goal} copied to {quarter}'**
  String goalsToastDuplicated(String goal, String quarter);

  /// No description provided for @goalsToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'{goal} deleted'**
  String goalsToastDeleted(String goal);

  /// No description provided for @goalsToastKeyResultDeleted.
  ///
  /// In en, this message translates to:
  /// **'{title} deleted'**
  String goalsToastKeyResultDeleted(String title);

  /// No description provided for @goalsToastUnlinked.
  ///
  /// In en, this message translates to:
  /// **'{name} unlinked'**
  String goalsToastUnlinked(String name);

  /// No description provided for @milesTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get milesTitle;

  /// No description provided for @milesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add milestone'**
  String get milesAdd;

  /// No description provided for @milesAllLink.
  ///
  /// In en, this message translates to:
  /// **'All milestones'**
  String get milesAllLink;

  /// No description provided for @milesCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get milesCancel;

  /// No description provided for @milesRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get milesRetry;

  /// No description provided for @milesOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get milesOptional;

  /// No description provided for @milesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No milestones in this project'**
  String get milesEmpty;

  /// No description provided for @milesLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones could not be loaded'**
  String get milesLoadErrorTitle;

  /// No description provided for @milesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your milestones are safe. Try again in a moment.'**
  String get milesLoadError;

  /// No description provided for @milesStateUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get milesStateUpcoming;

  /// No description provided for @milesStateInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get milesStateInProgress;

  /// No description provided for @milesStateCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get milesStateCompleted;

  /// No description provided for @milesStateMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get milesStateMissed;

  /// No description provided for @milesDueNone.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get milesDueNone;

  /// Due date of a milestone due today, for example Due today, Nov 1.
  ///
  /// In en, this message translates to:
  /// **'Due today, {date}'**
  String milesDueToday(DateTime date);

  /// Due date of a future milestone, for example Due Nov 8, in 7 days.
  ///
  /// In en, this message translates to:
  /// **'Due {date}, {days, plural, one{in 1 day} other{in {days} days}}'**
  String milesDueFuture(DateTime date, int days);

  /// Due date of a missed milestone, for example Was due Oct 25, 7 days overdue.
  ///
  /// In en, this message translates to:
  /// **'Was due {date}, {days, plural, one{1 day overdue} other{{days} days overdue}}'**
  String milesDueOverdue(DateTime date, int days);

  /// A date over a mark of the milestone timeline, for example Nov 8.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String milesTimelineDate(DateTime date);

  /// No description provided for @milesTasksDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} tasks done'**
  String milesTasksDone(int done, int total);

  /// No description provided for @milesNoTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks linked yet'**
  String get milesNoTasks;

  /// No description provided for @milesProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Task progress of {name}'**
  String milesProgressLabel(String name);

  /// No description provided for @milesCompleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Complete {name}'**
  String milesCompleteLabel(String name);

  /// No description provided for @milesReopenLabel.
  ///
  /// In en, this message translates to:
  /// **'Reopen {name}'**
  String milesReopenLabel(String name);

  /// No description provided for @milesMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String milesMenuLabel(String name);

  /// No description provided for @milesMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get milesMenuEdit;

  /// No description provided for @milesMenuTasks.
  ///
  /// In en, this message translates to:
  /// **'Link tasks'**
  String get milesMenuTasks;

  /// No description provided for @milesMenuMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get milesMenuMoveUp;

  /// No description provided for @milesMenuMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get milesMenuMoveDown;

  /// No description provided for @milesMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get milesMenuDelete;

  /// No description provided for @milesFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New milestone'**
  String get milesFormTitleNew;

  /// No description provided for @milesFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit milestone'**
  String get milesFormTitleEdit;

  /// No description provided for @milesFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the milestone form'**
  String get milesFormResize;

  /// No description provided for @milesFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Create milestone'**
  String get milesFormCreate;

  /// No description provided for @milesFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get milesFormSave;

  /// No description provided for @milesFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get milesFieldName;

  /// No description provided for @milesFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get milesFieldDescription;

  /// No description provided for @milesFieldDue.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get milesFieldDue;

  /// No description provided for @milesDueHint.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get milesDueHint;

  /// No description provided for @milesErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the milestone a name.'**
  String get milesErrorNameRequired;

  /// No description provided for @milesErrorTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String milesErrorTooLong(int max);

  /// No description provided for @milesTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks for {name}'**
  String milesTasksTitle(String name);

  /// No description provided for @milesTasksResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the task panel'**
  String get milesTasksResize;

  /// No description provided for @milesTasksHelp.
  ///
  /// In en, this message translates to:
  /// **'Link the tasks that finish this milestone. Its progress is how many of them are done.'**
  String get milesTasksHelp;

  /// No description provided for @milesTasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'This project has no tasks to link yet.'**
  String get milesTasksEmpty;

  /// No description provided for @milesTasksErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The tasks could not be loaded'**
  String get milesTasksErrorTitle;

  /// No description provided for @milesTaskElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Linked to {name}'**
  String milesTaskElsewhere(String name);

  /// No description provided for @milesLinkTask.
  ///
  /// In en, this message translates to:
  /// **'Link {title}'**
  String milesLinkTask(String title);

  /// No description provided for @milesUnlinkTask.
  ///
  /// In en, this message translates to:
  /// **'Unlink {title}'**
  String milesUnlinkTask(String title);

  /// No description provided for @milesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String milesDeleteTitle(String name);

  /// No description provided for @milesDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The milestone is removed. Its tasks are kept and unlinked from it. You can undo this right after.'**
  String get milesDeleteMessage;

  /// No description provided for @milesDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete milestone'**
  String get milesDeleteConfirm;

  /// No description provided for @milesDeleteTasks.
  ///
  /// In en, this message translates to:
  /// **'Linked tasks, kept and unlinked'**
  String get milesDeleteTasks;

  /// No description provided for @milesToastCompleted.
  ///
  /// In en, this message translates to:
  /// **'{name} completed'**
  String milesToastCompleted(String name);

  /// No description provided for @milesToastReopened.
  ///
  /// In en, this message translates to:
  /// **'{name} reopened'**
  String milesToastReopened(String name);

  /// No description provided for @milesToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted'**
  String milesToastDeleted(String name);

  /// No description provided for @milesOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get milesOverviewTitle;

  /// No description provided for @milesProjectsLink.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get milesProjectsLink;

  /// No description provided for @milesOverviewEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No milestones yet'**
  String get milesOverviewEmptyTitle;

  /// No description provided for @milesOverviewEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A milestone is a dated checkpoint inside a project. Add one from a project\'s page and it appears here with the others.'**
  String get milesOverviewEmptyBody;

  /// No description provided for @milesGroupMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get milesGroupMissed;

  /// No description provided for @milesGroupOpen.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get milesGroupOpen;

  /// No description provided for @milesGroupCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get milesGroupCompleted;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly review'**
  String get reviewTitle;

  /// No description provided for @reviewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pause. Take stock. Plan the week ahead.'**
  String get reviewSubtitle;

  /// No description provided for @reviewOpenRituals.
  ///
  /// In en, this message translates to:
  /// **'Daily rituals'**
  String get reviewOpenRituals;

  /// No description provided for @reviewPastShow.
  ///
  /// In en, this message translates to:
  /// **'Past reviews'**
  String get reviewPastShow;

  /// No description provided for @reviewPastHide.
  ///
  /// In en, this message translates to:
  /// **'Hide past reviews'**
  String get reviewPastHide;

  /// No description provided for @reviewPrevWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get reviewPrevWeek;

  /// No description provided for @reviewNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get reviewNextWeek;

  /// No description provided for @reviewThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get reviewThisWeek;

  /// The week a review covers, for example Nov 2 to Nov 8.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String reviewWeekLabel(DateTime start, DateTime end);

  /// No description provided for @reviewStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get reviewStatusDraft;

  /// Shown beside the week once the review is completed, for example Completed Nov 9, 2026.
  ///
  /// In en, this message translates to:
  /// **'Completed {date}'**
  String reviewStatusDone(DateTime date);

  /// No description provided for @reviewComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete review'**
  String get reviewComplete;

  /// No description provided for @reviewCompletedToast.
  ///
  /// In en, this message translates to:
  /// **'Review saved.'**
  String get reviewCompletedToast;

  /// No description provided for @reviewDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get reviewDiscard;

  /// No description provided for @reviewDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this draft?'**
  String get reviewDiscardTitle;

  /// No description provided for @reviewDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes what you wrote for this week\'s review. The summary above stays.'**
  String get reviewDiscardBody;

  /// No description provided for @reviewDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get reviewDiscardConfirm;

  /// No description provided for @reviewDiscardKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep draft'**
  String get reviewDiscardKeep;

  /// No description provided for @reviewDraftPending.
  ///
  /// In en, this message translates to:
  /// **'Saving shortly'**
  String get reviewDraftPending;

  /// No description provided for @reviewDraftSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get reviewDraftSaving;

  /// No description provided for @reviewDraftSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get reviewDraftSaved;

  /// No description provided for @reviewDraftFailed.
  ///
  /// In en, this message translates to:
  /// **'Not saved yet. Your text is still here.'**
  String get reviewDraftFailed;

  /// No description provided for @reviewDraftRetry.
  ///
  /// In en, this message translates to:
  /// **'Try saving again'**
  String get reviewDraftRetry;

  /// No description provided for @reviewSectionError.
  ///
  /// In en, this message translates to:
  /// **'This section could not be loaded'**
  String get reviewSectionError;

  /// No description provided for @reviewSectionErrorBody.
  ///
  /// In en, this message translates to:
  /// **'The rest of the review is unaffected. Try again in a moment.'**
  String get reviewSectionErrorBody;

  /// No description provided for @reviewSectionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get reviewSectionRetry;

  /// No description provided for @reviewRowError.
  ///
  /// In en, this message translates to:
  /// **'Your notes for this week could not be loaded'**
  String get reviewRowError;

  /// No description provided for @reviewNotTracked.
  ///
  /// In en, this message translates to:
  /// **'Not tracked'**
  String get reviewNotTracked;

  /// No description provided for @reviewPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String reviewPercent(int percent);

  /// How a figure compares with the week before. direction is up, down or same.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, up{Up {value}% on last week} down{Down {value}% on last week} other{Same as last week}}'**
  String reviewChange(String direction, int value);

  /// How habit consistency compares with the week before, in percentage points. direction is up, down or same.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, up{Up {value, plural, one{1 point} other{{value} points}} on last week} down{Down {value, plural, one{1 point} other{{value} points}} on last week} other{Same as last week}}'**
  String reviewChangePoints(String direction, int value);

  /// No description provided for @reviewGlanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Week at a glance'**
  String get reviewGlanceTitle;

  /// No description provided for @reviewGlanceCompleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed'**
  String get reviewGlanceCompleted;

  /// No description provided for @reviewGlanceSlipped.
  ///
  /// In en, this message translates to:
  /// **'Still open from this week'**
  String get reviewGlanceSlipped;

  /// No description provided for @reviewGlanceQuiet.
  ///
  /// In en, this message translates to:
  /// **'A quiet week: nothing was completed and nothing dated this week is still open.'**
  String get reviewGlanceQuiet;

  /// No description provided for @reviewHabitsFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Habits and focus'**
  String get reviewHabitsFocusTitle;

  /// No description provided for @reviewHabitRate.
  ///
  /// In en, this message translates to:
  /// **'Habit consistency'**
  String get reviewHabitRate;

  /// No description provided for @reviewHabitDays.
  ///
  /// In en, this message translates to:
  /// **'{done} of {eligible} days'**
  String reviewHabitDays(int done, int eligible);

  /// No description provided for @reviewHabitNotStarted.
  ///
  /// In en, this message translates to:
  /// **'No habit day has counted yet.'**
  String get reviewHabitNotStarted;

  /// No description provided for @reviewNoHabits.
  ///
  /// In en, this message translates to:
  /// **'No habits yet.'**
  String get reviewNoHabits;

  /// No description provided for @reviewFocusTime.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get reviewFocusTime;

  /// No description provided for @reviewWellnessTitle.
  ///
  /// In en, this message translates to:
  /// **'Mood and sleep'**
  String get reviewWellnessTitle;

  /// No description provided for @reviewWellnessEmpty.
  ///
  /// In en, this message translates to:
  /// **'No mood or sleep was logged this week.'**
  String get reviewWellnessEmpty;

  /// No description provided for @reviewMoodAverage.
  ///
  /// In en, this message translates to:
  /// **'Average mood'**
  String get reviewMoodAverage;

  /// No description provided for @reviewMoodValue.
  ///
  /// In en, this message translates to:
  /// **'{value} of 5'**
  String reviewMoodValue(double value);

  /// How the mean mood compares with the week before. direction is up, down or same.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, up{Up {value} on last week} down{Down {value} on last week} other{Same as last week}}'**
  String reviewMoodChange(String direction, double value);

  /// No description provided for @reviewDaysLogged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day logged} other{{count} days logged}}'**
  String reviewDaysLogged(int count);

  /// No description provided for @reviewSleepAverage.
  ///
  /// In en, this message translates to:
  /// **'Average sleep'**
  String get reviewSleepAverage;

  /// No description provided for @reviewNightsLogged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 night logged} other{{count} nights logged}}'**
  String reviewNightsLogged(int count);

  /// No description provided for @reviewGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Goals this quarter'**
  String get reviewGoalsTitle;

  /// No description provided for @reviewGoalsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No goals are set for this quarter.'**
  String get reviewGoalsEmpty;

  /// No description provided for @reviewGoalAchieved.
  ///
  /// In en, this message translates to:
  /// **'Achieved'**
  String get reviewGoalAchieved;

  /// No description provided for @reviewGoalNoKeyResults.
  ///
  /// In en, this message translates to:
  /// **'No key results yet'**
  String get reviewGoalNoKeyResults;

  /// No description provided for @reviewWinsTitle.
  ///
  /// In en, this message translates to:
  /// **'What got done'**
  String get reviewWinsTitle;

  /// No description provided for @reviewWinsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed this week.'**
  String get reviewWinsSubtitle;

  /// No description provided for @reviewWinsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing was completed this week.'**
  String get reviewWinsEmpty;

  /// No description provided for @reviewMore.
  ///
  /// In en, this message translates to:
  /// **'and {count} more'**
  String reviewMore(int count);

  /// No description provided for @reviewGapsTitle.
  ///
  /// In en, this message translates to:
  /// **'What slipped'**
  String get reviewGapsTitle;

  /// No description provided for @reviewGapsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open tasks dated this week or earlier.'**
  String get reviewGapsSubtitle;

  /// No description provided for @reviewGapsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing slipped. Every task dated this week or earlier is done.'**
  String get reviewGapsEmpty;

  /// The date a task was due or scheduled, for example Nov 4.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String reviewTaskDate(DateTime date);

  /// Where carried tasks go, for example Mon, Nov 9.
  ///
  /// In en, this message translates to:
  /// **'Chosen tasks move to {date}.'**
  String reviewCarryHint(DateTime date);

  /// No description provided for @reviewCarrySelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get reviewCarrySelectAll;

  /// No description provided for @reviewCarryAction.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Carry forward} one{Carry 1 task forward} other{Carry {count} tasks forward}}'**
  String reviewCarryAction(int count);

  /// No description provided for @reviewCarryDisabled.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one task first.'**
  String get reviewCarryDisabled;

  /// Toast after tasks were carried into next week, for example Moved 2 tasks to Mon, Nov 2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Moved 1 task to {date}.} other{Moved {count} tasks to {date}.}}'**
  String reviewCarryToast(int count, DateTime date);

  /// Toast when some chosen tasks were already closed, for example Moved 1 task to Mon, Nov 2. 1 was already closed.
  ///
  /// In en, this message translates to:
  /// **'{moved, plural, one{Moved 1 task to {date}.} other{Moved {moved} tasks to {date}.}} {skipped, plural, one{1 was already closed.} other{{skipped} were already closed.}}'**
  String reviewCarryToastSkipped(int moved, DateTime date, int skipped);

  /// No description provided for @reviewCarryNothing.
  ///
  /// In en, this message translates to:
  /// **'Those tasks were already closed, so nothing moved.'**
  String get reviewCarryNothing;

  /// No description provided for @reviewReflectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get reviewReflectionTitle;

  /// No description provided for @reviewReflectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What went well, what did not, what you learned.'**
  String get reviewReflectionSubtitle;

  /// No description provided for @reviewReflectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Reflection on the week'**
  String get reviewReflectionLabel;

  /// No description provided for @reviewReflectionHint.
  ///
  /// In en, this message translates to:
  /// **'Write as much or as little as you like.'**
  String get reviewReflectionHint;

  /// No description provided for @reviewPrioritiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Next week\'s priorities'**
  String get reviewPrioritiesTitle;

  /// No description provided for @reviewPrioritiesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Up to three things that matter most.'**
  String get reviewPrioritiesSubtitle;

  /// No description provided for @reviewPrioritiesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No priorities yet.'**
  String get reviewPrioritiesEmpty;

  /// No description provided for @reviewPrioritiesFull.
  ///
  /// In en, this message translates to:
  /// **'Three priorities is the limit. Remove one to add another.'**
  String get reviewPrioritiesFull;

  /// No description provided for @reviewPriorityField.
  ///
  /// In en, this message translates to:
  /// **'New priority'**
  String get reviewPriorityField;

  /// No description provided for @reviewPriorityHint.
  ///
  /// In en, this message translates to:
  /// **'What matters most next week?'**
  String get reviewPriorityHint;

  /// No description provided for @reviewPriorityAdd.
  ///
  /// In en, this message translates to:
  /// **'Add priority'**
  String get reviewPriorityAdd;

  /// No description provided for @reviewPriorityPick.
  ///
  /// In en, this message translates to:
  /// **'Pick from tasks'**
  String get reviewPriorityPick;

  /// No description provided for @reviewPriorityRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove priority: {text}'**
  String reviewPriorityRemove(String text);

  /// No description provided for @reviewPickTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick tasks'**
  String get reviewPickTasksTitle;

  /// No description provided for @reviewPickTasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no open tasks dated up to next week.'**
  String get reviewPickTasksEmpty;

  /// No description provided for @reviewPastTitle.
  ///
  /// In en, this message translates to:
  /// **'Past reviews'**
  String get reviewPastTitle;

  /// No description provided for @reviewPastEmpty.
  ///
  /// In en, this message translates to:
  /// **'No completed reviews yet.'**
  String get reviewPastEmpty;

  /// No description provided for @reviewPastOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get reviewPastOpen;

  /// No description provided for @ritualTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily ritual'**
  String get ritualTitle;

  /// No description provided for @ritualTagline.
  ///
  /// In en, this message translates to:
  /// **'A calmer start. A more intentional day.'**
  String get ritualTagline;

  /// No description provided for @ritualSelectorLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose a ritual'**
  String get ritualSelectorLabel;

  /// No description provided for @ritualSegmentMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get ritualSegmentMorning;

  /// No description provided for @ritualSegmentEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get ritualSegmentEvening;

  /// No description provided for @ritualSegmentWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get ritualSegmentWeekly;

  /// A ritual in the selector once it is complete, for example Morning, done.
  ///
  /// In en, this message translates to:
  /// **'{name}, done'**
  String ritualSegmentDone(String name);

  /// No description provided for @ritualOpenReview.
  ///
  /// In en, this message translates to:
  /// **'Open the weekly review'**
  String get ritualOpenReview;

  /// No description provided for @ritualBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get ritualBack;

  /// No description provided for @ritualContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get ritualContinue;

  /// No description provided for @ritualSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get ritualSkip;

  /// No description provided for @ritualClose.
  ///
  /// In en, this message translates to:
  /// **'Save and close'**
  String get ritualClose;

  /// No description provided for @ritualDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get ritualDiscard;

  /// No description provided for @ritualDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this draft?'**
  String get ritualDiscardTitle;

  /// No description provided for @ritualDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes what you wrote in this ritual. Tasks you already moved stay where they are.'**
  String get ritualDiscardBody;

  /// No description provided for @ritualDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get ritualDiscardConfirm;

  /// No description provided for @ritualDiscardKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep draft'**
  String get ritualDiscardKeep;

  /// No description provided for @ritualStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String ritualStepOf(int current, int total);

  /// No description provided for @ritualRailStep.
  ///
  /// In en, this message translates to:
  /// **'Step {number}: {title}'**
  String ritualRailStep(int number, String title);

  /// No description provided for @ritualStepDegraded.
  ///
  /// In en, this message translates to:
  /// **'This step could not load its tasks. You can still write it by hand.'**
  String get ritualStepDegraded;

  /// No description provided for @ritualLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'This ritual could not be loaded'**
  String get ritualLoadErrorTitle;

  /// No description provided for @ritualLoadErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing you wrote is lost. Try again in a moment.'**
  String get ritualLoadErrorBody;

  /// No description provided for @ritualRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get ritualRetry;

  /// No description provided for @ritualExplainerStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get ritualExplainerStart;

  /// No description provided for @ritualDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Done. This is what you wrote.'**
  String get ritualDoneBody;

  /// No description provided for @ritualEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit answers'**
  String get ritualEdit;

  /// No description provided for @ritualNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing written yet.'**
  String get ritualNothingYet;

  /// No description provided for @ritualMore.
  ///
  /// In en, this message translates to:
  /// **'and {count} more'**
  String ritualMore(int count);

  /// No description provided for @ritualTasksGone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task no longer exists} other{{count} tasks no longer exist}}'**
  String ritualTasksGone(int count);

  /// No description provided for @ritualSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get ritualSelectAll;

  /// No description provided for @ritualMorningTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning ritual'**
  String get ritualMorningTitle;

  /// No description provided for @ritualMorningSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set your intention. Create momentum.'**
  String get ritualMorningSubtitle;

  /// No description provided for @ritualMorningExplainer.
  ///
  /// In en, this message translates to:
  /// **'A short plan for the day in four steps: look back at yesterday, choose the three things that matter most, set an intention, and begin. Your answers are kept as you go, so you can leave and come back.'**
  String get ritualMorningExplainer;

  /// No description provided for @ritualMorningFinish.
  ///
  /// In en, this message translates to:
  /// **'Begin my day'**
  String get ritualMorningFinish;

  /// No description provided for @ritualMorningStep1.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get ritualMorningStep1;

  /// No description provided for @ritualMorningStep1Hint.
  ///
  /// In en, this message translates to:
  /// **'What got done, and what was left.'**
  String get ritualMorningStep1Hint;

  /// No description provided for @ritualMorningStep2.
  ///
  /// In en, this message translates to:
  /// **'Top 3'**
  String get ritualMorningStep2;

  /// No description provided for @ritualMorningStep2Hint.
  ///
  /// In en, this message translates to:
  /// **'What matters most today?'**
  String get ritualMorningStep2Hint;

  /// No description provided for @ritualMorningStep3.
  ///
  /// In en, this message translates to:
  /// **'Intention'**
  String get ritualMorningStep3;

  /// No description provided for @ritualMorningStep3Hint.
  ///
  /// In en, this message translates to:
  /// **'How do you want to show up today?'**
  String get ritualMorningStep3Hint;

  /// No description provided for @ritualMorningStep4.
  ///
  /// In en, this message translates to:
  /// **'Begin'**
  String get ritualMorningStep4;

  /// No description provided for @ritualMorningStep4Hint.
  ///
  /// In en, this message translates to:
  /// **'Look it over and start the day.'**
  String get ritualMorningStep4Hint;

  /// No description provided for @ritualYesterdayEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing was completed or left open yesterday.'**
  String get ritualYesterdayEmpty;

  /// No description provided for @ritualYesterdayDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task completed} other{{count} tasks completed}}'**
  String ritualYesterdayDone(int count);

  /// No description provided for @ritualYesterdayOpen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task left open} other{{count} tasks left open}}'**
  String ritualYesterdayOpen(int count);

  /// No description provided for @ritualYesterdayNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'A line about yesterday'**
  String get ritualYesterdayNoteLabel;

  /// No description provided for @ritualYesterdayNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Anything worth carrying into today.'**
  String get ritualYesterdayNoteHint;

  /// No description provided for @ritualTopEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tasks chosen yet.'**
  String get ritualTopEmpty;

  /// No description provided for @ritualTopPick.
  ///
  /// In en, this message translates to:
  /// **'Choose tasks'**
  String get ritualTopPick;

  /// No description provided for @ritualTopNoCandidates.
  ///
  /// In en, this message translates to:
  /// **'No open tasks are due today or earlier. Write what matters most instead.'**
  String get ritualTopNoCandidates;

  /// No description provided for @ritualTopRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from Top 3: {title}'**
  String ritualTopRemove(String title);

  /// No description provided for @ritualTypedTopLabel.
  ///
  /// In en, this message translates to:
  /// **'What matters most today'**
  String get ritualTypedTopLabel;

  /// No description provided for @ritualTypedTopHint.
  ///
  /// In en, this message translates to:
  /// **'Write up to three things.'**
  String get ritualTypedTopHint;

  /// No description provided for @ritualIntentionLabel.
  ///
  /// In en, this message translates to:
  /// **'Intention for the day'**
  String get ritualIntentionLabel;

  /// No description provided for @ritualIntentionHint.
  ///
  /// In en, this message translates to:
  /// **'Today I will...'**
  String get ritualIntentionHint;

  /// No description provided for @ritualMorningSummaryTasks.
  ///
  /// In en, this message translates to:
  /// **'Top 3 for today'**
  String get ritualMorningSummaryTasks;

  /// No description provided for @ritualMorningSummaryTyped.
  ///
  /// In en, this message translates to:
  /// **'Also on the list'**
  String get ritualMorningSummaryTyped;

  /// No description provided for @ritualMorningSummaryIntention.
  ///
  /// In en, this message translates to:
  /// **'Intention'**
  String get ritualMorningSummaryIntention;

  /// No description provided for @ritualMorningSummaryYesterday.
  ///
  /// In en, this message translates to:
  /// **'About yesterday'**
  String get ritualMorningSummaryYesterday;

  /// No description provided for @ritualEveningTitle.
  ///
  /// In en, this message translates to:
  /// **'Evening ritual'**
  String get ritualEveningTitle;

  /// No description provided for @ritualEveningSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Close the day with clarity.'**
  String get ritualEveningSubtitle;

  /// No description provided for @ritualEveningExplainer.
  ///
  /// In en, this message translates to:
  /// **'A short look back in four steps: name what went well, decide what to do with what is unfinished, reflect, and finish. Your answers are kept as you go, so you can leave and come back.'**
  String get ritualEveningExplainer;

  /// No description provided for @ritualEveningFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish the day'**
  String get ritualEveningFinish;

  /// No description provided for @ritualEveningStep1.
  ///
  /// In en, this message translates to:
  /// **'Wins'**
  String get ritualEveningStep1;

  /// No description provided for @ritualEveningStep1Hint.
  ///
  /// In en, this message translates to:
  /// **'What went well today?'**
  String get ritualEveningStep1Hint;

  /// No description provided for @ritualEveningStep2.
  ///
  /// In en, this message translates to:
  /// **'Unfinished'**
  String get ritualEveningStep2;

  /// No description provided for @ritualEveningStep2Hint.
  ///
  /// In en, this message translates to:
  /// **'Be honest and decide what happens next.'**
  String get ritualEveningStep2Hint;

  /// No description provided for @ritualEveningStep3.
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get ritualEveningStep3;

  /// No description provided for @ritualEveningStep3Hint.
  ///
  /// In en, this message translates to:
  /// **'What did you learn today?'**
  String get ritualEveningStep3Hint;

  /// No description provided for @ritualEveningStep4.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get ritualEveningStep4;

  /// No description provided for @ritualEveningStep4Hint.
  ///
  /// In en, this message translates to:
  /// **'Look it over and close the day.'**
  String get ritualEveningStep4Hint;

  /// No description provided for @ritualWinsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No task was completed today.'**
  String get ritualWinsEmpty;

  /// No description provided for @ritualWinsDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task completed today} other{{count} tasks completed today}}'**
  String ritualWinsDone(int count);

  /// No description provided for @ritualWinsLabel.
  ///
  /// In en, this message translates to:
  /// **'Your own wins'**
  String get ritualWinsLabel;

  /// No description provided for @ritualWinsHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Anything that went well, done or not.'**
  String get ritualWinsHint;

  /// No description provided for @ritualUnfinishedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is left open for today.'**
  String get ritualUnfinishedEmpty;

  /// No description provided for @ritualMoveAction.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Move to tomorrow} one{Move 1 task to tomorrow} other{Move {count} tasks to tomorrow}}'**
  String ritualMoveAction(int count);

  /// No description provided for @ritualMoveDisabled.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one task first.'**
  String get ritualMoveDisabled;

  /// Toast after unfinished tasks were moved to tomorrow, for example Moved 2 tasks to Mon, Nov 2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Moved 1 task to {date}.} other{Moved {count} tasks to {date}.}}'**
  String ritualMovedToast(int count, DateTime date);

  /// No description provided for @ritualMovedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task moved to tomorrow} other{{count} tasks moved to tomorrow}}'**
  String ritualMovedCount(int count);

  /// No description provided for @ritualLeftOverLabel.
  ///
  /// In en, this message translates to:
  /// **'Anything else left over'**
  String get ritualLeftOverLabel;

  /// No description provided for @ritualLeftOverHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. A note for tomorrow.'**
  String get ritualLeftOverHint;

  /// No description provided for @ritualReflectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Reflection on the day'**
  String get ritualReflectionLabel;

  /// No description provided for @ritualReflectionHint.
  ///
  /// In en, this message translates to:
  /// **'Write as much or as little as you like.'**
  String get ritualReflectionHint;

  /// No description provided for @ritualEveningSummaryMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved to tomorrow'**
  String get ritualEveningSummaryMoved;

  /// No description provided for @ritualEveningSummaryWins.
  ///
  /// In en, this message translates to:
  /// **'Wins'**
  String get ritualEveningSummaryWins;

  /// No description provided for @ritualEveningSummaryLeftOver.
  ///
  /// In en, this message translates to:
  /// **'Left over'**
  String get ritualEveningSummaryLeftOver;

  /// No description provided for @ritualEveningSummaryReflection.
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get ritualEveningSummaryReflection;

  /// No description provided for @ritualWeeklyTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly ritual'**
  String get ritualWeeklyTitle;

  /// No description provided for @ritualWeeklySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Zoom out. Realign.'**
  String get ritualWeeklySubtitle;

  /// No description provided for @ritualWeeklyExplainer.
  ///
  /// In en, this message translates to:
  /// **'The weekly review in five steps: see how the week went, deal with what slipped, reflect, choose next week\'s priorities, and finish. It is the same review as the Weekly review screen, so you can continue it there.'**
  String get ritualWeeklyExplainer;

  /// No description provided for @ritualWeeklyFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish the review'**
  String get ritualWeeklyFinish;

  /// No description provided for @ritualWeeklyStep1.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get ritualWeeklyStep1;

  /// No description provided for @ritualWeeklyStep1Hint.
  ///
  /// In en, this message translates to:
  /// **'How the week went.'**
  String get ritualWeeklyStep1Hint;

  /// No description provided for @ritualWeeklyStep2.
  ///
  /// In en, this message translates to:
  /// **'Backlog'**
  String get ritualWeeklyStep2;

  /// No description provided for @ritualWeeklyStep2Hint.
  ///
  /// In en, this message translates to:
  /// **'What slipped, and what to carry forward.'**
  String get ritualWeeklyStep2Hint;

  /// No description provided for @ritualWeeklyStep3.
  ///
  /// In en, this message translates to:
  /// **'Reflect'**
  String get ritualWeeklyStep3;

  /// No description provided for @ritualWeeklyStep3Hint.
  ///
  /// In en, this message translates to:
  /// **'What you did and what you learned.'**
  String get ritualWeeklyStep3Hint;

  /// No description provided for @ritualWeeklyStep4.
  ///
  /// In en, this message translates to:
  /// **'Priorities'**
  String get ritualWeeklyStep4;

  /// No description provided for @ritualWeeklyStep4Hint.
  ///
  /// In en, this message translates to:
  /// **'What matters most next week, and your goals.'**
  String get ritualWeeklyStep4Hint;

  /// No description provided for @ritualWeeklyStep5.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get ritualWeeklyStep5;

  /// No description provided for @ritualWeeklyStep5Hint.
  ///
  /// In en, this message translates to:
  /// **'Look it over and complete the review.'**
  String get ritualWeeklyStep5Hint;

  /// No description provided for @ritualWeeklyDoneBody.
  ///
  /// In en, this message translates to:
  /// **'This week\'s review is complete.'**
  String get ritualWeeklyDoneBody;

  /// No description provided for @ritualWeeklyCarried.
  ///
  /// In en, this message translates to:
  /// **'Carried forward'**
  String get ritualWeeklyCarried;

  /// No description provided for @ritualWeeklyCarriedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task carried to next week} other{{count} tasks carried to next week}}'**
  String ritualWeeklyCarriedCount(int count);

  /// No description provided for @ritualTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Rituals'**
  String get ritualTodayTitle;

  /// No description provided for @ritualTodayMorning.
  ///
  /// In en, this message translates to:
  /// **'Start the morning ritual'**
  String get ritualTodayMorning;

  /// No description provided for @ritualTodayMorningResume.
  ///
  /// In en, this message translates to:
  /// **'Resume the morning ritual'**
  String get ritualTodayMorningResume;

  /// No description provided for @ritualTodayMorningDone.
  ///
  /// In en, this message translates to:
  /// **'Morning ritual done'**
  String get ritualTodayMorningDone;

  /// No description provided for @ritualTodayEvening.
  ///
  /// In en, this message translates to:
  /// **'Start the evening ritual'**
  String get ritualTodayEvening;

  /// No description provided for @ritualTodayEveningResume.
  ///
  /// In en, this message translates to:
  /// **'Resume the evening ritual'**
  String get ritualTodayEveningResume;

  /// No description provided for @ritualTodayEveningDone.
  ///
  /// In en, this message translates to:
  /// **'Evening ritual done'**
  String get ritualTodayEveningDone;

  /// No description provided for @ritualTodayWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly review'**
  String get ritualTodayWeekly;

  /// No description provided for @ritualTodayWeeklyResume.
  ///
  /// In en, this message translates to:
  /// **'Resume the weekly review'**
  String get ritualTodayWeeklyResume;

  /// No description provided for @ritualTodayWeeklyDone.
  ///
  /// In en, this message translates to:
  /// **'Weekly review done'**
  String get ritualTodayWeeklyDone;

  /// No description provided for @fgsChannelName.
  ///
  /// In en, this message translates to:
  /// **'Focus session'**
  String get fgsChannelName;

  /// No description provided for @fgsChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows the running focus timer while TaskFlow is in the background.'**
  String get fgsChannelDescription;

  /// No description provided for @fgsBodyFree.
  ///
  /// In en, this message translates to:
  /// **'Free session'**
  String get fgsBodyFree;

  /// No description provided for @fgsTitlePaused.
  ///
  /// In en, this message translates to:
  /// **'{phase}, paused'**
  String fgsTitlePaused(String phase);

  /// No description provided for @fgsBodyPaused.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String fgsBodyPaused(String time);

  /// No description provided for @fgsEnd.
  ///
  /// In en, this message translates to:
  /// **'End session'**
  String get fgsEnd;

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesTitle;

  /// No description provided for @notesNew.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get notesNew;

  /// No description provided for @notesReadingLink.
  ///
  /// In en, this message translates to:
  /// **'Reading list'**
  String get notesReadingLink;

  /// No description provided for @notesCountTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 note} other{{count} notes}}'**
  String notesCountTotal(int count);

  /// No description provided for @notesRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get notesRetry;

  /// No description provided for @notesUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled note'**
  String get notesUntitled;

  /// No description provided for @notesNoExcerpt.
  ///
  /// In en, this message translates to:
  /// **'No text yet'**
  String get notesNoExcerpt;

  /// No description provided for @notesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get notesSearchHint;

  /// No description provided for @notesSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search notes by title and text'**
  String get notesSearchLabel;

  /// No description provided for @notesSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get notesSearchClear;

  /// No description provided for @notesTagFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter by tag'**
  String get notesTagFilterLabel;

  /// No description provided for @notesTagAll.
  ///
  /// In en, this message translates to:
  /// **'All tags'**
  String get notesTagAll;

  /// No description provided for @notesSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort notes'**
  String get notesSortLabel;

  /// No description provided for @notesSortUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last edited'**
  String get notesSortUpdated;

  /// No description provided for @notesSortCreated.
  ///
  /// In en, this message translates to:
  /// **'Date created'**
  String get notesSortCreated;

  /// No description provided for @notesSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get notesSortTitle;

  /// No description provided for @notesLayoutGrid.
  ///
  /// In en, this message translates to:
  /// **'Show as cards'**
  String get notesLayoutGrid;

  /// No description provided for @notesLayoutList.
  ///
  /// In en, this message translates to:
  /// **'Show as a list'**
  String get notesLayoutList;

  /// No description provided for @notesPlaceAll.
  ///
  /// In en, this message translates to:
  /// **'All notes'**
  String get notesPlaceAll;

  /// No description provided for @notesPlacePinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get notesPlacePinned;

  /// No description provided for @notesPlaceUnfiled.
  ///
  /// In en, this message translates to:
  /// **'No folder'**
  String get notesPlaceUnfiled;

  /// No description provided for @notesFoldersTitle.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get notesFoldersTitle;

  /// No description provided for @notesFoldersResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the folders panel'**
  String get notesFoldersResize;

  /// No description provided for @notesFoldersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No folders yet. Notes live at the top level until you make one.'**
  String get notesFoldersEmpty;

  /// No description provided for @notesFoldersLoadError.
  ///
  /// In en, this message translates to:
  /// **'The folders could not be loaded.'**
  String get notesFoldersLoadError;

  /// No description provided for @notesFolderNew.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get notesFolderNew;

  /// No description provided for @notesFolderNewSub.
  ///
  /// In en, this message translates to:
  /// **'New subfolder'**
  String get notesFolderNewSub;

  /// No description provided for @notesFolderRename.
  ///
  /// In en, this message translates to:
  /// **'Rename or recolour'**
  String get notesFolderRename;

  /// No description provided for @notesFolderMove.
  ///
  /// In en, this message translates to:
  /// **'Move folder'**
  String get notesFolderMove;

  /// No description provided for @notesFolderMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get notesFolderMoveUp;

  /// No description provided for @notesFolderMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get notesFolderMoveDown;

  /// No description provided for @notesFolderDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete folder'**
  String get notesFolderDelete;

  /// No description provided for @notesFolderTopLevel.
  ///
  /// In en, this message translates to:
  /// **'Top level'**
  String get notesFolderTopLevel;

  /// No description provided for @notesFolderCollapseAll.
  ///
  /// In en, this message translates to:
  /// **'Collapse all folders'**
  String get notesFolderCollapseAll;

  /// No description provided for @notesFolderExpandAll.
  ///
  /// In en, this message translates to:
  /// **'Expand all folders'**
  String get notesFolderExpandAll;

  /// No description provided for @notesFolderExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand {name}'**
  String notesFolderExpand(String name);

  /// No description provided for @notesFolderCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse {name}'**
  String notesFolderCollapse(String name);

  /// No description provided for @notesFolderMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for folder {name}'**
  String notesFolderMenuLabel(String name);

  /// No description provided for @notesFolderCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 note} other{{count} notes}}'**
  String notesFolderCount(int count);

  /// No description provided for @notesFolderCycle.
  ///
  /// In en, this message translates to:
  /// **'A folder cannot go inside itself or one of its own subfolders.'**
  String get notesFolderCycle;

  /// No description provided for @notesFolderFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get notesFolderFormTitleNew;

  /// No description provided for @notesFolderFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit folder'**
  String get notesFolderFormTitleEdit;

  /// No description provided for @notesFolderFormInside.
  ///
  /// In en, this message translates to:
  /// **'Inside {name}'**
  String notesFolderFormInside(String name);

  /// No description provided for @notesFolderNameField.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get notesFolderNameField;

  /// No description provided for @notesFolderNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the folder a name.'**
  String get notesFolderNameRequired;

  /// No description provided for @notesFolderNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the name to {max} characters or fewer.'**
  String notesFolderNameTooLong(int max);

  /// No description provided for @notesFolderColourField.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get notesFolderColourField;

  /// No description provided for @notesFolderCreate.
  ///
  /// In en, this message translates to:
  /// **'Create folder'**
  String get notesFolderCreate;

  /// No description provided for @notesFormCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get notesFormCancel;

  /// No description provided for @notesFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get notesFormSave;

  /// No description provided for @notesFolderDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the folder {name}?'**
  String notesFolderDeleteTitle(String name);

  /// No description provided for @notesFolderDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Only the folder is deleted. Its notes move to the top level and its subfolders move up one level. No note is deleted.'**
  String get notesFolderDeleteBody;

  /// No description provided for @notesFolderDeleteNotesMoved.
  ///
  /// In en, this message translates to:
  /// **'Notes moved to the top level'**
  String get notesFolderDeleteNotesMoved;

  /// No description provided for @notesFolderDeleteFoldersMoved.
  ///
  /// In en, this message translates to:
  /// **'Subfolders moved up one level'**
  String get notesFolderDeleteFoldersMoved;

  /// No description provided for @notesFolderDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete folder'**
  String get notesFolderDeleteConfirm;

  /// No description provided for @notesFolderDeleteKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep folder'**
  String get notesFolderDeleteKeep;

  /// No description provided for @notesFolderDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Folder {name} deleted. Its notes are at the top level.'**
  String notesFolderDeletedToast(String name);

  /// No description provided for @notesPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search folders'**
  String get notesPickerSearch;

  /// No description provided for @notesPickerSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search folders by name'**
  String get notesPickerSearchLabel;

  /// No description provided for @notesPickerNoResults.
  ///
  /// In en, this message translates to:
  /// **'No folder has that name.'**
  String get notesPickerNoResults;

  /// No description provided for @notesPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no folders yet.'**
  String get notesPickerEmpty;

  /// No description provided for @notesPickerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get notesPickerDone;

  /// A note's last edit date, for example Nov 3, 2026.
  ///
  /// In en, this message translates to:
  /// **'Edited {date}'**
  String notesRowEdited(DateTime date);

  /// No description provided for @notesRowWords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 word} other{{count} words}}'**
  String notesRowWords(int count);

  /// No description provided for @notesRowLinkedTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 linked task} other{{count} linked tasks}}'**
  String notesRowLinkedTasks(int count);

  /// No description provided for @notesRowMoreTags.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String notesRowMoreTags(int count);

  /// No description provided for @notesPinnedMark.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get notesPinnedMark;

  /// No description provided for @notesMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String notesMenuLabel(String name);

  /// No description provided for @notesActionOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get notesActionOpen;

  /// No description provided for @notesActionPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get notesActionPin;

  /// No description provided for @notesActionUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get notesActionUnpin;

  /// No description provided for @notesActionDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get notesActionDuplicate;

  /// No description provided for @notesActionMove.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get notesActionMove;

  /// No description provided for @notesActionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get notesActionDelete;

  /// No description provided for @notesDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'{title} (copy)'**
  String notesDuplicateTitle(String title);

  /// No description provided for @notesMovedToast.
  ///
  /// In en, this message translates to:
  /// **'Moved to {folder}.'**
  String notesMovedToast(String folder);

  /// No description provided for @notesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {title}?'**
  String notesDeleteTitle(String title);

  /// No description provided for @notesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The note leaves your notes together with its saved versions, tags and task links. You can undo this right afterwards.'**
  String get notesDeleteBody;

  /// No description provided for @notesDeleteVersions.
  ///
  /// In en, this message translates to:
  /// **'Saved versions'**
  String get notesDeleteVersions;

  /// No description provided for @notesDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get notesDeleteConfirm;

  /// No description provided for @notesDeleteKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep note'**
  String get notesDeleteKeep;

  /// No description provided for @notesDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Note deleted.'**
  String get notesDeletedToast;

  /// No description provided for @notesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmptyTitle;

  /// No description provided for @notesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Notes hold longer writing: meeting notes, plans, things worth remembering. Each note keeps its own saved history.'**
  String get notesEmptyBody;

  /// No description provided for @notesEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Write your first note'**
  String get notesEmptyAction;

  /// No description provided for @notesEmptyPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get notesEmptyPlaceTitle;

  /// No description provided for @notesEmptyPlaceBody.
  ///
  /// In en, this message translates to:
  /// **'You have notes, but none in this place. Move a note here from its menu, or start a new one.'**
  String get notesEmptyPlaceBody;

  /// No description provided for @notesEmptyPlaceAction.
  ///
  /// In en, this message translates to:
  /// **'New note here'**
  String get notesEmptyPlaceAction;

  /// No description provided for @notesEmptyPinnedTitle.
  ///
  /// In en, this message translates to:
  /// **'No pinned notes'**
  String get notesEmptyPinnedTitle;

  /// No description provided for @notesEmptyPinnedBody.
  ///
  /// In en, this message translates to:
  /// **'Pin a note from its menu to keep it at the top of the list.'**
  String get notesEmptyPinnedBody;

  /// No description provided for @notesNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes match'**
  String get notesNoResultsTitle;

  /// No description provided for @notesNoResultsQuery.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches {query} here.'**
  String notesNoResultsQuery(String query);

  /// No description provided for @notesNoResultsTag.
  ///
  /// In en, this message translates to:
  /// **'No note here has that tag.'**
  String get notesNoResultsTag;

  /// No description provided for @notesNoResultsTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 note is hidden by the filters} other{{count} notes are hidden by the filters}}'**
  String notesNoResultsTotal(int count);

  /// No description provided for @notesClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear search and tag'**
  String get notesClearFilters;

  /// No description provided for @notesLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes could not be loaded'**
  String get notesLoadErrorTitle;

  /// No description provided for @notesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while reading your notes. Nothing was lost.'**
  String get notesLoadError;

  /// No description provided for @notesPaneEmpty.
  ///
  /// In en, this message translates to:
  /// **'Select a note to read it here.'**
  String get notesPaneEmpty;

  /// No description provided for @notesPaneGone.
  ///
  /// In en, this message translates to:
  /// **'This note no longer exists.'**
  String get notesPaneGone;

  /// No description provided for @neditTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Note title'**
  String get neditTitleLabel;

  /// No description provided for @neditTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get neditTitleHint;

  /// No description provided for @neditBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Note text'**
  String get neditBodyLabel;

  /// No description provided for @neditBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Start writing'**
  String get neditBodyHint;

  /// No description provided for @neditLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'This note could not be opened'**
  String get neditLoadErrorTitle;

  /// No description provided for @neditLoadError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while reading the note. Nothing was changed.'**
  String get neditLoadError;

  /// No description provided for @neditChipSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get neditChipSaving;

  /// No description provided for @neditChipDirty.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get neditChipDirty;

  /// No description provided for @neditChipSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get neditChipSaved;

  /// The time of the last save, for example 10:24 AM.
  ///
  /// In en, this message translates to:
  /// **'Saved {time}'**
  String neditChipSavedAt(DateTime time);

  /// No description provided for @neditChipFailed.
  ///
  /// In en, this message translates to:
  /// **'Not saved. Try again'**
  String get neditChipFailed;

  /// No description provided for @neditSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your latest changes could not be saved. Your text is still here and nothing was lost.'**
  String get neditSaveFailed;

  /// No description provided for @neditSaveRejected.
  ///
  /// In en, this message translates to:
  /// **'This note can no longer be saved. Your text is still here; copy it before you leave.'**
  String get neditSaveRejected;

  /// No description provided for @neditRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get neditRetry;

  /// No description provided for @neditDeletedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'This note was deleted on another device. Your text is still here.'**
  String get neditDeletedElsewhere;

  /// No description provided for @neditConflict.
  ///
  /// In en, this message translates to:
  /// **'Another device changed this note at the same time. Its text was kept aside and can be restored.'**
  String get neditConflict;

  /// No description provided for @neditConflictOpen.
  ///
  /// In en, this message translates to:
  /// **'See saved versions'**
  String get neditConflictOpen;

  /// No description provided for @neditLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'This note is not saved'**
  String get neditLeaveTitle;

  /// No description provided for @neditLeaveMessage.
  ///
  /// In en, this message translates to:
  /// **'The latest changes could not be saved. Leave now and they are lost, or try saving again.'**
  String get neditLeaveMessage;

  /// No description provided for @neditLeaveDiscard.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving'**
  String get neditLeaveDiscard;

  /// No description provided for @neditToolbar.
  ///
  /// In en, this message translates to:
  /// **'Formatting'**
  String get neditToolbar;

  /// No description provided for @neditBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get neditBold;

  /// No description provided for @neditItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get neditItalic;

  /// No description provided for @neditHeading1.
  ///
  /// In en, this message translates to:
  /// **'Large heading'**
  String get neditHeading1;

  /// No description provided for @neditHeading2.
  ///
  /// In en, this message translates to:
  /// **'Small heading'**
  String get neditHeading2;

  /// No description provided for @neditBullets.
  ///
  /// In en, this message translates to:
  /// **'Bulleted list'**
  String get neditBullets;

  /// No description provided for @neditNumbers.
  ///
  /// In en, this message translates to:
  /// **'Numbered list'**
  String get neditNumbers;

  /// No description provided for @neditChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get neditChecklist;

  /// No description provided for @neditQuote.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get neditQuote;

  /// No description provided for @neditCode.
  ///
  /// In en, this message translates to:
  /// **'Code block'**
  String get neditCode;

  /// No description provided for @neditDivider.
  ///
  /// In en, this message translates to:
  /// **'Divider'**
  String get neditDivider;

  /// No description provided for @neditLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get neditLink;

  /// No description provided for @neditInsertNote.
  ///
  /// In en, this message translates to:
  /// **'Link a note'**
  String get neditInsertNote;

  /// No description provided for @neditInsertTask.
  ///
  /// In en, this message translates to:
  /// **'Link a task'**
  String get neditInsertTask;

  /// No description provided for @neditUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo typing'**
  String get neditUndo;

  /// No description provided for @neditRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo typing'**
  String get neditRedo;

  /// No description provided for @neditLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a link'**
  String get neditLinkTitle;

  /// No description provided for @neditLinkField.
  ///
  /// In en, this message translates to:
  /// **'Web address'**
  String get neditLinkField;

  /// No description provided for @neditLinkApply.
  ///
  /// In en, this message translates to:
  /// **'Apply link'**
  String get neditLinkApply;

  /// No description provided for @neditLinkRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get neditLinkRemove;

  /// No description provided for @neditPickerTitleNote.
  ///
  /// In en, this message translates to:
  /// **'Link a note'**
  String get neditPickerTitleNote;

  /// No description provided for @neditPickerTitleTask.
  ///
  /// In en, this message translates to:
  /// **'Link a task'**
  String get neditPickerTitleTask;

  /// No description provided for @neditPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by title'**
  String get neditPickerSearch;

  /// No description provided for @neditPickerNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing found.'**
  String get neditPickerNone;

  /// No description provided for @neditPickerTypeTask.
  ///
  /// In en, this message translates to:
  /// **'Type to find a task.'**
  String get neditPickerTypeTask;

  /// No description provided for @neditPickerError.
  ///
  /// In en, this message translates to:
  /// **'The list could not be loaded. Try again in a moment.'**
  String get neditPickerError;

  /// No description provided for @neditCardNote.
  ///
  /// In en, this message translates to:
  /// **'Note: {title}'**
  String neditCardNote(String title);

  /// No description provided for @neditCardTask.
  ///
  /// In en, this message translates to:
  /// **'Task: {title}'**
  String neditCardTask(String title);

  /// No description provided for @neditCardMissingNote.
  ///
  /// In en, this message translates to:
  /// **'A note that no longer exists'**
  String get neditCardMissingNote;

  /// No description provided for @neditCardMissingTask.
  ///
  /// In en, this message translates to:
  /// **'A task that no longer exists'**
  String get neditCardMissingTask;

  /// No description provided for @neditAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get neditAddTag;

  /// No description provided for @neditRemoveTag.
  ///
  /// In en, this message translates to:
  /// **'Remove tag {name}'**
  String neditRemoveTag(String name);

  /// No description provided for @neditMenu.
  ///
  /// In en, this message translates to:
  /// **'Note actions'**
  String get neditMenu;

  /// No description provided for @neditSaveVersion.
  ///
  /// In en, this message translates to:
  /// **'Save a version now'**
  String get neditSaveVersion;

  /// No description provided for @neditVersionSaved.
  ///
  /// In en, this message translates to:
  /// **'Version saved.'**
  String get neditVersionSaved;

  /// No description provided for @neditHistory.
  ///
  /// In en, this message translates to:
  /// **'Version history'**
  String get neditHistory;

  /// No description provided for @neditRelatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get neditRelatedTitle;

  /// No description provided for @neditRelatedResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the related panel'**
  String get neditRelatedResize;

  /// No description provided for @neditRelatedErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Related items could not be loaded'**
  String get neditRelatedErrorTitle;

  /// No description provided for @neditRelatedError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while reading what this note is linked to.'**
  String get neditRelatedError;

  /// No description provided for @neditRelatedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is linked to this note yet. Link a note or a task from the toolbar.'**
  String get neditRelatedEmpty;

  /// No description provided for @neditBacklinks.
  ///
  /// In en, this message translates to:
  /// **'Mentioned in'**
  String get neditBacklinks;

  /// No description provided for @neditOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Links to'**
  String get neditOutgoing;

  /// No description provided for @neditLinkedTasks.
  ///
  /// In en, this message translates to:
  /// **'Linked tasks'**
  String get neditLinkedTasks;

  /// No description provided for @neditBack.
  ///
  /// In en, this message translates to:
  /// **'Back to notes'**
  String get neditBack;

  /// No description provided for @nverTitle.
  ///
  /// In en, this message translates to:
  /// **'Version history'**
  String get nverTitle;

  /// No description provided for @nverResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the version history panel'**
  String get nverResize;

  /// No description provided for @nverErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Versions could not be loaded'**
  String get nverErrorTitle;

  /// No description provided for @nverError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while reading the saved versions. Nothing was changed.'**
  String get nverError;

  /// No description provided for @nverEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved versions yet'**
  String get nverEmptyTitle;

  /// No description provided for @nverEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A version is saved while you write, when you ask for one, and before a restore.'**
  String get nverEmptyBody;

  /// A version's date and time, for example Nov 3, 2026, 10:24 AM.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String nverWhen(DateTime date, DateTime time);

  /// No description provided for @nverReasonAutosave.
  ///
  /// In en, this message translates to:
  /// **'Saved while writing'**
  String get nverReasonAutosave;

  /// No description provided for @nverReasonManual.
  ///
  /// In en, this message translates to:
  /// **'Saved by you'**
  String get nverReasonManual;

  /// No description provided for @nverReasonPreRestore.
  ///
  /// In en, this message translates to:
  /// **'Kept before a restore'**
  String get nverReasonPreRestore;

  /// No description provided for @nverReasonConflict.
  ///
  /// In en, this message translates to:
  /// **'From another device'**
  String get nverReasonConflict;

  /// No description provided for @nverReasonPending.
  ///
  /// In en, this message translates to:
  /// **'From another device, not kept yet'**
  String get nverReasonPending;

  /// No description provided for @nverRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this version?'**
  String get nverRestoreTitle;

  /// No description provided for @nverRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'The note goes back to this text. What it says now is saved as a version first, so you can return to it.'**
  String get nverRestoreBody;

  /// No description provided for @nverRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore version'**
  String get nverRestoreConfirm;

  /// No description provided for @nverRestoreKeep.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get nverRestoreKeep;

  /// No description provided for @nverRestoredToast.
  ///
  /// In en, this message translates to:
  /// **'Version restored. The previous text is in the history.'**
  String get nverRestoredToast;

  /// No description provided for @nverKeepAsVersion.
  ///
  /// In en, this message translates to:
  /// **'Keep as a version'**
  String get nverKeepAsVersion;

  /// No description provided for @nverRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get nverRestore;

  /// No description provided for @nverDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete version'**
  String get nverDelete;

  /// No description provided for @nverDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Version deleted.'**
  String get nverDeletedToast;

  /// No description provided for @nverBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the list'**
  String get nverBack;

  /// No description provided for @nverCompareWith.
  ///
  /// In en, this message translates to:
  /// **'Compare with'**
  String get nverCompareWith;

  /// No description provided for @nverVsCurrent.
  ///
  /// In en, this message translates to:
  /// **'The current note'**
  String get nverVsCurrent;

  /// No description provided for @nverChanges.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get nverChanges;

  /// No description provided for @nverNoBase.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to compare with.'**
  String get nverNoBase;

  /// No description provided for @nverSame.
  ///
  /// In en, this message translates to:
  /// **'No difference.'**
  String get nverSame;

  /// No description provided for @nverText.
  ///
  /// In en, this message translates to:
  /// **'Text of this version'**
  String get nverText;

  /// No description provided for @nverAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get nverAdded;

  /// No description provided for @nverRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get nverRemoved;

  /// No description provided for @readingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading list'**
  String get readingTitle;

  /// No description provided for @readingNew.
  ///
  /// In en, this message translates to:
  /// **'Add an item'**
  String get readingNew;

  /// No description provided for @readingQueueUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The totals could not be read.'**
  String get readingQueueUnavailable;

  /// No description provided for @readingQueueOpen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing left to read} one{1 item to read} other{{count} items to read}}'**
  String readingQueueOpen(int count);

  /// No description provided for @readingQueueTime.
  ///
  /// In en, this message translates to:
  /// **'about {time}'**
  String readingQueueTime(String time);

  /// No description provided for @readingQueueUnestimated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 has no estimate} other{{count} have no estimate}}'**
  String readingQueueUnestimated(int count);

  /// No description provided for @readingMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String readingMinutes(int count);

  /// No description provided for @readingHours.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String readingHours(int count);

  /// No description provided for @readingHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String readingHoursMinutes(int hours, int minutes);

  /// No description provided for @readingStatusToRead.
  ///
  /// In en, this message translates to:
  /// **'To read'**
  String get readingStatusToRead;

  /// No description provided for @readingStatusReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get readingStatusReading;

  /// No description provided for @readingStatusRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get readingStatusRead;

  /// No description provided for @readingStatusAbandoned.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get readingStatusAbandoned;

  /// No description provided for @readingFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All items'**
  String get readingFilterAll;

  /// No description provided for @readingFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'{status} {count}'**
  String readingFilterStatus(String status, int count);

  /// No description provided for @readingFilterPriority.
  ///
  /// In en, this message translates to:
  /// **'Filter by priority'**
  String get readingFilterPriority;

  /// No description provided for @readingPriorityAny.
  ///
  /// In en, this message translates to:
  /// **'Any priority'**
  String get readingPriorityAny;

  /// No description provided for @readingFilterTag.
  ///
  /// In en, this message translates to:
  /// **'Filter by tag'**
  String get readingFilterTag;

  /// No description provided for @readingSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort items'**
  String get readingSortLabel;

  /// No description provided for @readingSortAdded.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get readingSortAdded;

  /// No description provided for @readingSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get readingSortTitle;

  /// No description provided for @readingSortPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get readingSortPriority;

  /// No description provided for @readingSortEstimate.
  ///
  /// In en, this message translates to:
  /// **'Time to read'**
  String get readingSortEstimate;

  /// No description provided for @readingRated.
  ///
  /// In en, this message translates to:
  /// **'Rated {stars} of 5'**
  String readingRated(int stars);

  /// No description provided for @readingOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Open the link for {title}'**
  String readingOpenLink(String title);

  /// No description provided for @readingMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {title}'**
  String readingMenuLabel(String title);

  /// No description provided for @readingSwipeRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get readingSwipeRead;

  /// No description provided for @readingSwipeDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get readingSwipeDrop;

  /// No description provided for @readingActionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get readingActionEdit;

  /// No description provided for @readingActionRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get readingActionRead;

  /// No description provided for @readingActionMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to {status}'**
  String readingActionMoveTo(String status);

  /// No description provided for @readingActionConvert.
  ///
  /// In en, this message translates to:
  /// **'Make a task'**
  String get readingActionConvert;

  /// No description provided for @readingActionOpenTask.
  ///
  /// In en, this message translates to:
  /// **'Open the task'**
  String get readingActionOpenTask;

  /// No description provided for @readingActionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get readingActionDelete;

  /// No description provided for @readingMovedToast.
  ///
  /// In en, this message translates to:
  /// **'Moved to {status}.'**
  String readingMovedToast(String status);

  /// No description provided for @readingConvertedToast.
  ///
  /// In en, this message translates to:
  /// **'Task created from {title}.'**
  String readingConvertedToast(String title);

  /// No description provided for @readingConvertedAlready.
  ///
  /// In en, this message translates to:
  /// **'This item already has a task.'**
  String get readingConvertedAlready;

  /// No description provided for @readingOpenTask.
  ///
  /// In en, this message translates to:
  /// **'Open task'**
  String get readingOpenTask;

  /// No description provided for @readingDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Item deleted.'**
  String get readingDeletedToast;

  /// No description provided for @readingLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'The link could not be opened.'**
  String get readingLinkFailed;

  /// No description provided for @readingRateTitle.
  ///
  /// In en, this message translates to:
  /// **'Finished {title}'**
  String readingRateTitle(String title);

  /// No description provided for @readingRateBody.
  ///
  /// In en, this message translates to:
  /// **'Add a rating if you like. You can skip it.'**
  String get readingRateBody;

  /// No description provided for @readingRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get readingRateLabel;

  /// No description provided for @readingRateNone.
  ///
  /// In en, this message translates to:
  /// **'No rating'**
  String get readingRateNone;

  /// No description provided for @readingRateStars.
  ///
  /// In en, this message translates to:
  /// **'{stars}'**
  String readingRateStars(int stars);

  /// No description provided for @readingRateSave.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get readingRateSave;

  /// No description provided for @readingFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'Add an item'**
  String get readingFormTitleNew;

  /// No description provided for @readingFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get readingFormTitleEdit;

  /// No description provided for @readingFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get readingFormTitle;

  /// No description provided for @readingFormTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the item a title.'**
  String get readingFormTitleRequired;

  /// No description provided for @readingFormTitleTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the title to {max} characters or fewer.'**
  String readingFormTitleTooLong(int max);

  /// No description provided for @readingFormUrl.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get readingFormUrl;

  /// No description provided for @readingFormOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get readingFormOptional;

  /// No description provided for @readingFormEstimate.
  ///
  /// In en, this message translates to:
  /// **'Minutes to read'**
  String get readingFormEstimate;

  /// No description provided for @readingFormEstimateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of minutes, or leave it empty.'**
  String get readingFormEstimateInvalid;

  /// No description provided for @readingFormPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get readingFormPriority;

  /// No description provided for @readingFormPriorityNone.
  ///
  /// In en, this message translates to:
  /// **'No priority'**
  String get readingFormPriorityNone;

  /// No description provided for @readingFormNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get readingFormNotes;

  /// No description provided for @readingFormAdd.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get readingFormAdd;

  /// No description provided for @readingUrlMissingScheme.
  ///
  /// In en, this message translates to:
  /// **'This link has no https:// in front. It is saved as typed.'**
  String get readingUrlMissingScheme;

  /// No description provided for @readingUrlUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This kind of link cannot be opened from here. It is saved as typed.'**
  String get readingUrlUnsupported;

  /// No description provided for @readingUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'This does not look like a web address. It is saved as typed.'**
  String get readingUrlInvalid;

  /// No description provided for @readingUrlFix.
  ///
  /// In en, this message translates to:
  /// **'Add https://'**
  String get readingUrlFix;

  /// No description provided for @readingEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to read yet'**
  String get readingEmptyTitle;

  /// No description provided for @readingEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Keep articles, links and books here, then pick what to read next.'**
  String get readingEmptyBody;

  /// No description provided for @readingEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add your first item'**
  String get readingEmptyAction;

  /// No description provided for @readingNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No items match'**
  String get readingNoResultsTitle;

  /// No description provided for @readingNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'No item fits the filters you chose.'**
  String get readingNoResultsBody;

  /// No description provided for @readingNoResultsTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 item is hidden by the filters} other{{count} items are hidden by the filters}}'**
  String readingNoResultsTotal(int count);

  /// No description provided for @readingClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get readingClearFilters;

  /// No description provided for @readingLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The reading list could not be loaded'**
  String get readingLoadErrorTitle;

  /// No description provided for @readingLoadError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while reading your list. Nothing was lost.'**
  String get readingLoadError;

  /// No description provided for @templatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get templatesTitle;

  /// No description provided for @templatesNewTask.
  ///
  /// In en, this message translates to:
  /// **'New task template'**
  String get templatesNewTask;

  /// No description provided for @templatesNewProject.
  ///
  /// In en, this message translates to:
  /// **'New project template'**
  String get templatesNewProject;

  /// No description provided for @templatesKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Kind of template'**
  String get templatesKindLabel;

  /// No description provided for @templatesKindTask.
  ///
  /// In en, this message translates to:
  /// **'Task templates'**
  String get templatesKindTask;

  /// No description provided for @templatesKindProject.
  ///
  /// In en, this message translates to:
  /// **'Project templates'**
  String get templatesKindProject;

  /// No description provided for @templatesBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Built in'**
  String get templatesBuiltIn;

  /// No description provided for @templatesCustom.
  ///
  /// In en, this message translates to:
  /// **'Your templates'**
  String get templatesCustom;

  /// No description provided for @templatesBuiltInErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The built-in templates could not be set up'**
  String get templatesBuiltInErrorTitle;

  /// No description provided for @templatesBuiltInError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while preparing them. Your own templates are not affected.'**
  String get templatesBuiltInError;

  /// No description provided for @templatesLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Templates could not be loaded'**
  String get templatesLoadErrorTitle;

  /// No description provided for @templatesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while reading your templates. Nothing was lost.'**
  String get templatesLoadError;

  /// No description provided for @templatesCustomEmptyTask.
  ///
  /// In en, this message translates to:
  /// **'You have not made a task template yet. Copy a built-in one, or start a new one.'**
  String get templatesCustomEmptyTask;

  /// No description provided for @templatesCustomEmptyProject.
  ///
  /// In en, this message translates to:
  /// **'You have not made a project template yet. Copy a built-in one, or start a new one.'**
  String get templatesCustomEmptyProject;

  /// No description provided for @templatesCountTask.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task} other{{count} tasks}}'**
  String templatesCountTask(int count);

  /// No description provided for @templatesCountProject.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 milestone or task} other{{count} milestones and tasks}}'**
  String templatesCountProject(int count);

  /// No description provided for @templatesMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String templatesMenuLabel(String name);

  /// No description provided for @templatesUse.
  ///
  /// In en, this message translates to:
  /// **'Use template'**
  String get templatesUse;

  /// No description provided for @templatesDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Make a copy'**
  String get templatesDuplicate;

  /// No description provided for @templatesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get templatesEdit;

  /// No description provided for @templatesDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get templatesDelete;

  /// No description provided for @templatesShowItems.
  ///
  /// In en, this message translates to:
  /// **'Show what it creates'**
  String get templatesShowItems;

  /// No description provided for @templatesHideItems.
  ///
  /// In en, this message translates to:
  /// **'Hide the list'**
  String get templatesHideItems;

  /// No description provided for @templatesItemsError.
  ///
  /// In en, this message translates to:
  /// **'The items could not be read.'**
  String get templatesItemsError;

  /// No description provided for @templatesMilestoneMark.
  ///
  /// In en, this message translates to:
  /// **'Milestone'**
  String get templatesMilestoneMark;

  /// No description provided for @templatesDayOffset.
  ///
  /// In en, this message translates to:
  /// **'{day, plural, =0{On the start date} one{1 day after} other{{day} days after}}'**
  String templatesDayOffset(int day);

  /// No description provided for @templatesOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get templatesOptional;

  /// No description provided for @templatesCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String templatesCopyName(String name);

  /// No description provided for @templatesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String templatesDeleteTitle(String name);

  /// No description provided for @templatesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The template is removed. Tasks and projects already made from it stay as they are. You can undo this right afterwards.'**
  String get templatesDeleteBody;

  /// No description provided for @templatesDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete template'**
  String get templatesDeleteConfirm;

  /// No description provided for @templatesDeleteKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep template'**
  String get templatesDeleteKeep;

  /// No description provided for @templatesDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Template deleted.'**
  String get templatesDeletedToast;

  /// No description provided for @templatesAppliedTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task created.} other{{count} tasks created.}}'**
  String templatesAppliedTasks(int count);

  /// No description provided for @templatesAppliedProject.
  ///
  /// In en, this message translates to:
  /// **'Project created with {milestones, plural, one{1 milestone} other{{milestones} milestones}} and {tasks, plural, one{1 task} other{{tasks} tasks}}.'**
  String templatesAppliedProject(int milestones, int tasks);

  /// No description provided for @templatesOpenProject.
  ///
  /// In en, this message translates to:
  /// **'Open project'**
  String get templatesOpenProject;

  /// No description provided for @templatesApplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Use {name}'**
  String templatesApplyTitle(String name);

  /// No description provided for @templatesApplyBusy.
  ///
  /// In en, this message translates to:
  /// **'Creating'**
  String get templatesApplyBusy;

  /// No description provided for @templatesApplyFailed.
  ///
  /// In en, this message translates to:
  /// **'Nothing was created. Something went wrong, and no task, milestone or project was added. Try again.'**
  String get templatesApplyFailed;

  /// No description provided for @templatesApplyProjectName.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get templatesApplyProjectName;

  /// No description provided for @templatesApplyNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the project a name.'**
  String get templatesApplyNameRequired;

  /// No description provided for @templatesApplyStart.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get templatesApplyStart;

  /// No description provided for @templatesApplyProject.
  ///
  /// In en, this message translates to:
  /// **'Add the tasks to a project'**
  String get templatesApplyProject;

  /// No description provided for @templatesApplyNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get templatesApplyNoProject;

  /// No description provided for @templatesApplyArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get templatesApplyArea;

  /// No description provided for @templatesApplyNoArea.
  ///
  /// In en, this message translates to:
  /// **'No area'**
  String get templatesApplyNoArea;

  /// No description provided for @templatesApplyPreviewTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task will be created.} other{{count} tasks will be created.}}'**
  String templatesApplyPreviewTasks(int count);

  /// No description provided for @templatesApplyPreviewProject.
  ///
  /// In en, this message translates to:
  /// **'A project with {milestones, plural, one{1 milestone} other{{milestones} milestones}} and {tasks, plural, one{1 task} other{{tasks} tasks}} will be created.'**
  String templatesApplyPreviewProject(int milestones, int tasks);

  /// No description provided for @templatesApplyRange.
  ///
  /// In en, this message translates to:
  /// **'Dates run from {from} to {to}.'**
  String templatesApplyRange(String from, String to);

  /// No description provided for @templatesApplyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get templatesApplyConfirm;

  /// No description provided for @templatesEditorTitleNewTask.
  ///
  /// In en, this message translates to:
  /// **'New task template'**
  String get templatesEditorTitleNewTask;

  /// No description provided for @templatesEditorTitleNewProject.
  ///
  /// In en, this message translates to:
  /// **'New project template'**
  String get templatesEditorTitleNewProject;

  /// No description provided for @templatesEditorTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit template'**
  String get templatesEditorTitleEdit;

  /// No description provided for @templatesEditorName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get templatesEditorName;

  /// No description provided for @templatesEditorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the template a name.'**
  String get templatesEditorNameRequired;

  /// No description provided for @templatesEditorNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the name to {max} characters or fewer.'**
  String templatesEditorNameTooLong(int max);

  /// No description provided for @templatesEditorEmoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get templatesEditorEmoji;

  /// No description provided for @templatesEditorDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get templatesEditorDescription;

  /// No description provided for @templatesEditorItems.
  ///
  /// In en, this message translates to:
  /// **'What it creates'**
  String get templatesEditorItems;

  /// No description provided for @templatesEditorNeedItem.
  ///
  /// In en, this message translates to:
  /// **'Add at least one task.'**
  String get templatesEditorNeedItem;

  /// No description provided for @templatesEditorItemTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Give this one a title.'**
  String get templatesEditorItemTitleRequired;

  /// No description provided for @templatesEditorDayInvalid.
  ///
  /// In en, this message translates to:
  /// **'The day must be a whole number, 0 or more.'**
  String get templatesEditorDayInvalid;

  /// No description provided for @templatesEditorEstimateInvalid.
  ///
  /// In en, this message translates to:
  /// **'The estimate must be a whole number of minutes.'**
  String get templatesEditorEstimateInvalid;

  /// No description provided for @templatesEditorItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Title of task {n}'**
  String templatesEditorItemTitle(int n);

  /// No description provided for @templatesEditorMilestoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Name of milestone {n}'**
  String templatesEditorMilestoneTitle(int n);

  /// No description provided for @templatesEditorItemHint.
  ///
  /// In en, this message translates to:
  /// **'Task title'**
  String get templatesEditorItemHint;

  /// No description provided for @templatesEditorMilestoneHint.
  ///
  /// In en, this message translates to:
  /// **'Milestone name'**
  String get templatesEditorMilestoneHint;

  /// No description provided for @templatesEditorDay.
  ///
  /// In en, this message translates to:
  /// **'Days after the start date, item {n}'**
  String templatesEditorDay(int n);

  /// No description provided for @templatesEditorDayHint.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get templatesEditorDayHint;

  /// No description provided for @templatesEditorPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority of task {n}'**
  String templatesEditorPriority(int n);

  /// No description provided for @templatesEditorPriorityNone.
  ///
  /// In en, this message translates to:
  /// **'No priority'**
  String get templatesEditorPriorityNone;

  /// No description provided for @templatesEditorEstimate.
  ///
  /// In en, this message translates to:
  /// **'Minutes for task {n}'**
  String templatesEditorEstimate(int n);

  /// No description provided for @templatesEditorEstimateHint.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get templatesEditorEstimateHint;

  /// No description provided for @templatesEditorMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move item {n} up'**
  String templatesEditorMoveUp(int n);

  /// No description provided for @templatesEditorMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move item {n} down'**
  String templatesEditorMoveDown(int n);

  /// No description provided for @templatesEditorRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove item {n}'**
  String templatesEditorRemove(int n);

  /// No description provided for @templatesEditorAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get templatesEditorAddTask;

  /// No description provided for @templatesEditorAddMilestone.
  ///
  /// In en, this message translates to:
  /// **'Add a milestone'**
  String get templatesEditorAddMilestone;

  /// No description provided for @finSectionOverview.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get finSectionOverview;

  /// No description provided for @finSectionTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get finSectionTransactions;

  /// No description provided for @finSectionAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get finSectionAccounts;

  /// No description provided for @finSectionTransfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get finSectionTransfers;

  /// No description provided for @finSectionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Finance sections'**
  String get finSectionsLabel;

  /// No description provided for @finBackToOverview.
  ///
  /// In en, this message translates to:
  /// **'Back to Finance'**
  String get finBackToOverview;

  /// No description provided for @finLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your accounts could not be loaded'**
  String get finLoadErrorTitle;

  /// No description provided for @finLoadError.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. Try again.'**
  String get finLoadError;

  /// No description provided for @finRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get finRetry;

  /// No description provided for @finBalanceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Balance unavailable'**
  String get finBalanceUnavailable;

  /// No description provided for @finOverviewEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first account'**
  String get finOverviewEmptyTitle;

  /// No description provided for @finOverviewEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Every transaction belongs to an account, such as cash or a bank account. Add one to start recording money.'**
  String get finOverviewEmptyBody;

  /// No description provided for @finOverviewEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add an account'**
  String get finOverviewEmptyAction;

  /// No description provided for @finNetWorthTitle.
  ///
  /// In en, this message translates to:
  /// **'Net worth'**
  String get finNetWorthTitle;

  /// Label beside a net worth figure; currency is an ISO code such as PKR.
  ///
  /// In en, this message translates to:
  /// **'In {currency}'**
  String finNetWorthIn(String currency);

  /// No description provided for @finAmountEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount.'**
  String get finAmountEmpty;

  /// No description provided for @finAmountNotANumber.
  ///
  /// In en, this message translates to:
  /// **'Use numbers and at most one decimal point.'**
  String get finAmountNotANumber;

  /// No description provided for @finAmountTooManyDecimals.
  ///
  /// In en, this message translates to:
  /// **'{currency} has at most {places, plural, =0{no decimal places} one{1 decimal place} other{{places} decimal places}}.'**
  String finAmountTooManyDecimals(String currency, int places);

  /// No description provided for @finAmountBadGrouping.
  ///
  /// In en, this message translates to:
  /// **'The commas in that amount are in the wrong places.'**
  String get finAmountBadGrouping;

  /// No description provided for @finAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That amount is too large.'**
  String get finAmountTooLarge;

  /// No description provided for @finAmountWrongCurrency.
  ///
  /// In en, this message translates to:
  /// **'That amount is written in a different currency.'**
  String get finAmountWrongCurrency;

  /// No description provided for @finAmountZero.
  ///
  /// In en, this message translates to:
  /// **'The amount must be more than zero.'**
  String get finAmountZero;

  /// No description provided for @finAmountNegative.
  ///
  /// In en, this message translates to:
  /// **'The amount cannot be negative.'**
  String get finAmountNegative;

  /// No description provided for @finRuleNotFound.
  ///
  /// In en, this message translates to:
  /// **'That record no longer exists. The list has been refreshed.'**
  String get finRuleNotFound;

  /// No description provided for @finRuleVoided.
  ///
  /// In en, this message translates to:
  /// **'That record was voided. Restore it first if you want to change it.'**
  String get finRuleVoided;

  /// No description provided for @finRuleSuperseded.
  ///
  /// In en, this message translates to:
  /// **'That record was corrected since. Open its current version instead.'**
  String get finRuleSuperseded;

  /// No description provided for @finRuleReversalOfReversal.
  ///
  /// In en, this message translates to:
  /// **'A refund cannot be refunded. Record a new transaction instead.'**
  String get finRuleReversalOfReversal;

  /// No description provided for @finRuleAlreadyReversed.
  ///
  /// In en, this message translates to:
  /// **'That record already has a refund. It can be refunded only once.'**
  String get finRuleAlreadyReversed;

  /// No description provided for @finRuleHasLiveReversal.
  ///
  /// In en, this message translates to:
  /// **'That record has a refund. Void the refund first.'**
  String get finRuleHasLiveReversal;

  /// No description provided for @finRuleReversalOrphan.
  ///
  /// In en, this message translates to:
  /// **'That refund cannot be restored while the record it refunds is voided or corrected.'**
  String get finRuleReversalOrphan;

  /// No description provided for @finRuleUnknownAccount.
  ///
  /// In en, this message translates to:
  /// **'That account no longer exists.'**
  String get finRuleUnknownAccount;

  /// No description provided for @finRuleUnknownGoal.
  ///
  /// In en, this message translates to:
  /// **'That savings goal no longer exists.'**
  String get finRuleUnknownGoal;

  /// No description provided for @finRuleUnknownDebt.
  ///
  /// In en, this message translates to:
  /// **'That debt no longer exists.'**
  String get finRuleUnknownDebt;

  /// No description provided for @finRuleUnknownCategory.
  ///
  /// In en, this message translates to:
  /// **'That category no longer exists.'**
  String get finRuleUnknownCategory;

  /// No description provided for @finRuleInvalid.
  ///
  /// In en, this message translates to:
  /// **'That entry is not valid. Check the amount, the date and the accounts.'**
  String get finRuleInvalid;

  /// No description provided for @finRuleCurrencyMismatch.
  ///
  /// In en, this message translates to:
  /// **'The amount and the account use different currencies.'**
  String get finRuleCurrencyMismatch;

  /// No description provided for @finRuleNoChange.
  ///
  /// In en, this message translates to:
  /// **'Nothing that affects the money changed, so no correction was made.'**
  String get finRuleNoChange;

  /// No description provided for @finRuleOverpayment.
  ///
  /// In en, this message translates to:
  /// **'That payment is more than what is left to pay.'**
  String get finRuleOverpayment;

  /// No description provided for @finRuleAccountInUse.
  ///
  /// In en, this message translates to:
  /// **'This account has records, so its opening balance and currency cannot change. Reconcile it to record an adjustment.'**
  String get finRuleAccountInUse;

  /// No description provided for @finRuleNotCurrent.
  ///
  /// In en, this message translates to:
  /// **'That record was corrected or voided. Edit its current version.'**
  String get finRuleNotCurrent;

  /// No description provided for @finRuleDeleteRestricted.
  ///
  /// In en, this message translates to:
  /// **'Records still use this, so it cannot be deleted. Archive it instead.'**
  String get finRuleDeleteRestricted;

  /// No description provided for @facctAdd.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get facctAdd;

  /// No description provided for @facctFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get facctFormTitleNew;

  /// No description provided for @facctFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get facctFormTitleEdit;

  /// No description provided for @facctFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the account form'**
  String get facctFormResize;

  /// No description provided for @facctFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get facctFormSave;

  /// No description provided for @facctFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get facctFormCreate;

  /// No description provided for @facctCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get facctCancel;

  /// No description provided for @facctFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get facctFieldName;

  /// No description provided for @facctFieldKind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get facctFieldKind;

  /// No description provided for @facctFieldCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get facctFieldCurrency;

  /// No description provided for @facctFieldOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get facctFieldOpening;

  /// No description provided for @facctFieldColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get facctFieldColour;

  /// No description provided for @facctFieldOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get facctFieldOptional;

  /// No description provided for @facctNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the account a name.'**
  String get facctNameRequired;

  /// No description provided for @facctOpeningHelp.
  ///
  /// In en, this message translates to:
  /// **'What the account holds before your first record. It cannot be changed once the account has records.'**
  String get facctOpeningHelp;

  /// No description provided for @facctOpeningLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked: this account has records. To change what it holds, reconcile it.'**
  String get facctOpeningLocked;

  /// No description provided for @facctCurrencyLocked.
  ///
  /// In en, this message translates to:
  /// **'The currency cannot change once the account has records.'**
  String get facctCurrencyLocked;

  /// No description provided for @facctKindCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get facctKindCash;

  /// No description provided for @facctKindBank.
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get facctKindBank;

  /// No description provided for @facctKindCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get facctKindCard;

  /// No description provided for @facctKindWallet.
  ///
  /// In en, this message translates to:
  /// **'Digital wallet'**
  String get facctKindWallet;

  /// No description provided for @facctLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts could not be loaded'**
  String get facctLoadErrorTitle;

  /// No description provided for @facctLoadError.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. Try again.'**
  String get facctLoadError;

  /// No description provided for @facctRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get facctRetry;

  /// No description provided for @facctEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet'**
  String get facctEmptyTitle;

  /// No description provided for @facctEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Everything you record belongs to an account, such as cash or a bank account. Add one to get started.'**
  String get facctEmptyBody;

  /// No description provided for @facctEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Add an account'**
  String get facctEmptyAction;

  /// No description provided for @facctTotalIn.
  ///
  /// In en, this message translates to:
  /// **'Total in {currency}'**
  String facctTotalIn(String currency);

  /// No description provided for @facctActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String facctActions(String name);

  /// No description provided for @facctKindAndCurrency.
  ///
  /// In en, this message translates to:
  /// **'{kind} · {currency}'**
  String facctKindAndCurrency(String kind, String currency);

  /// No description provided for @facctOpeningLine.
  ///
  /// In en, this message translates to:
  /// **'Opening {amount}'**
  String facctOpeningLine(String amount);

  /// No description provided for @facctNoRecords.
  ///
  /// In en, this message translates to:
  /// **'No records yet'**
  String get facctNoRecords;

  /// Under an account balance: how many records count and the date of the latest, for example "12 records, last on Nov 1, 2026".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} record} other{{count} records}}, last on {date}'**
  String facctActivityLine(int count, DateTime date);

  /// No description provided for @facctViewTransactions.
  ///
  /// In en, this message translates to:
  /// **'View transactions'**
  String get facctViewTransactions;

  /// No description provided for @facctArchivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get facctArchivedTitle;

  /// No description provided for @facctMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get facctMenuEdit;

  /// No description provided for @facctMenuReconcile.
  ///
  /// In en, this message translates to:
  /// **'Reconcile'**
  String get facctMenuReconcile;

  /// No description provided for @facctMenuMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get facctMenuMoveUp;

  /// No description provided for @facctMenuMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get facctMenuMoveDown;

  /// No description provided for @facctMenuArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get facctMenuArchive;

  /// No description provided for @facctMenuUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get facctMenuUnarchive;

  /// No description provided for @facctMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get facctMenuDelete;

  /// No description provided for @facctToastArchived.
  ///
  /// In en, this message translates to:
  /// **'{name} archived.'**
  String facctToastArchived(String name);

  /// No description provided for @facctToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted.'**
  String facctToastDeleted(String name);

  /// No description provided for @facctToastAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Adjustment of {amount} recorded.'**
  String facctToastAdjusted(String amount);

  /// No description provided for @facctDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String facctDeleteTitle(String name);

  /// No description provided for @facctDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It has no records, so nothing is lost. You can undo this right after.'**
  String get facctDeleteBody;

  /// No description provided for @facctDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get facctDeleteConfirm;

  /// No description provided for @facctBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} has records'**
  String facctBlockedTitle(String name);

  /// No description provided for @facctBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 record uses this account} other{{count} records use this account}}. An account with records cannot be deleted, because its history has to stay readable. Archive it instead: it leaves the pickers and keeps its history.'**
  String facctBlockedBody(int count);

  /// No description provided for @facctBlockedArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive instead'**
  String get facctBlockedArchive;

  /// No description provided for @facctReconcileTitle.
  ///
  /// In en, this message translates to:
  /// **'Reconcile {name}'**
  String facctReconcileTitle(String name);

  /// No description provided for @facctReconcileIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the balance your bank or wallet shows. TaskFlow compares it with what your records add up to.'**
  String get facctReconcileIntro;

  /// No description provided for @facctReconcileComputed.
  ///
  /// In en, this message translates to:
  /// **'Calculated from records'**
  String get facctReconcileComputed;

  /// No description provided for @facctReconcileField.
  ///
  /// In en, this message translates to:
  /// **'Balance shown by the bank or wallet'**
  String get facctReconcileField;

  /// No description provided for @facctReconcileMatches.
  ///
  /// In en, this message translates to:
  /// **'It matches. Nothing to record.'**
  String get facctReconcileMatches;

  /// No description provided for @facctReconcileLower.
  ///
  /// In en, this message translates to:
  /// **'Your records are {amount} lower than you stated.'**
  String facctReconcileLower(String amount);

  /// No description provided for @facctReconcileHigher.
  ///
  /// In en, this message translates to:
  /// **'Your records are {amount} higher than you stated.'**
  String facctReconcileHigher(String amount);

  /// No description provided for @facctReconcileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The calculated balance is unavailable, so there is nothing to compare with.'**
  String get facctReconcileUnavailable;

  /// No description provided for @facctReconcileReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for the adjustment'**
  String get facctReconcileReason;

  /// No description provided for @facctReconcileReasonDefault.
  ///
  /// In en, this message translates to:
  /// **'Reconciled with the stated balance'**
  String get facctReconcileReasonDefault;

  /// No description provided for @facctReconcileReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Give a reason for the adjustment.'**
  String get facctReconcileReasonRequired;

  /// No description provided for @facctReconcileRecord.
  ///
  /// In en, this message translates to:
  /// **'Record adjustment'**
  String get facctReconcileRecord;

  /// No description provided for @facctReconcileClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get facctReconcileClose;

  /// No description provided for @fformTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New transaction'**
  String get fformTitleNew;

  /// No description provided for @fformTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get fformTitleEdit;

  /// No description provided for @fformResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the transaction form'**
  String get fformResize;

  /// No description provided for @fformKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get fformKindLabel;

  /// No description provided for @fformKindExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get fformKindExpense;

  /// No description provided for @fformKindIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get fformKindIncome;

  /// No description provided for @fformKindTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get fformKindTransfer;

  /// No description provided for @fformTransferInEdit.
  ///
  /// In en, this message translates to:
  /// **'A transaction cannot be turned into a transfer. Record a transfer instead.'**
  String get fformTransferInEdit;

  /// No description provided for @fformFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String fformFieldAmount(String currency);

  /// No description provided for @fformClearAmount.
  ///
  /// In en, this message translates to:
  /// **'Clear the amount'**
  String get fformClearAmount;

  /// No description provided for @fformFieldAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get fformFieldAccount;

  /// No description provided for @fformAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Choose an account'**
  String get fformAccountHint;

  /// No description provided for @fformAccountEmpty.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet. Add one under Accounts.'**
  String get fformAccountEmpty;

  /// No description provided for @fformAccountNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose an account.'**
  String get fformAccountNeeded;

  /// No description provided for @fformAccountOption.
  ///
  /// In en, this message translates to:
  /// **'{name}, {balance}'**
  String fformAccountOption(String name, String balance);

  /// No description provided for @fformAccountOptionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{name}, balance unavailable'**
  String fformAccountOptionUnavailable(String name);

  /// No description provided for @fformFieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get fformFieldCategory;

  /// No description provided for @fformCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get fformCategoryHint;

  /// No description provided for @fformCategoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No categories for this type yet.'**
  String get fformCategoryEmpty;

  /// No description provided for @fformCategoryNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get fformCategoryNeeded;

  /// No description provided for @fformFrequent.
  ///
  /// In en, this message translates to:
  /// **'Often used'**
  String get fformFrequent;

  /// No description provided for @fformFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fformFieldDate;

  /// No description provided for @fformFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get fformFieldDescription;

  /// No description provided for @fformFieldOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get fformFieldOptional;

  /// No description provided for @fformReceipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get fformReceipts;

  /// No description provided for @fformReceiptAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach a receipt'**
  String get fformReceiptAttach;

  /// No description provided for @fformReceiptStaged.
  ///
  /// In en, this message translates to:
  /// **'{name} will be attached when you save.'**
  String fformReceiptStaged(String name);

  /// No description provided for @fformReceiptRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String fformReceiptRemove(String name);

  /// No description provided for @fformReceiptCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 receipt attached} other{{count} receipts attached}}'**
  String fformReceiptCount(int count);

  /// No description provided for @fformReceiptTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is larger than 10 MB.'**
  String get fformReceiptTooLarge;

  /// No description provided for @fformReceiptWrongType.
  ///
  /// In en, this message translates to:
  /// **'Attach a photo (JPG, PNG, WebP or HEIC) or a PDF.'**
  String get fformReceiptWrongType;

  /// No description provided for @fformReceiptFailed.
  ///
  /// In en, this message translates to:
  /// **'The transaction was saved, but the receipt could not be attached.'**
  String get fformReceiptFailed;

  /// No description provided for @fformRecent.
  ///
  /// In en, this message translates to:
  /// **'Use a recent one'**
  String get fformRecent;

  /// No description provided for @fformRecentItem.
  ///
  /// In en, this message translates to:
  /// **'{label}, {amount}'**
  String fformRecentItem(String label, String amount);

  /// No description provided for @fformRecentNoDescription.
  ///
  /// In en, this message translates to:
  /// **'No description'**
  String get fformRecentNoDescription;

  /// No description provided for @fformSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get fformSave;

  /// No description provided for @fformSaveAnother.
  ///
  /// In en, this message translates to:
  /// **'Save and add another'**
  String get fformSaveAnother;

  /// No description provided for @fformCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get fformCancel;

  /// No description provided for @fformSavedAnother.
  ///
  /// In en, this message translates to:
  /// **'Saved. Ready for the next one.'**
  String get fformSavedAnother;

  /// No description provided for @fformCorrectionBanner.
  ///
  /// In en, this message translates to:
  /// **'Saving creates a correction. The original is kept in history.'**
  String get fformCorrectionBanner;

  /// No description provided for @fformPreviewNow.
  ///
  /// In en, this message translates to:
  /// **'Balance now'**
  String get fformPreviewNow;

  /// No description provided for @fformPreviewAfter.
  ///
  /// In en, this message translates to:
  /// **'Balance after saving'**
  String get fformPreviewAfter;

  /// No description provided for @fformPreviewBelowZero.
  ///
  /// In en, this message translates to:
  /// **'This leaves the account below zero. You can still save.'**
  String get fformPreviewBelowZero;

  /// No description provided for @fformKeypadLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount keypad'**
  String get fformKeypadLabel;

  /// No description provided for @fformKeypadDecimal.
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get fformKeypadDecimal;

  /// No description provided for @fformKeypadDecimalOff.
  ///
  /// In en, this message translates to:
  /// **'Decimal point, not used by this currency'**
  String get fformKeypadDecimalOff;

  /// No description provided for @fformKeypadBackspace.
  ///
  /// In en, this message translates to:
  /// **'Backspace, hold to clear'**
  String get fformKeypadBackspace;

  /// No description provided for @ftxAdd.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get ftxAdd;

  /// No description provided for @ftxAudit.
  ///
  /// In en, this message translates to:
  /// **'Audit view'**
  String get ftxAudit;

  /// No description provided for @ftxAuditEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Corrected and deleted transactions appear here, with the reason and the time.'**
  String get ftxAuditEmptyBody;

  /// No description provided for @ftxAuditEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been corrected or deleted'**
  String get ftxAuditEmptyTitle;

  /// No description provided for @ftxAuditErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The audit view could not be loaded'**
  String get ftxAuditErrorTitle;

  /// No description provided for @ftxAuditHistory.
  ///
  /// In en, this message translates to:
  /// **'Show history'**
  String get ftxAuditHistory;

  /// No description provided for @ftxAuditIntro.
  ///
  /// In en, this message translates to:
  /// **'These transactions are not counted in your balances. They are kept so you can see what changed and when.'**
  String get ftxAuditIntro;

  /// No description provided for @ftxAuditResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the audit view'**
  String get ftxAuditResize;

  /// No description provided for @ftxAuditRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get ftxAuditRestore;

  /// No description provided for @ftxAuditTitle.
  ///
  /// In en, this message translates to:
  /// **'Audit view'**
  String get ftxAuditTitle;

  /// No description provided for @ftxBulkClear.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get ftxBulkClear;

  /// No description provided for @ftxBulkDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get ftxBulkDelete;

  /// No description provided for @ftxBulkMixedTypes.
  ///
  /// In en, this message translates to:
  /// **'Select only income or only expense to change the category.'**
  String get ftxBulkMixedTypes;

  /// No description provided for @ftxBulkRecategorise.
  ///
  /// In en, this message translates to:
  /// **'Change category'**
  String get ftxBulkRecategorise;

  /// No description provided for @ftxBulkStopped.
  ///
  /// In en, this message translates to:
  /// **'Deleted {done} of {total}. Stopped: {reason}'**
  String ftxBulkStopped(int done, int total, String reason);

  /// No description provided for @ftxCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get ftxCancel;

  /// No description provided for @ftxColAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get ftxColAccount;

  /// No description provided for @ftxColActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get ftxColActions;

  /// No description provided for @ftxColAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get ftxColAmount;

  /// No description provided for @ftxColCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get ftxColCategory;

  /// No description provided for @ftxColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get ftxColDate;

  /// No description provided for @ftxColDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get ftxColDescription;

  /// No description provided for @ftxColRunning.
  ///
  /// In en, this message translates to:
  /// **'Running net'**
  String get ftxColRunning;

  /// No description provided for @ftxCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 transaction} other{{count} transactions}}'**
  String ftxCount(int count);

  /// No description provided for @ftxDeleteHasRefund.
  ///
  /// In en, this message translates to:
  /// **'This transaction has a refund. Delete the refund first.'**
  String get ftxDeleteHasRefund;

  /// No description provided for @ftxEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Record money you spend or receive. Every entry is kept in history, so a mistake can always be corrected.'**
  String get ftxEmptyBody;

  /// No description provided for @ftxEmptyNoAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Add an account'**
  String get ftxEmptyNoAccountAction;

  /// No description provided for @ftxEmptyNoAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Every transaction belongs to an account. Add one first.'**
  String get ftxEmptyNoAccountBody;

  /// No description provided for @ftxEmptyNoAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Add an account first'**
  String get ftxEmptyNoAccountTitle;

  /// No description provided for @ftxEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get ftxEmptyTitle;

  /// No description provided for @ftxFieldAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get ftxFieldAccount;

  /// No description provided for @ftxFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get ftxFieldAmount;

  /// No description provided for @ftxFieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get ftxFieldCategory;

  /// No description provided for @ftxFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get ftxFieldDate;

  /// No description provided for @ftxFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get ftxFieldDescription;

  /// No description provided for @ftxFieldType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get ftxFieldType;

  /// No description provided for @ftxFilterAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get ftxFilterAccount;

  /// No description provided for @ftxFilterAllAccounts.
  ///
  /// In en, this message translates to:
  /// **'All accounts'**
  String get ftxFilterAllAccounts;

  /// No description provided for @ftxFilterAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get ftxFilterAllCategories;

  /// No description provided for @ftxFilterAnyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get ftxFilterAnyDate;

  /// No description provided for @ftxFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get ftxFilterCategory;

  /// No description provided for @ftxFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get ftxFilterClear;

  /// No description provided for @ftxFilterCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get ftxFilterCurrency;

  /// No description provided for @ftxFilterFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get ftxFilterFrom;

  /// No description provided for @ftxFilterTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get ftxFilterTo;

  /// No description provided for @ftxFilterType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get ftxFilterType;

  /// No description provided for @ftxFilterTypeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ftxFilterTypeAll;

  /// No description provided for @ftxFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get ftxFilters;

  /// No description provided for @ftxFiltersOn.
  ///
  /// In en, this message translates to:
  /// **'Filters (on)'**
  String get ftxFiltersOn;

  /// No description provided for @ftxGroupBy.
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get ftxGroupBy;

  /// No description provided for @ftxGroupCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get ftxGroupCategory;

  /// No description provided for @ftxGroupDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get ftxGroupDay;

  /// No description provided for @ftxGroupMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get ftxGroupMonth;

  /// No description provided for @ftxGroupNone.
  ///
  /// In en, this message translates to:
  /// **'No grouping'**
  String get ftxGroupNone;

  /// No description provided for @ftxGroupWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get ftxGroupWeek;

  /// No description provided for @ftxHeaderAsc.
  ///
  /// In en, this message translates to:
  /// **'{column}, sorted ascending'**
  String ftxHeaderAsc(String column);

  /// No description provided for @ftxHeaderDesc.
  ///
  /// In en, this message translates to:
  /// **'{column}, sorted descending'**
  String ftxHeaderDesc(String column);

  /// Heading of a day in the transaction list, for example "Sun, Nov 1, 2026".
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String ftxHeadingDay(DateTime date);

  /// Heading of a month in the transaction list, for example "November 2026".
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String ftxHeadingMonth(DateTime date);

  /// No description provided for @ftxHeadingNet.
  ///
  /// In en, this message translates to:
  /// **'Net {net}'**
  String ftxHeadingNet(String net);

  /// No description provided for @ftxHeadingUncategorised.
  ///
  /// In en, this message translates to:
  /// **'Uncategorised'**
  String get ftxHeadingUncategorised;

  /// Heading of a week in the transaction list; date is its Monday, for example "Oct 26, 2026".
  ///
  /// In en, this message translates to:
  /// **'Week of {date}'**
  String ftxHeadingWeek(DateTime date);

  /// No description provided for @ftxHistoryChange.
  ///
  /// In en, this message translates to:
  /// **'{field}: {before} to {after}'**
  String ftxHistoryChange(String field, String before, String after);

  /// No description provided for @ftxHistoryChanged.
  ///
  /// In en, this message translates to:
  /// **'What changed'**
  String get ftxHistoryChanged;

  /// No description provided for @ftxHistoryCorrection.
  ///
  /// In en, this message translates to:
  /// **'Correction {n}'**
  String ftxHistoryCorrection(int n);

  /// No description provided for @ftxHistoryCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current version'**
  String get ftxHistoryCurrent;

  /// No description provided for @ftxHistoryErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The history could not be loaded'**
  String get ftxHistoryErrorTitle;

  /// No description provided for @ftxHistoryGone.
  ///
  /// In en, this message translates to:
  /// **'This transaction no longer exists.'**
  String get ftxHistoryGone;

  /// No description provided for @ftxHistoryLine.
  ///
  /// In en, this message translates to:
  /// **'{type} on {account}, {date}'**
  String ftxHistoryLine(String type, String account, String date);

  /// No description provided for @ftxHistoryNotCounted.
  ///
  /// In en, this message translates to:
  /// **'Not counted: it lost a concurrent edit'**
  String get ftxHistoryNotCounted;

  /// No description provided for @ftxHistoryOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get ftxHistoryOriginal;

  /// No description provided for @ftxHistoryRefundOf.
  ///
  /// In en, this message translates to:
  /// **'Refund of {summary}'**
  String ftxHistoryRefundOf(String summary);

  /// No description provided for @ftxHistoryRefundedBy.
  ///
  /// In en, this message translates to:
  /// **'Refunded by {summary}'**
  String ftxHistoryRefundedBy(String summary);

  /// No description provided for @ftxHistoryReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced by a correction'**
  String get ftxHistoryReplaced;

  /// No description provided for @ftxHistoryResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the history'**
  String get ftxHistoryResize;

  /// No description provided for @ftxHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get ftxHistoryTitle;

  /// No description provided for @ftxHistoryVoided.
  ///
  /// In en, this message translates to:
  /// **'Deleted (voided)'**
  String get ftxHistoryVoided;

  /// No description provided for @ftxLoadError.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. Try again.'**
  String get ftxLoadError;

  /// No description provided for @ftxLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Transactions could not be loaded'**
  String get ftxLoadErrorTitle;

  /// No description provided for @ftxMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get ftxMenuDelete;

  /// No description provided for @ftxMenuDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get ftxMenuDuplicate;

  /// No description provided for @ftxMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get ftxMenuEdit;

  /// No description provided for @ftxMenuHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get ftxMenuHistory;

  /// No description provided for @ftxMenuReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse (refund)'**
  String get ftxMenuReverse;

  /// No description provided for @ftxNarrow.
  ///
  /// In en, this message translates to:
  /// **'Narrow column'**
  String get ftxNarrow;

  /// No description provided for @ftxNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get ftxNoCategory;

  /// No description provided for @ftxNoDescription.
  ///
  /// In en, this message translates to:
  /// **'No description'**
  String get ftxNoDescription;

  /// No description provided for @ftxNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'No transaction matches the filters.'**
  String get ftxNoMatchBody;

  /// No description provided for @ftxNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches'**
  String get ftxNoMatchTitle;

  /// No description provided for @ftxNoMatchTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 transaction is hidden by the filters} other{{count} transactions are hidden by the filters}}'**
  String ftxNoMatchTotal(int count);

  /// No description provided for @ftxOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get ftxOptional;

  /// No description provided for @ftxRecategoriseBody.
  ///
  /// In en, this message translates to:
  /// **'Only the category changes. No history entry is made.'**
  String get ftxRecategoriseBody;

  /// No description provided for @ftxRecategoriseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Change category'**
  String get ftxRecategoriseConfirm;

  /// No description provided for @ftxRecategoriseEmpty.
  ///
  /// In en, this message translates to:
  /// **'No categories'**
  String get ftxRecategoriseEmpty;

  /// No description provided for @ftxRecategoriseHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get ftxRecategoriseHint;

  /// No description provided for @ftxRecategoriseTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the category of {count, plural, one{1 transaction} other{{count} transactions}}'**
  String ftxRecategoriseTitle(int count);

  /// No description provided for @ftxRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get ftxRetry;

  /// No description provided for @ftxReverseAlready.
  ///
  /// In en, this message translates to:
  /// **'This transaction was already refunded.'**
  String get ftxReverseAlready;

  /// No description provided for @ftxReverseBody.
  ///
  /// In en, this message translates to:
  /// **'{summary}\n\nThis records a refund: an opposite entry on the date below. Both stay in history, linked, and cancel out. Use it when the money really came back. To fix a mistake, use Edit instead.'**
  String ftxReverseBody(String summary);

  /// No description provided for @ftxReverseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Record refund'**
  String get ftxReverseConfirm;

  /// No description provided for @ftxReverseDate.
  ///
  /// In en, this message translates to:
  /// **'Refund date'**
  String get ftxReverseDate;

  /// No description provided for @ftxReverseNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get ftxReverseNote;

  /// No description provided for @ftxReverseOfReversal.
  ///
  /// In en, this message translates to:
  /// **'A refund cannot be refunded.'**
  String get ftxReverseOfReversal;

  /// No description provided for @ftxReverseTitle.
  ///
  /// In en, this message translates to:
  /// **'Reverse this transaction?'**
  String get ftxReverseTitle;

  /// No description provided for @ftxRowActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String ftxRowActions(String name);

  /// No description provided for @ftxRowMeta.
  ///
  /// In en, this message translates to:
  /// **'{account} · {category}'**
  String ftxRowMeta(String account, String category);

  /// No description provided for @ftxRowSummary.
  ///
  /// In en, this message translates to:
  /// **'{label}, {amount}'**
  String ftxRowSummary(String label, String amount);

  /// No description provided for @ftxSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get ftxSearchClear;

  /// No description provided for @ftxSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search descriptions'**
  String get ftxSearchHint;

  /// No description provided for @ftxSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get ftxSearchLabel;

  /// No description provided for @ftxSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all transactions'**
  String get ftxSelectAll;

  /// No description provided for @ftxSelectRow.
  ///
  /// In en, this message translates to:
  /// **'Select {name}'**
  String ftxSelectRow(String name);

  /// No description provided for @ftxSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 selected} other{{count} selected}}'**
  String ftxSelected(int count);

  /// No description provided for @ftxTableLabel.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get ftxTableLabel;

  /// No description provided for @ftxTagEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get ftxTagEdited;

  /// No description provided for @ftxTagEditedHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the history of this transaction'**
  String get ftxTagEditedHint;

  /// No description provided for @ftxTagReceipt.
  ///
  /// In en, this message translates to:
  /// **'Has a receipt'**
  String get ftxTagReceipt;

  /// No description provided for @ftxTagRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get ftxTagRefund;

  /// No description provided for @ftxTagRefundHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the refund and the transaction it refunds'**
  String get ftxTagRefundHint;

  /// No description provided for @ftxTagRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get ftxTagRefunded;

  /// No description provided for @ftxTagRefundedHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the transaction and its refund'**
  String get ftxTagRefundedHint;

  /// No description provided for @ftxToastCorrected.
  ///
  /// In en, this message translates to:
  /// **'Saved as a correction. The original is kept in history.'**
  String get ftxToastCorrected;

  /// No description provided for @ftxToastEdited.
  ///
  /// In en, this message translates to:
  /// **'Changes saved.'**
  String get ftxToastEdited;

  /// No description provided for @ftxToastRecategorised.
  ///
  /// In en, this message translates to:
  /// **'Category changed on {count, plural, one{1 transaction} other{{count} transactions}}.'**
  String ftxToastRecategorised(int count);

  /// No description provided for @ftxToastRestored.
  ///
  /// In en, this message translates to:
  /// **'Transaction restored.'**
  String get ftxToastRestored;

  /// No description provided for @ftxToastReversed.
  ///
  /// In en, this message translates to:
  /// **'Refund recorded.'**
  String get ftxToastReversed;

  /// No description provided for @ftxToastSaved.
  ///
  /// In en, this message translates to:
  /// **'Transaction saved.'**
  String get ftxToastSaved;

  /// No description provided for @ftxToastVoided.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted. It is kept in history.'**
  String get ftxToastVoided;

  /// No description provided for @ftxToastVoidedMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 transaction deleted} other{{count} transactions deleted}}. They are kept in history.'**
  String ftxToastVoidedMany(int count);

  /// No description provided for @ftxTotalExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get ftxTotalExpense;

  /// No description provided for @ftxTotalIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get ftxTotalIncome;

  /// No description provided for @ftxTotalNet.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get ftxTotalNet;

  /// No description provided for @ftxTypeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get ftxTypeExpense;

  /// No description provided for @ftxTypeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get ftxTypeIncome;

  /// No description provided for @ftxUndoVoidReason.
  ///
  /// In en, this message translates to:
  /// **'Undone right after entering'**
  String get ftxUndoVoidReason;

  /// No description provided for @ftxVoidBody.
  ///
  /// In en, this message translates to:
  /// **'{summary}\n\nDeleting voids it: it stops counting toward your balance and totals, and stays in history where you can restore it.'**
  String ftxVoidBody(String summary);

  /// No description provided for @ftxVoidBodyMany.
  ///
  /// In en, this message translates to:
  /// **'Deleting voids {count, plural, one{1 transaction} other{{count} transactions}}: they stop counting toward your balance and totals, and stay in history where you can restore them.'**
  String ftxVoidBodyMany(int count);

  /// No description provided for @ftxVoidConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get ftxVoidConfirm;

  /// No description provided for @ftxVoidReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get ftxVoidReason;

  /// No description provided for @ftxVoidReasonLine.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String ftxVoidReasonLine(String reason);

  /// No description provided for @ftxVoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction?'**
  String get ftxVoidTitle;

  /// No description provided for @ftxVoidTitleMany.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} transactions?'**
  String ftxVoidTitleMany(int count);

  /// When a transaction was voided, for example "Voided on Nov 1, 2026 at 9:00 AM".
  ///
  /// In en, this message translates to:
  /// **'Voided on {date} at {time}'**
  String ftxVoidedOn(DateTime date, DateTime time);

  /// No description provided for @ftxWiden.
  ///
  /// In en, this message translates to:
  /// **'Widen column'**
  String get ftxWiden;

  /// No description provided for @fxferAccountEmpty.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet. Add one under Accounts.'**
  String get fxferAccountEmpty;

  /// No description provided for @fxferAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Choose an account'**
  String get fxferAccountHint;

  /// No description provided for @fxferAccountOption.
  ///
  /// In en, this message translates to:
  /// **'{name}, {balance}'**
  String fxferAccountOption(String name, String balance);

  /// No description provided for @fxferAccountOptionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{name}, balance unavailable'**
  String fxferAccountOptionUnavailable(String name);

  /// No description provided for @fxferAdd.
  ///
  /// In en, this message translates to:
  /// **'Add transfer'**
  String get fxferAdd;

  /// No description provided for @fxferAudit.
  ///
  /// In en, this message translates to:
  /// **'Audit view'**
  String get fxferAudit;

  /// No description provided for @fxferAuditEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Corrected and deleted transfers appear here, with the reason and the time.'**
  String get fxferAuditEmptyBody;

  /// No description provided for @fxferAuditEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been corrected or deleted'**
  String get fxferAuditEmptyTitle;

  /// No description provided for @fxferAuditErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The audit view could not be loaded'**
  String get fxferAuditErrorTitle;

  /// No description provided for @fxferAuditIntro.
  ///
  /// In en, this message translates to:
  /// **'These transfers do not move any balance. They are kept so you can see what changed and when.'**
  String get fxferAuditIntro;

  /// No description provided for @fxferAuditLine.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}, {date}'**
  String fxferAuditLine(String from, String to, String date);

  /// No description provided for @fxferAuditNotCounted.
  ///
  /// In en, this message translates to:
  /// **'Not counted: it lost a concurrent edit'**
  String get fxferAuditNotCounted;

  /// No description provided for @fxferAuditReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced by a correction'**
  String get fxferAuditReplaced;

  /// No description provided for @fxferAuditResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the audit view'**
  String get fxferAuditResize;

  /// No description provided for @fxferAuditRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get fxferAuditRestore;

  /// No description provided for @fxferAuditTitle.
  ///
  /// In en, this message translates to:
  /// **'Audit view'**
  String get fxferAuditTitle;

  /// No description provided for @fxferAuditVoided.
  ///
  /// In en, this message translates to:
  /// **'Deleted (voided)'**
  String get fxferAuditVoided;

  /// No description provided for @fxferBelowZero.
  ///
  /// In en, this message translates to:
  /// **'This leaves the source account below zero. You can still save.'**
  String get fxferBelowZero;

  /// No description provided for @fxferCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get fxferCancel;

  /// No description provided for @fxferColActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get fxferColActions;

  /// No description provided for @fxferColAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get fxferColAmount;

  /// No description provided for @fxferColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fxferColDate;

  /// No description provided for @fxferColDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get fxferColDescription;

  /// No description provided for @fxferColFee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get fxferColFee;

  /// No description provided for @fxferColFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fxferColFrom;

  /// No description provided for @fxferColTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get fxferColTo;

  /// No description provided for @fxferDeleteHasReversal.
  ///
  /// In en, this message translates to:
  /// **'This transfer has a reversal. Delete the reversal first.'**
  String get fxferDeleteHasReversal;

  /// No description provided for @fxferEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Move money between your accounts, with an optional fee. Each transfer is kept in history.'**
  String get fxferEmptyBody;

  /// No description provided for @fxferEmptyNeedAction.
  ///
  /// In en, this message translates to:
  /// **'Add an account'**
  String get fxferEmptyNeedAction;

  /// No description provided for @fxferEmptyNeedBody.
  ///
  /// In en, this message translates to:
  /// **'A transfer moves money between two accounts.'**
  String get fxferEmptyNeedBody;

  /// No description provided for @fxferEmptyNeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a second account first'**
  String get fxferEmptyNeedTitle;

  /// No description provided for @fxferEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No transfers yet'**
  String get fxferEmptyTitle;

  /// No description provided for @fxferFeeAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'The fee is taken from this account. It is not part of the amount that arrives.'**
  String get fxferFeeAccountHelp;

  /// No description provided for @fxferFeeLine.
  ///
  /// In en, this message translates to:
  /// **'Fee {fee}, paid by {account}'**
  String fxferFeeLine(String fee, String account);

  /// No description provided for @fxferFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String fxferFieldAmount(String currency);

  /// No description provided for @fxferFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fxferFieldDate;

  /// No description provided for @fxferFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get fxferFieldDescription;

  /// No description provided for @fxferFieldFee.
  ///
  /// In en, this message translates to:
  /// **'Fee ({currency})'**
  String fxferFieldFee(String currency);

  /// No description provided for @fxferFieldFeeAccount.
  ///
  /// In en, this message translates to:
  /// **'Account that pays the fee'**
  String get fxferFieldFeeAccount;

  /// No description provided for @fxferFieldFrom.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get fxferFieldFrom;

  /// No description provided for @fxferFieldTo.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get fxferFieldTo;

  /// No description provided for @fxferFilterAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get fxferFilterAccount;

  /// No description provided for @fxferFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All accounts'**
  String get fxferFilterAll;

  /// No description provided for @fxferFilterAnyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get fxferFilterAnyDate;

  /// No description provided for @fxferFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get fxferFilterClear;

  /// No description provided for @fxferFilterFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fxferFilterFrom;

  /// No description provided for @fxferFilterTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get fxferFilterTo;

  /// No description provided for @fxferFormResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the transfer form'**
  String get fxferFormResize;

  /// No description provided for @fxferFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit transfer'**
  String get fxferFormTitleEdit;

  /// No description provided for @fxferFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New transfer'**
  String get fxferFormTitleNew;

  /// No description provided for @fxferFromNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose the account the money leaves.'**
  String get fxferFromNeeded;

  /// No description provided for @fxferLoadError.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. Try again.'**
  String get fxferLoadError;

  /// No description provided for @fxferLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfers could not be loaded'**
  String get fxferLoadErrorTitle;

  /// No description provided for @fxferMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get fxferMenuDelete;

  /// No description provided for @fxferMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get fxferMenuEdit;

  /// No description provided for @fxferMenuReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse (bounced)'**
  String get fxferMenuReverse;

  /// No description provided for @fxferNarrow.
  ///
  /// In en, this message translates to:
  /// **'Narrow column'**
  String get fxferNarrow;

  /// No description provided for @fxferNeedTwo.
  ///
  /// In en, this message translates to:
  /// **'A transfer needs two accounts. Add another account first.'**
  String get fxferNeedTwo;

  /// No description provided for @fxferNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'No transfer matches the filters.'**
  String get fxferNoMatchBody;

  /// No description provided for @fxferNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches'**
  String get fxferNoMatchTitle;

  /// No description provided for @fxferNoMatchTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 transfer is hidden by the filters} other{{count} transfers are hidden by the filters}}'**
  String fxferNoMatchTotal(int count);

  /// No description provided for @fxferOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get fxferOptional;

  /// No description provided for @fxferRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get fxferRetry;

  /// No description provided for @fxferReverseAlready.
  ///
  /// In en, this message translates to:
  /// **'This transfer was already reversed.'**
  String get fxferReverseAlready;

  /// No description provided for @fxferReverseBody.
  ///
  /// In en, this message translates to:
  /// **'{summary}\n\nThis records that the transfer bounced: the amount goes back to the source account on the date below. Both stay in history, linked. A fee stays with the bank. To fix a mistake, use Edit instead.'**
  String fxferReverseBody(String summary);

  /// No description provided for @fxferReverseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Record reversal'**
  String get fxferReverseConfirm;

  /// No description provided for @fxferReverseOfReversal.
  ///
  /// In en, this message translates to:
  /// **'A reversal cannot be reversed.'**
  String get fxferReverseOfReversal;

  /// No description provided for @fxferReverseTitle.
  ///
  /// In en, this message translates to:
  /// **'Reverse this transfer?'**
  String get fxferReverseTitle;

  /// No description provided for @fxferRoute.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String fxferRoute(String from, String to);

  /// No description provided for @fxferRowActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String fxferRowActions(String name);

  /// No description provided for @fxferSameAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose two different accounts.'**
  String get fxferSameAccount;

  /// No description provided for @fxferSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get fxferSave;

  /// No description provided for @fxferSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all transfers'**
  String get fxferSelectAll;

  /// No description provided for @fxferSelectRow.
  ///
  /// In en, this message translates to:
  /// **'Select {name}'**
  String fxferSelectRow(String name);

  /// No description provided for @fxferSourceAfter.
  ///
  /// In en, this message translates to:
  /// **'Balance of the source after saving'**
  String get fxferSourceAfter;

  /// No description provided for @fxferSourceNow.
  ///
  /// In en, this message translates to:
  /// **'Balance of the source now'**
  String get fxferSourceNow;

  /// No description provided for @fxferSummary.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}, {amount}'**
  String fxferSummary(String from, String to, String amount);

  /// No description provided for @fxferTableLabel.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get fxferTableLabel;

  /// No description provided for @fxferTagBounced.
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get fxferTagBounced;

  /// No description provided for @fxferTagEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get fxferTagEdited;

  /// No description provided for @fxferTagEditedHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the audit view'**
  String get fxferTagEditedHint;

  /// No description provided for @fxferTagReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get fxferTagReversed;

  /// No description provided for @fxferToEmpty.
  ///
  /// In en, this message translates to:
  /// **'No other account holds this currency.'**
  String get fxferToEmpty;

  /// No description provided for @fxferToNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose the account the money goes to.'**
  String get fxferToNeeded;

  /// No description provided for @fxferToastBelowZero.
  ///
  /// In en, this message translates to:
  /// **'{account} is now below zero: {balance}.'**
  String fxferToastBelowZero(String account, String balance);

  /// No description provided for @fxferToastCorrected.
  ///
  /// In en, this message translates to:
  /// **'Saved as a correction. The original is kept in history.'**
  String get fxferToastCorrected;

  /// No description provided for @fxferToastEdited.
  ///
  /// In en, this message translates to:
  /// **'Description saved.'**
  String get fxferToastEdited;

  /// No description provided for @fxferToastRestored.
  ///
  /// In en, this message translates to:
  /// **'Transfer restored.'**
  String get fxferToastRestored;

  /// No description provided for @fxferToastReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversal recorded.'**
  String get fxferToastReversed;

  /// No description provided for @fxferToastSaved.
  ///
  /// In en, this message translates to:
  /// **'Transfer saved.'**
  String get fxferToastSaved;

  /// No description provided for @fxferToastVoided.
  ///
  /// In en, this message translates to:
  /// **'Transfer deleted. It is kept in history.'**
  String get fxferToastVoided;

  /// No description provided for @fxferVoidBody.
  ///
  /// In en, this message translates to:
  /// **'{summary}\n\nDeleting voids it: it stops moving money between the accounts, and stays in history where you can restore it.'**
  String fxferVoidBody(String summary);

  /// No description provided for @fxferVoidReasonLine.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String fxferVoidReasonLine(String reason);

  /// No description provided for @fxferVoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this transfer?'**
  String get fxferVoidTitle;

  /// When a transfer was voided, for example "Voided on Nov 1, 2026 at 9:00 AM".
  ///
  /// In en, this message translates to:
  /// **'Voided on {date} at {time}'**
  String fxferVoidedOn(DateTime date, DateTime time);

  /// No description provided for @fxferWiden.
  ///
  /// In en, this message translates to:
  /// **'Widen column'**
  String get fxferWiden;

  /// The name of the month on screen, for example "November 2026".
  ///
  /// In en, this message translates to:
  /// **'{month}'**
  String fcomMonthName(DateTime month);

  /// No description provided for @fcomMonthNext.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get fcomMonthNext;

  /// No description provided for @fcomMonthPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get fcomMonthPrevious;

  /// No description provided for @fbudAdd.
  ///
  /// In en, this message translates to:
  /// **'Set a limit'**
  String get fbudAdd;

  /// No description provided for @fbudAddNoCategory.
  ///
  /// In en, this message translates to:
  /// **'Every expense category already has a limit this month.'**
  String get fbudAddNoCategory;

  /// No description provided for @fbudBarSpoken.
  ///
  /// In en, this message translates to:
  /// **'{percent} percent of the limit used'**
  String fbudBarSpoken(int percent);

  /// No description provided for @fbudCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get fbudCancel;

  /// No description provided for @fbudCategoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No expense categories to choose.'**
  String get fbudCategoryEmpty;

  /// No description provided for @fbudCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get fbudCategoryHint;

  /// No description provided for @fbudCategoryNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get fbudCategoryNeeded;

  /// No description provided for @fbudCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy last month\'s limits'**
  String get fbudCopy;

  /// No description provided for @fbudCopyBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{One limit from {from} will be written into {to}.} other{{count} limits from {from} will be written into {to}.}} A category that already has its own limit in {to} is left as it is.'**
  String fbudCopyBody(int count, String from, String to);

  /// No description provided for @fbudCopyClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get fbudCopyClose;

  /// No description provided for @fbudCopyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Copy limits'**
  String get fbudCopyConfirm;

  /// No description provided for @fbudCopyLine.
  ///
  /// In en, this message translates to:
  /// **'{name}: {limit}'**
  String fbudCopyLine(String name, String limit);

  /// No description provided for @fbudCopyMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{and one more} other{and {count} more}}'**
  String fbudCopyMore(int count);

  /// No description provided for @fbudCopyNothing.
  ///
  /// In en, this message translates to:
  /// **'{from} has no limits of its own to copy, or {to} already has its own for each of them. A limit set earlier still applies to {to}.'**
  String fbudCopyNothing(String from, String to);

  /// No description provided for @fbudCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy limits into {to}?'**
  String fbudCopyTitle(String to);

  /// No description provided for @fbudCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get fbudCurrencyLabel;

  /// No description provided for @fbudEditorApplies.
  ///
  /// In en, this message translates to:
  /// **'This limit applies to {month} and to every later month until you set another one.'**
  String fbudEditorApplies(String month);

  /// The first name is the month the limit came from, for example "October 2026"; the second is the month being edited.
  ///
  /// In en, this message translates to:
  /// **'{month} uses the limit set for {from}. Saving writes a limit for {month} only; {from} stays as it was.'**
  String fbudEditorInheritedNote(DateTime from, String month);

  /// No description provided for @fbudEditorResize.
  ///
  /// In en, this message translates to:
  /// **'Widen panel'**
  String get fbudEditorResize;

  /// No description provided for @fbudEditorTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit limit'**
  String get fbudEditorTitleEdit;

  /// No description provided for @fbudEditorTitleNew.
  ///
  /// In en, this message translates to:
  /// **'Set a limit'**
  String get fbudEditorTitleNew;

  /// No description provided for @fbudEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick a category and the most you want to spend in it each month. Below are limits based on what you spent in the last three months.'**
  String get fbudEmptyBody;

  /// No description provided for @fbudEmptyBodyNoHistory.
  ///
  /// In en, this message translates to:
  /// **'Pick a category and the most you want to spend in it each month. Once you have a month of spending, limits are suggested here.'**
  String get fbudEmptyBodyNoHistory;

  /// No description provided for @fbudEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No budgets yet'**
  String get fbudEmptyTitle;

  /// No description provided for @fbudFieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get fbudFieldCategory;

  /// No description provided for @fbudFieldLimit.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit ({currency})'**
  String fbudFieldLimit(String currency);

  /// No description provided for @fbudFieldThreshold.
  ///
  /// In en, this message translates to:
  /// **'Warn me at (percent)'**
  String get fbudFieldThreshold;

  /// No description provided for @fbudGoalAmounts.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {target}'**
  String fbudGoalAmounts(String saved, String target);

  /// No description provided for @fbudGoalBarSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name}: {percent} percent saved'**
  String fbudGoalBarSpoken(String name, int percent);

  /// No description provided for @fbudGoalLine.
  ///
  /// In en, this message translates to:
  /// **'{name}, {percent} percent'**
  String fbudGoalLine(String name, int percent);

  /// No description provided for @fbudHistoryClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get fbudHistoryClose;

  /// No description provided for @fbudHistoryError.
  ///
  /// In en, this message translates to:
  /// **'The history could not be read.'**
  String get fbudHistoryError;

  /// No description provided for @fbudHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}: last months'**
  String fbudHistoryTitle(String name);

  /// Says which earlier month a limit was set in, for example "October 2026".
  ///
  /// In en, this message translates to:
  /// **'Limit carried over from {month}'**
  String fbudInheritedFrom(DateTime month);

  /// No description provided for @fbudLoadError.
  ///
  /// In en, this message translates to:
  /// **'The budgets could not be read. Nothing is shown rather than a wrong figure.'**
  String get fbudLoadError;

  /// No description provided for @fbudLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Budgets could not be loaded'**
  String get fbudLoadErrorTitle;

  /// No description provided for @fbudMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit limit'**
  String get fbudMenuEdit;

  /// No description provided for @fbudMenuGoToOrigin.
  ///
  /// In en, this message translates to:
  /// **'Go to {origin}'**
  String fbudMenuGoToOrigin(String origin);

  /// No description provided for @fbudMenuHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get fbudMenuHistory;

  /// No description provided for @fbudMenuRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove limit'**
  String get fbudMenuRemove;

  /// No description provided for @fbudNoneThisMonth.
  ///
  /// In en, this message translates to:
  /// **'No limit applies to {month} yet. Set one, or copy last month\'s limits.'**
  String fbudNoneThisMonth(String month);

  /// No description provided for @fbudOverallLine.
  ///
  /// In en, this message translates to:
  /// **'{state}: {percent} percent of the total limit used'**
  String fbudOverallLine(String state, int percent);

  /// No description provided for @fbudPercentAndAlert.
  ///
  /// In en, this message translates to:
  /// **'{percent} percent used. Warns at {alert} percent.'**
  String fbudPercentAndAlert(int percent, int alert);

  /// No description provided for @fbudRemoveInherited.
  ///
  /// In en, this message translates to:
  /// **'This limit comes from {origin}. Remove it there.'**
  String fbudRemoveInherited(String origin);

  /// No description provided for @fbudRowActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String fbudRowActions(String name);

  /// No description provided for @fbudRowSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name}. {state}. {amounts}'**
  String fbudRowSpoken(String name, String state, String amounts);

  /// No description provided for @fbudSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get fbudSave;

  /// No description provided for @fbudSavingsError.
  ///
  /// In en, this message translates to:
  /// **'Savings goals could not be read.'**
  String get fbudSavingsError;

  /// No description provided for @fbudSavingsNone.
  ///
  /// In en, this message translates to:
  /// **'No open savings goals in this currency.'**
  String get fbudSavingsNone;

  /// No description provided for @fbudSavingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get fbudSavingsTitle;

  /// No description provided for @fbudSetLimitFor.
  ///
  /// In en, this message translates to:
  /// **'Set a limit for {name}'**
  String fbudSetLimitFor(String name);

  /// No description provided for @fbudSpentLeft.
  ///
  /// In en, this message translates to:
  /// **'Spent {spent} of {limit}. {left} left.'**
  String fbudSpentLeft(String spent, String limit, String left);

  /// No description provided for @fbudSpentOnly.
  ///
  /// In en, this message translates to:
  /// **'Spent {spent}. No limit.'**
  String fbudSpentOnly(String spent);

  /// No description provided for @fbudSpentOver.
  ///
  /// In en, this message translates to:
  /// **'Spent {spent} of {limit}. Over by {over}.'**
  String fbudSpentOver(String spent, String limit, String over);

  /// No description provided for @fbudStateAt.
  ///
  /// In en, this message translates to:
  /// **'At the limit'**
  String get fbudStateAt;

  /// No description provided for @fbudStateNear.
  ///
  /// In en, this message translates to:
  /// **'Near the limit'**
  String get fbudStateNear;

  /// No description provided for @fbudStateNoLimit.
  ///
  /// In en, this message translates to:
  /// **'No limit set'**
  String get fbudStateNoLimit;

  /// No description provided for @fbudStateNoSpend.
  ///
  /// In en, this message translates to:
  /// **'No spending yet'**
  String get fbudStateNoSpend;

  /// No description provided for @fbudStateOver.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get fbudStateOver;

  /// No description provided for @fbudStateUnder.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get fbudStateUnder;

  /// No description provided for @fbudSuggestLine.
  ///
  /// In en, this message translates to:
  /// **'{name}: {limit} a month'**
  String fbudSuggestLine(String name, String limit);

  /// No description provided for @fbudSuggestTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggested from your last three months'**
  String get fbudSuggestTitle;

  /// No description provided for @fbudSuggestUse.
  ///
  /// In en, this message translates to:
  /// **'Use for {name}'**
  String fbudSuggestUse(String name);

  /// No description provided for @fbudSummarySpoken.
  ///
  /// In en, this message translates to:
  /// **'{month}: spent {spent} of {budgeted}. {state}.'**
  String fbudSummarySpoken(
      String month, String spent, String budgeted, String state);

  /// No description provided for @fbudSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget for {month}'**
  String fbudSummaryTitle(String month);

  /// No description provided for @fbudThresholdHelp.
  ///
  /// In en, this message translates to:
  /// **'The budget shows a warning once this share of the limit is spent. 1 to 100.'**
  String get fbudThresholdHelp;

  /// No description provided for @fbudThresholdInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 100.'**
  String get fbudThresholdInvalid;

  /// No description provided for @fbudTitle.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get fbudTitle;

  /// No description provided for @fbudToastCopied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{One limit copied.} other{{count} limits copied.}}'**
  String fbudToastCopied(int count);

  /// No description provided for @fbudToastRemoved.
  ///
  /// In en, this message translates to:
  /// **'Limit removed.'**
  String get fbudToastRemoved;

  /// No description provided for @fbudToastSaved.
  ///
  /// In en, this message translates to:
  /// **'Limit saved.'**
  String get fbudToastSaved;

  /// No description provided for @fbudTotalBudgeted.
  ///
  /// In en, this message translates to:
  /// **'Budgeted'**
  String get fbudTotalBudgeted;

  /// No description provided for @fbudTotalOver.
  ///
  /// In en, this message translates to:
  /// **'Over by'**
  String get fbudTotalOver;

  /// No description provided for @fbudTotalRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get fbudTotalRemaining;

  /// No description provided for @fbudTotalSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get fbudTotalSpent;

  /// No description provided for @fbudUnbudgetedHint.
  ///
  /// In en, this message translates to:
  /// **'Spending in categories that have no limit this month.'**
  String get fbudUnbudgetedHint;

  /// No description provided for @fbudUnbudgetedTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending without a limit'**
  String get fbudUnbudgetedTitle;

  /// No description provided for @fbudUnbudgetedTotal.
  ///
  /// In en, this message translates to:
  /// **'Spending without a limit: {amount}'**
  String fbudUnbudgetedTotal(String amount);

  /// No description provided for @fbudUncategorised.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get fbudUncategorised;

  /// No description provided for @fbudUnknownCategory.
  ///
  /// In en, this message translates to:
  /// **'Unknown category'**
  String get fbudUnknownCategory;

  /// No description provided for @fbudSavingsAll.
  ///
  /// In en, this message translates to:
  /// **'All savings goals'**
  String get fbudSavingsAll;

  /// No description provided for @fsavAccountEmpty.
  ///
  /// In en, this message translates to:
  /// **'No account holds this currency yet. Add one under Accounts.'**
  String get fsavAccountEmpty;

  /// No description provided for @fsavAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose where the money comes from, or goes back to. Without an account only the goal changes.'**
  String get fsavAccountHelp;

  /// No description provided for @fsavAccountOption.
  ///
  /// In en, this message translates to:
  /// **'{name}, {balance}'**
  String fsavAccountOption(String name, String balance);

  /// No description provided for @fsavAccountOptionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{name}, balance unavailable'**
  String fsavAccountOptionUnavailable(String name);

  /// No description provided for @fsavAchievedBadge.
  ///
  /// In en, this message translates to:
  /// **'Marked achieved'**
  String get fsavAchievedBadge;

  /// No description provided for @fsavAdd.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get fsavAdd;

  /// No description provided for @fsavArchivedBadge.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get fsavArchivedBadge;

  /// No description provided for @fsavArchivedNote.
  ///
  /// In en, this message translates to:
  /// **'{name} is archived. The record is still saved against it.'**
  String fsavArchivedNote(String name);

  /// No description provided for @fsavAuditEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been corrected or voided.'**
  String get fsavAuditEmpty;

  /// No description provided for @fsavAuditHide.
  ///
  /// In en, this message translates to:
  /// **'Hide corrected and voided records'**
  String get fsavAuditHide;

  /// No description provided for @fsavAuditReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String fsavAuditReason(String reason);

  /// No description provided for @fsavAuditReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced by a correction'**
  String get fsavAuditReplaced;

  /// No description provided for @fsavAuditShow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Show corrected and voided records} one{Show 1 corrected or voided record} other{Show {count} corrected or voided records}}'**
  String fsavAuditShow(int count);

  /// No description provided for @fsavAuditVoided.
  ///
  /// In en, this message translates to:
  /// **'Deleted (voided)'**
  String get fsavAuditVoided;

  /// No description provided for @fsavBelowZero.
  ///
  /// In en, this message translates to:
  /// **'{account} will be below zero: {balance}. You can still save.'**
  String fsavBelowZero(String account, String balance);

  /// No description provided for @fsavCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get fsavCancel;

  /// No description provided for @fsavCardActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String fsavCardActions(String name);

  /// No description provided for @fsavCardSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name}: {percent} percent, {saved} saved of {target}'**
  String fsavCardSpoken(String name, int percent, String saved, String target);

  /// No description provided for @fsavContribTitleAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to {name}'**
  String fsavContribTitleAdd(String name);

  /// No description provided for @fsavContribTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit record'**
  String get fsavContribTitleEdit;

  /// No description provided for @fsavContribTitleWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Take out of {name}'**
  String fsavContribTitleWithdraw(String name);

  /// No description provided for @fsavContribute.
  ///
  /// In en, this message translates to:
  /// **'Contribute'**
  String get fsavContribute;

  /// No description provided for @fsavCorrectionNote.
  ///
  /// In en, this message translates to:
  /// **'Changing the amount, the account or the date saves a correction. The original is kept in history.'**
  String get fsavCorrectionNote;

  /// No description provided for @fsavDateHint.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get fsavDateHint;

  /// No description provided for @fsavDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day left} other{{days} days left}}'**
  String fsavDaysLeft(int days);

  /// No description provided for @fsavDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'A goal with no records is removed. A goal that has records cannot be deleted; archive it instead.'**
  String get fsavDeleteBody;

  /// No description provided for @fsavDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get fsavDeleteConfirm;

  /// No description provided for @fsavDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String fsavDeleteTitle(String name);

  /// No description provided for @fsavDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get fsavDueToday;

  /// No description provided for @fsavEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A goal is an amount you are saving toward. Money you put in comes out of an account you choose, so both stay in step.'**
  String get fsavEmptyBody;

  /// No description provided for @fsavEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No savings goals yet'**
  String get fsavEmptyTitle;

  /// No description provided for @fsavFieldAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get fsavFieldAccount;

  /// No description provided for @fsavFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String fsavFieldAmount(String currency);

  /// No description provided for @fsavFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fsavFieldDate;

  /// No description provided for @fsavFieldEmoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get fsavFieldEmoji;

  /// No description provided for @fsavFieldName.
  ///
  /// In en, this message translates to:
  /// **'Goal name'**
  String get fsavFieldName;

  /// No description provided for @fsavFieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get fsavFieldNote;

  /// No description provided for @fsavFieldTarget.
  ///
  /// In en, this message translates to:
  /// **'Target amount ({currency})'**
  String fsavFieldTarget(String currency);

  /// No description provided for @fsavFilterAchieved.
  ///
  /// In en, this message translates to:
  /// **'Achieved'**
  String get fsavFilterAchieved;

  /// No description provided for @fsavFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get fsavFilterAll;

  /// No description provided for @fsavFilterArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get fsavFilterArchived;

  /// No description provided for @fsavFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No goals in this view.'**
  String get fsavFilterEmpty;

  /// No description provided for @fsavFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'Show goals'**
  String get fsavFilterLabel;

  /// No description provided for @fsavFilterOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get fsavFilterOpen;

  /// No description provided for @fsavFormResize.
  ///
  /// In en, this message translates to:
  /// **'Widen panel'**
  String get fsavFormResize;

  /// No description provided for @fsavFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get fsavFormTitleEdit;

  /// No description provided for @fsavFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get fsavFormTitleNew;

  /// No description provided for @fsavFromAccount.
  ///
  /// In en, this message translates to:
  /// **'Account: {name}'**
  String fsavFromAccount(String name);

  /// No description provided for @fsavHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records yet.'**
  String get fsavHistoryEmpty;

  /// No description provided for @fsavHistoryError.
  ///
  /// In en, this message translates to:
  /// **'The history could not be read.'**
  String get fsavHistoryError;

  /// No description provided for @fsavHistorySummary.
  ///
  /// In en, this message translates to:
  /// **'Saved {saved} of {target}'**
  String fsavHistorySummary(String saved, String target);

  /// No description provided for @fsavHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'History of {name}'**
  String fsavHistoryTitle(String name);

  /// No description provided for @fsavKindContribution.
  ///
  /// In en, this message translates to:
  /// **'Contribution'**
  String get fsavKindContribution;

  /// No description provided for @fsavKindWithdrawal.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal'**
  String get fsavKindWithdrawal;

  /// No description provided for @fsavLoadError.
  ///
  /// In en, this message translates to:
  /// **'The goals could not be read. Nothing is shown rather than a wrong figure.'**
  String get fsavLoadError;

  /// No description provided for @fsavLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goals could not be loaded'**
  String get fsavLoadErrorTitle;

  /// No description provided for @fsavMarkAchieved.
  ///
  /// In en, this message translates to:
  /// **'Mark achieved'**
  String get fsavMarkAchieved;

  /// No description provided for @fsavMarkEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get fsavMarkEdited;

  /// No description provided for @fsavMarkReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get fsavMarkReversal;

  /// No description provided for @fsavMarkReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get fsavMarkReversed;

  /// No description provided for @fsavMenuArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get fsavMenuArchive;

  /// No description provided for @fsavMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get fsavMenuDelete;

  /// No description provided for @fsavMenuDeleteRecord.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get fsavMenuDeleteRecord;

  /// No description provided for @fsavMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get fsavMenuEdit;

  /// No description provided for @fsavMenuHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get fsavMenuHistory;

  /// No description provided for @fsavMenuMarkAchieved.
  ///
  /// In en, this message translates to:
  /// **'Mark achieved'**
  String get fsavMenuMarkAchieved;

  /// No description provided for @fsavMenuReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get fsavMenuReopen;

  /// No description provided for @fsavMenuReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse (bounced)'**
  String get fsavMenuReverse;

  /// No description provided for @fsavMenuUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get fsavMenuUnarchive;

  /// No description provided for @fsavNameNeeded.
  ///
  /// In en, this message translates to:
  /// **'Give the goal a name.'**
  String get fsavNameNeeded;

  /// No description provided for @fsavNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account'**
  String get fsavNoAccount;

  /// No description provided for @fsavNoAccountRecord.
  ///
  /// In en, this message translates to:
  /// **'No account was changed'**
  String get fsavNoAccountRecord;

  /// No description provided for @fsavOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get fsavOptional;

  /// No description provided for @fsavOverWithdraw.
  ///
  /// In en, this message translates to:
  /// **'This takes out more than {goal} holds. It is recorded, the account gets the full amount back, and the goal shows below zero.'**
  String fsavOverWithdraw(String goal);

  /// No description provided for @fsavOverWithdrawnNote.
  ///
  /// In en, this message translates to:
  /// **'More was taken out than was saved: {saved}.'**
  String fsavOverWithdrawnNote(String saved);

  /// No description provided for @fsavOverdue.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{Overdue by 1 day} other{Overdue by {days} days}}'**
  String fsavOverdue(int days);

  /// No description provided for @fsavPercentShort.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String fsavPercentShort(int percent);

  /// No description provided for @fsavPreviewAccount.
  ///
  /// In en, this message translates to:
  /// **'{account}: {change}, balance after {after}'**
  String fsavPreviewAccount(String account, String change, String after);

  /// No description provided for @fsavPreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount to see what changes.'**
  String get fsavPreviewEmpty;

  /// No description provided for @fsavPreviewGoal.
  ///
  /// In en, this message translates to:
  /// **'{goal}: {change}, saved after {after}'**
  String fsavPreviewGoal(String goal, String change, String after);

  /// No description provided for @fsavPreviewNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account is named, so no account changes.'**
  String get fsavPreviewNoAccount;

  /// No description provided for @fsavPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'What this changes'**
  String get fsavPreviewTitle;

  /// No description provided for @fsavPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The account balance could not be read, so the effect on it is not shown.'**
  String get fsavPreviewUnavailable;

  /// No description provided for @fsavReachedNote.
  ///
  /// In en, this message translates to:
  /// **'Target reached.'**
  String get fsavReachedNote;

  /// No description provided for @fsavRecordActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {record}'**
  String fsavRecordActions(String record);

  /// No description provided for @fsavRecordHasReversal.
  ///
  /// In en, this message translates to:
  /// **'This record has a reversal. Void the reversal first.'**
  String get fsavRecordHasReversal;

  /// No description provided for @fsavRecordLine.
  ///
  /// In en, this message translates to:
  /// **'{date}, {kind}, {amount}'**
  String fsavRecordLine(String date, String kind, String amount);

  /// No description provided for @fsavRemaining.
  ///
  /// In en, this message translates to:
  /// **'{amount} to go'**
  String fsavRemaining(String amount);

  /// No description provided for @fsavRequiredMonthly.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} a month to reach it in time.'**
  String fsavRequiredMonthly(String amount);

  /// No description provided for @fsavRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get fsavRestore;

  /// No description provided for @fsavReverseAlready.
  ///
  /// In en, this message translates to:
  /// **'This record was already reversed.'**
  String get fsavReverseAlready;

  /// No description provided for @fsavReverseBodyContribution.
  ///
  /// In en, this message translates to:
  /// **'{amount} that went into {goal} was returned (the transfer bounced). A linked opposite record is added; both stay in history and the account gets the money back.'**
  String fsavReverseBodyContribution(String amount, String goal);

  /// No description provided for @fsavReverseBodyWithdrawal.
  ///
  /// In en, this message translates to:
  /// **'{amount} that came out of {goal} did not arrive (the transfer bounced). A linked opposite record is added; both stay in history.'**
  String fsavReverseBodyWithdrawal(String amount, String goal);

  /// No description provided for @fsavReverseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get fsavReverseConfirm;

  /// No description provided for @fsavReverseOfReversal.
  ///
  /// In en, this message translates to:
  /// **'A reversal cannot be reversed. Record a new contribution instead.'**
  String get fsavReverseOfReversal;

  /// No description provided for @fsavReverseTitle.
  ///
  /// In en, this message translates to:
  /// **'Reverse this record?'**
  String get fsavReverseTitle;

  /// No description provided for @fsavRingSpoken.
  ///
  /// In en, this message translates to:
  /// **'{percent} percent of the target saved'**
  String fsavRingSpoken(int percent);

  /// No description provided for @fsavSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get fsavSave;

  /// No description provided for @fsavSavedOf.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {target}'**
  String fsavSavedOf(String saved, String target);

  /// No description provided for @fsavTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date {date}'**
  String fsavTargetDate(String date);

  /// No description provided for @fsavTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get fsavTitle;

  /// No description provided for @fsavToastAchieved.
  ///
  /// In en, this message translates to:
  /// **'Marked as achieved.'**
  String get fsavToastAchieved;

  /// No description provided for @fsavToastArchived.
  ///
  /// In en, this message translates to:
  /// **'Goal archived.'**
  String get fsavToastArchived;

  /// No description provided for @fsavToastBelowZero.
  ///
  /// In en, this message translates to:
  /// **'{account} is now below zero: {balance}.'**
  String fsavToastBelowZero(String account, String balance);

  /// No description provided for @fsavToastBoth.
  ///
  /// In en, this message translates to:
  /// **'Saved. {account} {accountChange}, {goal} {goalChange}.'**
  String fsavToastBoth(
      String account, String accountChange, String goal, String goalChange);

  /// No description provided for @fsavToastCorrected.
  ///
  /// In en, this message translates to:
  /// **'Saved as a correction. The original is kept in history.'**
  String get fsavToastCorrected;

  /// No description provided for @fsavToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Goal deleted.'**
  String get fsavToastDeleted;

  /// No description provided for @fsavToastGoalCreated.
  ///
  /// In en, this message translates to:
  /// **'Goal created.'**
  String get fsavToastGoalCreated;

  /// No description provided for @fsavToastGoalOnly.
  ///
  /// In en, this message translates to:
  /// **'Saved. {goal} {goalChange}. No account was changed.'**
  String fsavToastGoalOnly(String goal, String goalChange);

  /// No description provided for @fsavToastGoalSaved.
  ///
  /// In en, this message translates to:
  /// **'Goal saved.'**
  String get fsavToastGoalSaved;

  /// No description provided for @fsavToastNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved.'**
  String get fsavToastNoteSaved;

  /// No description provided for @fsavToastReopened.
  ///
  /// In en, this message translates to:
  /// **'Goal reopened.'**
  String get fsavToastReopened;

  /// No description provided for @fsavToastRestored.
  ///
  /// In en, this message translates to:
  /// **'Record restored.'**
  String get fsavToastRestored;

  /// No description provided for @fsavToastReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversal recorded.'**
  String get fsavToastReversed;

  /// No description provided for @fsavToastUnarchived.
  ///
  /// In en, this message translates to:
  /// **'Goal unarchived.'**
  String get fsavToastUnarchived;

  /// No description provided for @fsavToastVoided.
  ///
  /// In en, this message translates to:
  /// **'Record deleted. It is kept in history.'**
  String get fsavToastVoided;

  /// No description provided for @fsavUndoVoidReason.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get fsavUndoVoidReason;

  /// No description provided for @fsavVoidBody.
  ///
  /// In en, this message translates to:
  /// **'{amount} for {goal}.\n\nDeleting voids the record: it stops counting toward the goal and the account, and stays in history where you can restore it.'**
  String fsavVoidBody(String amount, String goal);

  /// No description provided for @fsavVoidConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get fsavVoidConfirm;

  /// No description provided for @fsavVoidReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get fsavVoidReason;

  /// No description provided for @fsavVoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this record?'**
  String get fsavVoidTitle;

  /// No description provided for @fsavWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get fsavWithdraw;

  /// No description provided for @fsavWithdrawNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing is saved yet to take out.'**
  String get fsavWithdrawNothing;

  /// No description provided for @fdebtAccountEmpty.
  ///
  /// In en, this message translates to:
  /// **'No account holds this currency yet. Add one under Accounts.'**
  String get fdebtAccountEmpty;

  /// No description provided for @fdebtAccountHelpIn.
  ///
  /// In en, this message translates to:
  /// **'Choose the account the money comes into. Without an account only the debt changes.'**
  String get fdebtAccountHelpIn;

  /// No description provided for @fdebtAccountHelpOut.
  ///
  /// In en, this message translates to:
  /// **'Choose the account the money goes out of. Without an account only the debt changes.'**
  String get fdebtAccountHelpOut;

  /// No description provided for @fdebtAccountOption.
  ///
  /// In en, this message translates to:
  /// **'{name}, {balance}'**
  String fdebtAccountOption(String name, String balance);

  /// No description provided for @fdebtAccountOptionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{name}, balance unavailable'**
  String fdebtAccountOptionUnavailable(String name);

  /// No description provided for @fdebtAdd.
  ///
  /// In en, this message translates to:
  /// **'New debt'**
  String get fdebtAdd;

  /// No description provided for @fdebtAuditEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been corrected or voided.'**
  String get fdebtAuditEmpty;

  /// No description provided for @fdebtAuditHide.
  ///
  /// In en, this message translates to:
  /// **'Hide corrected and voided payments'**
  String get fdebtAuditHide;

  /// No description provided for @fdebtAuditLine.
  ///
  /// In en, this message translates to:
  /// **'{date}, {amount}'**
  String fdebtAuditLine(String date, String amount);

  /// No description provided for @fdebtAuditReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String fdebtAuditReason(String reason);

  /// No description provided for @fdebtAuditReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced by a correction'**
  String get fdebtAuditReplaced;

  /// No description provided for @fdebtAuditShow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Show corrected and voided payments} one{Show 1 corrected or voided payment} other{Show {count} corrected or voided payments}}'**
  String fdebtAuditShow(int count);

  /// No description provided for @fdebtAuditVoided.
  ///
  /// In en, this message translates to:
  /// **'Deleted (voided)'**
  String get fdebtAuditVoided;

  /// No description provided for @fdebtBackToDebts.
  ///
  /// In en, this message translates to:
  /// **'All debts'**
  String get fdebtBackToDebts;

  /// No description provided for @fdebtBarSpoken.
  ///
  /// In en, this message translates to:
  /// **'{percent} percent paid'**
  String fdebtBarSpoken(int percent);

  /// No description provided for @fdebtBelowZero.
  ///
  /// In en, this message translates to:
  /// **'{account} will be below zero: {balance}. You can still save.'**
  String fdebtBelowZero(String account, String balance);

  /// No description provided for @fdebtBorrowedChoice.
  ///
  /// In en, this message translates to:
  /// **'I borrowed'**
  String get fdebtBorrowedChoice;

  /// No description provided for @fdebtCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get fdebtCancel;

  /// No description provided for @fdebtCardActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String fdebtCardActions(String name);

  /// No description provided for @fdebtCardSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name}: {original}, {left} left'**
  String fdebtCardSpoken(String name, String original, String left);

  /// No description provided for @fdebtColAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get fdebtColAccount;

  /// No description provided for @fdebtColAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get fdebtColAmount;

  /// No description provided for @fdebtColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fdebtColDate;

  /// No description provided for @fdebtColLeft.
  ///
  /// In en, this message translates to:
  /// **'Left after'**
  String get fdebtColLeft;

  /// No description provided for @fdebtColNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get fdebtColNote;

  /// No description provided for @fdebtCorrectionNote.
  ///
  /// In en, this message translates to:
  /// **'Changing the amount, the account or the date saves a correction. The original is kept in history.'**
  String get fdebtCorrectionNote;

  /// No description provided for @fdebtCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get fdebtCurrencyLabel;

  /// No description provided for @fdebtCurrencyLocked.
  ///
  /// In en, this message translates to:
  /// **'The currency cannot change once the debt exists.'**
  String get fdebtCurrencyLocked;

  /// No description provided for @fdebtDateLine.
  ///
  /// In en, this message translates to:
  /// **'Since {date}'**
  String fdebtDateLine(String date);

  /// No description provided for @fdebtDeleteBlocked.
  ///
  /// In en, this message translates to:
  /// **'A debt with payments cannot be deleted. Mark it settled instead.'**
  String get fdebtDeleteBlocked;

  /// No description provided for @fdebtDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'A debt with no payments is removed. One that has payments cannot be deleted; mark it settled instead.'**
  String get fdebtDeleteBody;

  /// No description provided for @fdebtDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete debt'**
  String get fdebtDeleteConfirm;

  /// No description provided for @fdebtDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the debt with {person}?'**
  String fdebtDeleteTitle(String person);

  /// No description provided for @fdebtDirectionBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Money you borrowed'**
  String get fdebtDirectionBorrowed;

  /// No description provided for @fdebtDirectionLent.
  ///
  /// In en, this message translates to:
  /// **'Money you lent'**
  String get fdebtDirectionLent;

  /// No description provided for @fdebtDirectionLocked.
  ///
  /// In en, this message translates to:
  /// **'The direction cannot change once the debt exists.'**
  String get fdebtDirectionLocked;

  /// No description provided for @fdebtEmptyBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Nothing borrowed. Add a debt when you borrow money.'**
  String get fdebtEmptyBorrowed;

  /// No description provided for @fdebtEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'No debts yet. Add one when you lend or borrow money; payments then bring what is left down.'**
  String get fdebtEmptyHint;

  /// No description provided for @fdebtEmptyLent.
  ///
  /// In en, this message translates to:
  /// **'Nothing lent out. Add a debt when you lend money.'**
  String get fdebtEmptyLent;

  /// No description provided for @fdebtFieldAccountIn.
  ///
  /// In en, this message translates to:
  /// **'Paid into account'**
  String get fdebtFieldAccountIn;

  /// No description provided for @fdebtFieldAccountOut.
  ///
  /// In en, this message translates to:
  /// **'Paid from account'**
  String get fdebtFieldAccountOut;

  /// No description provided for @fdebtFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String fdebtFieldAmount(String currency);

  /// No description provided for @fdebtFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fdebtFieldDate;

  /// No description provided for @fdebtFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'What it was for'**
  String get fdebtFieldDescription;

  /// No description provided for @fdebtFieldDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get fdebtFieldDirection;

  /// No description provided for @fdebtFieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get fdebtFieldNote;

  /// No description provided for @fdebtFieldPersonBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Borrowed from'**
  String get fdebtFieldPersonBorrowed;

  /// No description provided for @fdebtFieldPersonLent.
  ///
  /// In en, this message translates to:
  /// **'Lent to'**
  String get fdebtFieldPersonLent;

  /// No description provided for @fdebtFieldRepayAmount.
  ///
  /// In en, this message translates to:
  /// **'Payment ({currency})'**
  String fdebtFieldRepayAmount(String currency);

  /// No description provided for @fdebtFigureLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get fdebtFigureLeft;

  /// No description provided for @fdebtFigureOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get fdebtFigureOriginal;

  /// No description provided for @fdebtFigurePaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get fdebtFigurePaid;

  /// No description provided for @fdebtFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get fdebtFilterAll;

  /// No description provided for @fdebtFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'Show debts'**
  String get fdebtFilterLabel;

  /// No description provided for @fdebtFilterOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get fdebtFilterOpen;

  /// No description provided for @fdebtFilterSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get fdebtFilterSettled;

  /// No description provided for @fdebtFormResize.
  ///
  /// In en, this message translates to:
  /// **'Widen panel'**
  String get fdebtFormResize;

  /// No description provided for @fdebtFormTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit debt'**
  String get fdebtFormTitleEdit;

  /// No description provided for @fdebtFormTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New debt'**
  String get fdebtFormTitleNew;

  /// No description provided for @fdebtGoneBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted on another device.'**
  String get fdebtGoneBody;

  /// No description provided for @fdebtGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This debt no longer exists'**
  String get fdebtGoneTitle;

  /// No description provided for @fdebtGroupBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Money you borrowed'**
  String get fdebtGroupBorrowed;

  /// No description provided for @fdebtGroupLent.
  ///
  /// In en, this message translates to:
  /// **'Money you lent'**
  String get fdebtGroupLent;

  /// No description provided for @fdebtLeft.
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get fdebtLeft;

  /// No description provided for @fdebtLeftAfter.
  ///
  /// In en, this message translates to:
  /// **'{amount} left after this'**
  String fdebtLeftAfter(String amount);

  /// No description provided for @fdebtLentChoice.
  ///
  /// In en, this message translates to:
  /// **'I lent'**
  String get fdebtLentChoice;

  /// No description provided for @fdebtLoadError.
  ///
  /// In en, this message translates to:
  /// **'The debts could not be read. Nothing is shown rather than a wrong figure.'**
  String get fdebtLoadError;

  /// No description provided for @fdebtLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Debts could not be loaded'**
  String get fdebtLoadErrorTitle;

  /// No description provided for @fdebtMarkEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get fdebtMarkEdited;

  /// No description provided for @fdebtMarkReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get fdebtMarkReversal;

  /// No description provided for @fdebtMarkReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get fdebtMarkReversed;

  /// No description provided for @fdebtMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete debt'**
  String get fdebtMenuDelete;

  /// No description provided for @fdebtMenuDeletePayment.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get fdebtMenuDeletePayment;

  /// No description provided for @fdebtMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get fdebtMenuEdit;

  /// No description provided for @fdebtMenuEditPayment.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get fdebtMenuEditPayment;

  /// No description provided for @fdebtMenuReminder.
  ///
  /// In en, this message translates to:
  /// **'Copy reminder note'**
  String get fdebtMenuReminder;

  /// No description provided for @fdebtMenuReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get fdebtMenuReopen;

  /// No description provided for @fdebtMenuReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse (bounced)'**
  String get fdebtMenuReverse;

  /// No description provided for @fdebtMenuSettle.
  ///
  /// In en, this message translates to:
  /// **'Mark settled'**
  String get fdebtMenuSettle;

  /// No description provided for @fdebtNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account'**
  String get fdebtNoAccount;

  /// No description provided for @fdebtNoAccountRecord.
  ///
  /// In en, this message translates to:
  /// **'No account was changed'**
  String get fdebtNoAccountRecord;

  /// No description provided for @fdebtNoMoney.
  ///
  /// In en, this message translates to:
  /// **'Adding a debt does not move any account. Only a payment can.'**
  String get fdebtNoMoney;

  /// No description provided for @fdebtNoPerson.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get fdebtNoPerson;

  /// No description provided for @fdebtNoneShownBorrowed.
  ///
  /// In en, this message translates to:
  /// **'No borrowed debts match this view.'**
  String get fdebtNoneShownBorrowed;

  /// No description provided for @fdebtNoneShownLent.
  ///
  /// In en, this message translates to:
  /// **'No lent debts match this view.'**
  String get fdebtNoneShownLent;

  /// No description provided for @fdebtOfOriginal.
  ///
  /// In en, this message translates to:
  /// **'of {amount}'**
  String fdebtOfOriginal(String amount);

  /// No description provided for @fdebtOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get fdebtOpen;

  /// No description provided for @fdebtOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get fdebtOptional;

  /// No description provided for @fdebtOriginalBelowPaid.
  ///
  /// In en, this message translates to:
  /// **'The amount cannot be lower than what has already been paid.'**
  String get fdebtOriginalBelowPaid;

  /// No description provided for @fdebtOverpaidNote.
  ///
  /// In en, this message translates to:
  /// **'Overpaid by {amount}.'**
  String fdebtOverpaidNote(String amount);

  /// No description provided for @fdebtOverpayAllow.
  ///
  /// In en, this message translates to:
  /// **'Record it anyway as an overpayment'**
  String get fdebtOverpayAllow;

  /// No description provided for @fdebtOverpayBlocked.
  ///
  /// In en, this message translates to:
  /// **'This is {extra} more than the {left} that is left. Lower the amount, or record it as an overpayment.'**
  String fdebtOverpayBlocked(String extra, String left);

  /// No description provided for @fdebtPaidLine.
  ///
  /// In en, this message translates to:
  /// **'{percent} percent paid, {count, plural, =0{no payments} one{1 payment} other{{count} payments}}'**
  String fdebtPaidLine(int percent, int count);

  /// No description provided for @fdebtPaymentSpoken.
  ///
  /// In en, this message translates to:
  /// **'{date}: {amount}, {left} left after'**
  String fdebtPaymentSpoken(String date, String amount, String left);

  /// No description provided for @fdebtPreviewAccount.
  ///
  /// In en, this message translates to:
  /// **'{account}: {change}, balance after {after}'**
  String fdebtPreviewAccount(String account, String change, String after);

  /// No description provided for @fdebtPreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount to see what changes.'**
  String get fdebtPreviewEmpty;

  /// No description provided for @fdebtPreviewNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account is named, so no account changes.'**
  String get fdebtPreviewNoAccount;

  /// No description provided for @fdebtPreviewRemaining.
  ///
  /// In en, this message translates to:
  /// **'{person}: {before} left now, {after} left after this payment'**
  String fdebtPreviewRemaining(String person, String before, String after);

  /// No description provided for @fdebtPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'What this changes'**
  String get fdebtPreviewTitle;

  /// No description provided for @fdebtPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The balances could not be read, so the effect of this payment is not shown.'**
  String get fdebtPreviewUnavailable;

  /// No description provided for @fdebtRecordActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {record}'**
  String fdebtRecordActions(String record);

  /// No description provided for @fdebtRecordHasReversal.
  ///
  /// In en, this message translates to:
  /// **'This payment has a reversal. Void the reversal first.'**
  String get fdebtRecordHasReversal;

  /// No description provided for @fdebtRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get fdebtRecordPayment;

  /// No description provided for @fdebtReminderHint.
  ///
  /// In en, this message translates to:
  /// **'A reminder is a note kept on this device. Nothing is sent to anyone.'**
  String get fdebtReminderHint;

  /// No description provided for @fdebtReminderText.
  ///
  /// In en, this message translates to:
  /// **'Reminder for {person}: {amount} is still owed from {date}.'**
  String fdebtReminderText(String person, String amount, String date);

  /// No description provided for @fdebtRepayTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit payment'**
  String get fdebtRepayTitleEdit;

  /// No description provided for @fdebtRepayTitleNew.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get fdebtRepayTitleNew;

  /// No description provided for @fdebtRepaymentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get fdebtRepaymentsEmpty;

  /// No description provided for @fdebtRepaymentsError.
  ///
  /// In en, this message translates to:
  /// **'The payments could not be read.'**
  String get fdebtRepaymentsError;

  /// No description provided for @fdebtRepaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get fdebtRepaymentsTitle;

  /// No description provided for @fdebtRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get fdebtRestore;

  /// No description provided for @fdebtReverseAlready.
  ///
  /// In en, this message translates to:
  /// **'This payment was already reversed.'**
  String get fdebtReverseAlready;

  /// No description provided for @fdebtReverseBody.
  ///
  /// In en, this message translates to:
  /// **'{amount} was paid and did not arrive (the payment bounced). A linked opposite record is added; both stay in history and the debt grows back.'**
  String fdebtReverseBody(String amount);

  /// No description provided for @fdebtReverseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get fdebtReverseConfirm;

  /// No description provided for @fdebtReverseOfReversal.
  ///
  /// In en, this message translates to:
  /// **'A reversal cannot be reversed. Record a new payment instead.'**
  String get fdebtReverseOfReversal;

  /// No description provided for @fdebtReverseTitle.
  ///
  /// In en, this message translates to:
  /// **'Reverse this payment?'**
  String get fdebtReverseTitle;

  /// No description provided for @fdebtSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get fdebtSave;

  /// No description provided for @fdebtSettleBody.
  ///
  /// In en, this message translates to:
  /// **'{left} is still owed. Marking it settled stops counting it as owed. The payments stay in history.'**
  String fdebtSettleBody(String left);

  /// No description provided for @fdebtSettleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mark settled'**
  String get fdebtSettleConfirm;

  /// No description provided for @fdebtSettleTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark this debt settled?'**
  String get fdebtSettleTitle;

  /// No description provided for @fdebtSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get fdebtSettled;

  /// No description provided for @fdebtSettledForgiven.
  ///
  /// In en, this message translates to:
  /// **'Marked settled with {left} left'**
  String fdebtSettledForgiven(String left);

  /// No description provided for @fdebtSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get fdebtSortLabel;

  /// No description provided for @fdebtSortLargest.
  ///
  /// In en, this message translates to:
  /// **'Most left'**
  String get fdebtSortLargest;

  /// No description provided for @fdebtSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get fdebtSortNewest;

  /// No description provided for @fdebtSortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get fdebtSortOldest;

  /// No description provided for @fdebtTitle.
  ///
  /// In en, this message translates to:
  /// **'Debts'**
  String get fdebtTitle;

  /// No description provided for @fdebtToastBelowZero.
  ///
  /// In en, this message translates to:
  /// **'{account} is now below zero: {balance}.'**
  String fdebtToastBelowZero(String account, String balance);

  /// No description provided for @fdebtToastCorrected.
  ///
  /// In en, this message translates to:
  /// **'Saved as a correction. The original is kept in history.'**
  String get fdebtToastCorrected;

  /// No description provided for @fdebtToastCreated.
  ///
  /// In en, this message translates to:
  /// **'Debt added.'**
  String get fdebtToastCreated;

  /// No description provided for @fdebtToastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Debt deleted.'**
  String get fdebtToastDeleted;

  /// No description provided for @fdebtToastNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved.'**
  String get fdebtToastNoteSaved;

  /// No description provided for @fdebtToastPaid.
  ///
  /// In en, this message translates to:
  /// **'Payment of {amount} saved. {account} {change}.'**
  String fdebtToastPaid(String amount, String account, String change);

  /// No description provided for @fdebtToastPaidNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Payment of {amount} saved. No account was changed.'**
  String fdebtToastPaidNoAccount(String amount);

  /// No description provided for @fdebtToastReminderCopied.
  ///
  /// In en, this message translates to:
  /// **'Reminder note copied.'**
  String get fdebtToastReminderCopied;

  /// No description provided for @fdebtToastReopened.
  ///
  /// In en, this message translates to:
  /// **'Debt reopened.'**
  String get fdebtToastReopened;

  /// No description provided for @fdebtToastRestored.
  ///
  /// In en, this message translates to:
  /// **'Payment restored.'**
  String get fdebtToastRestored;

  /// No description provided for @fdebtToastReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversal recorded.'**
  String get fdebtToastReversed;

  /// No description provided for @fdebtToastSaved.
  ///
  /// In en, this message translates to:
  /// **'Debt saved.'**
  String get fdebtToastSaved;

  /// No description provided for @fdebtToastSettled.
  ///
  /// In en, this message translates to:
  /// **'Marked settled.'**
  String get fdebtToastSettled;

  /// No description provided for @fdebtToastVoided.
  ///
  /// In en, this message translates to:
  /// **'Payment deleted. It is kept in history.'**
  String get fdebtToastVoided;

  /// No description provided for @fdebtTotalNet.
  ///
  /// In en, this message translates to:
  /// **'Net position'**
  String get fdebtTotalNet;

  /// No description provided for @fdebtTotalOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get fdebtTotalOwedToYou;

  /// No description provided for @fdebtTotalYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get fdebtTotalYouOwe;

  /// No description provided for @fdebtTotalsSpoken.
  ///
  /// In en, this message translates to:
  /// **'Owed to you {owed}. You owe {owe}. Net {net}.'**
  String fdebtTotalsSpoken(String owed, String owe, String net);

  /// No description provided for @fdebtUndoVoidReason.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get fdebtUndoVoidReason;

  /// No description provided for @fdebtVoidBody.
  ///
  /// In en, this message translates to:
  /// **'{amount}.\n\nDeleting voids the payment: it stops counting, what is left is worked out again from the other payments, and it stays in history where you can restore it.'**
  String fdebtVoidBody(String amount);

  /// No description provided for @fdebtVoidConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get fdebtVoidConfirm;

  /// No description provided for @fdebtVoidReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get fdebtVoidReason;

  /// No description provided for @fdebtVoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this payment?'**
  String get fdebtVoidTitle;

  /// No description provided for @frcptAdd.
  ///
  /// In en, this message translates to:
  /// **'Add receipt'**
  String get frcptAdd;

  /// No description provided for @frcptAddPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo or PDF'**
  String get frcptAddPickTitle;

  /// No description provided for @frcptAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get frcptAllCategories;

  /// No description provided for @frcptCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get frcptCancel;

  /// No description provided for @frcptChooseError.
  ///
  /// In en, this message translates to:
  /// **'The transactions could not be read.'**
  String get frcptChooseError;

  /// No description provided for @frcptChooseNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No transaction matches that search.'**
  String get frcptChooseNoMatch;

  /// No description provided for @frcptChooseNone.
  ///
  /// In en, this message translates to:
  /// **'There are no transactions to attach a receipt to yet.'**
  String get frcptChooseNone;

  /// No description provided for @frcptChooseOption.
  ///
  /// In en, this message translates to:
  /// **'{title}, {date}, {amount}'**
  String frcptChooseOption(String title, String date, String amount);

  /// No description provided for @frcptChooseSearch.
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get frcptChooseSearch;

  /// No description provided for @frcptChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Attach to which transaction?'**
  String get frcptChooseTitle;

  /// No description provided for @frcptDamaged.
  ///
  /// In en, this message translates to:
  /// **'File damaged'**
  String get frcptDamaged;

  /// No description provided for @frcptDamagedHelp.
  ///
  /// In en, this message translates to:
  /// **'The stored file is not the one that was added.'**
  String get frcptDamagedHelp;

  /// No description provided for @frcptEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Photos and PDFs you attach to a transaction are kept here, on this device. Add one, or attach one while you record a transaction.'**
  String get frcptEmptyBody;

  /// No description provided for @frcptEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No receipts stored'**
  String get frcptEmptyTitle;

  /// No description provided for @frcptExport.
  ///
  /// In en, this message translates to:
  /// **'Export all receipts'**
  String get frcptExport;

  /// The name of the exported archive, for example "receipts-2026-11-08.zip".
  ///
  /// In en, this message translates to:
  /// **'receipts-{date}.zip'**
  String frcptExportFileName(DateTime date);

  /// No description provided for @frcptExportNone.
  ///
  /// In en, this message translates to:
  /// **'There are no receipt files to export.'**
  String get frcptExportNone;

  /// No description provided for @frcptExportTooBig.
  ///
  /// In en, this message translates to:
  /// **'The receipts are too large to export in one file. Remove some, or export a smaller set.'**
  String get frcptExportTooBig;

  /// No description provided for @frcptExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting...'**
  String get frcptExporting;

  /// No description provided for @frcptExportingReason.
  ///
  /// In en, this message translates to:
  /// **'An export is already being prepared.'**
  String get frcptExportingReason;

  /// No description provided for @frcptFileLine.
  ///
  /// In en, this message translates to:
  /// **'File: {size}'**
  String frcptFileLine(String size);

  /// No description provided for @frcptFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get frcptFilterCategory;

  /// No description provided for @frcptFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get frcptFilterClear;

  /// No description provided for @frcptFilterFrom.
  ///
  /// In en, this message translates to:
  /// **'From date'**
  String get frcptFilterFrom;

  /// No description provided for @frcptFilterTo.
  ///
  /// In en, this message translates to:
  /// **'To date'**
  String get frcptFilterTo;

  /// No description provided for @frcptLoadError.
  ///
  /// In en, this message translates to:
  /// **'The receipts could not be read.'**
  String get frcptLoadError;

  /// No description provided for @frcptLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipts could not be loaded'**
  String get frcptLoadErrorTitle;

  /// No description provided for @frcptMenuOpen.
  ///
  /// In en, this message translates to:
  /// **'View full size'**
  String get frcptMenuOpen;

  /// No description provided for @frcptMissing.
  ///
  /// In en, this message translates to:
  /// **'File missing'**
  String get frcptMissing;

  /// No description provided for @frcptMissingHelp.
  ///
  /// In en, this message translates to:
  /// **'The receipt is recorded but its file is not on this device.'**
  String get frcptMissingHelp;

  /// No description provided for @frcptNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'No receipt matches the search and filters.'**
  String get frcptNoMatchBody;

  /// No description provided for @frcptNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching receipts'**
  String get frcptNoMatchTitle;

  /// No description provided for @frcptNoPreview.
  ///
  /// In en, this message translates to:
  /// **'No preview'**
  String get frcptNoPreview;

  /// No description provided for @frcptOpen.
  ///
  /// In en, this message translates to:
  /// **'Open full size: {receipt}'**
  String frcptOpen(String receipt);

  /// No description provided for @frcptPanelResize.
  ///
  /// In en, this message translates to:
  /// **'Widen panel'**
  String get frcptPanelResize;

  /// No description provided for @frcptPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get frcptPdf;

  /// No description provided for @frcptRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get frcptRemove;

  /// No description provided for @frcptRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'The receipt is removed from {transaction}. The transaction is not changed.'**
  String frcptRemoveBody(String transaction);

  /// No description provided for @frcptRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove receipt'**
  String get frcptRemoveConfirm;

  /// No description provided for @frcptRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this receipt?'**
  String get frcptRemoveTitle;

  /// No description provided for @frcptRepair.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get frcptRepair;

  /// No description provided for @frcptRepairFailed.
  ///
  /// In en, this message translates to:
  /// **'The file was added, but it still does not match.'**
  String get frcptRepairFailed;

  /// No description provided for @frcptRepairPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the original receipt file'**
  String get frcptRepairPickTitle;

  /// No description provided for @frcptRepairWrongFile.
  ///
  /// In en, this message translates to:
  /// **'That is not the same file. Choose the original photo or PDF.'**
  String get frcptRepairWrongFile;

  /// No description provided for @frcptSaveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a copy'**
  String get frcptSaveCopy;

  /// No description provided for @frcptSearch.
  ///
  /// In en, this message translates to:
  /// **'Search receipts'**
  String get frcptSearch;

  /// No description provided for @frcptSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get frcptSearchClear;

  /// No description provided for @frcptSizeBytes.
  ///
  /// In en, this message translates to:
  /// **'{value} bytes'**
  String frcptSizeBytes(String value);

  /// No description provided for @frcptSizeGb.
  ///
  /// In en, this message translates to:
  /// **'{value} GB'**
  String frcptSizeGb(String value);

  /// No description provided for @frcptSizeKb.
  ///
  /// In en, this message translates to:
  /// **'{value} KB'**
  String frcptSizeKb(String value);

  /// No description provided for @frcptSizeMb.
  ///
  /// In en, this message translates to:
  /// **'{value} MB'**
  String frcptSizeMb(String value);

  /// No description provided for @frcptStorage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No receipt files} one{1 receipt file} other{{count} receipt files}} using {size}'**
  String frcptStorage(int count, String size);

  /// No description provided for @frcptStorageError.
  ///
  /// In en, this message translates to:
  /// **'The storage used could not be read.'**
  String get frcptStorageError;

  /// No description provided for @frcptTileActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for {title}'**
  String frcptTileActions(String title);

  /// No description provided for @frcptTileError.
  ///
  /// In en, this message translates to:
  /// **'Could not be read'**
  String get frcptTileError;

  /// No description provided for @frcptTileSpoken.
  ///
  /// In en, this message translates to:
  /// **'{title}, {date}, {amount}'**
  String frcptTileSpoken(String title, String date, String amount);

  /// No description provided for @frcptTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get frcptTitle;

  /// No description provided for @frcptToastAdded.
  ///
  /// In en, this message translates to:
  /// **'Receipt added.'**
  String get frcptToastAdded;

  /// No description provided for @frcptToastCopied.
  ///
  /// In en, this message translates to:
  /// **'Copy saved.'**
  String get frcptToastCopied;

  /// No description provided for @frcptToastExported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Exported 1 receipt.} other{Exported {count} receipts.}}'**
  String frcptToastExported(int count);

  /// No description provided for @frcptToastExportedSkipped.
  ///
  /// In en, this message translates to:
  /// **'Exported {count, plural, one{1 receipt} other{{count} receipts}}. {skipped, plural, one{1 could not be included because its file is missing or damaged.} other{{skipped} could not be included because their files are missing or damaged.}}'**
  String frcptToastExportedSkipped(int count, int skipped);

  /// No description provided for @frcptToastRemoved.
  ///
  /// In en, this message translates to:
  /// **'Receipt removed.'**
  String get frcptToastRemoved;

  /// No description provided for @frcptToastRepaired.
  ///
  /// In en, this message translates to:
  /// **'The file is back.'**
  String get frcptToastRepaired;

  /// No description provided for @frcptTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is larger than 10 MB. Choose a smaller photo or PDF.'**
  String get frcptTooLarge;

  /// No description provided for @frcptTransactionChanged.
  ///
  /// In en, this message translates to:
  /// **'That transaction was corrected or deleted. Choose its current version.'**
  String get frcptTransactionChanged;

  /// No description provided for @frcptViewerCounter.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total}, {date}'**
  String frcptViewerCounter(int index, int total, String date);

  /// No description provided for @frcptViewerImage.
  ///
  /// In en, this message translates to:
  /// **'Receipt for {title}'**
  String frcptViewerImage(String title);

  /// No description provided for @frcptViewerNext.
  ///
  /// In en, this message translates to:
  /// **'Next receipt'**
  String get frcptViewerNext;

  /// No description provided for @frcptViewerNoPreview.
  ///
  /// In en, this message translates to:
  /// **'This file cannot be shown here. Save a copy to open it in another app.'**
  String get frcptViewerNoPreview;

  /// No description provided for @frcptViewerPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous receipt'**
  String get frcptViewerPrevious;

  /// No description provided for @frcptViewerTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt: {title}'**
  String frcptViewerTitle(String title);

  /// No description provided for @frcptWrongType.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo (JPEG, PNG, WebP, HEIC) or a PDF.'**
  String get frcptWrongType;

  /// No description provided for @fdashAddTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get fdashAddTransaction;

  /// No description provided for @fdashAllAccounts.
  ///
  /// In en, this message translates to:
  /// **'All accounts'**
  String get fdashAllAccounts;

  /// No description provided for @fdashBarsSpoken.
  ///
  /// In en, this message translates to:
  /// **'Income {income}, spending {expense}'**
  String fdashBarsSpoken(String income, String expense);

  /// No description provided for @fdashBudgetsClear.
  ///
  /// In en, this message translates to:
  /// **'No budget needs attention.'**
  String get fdashBudgetsClear;

  /// No description provided for @fdashBudgetsMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{and 1 more} other{and {count} more}}'**
  String fdashBudgetsMore(int count);

  /// No description provided for @fdashBudgetsNone.
  ///
  /// In en, this message translates to:
  /// **'No budgets for this month. Set limits to see how you are doing.'**
  String get fdashBudgetsNone;

  /// No description provided for @fdashBudgetsOverall.
  ///
  /// In en, this message translates to:
  /// **'{state}: spent {spent} of {budgeted}'**
  String fdashBudgetsOverall(String state, String spent, String budgeted);

  /// No description provided for @fdashBudgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get fdashBudgetsTitle;

  /// No description provided for @fdashBudgetsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Budget status is unavailable.'**
  String get fdashBudgetsUnavailable;

  /// No description provided for @fdashChangeLess.
  ///
  /// In en, this message translates to:
  /// **'Spending is {percent} percent less than last month.'**
  String fdashChangeLess(int percent);

  /// No description provided for @fdashChangeMore.
  ///
  /// In en, this message translates to:
  /// **'Spending is {percent} percent more than last month.'**
  String fdashChangeMore(int percent);

  /// No description provided for @fdashChangeNone.
  ///
  /// In en, this message translates to:
  /// **'No spending last month to compare with.'**
  String get fdashChangeNone;

  /// No description provided for @fdashChangeSame.
  ///
  /// In en, this message translates to:
  /// **'Spending is the same as last month.'**
  String get fdashChangeSame;

  /// No description provided for @fdashCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get fdashCurrencyLabel;

  /// No description provided for @fdashDebtsNone.
  ///
  /// In en, this message translates to:
  /// **'No open debts in this currency.'**
  String get fdashDebtsNone;

  /// No description provided for @fdashDebtsOpen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 open debt} other{{count} open debts}}'**
  String fdashDebtsOpen(int count);

  /// No description provided for @fdashDebtsTitle.
  ///
  /// In en, this message translates to:
  /// **'Debts'**
  String get fdashDebtsTitle;

  /// No description provided for @fdashDebtsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Debts are unavailable.'**
  String get fdashDebtsUnavailable;

  /// No description provided for @fdashDismissAlert.
  ///
  /// In en, this message translates to:
  /// **'Dismiss the alert for {name}'**
  String fdashDismissAlert(String name);

  /// No description provided for @fdashDonutSpoken.
  ///
  /// In en, this message translates to:
  /// **'Spending by category: {list}.'**
  String fdashDonutSpoken(String list);

  /// No description provided for @fdashExpense.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get fdashExpense;

  /// No description provided for @fdashGoalAmounts.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {target}'**
  String fdashGoalAmounts(String saved, String target);

  /// No description provided for @fdashGoalBarSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name}: {percent} percent saved'**
  String fdashGoalBarSpoken(String name, int percent);

  /// No description provided for @fdashGoalLine.
  ///
  /// In en, this message translates to:
  /// **'{name}, {percent} percent'**
  String fdashGoalLine(String name, int percent);

  /// No description provided for @fdashGoalsNone.
  ///
  /// In en, this message translates to:
  /// **'No open savings goals.'**
  String get fdashGoalsNone;

  /// No description provided for @fdashGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get fdashGoalsTitle;

  /// No description provided for @fdashGoalsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Savings goals are unavailable.'**
  String get fdashGoalsUnavailable;

  /// No description provided for @fdashIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get fdashIncome;

  /// No description provided for @fdashMonthEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records in {month}.'**
  String fdashMonthEmpty(String month);

  /// No description provided for @fdashMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'{month} summary'**
  String fdashMonthTitle(String month);

  /// No description provided for @fdashMonthUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The totals for this month are unavailable.'**
  String get fdashMonthUnavailable;

  /// No description provided for @fdashMoreGoals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{and 1 more goal} other{and {count} more goals}}'**
  String fdashMoreGoals(int count);

  /// No description provided for @fdashNet.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get fdashNet;

  /// No description provided for @fdashOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get fdashOther;

  /// No description provided for @fdashOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get fdashOwedToYou;

  /// No description provided for @fdashPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String fdashPercent(int percent);

  /// No description provided for @fdashRate.
  ///
  /// In en, this message translates to:
  /// **'Savings rate: {percent} percent of income.'**
  String fdashRate(int percent);

  /// No description provided for @fdashRateNone.
  ///
  /// In en, this message translates to:
  /// **'No income this month, so there is no savings rate.'**
  String get fdashRateNone;

  /// No description provided for @fdashRecentNone.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get fdashRecentNone;

  /// No description provided for @fdashRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get fdashRecentTitle;

  /// No description provided for @fdashRecentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions are unavailable.'**
  String get fdashRecentUnavailable;

  /// No description provided for @fdashSliceSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name} {percent} percent'**
  String fdashSliceSpoken(String name, int percent);

  /// No description provided for @fdashSpendingNone.
  ///
  /// In en, this message translates to:
  /// **'No spending this month.'**
  String get fdashSpendingNone;

  /// No description provided for @fdashSpendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get fdashSpendingTitle;

  /// No description provided for @fdashSpendingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Spending by category is unavailable.'**
  String get fdashSpendingUnavailable;

  /// No description provided for @fdashUncategorised.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get fdashUncategorised;

  /// No description provided for @fdashUnknownCategory.
  ///
  /// In en, this message translates to:
  /// **'Unknown category'**
  String get fdashUnknownCategory;

  /// No description provided for @fdashViewBudgets.
  ///
  /// In en, this message translates to:
  /// **'View budgets'**
  String get fdashViewBudgets;

  /// No description provided for @fdashViewDebts.
  ///
  /// In en, this message translates to:
  /// **'View debts'**
  String get fdashViewDebts;

  /// No description provided for @fdashViewGoals.
  ///
  /// In en, this message translates to:
  /// **'View goals'**
  String get fdashViewGoals;

  /// No description provided for @fdashViewTransactions.
  ///
  /// In en, this message translates to:
  /// **'All transactions'**
  String get fdashViewTransactions;

  /// No description provided for @fdashYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get fdashYouOwe;

  /// No description provided for @shubSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get shubSearchLabel;

  /// No description provided for @shubSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get shubSearchHint;

  /// No description provided for @shubSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get shubSearchClear;

  /// No description provided for @shubNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No setting matches \"{query}\"'**
  String shubNoMatchTitle(String query);

  /// No description provided for @shubNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Try a shorter word, such as theme, backup or reminder.'**
  String get shubNoMatchBody;

  /// No description provided for @shubNoMatchClear.
  ///
  /// In en, this message translates to:
  /// **'Show all settings'**
  String get shubNoMatchClear;

  /// No description provided for @shubAppearanceRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme, accent and text size'**
  String get shubAppearanceRowTitle;

  /// No description provided for @shubKeywordsAppearance.
  ///
  /// In en, this message translates to:
  /// **'appearance theme dark light mode colour color accent text size font density display'**
  String get shubKeywordsAppearance;

  /// No description provided for @shubKeywordsNotifications.
  ///
  /// In en, this message translates to:
  /// **'notifications alerts reminders quiet hours permission'**
  String get shubKeywordsNotifications;

  /// No description provided for @shubKeywordsEnergy.
  ///
  /// In en, this message translates to:
  /// **'energy zones focus time of day planner'**
  String get shubKeywordsEnergy;

  /// No description provided for @shubKeywordsSync.
  ///
  /// In en, this message translates to:
  /// **'sync devices pair phone computer'**
  String get shubKeywordsSync;

  /// No description provided for @shubKeywordsData.
  ///
  /// In en, this message translates to:
  /// **'data backup restore import export file'**
  String get shubKeywordsData;

  /// No description provided for @appearTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearTitle;

  /// No description provided for @appearBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Settings'**
  String get appearBack;

  /// No description provided for @appearIntro.
  ///
  /// In en, this message translates to:
  /// **'These choices apply to this device only. A change shows at once.'**
  String get appearIntro;

  /// No description provided for @appearLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your appearance settings'**
  String get appearLoading;

  /// No description provided for @appearLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your saved appearance could not be read'**
  String get appearLoadFailedTitle;

  /// No description provided for @appearLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow is using the defaults for now. Your other data is not affected.'**
  String get appearLoadFailedBody;

  /// No description provided for @appearRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get appearRetry;

  /// No description provided for @appearThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get appearThemeTitle;

  /// No description provided for @appearThemeBody.
  ///
  /// In en, this message translates to:
  /// **'Light, dark, or follow this device.'**
  String get appearThemeBody;

  /// No description provided for @appearThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get appearThemeLabel;

  /// No description provided for @appearThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearThemeLight;

  /// No description provided for @appearThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearThemeDark;

  /// No description provided for @appearThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appearThemeSystem;

  /// No description provided for @appearDensityTitle.
  ///
  /// In en, this message translates to:
  /// **'Density'**
  String get appearDensityTitle;

  /// No description provided for @appearDensityBody.
  ///
  /// In en, this message translates to:
  /// **'How much room rows and controls take on a computer. Phones keep full-size touch targets, and a task list you set yourself keeps its own choice.'**
  String get appearDensityBody;

  /// No description provided for @appearDensityLabel.
  ///
  /// In en, this message translates to:
  /// **'Density'**
  String get appearDensityLabel;

  /// No description provided for @appearDensityComfortable.
  ///
  /// In en, this message translates to:
  /// **'Comfortable'**
  String get appearDensityComfortable;

  /// No description provided for @appearDensityCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get appearDensityCompact;

  /// No description provided for @appearTextTitle.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get appearTextTitle;

  /// No description provided for @appearTextBody.
  ///
  /// In en, this message translates to:
  /// **'A multiplier on the text size your device already uses.'**
  String get appearTextBody;

  /// No description provided for @appearTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get appearTextLabel;

  /// No description provided for @appearTextPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String appearTextPercent(int percent);

  /// No description provided for @appearAccentTitle.
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get appearAccentTitle;

  /// No description provided for @appearAccentBody.
  ///
  /// In en, this message translates to:
  /// **'Used for buttons, highlights and progress. A colour is adjusted when needed so text on it stays readable.'**
  String get appearAccentBody;

  /// No description provided for @appearAccentCopper.
  ///
  /// In en, this message translates to:
  /// **'Copper'**
  String get appearAccentCopper;

  /// No description provided for @appearAccentNavy.
  ///
  /// In en, this message translates to:
  /// **'Navy'**
  String get appearAccentNavy;

  /// No description provided for @appearAccentBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get appearAccentBlue;

  /// No description provided for @appearAccentGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get appearAccentGreen;

  /// No description provided for @appearAccentPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get appearAccentPurple;

  /// No description provided for @appearAccentSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get appearAccentSlate;

  /// No description provided for @appearAccentSelected.
  ///
  /// In en, this message translates to:
  /// **'{name}, selected'**
  String appearAccentSelected(String name);

  /// No description provided for @appearAccentCustomLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom colour (hex)'**
  String get appearAccentCustomLabel;

  /// No description provided for @appearAccentCustomHint.
  ///
  /// In en, this message translates to:
  /// **'#B8735A'**
  String get appearAccentCustomHint;

  /// No description provided for @appearAccentInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use six hex digits, such as #B8735A.'**
  String get appearAccentInvalid;

  /// No description provided for @appearAccentAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Adjusted to {hex} so text on it stays readable.'**
  String appearAccentAdjusted(String hex);

  /// No description provided for @appearPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get appearPreviewTitle;

  /// No description provided for @appearPreviewSemantic.
  ///
  /// In en, this message translates to:
  /// **'Preview of the current theme, text size and accent colour'**
  String get appearPreviewSemantic;

  /// No description provided for @appearPreviewHeading.
  ///
  /// In en, this message translates to:
  /// **'My tasks'**
  String get appearPreviewHeading;

  /// No description provided for @appearPreviewTask.
  ///
  /// In en, this message translates to:
  /// **'Plan the week'**
  String get appearPreviewTask;

  /// No description provided for @appearPreviewPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get appearPreviewPrimary;

  /// No description provided for @appearPreviewSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get appearPreviewSecondary;

  /// No description provided for @appearReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get appearReset;

  /// No description provided for @appearResetDone.
  ///
  /// In en, this message translates to:
  /// **'Appearance is back to the defaults.'**
  String get appearResetDone;

  /// No description provided for @appearSummary.
  ///
  /// In en, this message translates to:
  /// **'Theme: {theme}. Density: {density}. Text: {percent}%.'**
  String appearSummary(String theme, String density, int percent);

  /// No description provided for @kbdTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get kbdTitle;

  /// No description provided for @kbdRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get kbdRowTitle;

  /// No description provided for @kbdRowBody.
  ///
  /// In en, this message translates to:
  /// **'Every key combination, searchable.'**
  String get kbdRowBody;

  /// No description provided for @kbdKeywords.
  ///
  /// In en, this message translates to:
  /// **'keyboard shortcuts keys hotkeys keybindings'**
  String get kbdKeywords;

  /// No description provided for @kbdSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search shortcuts'**
  String get kbdSearchHint;

  /// No description provided for @kbdSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search shortcuts'**
  String get kbdSearchLabel;

  /// No description provided for @kbdSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get kbdSearchClear;

  /// No description provided for @kbdClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get kbdClose;

  /// No description provided for @kbdHardwareNote.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts need a keyboard connected to this device.'**
  String get kbdHardwareNote;

  /// No description provided for @kbdNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No shortcut matches \"{query}\"'**
  String kbdNoMatchTitle(String query);

  /// No description provided for @kbdNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Try a key name or an action, such as undo or search.'**
  String get kbdNoMatchBody;

  /// No description provided for @kbdGroupGlobal.
  ///
  /// In en, this message translates to:
  /// **'Everywhere'**
  String get kbdGroupGlobal;

  /// No description provided for @kbdGroupList.
  ///
  /// In en, this message translates to:
  /// **'Lists and details'**
  String get kbdGroupList;

  /// No description provided for @kbdGroupEditor.
  ///
  /// In en, this message translates to:
  /// **'Forms and editors'**
  String get kbdGroupEditor;

  /// No description provided for @kbdGroupTimer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get kbdGroupTimer;

  /// No description provided for @kbdKeyCtrl.
  ///
  /// In en, this message translates to:
  /// **'Ctrl'**
  String get kbdKeyCtrl;

  /// No description provided for @kbdKeyCmd.
  ///
  /// In en, this message translates to:
  /// **'Cmd'**
  String get kbdKeyCmd;

  /// No description provided for @kbdKeyShift.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get kbdKeyShift;

  /// No description provided for @kbdKeyAlt.
  ///
  /// In en, this message translates to:
  /// **'Alt'**
  String get kbdKeyAlt;

  /// No description provided for @kbdKeyEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get kbdKeyEnter;

  /// No description provided for @kbdKeyEsc.
  ///
  /// In en, this message translates to:
  /// **'Esc'**
  String get kbdKeyEsc;

  /// No description provided for @kbdKeyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get kbdKeyDelete;

  /// No description provided for @kbdKeyBackspace.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get kbdKeyBackspace;

  /// No description provided for @kbdKeyHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get kbdKeyHome;

  /// No description provided for @kbdKeyEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get kbdKeyEnd;

  /// No description provided for @kbdKeySpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get kbdKeySpace;

  /// No description provided for @kbdRowSemantic.
  ///
  /// In en, this message translates to:
  /// **'{action}: {keys}'**
  String kbdRowSemantic(String action, String keys);

  /// No description provided for @kbdDescPalette.
  ///
  /// In en, this message translates to:
  /// **'Open search and commands'**
  String get kbdDescPalette;

  /// No description provided for @kbdDescCapture.
  ///
  /// In en, this message translates to:
  /// **'Quick capture a task'**
  String get kbdDescCapture;

  /// No description provided for @kbdDescUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo the last action'**
  String get kbdDescUndo;

  /// No description provided for @kbdDescShortcutsHelp.
  ///
  /// In en, this message translates to:
  /// **'Show this list'**
  String get kbdDescShortcutsHelp;

  /// No description provided for @kbdDescEscape.
  ///
  /// In en, this message translates to:
  /// **'Close the open panel, dialog or editor, or clear the selection'**
  String get kbdDescEscape;

  /// No description provided for @kbdDescListNext.
  ///
  /// In en, this message translates to:
  /// **'Move to the next row'**
  String get kbdDescListNext;

  /// No description provided for @kbdDescListPrevious.
  ///
  /// In en, this message translates to:
  /// **'Move to the previous row'**
  String get kbdDescListPrevious;

  /// No description provided for @kbdDescListExtend.
  ///
  /// In en, this message translates to:
  /// **'Extend the selection while moving'**
  String get kbdDescListExtend;

  /// No description provided for @kbdDescListFirst.
  ///
  /// In en, this message translates to:
  /// **'Jump to the first row'**
  String get kbdDescListFirst;

  /// No description provided for @kbdDescListLast.
  ///
  /// In en, this message translates to:
  /// **'Jump to the last row'**
  String get kbdDescListLast;

  /// No description provided for @kbdDescListToggle.
  ///
  /// In en, this message translates to:
  /// **'Select or deselect the row'**
  String get kbdDescListToggle;

  /// No description provided for @kbdDescListSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select every row'**
  String get kbdDescListSelectAll;

  /// No description provided for @kbdDescListReorder.
  ///
  /// In en, this message translates to:
  /// **'Move the row up or down'**
  String get kbdDescListReorder;

  /// No description provided for @kbdDescListDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the row or the selection'**
  String get kbdDescListDelete;

  /// No description provided for @kbdDescDetailEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit the open task'**
  String get kbdDescDetailEdit;

  /// No description provided for @kbdDescDetailComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete or reopen the open task'**
  String get kbdDescDetailComplete;

  /// No description provided for @kbdDescDetailResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the task panel, once its edge has focus'**
  String get kbdDescDetailResize;

  /// No description provided for @kbdDescReceiptStep.
  ///
  /// In en, this message translates to:
  /// **'Show the previous or next receipt'**
  String get kbdDescReceiptStep;

  /// No description provided for @kbdDescGanttBar.
  ///
  /// In en, this message translates to:
  /// **'On a timeline bar: Alt and Left or Right move its first day, Shift and Left or Right its last day (Left or Right alone moves the whole bar)'**
  String get kbdDescGanttBar;

  /// No description provided for @kbdDescWhiteboardUndo.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard: undo'**
  String get kbdDescWhiteboardUndo;

  /// No description provided for @kbdDescWhiteboardRedo.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard: redo'**
  String get kbdDescWhiteboardRedo;

  /// No description provided for @kbdDescWhiteboardDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard: duplicate the selection'**
  String get kbdDescWhiteboardDuplicate;

  /// No description provided for @kbdDescFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save the form'**
  String get kbdDescFormSave;

  /// No description provided for @kbdDescNoteLink.
  ///
  /// In en, this message translates to:
  /// **'Add a link in the note'**
  String get kbdDescNoteLink;

  /// No description provided for @kbdDescNoteSave.
  ///
  /// In en, this message translates to:
  /// **'Save a version of the note'**
  String get kbdDescNoteSave;

  /// No description provided for @kbdDescKeypadDigits.
  ///
  /// In en, this message translates to:
  /// **'Type digits on the amount keypad'**
  String get kbdDescKeypadDigits;

  /// No description provided for @kbdDescKeypadDecimal.
  ///
  /// In en, this message translates to:
  /// **'Type the decimal point'**
  String get kbdDescKeypadDecimal;

  /// No description provided for @kbdDescKeypadBackspace.
  ///
  /// In en, this message translates to:
  /// **'Remove the last digit'**
  String get kbdDescKeypadBackspace;

  /// No description provided for @kbdDescKeypadClear.
  ///
  /// In en, this message translates to:
  /// **'Clear the amount'**
  String get kbdDescKeypadClear;

  /// No description provided for @kbdDescPaletteMove.
  ///
  /// In en, this message translates to:
  /// **'Search: move through the results'**
  String get kbdDescPaletteMove;

  /// No description provided for @kbdDescPaletteFilter.
  ///
  /// In en, this message translates to:
  /// **'Search: switch the kind of result'**
  String get kbdDescPaletteFilter;

  /// No description provided for @kbdDescPaletteOpen.
  ///
  /// In en, this message translates to:
  /// **'Search: open the selected result'**
  String get kbdDescPaletteOpen;

  /// No description provided for @kbdDescPaletteComplete.
  ///
  /// In en, this message translates to:
  /// **'Search: complete the selected task'**
  String get kbdDescPaletteComplete;

  /// No description provided for @kbdDescInboxToday.
  ///
  /// In en, this message translates to:
  /// **'Inbox: due today'**
  String get kbdDescInboxToday;

  /// No description provided for @kbdDescInboxTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Inbox: due tomorrow'**
  String get kbdDescInboxTomorrow;

  /// No description provided for @kbdDescInboxDate.
  ///
  /// In en, this message translates to:
  /// **'Inbox: pick a due date'**
  String get kbdDescInboxDate;

  /// No description provided for @kbdDescInboxProject.
  ///
  /// In en, this message translates to:
  /// **'Inbox: pick a project'**
  String get kbdDescInboxProject;

  /// No description provided for @kbdDescInboxPriority.
  ///
  /// In en, this message translates to:
  /// **'Inbox: set the priority, from 1 (highest) to 5'**
  String get kbdDescInboxPriority;

  /// No description provided for @kbdDescInboxSomeday.
  ///
  /// In en, this message translates to:
  /// **'Inbox: move to Someday'**
  String get kbdDescInboxSomeday;

  /// No description provided for @kbdDescInboxComplete.
  ///
  /// In en, this message translates to:
  /// **'Inbox: complete'**
  String get kbdDescInboxComplete;

  /// No description provided for @kbdDescInboxOpen.
  ///
  /// In en, this message translates to:
  /// **'Inbox: open the task'**
  String get kbdDescInboxOpen;

  /// No description provided for @kbdDescInboxSort.
  ///
  /// In en, this message translates to:
  /// **'Inbox: open the sort panel for the row'**
  String get kbdDescInboxSort;

  /// No description provided for @kbdDescRitualStep.
  ///
  /// In en, this message translates to:
  /// **'Daily ritual: previous or next step'**
  String get kbdDescRitualStep;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// No description provided for @helpRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Help topics'**
  String get helpRowTitle;

  /// No description provided for @helpRowBody.
  ///
  /// In en, this message translates to:
  /// **'How each part of TaskFlow works.'**
  String get helpRowBody;

  /// No description provided for @helpKeywords.
  ///
  /// In en, this message translates to:
  /// **'help guide how to topics manual faq'**
  String get helpKeywords;

  /// No description provided for @helpBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Settings'**
  String get helpBack;

  /// No description provided for @helpBackToTopics.
  ///
  /// In en, this message translates to:
  /// **'All topics'**
  String get helpBackToTopics;

  /// No description provided for @helpSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search help'**
  String get helpSearchHint;

  /// No description provided for @helpSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search help'**
  String get helpSearchLabel;

  /// No description provided for @helpSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get helpSearchClear;

  /// No description provided for @helpNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No help topic matches \"{query}\"'**
  String helpNoMatchTitle(String query);

  /// No description provided for @helpNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Try one word, such as backup, reminder or habit.'**
  String get helpNoMatchBody;

  /// No description provided for @helpNoMatchClear.
  ///
  /// In en, this message translates to:
  /// **'Show all topics'**
  String get helpNoMatchClear;

  /// No description provided for @helpListLabel.
  ///
  /// In en, this message translates to:
  /// **'Help topics'**
  String get helpListLabel;

  /// No description provided for @helpOpenScreen.
  ///
  /// In en, this message translates to:
  /// **'Open {screen}'**
  String helpOpenScreen(String screen);

  /// No description provided for @helpVersionLine.
  ///
  /// In en, this message translates to:
  /// **'Version {version}, build {build}'**
  String helpVersionLine(String version, String build);

  /// No description provided for @helpVersionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Version information is not available.'**
  String get helpVersionUnavailable;

  /// No description provided for @helpShortcutsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get helpShortcutsTitle;

  /// No description provided for @helpShortcutsBody.
  ///
  /// In en, this message translates to:
  /// **'Every key combination the app understands, grouped by where it works.'**
  String get helpShortcutsBody;

  /// No description provided for @helpShortcutsOpen.
  ///
  /// In en, this message translates to:
  /// **'Show the shortcuts'**
  String get helpShortcutsOpen;

  /// No description provided for @helpGroupStart.
  ///
  /// In en, this message translates to:
  /// **'Getting started'**
  String get helpGroupStart;

  /// No description provided for @helpGroupTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks and planning'**
  String get helpGroupTasks;

  /// No description provided for @helpGroupLife.
  ///
  /// In en, this message translates to:
  /// **'Habits, goals and wellbeing'**
  String get helpGroupLife;

  /// No description provided for @helpGroupNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get helpGroupNotes;

  /// No description provided for @helpGroupMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get helpGroupMoney;

  /// No description provided for @helpGroupData.
  ///
  /// In en, this message translates to:
  /// **'Your data and settings'**
  String get helpGroupData;

  /// No description provided for @helpTopicLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Where your data lives'**
  String get helpTopicLocalTitle;

  /// No description provided for @helpTopicLocalBody.
  ///
  /// In en, this message translates to:
  /// **'Everything you enter is stored in a database on this device. TaskFlow works without an internet connection, and nothing is sent anywhere unless you turn on sync yourself. Back it up from Settings so a lost device does not mean lost work.'**
  String get helpTopicLocalBody;

  /// No description provided for @helpTopicTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get helpTopicTodayTitle;

  /// No description provided for @helpTopicTodayBody.
  ///
  /// In en, this message translates to:
  /// **'Today gathers what is due now, what is overdue and what you planned for the day. Complete a task from the checkbox, open it to see its details, and let the list shrink as the day goes.'**
  String get helpTopicTodayBody;

  /// No description provided for @helpTopicCaptureTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick capture'**
  String get helpTopicCaptureTitle;

  /// No description provided for @helpTopicCaptureBody.
  ///
  /// In en, this message translates to:
  /// **'Press Ctrl+N, or use the New button, to add a task in a few seconds. Type the title and, if you like, words such as a date or a priority; the chips under the field show what was understood. New tasks without a project land in the Inbox.'**
  String get helpTopicCaptureBody;

  /// No description provided for @helpTopicSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search and commands'**
  String get helpTopicSearchTitle;

  /// No description provided for @helpTopicSearchBody.
  ///
  /// In en, this message translates to:
  /// **'Press Ctrl+K to search tasks, notes and projects and to run commands such as switching the theme or opening a screen. On a phone, use the search button in the bar at the bottom.'**
  String get helpTopicSearchBody;

  /// No description provided for @helpTopicTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks: list, board and table'**
  String get helpTopicTasksTitle;

  /// No description provided for @helpTopicTasksBody.
  ///
  /// In en, this message translates to:
  /// **'Tasks can be shown as a list, a board with columns by status, or a table you can edit in place. Filters, sorting and grouping are remembered for next time. Select several rows to change them together, and use Undo if you change your mind.'**
  String get helpTopicTasksBody;

  /// No description provided for @helpTopicProjectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects, areas and tags'**
  String get helpTopicProjectsTitle;

  /// No description provided for @helpTopicProjectsBody.
  ///
  /// In en, this message translates to:
  /// **'Projects group tasks that belong to one outcome; areas group projects by part of your life; tags cut across both. Open a project to see its tasks and progress, and manage tags from the Tags page.'**
  String get helpTopicProjectsBody;

  /// No description provided for @helpTopicRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeating tasks and reminders'**
  String get helpTopicRepeatTitle;

  /// No description provided for @helpTopicRepeatBody.
  ///
  /// In en, this message translates to:
  /// **'Give a task a repeat rule and each occurrence appears when it is due; stopping the rule keeps the task you already have. Reminders fire at the time you set, with quiet hours and a default offset in the notification settings.'**
  String get helpTopicRepeatBody;

  /// No description provided for @helpTopicCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar and daily plan'**
  String get helpTopicCalendarTitle;

  /// No description provided for @helpTopicCalendarBody.
  ///
  /// In en, this message translates to:
  /// **'The calendar shows your tasks by week or month. The daily plan lays a day out in time blocks, and energy zones tell the planner when you do your best focused work.'**
  String get helpTopicCalendarBody;

  /// No description provided for @helpTopicFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus timer'**
  String get helpTopicFocusTitle;

  /// No description provided for @helpTopicFocusBody.
  ///
  /// In en, this message translates to:
  /// **'Start a focus session on a task, work through the phase, and take the break. Sessions are saved to the focus history, and a small timer stays visible while you move around the app.'**
  String get helpTopicFocusBody;

  /// No description provided for @helpTopicHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habits and routine'**
  String get helpTopicHabitsTitle;

  /// No description provided for @helpTopicHabitsBody.
  ///
  /// In en, this message translates to:
  /// **'Track habits with streaks and challenges, and walk through a daily routine in order. Check a habit off each day it is done; a skipped day is recorded as a skip, not as a failure.'**
  String get helpTopicHabitsBody;

  /// No description provided for @helpTopicWellnessTitle.
  ///
  /// In en, this message translates to:
  /// **'Wellness'**
  String get helpTopicWellnessTitle;

  /// No description provided for @helpTopicWellnessBody.
  ///
  /// In en, this message translates to:
  /// **'Log your mood, sleep, gratitude, water and steps, and read the weekly report that puts them side by side. Entries stay on your device like everything else.'**
  String get helpTopicWellnessBody;

  /// No description provided for @helpTopicGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Goals and milestones'**
  String get helpTopicGoalsTitle;

  /// No description provided for @helpTopicGoalsBody.
  ///
  /// In en, this message translates to:
  /// **'Goals hold key results you can measure; milestones mark the dates that matter on the way. The weekly review helps you look back at the week and choose what comes next.'**
  String get helpTopicGoalsBody;

  /// No description provided for @helpTopicNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes and reading list'**
  String get helpTopicNotesTitle;

  /// No description provided for @helpTopicNotesBody.
  ///
  /// In en, this message translates to:
  /// **'Notes can link to tasks and to each other, and keep earlier versions you can restore. The reading list keeps articles and books you want to get to.'**
  String get helpTopicNotesBody;

  /// No description provided for @helpTopicFinanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get helpTopicFinanceTitle;

  /// No description provided for @helpTopicFinanceBody.
  ///
  /// In en, this message translates to:
  /// **'Record accounts, transactions and transfers, set budgets, save toward goals and track debts. A recorded amount is never edited silently: you correct it, reverse it or void it, and the history shows what happened.'**
  String get helpTopicFinanceBody;

  /// No description provided for @helpTopicBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups and moving your data'**
  String get helpTopicBackupTitle;

  /// No description provided for @helpTopicBackupBody.
  ///
  /// In en, this message translates to:
  /// **'Back up now, turn on automatic backups, export a copy to a place you choose, and restore from a backup after checking what it contains. Restoring makes a safety copy of your current data first.'**
  String get helpTopicBackupBody;

  /// No description provided for @helpTopicSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Syncing devices'**
  String get helpTopicSyncTitle;

  /// No description provided for @helpTopicSyncBody.
  ///
  /// In en, this message translates to:
  /// **'Pair this device with another one to keep the same data on both. Pairing and the state of each device are on the Sync page.'**
  String get helpTopicSyncBody;

  /// No description provided for @helpTopicAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get helpTopicAppearanceTitle;

  /// No description provided for @helpTopicAppearanceBody.
  ///
  /// In en, this message translates to:
  /// **'Choose light, dark or the device setting, comfortable or compact spacing, the text size and an accent colour. These choices apply to this device only.'**
  String get helpTopicAppearanceBody;

  /// No description provided for @dbhTitle.
  ///
  /// In en, this message translates to:
  /// **'Database health'**
  String get dbhTitle;

  /// No description provided for @dbhBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Settings'**
  String get dbhBack;

  /// No description provided for @dbhRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Database health'**
  String get dbhRowTitle;

  /// No description provided for @dbhRowBody.
  ///
  /// In en, this message translates to:
  /// **'Size, contents and a check for damage'**
  String get dbhRowBody;

  /// No description provided for @dbhKeywords.
  ///
  /// In en, this message translates to:
  /// **'database health integrity check damage vacuum compact size storage rows diagnostics'**
  String get dbhKeywords;

  /// No description provided for @dbhIntro.
  ///
  /// In en, this message translates to:
  /// **'A look at the file that holds your data. Nothing on this page changes your tasks, notes or amounts.'**
  String get dbhIntro;

  /// No description provided for @dbhHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Database health'**
  String get dbhHelpTitle;

  /// No description provided for @dbhHelpBody.
  ///
  /// In en, this message translates to:
  /// **'Database health shows how much is stored, checks the file for damage and, when it is safe, compacts it. Back up first if the check reports a problem.'**
  String get dbhHelpBody;

  /// No description provided for @dbhRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get dbhRetry;

  /// No description provided for @dbhOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'This database'**
  String get dbhOverviewTitle;

  /// No description provided for @dbhSchemaLine.
  ///
  /// In en, this message translates to:
  /// **'Database version {version}'**
  String dbhSchemaLine(int version);

  /// No description provided for @dbhSizeLine.
  ///
  /// In en, this message translates to:
  /// **'File size: {size}'**
  String dbhSizeLine(String size);

  /// No description provided for @dbhSizeUnknown.
  ///
  /// In en, this message translates to:
  /// **'File size: unknown'**
  String get dbhSizeUnknown;

  /// No description provided for @dbhOverviewFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The database details could not be read'**
  String get dbhOverviewFailedTitle;

  /// No description provided for @dbhOverviewFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Try again. If this keeps happening, back up your data from Data and backup.'**
  String get dbhOverviewFailedBody;

  /// No description provided for @dbhContentsTitle.
  ///
  /// In en, this message translates to:
  /// **'What is stored'**
  String get dbhContentsTitle;

  /// No description provided for @dbhContentsLoading.
  ///
  /// In en, this message translates to:
  /// **'Counting what is stored'**
  String get dbhContentsLoading;

  /// No description provided for @dbhContentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is stored yet.'**
  String get dbhContentsEmpty;

  /// No description provided for @dbhContentsRow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 item} other{{count} items}}'**
  String dbhContentsRow(int count);

  /// No description provided for @dbhContentsDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 deleted item kept for sync} other{{count} deleted items kept for sync}}'**
  String dbhContentsDeleted(int count);

  /// No description provided for @dbhContentsFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'What is stored could not be counted'**
  String get dbhContentsFailedTitle;

  /// No description provided for @dbhContentsFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Try again. The rest of this page still works.'**
  String get dbhContentsFailedBody;

  /// No description provided for @dbhGroupTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get dbhGroupTasks;

  /// No description provided for @dbhGroupOrganise.
  ///
  /// In en, this message translates to:
  /// **'Projects, areas and goals'**
  String get dbhGroupOrganise;

  /// No description provided for @dbhGroupTime.
  ///
  /// In en, this message translates to:
  /// **'Focus and planning'**
  String get dbhGroupTime;

  /// No description provided for @dbhGroupHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits and routine'**
  String get dbhGroupHabits;

  /// No description provided for @dbhGroupWellness.
  ///
  /// In en, this message translates to:
  /// **'Wellness'**
  String get dbhGroupWellness;

  /// No description provided for @dbhGroupNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes and reading'**
  String get dbhGroupNotes;

  /// No description provided for @dbhGroupMoney.
  ///
  /// In en, this message translates to:
  /// **'Money and receipts'**
  String get dbhGroupMoney;

  /// No description provided for @dbhGroupSystem.
  ///
  /// In en, this message translates to:
  /// **'Settings and sync records'**
  String get dbhGroupSystem;

  /// No description provided for @dbhGroupOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get dbhGroupOther;

  /// No description provided for @dbhBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get dbhBackupTitle;

  /// No description provided for @dbhBackupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get dbhBackupNow;

  /// No description provided for @dbhBackupBusy.
  ///
  /// In en, this message translates to:
  /// **'Backing up'**
  String get dbhBackupBusy;

  /// No description provided for @dbhBackupDone.
  ///
  /// In en, this message translates to:
  /// **'The backup was made.'**
  String get dbhBackupDone;

  /// No description provided for @dbhBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be made. Check that there is free space, then try again.'**
  String get dbhBackupFailed;

  /// No description provided for @dbhBackupStatusFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The last backup could not be looked up'**
  String get dbhBackupStatusFailedTitle;

  /// No description provided for @dbhCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Check for damage'**
  String get dbhCheckTitle;

  /// No description provided for @dbhCheckBody.
  ///
  /// In en, this message translates to:
  /// **'Looks through the whole file for damage, and for items that point at something that no longer exists. It can take a while on a large database.'**
  String get dbhCheckBody;

  /// No description provided for @dbhCheckRun.
  ///
  /// In en, this message translates to:
  /// **'Run the check'**
  String get dbhCheckRun;

  /// No description provided for @dbhCheckRunAgain.
  ///
  /// In en, this message translates to:
  /// **'Run the check again'**
  String get dbhCheckRunAgain;

  /// No description provided for @dbhCheckRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking, step {done} of {total}'**
  String dbhCheckRunning(int done, int total);

  /// No description provided for @dbhCheckBusyLabel.
  ///
  /// In en, this message translates to:
  /// **'Checking the database'**
  String get dbhCheckBusyLabel;

  /// No description provided for @dbhCheckHealthy.
  ///
  /// In en, this message translates to:
  /// **'No problems were found.'**
  String get dbhCheckHealthy;

  /// No description provided for @dbhCheckStructure.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The file has 1 problem.} other{The file has {count} problems.}} Back up your data now, then restart TaskFlow. If the problem stays, restore from a backup.'**
  String dbhCheckStructure(int count);

  /// No description provided for @dbhCheckLinks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 item points at something that no longer exists.} other{{count} items point at something that no longer exists.}}'**
  String dbhCheckLinks(int count);

  /// No description provided for @dbhCheckLinksIn.
  ///
  /// In en, this message translates to:
  /// **'Affected: {groups}'**
  String dbhCheckLinksIn(String groups);

  /// No description provided for @dbhCheckLinksAdvice.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow keeps working, but these items may not show up. Back up your data now.'**
  String get dbhCheckLinksAdvice;

  /// No description provided for @dbhCheckFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The check could not finish'**
  String get dbhCheckFailedTitle;

  /// No description provided for @dbhCheckFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Try again. If it keeps failing the file may be damaged, so back up your data.'**
  String get dbhCheckFailedBody;

  /// No description provided for @dbhCompactTitle.
  ///
  /// In en, this message translates to:
  /// **'Compact the file'**
  String get dbhCompactTitle;

  /// No description provided for @dbhCompactBody.
  ///
  /// In en, this message translates to:
  /// **'Gives back the space left by deleted items. Your data is not changed. It is offered only after a check that found no problems.'**
  String get dbhCompactBody;

  /// No description provided for @dbhCompactRun.
  ///
  /// In en, this message translates to:
  /// **'Compact now'**
  String get dbhCompactRun;

  /// No description provided for @dbhCompactNeedsCheck.
  ///
  /// In en, this message translates to:
  /// **'Run the check first.'**
  String get dbhCompactNeedsCheck;

  /// No description provided for @dbhCompactProblems.
  ///
  /// In en, this message translates to:
  /// **'Not offered while the check reports problems.'**
  String get dbhCompactProblems;

  /// No description provided for @dbhCompactBusy.
  ///
  /// In en, this message translates to:
  /// **'A backup, import or restore is running.'**
  String get dbhCompactBusy;

  /// No description provided for @dbhCompactConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Compact the database?'**
  String get dbhCompactConfirmTitle;

  /// No description provided for @dbhCompactConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This rewrites the database file and needs about as much free space as the file itself. Keep TaskFlow open until it finishes.'**
  String get dbhCompactConfirmBody;

  /// No description provided for @dbhCompactConfirm.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get dbhCompactConfirm;

  /// No description provided for @dbhCompactCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dbhCompactCancel;

  /// No description provided for @dbhCompactRunning.
  ///
  /// In en, this message translates to:
  /// **'Compacting the database'**
  String get dbhCompactRunning;

  /// No description provided for @dbhCompactDone.
  ///
  /// In en, this message translates to:
  /// **'The database was compacted.'**
  String get dbhCompactDone;

  /// No description provided for @dbhCompactFailed.
  ///
  /// In en, this message translates to:
  /// **'The database could not be compacted. Nothing was changed.'**
  String get dbhCompactFailed;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About TaskFlow'**
  String get aboutTitle;

  /// No description provided for @aboutBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Settings'**
  String get aboutBack;

  /// No description provided for @aboutRowTitle.
  ///
  /// In en, this message translates to:
  /// **'About TaskFlow'**
  String get aboutRowTitle;

  /// No description provided for @aboutRowBody.
  ///
  /// In en, this message translates to:
  /// **'Version, licences and diagnostics'**
  String get aboutRowBody;

  /// No description provided for @aboutKeywords.
  ///
  /// In en, this message translates to:
  /// **'about version build licences licenses credits diagnostics updates platform'**
  String get aboutKeywords;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutVersion;

  /// No description provided for @aboutBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get aboutBuild;

  /// No description provided for @aboutPlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get aboutPlatform;

  /// No description provided for @aboutSchema.
  ///
  /// In en, this message translates to:
  /// **'Database version'**
  String get aboutSchema;

  /// No description provided for @aboutUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get aboutUnavailable;

  /// No description provided for @aboutOsWindows.
  ///
  /// In en, this message translates to:
  /// **'Windows'**
  String get aboutOsWindows;

  /// No description provided for @aboutOsLinux.
  ///
  /// In en, this message translates to:
  /// **'Linux'**
  String get aboutOsLinux;

  /// No description provided for @aboutOsMac.
  ///
  /// In en, this message translates to:
  /// **'macOS'**
  String get aboutOsMac;

  /// No description provided for @aboutOsAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android'**
  String get aboutOsAndroid;

  /// No description provided for @aboutOsOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get aboutOsOther;

  /// No description provided for @aboutLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The version details could not be read'**
  String get aboutLoadFailedTitle;

  /// No description provided for @aboutLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Try again. The rest of this page still works.'**
  String get aboutLoadFailedBody;

  /// No description provided for @aboutRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get aboutRetry;

  /// No description provided for @aboutUpdatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get aboutUpdatesTitle;

  /// No description provided for @aboutUpdatesDesktop.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow for Windows is updated through its installer. Checking from inside the app is not available yet.'**
  String get aboutUpdatesDesktop;

  /// No description provided for @aboutUpdatesAndroid.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow for Android is updated through the file or store you installed it from. Checking from inside the app is not available yet.'**
  String get aboutUpdatesAndroid;

  /// No description provided for @aboutUpdatesCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get aboutUpdatesCheck;

  /// No description provided for @aboutUpdatesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Not available yet'**
  String get aboutUpdatesDisabled;

  /// No description provided for @aboutLicencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get aboutLicencesTitle;

  /// No description provided for @aboutLicencesBody.
  ///
  /// In en, this message translates to:
  /// **'The open-source software and fonts TaskFlow is built with.'**
  String get aboutLicencesBody;

  /// No description provided for @aboutLicencesOpen.
  ///
  /// In en, this message translates to:
  /// **'View licences'**
  String get aboutLicencesOpen;

  /// No description provided for @aboutCredits.
  ///
  /// In en, this message translates to:
  /// **'Fonts: Inter and Tinos, under the SIL Open Font License 1.1.'**
  String get aboutCredits;

  /// No description provided for @aboutDiagTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get aboutDiagTitle;

  /// No description provided for @aboutDiagBody.
  ///
  /// In en, this message translates to:
  /// **'Copies the version, platform and database details so you can share them when asking for help. It contains none of your tasks, notes or amounts.'**
  String get aboutDiagBody;

  /// No description provided for @aboutDiagCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy diagnostics'**
  String get aboutDiagCopy;

  /// No description provided for @aboutDiagCopied.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics copied.'**
  String get aboutDiagCopied;

  /// No description provided for @aboutDiagFailed.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics could not be copied.'**
  String get aboutDiagFailed;

  /// No description provided for @aboutDiagText.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow {version} (build {build})\nPlatform: {platform}\nDatabase version: {schema}\nDatabase size: {size}'**
  String aboutDiagText(String version, String build, String platform,
      String schema, String size);

  /// No description provided for @sysstMigratingTitle.
  ///
  /// In en, this message translates to:
  /// **'Preparing your data'**
  String get sysstMigratingTitle;

  /// No description provided for @sysstMigratingBody.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow is opening your database. After an update this can take a moment. Please keep the app open.'**
  String get sysstMigratingBody;

  /// No description provided for @sysstMigratingLabel.
  ///
  /// In en, this message translates to:
  /// **'Opening the database'**
  String get sysstMigratingLabel;

  /// No description provided for @sysstCorruptTitle.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow cannot read its database'**
  String get sysstCorruptTitle;

  /// No description provided for @sysstCorruptBody.
  ///
  /// In en, this message translates to:
  /// **'The database file looks damaged. Nothing has been deleted. You can restore your data from a backup, or start with an empty database and keep the damaged file aside.'**
  String get sysstCorruptBody;

  /// No description provided for @sysstBackupsFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No backups were found in the backup folder.} one{1 backup was found in the backup folder.} other{{count} backups were found in the backup folder.}}'**
  String sysstBackupsFound(int count);

  /// No description provided for @sysstBackupsUnknown.
  ///
  /// In en, this message translates to:
  /// **'The backup folder could not be read.'**
  String get sysstBackupsUnknown;

  /// No description provided for @sysstRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get sysstRestoreAction;

  /// No description provided for @sysstRestoreHint.
  ///
  /// In en, this message translates to:
  /// **'Sets the damaged file aside, then opens Data and backup so you can choose a backup.'**
  String get sysstRestoreHint;

  /// No description provided for @sysstFreshAction.
  ///
  /// In en, this message translates to:
  /// **'Start with an empty database'**
  String get sysstFreshAction;

  /// No description provided for @sysstFreshConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Start with an empty database?'**
  String get sysstFreshConfirmTitle;

  /// No description provided for @sysstFreshConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The damaged file is kept next to the new database, not deleted. Anything that is not in a backup stays in that file only.'**
  String get sysstFreshConfirmBody;

  /// No description provided for @sysstFreshConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start empty'**
  String get sysstFreshConfirm;

  /// No description provided for @sysstCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sysstCancel;

  /// No description provided for @sysstRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get sysstRetry;

  /// No description provided for @sysstRecovering.
  ///
  /// In en, this message translates to:
  /// **'Setting the damaged file aside'**
  String get sysstRecovering;

  /// No description provided for @sysstRecoverFailed.
  ///
  /// In en, this message translates to:
  /// **'The damaged file could not be moved. Close any other copy of TaskFlow and try again.'**
  String get sysstRecoverFailed;

  /// No description provided for @sysstFullTitle.
  ///
  /// In en, this message translates to:
  /// **'This device is out of storage space'**
  String get sysstFullTitle;

  /// No description provided for @sysstFullBody.
  ///
  /// In en, this message translates to:
  /// **'TaskFlow cannot open or save data until some space is free. Free some space, then try again.'**
  String get sysstFullBody;

  /// No description provided for @sysstFullBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes cannot be saved'**
  String get sysstFullBannerTitle;

  /// No description provided for @sysstFullBannerBody.
  ///
  /// In en, this message translates to:
  /// **'This device is out of storage space, so TaskFlow cannot save anything right now. Free some space, then check again.'**
  String get sysstFullBannerBody;

  /// No description provided for @sysstFullCheck.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get sysstFullCheck;

  /// No description provided for @sysstFullStill.
  ///
  /// In en, this message translates to:
  /// **'There is still no space to save. Free some space and check again.'**
  String get sysstFullStill;

  /// No description provided for @sysstFullOk.
  ///
  /// In en, this message translates to:
  /// **'Saving works again.'**
  String get sysstFullOk;

  /// No description provided for @sysstFullHealth.
  ///
  /// In en, this message translates to:
  /// **'Database health'**
  String get sysstFullHealth;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export your data'**
  String get exportTitle;

  /// No description provided for @exportIntro.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of your data as a file. Nothing leaves this device unless you choose where to save it.'**
  String get exportIntro;

  /// Date of the last export, for example Nov 8, 2026.
  ///
  /// In en, this message translates to:
  /// **'Last export: {date}'**
  String exportLast(DateTime date);

  /// No description provided for @exportRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Export your data'**
  String get exportRowTitle;

  /// No description provided for @exportRowBody.
  ///
  /// In en, this message translates to:
  /// **'Save a copy as JSON, a calendar file or spreadsheets'**
  String get exportRowBody;

  /// No description provided for @exportOverviewLoading.
  ///
  /// In en, this message translates to:
  /// **'Checking what you can export'**
  String get exportOverviewLoading;

  /// No description provided for @exportOverviewErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not check your data'**
  String get exportOverviewErrorTitle;

  /// No description provided for @exportOverviewErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. Try again.'**
  String get exportOverviewErrorBody;

  /// No description provided for @exportRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get exportRetry;

  /// No description provided for @exportEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export yet'**
  String get exportEmptyTitle;

  /// No description provided for @exportEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add some tasks, notes or records, then come back.'**
  String get exportEmptyBody;

  /// No description provided for @exportSectionEverything.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get exportSectionEverything;

  /// No description provided for @exportSectionCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get exportSectionCalendar;

  /// No description provided for @exportSectionSpreadsheets.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheets'**
  String get exportSectionSpreadsheets;

  /// No description provided for @exportJsonTitle.
  ///
  /// In en, this message translates to:
  /// **'All your data'**
  String get exportJsonTitle;

  /// No description provided for @exportJsonBody.
  ///
  /// In en, this message translates to:
  /// **'Every task, project, habit, note and money record in one file, as a copy you can keep. Deleted items are left out.'**
  String get exportJsonBody;

  /// No description provided for @exportJsonIncludeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Include deleted items'**
  String get exportJsonIncludeDeleted;

  /// No description provided for @exportButtonJson.
  ///
  /// In en, this message translates to:
  /// **'Export all data'**
  String get exportButtonJson;

  /// No description provided for @exportIcsTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get exportIcsTitle;

  /// No description provided for @exportIcsBody.
  ///
  /// In en, this message translates to:
  /// **'Scheduled tasks, time blocks and due dates as calendar events, for any calendar app. Times are written as local clock times, so they stay at the same hour wherever you open them.'**
  String get exportIcsBody;

  /// No description provided for @exportIcsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 event} other{{count} events}}'**
  String exportIcsCount(int count);

  /// No description provided for @exportIcsDueWord.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get exportIcsDueWord;

  /// No description provided for @exportButtonIcs.
  ///
  /// In en, this message translates to:
  /// **'Export schedule'**
  String get exportButtonIcs;

  /// No description provided for @exportCsvIntro.
  ///
  /// In en, this message translates to:
  /// **'One file per kind of record, to open in a spreadsheet. Text that begins with = + - or @ is saved with a leading apostrophe so a spreadsheet shows it as text and never runs it.'**
  String get exportCsvIntro;

  /// No description provided for @exportCsvBom.
  ///
  /// In en, this message translates to:
  /// **'Add a byte order mark (helps Excel show accents and other scripts)'**
  String get exportCsvBom;

  /// No description provided for @exportCsvTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get exportCsvTasks;

  /// No description provided for @exportCsvProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get exportCsvProjects;

  /// No description provided for @exportCsvHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get exportCsvHabits;

  /// No description provided for @exportCsvNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get exportCsvNotes;

  /// No description provided for @exportCsvTransactions.
  ///
  /// In en, this message translates to:
  /// **'Money records'**
  String get exportCsvTransactions;

  /// No description provided for @exportCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 item} other{{count} items}}'**
  String exportCount(int count);

  /// Button that exports one kind of record as a spreadsheet; name is for example Tasks.
  ///
  /// In en, this message translates to:
  /// **'Export {name}'**
  String exportButtonCsv(String name);

  /// No description provided for @exportBusyReason.
  ///
  /// In en, this message translates to:
  /// **'Another export or backup is running'**
  String get exportBusyReason;

  /// No description provided for @exportNothingReason.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to export'**
  String get exportNothingReason;

  /// Title of the progress block; name is for example Tasks.
  ///
  /// In en, this message translates to:
  /// **'Exporting: {name}'**
  String exportRunningTitle(String name);

  /// No description provided for @exportStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get exportStarting;

  /// No description provided for @exportProgressCaption.
  ///
  /// In en, this message translates to:
  /// **'Step {done} of {total}'**
  String exportProgressCaption(int done, int total);

  /// No description provided for @exportSavingCaption.
  ///
  /// In en, this message translates to:
  /// **'Choose where to save the file'**
  String get exportSavingCaption;

  /// No description provided for @exportCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel export'**
  String get exportCancel;

  /// No description provided for @exportSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {fileName} with {count, plural, one{1 item} other{{count} items}}.'**
  String exportSaved(String fileName, int count);

  /// No description provided for @exportCancelledNotice.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled. No file was written.'**
  String get exportCancelledNotice;

  /// No description provided for @exportNothingNotice.
  ///
  /// In en, this message translates to:
  /// **'There was nothing to export, so no file was written.'**
  String get exportNothingNotice;

  /// No description provided for @exportFailedNotice.
  ///
  /// In en, this message translates to:
  /// **'The export did not finish and no file was written. Try again.'**
  String get exportFailedNotice;

  /// No description provided for @onboardStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String onboardStepOf(int step, int total);

  /// No description provided for @onboardSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip setup'**
  String get onboardSkip;

  /// No description provided for @onboardSkipTitle.
  ///
  /// In en, this message translates to:
  /// **'Skip setup?'**
  String get onboardSkipTitle;

  /// No description provided for @onboardSkipBody.
  ///
  /// In en, this message translates to:
  /// **'Everything stays shown and nothing is added. You can change this any time in Settings, under Modules and setup.'**
  String get onboardSkipBody;

  /// No description provided for @onboardSkipConfirm.
  ///
  /// In en, this message translates to:
  /// **'Skip setup'**
  String get onboardSkipConfirm;

  /// No description provided for @onboardBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardBack;

  /// No description provided for @onboardNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardNext;

  /// No description provided for @onboardFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get onboardFinish;

  /// No description provided for @onboardWorking.
  ///
  /// In en, this message translates to:
  /// **'Setting up'**
  String get onboardWorking;

  /// No description provided for @onboardRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup instead'**
  String get onboardRestore;

  /// No description provided for @onboardWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to TaskFlow'**
  String get onboardWelcomeTitle;

  /// No description provided for @onboardWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Tasks, time, habits, notes and money in one place that stays on your devices. Two quick choices make it fit you; both can be changed later.'**
  String get onboardWelcomeBody;

  /// No description provided for @onboardFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'What will you use it for?'**
  String get onboardFocusTitle;

  /// No description provided for @onboardFocusWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get onboardFocusWork;

  /// No description provided for @onboardFocusWorkHint.
  ///
  /// In en, this message translates to:
  /// **'Projects, a calendar, focus sessions and analytics'**
  String get onboardFocusWorkHint;

  /// No description provided for @onboardFocusPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get onboardFocusPersonal;

  /// No description provided for @onboardFocusPersonalHint.
  ///
  /// In en, this message translates to:
  /// **'Habits, notes, money and a calendar'**
  String get onboardFocusPersonalHint;

  /// No description provided for @onboardFocusStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get onboardFocusStudy;

  /// No description provided for @onboardFocusStudyHint.
  ///
  /// In en, this message translates to:
  /// **'A calendar, habits, focus sessions and notes'**
  String get onboardFocusStudyHint;

  /// No description provided for @onboardModulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose what to show'**
  String get onboardModulesTitle;

  /// No description provided for @onboardModulesBody.
  ///
  /// In en, this message translates to:
  /// **'Show only the parts of TaskFlow you want in the menu. Hiding a part never deletes anything.'**
  String get onboardModulesBody;

  /// No description provided for @onboardModulesAlways.
  ///
  /// In en, this message translates to:
  /// **'Today, Tasks and Settings are always shown.'**
  String get onboardModulesAlways;

  /// No description provided for @onboardModuleInbox.
  ///
  /// In en, this message translates to:
  /// **'Quick capture and tasks waiting to be sorted'**
  String get onboardModuleInbox;

  /// No description provided for @onboardModuleCalendar.
  ///
  /// In en, this message translates to:
  /// **'Week and month views, the daily plan and energy zones'**
  String get onboardModuleCalendar;

  /// No description provided for @onboardModuleProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects, areas, tags and milestones'**
  String get onboardModuleProjects;

  /// No description provided for @onboardModuleHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits, daily routine, goals and wellness'**
  String get onboardModuleHabits;

  /// No description provided for @onboardModuleFocus.
  ///
  /// In en, this message translates to:
  /// **'Timer, focus sessions and history'**
  String get onboardModuleFocus;

  /// No description provided for @onboardModuleNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes, folders, templates and the reading list'**
  String get onboardModuleNotes;

  /// No description provided for @onboardModuleFinance.
  ///
  /// In en, this message translates to:
  /// **'Accounts, transactions, budgets, savings and debts'**
  String get onboardModuleFinance;

  /// No description provided for @onboardModuleAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Charts of your tasks, time and habits'**
  String get onboardModuleAnalytics;

  /// No description provided for @onboardModuleAutomations.
  ///
  /// In en, this message translates to:
  /// **'Rules that act when something happens'**
  String get onboardModuleAutomations;

  /// No description provided for @onboardReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'You are ready'**
  String get onboardReadyTitle;

  /// No description provided for @onboardReadySummary.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} modules are shown.'**
  String onboardReadySummary(int shown, int total);

  /// No description provided for @onboardReadyChangeLater.
  ///
  /// In en, this message translates to:
  /// **'Change this any time in Settings, under Modules and setup.'**
  String get onboardReadyChangeLater;

  /// No description provided for @onboardSampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Sample data'**
  String get onboardSampleTitle;

  /// No description provided for @onboardSampleBody.
  ///
  /// In en, this message translates to:
  /// **'Add a small sample project with a few tasks so you can look around. You can remove it with one button.'**
  String get onboardSampleBody;

  /// No description provided for @onboardSampleToggle.
  ///
  /// In en, this message translates to:
  /// **'Add sample data'**
  String get onboardSampleToggle;

  /// No description provided for @onboardSampleProject.
  ///
  /// In en, this message translates to:
  /// **'Sample: getting started'**
  String get onboardSampleProject;

  /// No description provided for @onboardSampleTask1.
  ///
  /// In en, this message translates to:
  /// **'Tick this task off to see how completing works'**
  String get onboardSampleTask1;

  /// No description provided for @onboardSampleTask2.
  ///
  /// In en, this message translates to:
  /// **'Add a task of your own with the New button'**
  String get onboardSampleTask2;

  /// No description provided for @onboardSampleTask3.
  ///
  /// In en, this message translates to:
  /// **'Open a task to see its details'**
  String get onboardSampleTask3;

  /// No description provided for @onboardSampleTask4.
  ///
  /// In en, this message translates to:
  /// **'This one is high priority'**
  String get onboardSampleTask4;

  /// No description provided for @onboardSampleTask5.
  ///
  /// In en, this message translates to:
  /// **'Remove the sample data when you are done looking'**
  String get onboardSampleTask5;

  /// No description provided for @onboardFailed.
  ///
  /// In en, this message translates to:
  /// **'Setup did not finish and nothing was changed. Try again.'**
  String get onboardFailed;

  /// No description provided for @onboardDemoBanner.
  ///
  /// In en, this message translates to:
  /// **'You are looking at sample data.'**
  String get onboardDemoBanner;

  /// No description provided for @onboardDemoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove sample data'**
  String get onboardDemoRemove;

  /// No description provided for @onboardDemoDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get onboardDemoDismiss;

  /// No description provided for @modulesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get modulesSectionTitle;

  /// No description provided for @modulesRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Modules and setup'**
  String get modulesRowTitle;

  /// No description provided for @modulesRowBody.
  ///
  /// In en, this message translates to:
  /// **'Show or hide parts of the app, remove sample data, run setup again'**
  String get modulesRowBody;

  /// No description provided for @modulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Modules and setup'**
  String get modulesTitle;

  /// No description provided for @modulesIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose which parts of TaskFlow appear in the menu.'**
  String get modulesIntro;

  /// No description provided for @modulesDataSafe.
  ///
  /// In en, this message translates to:
  /// **'Hiding a module never deletes its data. Show it again and everything is there.'**
  String get modulesDataSafe;

  /// No description provided for @modulesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your choice'**
  String get modulesLoading;

  /// No description provided for @modulesErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load your choice'**
  String get modulesErrorTitle;

  /// No description provided for @modulesErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Everything stays shown. Try again.'**
  String get modulesErrorBody;

  /// No description provided for @modulesRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get modulesRetry;

  /// No description provided for @modulesSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'That change could not be saved. Nothing was changed.'**
  String get modulesSaveFailed;

  /// No description provided for @modulesSampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Sample data'**
  String get modulesSampleTitle;

  /// No description provided for @modulesSampleBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 sample task is in your lists.} other{{count} sample tasks are in your lists.}}'**
  String modulesSampleBody(int count);

  /// No description provided for @modulesSampleRemoveButton.
  ///
  /// In en, this message translates to:
  /// **'Remove sample data'**
  String get modulesSampleRemoveButton;

  /// No description provided for @modulesSampleRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the sample data?'**
  String get modulesSampleRemoveTitle;

  /// No description provided for @modulesSampleRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Only the sample tasks are removed, and the sample project if it is empty. Anything you added stays.'**
  String get modulesSampleRemoveBody;

  /// No description provided for @modulesSampleRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get modulesSampleRemoveConfirm;

  /// No description provided for @modulesSampleRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No sample tasks were left to remove.} one{Removed 1 sample task.} other{Removed {count} sample tasks.}}'**
  String modulesSampleRemoved(int count);

  /// No description provided for @modulesSampleRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'The sample data could not be removed.'**
  String get modulesSampleRemoveFailed;

  /// No description provided for @modulesSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get modulesSetupTitle;

  /// No description provided for @modulesSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Go through the first-run choices again. Nothing is deleted.'**
  String get modulesSetupBody;

  /// No description provided for @modulesSetupButton.
  ///
  /// In en, this message translates to:
  /// **'Run setup again'**
  String get modulesSetupButton;

  /// No description provided for @rpgTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get rpgTitle;

  /// No description provided for @rpgTabsLabel.
  ///
  /// In en, this message translates to:
  /// **'Progress sections'**
  String get rpgTabsLabel;

  /// No description provided for @rpgTabCharacter.
  ///
  /// In en, this message translates to:
  /// **'Character'**
  String get rpgTabCharacter;

  /// No description provided for @rpgTabCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get rpgTabCards;

  /// No description provided for @rpgTabProgram.
  ///
  /// In en, this message translates to:
  /// **'66-Day Reset'**
  String get rpgTabProgram;

  /// No description provided for @rpgTabAchievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get rpgTabAchievements;

  /// No description provided for @rpgTabSeasons.
  ///
  /// In en, this message translates to:
  /// **'Seasons'**
  String get rpgTabSeasons;

  /// No description provided for @rpgTabRecords.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get rpgTabRecords;

  /// No description provided for @rpgOpenFromHabits.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get rpgOpenFromHabits;

  /// No description provided for @rpgLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your progress could not be loaded'**
  String get rpgLoadErrorTitle;

  /// No description provided for @rpgLoadError.
  ///
  /// In en, this message translates to:
  /// **'Nothing was lost. Try again.'**
  String get rpgLoadError;

  /// No description provided for @rpgRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get rpgRetry;

  /// No description provided for @rpgLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your progress'**
  String get rpgLoading;

  /// No description provided for @rpgLevel.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String rpgLevel(int level);

  /// No description provided for @rpgXpInLevel.
  ///
  /// In en, this message translates to:
  /// **'{current} of {needed} XP to the next level'**
  String rpgXpInLevel(int current, int needed);

  /// No description provided for @rpgTotalXp.
  ///
  /// In en, this message translates to:
  /// **'{xp} XP in total'**
  String rpgTotalXp(int xp);

  /// No description provided for @rpgLevelBarLabel.
  ///
  /// In en, this message translates to:
  /// **'Progress through level {level}'**
  String rpgLevelBarLabel(int level);

  /// No description provided for @rpgBeginningTitle.
  ///
  /// In en, this message translates to:
  /// **'Your story starts here'**
  String get rpgBeginningTitle;

  /// No description provided for @rpgBeginningBody.
  ///
  /// In en, this message translates to:
  /// **'You are level 1 and have no XP yet. Finish a task, tick a habit or complete a focus session and it shows up here.'**
  String get rpgBeginningBody;

  /// No description provided for @rpgStatsHeading.
  ///
  /// In en, this message translates to:
  /// **'Attributes'**
  String get rpgStatsHeading;

  /// No description provided for @rpgStatStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get rpgStatStrength;

  /// No description provided for @rpgStatIntelligence.
  ///
  /// In en, this message translates to:
  /// **'Intelligence'**
  String get rpgStatIntelligence;

  /// No description provided for @rpgStatDiscipline.
  ///
  /// In en, this message translates to:
  /// **'Discipline'**
  String get rpgStatDiscipline;

  /// No description provided for @rpgStatWisdom.
  ///
  /// In en, this message translates to:
  /// **'Wisdom'**
  String get rpgStatWisdom;

  /// No description provided for @rpgStatFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get rpgStatFocus;

  /// No description provided for @rpgStatBlurbStrength.
  ///
  /// In en, this message translates to:
  /// **'Health, fitness and physical habits.'**
  String get rpgStatBlurbStrength;

  /// No description provided for @rpgStatBlurbIntelligence.
  ///
  /// In en, this message translates to:
  /// **'Learning, reading and growth.'**
  String get rpgStatBlurbIntelligence;

  /// No description provided for @rpgStatBlurbDiscipline.
  ///
  /// In en, this message translates to:
  /// **'Tasks finished, habits kept and work shipped.'**
  String get rpgStatBlurbDiscipline;

  /// No description provided for @rpgStatBlurbWisdom.
  ///
  /// In en, this message translates to:
  /// **'Planning, money and reflection.'**
  String get rpgStatBlurbWisdom;

  /// No description provided for @rpgStatBlurbFocus.
  ///
  /// In en, this message translates to:
  /// **'Deep work and focus sessions.'**
  String get rpgStatBlurbFocus;

  /// No description provided for @rpgStatLevelXp.
  ///
  /// In en, this message translates to:
  /// **'Level {level} · {xp} XP'**
  String rpgStatLevelXp(int level, int xp);

  /// No description provided for @rpgStatToNext.
  ///
  /// In en, this message translates to:
  /// **'{current} of {needed} XP to the next level'**
  String rpgStatToNext(int current, int needed);

  /// No description provided for @rpgStatDetailHow.
  ///
  /// In en, this message translates to:
  /// **'What earns it'**
  String get rpgStatDetailHow;

  /// No description provided for @rpgStatRulesFocus.
  ///
  /// In en, this message translates to:
  /// **'Each finished focus session adds focus XP: one point for every five minutes, at least two.'**
  String get rpgStatRulesFocus;

  /// No description provided for @rpgStatRulesDiscipline.
  ///
  /// In en, this message translates to:
  /// **'Each habit tick adds 3 and each 66-day check-in adds 5. A completed task adds 4 when its category is not one of the others.'**
  String get rpgStatRulesDiscipline;

  /// No description provided for @rpgStatRulesOther.
  ///
  /// In en, this message translates to:
  /// **'A completed task in the matching category adds 4 XP to this attribute.'**
  String get rpgStatRulesOther;

  /// No description provided for @rpgStatClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get rpgStatClose;

  /// No description provided for @rpgHardHeading.
  ///
  /// In en, this message translates to:
  /// **'Hard mode'**
  String get rpgHardHeading;

  /// No description provided for @rpgHardOffSummary.
  ///
  /// In en, this message translates to:
  /// **'Off. Turn it on to lose a life on every day without a completed task, habit or focus session.'**
  String get rpgHardOffSummary;

  /// No description provided for @rpgHardOnSummary.
  ///
  /// In en, this message translates to:
  /// **'On. A day with no completed task, habit or focus session costs a life.'**
  String get rpgHardOnSummary;

  /// No description provided for @rpgHardLives.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 life left} other{{count} lives left}}'**
  String rpgHardLives(int count);

  /// No description provided for @rpgHardStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 clean day in a row} other{{count} clean days in a row}}'**
  String rpgHardStreak(int count);

  /// No description provided for @rpgHardSwitch.
  ///
  /// In en, this message translates to:
  /// **'Hard mode'**
  String get rpgHardSwitch;

  /// No description provided for @rpgHardOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on hard mode?'**
  String get rpgHardOnTitle;

  /// No description provided for @rpgHardOnBody.
  ///
  /// In en, this message translates to:
  /// **'From tomorrow, every day without a completed task, habit or focus session costs a life. When the last of your 3 lives is gone you lose {xp} XP and the lives reset to 3.'**
  String rpgHardOnBody(int xp);

  /// No description provided for @rpgHardOnConfirm.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get rpgHardOnConfirm;

  /// No description provided for @rpgHardOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off hard mode?'**
  String get rpgHardOffTitle;

  /// No description provided for @rpgHardOffBody.
  ///
  /// In en, this message translates to:
  /// **'Lives and the clean-day streak stop counting. Days already judged stay judged.'**
  String get rpgHardOffBody;

  /// No description provided for @rpgHardOffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get rpgHardOffConfirm;

  /// No description provided for @rpgHardCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get rpgHardCancel;

  /// No description provided for @rpgHardFailed.
  ///
  /// In en, this message translates to:
  /// **'Hard mode could not be changed. Nothing was changed.'**
  String get rpgHardFailed;

  /// No description provided for @rpgRecentHeading.
  ///
  /// In en, this message translates to:
  /// **'Recent XP'**
  String get rpgRecentHeading;

  /// No description provided for @rpgRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'XP you earn is listed here, newest first.'**
  String get rpgRecentEmpty;

  /// No description provided for @rpgHistoryOpen.
  ///
  /// In en, this message translates to:
  /// **'XP history'**
  String get rpgHistoryOpen;

  /// No description provided for @rpgHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No XP yet.'**
  String get rpgHistoryEmpty;

  /// No description provided for @rpgAwardRow.
  ///
  /// In en, this message translates to:
  /// **'{what}, {xp} XP, {date}'**
  String rpgAwardRow(String what, int xp, String date);

  /// No description provided for @rpgXpGain.
  ///
  /// In en, this message translates to:
  /// **'+{xp} XP'**
  String rpgXpGain(int xp);

  /// No description provided for @rpgXpLoss.
  ///
  /// In en, this message translates to:
  /// **'-{xp} XP'**
  String rpgXpLoss(int xp);

  /// No description provided for @rpgKindTaskComplete.
  ///
  /// In en, this message translates to:
  /// **'Task completed'**
  String get rpgKindTaskComplete;

  /// No description provided for @rpgKindHabitComplete.
  ///
  /// In en, this message translates to:
  /// **'Habit ticked'**
  String get rpgKindHabitComplete;

  /// No description provided for @rpgKindRoutineStep.
  ///
  /// In en, this message translates to:
  /// **'Routine step'**
  String get rpgKindRoutineStep;

  /// No description provided for @rpgKindStreakDay.
  ///
  /// In en, this message translates to:
  /// **'Streak day'**
  String get rpgKindStreakDay;

  /// No description provided for @rpgKindStreak7.
  ///
  /// In en, this message translates to:
  /// **'7-day streak'**
  String get rpgKindStreak7;

  /// No description provided for @rpgKindStreak30.
  ///
  /// In en, this message translates to:
  /// **'30-day streak'**
  String get rpgKindStreak30;

  /// No description provided for @rpgKindStreak100.
  ///
  /// In en, this message translates to:
  /// **'100-day streak'**
  String get rpgKindStreak100;

  /// No description provided for @rpgKindSprintComplete.
  ///
  /// In en, this message translates to:
  /// **'Sprint completed'**
  String get rpgKindSprintComplete;

  /// No description provided for @rpgKindGoalKrProgress.
  ///
  /// In en, this message translates to:
  /// **'Key result progress'**
  String get rpgKindGoalKrProgress;

  /// No description provided for @rpgKindFocusSession.
  ///
  /// In en, this message translates to:
  /// **'Focus session'**
  String get rpgKindFocusSession;

  /// No description provided for @rpgKindFocus1h.
  ///
  /// In en, this message translates to:
  /// **'An hour of focus'**
  String get rpgKindFocus1h;

  /// No description provided for @rpgKindDailyLogin.
  ///
  /// In en, this message translates to:
  /// **'Daily login'**
  String get rpgKindDailyLogin;

  /// No description provided for @rpgKindWeeklyChallenge.
  ///
  /// In en, this message translates to:
  /// **'Weekly challenge'**
  String get rpgKindWeeklyChallenge;

  /// No description provided for @rpgKindCombo5.
  ///
  /// In en, this message translates to:
  /// **'Combo of 5'**
  String get rpgKindCombo5;

  /// No description provided for @rpgKindCombo10.
  ///
  /// In en, this message translates to:
  /// **'Combo of 10'**
  String get rpgKindCombo10;

  /// No description provided for @rpgKindBadgeEarned.
  ///
  /// In en, this message translates to:
  /// **'Badge earned'**
  String get rpgKindBadgeEarned;

  /// No description provided for @rpgKindCardEarned.
  ///
  /// In en, this message translates to:
  /// **'Card earned'**
  String get rpgKindCardEarned;

  /// No description provided for @rpgKindProgramCheckIn.
  ///
  /// In en, this message translates to:
  /// **'66-Day Reset check-in'**
  String get rpgKindProgramCheckIn;

  /// No description provided for @rpgKindHardModePenalty.
  ///
  /// In en, this message translates to:
  /// **'Hard mode penalty'**
  String get rpgKindHardModePenalty;

  /// No description provided for @rpgKindOther.
  ///
  /// In en, this message translates to:
  /// **'Award'**
  String get rpgKindOther;

  /// No description provided for @rpgSummaryCards.
  ///
  /// In en, this message translates to:
  /// **'{owned} of {total} cards'**
  String rpgSummaryCards(int owned, int total);

  /// No description provided for @rpgSummaryBadges.
  ///
  /// In en, this message translates to:
  /// **'{owned} of {total} badges'**
  String rpgSummaryBadges(int owned, int total);

  /// No description provided for @rpgSummaryShields.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 streak shield} other{{count} streak shields}}'**
  String rpgSummaryShields(int count);

  /// No description provided for @rpgSummaryCombo.
  ///
  /// In en, this message translates to:
  /// **'Combo today: {count}'**
  String rpgSummaryCombo(int count);

  /// No description provided for @rpgSeasonHeading.
  ///
  /// In en, this message translates to:
  /// **'Season {number}'**
  String rpgSeasonHeading(int number);

  /// No description provided for @rpgSeasonLine.
  ///
  /// In en, this message translates to:
  /// **'{xp} XP, {days, plural, one{1 day left} other{{days} days left}}'**
  String rpgSeasonLine(int xp, int days);

  /// No description provided for @rpgSeasonNone.
  ///
  /// In en, this message translates to:
  /// **'Your first season starts with your first XP.'**
  String get rpgSeasonNone;

  /// No description provided for @rpgSeeCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get rpgSeeCards;

  /// No description provided for @rpgSeeBadges.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get rpgSeeBadges;

  /// No description provided for @rpgSeeProgram.
  ///
  /// In en, this message translates to:
  /// **'66-Day Reset'**
  String get rpgSeeProgram;

  /// No description provided for @rpgSeeSeasons.
  ///
  /// In en, this message translates to:
  /// **'Seasons'**
  String get rpgSeeSeasons;

  /// No description provided for @rpgCelebrationsHeading.
  ///
  /// In en, this message translates to:
  /// **'Celebrations'**
  String get rpgCelebrationsHeading;

  /// No description provided for @rpgCelebrationsSwitch.
  ///
  /// In en, this message translates to:
  /// **'Show celebrations'**
  String get rpgCelebrationsSwitch;

  /// No description provided for @rpgCelebrationsHelp.
  ///
  /// In en, this message translates to:
  /// **'A short message when you level up or earn a badge or card. This device only. XP is earned either way.'**
  String get rpgCelebrationsHelp;

  /// No description provided for @rpgCelebrationsFailed.
  ///
  /// In en, this message translates to:
  /// **'That setting could not be saved.'**
  String get rpgCelebrationsFailed;

  /// No description provided for @rcardHeading.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get rcardHeading;

  /// No description provided for @rcardProgressLine.
  ///
  /// In en, this message translates to:
  /// **'{owned} of {total} cards'**
  String rcardProgressLine(int owned, int total);

  /// No description provided for @rcardRarityCommon.
  ///
  /// In en, this message translates to:
  /// **'Common'**
  String get rcardRarityCommon;

  /// No description provided for @rcardRarityRare.
  ///
  /// In en, this message translates to:
  /// **'Rare'**
  String get rcardRarityRare;

  /// No description provided for @rcardRarityEpic.
  ///
  /// In en, this message translates to:
  /// **'Epic'**
  String get rcardRarityEpic;

  /// No description provided for @rcardRarityLegendary.
  ///
  /// In en, this message translates to:
  /// **'Legendary'**
  String get rcardRarityLegendary;

  /// No description provided for @rcardRarityProgress.
  ///
  /// In en, this message translates to:
  /// **'{rarity}: {owned} of {total}'**
  String rcardRarityProgress(String rarity, int owned, int total);

  /// No description provided for @rcardFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get rcardFilterAll;

  /// No description provided for @rcardStateOwned.
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get rcardStateOwned;

  /// No description provided for @rcardStateLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get rcardStateLocked;

  /// No description provided for @rcardEarnedOn.
  ///
  /// In en, this message translates to:
  /// **'Earned {date}'**
  String rcardEarnedOn(String date);

  /// No description provided for @rcardTileLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, {rarity}, {state}'**
  String rcardTileLabel(String name, String rarity, String state);

  /// No description provided for @rcardHintHeading.
  ///
  /// In en, this message translates to:
  /// **'How to unlock'**
  String get rcardHintHeading;

  /// No description provided for @rcardNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No cards match'**
  String get rcardNoMatchTitle;

  /// No description provided for @rcardNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Try another rarity or show every card.'**
  String get rcardNoMatchBody;

  /// No description provided for @rcardClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Show all cards'**
  String get rcardClearFilters;

  /// No description provided for @rcardClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get rcardClose;

  /// No description provided for @rprogEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Build a habit in 66 days'**
  String get rprogEmptyTitle;

  /// No description provided for @rprogEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick one thing and check in every day for 66 days. A missed day does not end it: you decide when to start again.'**
  String get rprogEmptyBody;

  /// No description provided for @rprogStart.
  ///
  /// In en, this message translates to:
  /// **'Start today'**
  String get rprogStart;

  /// No description provided for @rprogStartFailed.
  ///
  /// In en, this message translates to:
  /// **'The program could not be started.'**
  String get rprogStartFailed;

  /// No description provided for @rprogDayOf.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of 66'**
  String rprogDayOf(int day);

  /// No description provided for @rprogStatChecked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day checked in} other{{count} days checked in}}'**
  String rprogStatChecked(int count);

  /// No description provided for @rprogStatMissed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day missed} other{{count} days missed}}'**
  String rprogStatMissed(int count);

  /// No description provided for @rprogStatStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day streak} other{{count} day streak}}'**
  String rprogStatStreak(int count);

  /// No description provided for @rprogCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check in for today'**
  String get rprogCheckIn;

  /// No description provided for @rprogCheckedToday.
  ///
  /// In en, this message translates to:
  /// **'Checked in today'**
  String get rprogCheckedToday;

  /// No description provided for @rprogCheckInTitle.
  ///
  /// In en, this message translates to:
  /// **'Check in for day {day}'**
  String rprogCheckInTitle(int day);

  /// No description provided for @rprogNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get rprogNoteLabel;

  /// No description provided for @rprogNoteHint.
  ///
  /// In en, this message translates to:
  /// **'How did today go?'**
  String get rprogNoteHint;

  /// No description provided for @rprogCheckInSave.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get rprogCheckInSave;

  /// No description provided for @rprogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get rprogCancel;

  /// No description provided for @rprogCheckInFailed.
  ///
  /// In en, this message translates to:
  /// **'The check-in could not be saved.'**
  String get rprogCheckInFailed;

  /// No description provided for @rprogEnded.
  ///
  /// In en, this message translates to:
  /// **'The 66 days are over: {count} of 66 were checked in. Start a new program whenever you like.'**
  String rprogEnded(int count);

  /// No description provided for @rprogCompleted.
  ///
  /// In en, this message translates to:
  /// **'All 66 days are checked in. Well done.'**
  String get rprogCompleted;

  /// No description provided for @rprogGridLabel.
  ///
  /// In en, this message translates to:
  /// **'The 66 days'**
  String get rprogGridLabel;

  /// No description provided for @rprogCellChecked.
  ///
  /// In en, this message translates to:
  /// **'Day {day}, checked in'**
  String rprogCellChecked(int day);

  /// No description provided for @rprogCellMissed.
  ///
  /// In en, this message translates to:
  /// **'Day {day}, missed'**
  String rprogCellMissed(int day);

  /// No description provided for @rprogCellToday.
  ///
  /// In en, this message translates to:
  /// **'Day {day}, today, not checked in yet'**
  String rprogCellToday(int day);

  /// No description provided for @rprogCellFuture.
  ///
  /// In en, this message translates to:
  /// **'Day {day}, not yet'**
  String rprogCellFuture(int day);

  /// No description provided for @rprogNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Day {day} note'**
  String rprogNoteTitle(int day);

  /// No description provided for @rprogNoteEmpty.
  ///
  /// In en, this message translates to:
  /// **'No note for this day.'**
  String get rprogNoteEmpty;

  /// No description provided for @rprogNoteSave.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get rprogNoteSave;

  /// No description provided for @rprogNoteSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The note could not be saved.'**
  String get rprogNoteSaveFailed;

  /// No description provided for @rprogResetNudge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day missed in a row.} other{{count} days missed in a row.}} Missing days does not end the program. If you want a clean run you can start again. Nothing resets by itself.'**
  String rprogResetNudge(int count);

  /// No description provided for @rprogReset.
  ///
  /// In en, this message translates to:
  /// **'Reset program'**
  String get rprogReset;

  /// No description provided for @rprogResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset the 66-day program?'**
  String get rprogResetTitle;

  /// No description provided for @rprogResetMessage.
  ///
  /// In en, this message translates to:
  /// **'This archives the program and its {count, plural, one{1 checked-in day} other{{count} checked-in days}}. It cannot be undone. The XP you earned stays.'**
  String rprogResetMessage(int count);

  /// No description provided for @rprogResetPhrase.
  ///
  /// In en, this message translates to:
  /// **'reset'**
  String get rprogResetPhrase;

  /// No description provided for @rprogResetField.
  ///
  /// In en, this message translates to:
  /// **'Type \"reset\" to confirm'**
  String get rprogResetField;

  /// No description provided for @rprogResetDisabled.
  ///
  /// In en, this message translates to:
  /// **'Type the word to continue'**
  String get rprogResetDisabled;

  /// No description provided for @rprogResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get rprogResetConfirm;

  /// No description provided for @rprogResetFailed.
  ///
  /// In en, this message translates to:
  /// **'The program could not be reset.'**
  String get rprogResetFailed;

  /// No description provided for @rprogHistoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Earlier programs'**
  String get rprogHistoryHeading;

  /// No description provided for @rprogHistoryLine.
  ///
  /// In en, this message translates to:
  /// **'{title}, started {date}: {checked} of 66 days'**
  String rprogHistoryLine(String title, String date, int checked);

  /// No description provided for @rprogHistoryReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get rprogHistoryReset;

  /// No description provided for @rprogHistoryDone.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get rprogHistoryDone;

  /// No description provided for @rprogHistoryEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get rprogHistoryEnded;

  /// No description provided for @rbadgeSummary.
  ///
  /// In en, this message translates to:
  /// **'{owned} of {total} earned, {percent}% complete'**
  String rbadgeSummary(int owned, int total, int percent);

  /// No description provided for @rbadgeTierCount.
  ///
  /// In en, this message translates to:
  /// **'{tier}: {owned} of {total}'**
  String rbadgeTierCount(String tier, int owned, int total);

  /// No description provided for @rbadgeTierBronze.
  ///
  /// In en, this message translates to:
  /// **'Bronze'**
  String get rbadgeTierBronze;

  /// No description provided for @rbadgeTierSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get rbadgeTierSilver;

  /// No description provided for @rbadgeTierGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get rbadgeTierGold;

  /// No description provided for @rbadgeTierDiamond.
  ///
  /// In en, this message translates to:
  /// **'Diamond'**
  String get rbadgeTierDiamond;

  /// No description provided for @rbadgeFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get rbadgeFilterAll;

  /// No description provided for @rbadgeStateEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get rbadgeStateEarned;

  /// No description provided for @rbadgeStateNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get rbadgeStateNotYet;

  /// No description provided for @rbadgeTileLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, {tier}, {state}'**
  String rbadgeTileLabel(String name, String tier, String state);

  /// No description provided for @rbadgeProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} of {target}'**
  String rbadgeProgress(int current, int target);

  /// No description provided for @rbadgeEarnedOn.
  ///
  /// In en, this message translates to:
  /// **'Earned {date}'**
  String rbadgeEarnedOn(String date);

  /// No description provided for @rbadgeCondition.
  ///
  /// In en, this message translates to:
  /// **'What it takes'**
  String get rbadgeCondition;

  /// No description provided for @rbadgeNeeds.
  ///
  /// In en, this message translates to:
  /// **'{description} Needs {target}.'**
  String rbadgeNeeds(String description, int target);

  /// No description provided for @rbadgeNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No badges match'**
  String get rbadgeNoMatchTitle;

  /// No description provided for @rbadgeNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Try another tier or show every badge.'**
  String get rbadgeNoMatchBody;

  /// No description provided for @rbadgeClear.
  ///
  /// In en, this message translates to:
  /// **'Show all badges'**
  String get rbadgeClear;

  /// No description provided for @rbadgeClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get rbadgeClose;

  /// No description provided for @rcelDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get rcelDismiss;

  /// No description provided for @rcelView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get rcelView;

  /// No description provided for @rcelRegion.
  ///
  /// In en, this message translates to:
  /// **'Celebration'**
  String get rcelRegion;

  /// No description provided for @rcelLevelUp.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String rcelLevelUp(int level);

  /// No description provided for @rcelLevelUpBody.
  ///
  /// In en, this message translates to:
  /// **'You reached level {level}.'**
  String rcelLevelUpBody(int level);

  /// No description provided for @rcelBadge.
  ///
  /// In en, this message translates to:
  /// **'Badge earned: {name}'**
  String rcelBadge(String name);

  /// No description provided for @rcelBadgeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Badge earned'**
  String get rcelBadgeUnknown;

  /// No description provided for @rcelCard.
  ///
  /// In en, this message translates to:
  /// **'Card unlocked: {name}'**
  String rcelCard(String name);

  /// No description provided for @rcelCardUnknown.
  ///
  /// In en, this message translates to:
  /// **'Card unlocked'**
  String get rcelCardUnknown;

  /// No description provided for @rcelProgram.
  ///
  /// In en, this message translates to:
  /// **'66-Day Reset complete'**
  String get rcelProgram;

  /// No description provided for @rcelProgramBody.
  ///
  /// In en, this message translates to:
  /// **'All 66 days are checked in.'**
  String get rcelProgramBody;

  /// No description provided for @rcelChallenge.
  ///
  /// In en, this message translates to:
  /// **'Weekly challenge complete'**
  String get rcelChallenge;

  /// No description provided for @rcelStreak.
  ///
  /// In en, this message translates to:
  /// **'{count}-day streak'**
  String rcelStreak(int count);

  /// No description provided for @rcelCombo.
  ///
  /// In en, this message translates to:
  /// **'Combo of {count}'**
  String rcelCombo(int count);

  /// No description provided for @rcelXp.
  ///
  /// In en, this message translates to:
  /// **'+{amount} XP'**
  String rcelXp(int amount);

  /// No description provided for @rcelSeasonEnded.
  ///
  /// In en, this message translates to:
  /// **'Season {number} ended: {rank}'**
  String rcelSeasonEnded(int number, String rank);

  /// No description provided for @rseasonNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No season yet'**
  String get rseasonNoneTitle;

  /// No description provided for @rseasonNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Your first 30-day season starts on the day you earn your first XP.'**
  String get rseasonNoneBody;

  /// No description provided for @rseasonRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String rseasonRange(String start, String end);

  /// No description provided for @rseasonDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day left} other{{count} days left}}'**
  String rseasonDaysLeft(int count);

  /// No description provided for @rseasonXp.
  ///
  /// In en, this message translates to:
  /// **'{xp} XP'**
  String rseasonXp(int xp);

  /// No description provided for @rseasonTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task completed} other{{count} tasks completed}}'**
  String rseasonTasks(int count);

  /// No description provided for @rseasonFirst.
  ///
  /// In en, this message translates to:
  /// **'This is your first season, so there is nothing to beat yet. Every XP you earn now sets the bar for the next one.'**
  String get rseasonFirst;

  /// No description provided for @rseasonRival.
  ///
  /// In en, this message translates to:
  /// **'Your best earlier season: {xp} XP'**
  String rseasonRival(int xp);

  /// No description provided for @rseasonGap.
  ///
  /// In en, this message translates to:
  /// **'{xp} XP to beat it'**
  String rseasonGap(int xp);

  /// No description provided for @rseasonAhead.
  ///
  /// In en, this message translates to:
  /// **'You are ahead of your best earlier season.'**
  String get rseasonAhead;

  /// No description provided for @rseasonProjected.
  ///
  /// In en, this message translates to:
  /// **'On course for {xp} XP, {rank}'**
  String rseasonProjected(int xp, String rank);

  /// No description provided for @rseasonHistoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Earlier seasons'**
  String get rseasonHistoryHeading;

  /// No description provided for @rseasonRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Season {number}, {xp} XP, {rank}'**
  String rseasonRowLabel(int number, int xp, String rank);

  /// No description provided for @rseasonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get rseasonClose;

  /// No description provided for @rseasonRankEarned.
  ///
  /// In en, this message translates to:
  /// **'Rank earned: {rank}'**
  String rseasonRankEarned(String rank);

  /// No description provided for @rseasonRankHelpOpen.
  ///
  /// In en, this message translates to:
  /// **'How ranks work'**
  String get rseasonRankHelpOpen;

  /// No description provided for @rseasonRankHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Season ranks'**
  String get rseasonRankHelpTitle;

  /// No description provided for @rseasonRankHelpBody.
  ///
  /// In en, this message translates to:
  /// **'A season\'s rank compares its XP with your best earlier season.'**
  String get rseasonRankHelpBody;

  /// No description provided for @rseasonRankBelow.
  ///
  /// In en, this message translates to:
  /// **'{rank}: under {percent}% of it'**
  String rseasonRankBelow(String rank, int percent);

  /// No description provided for @rseasonRankFrom.
  ///
  /// In en, this message translates to:
  /// **'{rank}: {percent}% or more'**
  String rseasonRankFrom(String rank, int percent);

  /// No description provided for @rseasonRankFirstRule.
  ///
  /// In en, this message translates to:
  /// **'A first season has nothing to compare with: any XP counts as 120% and no XP as 0%.'**
  String get rseasonRankFirstRule;

  /// No description provided for @rseasonRankBronze.
  ///
  /// In en, this message translates to:
  /// **'Bronze'**
  String get rseasonRankBronze;

  /// No description provided for @rseasonRankSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get rseasonRankSilver;

  /// No description provided for @rseasonRankGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get rseasonRankGold;

  /// No description provided for @rseasonRankPlatinum.
  ///
  /// In en, this message translates to:
  /// **'Platinum'**
  String get rseasonRankPlatinum;

  /// No description provided for @rseasonRankDiamond.
  ///
  /// In en, this message translates to:
  /// **'Diamond'**
  String get rseasonRankDiamond;

  /// No description provided for @rseasonRankLegend.
  ///
  /// In en, this message translates to:
  /// **'Legend'**
  String get rseasonRankLegend;

  /// No description provided for @rrecHeading.
  ///
  /// In en, this message translates to:
  /// **'Personal records'**
  String get rrecHeading;

  /// No description provided for @rrecNeeds.
  ///
  /// In en, this message translates to:
  /// **'Records appear after {min} days with completed tasks, focus sessions or habits. You have {have}.'**
  String rrecNeeds(int min, int have);

  /// No description provided for @rrecDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String rrecDays(int count);

  /// No description provided for @rrecTasksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task} other{{count} tasks}}'**
  String rrecTasksCount(int count);

  /// No description provided for @rrecMostTasks.
  ///
  /// In en, this message translates to:
  /// **'Most tasks in a day'**
  String get rrecMostTasks;

  /// No description provided for @rrecOnDate.
  ///
  /// In en, this message translates to:
  /// **'{what} on {date}'**
  String rrecOnDate(String what, String date);

  /// No description provided for @rrecLongestRun.
  ///
  /// In en, this message translates to:
  /// **'Longest run of active days'**
  String get rrecLongestRun;

  /// No description provided for @rrecFocusDay.
  ///
  /// In en, this message translates to:
  /// **'Most focus in a day'**
  String get rrecFocusDay;

  /// No description provided for @rrecFocusWeek.
  ///
  /// In en, this message translates to:
  /// **'Most focus in a week'**
  String get rrecFocusWeek;

  /// No description provided for @rrecMinutesOn.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min on {date}'**
  String rrecMinutesOn(int minutes, String date);

  /// No description provided for @rrecMinutesWeek.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min, week of {date}'**
  String rrecMinutesWeek(int minutes, String date);

  /// No description provided for @rrecWeekday.
  ///
  /// In en, this message translates to:
  /// **'Most productive day of the week'**
  String get rrecWeekday;

  /// No description provided for @rrecHour.
  ///
  /// In en, this message translates to:
  /// **'Most productive hour'**
  String get rrecHour;

  /// No description provided for @rrecWithCount.
  ///
  /// In en, this message translates to:
  /// **'{label} ({tasks})'**
  String rrecWithCount(String label, String tasks);

  /// No description provided for @rrecBestMonth.
  ///
  /// In en, this message translates to:
  /// **'Best month'**
  String get rrecBestMonth;

  /// No description provided for @rrecWrappedHeading.
  ///
  /// In en, this message translates to:
  /// **'Year in review'**
  String get rrecWrappedHeading;

  /// No description provided for @rrecYearPicker.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get rrecYearPicker;

  /// No description provided for @rrecWrappedNeeds.
  ///
  /// In en, this message translates to:
  /// **'Your year in review needs at least {min} active days in {year}. You have {have}.'**
  String rrecWrappedNeeds(int min, int year, int have);

  /// No description provided for @rrecWrappedNoHistory.
  ///
  /// In en, this message translates to:
  /// **'Nothing is recorded yet. Once you complete tasks, focus or tick habits, your year in review appears here.'**
  String get rrecWrappedNoHistory;

  /// No description provided for @rrecStoryActive.
  ///
  /// In en, this message translates to:
  /// **'{span} in {year}'**
  String rrecStoryActive(String span, int year);

  /// No description provided for @rrecStoryActiveLead.
  ///
  /// In en, this message translates to:
  /// **'Active days'**
  String get rrecStoryActiveLead;

  /// No description provided for @rrecStoryTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task completed} other{{count} tasks completed}}'**
  String rrecStoryTasks(int count);

  /// No description provided for @rrecStoryBestDay.
  ///
  /// In en, this message translates to:
  /// **'Best day: {date}, {tasks}'**
  String rrecStoryBestDay(String date, String tasks);

  /// No description provided for @rrecStoryFocus.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes of focus'**
  String rrecStoryFocus(int minutes);

  /// No description provided for @rrecStoryHabits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 habit tick} other{{count} habit ticks}}'**
  String rrecStoryHabits(int count);

  /// No description provided for @rrecStoryXp.
  ///
  /// In en, this message translates to:
  /// **'{xp} XP earned'**
  String rrecStoryXp(int xp);

  /// No description provided for @rrecStoryLevels.
  ///
  /// In en, this message translates to:
  /// **'Level {from} to level {to}'**
  String rrecStoryLevels(int from, int to);

  /// No description provided for @rrecStoryBadges.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 badge earned} other{{count} badges earned}}'**
  String rrecStoryBadges(int count);

  /// No description provided for @rrecStoryCards.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 card unlocked} other{{count} cards unlocked}}'**
  String rrecStoryCards(int count);

  /// No description provided for @rrecStoryRun.
  ///
  /// In en, this message translates to:
  /// **'Longest run: {span}'**
  String rrecStoryRun(String span);

  /// No description provided for @rrecStoryMonth.
  ///
  /// In en, this message translates to:
  /// **'Busiest month: {month}'**
  String rrecStoryMonth(String month);

  /// No description provided for @rrecStoryWeekday.
  ///
  /// In en, this message translates to:
  /// **'Busiest day of the week: {day}'**
  String rrecStoryWeekday(String day);

  /// No description provided for @rrecPageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String rrecPageLabel(int page, int total);

  /// No description provided for @rrecNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get rrecNext;

  /// No description provided for @rrecPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get rrecPrevious;

  /// No description provided for @rrecShare.
  ///
  /// In en, this message translates to:
  /// **'Save as image'**
  String get rrecShare;

  /// No description provided for @rrecShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Save your year in review'**
  String get rrecShareTitle;

  /// No description provided for @rrecShareName.
  ///
  /// In en, this message translates to:
  /// **'taskflow-{year}.png'**
  String rrecShareName(int year);

  /// No description provided for @rrecShareDone.
  ///
  /// In en, this message translates to:
  /// **'Image saved.'**
  String get rrecShareDone;

  /// No description provided for @rrecShareFailed.
  ///
  /// In en, this message translates to:
  /// **'The image could not be saved.'**
  String get rrecShareFailed;

  /// No description provided for @cfieldSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get cfieldSectionTitle;

  /// No description provided for @cfieldRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom fields'**
  String get cfieldRowTitle;

  /// No description provided for @cfieldRowBody.
  ///
  /// In en, this message translates to:
  /// **'Extra fields tasks can carry: text, numbers, ratings, clocks, places, buttons'**
  String get cfieldRowBody;

  /// No description provided for @cfieldKeywords.
  ///
  /// In en, this message translates to:
  /// **'custom fields properties columns attributes world clock location button rating'**
  String get cfieldKeywords;

  /// No description provided for @cfieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom fields'**
  String get cfieldTitle;

  /// No description provided for @cfieldBack.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get cfieldBack;

  /// No description provided for @cfieldIntro.
  ///
  /// In en, this message translates to:
  /// **'Fields appear in every task\'s details. Deleting a field removes its values from all tasks.'**
  String get cfieldIntro;

  /// No description provided for @cfieldEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No custom fields yet'**
  String get cfieldEmptyTitle;

  /// No description provided for @cfieldEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A custom field adds your own detail to tasks, such as a client name, a rating, the time in another city or a button that does something. Create one and it shows in every task.'**
  String get cfieldEmptyBody;

  /// No description provided for @cfieldNew.
  ///
  /// In en, this message translates to:
  /// **'New field'**
  String get cfieldNew;

  /// No description provided for @cfieldNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New field'**
  String get cfieldNewTitle;

  /// No description provided for @cfieldEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit field'**
  String get cfieldEditTitle;

  /// No description provided for @cfieldNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get cfieldNameLabel;

  /// No description provided for @cfieldTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get cfieldTypeLabel;

  /// No description provided for @cfieldTypeFixed.
  ///
  /// In en, this message translates to:
  /// **'The type cannot change after the field is created.'**
  String get cfieldTypeFixed;

  /// No description provided for @cfieldTypeText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get cfieldTypeText;

  /// No description provided for @cfieldTypeNumber.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get cfieldTypeNumber;

  /// No description provided for @cfieldTypeUrl.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get cfieldTypeUrl;

  /// No description provided for @cfieldTypeCheckbox.
  ///
  /// In en, this message translates to:
  /// **'Checkbox'**
  String get cfieldTypeCheckbox;

  /// No description provided for @cfieldTypeSelect.
  ///
  /// In en, this message translates to:
  /// **'Choice'**
  String get cfieldTypeSelect;

  /// No description provided for @cfieldTypeRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get cfieldTypeRating;

  /// No description provided for @cfieldTypeDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get cfieldTypeDate;

  /// No description provided for @cfieldTypeWorldClock.
  ///
  /// In en, this message translates to:
  /// **'World clock'**
  String get cfieldTypeWorldClock;

  /// No description provided for @cfieldTypeLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get cfieldTypeLocation;

  /// No description provided for @cfieldTypeButton.
  ///
  /// In en, this message translates to:
  /// **'Button'**
  String get cfieldTypeButton;

  /// No description provided for @cfieldTypeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown type'**
  String get cfieldTypeUnknown;

  /// No description provided for @cfieldUsage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Not used} one{Used on 1 task} other{Used on {count} tasks}}'**
  String cfieldUsage(int count);

  /// No description provided for @cfieldEditField.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String cfieldEditField(String name);

  /// No description provided for @cfieldMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move {name} up'**
  String cfieldMoveUp(String name);

  /// No description provided for @cfieldMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move {name} down'**
  String cfieldMoveDown(String name);

  /// No description provided for @cfieldDeleteField.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String cfieldDeleteField(String name);

  /// No description provided for @cfieldDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String cfieldDeleteTitle(String name);

  /// No description provided for @cfieldDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The field disappears from every task. You can undo this right after.'**
  String get cfieldDeleteMessage;

  /// No description provided for @cfieldDeleteValues.
  ///
  /// In en, this message translates to:
  /// **'Values lost'**
  String get cfieldDeleteValues;

  /// No description provided for @cfieldDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete field'**
  String get cfieldDeleteConfirm;

  /// No description provided for @cfieldCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cfieldCancel;

  /// No description provided for @cfieldSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get cfieldSave;

  /// No description provided for @cfieldSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving the field'**
  String get cfieldSaving;

  /// No description provided for @cfieldSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The field could not be saved. Nothing was changed.'**
  String get cfieldSaveFailed;

  /// No description provided for @cfieldDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\"'**
  String cfieldDeleted(String name);

  /// No description provided for @cfieldErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the field a name.'**
  String get cfieldErrorNameRequired;

  /// No description provided for @cfieldErrorNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String cfieldErrorNameTooLong(int max);

  /// No description provided for @cfieldErrorNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A field called \"{name}\" already exists.'**
  String cfieldErrorNameTaken(String name);

  /// No description provided for @cfieldOptionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Choices'**
  String get cfieldOptionsLabel;

  /// No description provided for @cfieldOptionHint.
  ///
  /// In en, this message translates to:
  /// **'Add a choice'**
  String get cfieldOptionHint;

  /// No description provided for @cfieldOptionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add choice'**
  String get cfieldOptionAdd;

  /// No description provided for @cfieldRemoveOption.
  ///
  /// In en, this message translates to:
  /// **'Remove {option}'**
  String cfieldRemoveOption(String option);

  /// No description provided for @cfieldErrorOptionTaken.
  ///
  /// In en, this message translates to:
  /// **'That choice is already in the list.'**
  String get cfieldErrorOptionTaken;

  /// No description provided for @cfieldErrorOptionsRequired.
  ///
  /// In en, this message translates to:
  /// **'Add at least one choice.'**
  String get cfieldErrorOptionsRequired;

  /// No description provided for @cfieldButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Button text'**
  String get cfieldButtonLabel;

  /// No description provided for @cfieldButtonAction.
  ///
  /// In en, this message translates to:
  /// **'When pressed'**
  String get cfieldButtonAction;

  /// No description provided for @cfieldErrorButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Give the button some text.'**
  String get cfieldErrorButtonLabel;

  /// No description provided for @cfieldActionComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete the task'**
  String get cfieldActionComplete;

  /// No description provided for @cfieldActionNotify.
  ///
  /// In en, this message translates to:
  /// **'Show a reminder message'**
  String get cfieldActionNotify;

  /// No description provided for @cfieldActionLog.
  ///
  /// In en, this message translates to:
  /// **'Count the press'**
  String get cfieldActionLog;

  /// No description provided for @cfieldActionDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate the task'**
  String get cfieldActionDuplicate;

  /// No description provided for @cfieldShowOnCards.
  ///
  /// In en, this message translates to:
  /// **'Show on gallery cards'**
  String get cfieldShowOnCards;

  /// No description provided for @cfieldPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom fields'**
  String get cfieldPanelTitle;

  /// No description provided for @cfieldPanelEmpty.
  ///
  /// In en, this message translates to:
  /// **'This task has no custom fields yet.'**
  String get cfieldPanelEmpty;

  /// No description provided for @cfieldPanelManage.
  ///
  /// In en, this message translates to:
  /// **'Manage custom fields'**
  String get cfieldPanelManage;

  /// No description provided for @cfieldValueFailed.
  ///
  /// In en, this message translates to:
  /// **'That value could not be saved. It was put back.'**
  String get cfieldValueFailed;

  /// No description provided for @cfieldValueUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The saved value does not fit a {type} field, so it is shown empty.'**
  String cfieldValueUnreadable(String type);

  /// No description provided for @cfieldOptionsNone.
  ///
  /// In en, this message translates to:
  /// **'No choices'**
  String get cfieldOptionsNone;

  /// No description provided for @cfieldSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Pick one'**
  String get cfieldSelectHint;

  /// No description provided for @cfieldErrorNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number.'**
  String get cfieldErrorNumber;

  /// No description provided for @cfieldErrorUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a web address such as example.com.'**
  String get cfieldErrorUrl;

  /// No description provided for @cfieldErrorDate.
  ///
  /// In en, this message translates to:
  /// **'Enter a real date.'**
  String get cfieldErrorDate;

  /// No description provided for @cfieldErrorOption.
  ///
  /// In en, this message translates to:
  /// **'Pick one of the choices.'**
  String get cfieldErrorOption;

  /// No description provided for @cfieldErrorRange.
  ///
  /// In en, this message translates to:
  /// **'Use a rating from 1 to 5.'**
  String get cfieldErrorRange;

  /// No description provided for @cfieldErrorShape.
  ///
  /// In en, this message translates to:
  /// **'That value is not valid for this field.'**
  String get cfieldErrorShape;

  /// No description provided for @cfieldRatingStar.
  ///
  /// In en, this message translates to:
  /// **'{stars, plural, one{{stars} star} other{{stars} stars}} for {name}'**
  String cfieldRatingStar(int stars, String name);

  /// No description provided for @cfieldLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Address or place name'**
  String get cfieldLocationHint;

  /// No description provided for @cfieldLatitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get cfieldLatitude;

  /// No description provided for @cfieldLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get cfieldLongitude;

  /// No description provided for @cfieldErrorLocation.
  ///
  /// In en, this message translates to:
  /// **'Enter an address, and both coordinates or neither.'**
  String get cfieldErrorLocation;

  /// No description provided for @cfieldOpenInMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in maps'**
  String get cfieldOpenInMaps;

  /// No description provided for @cfieldOpenInMapsNone.
  ///
  /// In en, this message translates to:
  /// **'Enter a location first.'**
  String get cfieldOpenInMapsNone;

  /// No description provided for @cfieldMapFailed.
  ///
  /// In en, this message translates to:
  /// **'No app could open that place.'**
  String get cfieldMapFailed;

  /// No description provided for @cfieldButtonClicks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Not pressed yet} one{Pressed once} other{Pressed {count} times}}'**
  String cfieldButtonClicks(int count);

  /// No description provided for @cfieldButtonBroken.
  ///
  /// In en, this message translates to:
  /// **'The button \"{name}\" is not set up. Edit the field to fix it.'**
  String cfieldButtonBroken(String name);

  /// No description provided for @cfieldButtonDoneComplete.
  ///
  /// In en, this message translates to:
  /// **'Task completed.'**
  String get cfieldButtonDoneComplete;

  /// No description provided for @cfieldButtonDoneDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Task duplicated.'**
  String get cfieldButtonDoneDuplicate;

  /// No description provided for @cfieldButtonDoneNotify.
  ///
  /// In en, this message translates to:
  /// **'{label} pressed. Do not forget this one.'**
  String cfieldButtonDoneNotify(String label);

  /// No description provided for @cfieldButtonDoneLog.
  ///
  /// In en, this message translates to:
  /// **'Press counted.'**
  String get cfieldButtonDoneLog;

  /// No description provided for @cfieldClockPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a city'**
  String get cfieldClockPick;

  /// No description provided for @cfieldClockClear.
  ///
  /// In en, this message translates to:
  /// **'Remove the clock'**
  String get cfieldClockClear;

  /// No description provided for @cfieldClockUnknown.
  ///
  /// In en, this message translates to:
  /// **'The time zone {zone} is not known on this device.'**
  String cfieldClockUnknown(String zone);

  /// No description provided for @cfieldClockNow.
  ///
  /// In en, this message translates to:
  /// **'{city}: {time}, {day}. {delta}'**
  String cfieldClockNow(String city, String time, String day, String delta);

  /// No description provided for @cfieldClockSame.
  ///
  /// In en, this message translates to:
  /// **'Same time as here'**
  String get cfieldClockSame;

  /// No description provided for @cfieldClockAhead.
  ///
  /// In en, this message translates to:
  /// **'{amount} ahead of here'**
  String cfieldClockAhead(String amount);

  /// No description provided for @cfieldClockBehind.
  ///
  /// In en, this message translates to:
  /// **'{amount} behind here'**
  String cfieldClockBehind(String amount);

  /// No description provided for @cfieldClockHours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, one{{hours} hour} other{{hours} hours}}'**
  String cfieldClockHours(int hours);

  /// No description provided for @cfieldClockMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String cfieldClockMinutes(int minutes);

  /// No description provided for @cfieldClockHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String cfieldClockHoursMinutes(int hours, int minutes);

  /// No description provided for @peopleRowTitle.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get peopleRowTitle;

  /// No description provided for @peopleRowBody.
  ///
  /// In en, this message translates to:
  /// **'The people tasks can be given to'**
  String get peopleRowBody;

  /// No description provided for @peopleKeywords.
  ///
  /// In en, this message translates to:
  /// **'people assignees assign owner team members avatar'**
  String get peopleKeywords;

  /// No description provided for @peopleTitle.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get peopleTitle;

  /// No description provided for @peopleBack.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get peopleBack;

  /// No description provided for @peopleIntro.
  ///
  /// In en, this message translates to:
  /// **'Tasks can be given to a person from this list. Deleting a person keeps their tasks and leaves them unassigned.'**
  String get peopleIntro;

  /// No description provided for @peopleEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No people yet'**
  String get peopleEmptyTitle;

  /// No description provided for @peopleEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add the people you hand work to, then give a task to one of them from its details. You can filter the task list by person.'**
  String get peopleEmptyBody;

  /// No description provided for @peopleAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a person'**
  String get peopleAdd;

  /// No description provided for @peopleAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a person'**
  String get peopleAddTitle;

  /// No description provided for @peopleEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit person'**
  String get peopleEditTitle;

  /// No description provided for @peopleNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get peopleNameLabel;

  /// No description provided for @peopleAvatarLabel.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get peopleAvatarLabel;

  /// No description provided for @peopleAvatarHelp.
  ///
  /// In en, this message translates to:
  /// **'One emoji or a few letters. Leave empty to use their initial.'**
  String get peopleAvatarHelp;

  /// No description provided for @peopleOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get peopleOptional;

  /// No description provided for @peopleSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get peopleSave;

  /// No description provided for @peopleCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get peopleCancel;

  /// No description provided for @peopleSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get peopleSaving;

  /// No description provided for @peopleSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'That could not be saved. Nothing was changed.'**
  String get peopleSaveFailed;

  /// No description provided for @peopleTaskCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tasks} one{1 task} other{{count} tasks}}'**
  String peopleTaskCount(int count);

  /// No description provided for @peopleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String peopleEdit(String name);

  /// No description provided for @peopleDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String peopleDelete(String name);

  /// No description provided for @peopleDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String peopleDeleteTitle(String name);

  /// No description provided for @peopleDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Their tasks stay and become unassigned. You can undo this right after.'**
  String get peopleDeleteMessage;

  /// No description provided for @peopleDeleteUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Tasks left unassigned'**
  String get peopleDeleteUnassigned;

  /// No description provided for @peopleDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete person'**
  String get peopleDeleteConfirm;

  /// No description provided for @peopleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String peopleDeleted(String name);

  /// No description provided for @peopleErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the person a name.'**
  String get peopleErrorNameRequired;

  /// No description provided for @peopleErrorNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String peopleErrorNameTooLong(int max);

  /// No description provided for @peopleErrorNameTaken.
  ///
  /// In en, this message translates to:
  /// **'{name} is already in the list.'**
  String peopleErrorNameTaken(String name);

  /// No description provided for @peoplePanelTitle.
  ///
  /// In en, this message translates to:
  /// **'People and effort'**
  String get peoplePanelTitle;

  /// No description provided for @peopleAssigneeLabel.
  ///
  /// In en, this message translates to:
  /// **'Assigned to'**
  String get peopleAssigneeLabel;

  /// No description provided for @peopleUnassignedOption.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get peopleUnassignedOption;

  /// No description provided for @peopleNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing to pick'**
  String get peopleNone;

  /// No description provided for @peopleNewHint.
  ///
  /// In en, this message translates to:
  /// **'Add a person and assign'**
  String get peopleNewHint;

  /// No description provided for @peopleNewAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get peopleNewAdd;

  /// No description provided for @peopleManage.
  ///
  /// In en, this message translates to:
  /// **'Manage people'**
  String get peopleManage;

  /// No description provided for @peopleAssigned.
  ///
  /// In en, this message translates to:
  /// **'Task assigned.'**
  String get peopleAssigned;

  /// No description provided for @peopleUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Task unassigned.'**
  String get peopleUnassigned;

  /// No description provided for @peopleAssignFailed.
  ///
  /// In en, this message translates to:
  /// **'That could not be saved. It was put back.'**
  String get peopleAssignFailed;

  /// No description provided for @peoplePointsLabel.
  ///
  /// In en, this message translates to:
  /// **'Story points'**
  String get peoplePointsLabel;

  /// No description provided for @peoplePointsNone.
  ///
  /// In en, this message translates to:
  /// **'Not estimated'**
  String get peoplePointsNone;

  /// No description provided for @peoplePointsSet.
  ///
  /// In en, this message translates to:
  /// **'Story points set to {points}.'**
  String peoplePointsSet(int points);

  /// No description provided for @peoplePointsCleared.
  ///
  /// In en, this message translates to:
  /// **'Story points cleared.'**
  String get peoplePointsCleared;

  /// No description provided for @peoplePointsFailed.
  ///
  /// In en, this message translates to:
  /// **'The story points could not be saved. They were put back.'**
  String get peoplePointsFailed;

  /// No description provided for @peopleVotesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No votes} one{1 vote} other{{count} votes}}'**
  String peopleVotesCount(int count);

  /// No description provided for @peopleVoteAdd.
  ///
  /// In en, this message translates to:
  /// **'Vote for this task'**
  String get peopleVoteAdd;

  /// No description provided for @peopleVoteRemove.
  ///
  /// In en, this message translates to:
  /// **'Take my vote back'**
  String get peopleVoteRemove;

  /// No description provided for @peopleVoteAdded.
  ///
  /// In en, this message translates to:
  /// **'Vote added.'**
  String get peopleVoteAdded;

  /// No description provided for @peopleVoteRemoved.
  ///
  /// In en, this message translates to:
  /// **'Vote taken back.'**
  String get peopleVoteRemoved;

  /// No description provided for @peopleVoteFailed.
  ///
  /// In en, this message translates to:
  /// **'The vote could not be saved. It was put back.'**
  String get peopleVoteFailed;

  /// No description provided for @peopleSortByVotes.
  ///
  /// In en, this message translates to:
  /// **'Most votes first'**
  String get peopleSortByVotes;

  /// No description provided for @galleryViewName.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get galleryViewName;

  /// No description provided for @galleryFieldYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get galleryFieldYes;

  /// No description provided for @galleryFieldRating.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} star} other{{count} stars}}'**
  String galleryFieldRating(int count);

  /// No description provided for @galleryFieldLine.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value}'**
  String galleryFieldLine(String name, String value);

  /// No description provided for @tfilesViewName.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get tfilesViewName;

  /// No description provided for @tfilesKindImage.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get tfilesKindImage;

  /// No description provided for @tfilesKindDocument.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get tfilesKindDocument;

  /// No description provided for @tfilesKindAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get tfilesKindAudio;

  /// No description provided for @tfilesKindVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get tfilesKindVideo;

  /// No description provided for @tfilesKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get tfilesKindOther;

  /// No description provided for @tfilesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Files on tasks are not available yet'**
  String get tfilesEmptyTitle;

  /// No description provided for @tfilesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'This view will list the files attached to your tasks. Attaching a file to a task is not built yet, so there is nothing to show. Your tasks and their data are not affected.'**
  String get tfilesEmptyBody;

  /// No description provided for @tfilesNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No files of this type'**
  String get tfilesNoResultsTitle;

  /// No description provided for @tfilesNoResults.
  ///
  /// In en, this message translates to:
  /// **'No {kind} are attached to any task.'**
  String tfilesNoResults(String kind);

  /// No description provided for @tfilesClearFilter.
  ///
  /// In en, this message translates to:
  /// **'Show all files'**
  String get tfilesClearFilter;

  /// No description provided for @tfilesFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String tfilesFilterAll(int count);

  /// No description provided for @tfilesFilterKind.
  ///
  /// In en, this message translates to:
  /// **'{kind} ({count})'**
  String tfilesFilterKind(String kind, int count);

  /// No description provided for @tfilesPickOne.
  ///
  /// In en, this message translates to:
  /// **'Pick a file to see its details.'**
  String get tfilesPickOne;

  /// No description provided for @tfilesRowLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, on {task}, {size}'**
  String tfilesRowLabel(String name, String task, String size);

  /// No description provided for @tfilesPendingBadge.
  ///
  /// In en, this message translates to:
  /// **'Not here yet'**
  String get tfilesPendingBadge;

  /// No description provided for @tfilesPendingBody.
  ///
  /// In en, this message translates to:
  /// **'This file has not arrived on this device yet. It appears here once it has synced.'**
  String get tfilesPendingBody;

  /// No description provided for @tfilesOpenTask.
  ///
  /// In en, this message translates to:
  /// **'Open the task'**
  String get tfilesOpenTask;

  /// No description provided for @eisenLink.
  ///
  /// In en, this message translates to:
  /// **'Eisenhower matrix'**
  String get eisenLink;

  /// No description provided for @eisenPaletteCommand.
  ///
  /// In en, this message translates to:
  /// **'Go to the Eisenhower matrix'**
  String get eisenPaletteCommand;

  /// No description provided for @eisenTitle.
  ///
  /// In en, this message translates to:
  /// **'Eisenhower matrix'**
  String get eisenTitle;

  /// No description provided for @eisenIntro.
  ///
  /// In en, this message translates to:
  /// **'Open tasks sorted by urgency and importance. Priority decides importance and the due date decides urgency, so moving a task changes one or both.'**
  String get eisenIntro;

  /// No description provided for @eisenDoNow.
  ///
  /// In en, this message translates to:
  /// **'Do now'**
  String get eisenDoNow;

  /// No description provided for @eisenDoNowHint.
  ///
  /// In en, this message translates to:
  /// **'Urgent and important'**
  String get eisenDoNowHint;

  /// No description provided for @eisenSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get eisenSchedule;

  /// No description provided for @eisenScheduleHint.
  ///
  /// In en, this message translates to:
  /// **'Important, not urgent'**
  String get eisenScheduleHint;

  /// No description provided for @eisenDelegate.
  ///
  /// In en, this message translates to:
  /// **'Delegate'**
  String get eisenDelegate;

  /// No description provided for @eisenDelegateHint.
  ///
  /// In en, this message translates to:
  /// **'Urgent, not important'**
  String get eisenDelegateHint;

  /// No description provided for @eisenEliminate.
  ///
  /// In en, this message translates to:
  /// **'Eliminate'**
  String get eisenEliminate;

  /// No description provided for @eisenEliminateHint.
  ///
  /// In en, this message translates to:
  /// **'Neither urgent nor important'**
  String get eisenEliminateHint;

  /// No description provided for @eisenProjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get eisenProjectLabel;

  /// No description provided for @eisenAllProjects.
  ///
  /// In en, this message translates to:
  /// **'All projects'**
  String get eisenAllProjects;

  /// No description provided for @eisenNoProjects.
  ///
  /// In en, this message translates to:
  /// **'Nothing to pick'**
  String get eisenNoProjects;

  /// No description provided for @eisenRules.
  ///
  /// In en, this message translates to:
  /// **'Quadrant rules'**
  String get eisenRules;

  /// No description provided for @eisenEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No open tasks to sort'**
  String get eisenEmptyTitle;

  /// No description provided for @eisenEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The matrix sorts the tasks you still have to do. Add a task with a priority and a due date and it lands in a quadrant.'**
  String get eisenEmptyBody;

  /// No description provided for @eisenEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Go to Tasks'**
  String get eisenEmptyAction;

  /// No description provided for @eisenQuadrantEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here.'**
  String get eisenQuadrantEmpty;

  /// No description provided for @eisenCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, {count, plural, =0{no tasks} one{1 task} other{{count} tasks}}'**
  String eisenCountLabel(String name, int count);

  /// No description provided for @eisenTaskMenu.
  ///
  /// In en, this message translates to:
  /// **'Actions for {title}'**
  String eisenTaskMenu(String title);

  /// No description provided for @eisenTaskMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Task actions'**
  String get eisenTaskMenuLabel;

  /// No description provided for @eisenMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get eisenMoveTo;

  /// No description provided for @eisenMovedTo.
  ///
  /// In en, this message translates to:
  /// **'Moved \"{title}\" to {quadrant}.'**
  String eisenMovedTo(String title, String quadrant);

  /// No description provided for @eisenMoveFailed.
  ///
  /// In en, this message translates to:
  /// **'That move could not be saved. The task was put back.'**
  String get eisenMoveFailed;

  /// No description provided for @eisenMoveStale.
  ///
  /// In en, this message translates to:
  /// **'That task changed somewhere else, so it was not moved. Look at it again.'**
  String get eisenMoveStale;

  /// No description provided for @eisenRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Quadrant rules'**
  String get eisenRulesTitle;

  /// No description provided for @eisenRulesBody.
  ///
  /// In en, this message translates to:
  /// **'Choose what counts as important and as urgent. Tasks are sorted again at once.'**
  String get eisenRulesBody;

  /// No description provided for @eisenImportantLabel.
  ///
  /// In en, this message translates to:
  /// **'Important from'**
  String get eisenImportantLabel;

  /// No description provided for @eisenImportantOption.
  ///
  /// In en, this message translates to:
  /// **'{priority} and above'**
  String eisenImportantOption(String priority);

  /// No description provided for @eisenUrgentLabel.
  ///
  /// In en, this message translates to:
  /// **'Urgent when due within'**
  String get eisenUrgentLabel;

  /// No description provided for @eisenUrgentOption.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Today or overdue} one{1 day} other{{days} days}}'**
  String eisenUrgentOption(int days);

  /// No description provided for @eisenSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get eisenSave;

  /// No description provided for @eisenCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get eisenCancel;

  /// No description provided for @eisenSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get eisenSaving;

  /// No description provided for @eisenRulesFailed.
  ///
  /// In en, this message translates to:
  /// **'The rules could not be saved. Nothing was changed.'**
  String get eisenRulesFailed;

  /// No description provided for @sprintLink.
  ///
  /// In en, this message translates to:
  /// **'Sprints'**
  String get sprintLink;

  /// No description provided for @sprintPaletteCommand.
  ///
  /// In en, this message translates to:
  /// **'Go to Sprints'**
  String get sprintPaletteCommand;

  /// No description provided for @sprintTitle.
  ///
  /// In en, this message translates to:
  /// **'Sprints'**
  String get sprintTitle;

  /// No description provided for @sprintNew.
  ///
  /// In en, this message translates to:
  /// **'New sprint'**
  String get sprintNew;

  /// No description provided for @sprintNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New sprint'**
  String get sprintNewTitle;

  /// No description provided for @sprintEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit sprint'**
  String get sprintEditTitle;

  /// No description provided for @sprintEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No sprints yet'**
  String get sprintEmptyTitle;

  /// No description provided for @sprintEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A sprint is a short, fixed stretch of time, usually one or two weeks, with a chosen set of tasks to finish in it. Plan one, start it, and watch the burndown to see whether you are on pace. When it ends, decide what happens to anything unfinished.'**
  String get sprintEmptyBody;

  /// No description provided for @sprintPickOne.
  ///
  /// In en, this message translates to:
  /// **'Pick a sprint to see its tasks and numbers.'**
  String get sprintPickOne;

  /// No description provided for @sprintBackToList.
  ///
  /// In en, this message translates to:
  /// **'All sprints'**
  String get sprintBackToList;

  /// No description provided for @sprintPhasesLabel.
  ///
  /// In en, this message translates to:
  /// **'Sprint phase'**
  String get sprintPhasesLabel;

  /// No description provided for @sprintPhasePlanned.
  ///
  /// In en, this message translates to:
  /// **'Planning'**
  String get sprintPhasePlanned;

  /// No description provided for @sprintPhaseActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get sprintPhaseActive;

  /// No description provided for @sprintPhaseCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get sprintPhaseCompleted;

  /// No description provided for @sprintTabLabel.
  ///
  /// In en, this message translates to:
  /// **'{phase} ({count})'**
  String sprintTabLabel(String phase, int count);

  /// No description provided for @sprintTabEmptyPlanned.
  ///
  /// In en, this message translates to:
  /// **'No sprint is being planned. Create one to start choosing tasks.'**
  String get sprintTabEmptyPlanned;

  /// No description provided for @sprintTabEmptyActive.
  ///
  /// In en, this message translates to:
  /// **'No sprint is running. Start a planned one.'**
  String get sprintTabEmptyActive;

  /// No description provided for @sprintTabEmptyCompleted.
  ///
  /// In en, this message translates to:
  /// **'No sprint has finished yet.'**
  String get sprintTabEmptyCompleted;

  /// No description provided for @sprintDates.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String sprintDates(String start, String end);

  /// No description provided for @sprintTileNumbers.
  ///
  /// In en, this message translates to:
  /// **'{done} of {tasks} tasks, {donePoints} of {points} points'**
  String sprintTileNumbers(int done, int tasks, int donePoints, int points);

  /// No description provided for @sprintStats.
  ///
  /// In en, this message translates to:
  /// **'{done} of {tasks} tasks done, {donePoints} of {points} story points done.'**
  String sprintStats(int done, int tasks, int donePoints, int points);

  /// No description provided for @sprintDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day left} other{{days} days left}}'**
  String sprintDaysLeft(int days);

  /// No description provided for @sprintOverdue.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{Ended 1 day ago} other{Ended {days} days ago}}'**
  String sprintOverdue(int days);

  /// No description provided for @sprintStart.
  ///
  /// In en, this message translates to:
  /// **'Start sprint'**
  String get sprintStart;

  /// No description provided for @sprintComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete sprint'**
  String get sprintComplete;

  /// No description provided for @sprintEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get sprintEdit;

  /// No description provided for @sprintDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get sprintDelete;

  /// No description provided for @sprintCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sprintCancel;

  /// No description provided for @sprintSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get sprintSave;

  /// No description provided for @sprintSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving the sprint'**
  String get sprintSaving;

  /// No description provided for @sprintSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The sprint could not be saved. Nothing was changed.'**
  String get sprintSaveFailed;

  /// No description provided for @sprintWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'That change could not be saved. It was put back.'**
  String get sprintWriteFailed;

  /// No description provided for @sprintStartBlocked.
  ///
  /// In en, this message translates to:
  /// **'Only one sprint can be active. Complete \"{name}\" first.'**
  String sprintStartBlocked(String name);

  /// No description provided for @sprintStartNotPlanned.
  ///
  /// In en, this message translates to:
  /// **'Only a sprint that is being planned can start.'**
  String get sprintStartNotPlanned;

  /// No description provided for @sprintStarted.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" started.'**
  String sprintStarted(String name);

  /// No description provided for @sprintNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sprintNameLabel;

  /// No description provided for @sprintGoalLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get sprintGoalLabel;

  /// No description provided for @sprintOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get sprintOptional;

  /// No description provided for @sprintStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get sprintStartLabel;

  /// No description provided for @sprintEndLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get sprintEndLabel;

  /// No description provided for @sprintErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the sprint a name.'**
  String get sprintErrorNameRequired;

  /// No description provided for @sprintErrorNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer.'**
  String sprintErrorNameTooLong(int max);

  /// No description provided for @sprintErrorDatesRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a start and an end date.'**
  String get sprintErrorDatesRequired;

  /// No description provided for @sprintErrorEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'A sprint cannot end before it starts.'**
  String get sprintErrorEndBeforeStart;

  /// No description provided for @sprintCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete \"{name}\"?'**
  String sprintCompleteTitle(String name);

  /// No description provided for @sprintCompleteAllDone.
  ///
  /// In en, this message translates to:
  /// **'Every task in this sprint is finished.'**
  String get sprintCompleteAllDone;

  /// No description provided for @sprintCompleteUnfinished.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task is not finished. What should happen to it?} other{{count} tasks are not finished. What should happen to them?}}'**
  String sprintCompleteUnfinished(int count);

  /// No description provided for @sprintCarryLabel.
  ///
  /// In en, this message translates to:
  /// **'Unfinished tasks'**
  String get sprintCarryLabel;

  /// No description provided for @sprintCarryNext.
  ///
  /// In en, this message translates to:
  /// **'Move them to a planned sprint'**
  String get sprintCarryNext;

  /// No description provided for @sprintCarryNoNext.
  ///
  /// In en, this message translates to:
  /// **'There is no planned sprint to move them to.'**
  String get sprintCarryNoNext;

  /// No description provided for @sprintCarryTarget.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get sprintCarryTarget;

  /// No description provided for @sprintNoneToPick.
  ///
  /// In en, this message translates to:
  /// **'No planned sprint'**
  String get sprintNoneToPick;

  /// No description provided for @sprintCarryBacklog.
  ///
  /// In en, this message translates to:
  /// **'Take them out of the sprint (back to the backlog)'**
  String get sprintCarryBacklog;

  /// No description provided for @sprintCarryLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave them in this sprint, unfinished'**
  String get sprintCarryLeave;

  /// No description provided for @sprintCompleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Complete sprint'**
  String get sprintCompleteConfirm;

  /// No description provided for @sprintCompleteFailed.
  ///
  /// In en, this message translates to:
  /// **'The sprint could not be completed. Nothing was changed.'**
  String get sprintCompleteFailed;

  /// No description provided for @sprintCompleted.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" completed.'**
  String sprintCompleted(String name);

  /// No description provided for @sprintDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String sprintDeleteTitle(String name);

  /// No description provided for @sprintDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The tasks stay; only the sprint and its list go. You can undo this right after.'**
  String get sprintDeleteMessage;

  /// No description provided for @sprintDeleteMemberships.
  ///
  /// In en, this message translates to:
  /// **'Tasks taken out of the sprint'**
  String get sprintDeleteMemberships;

  /// No description provided for @sprintDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete sprint'**
  String get sprintDeleteConfirm;

  /// No description provided for @sprintDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\".'**
  String sprintDeleted(String name);

  /// No description provided for @sprintBurndownTitle.
  ///
  /// In en, this message translates to:
  /// **'Burndown'**
  String get sprintBurndownTitle;

  /// No description provided for @sprintVelocityTitle.
  ///
  /// In en, this message translates to:
  /// **'Velocity'**
  String get sprintVelocityTitle;

  /// No description provided for @sprintTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get sprintTasksTitle;

  /// No description provided for @sprintAddTasks.
  ///
  /// In en, this message translates to:
  /// **'Add tasks'**
  String get sprintAddTasks;

  /// No description provided for @sprintTasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet. Add some from your open tasks.'**
  String get sprintTasksEmpty;

  /// No description provided for @sprintTasksAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Added 1 task.} other{Added {count} tasks.}}'**
  String sprintTasksAdded(int count);

  /// No description provided for @sprintTaskRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed \"{title}\" from the sprint.'**
  String sprintTaskRemoved(String title);

  /// No description provided for @sprintRemoveTask.
  ///
  /// In en, this message translates to:
  /// **'Remove {title} from the sprint'**
  String sprintRemoveTask(String title);

  /// No description provided for @sprintPointsFor.
  ///
  /// In en, this message translates to:
  /// **'Story points for {title}'**
  String sprintPointsFor(String title);

  /// No description provided for @sprintPointsOption.
  ///
  /// In en, this message translates to:
  /// **'{points, plural, one{{points} point} other{{points} points}}'**
  String sprintPointsOption(int points);

  /// No description provided for @sprintVelocityEmpty.
  ///
  /// In en, this message translates to:
  /// **'Complete a sprint to see how much you deliver in one.'**
  String get sprintVelocityEmpty;

  /// No description provided for @sprintVelocityRow.
  ///
  /// In en, this message translates to:
  /// **'{name}: {done} of {committed} points'**
  String sprintVelocityRow(String name, int done, int committed);

  /// No description provided for @sprintVelocityAverage.
  ///
  /// In en, this message translates to:
  /// **'Average of the last three sprints: {points} points.'**
  String sprintVelocityAverage(String points);

  /// No description provided for @sprintPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Add tasks'**
  String get sprintPickTitle;

  /// No description provided for @sprintPickBody.
  ///
  /// In en, this message translates to:
  /// **'Open tasks that are not in another sprint.'**
  String get sprintPickBody;

  /// No description provided for @sprintPickSearch.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get sprintPickSearch;

  /// No description provided for @sprintPickClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get sprintPickClear;

  /// No description provided for @sprintPickEmpty.
  ///
  /// In en, this message translates to:
  /// **'Every open task is already in a sprint.'**
  String get sprintPickEmpty;

  /// No description provided for @sprintPickNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No task matches.'**
  String get sprintPickNoMatch;

  /// No description provided for @sprintPickRow.
  ///
  /// In en, this message translates to:
  /// **'{title} ({points} points)'**
  String sprintPickRow(String title, int points);

  /// No description provided for @sprintPickAdd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Add} one{Add 1 task} other{Add {count} tasks}}'**
  String sprintPickAdd(int count);

  /// No description provided for @sprintUnitPoints.
  ///
  /// In en, this message translates to:
  /// **'points'**
  String get sprintUnitPoints;

  /// No description provided for @sprintUnitTasks.
  ///
  /// In en, this message translates to:
  /// **'tasks'**
  String get sprintUnitTasks;

  /// No description provided for @sprintLegendActual.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get sprintLegendActual;

  /// No description provided for @sprintLegendIdeal.
  ///
  /// In en, this message translates to:
  /// **'Ideal pace'**
  String get sprintLegendIdeal;

  /// No description provided for @sprintChartNone.
  ///
  /// In en, this message translates to:
  /// **'There are no days to chart.'**
  String get sprintChartNone;

  /// No description provided for @sprintChartNotStarted.
  ///
  /// In en, this message translates to:
  /// **'The sprint has not started. {total} {unit} to do.'**
  String sprintChartNotStarted(int total, String unit);

  /// No description provided for @sprintChartSummary.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {total} {unit} remain; an even pace would leave {ideal}.'**
  String sprintChartSummary(int remaining, int total, String unit, int ideal);

  /// No description provided for @ganttViewName.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get ganttViewName;

  /// No description provided for @ganttTitle.
  ///
  /// In en, this message translates to:
  /// **'Roadmap'**
  String get ganttTitle;

  /// No description provided for @ganttProjectsLink.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get ganttProjectsLink;

  /// No description provided for @ganttScaleLabel.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get ganttScaleLabel;

  /// No description provided for @ganttScaleButton.
  ///
  /// In en, this message translates to:
  /// **'Scale: {scale}'**
  String ganttScaleButton(String scale);

  /// No description provided for @ganttScaleDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get ganttScaleDay;

  /// No description provided for @ganttScaleWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get ganttScaleWeek;

  /// No description provided for @ganttScaleMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get ganttScaleMonth;

  /// No description provided for @ganttScaleQuarter.
  ///
  /// In en, this message translates to:
  /// **'Quarter'**
  String get ganttScaleQuarter;

  /// No description provided for @ganttQuarter.
  ///
  /// In en, this message translates to:
  /// **'Q {quarter}'**
  String ganttQuarter(int quarter);

  /// No description provided for @ganttGroupBy.
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get ganttGroupBy;

  /// No description provided for @ganttGroupButton.
  ///
  /// In en, this message translates to:
  /// **'Group: {group}'**
  String ganttGroupButton(String group);

  /// No description provided for @ganttGroupNone.
  ///
  /// In en, this message translates to:
  /// **'No grouping'**
  String get ganttGroupNone;

  /// No description provided for @ganttGroupProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get ganttGroupProject;

  /// No description provided for @ganttGroupArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get ganttGroupArea;

  /// No description provided for @ganttNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get ganttNoProject;

  /// No description provided for @ganttNoArea.
  ///
  /// In en, this message translates to:
  /// **'No area'**
  String get ganttNoArea;

  /// No description provided for @ganttCriticalPath.
  ///
  /// In en, this message translates to:
  /// **'Show critical path'**
  String get ganttCriticalPath;

  /// No description provided for @ganttLegend.
  ///
  /// In en, this message translates to:
  /// **'Bar colour shows status. The filled part shows progress. The copper line is today.'**
  String get ganttLegend;

  /// No description provided for @ganttArrowsFailed.
  ///
  /// In en, this message translates to:
  /// **'Dependency arrows could not be loaded. The bars are still shown.'**
  String get ganttArrowsFailed;

  /// No description provided for @ganttCycleNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task is part of a circular dependency.} other{{count} tasks are part of circular dependencies.}}'**
  String ganttCycleNote(int count);

  /// No description provided for @ganttEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No dated tasks to plot'**
  String get ganttEmptyTitle;

  /// No description provided for @ganttEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Give a task a start or due date and it appears here as a bar.'**
  String get ganttEmptyMessage;

  /// No description provided for @ganttSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 bar} other{{count} bars}}'**
  String ganttSummary(int count);

  /// No description provided for @ganttBarLabel.
  ///
  /// In en, this message translates to:
  /// **'{title}, {start} to {end}'**
  String ganttBarLabel(String title, String start, String end);

  /// No description provided for @ganttBarCritical.
  ///
  /// In en, this message translates to:
  /// **'On the critical path'**
  String get ganttBarCritical;

  /// No description provided for @ganttGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'{label}, {count, plural, one{1 task} other{{count} tasks}}'**
  String ganttGroupLabel(int count, String label);

  /// No description provided for @ganttActionEarlier.
  ///
  /// In en, this message translates to:
  /// **'Move one day earlier'**
  String get ganttActionEarlier;

  /// No description provided for @ganttActionLater.
  ///
  /// In en, this message translates to:
  /// **'Move one day later'**
  String get ganttActionLater;

  /// No description provided for @ganttActionLonger.
  ///
  /// In en, this message translates to:
  /// **'End one day later'**
  String get ganttActionLonger;

  /// No description provided for @ganttActionShorter.
  ///
  /// In en, this message translates to:
  /// **'End one day earlier'**
  String get ganttActionShorter;

  /// No description provided for @ganttReschedule.
  ///
  /// In en, this message translates to:
  /// **'Reschedule'**
  String get ganttReschedule;

  /// No description provided for @ganttRescheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Reschedule {title}'**
  String ganttRescheduleTitle(String title);

  /// No description provided for @ganttFieldStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get ganttFieldStart;

  /// No description provided for @ganttFieldDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get ganttFieldDue;

  /// No description provided for @ganttFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get ganttFieldDate;

  /// No description provided for @ganttRangeError.
  ///
  /// In en, this message translates to:
  /// **'The due date cannot be before the start date.'**
  String get ganttRangeError;

  /// No description provided for @ganttSave.
  ///
  /// In en, this message translates to:
  /// **'Save dates'**
  String get ganttSave;

  /// No description provided for @ganttOpenTask.
  ///
  /// In en, this message translates to:
  /// **'Open task'**
  String get ganttOpenTask;

  /// No description provided for @ganttOpenDependencies.
  ///
  /// In en, this message translates to:
  /// **'Dependency graph'**
  String get ganttOpenDependencies;

  /// No description provided for @ganttMoved.
  ///
  /// In en, this message translates to:
  /// **'Rescheduled {title}'**
  String ganttMoved(String title);

  /// No description provided for @ganttMovedConflict.
  ///
  /// In en, this message translates to:
  /// **'Rescheduled {title}. It now overlaps {blocker}, which it depends on.'**
  String ganttMovedConflict(String title, String blocker);

  /// No description provided for @ganttChangedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'{title} was changed somewhere else. Nothing was moved.'**
  String ganttChangedElsewhere(String title);

  /// No description provided for @cvsZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get cvsZoomIn;

  /// No description provided for @cvsZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get cvsZoomOut;

  /// No description provided for @cvsFit.
  ///
  /// In en, this message translates to:
  /// **'Fit everything on screen'**
  String get cvsFit;

  /// No description provided for @cvsPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous item'**
  String get cvsPrevious;

  /// No description provided for @cvsNext.
  ///
  /// In en, this message translates to:
  /// **'Next item'**
  String get cvsNext;

  /// No description provided for @cvsZoomPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String cvsZoomPercent(int percent);

  /// No description provided for @cvsMinimap.
  ///
  /// In en, this message translates to:
  /// **'Overview map. Tap to move the view.'**
  String get cvsMinimap;

  /// No description provided for @cvsMoveLeft.
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get cvsMoveLeft;

  /// No description provided for @cvsMoveRight.
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get cvsMoveRight;

  /// No description provided for @cvsMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get cvsMoveUp;

  /// No description provided for @cvsMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get cvsMoveDown;

  /// No description provided for @cvsGrow.
  ///
  /// In en, this message translates to:
  /// **'Make bigger'**
  String get cvsGrow;

  /// No description provided for @cvsShrink.
  ///
  /// In en, this message translates to:
  /// **'Make smaller'**
  String get cvsShrink;

  /// No description provided for @cvsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get cvsOpen;

  /// No description provided for @cvsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cvsDelete;

  /// No description provided for @cvsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get cvsLoading;

  /// No description provided for @cvsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cvsRetry;

  /// No description provided for @mmapViewName.
  ///
  /// In en, this message translates to:
  /// **'Mind map'**
  String get mmapViewName;

  /// No description provided for @mmapCanvasLabel.
  ///
  /// In en, this message translates to:
  /// **'Mind map of your tasks'**
  String get mmapCanvasLabel;

  /// No description provided for @mmapRoot.
  ///
  /// In en, this message translates to:
  /// **'All tasks'**
  String get mmapRoot;

  /// No description provided for @mmapNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get mmapNoProject;

  /// No description provided for @mmapEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to map'**
  String get mmapEmptyTitle;

  /// No description provided for @mmapEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Tasks you add appear here as branches.'**
  String get mmapEmptyMessage;

  /// No description provided for @mmapErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The mind map did not load'**
  String get mmapErrorTitle;

  /// No description provided for @mmapSummary.
  ///
  /// In en, this message translates to:
  /// **'{nodes, plural, one{1 node} other{{nodes} nodes}}, {links, plural, one{1 link} other{{links} links}}'**
  String mmapSummary(int nodes, int links);

  /// No description provided for @mmapNodeRoot.
  ///
  /// In en, this message translates to:
  /// **'{title}, all tasks'**
  String mmapNodeRoot(String title);

  /// No description provided for @mmapNodeProject.
  ///
  /// In en, this message translates to:
  /// **'Project {title}'**
  String mmapNodeProject(String title);

  /// No description provided for @mmapNodeTask.
  ///
  /// In en, this message translates to:
  /// **'Task {title}'**
  String mmapNodeTask(String title);

  /// No description provided for @mmapNodeItem.
  ///
  /// In en, this message translates to:
  /// **'Checklist item {title}'**
  String mmapNodeItem(String title);

  /// No description provided for @mmapNodeItemDone.
  ///
  /// In en, this message translates to:
  /// **'Checklist item {title}, done'**
  String mmapNodeItemDone(String title);

  /// No description provided for @mmapNodeExpanded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 child shown} other{{count} children shown}}'**
  String mmapNodeExpanded(int count);

  /// No description provided for @mmapNodeCollapsed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 child hidden} other{{count} children hidden}}'**
  String mmapNodeCollapsed(int count);

  /// No description provided for @mmapExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get mmapExpand;

  /// No description provided for @mmapCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get mmapCollapse;

  /// No description provided for @mmapAddChild.
  ///
  /// In en, this message translates to:
  /// **'Add child'**
  String get mmapAddChild;

  /// No description provided for @mmapAddChildTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a task here'**
  String get mmapAddChildTitle;

  /// No description provided for @mmapAddChildHint.
  ///
  /// In en, this message translates to:
  /// **'Task name'**
  String get mmapAddChildHint;

  /// No description provided for @mmapCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get mmapCancel;

  /// No description provided for @mmapClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get mmapClear;

  /// No description provided for @mmapMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to…'**
  String get mmapMoveTo;

  /// No description provided for @mmapMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move {title} under'**
  String mmapMoveTitle(String title);

  /// No description provided for @mmapMoveSearch.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get mmapMoveSearch;

  /// No description provided for @mmapMoveNone.
  ///
  /// In en, this message translates to:
  /// **'No parent (top level)'**
  String get mmapMoveNone;

  /// No description provided for @mmapMoveNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No task matches.'**
  String get mmapMoveNoMatch;

  /// No description provided for @mmapPickNodeFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a node first.'**
  String get mmapPickNodeFirst;

  /// No description provided for @mmapPickTaskFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a task first.'**
  String get mmapPickTaskFirst;

  /// No description provided for @mmapMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved {title}'**
  String mmapMoved(String title);

  /// No description provided for @mmapCycleRefused.
  ///
  /// In en, this message translates to:
  /// **'{title} cannot go there: it would sit under itself.'**
  String mmapCycleRefused(String title);

  /// No description provided for @mmapRelationsFailed.
  ///
  /// In en, this message translates to:
  /// **'Parent links could not be loaded. Tasks are shown without them.'**
  String get mmapRelationsFailed;

  /// No description provided for @mmapSaveImage.
  ///
  /// In en, this message translates to:
  /// **'Save as image'**
  String get mmapSaveImage;

  /// No description provided for @mmapSaveImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the mind map as an image'**
  String get mmapSaveImageTitle;

  /// No description provided for @mmapImageName.
  ///
  /// In en, this message translates to:
  /// **'mind-map.png'**
  String get mmapImageName;

  /// No description provided for @mmapImageSaved.
  ///
  /// In en, this message translates to:
  /// **'Image saved.'**
  String get mmapImageSaved;

  /// No description provided for @mmapImageFailed.
  ///
  /// In en, this message translates to:
  /// **'The image could not be saved.'**
  String get mmapImageFailed;

  /// No description provided for @depgTitle.
  ///
  /// In en, this message translates to:
  /// **'Dependencies'**
  String get depgTitle;

  /// No description provided for @depgProjectsLink.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get depgProjectsLink;

  /// No description provided for @depgProjectButton.
  ///
  /// In en, this message translates to:
  /// **'Project: {name}'**
  String depgProjectButton(String name);

  /// No description provided for @depgProjectMenu.
  ///
  /// In en, this message translates to:
  /// **'Choose a project'**
  String get depgProjectMenu;

  /// No description provided for @depgNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get depgNoProject;

  /// No description provided for @depgNoTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'No tasks here'**
  String get depgNoTasksTitle;

  /// No description provided for @depgNoTasksMessage.
  ///
  /// In en, this message translates to:
  /// **'Add tasks to this project, then say which ones wait for others.'**
  String get depgNoTasksMessage;

  /// No description provided for @depgEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No dependencies defined'**
  String get depgEmptyTitle;

  /// No description provided for @depgEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'A dependency says one task cannot start before another is done. Add one to see the order and the critical path.'**
  String get depgEmptyMessage;

  /// No description provided for @depgAdd.
  ///
  /// In en, this message translates to:
  /// **'Add dependency'**
  String get depgAdd;

  /// No description provided for @depgLinksFailed.
  ///
  /// In en, this message translates to:
  /// **'Dependency links could not be loaded.'**
  String get depgLinksFailed;

  /// No description provided for @depgCycleTitle.
  ///
  /// In en, this message translates to:
  /// **'Circular dependency'**
  String get depgCycleTitle;

  /// No description provided for @depgCycleMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 loop of tasks wait for each other, so no order is possible:} other{{count} loops of tasks wait for each other, so no order is possible:}}'**
  String depgCycleMessage(int count);

  /// No description provided for @depgCritical.
  ///
  /// In en, this message translates to:
  /// **'Show critical path'**
  String get depgCritical;

  /// No description provided for @depgCriticalSummary.
  ///
  /// In en, this message translates to:
  /// **'Longest chain: {count, plural, one{1 task} other{{count} tasks}}, {days, plural, one{1 day} other{{days} days}}.'**
  String depgCriticalSummary(int count, int days);

  /// No description provided for @depgCanvasLabel.
  ///
  /// In en, this message translates to:
  /// **'Dependency graph'**
  String get depgCanvasLabel;

  /// No description provided for @depgErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The graph did not load'**
  String get depgErrorTitle;

  /// No description provided for @depgSummary.
  ///
  /// In en, this message translates to:
  /// **'{nodes, plural, one{1 task} other{{nodes} tasks}}, {links, plural, one{1 dependency} other{{links} dependencies}}'**
  String depgSummary(int nodes, int links);

  /// No description provided for @depgNodeLabel.
  ///
  /// In en, this message translates to:
  /// **'{title}, {status}'**
  String depgNodeLabel(String title, String status);

  /// No description provided for @depgNodeBlockedBy.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{waits for 1 task} other{waits for {count} tasks}}'**
  String depgNodeBlockedBy(int count);

  /// No description provided for @depgNodeBlocks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{blocks 1 task} other{blocks {count} tasks}}'**
  String depgNodeBlocks(int count);

  /// No description provided for @depgNodeCyclic.
  ///
  /// In en, this message translates to:
  /// **'part of a circular dependency'**
  String get depgNodeCyclic;

  /// No description provided for @depgNodeCritical.
  ///
  /// In en, this message translates to:
  /// **'on the critical path'**
  String get depgNodeCritical;

  /// No description provided for @depgStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get depgStatusCompleted;

  /// No description provided for @depgStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get depgStatusInProgress;

  /// No description provided for @depgStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get depgStatusPending;

  /// No description provided for @depgStatusNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get depgStatusNotStarted;

  /// No description provided for @depgStatusOnHold.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get depgStatusOnHold;

  /// No description provided for @depgStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get depgStatusCancelled;

  /// No description provided for @depgBlockedByHeading.
  ///
  /// In en, this message translates to:
  /// **'Waits for'**
  String get depgBlockedByHeading;

  /// No description provided for @depgBlocksHeading.
  ///
  /// In en, this message translates to:
  /// **'Blocks'**
  String get depgBlocksHeading;

  /// No description provided for @depgNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get depgNone;

  /// No description provided for @depgRemoveLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove dependency on {title}'**
  String depgRemoveLabel(String title);

  /// No description provided for @depgOpenTask.
  ///
  /// In en, this message translates to:
  /// **'Open task'**
  String get depgOpenTask;

  /// No description provided for @depgPickBlocked.
  ///
  /// In en, this message translates to:
  /// **'Which task has to wait?'**
  String get depgPickBlocked;

  /// No description provided for @depgPickBlocker.
  ///
  /// In en, this message translates to:
  /// **'What does {title} wait for?'**
  String depgPickBlocker(String title);

  /// No description provided for @depgSearch.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get depgSearch;

  /// No description provided for @depgClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get depgClearSearch;

  /// No description provided for @depgNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No task matches.'**
  String get depgNoMatch;

  /// No description provided for @depgAdded.
  ///
  /// In en, this message translates to:
  /// **'{blocked} now waits for {blocker}.'**
  String depgAdded(String blocked, String blocker);

  /// No description provided for @depgRemoved.
  ///
  /// In en, this message translates to:
  /// **'{blocked} no longer waits for {blocker}.'**
  String depgRemoved(String blocked, String blocker);

  /// No description provided for @depgCycleRefused.
  ///
  /// In en, this message translates to:
  /// **'{blocked} cannot wait for {blocker}: {blocker} already waits for it, directly or through other tasks.'**
  String depgCycleRefused(String blocked, String blocker);

  /// No description provided for @depgSameTask.
  ///
  /// In en, this message translates to:
  /// **'A task cannot wait for itself.'**
  String get depgSameTask;

  /// No description provided for @depgRefused.
  ///
  /// In en, this message translates to:
  /// **'That dependency could not be added.'**
  String get depgRefused;

  /// No description provided for @wbTitle.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard'**
  String get wbTitle;

  /// No description provided for @wbUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled board'**
  String get wbUntitled;

  /// No description provided for @wbBoardsLink.
  ///
  /// In en, this message translates to:
  /// **'All boards'**
  String get wbBoardsLink;

  /// No description provided for @wbNewBoard.
  ///
  /// In en, this message translates to:
  /// **'New board'**
  String get wbNewBoard;

  /// No description provided for @wbNewBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'New whiteboard'**
  String get wbNewBoardTitle;

  /// No description provided for @wbBoardNameHint.
  ///
  /// In en, this message translates to:
  /// **'Board name'**
  String get wbBoardNameHint;

  /// No description provided for @wbCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get wbCreate;

  /// No description provided for @wbCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get wbCancel;

  /// No description provided for @wbSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get wbSave;

  /// No description provided for @wbEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited {date}'**
  String wbEdited(String date);

  /// No description provided for @wbFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'No whiteboards yet'**
  String get wbFirstTitle;

  /// No description provided for @wbFirstMessage.
  ///
  /// In en, this message translates to:
  /// **'A whiteboard holds notes, shapes, drawings and cards that point at your tasks. Make one to think something through.'**
  String get wbFirstMessage;

  /// No description provided for @wbGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This board is gone'**
  String get wbGoneTitle;

  /// No description provided for @wbGoneMessage.
  ///
  /// In en, this message translates to:
  /// **'It was deleted, perhaps on another device. Go back to the list of boards.'**
  String get wbGoneMessage;

  /// No description provided for @wbCanvasLabel.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard'**
  String get wbCanvasLabel;

  /// No description provided for @wbEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'An empty board'**
  String get wbEmptyTitle;

  /// No description provided for @wbEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add a note, a shape or a task card from the buttons above.'**
  String get wbEmptyMessage;

  /// No description provided for @wbErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The board did not load'**
  String get wbErrorTitle;

  /// No description provided for @wbSummary.
  ///
  /// In en, this message translates to:
  /// **'{elements, plural, one{1 element} other{{elements} elements}}, {links, plural, one{1 connector} other{{links} connectors}}'**
  String wbSummary(int elements, int links);

  /// No description provided for @wbKindSticky.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get wbKindSticky;

  /// No description provided for @wbKindText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get wbKindText;

  /// No description provided for @wbKindRectangle.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get wbKindRectangle;

  /// No description provided for @wbKindRounded.
  ///
  /// In en, this message translates to:
  /// **'Rounded box'**
  String get wbKindRounded;

  /// No description provided for @wbKindEllipse.
  ///
  /// In en, this message translates to:
  /// **'Ellipse'**
  String get wbKindEllipse;

  /// No description provided for @wbKindDiamond.
  ///
  /// In en, this message translates to:
  /// **'Diamond'**
  String get wbKindDiamond;

  /// No description provided for @wbKindFrame.
  ///
  /// In en, this message translates to:
  /// **'Frame'**
  String get wbKindFrame;

  /// No description provided for @wbKindStroke.
  ///
  /// In en, this message translates to:
  /// **'Drawing'**
  String get wbKindStroke;

  /// No description provided for @wbKindConnector.
  ///
  /// In en, this message translates to:
  /// **'Connector'**
  String get wbKindConnector;

  /// No description provided for @wbKindCard.
  ///
  /// In en, this message translates to:
  /// **'Task card'**
  String get wbKindCard;

  /// No description provided for @wbAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get wbAddNote;

  /// No description provided for @wbAddText.
  ///
  /// In en, this message translates to:
  /// **'Add text'**
  String get wbAddText;

  /// No description provided for @wbAddShape.
  ///
  /// In en, this message translates to:
  /// **'Add shape'**
  String get wbAddShape;

  /// No description provided for @wbLinkTask.
  ///
  /// In en, this message translates to:
  /// **'Link a task'**
  String get wbLinkTask;

  /// No description provided for @wbConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect to…'**
  String get wbConnect;

  /// No description provided for @wbPenOn.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get wbPenOn;

  /// No description provided for @wbPenOff.
  ///
  /// In en, this message translates to:
  /// **'Stop drawing'**
  String get wbPenOff;

  /// No description provided for @wbColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get wbColour;

  /// No description provided for @wbToneNeutral.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get wbToneNeutral;

  /// No description provided for @wbToneGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get wbToneGreen;

  /// No description provided for @wbToneYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get wbToneYellow;

  /// No description provided for @wbToneBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get wbToneBlue;

  /// No description provided for @wbToneRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get wbToneRed;

  /// No description provided for @wbFront.
  ///
  /// In en, this message translates to:
  /// **'Bring to front'**
  String get wbFront;

  /// No description provided for @wbBack.
  ///
  /// In en, this message translates to:
  /// **'Send to back'**
  String get wbBack;

  /// No description provided for @wbDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get wbDuplicate;

  /// No description provided for @wbDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get wbDelete;

  /// No description provided for @wbUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get wbUndo;

  /// No description provided for @wbRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get wbRedo;

  /// No description provided for @wbPickFirst.
  ///
  /// In en, this message translates to:
  /// **'Select something on the board first.'**
  String get wbPickFirst;

  /// No description provided for @wbSaveImage.
  ///
  /// In en, this message translates to:
  /// **'Save as image'**
  String get wbSaveImage;

  /// No description provided for @wbSaveImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the whiteboard as an image'**
  String get wbSaveImageTitle;

  /// No description provided for @wbImageName.
  ///
  /// In en, this message translates to:
  /// **'whiteboard.png'**
  String get wbImageName;

  /// No description provided for @wbImageSaved.
  ///
  /// In en, this message translates to:
  /// **'Image saved.'**
  String get wbImageSaved;

  /// No description provided for @wbImageFailed.
  ///
  /// In en, this message translates to:
  /// **'The image could not be saved.'**
  String get wbImageFailed;

  /// No description provided for @wbSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get wbSaving;

  /// No description provided for @wbSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved just now'**
  String get wbSaved;

  /// No description provided for @wbNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved. Your change is kept here.'**
  String get wbNotSaved;

  /// No description provided for @wbRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get wbRetry;

  /// No description provided for @wbSaveFailedToast.
  ///
  /// In en, this message translates to:
  /// **'That change could not be saved.'**
  String get wbSaveFailedToast;

  /// No description provided for @wbChangedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'That was changed somewhere else first. Your change was not applied.'**
  String get wbChangedElsewhere;

  /// No description provided for @wbHistoryRefused.
  ///
  /// In en, this message translates to:
  /// **'That step was skipped: the item was changed since.'**
  String get wbHistoryRefused;

  /// No description provided for @wbEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {kind}'**
  String wbEditTitle(String kind);

  /// No description provided for @wbTextHint.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get wbTextHint;

  /// No description provided for @wbConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect {from} to'**
  String wbConnectTitle(String from);

  /// No description provided for @wbConnectNone.
  ///
  /// In en, this message translates to:
  /// **'There is nothing else on the board to connect to.'**
  String get wbConnectNone;

  /// No description provided for @wbLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link a task'**
  String get wbLinkTitle;

  /// No description provided for @wbSearchTasks.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get wbSearchTasks;

  /// No description provided for @wbClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get wbClearSearch;

  /// No description provided for @wbNoTask.
  ///
  /// In en, this message translates to:
  /// **'No task matches.'**
  String get wbNoTask;

  /// No description provided for @wbTaskGone.
  ///
  /// In en, this message translates to:
  /// **'Task not found'**
  String get wbTaskGone;

  /// No description provided for @wbMoveUndo.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get wbMoveUndo;

  /// No description provided for @wbResizeUndo.
  ///
  /// In en, this message translates to:
  /// **'Resize'**
  String get wbResizeUndo;

  /// No description provided for @wbEditUndo.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get wbEditUndo;

  /// No description provided for @wbDuplicateUndo.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get wbDuplicateUndo;

  /// No description provided for @kgrTitle.
  ///
  /// In en, this message translates to:
  /// **'Knowledge graph'**
  String get kgrTitle;

  /// No description provided for @kgrNotesLink.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get kgrNotesLink;

  /// No description provided for @kgrEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes to connect yet'**
  String get kgrEmptyTitle;

  /// No description provided for @kgrEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Write a few notes and link them to each other, to tags or to tasks. The graph draws itself from those links.'**
  String get kgrEmptyMessage;

  /// No description provided for @kgrCanvasLabel.
  ///
  /// In en, this message translates to:
  /// **'Knowledge graph'**
  String get kgrCanvasLabel;

  /// No description provided for @kgrNothingTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show'**
  String get kgrNothingTitle;

  /// No description provided for @kgrNothingMessage.
  ///
  /// In en, this message translates to:
  /// **'Turn notes or tasks back on, or show everything.'**
  String get kgrNothingMessage;

  /// No description provided for @kgrErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The graph did not load'**
  String get kgrErrorTitle;

  /// No description provided for @kgrSummary.
  ///
  /// In en, this message translates to:
  /// **'{nodes, plural, one{1 node} other{{nodes} nodes}}, {links, plural, one{1 link} other{{links} links}}, {orphans, plural, one{1 without links} other{{orphans} without links}}'**
  String kgrSummary(int nodes, int links, int orphans);

  /// No description provided for @kgrNodeNote.
  ///
  /// In en, this message translates to:
  /// **'Note {title}, {count, plural, one{1 link} other{{count} links}}'**
  String kgrNodeNote(int count, String title);

  /// No description provided for @kgrNodeTask.
  ///
  /// In en, this message translates to:
  /// **'Task {title}, {count, plural, one{1 link} other{{count} links}}'**
  String kgrNodeTask(int count, String title);

  /// No description provided for @kgrSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Find a note or task'**
  String get kgrSearchHint;

  /// No description provided for @kgrSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get kgrSearchClear;

  /// No description provided for @kgrFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get kgrFind;

  /// No description provided for @kgrClusterBy.
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get kgrClusterBy;

  /// No description provided for @kgrClusterButton.
  ///
  /// In en, this message translates to:
  /// **'Group: {cluster}'**
  String kgrClusterButton(String cluster);

  /// No description provided for @kgrClusterNone.
  ///
  /// In en, this message translates to:
  /// **'No grouping'**
  String get kgrClusterNone;

  /// No description provided for @kgrClusterTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get kgrClusterTag;

  /// No description provided for @kgrClusterFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get kgrClusterFolder;

  /// No description provided for @kgrShowNotes.
  ///
  /// In en, this message translates to:
  /// **'Show notes'**
  String get kgrShowNotes;

  /// No description provided for @kgrShowTasks.
  ///
  /// In en, this message translates to:
  /// **'Show tasks'**
  String get kgrShowTasks;

  /// No description provided for @kgrOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get kgrOpen;

  /// No description provided for @kgrNeighbours.
  ///
  /// In en, this message translates to:
  /// **'Show neighbours'**
  String get kgrNeighbours;

  /// No description provided for @kgrShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show everything'**
  String get kgrShowAll;

  /// No description provided for @kgrPickFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a note or task first.'**
  String get kgrPickFirst;

  /// No description provided for @kgrLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} nodes around the chosen one.'**
  String kgrLocalNote(int shown, int total);

  /// No description provided for @kgrLegend.
  ///
  /// In en, this message translates to:
  /// **'Lines show links in the text and to tasks, and notes that share a tag or a task. Dragging a node only moves it for now; the graph is drawn from your data.'**
  String get kgrLegend;

  /// No description provided for @anlTitle.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get anlTitle;

  /// No description provided for @anlSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Insights from your tasks, habits, focus time and goals.'**
  String get anlSubtitle;

  /// No description provided for @anlPeriodControl.
  ///
  /// In en, this message translates to:
  /// **'Time period'**
  String get anlPeriodControl;

  /// No description provided for @anlPeriod7d.
  ///
  /// In en, this message translates to:
  /// **'7D'**
  String get anlPeriod7d;

  /// No description provided for @anlPeriod30d.
  ///
  /// In en, this message translates to:
  /// **'30D'**
  String get anlPeriod30d;

  /// No description provided for @anlPeriod90d.
  ///
  /// In en, this message translates to:
  /// **'90D'**
  String get anlPeriod90d;

  /// No description provided for @anlPeriod1y.
  ///
  /// In en, this message translates to:
  /// **'1Y'**
  String get anlPeriod1y;

  /// No description provided for @anlPeriodCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get anlPeriodCustom;

  /// A period as two dates, for example Oct 3, 2026 to Nov 1, 2026.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String anlRange(DateTime start, DateTime end);

  /// A period as two short dates, for example Oct 3 to Oct 9.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String anlRangeShort(DateTime start, DateTime end);

  /// A short date without the year, for example Oct 3.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String anlDate(DateTime date);

  /// The week that starts on a date, for example Week of Oct 5.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}'**
  String anlWeekOf(DateTime date);

  /// A month and year, for example November 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String anlMonth(DateTime date);

  /// No description provided for @anlMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String anlMinutes(int minutes);

  /// No description provided for @anlHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String anlHoursMinutes(int hours, int minutes);

  /// No description provided for @anlHour.
  ///
  /// In en, this message translates to:
  /// **'{hour}:00'**
  String anlHour(int hour);

  /// No description provided for @anlCountPercent.
  ///
  /// In en, this message translates to:
  /// **'{count} ({percent}%)'**
  String anlCountPercent(int count, int percent);

  /// No description provided for @anlCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom period'**
  String get anlCustomTitle;

  /// No description provided for @anlCustomStart.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get anlCustomStart;

  /// No description provided for @anlCustomEnd.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get anlCustomEnd;

  /// No description provided for @anlCustomApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get anlCustomApply;

  /// No description provided for @anlCustomCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get anlCustomCancel;

  /// No description provided for @anlCustomInvalid.
  ///
  /// In en, this message translates to:
  /// **'The end date is before the start date.'**
  String get anlCustomInvalid;

  /// No description provided for @anlChooseCharts.
  ///
  /// In en, this message translates to:
  /// **'Choose charts'**
  String get anlChooseCharts;

  /// No description provided for @anlChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Charts to show'**
  String get anlChooseTitle;

  /// No description provided for @anlChooseBody.
  ///
  /// In en, this message translates to:
  /// **'Switch off the charts you do not need. The choice is kept on this device.'**
  String get anlChooseBody;

  /// No description provided for @anlChooseShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get anlChooseShowAll;

  /// No description provided for @anlChooseDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get anlChooseDone;

  /// No description provided for @anlAllHiddenTitle.
  ///
  /// In en, this message translates to:
  /// **'Every chart is hidden'**
  String get anlAllHiddenTitle;

  /// No description provided for @anlAllHiddenBody.
  ///
  /// In en, this message translates to:
  /// **'Show the charts again to see your analytics.'**
  String get anlAllHiddenBody;

  /// No description provided for @anlChartErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'{chart} could not be loaded'**
  String anlChartErrorTitle(String chart);

  /// No description provided for @anlChartErrorBody.
  ///
  /// In en, this message translates to:
  /// **'The other charts are not affected. Try again.'**
  String get anlChartErrorBody;

  /// No description provided for @anlNotEnoughTitle.
  ///
  /// In en, this message translates to:
  /// **'Not enough data yet'**
  String get anlNotEnoughTitle;

  /// No description provided for @anlNotEnoughNeeds.
  ///
  /// In en, this message translates to:
  /// **'This needs {needs}.'**
  String anlNotEnoughNeeds(String needs);

  /// No description provided for @anlShowNumbers.
  ///
  /// In en, this message translates to:
  /// **'Show the numbers'**
  String get anlShowNumbers;

  /// No description provided for @anlHideNumbers.
  ///
  /// In en, this message translates to:
  /// **'Hide the numbers'**
  String get anlHideNumbers;

  /// No description provided for @anlScoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Productivity score'**
  String get anlScoreTitle;

  /// No description provided for @anlScoreValue.
  ///
  /// In en, this message translates to:
  /// **'{score} out of 100'**
  String anlScoreValue(int score);

  /// No description provided for @anlScorePartCompletion.
  ///
  /// In en, this message translates to:
  /// **'Completion {percent}%'**
  String anlScorePartCompletion(int percent);

  /// No description provided for @anlScorePartOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time {percent}%'**
  String anlScorePartOnTime(int percent);

  /// No description provided for @anlScorePartFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus days {percent}%'**
  String anlScorePartFocus(int percent);

  /// No description provided for @anlScoreUp.
  ///
  /// In en, this message translates to:
  /// **'Up {points} points on the previous {days, plural, =1{day} other{{days} days}}'**
  String anlScoreUp(int points, int days);

  /// No description provided for @anlScoreDown.
  ///
  /// In en, this message translates to:
  /// **'Down {points} points on the previous {days, plural, =1{day} other{{days} days}}'**
  String anlScoreDown(int points, int days);

  /// No description provided for @anlScoreSame.
  ///
  /// In en, this message translates to:
  /// **'The same as the previous {days, plural, =1{day} other{{days} days}}'**
  String anlScoreSame(int days);

  /// No description provided for @anlScoreNoBase.
  ///
  /// In en, this message translates to:
  /// **'No score for the previous {days, plural, =1{day} other{{days} days}} to compare with'**
  String anlScoreNoBase(int days);

  /// No description provided for @anlNeedsScore.
  ///
  /// In en, this message translates to:
  /// **'tasks created or completed, or focus sessions, in this period'**
  String get anlNeedsScore;

  /// No description provided for @anlDeltaUp.
  ///
  /// In en, this message translates to:
  /// **'Up {percent}% on the previous {days, plural, =1{day} other{{days} days}}'**
  String anlDeltaUp(int percent, int days);

  /// No description provided for @anlDeltaDown.
  ///
  /// In en, this message translates to:
  /// **'Down {percent}% on the previous {days, plural, =1{day} other{{days} days}}'**
  String anlDeltaDown(int percent, int days);

  /// No description provided for @anlDeltaSame.
  ///
  /// In en, this message translates to:
  /// **'The same as the previous {days, plural, =1{day} other{{days} days}}'**
  String anlDeltaSame(int days);

  /// No description provided for @anlDeltaNoBase.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the previous {days, plural, =1{day} other{{days} days}} to compare with'**
  String anlDeltaNoBase(int days);

  /// No description provided for @anlFigCompleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed'**
  String get anlFigCompleted;

  /// No description provided for @anlFigRate.
  ///
  /// In en, this message translates to:
  /// **'Completion rate'**
  String get anlFigRate;

  /// No description provided for @anlFigRateNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs a task created in this period'**
  String get anlFigRateNeeds;

  /// No description provided for @anlFigFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get anlFigFocus;

  /// No description provided for @anlFigHabits.
  ///
  /// In en, this message translates to:
  /// **'Habit consistency'**
  String get anlFigHabits;

  /// No description provided for @anlFigHabitsNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs a scheduled habit day in this period'**
  String get anlFigHabitsNeeds;

  /// No description provided for @anlFigStreak.
  ///
  /// In en, this message translates to:
  /// **'Active streak'**
  String get anlFigStreak;

  /// No description provided for @anlFigNone.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get anlFigNone;

  /// No description provided for @anlFigDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String anlFigDays(int days);

  /// No description provided for @anlFigLongest.
  ///
  /// In en, this message translates to:
  /// **'Longest {days, plural, =1{1 day} other{{days} days}}'**
  String anlFigLongest(int days);

  /// No description provided for @anlTrendTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks created and completed'**
  String get anlTrendTitle;

  /// No description provided for @anlVelocityTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly velocity'**
  String get anlVelocityTitle;

  /// No description provided for @anlVelocitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed per week, last 12 weeks'**
  String get anlVelocitySubtitle;

  /// No description provided for @anlStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks by status'**
  String get anlStatusTitle;

  /// No description provided for @anlPriorityTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks by priority'**
  String get anlPriorityTitle;

  /// No description provided for @anlTimePriorityTitle.
  ///
  /// In en, this message translates to:
  /// **'Time per priority'**
  String get anlTimePriorityTitle;

  /// No description provided for @anlTimePrioritySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Average time spent per task'**
  String get anlTimePrioritySubtitle;

  /// No description provided for @anlEstimatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Estimates against time spent'**
  String get anlEstimatesTitle;

  /// No description provided for @anlHeatTitle.
  ///
  /// In en, this message translates to:
  /// **'When you finish tasks'**
  String get anlHeatTitle;

  /// No description provided for @anlHeatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Completions by weekday and hour of the day'**
  String get anlHeatSubtitle;

  /// No description provided for @anlBurndownTitle.
  ///
  /// In en, this message translates to:
  /// **'Open tasks'**
  String get anlBurndownTitle;

  /// No description provided for @anlBurndownSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open tasks at the end of each day'**
  String get anlBurndownSubtitle;

  /// No description provided for @anlTimeProjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Time per project'**
  String get anlTimeProjectTitle;

  /// No description provided for @anlTimeAreaTitle.
  ///
  /// In en, this message translates to:
  /// **'Time per area'**
  String get anlTimeAreaTitle;

  /// No description provided for @anlFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get anlFocusTitle;

  /// No description provided for @anlHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habit completion'**
  String get anlHabitsTitle;

  /// No description provided for @anlMoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Mood and productivity'**
  String get anlMoodTitle;

  /// No description provided for @anlMoodSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One point per day with a mood log'**
  String get anlMoodSubtitle;

  /// No description provided for @anlGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal progress'**
  String get anlGoalsTitle;

  /// No description provided for @anlMonthlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly report: {month}'**
  String anlMonthlyTitle(String month);

  /// No description provided for @anlMonthlyChooserName.
  ///
  /// In en, this message translates to:
  /// **'Monthly report'**
  String get anlMonthlyChooserName;

  /// No description provided for @anlNeedsTrend.
  ///
  /// In en, this message translates to:
  /// **'tasks created or completed in at least two separate parts of this period'**
  String get anlNeedsTrend;

  /// No description provided for @anlNeedsVelocity.
  ///
  /// In en, this message translates to:
  /// **'at least one task completed in the last 12 weeks'**
  String get anlNeedsVelocity;

  /// No description provided for @anlNeedsStatus.
  ///
  /// In en, this message translates to:
  /// **'at least one task created, due or completed in this period'**
  String get anlNeedsStatus;

  /// No description provided for @anlNeedsPriority.
  ///
  /// In en, this message translates to:
  /// **'at least one task with a priority in this period'**
  String get anlNeedsPriority;

  /// No description provided for @anlNeedsTimePriority.
  ///
  /// In en, this message translates to:
  /// **'time tracked on tasks that have a priority'**
  String get anlNeedsTimePriority;

  /// No description provided for @anlNeedsEstimates.
  ///
  /// In en, this message translates to:
  /// **'tasks with both an estimate and tracked time'**
  String get anlNeedsEstimates;

  /// No description provided for @anlNeedsHeat.
  ///
  /// In en, this message translates to:
  /// **'at least 5 completed tasks with a recorded time of day'**
  String get anlNeedsHeat;

  /// No description provided for @anlNeedsBurndown.
  ///
  /// In en, this message translates to:
  /// **'at least one open task in this period'**
  String get anlNeedsBurndown;

  /// No description provided for @anlNeedsTimeProject.
  ///
  /// In en, this message translates to:
  /// **'tracked time in this period that is assigned to a project'**
  String get anlNeedsTimeProject;

  /// No description provided for @anlNeedsTimeArea.
  ///
  /// In en, this message translates to:
  /// **'tracked time in this period that is assigned to an area'**
  String get anlNeedsTimeArea;

  /// No description provided for @anlNeedsFocus.
  ///
  /// In en, this message translates to:
  /// **'at least one finished focus session in this period'**
  String get anlNeedsFocus;

  /// No description provided for @anlNeedsHabits.
  ///
  /// In en, this message translates to:
  /// **'at least one scheduled habit day in this period'**
  String get anlNeedsHabits;

  /// No description provided for @anlNeedsMood.
  ///
  /// In en, this message translates to:
  /// **'at least 3 days with a mood log and either focus time or a completed task'**
  String get anlNeedsMood;

  /// No description provided for @anlNeedsGoals.
  ///
  /// In en, this message translates to:
  /// **'a goal with a key result, in a quarter that has started'**
  String get anlNeedsGoals;

  /// No description provided for @anlNeedsMonthly.
  ///
  /// In en, this message translates to:
  /// **'some activity in {month}'**
  String anlNeedsMonthly(String month);

  /// No description provided for @anlLegendCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get anlLegendCreated;

  /// No description provided for @anlLegendCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get anlLegendCompleted;

  /// No description provided for @anlLegendRemaining.
  ///
  /// In en, this message translates to:
  /// **'Open tasks'**
  String get anlLegendRemaining;

  /// No description provided for @anlLegendIdeal.
  ///
  /// In en, this message translates to:
  /// **'Ideal pace'**
  String get anlLegendIdeal;

  /// No description provided for @anlLegendOver.
  ///
  /// In en, this message translates to:
  /// **'Took longer than estimated'**
  String get anlLegendOver;

  /// No description provided for @anlLegendOnTrack.
  ///
  /// In en, this message translates to:
  /// **'About as estimated'**
  String get anlLegendOnTrack;

  /// No description provided for @anlLegendUnder.
  ///
  /// In en, this message translates to:
  /// **'Faster than estimated'**
  String get anlLegendUnder;

  /// No description provided for @anlNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get anlNoProject;

  /// No description provided for @anlNoArea.
  ///
  /// In en, this message translates to:
  /// **'No area'**
  String get anlNoArea;

  /// No description provided for @anlHabitGone.
  ///
  /// In en, this message translates to:
  /// **'A deleted habit'**
  String get anlHabitGone;

  /// No description provided for @anlTrendSummary.
  ///
  /// In en, this message translates to:
  /// **'Created {created} and completed {completed} tasks. Of the tasks created in this period, {rate}% are completed.'**
  String anlTrendSummary(int created, int completed, int rate);

  /// No description provided for @anlTrendRow.
  ///
  /// In en, this message translates to:
  /// **'{created} created, {completed} completed'**
  String anlTrendRow(int created, int completed);

  /// No description provided for @anlVelocitySummary.
  ///
  /// In en, this message translates to:
  /// **'An average of {average} tasks a week; {current} so far this week.'**
  String anlVelocitySummary(String average, int current);

  /// No description provided for @anlStatusSummary.
  ///
  /// In en, this message translates to:
  /// **'{total} tasks: {breakdown}.'**
  String anlStatusSummary(int total, String breakdown);

  /// No description provided for @anlTimePriorityRow.
  ///
  /// In en, this message translates to:
  /// **'{average} on average, {count, plural, =1{1 task} other{{count} tasks}}'**
  String anlTimePriorityRow(String average, int count);

  /// No description provided for @anlEstimatesSummary.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{1 task} other{{total} tasks}} with an estimate: {estimated} planned, {spent} spent, accuracy {accuracy}%.'**
  String anlEstimatesSummary(
      int total, String estimated, String spent, int accuracy);

  /// No description provided for @anlEstimatesVariance.
  ///
  /// In en, this message translates to:
  /// **'Time spent against estimate'**
  String get anlEstimatesVariance;

  /// No description provided for @anlEstimatesNoVariance.
  ///
  /// In en, this message translates to:
  /// **'Exactly as estimated'**
  String get anlEstimatesNoVariance;

  /// No description provided for @anlEstimatesOver.
  ///
  /// In en, this message translates to:
  /// **'{time} over'**
  String anlEstimatesOver(String time);

  /// No description provided for @anlEstimatesUnder.
  ///
  /// In en, this message translates to:
  /// **'{time} under'**
  String anlEstimatesUnder(String time);

  /// No description provided for @anlHeatSummary.
  ///
  /// In en, this message translates to:
  /// **'{total} tasks completed. Most on {day}, around {hour}.'**
  String anlHeatSummary(int total, String day, String hour);

  /// No description provided for @anlBurndownSummary.
  ///
  /// In en, this message translates to:
  /// **'Open tasks went from {first} to {last} over the period.'**
  String anlBurndownSummary(int first, int last);

  /// No description provided for @anlBurndownRow.
  ///
  /// In en, this message translates to:
  /// **'{remaining} open, ideal {ideal}'**
  String anlBurndownRow(int remaining, int ideal);

  /// No description provided for @anlFocusSummary.
  ///
  /// In en, this message translates to:
  /// **'{total} of focus in {sessions, plural, =1{1 session} other{{sessions} sessions}} over {days, plural, =1{1 day} other{{days} days}}, {average} per session.'**
  String anlFocusSummary(String total, int sessions, int days, String average);

  /// No description provided for @anlFocusTotal.
  ///
  /// In en, this message translates to:
  /// **'Total focus time'**
  String get anlFocusTotal;

  /// No description provided for @anlFocusSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get anlFocusSessions;

  /// No description provided for @anlFocusActiveDays.
  ///
  /// In en, this message translates to:
  /// **'Days with focus'**
  String get anlFocusActiveDays;

  /// No description provided for @anlFocusAverageDay.
  ///
  /// In en, this message translates to:
  /// **'Average on a day with focus'**
  String get anlFocusAverageDay;

  /// No description provided for @anlFocusBestDay.
  ///
  /// In en, this message translates to:
  /// **'Best day'**
  String get anlFocusBestDay;

  /// No description provided for @anlFocusBestWeekday.
  ///
  /// In en, this message translates to:
  /// **'Best weekday'**
  String get anlFocusBestWeekday;

  /// No description provided for @anlHabitRow.
  ///
  /// In en, this message translates to:
  /// **'{percent}% ({done} of {eligible})'**
  String anlHabitRow(int percent, int done, int eligible);

  /// No description provided for @anlHabitsSummary.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of scheduled habit days done: {done} of {eligible}. Skipped days are left out.'**
  String anlHabitsSummary(int percent, int done, int eligible);

  /// No description provided for @anlMoodStrongPositive.
  ///
  /// In en, this message translates to:
  /// **'Mood and productivity rise together strongly'**
  String get anlMoodStrongPositive;

  /// No description provided for @anlMoodModeratePositive.
  ///
  /// In en, this message translates to:
  /// **'Mood and productivity tend to rise together'**
  String get anlMoodModeratePositive;

  /// No description provided for @anlMoodWeak.
  ///
  /// In en, this message translates to:
  /// **'Mood and productivity show little link'**
  String get anlMoodWeak;

  /// No description provided for @anlMoodModerateNegative.
  ///
  /// In en, this message translates to:
  /// **'Productivity tends to be higher on lower-mood days'**
  String get anlMoodModerateNegative;

  /// No description provided for @anlMoodStrongNegative.
  ///
  /// In en, this message translates to:
  /// **'Productivity is strongly higher on lower-mood days'**
  String get anlMoodStrongNegative;

  /// No description provided for @anlMoodSummary.
  ///
  /// In en, this message translates to:
  /// **'{strength} (correlation {r}) across {days, plural, =1{1 day} other{{days} days}}.'**
  String anlMoodSummary(String strength, String r, int days);

  /// No description provided for @anlMoodRow.
  ///
  /// In en, this message translates to:
  /// **'Mood {mood}, score {productivity} ({focus} focus, {tasks, plural, =1{1 task} other{{tasks} tasks}})'**
  String anlMoodRow(int mood, int productivity, String focus, int tasks);

  /// No description provided for @anlGoalOnTrack.
  ///
  /// In en, this message translates to:
  /// **'on track'**
  String get anlGoalOnTrack;

  /// No description provided for @anlGoalBehind.
  ///
  /// In en, this message translates to:
  /// **'behind'**
  String get anlGoalBehind;

  /// No description provided for @anlGoalRow.
  ///
  /// In en, this message translates to:
  /// **'{percent}%, {state}'**
  String anlGoalRow(int percent, String state);

  /// No description provided for @anlGoalDetail.
  ///
  /// In en, this message translates to:
  /// **'{progress}% done, {time}% of the time used, heading for {projected}%, {days, plural, =1{1 day} other{{days} days}} left'**
  String anlGoalDetail(int progress, int time, int projected, int days);

  /// No description provided for @anlMonthlyCreated.
  ///
  /// In en, this message translates to:
  /// **'Tasks created'**
  String get anlMonthlyCreated;

  /// No description provided for @anlMonthlyCompleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed'**
  String get anlMonthlyCompleted;

  /// No description provided for @anlMonthlyFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get anlMonthlyFocus;

  /// No description provided for @anlMonthlyFocusValue.
  ///
  /// In en, this message translates to:
  /// **'{time} in {sessions, plural, =1{1 session} other{{sessions} sessions}}'**
  String anlMonthlyFocusValue(String time, int sessions);

  /// No description provided for @anlMonthlyMood.
  ///
  /// In en, this message translates to:
  /// **'Average mood'**
  String get anlMonthlyMood;

  /// No description provided for @anlMonthlyMoodValue.
  ///
  /// In en, this message translates to:
  /// **'{average} over {days, plural, =1{1 day} other{{days} days}}'**
  String anlMonthlyMoodValue(String average, int days);

  /// No description provided for @anlMonthlyHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits done'**
  String get anlMonthlyHabits;

  /// No description provided for @anlMonthlyCategory.
  ///
  /// In en, this message translates to:
  /// **'Category: {category}'**
  String anlMonthlyCategory(String category);

  /// No description provided for @anlMonthlySummary.
  ///
  /// In en, this message translates to:
  /// **'{completed} tasks completed and {created} created.'**
  String anlMonthlySummary(int completed, int created);

  /// No description provided for @anlSpokenFigure.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String anlSpokenFigure(String label, String value);

  /// No description provided for @anlSpokenFigureNote.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}. {note}'**
  String anlSpokenFigureNote(String label, String value, String note);

  /// No description provided for @anlSpokenScore.
  ///
  /// In en, this message translates to:
  /// **'{title}: {score}. {parts}. {compare}'**
  String anlSpokenScore(
      String title, String score, String parts, String compare);

  /// No description provided for @anlActivityLink.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get anlActivityLink;

  /// No description provided for @anlPaletteCommand.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get anlPaletteCommand;

  /// No description provided for @actlogTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get actlogTitle;

  /// No description provided for @actlogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What you created, completed, changed, deleted and restored on this device.'**
  String get actlogSubtitle;

  /// No description provided for @actlogCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get actlogCreated;

  /// No description provided for @actlogCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get actlogCompleted;

  /// No description provided for @actlogUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get actlogUpdated;

  /// No description provided for @actlogDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get actlogDeleted;

  /// No description provided for @actlogRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored'**
  String get actlogRestored;

  /// No description provided for @actlogTypeTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get actlogTypeTask;

  /// No description provided for @actlogTypeHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get actlogTypeHabit;

  /// No description provided for @actlogTypeProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get actlogTypeProject;

  /// No description provided for @actlogTypeSprint.
  ///
  /// In en, this message translates to:
  /// **'Sprint'**
  String get actlogTypeSprint;

  /// No description provided for @actlogTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get actlogTypeOther;

  /// No description provided for @actlogRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'How far back'**
  String get actlogRangeLabel;

  /// No description provided for @actlogRange7.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get actlogRange7;

  /// No description provided for @actlogRange30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get actlogRange30;

  /// No description provided for @actlogRange90.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get actlogRange90;

  /// No description provided for @actlogRangeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get actlogRangeAll;

  /// No description provided for @actlogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get actlogSearchHint;

  /// No description provided for @actlogSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get actlogSearchClear;

  /// No description provided for @actlogChipCount.
  ///
  /// In en, this message translates to:
  /// **'{label} ({count})'**
  String actlogChipCount(String label, int count);

  /// No description provided for @actlogTotal.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =0{No entries} =1{1 entry} other{{total} entries}}'**
  String actlogTotal(int total);

  /// No description provided for @actlogEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No activity recorded'**
  String get actlogEmptyTitle;

  /// No description provided for @actlogEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'When you create, complete, change or delete a task, a line appears here.'**
  String get actlogEmptyBody;

  /// No description provided for @actlogEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Go to Tasks'**
  String get actlogEmptyAction;

  /// No description provided for @actlogNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No entries match'**
  String get actlogNoMatchTitle;

  /// No description provided for @actlogNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Change the filters or the search to see more.'**
  String get actlogNoMatchBody;

  /// No description provided for @actlogClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get actlogClearFilters;

  /// No description provided for @actlogTruncated.
  ///
  /// In en, this message translates to:
  /// **'Showing the newest {limit} entries. Choose a shorter range to see the rest.'**
  String actlogTruncated(int limit);

  /// No description provided for @actlogToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get actlogToday;

  /// No description provided for @actlogYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get actlogYesterday;

  /// A day heading with the weekday, for example Mon, Nov 2, 2026.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String actlogDay(DateTime date);

  /// No description provided for @actlogDayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String actlogDayCount(int count);

  /// No description provided for @actlogRow.
  ///
  /// In en, this message translates to:
  /// **'{action} · {type}'**
  String actlogRow(String action, String type);

  /// A time of day, for example 9:41 AM.
  ///
  /// In en, this message translates to:
  /// **'{time}'**
  String actlogTime(DateTime time);

  /// No description provided for @actlogUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get actlogUntitled;

  /// No description provided for @actlogGone.
  ///
  /// In en, this message translates to:
  /// **'No longer exists'**
  String get actlogGone;

  /// No description provided for @actlogSpoken.
  ///
  /// In en, this message translates to:
  /// **'{action} {type} {name}, {time}'**
  String actlogSpoken(String action, String type, String name, String time);

  /// No description provided for @actlogSpokenGone.
  ///
  /// In en, this message translates to:
  /// **'{action} {type} {name}, {time}. No longer exists.'**
  String actlogSpokenGone(String action, String type, String name, String time);

  /// No description provided for @actlogClearOld.
  ///
  /// In en, this message translates to:
  /// **'Clear old entries'**
  String get actlogClearOld;

  /// No description provided for @actlogClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear old entries'**
  String get actlogClearTitle;

  /// No description provided for @actlogClearBody.
  ///
  /// In en, this message translates to:
  /// **'Removes entries from the log. The tasks, habits and projects they mention are not touched. This cannot be undone.'**
  String get actlogClearBody;

  /// No description provided for @actlogClearAge.
  ///
  /// In en, this message translates to:
  /// **'Older than'**
  String get actlogClearAge;

  /// No description provided for @actlogClearDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String actlogClearDays(int days);

  /// The date is the cut-off day, for example Oct 3, 2026.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing is older than {date}.} =1{1 entry from before {date} will be removed.} other{{count} entries from before {date} will be removed.}}'**
  String actlogClearCount(int count, DateTime date);

  /// No description provided for @actlogClearNothing.
  ///
  /// In en, this message translates to:
  /// **'There are no entries that old.'**
  String get actlogClearNothing;

  /// No description provided for @actlogClearCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actlogClearCancel;

  /// No description provided for @actlogClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear entries'**
  String get actlogClearConfirm;

  /// No description provided for @actlogCleared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Cleared 1 entry.} other{Cleared {count} entries.}}'**
  String actlogCleared(int count);

  /// No description provided for @actlogPaletteCommand.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get actlogPaletteCommand;

  /// No description provided for @autoTitle.
  ///
  /// In en, this message translates to:
  /// **'Automations'**
  String get autoTitle;

  /// No description provided for @autoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Rules that act on your tasks for you, and reminders that fire on a schedule.'**
  String get autoSubtitle;

  /// No description provided for @autoPaletteCommand.
  ///
  /// In en, this message translates to:
  /// **'Automations'**
  String get autoPaletteCommand;

  /// No description provided for @autoTabsLabel.
  ///
  /// In en, this message translates to:
  /// **'Automation sections'**
  String get autoTabsLabel;

  /// No description provided for @autoTabRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get autoTabRules;

  /// No description provided for @autoTabScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get autoTabScheduled;

  /// No description provided for @autoTabLogs.
  ///
  /// In en, this message translates to:
  /// **'Run log'**
  String get autoTabLogs;

  /// No description provided for @autoCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get autoCancel;

  /// No description provided for @autoSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get autoSave;

  /// No description provided for @autoSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get autoSaving;

  /// No description provided for @autoNoOptions.
  ///
  /// In en, this message translates to:
  /// **'No options'**
  String get autoNoOptions;

  /// No description provided for @autoUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed rule'**
  String get autoUnnamed;

  /// No description provided for @autoSampleTask.
  ///
  /// In en, this message translates to:
  /// **'Sample task'**
  String get autoSampleTask;

  /// No description provided for @autoNotifyDefaultBody.
  ///
  /// In en, this message translates to:
  /// **'An automation rule ran.'**
  String get autoNotifyDefaultBody;

  /// No description provided for @autoTrigStatus.
  ///
  /// In en, this message translates to:
  /// **'A task changes status'**
  String get autoTrigStatus;

  /// No description provided for @autoTrigDue.
  ///
  /// In en, this message translates to:
  /// **'A due date arrives'**
  String get autoTrigDue;

  /// No description provided for @autoTrigDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'Some days before a due date'**
  String get autoTrigDaysBefore;

  /// No description provided for @autoTrigTime.
  ///
  /// In en, this message translates to:
  /// **'A time of day'**
  String get autoTrigTime;

  /// No description provided for @autoTrigCompleted.
  ///
  /// In en, this message translates to:
  /// **'A task is completed'**
  String get autoTrigCompleted;

  /// No description provided for @autoTrigCreated.
  ///
  /// In en, this message translates to:
  /// **'A task is created'**
  String get autoTrigCreated;

  /// No description provided for @autoActKindPriority.
  ///
  /// In en, this message translates to:
  /// **'Change the priority'**
  String get autoActKindPriority;

  /// No description provided for @autoActKindStatus.
  ///
  /// In en, this message translates to:
  /// **'Change the status'**
  String get autoActKindStatus;

  /// No description provided for @autoActKindTag.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get autoActKindTag;

  /// No description provided for @autoActKindNotify.
  ///
  /// In en, this message translates to:
  /// **'Send a notification'**
  String get autoActKindNotify;

  /// No description provided for @autoActKindCreate.
  ///
  /// In en, this message translates to:
  /// **'Create a task'**
  String get autoActKindCreate;

  /// No description provided for @autoActKindSection.
  ///
  /// In en, this message translates to:
  /// **'Move to a section'**
  String get autoActKindSection;

  /// No description provided for @autoActKindArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive the task'**
  String get autoActKindArchive;

  /// No description provided for @autoFieldPriority.
  ///
  /// In en, this message translates to:
  /// **'priority'**
  String get autoFieldPriority;

  /// No description provided for @autoFieldStatus.
  ///
  /// In en, this message translates to:
  /// **'status'**
  String get autoFieldStatus;

  /// No description provided for @autoFieldCategory.
  ///
  /// In en, this message translates to:
  /// **'category'**
  String get autoFieldCategory;

  /// No description provided for @autoFieldTags.
  ///
  /// In en, this message translates to:
  /// **'tags'**
  String get autoFieldTags;

  /// No description provided for @autoFieldDue.
  ///
  /// In en, this message translates to:
  /// **'due date'**
  String get autoFieldDue;

  /// No description provided for @autoFieldProject.
  ///
  /// In en, this message translates to:
  /// **'project'**
  String get autoFieldProject;

  /// No description provided for @autoFieldSection.
  ///
  /// In en, this message translates to:
  /// **'section'**
  String get autoFieldSection;

  /// No description provided for @autoFieldAssignee.
  ///
  /// In en, this message translates to:
  /// **'assignee'**
  String get autoFieldAssignee;

  /// No description provided for @autoOpIs.
  ///
  /// In en, this message translates to:
  /// **'is'**
  String get autoOpIs;

  /// No description provided for @autoOpIsNot.
  ///
  /// In en, this message translates to:
  /// **'is not'**
  String get autoOpIsNot;

  /// No description provided for @autoOpContains.
  ///
  /// In en, this message translates to:
  /// **'contains'**
  String get autoOpContains;

  /// No description provided for @autoOpBefore.
  ///
  /// In en, this message translates to:
  /// **'is before'**
  String get autoOpBefore;

  /// No description provided for @autoOpAfter.
  ///
  /// In en, this message translates to:
  /// **'is after'**
  String get autoOpAfter;

  /// No description provided for @autoOpEmpty.
  ///
  /// In en, this message translates to:
  /// **'is empty'**
  String get autoOpEmpty;

  /// No description provided for @autoOpNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'is set'**
  String get autoOpNotEmpty;

  /// No description provided for @autoAnyStatus.
  ///
  /// In en, this message translates to:
  /// **'Any status'**
  String get autoAnyStatus;

  /// No description provided for @autoDaysEvery.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get autoDaysEvery;

  /// No description provided for @autoDaysWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Every weekday'**
  String get autoDaysWeekdays;

  /// No description provided for @autoDaysWeekend.
  ///
  /// In en, this message translates to:
  /// **'Every weekend'**
  String get autoDaysWeekend;

  /// No description provided for @autoDaysList.
  ///
  /// In en, this message translates to:
  /// **'Every {days}'**
  String autoDaysList(String days);

  /// No description provided for @autoSumStatusAny.
  ///
  /// In en, this message translates to:
  /// **'When a task\'s status changes'**
  String get autoSumStatusAny;

  /// No description provided for @autoSumStatusFrom.
  ///
  /// In en, this message translates to:
  /// **'When a task\'s status changes from {from}'**
  String autoSumStatusFrom(String from);

  /// No description provided for @autoSumStatusTo.
  ///
  /// In en, this message translates to:
  /// **'When a task\'s status changes to {to}'**
  String autoSumStatusTo(String to);

  /// No description provided for @autoSumStatusFromTo.
  ///
  /// In en, this message translates to:
  /// **'When a task\'s status changes from {from} to {to}'**
  String autoSumStatusFromTo(String from, String to);

  /// No description provided for @autoSumDue.
  ///
  /// In en, this message translates to:
  /// **'When a task\'s due date arrives'**
  String get autoSumDue;

  /// No description provided for @autoSumDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'When a task is due in {days, plural, =1{1 day} other{{days} days}}'**
  String autoSumDaysBefore(int days);

  /// No description provided for @autoSumTime.
  ///
  /// In en, this message translates to:
  /// **'{days} at {time}'**
  String autoSumTime(String days, String time);

  /// No description provided for @autoSumCompleted.
  ///
  /// In en, this message translates to:
  /// **'When a task is completed'**
  String get autoSumCompleted;

  /// No description provided for @autoSumCreated.
  ///
  /// In en, this message translates to:
  /// **'When a task is created'**
  String get autoSumCreated;

  /// No description provided for @autoCondIs.
  ///
  /// In en, this message translates to:
  /// **'{field} is {value}'**
  String autoCondIs(String field, String value);

  /// No description provided for @autoCondIsNot.
  ///
  /// In en, this message translates to:
  /// **'{field} is not {value}'**
  String autoCondIsNot(String field, String value);

  /// No description provided for @autoCondContains.
  ///
  /// In en, this message translates to:
  /// **'{field} contains {value}'**
  String autoCondContains(String field, String value);

  /// No description provided for @autoCondBefore.
  ///
  /// In en, this message translates to:
  /// **'{field} is before {value}'**
  String autoCondBefore(String field, String value);

  /// No description provided for @autoCondAfter.
  ///
  /// In en, this message translates to:
  /// **'{field} is after {value}'**
  String autoCondAfter(String field, String value);

  /// No description provided for @autoCondEmpty.
  ///
  /// In en, this message translates to:
  /// **'{field} is empty'**
  String autoCondEmpty(String field);

  /// No description provided for @autoCondSet.
  ///
  /// In en, this message translates to:
  /// **'{field} is set'**
  String autoCondSet(String field);

  /// No description provided for @autoCondTagsInclude.
  ///
  /// In en, this message translates to:
  /// **'tags include {value}'**
  String autoCondTagsInclude(String value);

  /// No description provided for @autoCondNoTags.
  ///
  /// In en, this message translates to:
  /// **'there are no tags'**
  String get autoCondNoTags;

  /// No description provided for @autoCondHasTags.
  ///
  /// In en, this message translates to:
  /// **'there are tags'**
  String get autoCondHasTags;

  /// No description provided for @autoValToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get autoValToday;

  /// No description provided for @autoValInDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{in 1 day} other{in {n} days}}'**
  String autoValInDays(int n);

  /// No description provided for @autoValDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day ago} other{{n} days ago}}'**
  String autoValDaysAgo(int n);

  /// No description provided for @autoActPriority.
  ///
  /// In en, this message translates to:
  /// **'set the priority to {value}'**
  String autoActPriority(String value);

  /// No description provided for @autoActStatus.
  ///
  /// In en, this message translates to:
  /// **'set the status to {value}'**
  String autoActStatus(String value);

  /// No description provided for @autoActTag.
  ///
  /// In en, this message translates to:
  /// **'add the tag \"{tag}\"'**
  String autoActTag(String tag);

  /// No description provided for @autoActNotify.
  ///
  /// In en, this message translates to:
  /// **'send a notification'**
  String get autoActNotify;

  /// No description provided for @autoActNotifyMessage.
  ///
  /// In en, this message translates to:
  /// **'send a notification saying \"{message}\"'**
  String autoActNotifyMessage(String message);

  /// No description provided for @autoActCreate.
  ///
  /// In en, this message translates to:
  /// **'create the task \"{title}\"'**
  String autoActCreate(String title);

  /// No description provided for @autoActCreateDue.
  ///
  /// In en, this message translates to:
  /// **'create the task \"{title}\" due in {days, plural, =1{1 day} other{{days} days}}'**
  String autoActCreateDue(String title, int days);

  /// No description provided for @autoActSection.
  ///
  /// In en, this message translates to:
  /// **'move it to a section'**
  String get autoActSection;

  /// No description provided for @autoActArchive.
  ///
  /// In en, this message translates to:
  /// **'archive it'**
  String get autoActArchive;

  /// No description provided for @autoNoActionYet.
  ///
  /// In en, this message translates to:
  /// **'(no action yet)'**
  String get autoNoActionYet;

  /// No description provided for @autoSumRule.
  ///
  /// In en, this message translates to:
  /// **'{trigger}, then {actions}.'**
  String autoSumRule(String trigger, String actions);

  /// No description provided for @autoSumRuleIf.
  ///
  /// In en, this message translates to:
  /// **'{trigger}, if {conditions}, then {actions}.'**
  String autoSumRuleIf(String trigger, String conditions, String actions);

  /// No description provided for @autoAndJoin.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get autoAndJoin;

  /// No description provided for @autoJoinLast.
  ///
  /// In en, this message translates to:
  /// **'{head} and {last}'**
  String autoJoinLast(String head, String last);

  /// No description provided for @autoIssueNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Give the rule a name.'**
  String get autoIssueNameEmpty;

  /// No description provided for @autoIssueNameLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the name to {max} characters.'**
  String autoIssueNameLong(int max);

  /// No description provided for @autoIssueNoActions.
  ///
  /// In en, this message translates to:
  /// **'Add at least one action.'**
  String get autoIssueNoActions;

  /// No description provided for @autoIssueTooManyActions.
  ///
  /// In en, this message translates to:
  /// **'A rule can have at most {max} actions.'**
  String autoIssueTooManyActions(int max);

  /// No description provided for @autoIssueTooManyConditions.
  ///
  /// In en, this message translates to:
  /// **'A rule can have at most {max} conditions.'**
  String autoIssueTooManyConditions(int max);

  /// No description provided for @autoIssueDays.
  ///
  /// In en, this message translates to:
  /// **'Choose a number of days between 1 and 365.'**
  String get autoIssueDays;

  /// No description provided for @autoIssueTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a time of day.'**
  String get autoIssueTime;

  /// No description provided for @autoIssueWeekday.
  ///
  /// In en, this message translates to:
  /// **'Weekdays are Monday to Sunday.'**
  String get autoIssueWeekday;

  /// No description provided for @autoIssueSameStatus.
  ///
  /// In en, this message translates to:
  /// **'From and to are the same status, so this would never change.'**
  String get autoIssueSameStatus;

  /// No description provided for @autoIssueTimeNeedsTask.
  ///
  /// In en, this message translates to:
  /// **'A time of day has no task, so it cannot change one. Use \"Create a task\" or \"Send a notification\".'**
  String get autoIssueTimeNeedsTask;

  /// No description provided for @autoIssueTimeConditions.
  ///
  /// In en, this message translates to:
  /// **'A time of day has no task to check, so it cannot have conditions.'**
  String get autoIssueTimeConditions;

  /// No description provided for @autoIssueOpNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'A condition uses a comparison that does not apply to its field.'**
  String get autoIssueOpNotAllowed;

  /// No description provided for @autoIssueValueMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter a value for the condition.'**
  String get autoIssueValueMissing;

  /// No description provided for @autoIssueValueInvalid.
  ///
  /// In en, this message translates to:
  /// **'A condition has a value that is not valid for its field.'**
  String get autoIssueValueInvalid;

  /// No description provided for @autoIssueActionParam.
  ///
  /// In en, this message translates to:
  /// **'An action is missing what it needs: a tag or a title.'**
  String get autoIssueActionParam;

  /// No description provided for @autoIssueDuplicate.
  ///
  /// In en, this message translates to:
  /// **'The same action appears twice.'**
  String get autoIssueDuplicate;

  /// No description provided for @autoIssueConflict.
  ///
  /// In en, this message translates to:
  /// **'Two actions set the same field to different values. The last one wins.'**
  String get autoIssueConflict;

  /// No description provided for @autoLoopSelfShort.
  ///
  /// In en, this message translates to:
  /// **'This rule can set itself off.'**
  String get autoLoopSelfShort;

  /// No description provided for @autoLoopCycleShort.
  ///
  /// In en, this message translates to:
  /// **'This rule can set off other rules that set it off again.'**
  String get autoLoopCycleShort;

  /// No description provided for @autoLoopTitle.
  ///
  /// In en, this message translates to:
  /// **'This rule could loop'**
  String get autoLoopTitle;

  /// No description provided for @autoLoopSelf.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" can set itself off: its action causes the event that starts it. It runs once and is stopped the second time, but it probably does not do what you intend.'**
  String autoLoopSelf(String name);

  /// No description provided for @autoLoopCycle.
  ///
  /// In en, this message translates to:
  /// **'These rules can set each other off in a circle: {names}. Each runs once and the chain is stopped, but the result depends on which runs first.'**
  String autoLoopCycle(String names);

  /// No description provided for @autoLoopAck.
  ///
  /// In en, this message translates to:
  /// **'I understand this rule can set itself off and want to save it anyway'**
  String get autoLoopAck;

  /// No description provided for @autoNeedAck.
  ///
  /// In en, this message translates to:
  /// **'Tick that you understand the loop warning to save.'**
  String get autoNeedAck;

  /// No description provided for @autoSkipDisabled.
  ///
  /// In en, this message translates to:
  /// **'The rule is switched off.'**
  String get autoSkipDisabled;

  /// No description provided for @autoSkipConditions.
  ///
  /// In en, this message translates to:
  /// **'The task does not meet the conditions.'**
  String get autoSkipConditions;

  /// No description provided for @autoSkipDepth.
  ///
  /// In en, this message translates to:
  /// **'Stopped: rules had already set each other off three times in a row.'**
  String get autoSkipDepth;

  /// No description provided for @autoSkipChain.
  ///
  /// In en, this message translates to:
  /// **'Stopped: this rule had already run in this chain, which is what a loop looks like.'**
  String get autoSkipChain;

  /// No description provided for @autoSkipEvent.
  ///
  /// In en, this message translates to:
  /// **'This rule already ran for this event.'**
  String get autoSkipEvent;

  /// No description provided for @autoSkipRuleRate.
  ///
  /// In en, this message translates to:
  /// **'This rule has run too often in a short time.'**
  String get autoSkipRuleRate;

  /// No description provided for @autoSkipRate.
  ///
  /// In en, this message translates to:
  /// **'Rules have run too often in a short time.'**
  String get autoSkipRate;

  /// No description provided for @autoSkipNoTask.
  ///
  /// In en, this message translates to:
  /// **'The event has no task for the rule to act on.'**
  String get autoSkipNoTask;

  /// No description provided for @autoHealthUnknown.
  ///
  /// In en, this message translates to:
  /// **'No runs yet'**
  String get autoHealthUnknown;

  /// No description provided for @autoHealthHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get autoHealthHealthy;

  /// No description provided for @autoHealthDegraded.
  ///
  /// In en, this message translates to:
  /// **'Some recent runs failed'**
  String get autoHealthDegraded;

  /// No description provided for @autoHealthFailing.
  ///
  /// In en, this message translates to:
  /// **'Failing'**
  String get autoHealthFailing;

  /// No description provided for @autoHealthLine.
  ///
  /// In en, this message translates to:
  /// **'Health: {health}'**
  String autoHealthLine(String health);

  /// No description provided for @autoStatusSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get autoStatusSuccess;

  /// No description provided for @autoStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get autoStatusFailed;

  /// No description provided for @autoNewRule.
  ///
  /// In en, this message translates to:
  /// **'New rule'**
  String get autoNewRule;

  /// No description provided for @autoEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No rules yet'**
  String get autoEmptyTitle;

  /// No description provided for @autoEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A rule watches for something in your tasks and does something about it, so you do not have to. For example, tag every completed task, or raise the priority of a task the day before it is due.'**
  String get autoEmptyBody;

  /// No description provided for @autoEmptyExamples.
  ///
  /// In en, this message translates to:
  /// **'Start from an example'**
  String get autoEmptyExamples;

  /// No description provided for @autoRulesCounts.
  ///
  /// In en, this message translates to:
  /// **'{active, plural, =1{1 rule on} other{{active} rules on}}, {failures, plural, =0{no failures in the last 7 days} =1{1 failure in the last 7 days} other{{failures} failures in the last 7 days}}'**
  String autoRulesCounts(int active, int failures);

  /// No description provided for @autoFailingTitle.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" keeps failing'**
  String autoFailingTitle(String name);

  /// No description provided for @autoFailingBody.
  ///
  /// In en, this message translates to:
  /// **'Its last three runs all failed. Look at the run log to see why, then fix or switch off the rule.'**
  String get autoFailingBody;

  /// No description provided for @autoViewLogs.
  ///
  /// In en, this message translates to:
  /// **'View the log'**
  String get autoViewLogs;

  /// No description provided for @autoColRule.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get autoColRule;

  /// No description provided for @autoColRuns.
  ///
  /// In en, this message translates to:
  /// **'Runs'**
  String get autoColRuns;

  /// No description provided for @autoColLastRun.
  ///
  /// In en, this message translates to:
  /// **'Last run'**
  String get autoColLastRun;

  /// No description provided for @autoColHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get autoColHealth;

  /// No description provided for @autoNeverRan.
  ///
  /// In en, this message translates to:
  /// **'Never run'**
  String get autoNeverRan;

  /// Date and time of the last run, for example Nov 2, 9:41 AM.
  ///
  /// In en, this message translates to:
  /// **'{date} {time}, {status}'**
  String autoLastRun(DateTime date, DateTime time, String status);

  /// No description provided for @autoRunsLine.
  ///
  /// In en, this message translates to:
  /// **'Runs: {count}. Last run: {last}'**
  String autoRunsLine(int count, String last);

  /// No description provided for @autoTestRule.
  ///
  /// In en, this message translates to:
  /// **'Test {name}'**
  String autoTestRule(String name);

  /// No description provided for @autoEditRule.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String autoEditRule(String name);

  /// No description provided for @autoDuplicateRule.
  ///
  /// In en, this message translates to:
  /// **'Duplicate {name}'**
  String autoDuplicateRule(String name);

  /// No description provided for @autoMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move {name} up'**
  String autoMoveUp(String name);

  /// No description provided for @autoMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move {name} down'**
  String autoMoveDown(String name);

  /// No description provided for @autoLogsOf.
  ///
  /// In en, this message translates to:
  /// **'Run log of {name}'**
  String autoLogsOf(String name);

  /// No description provided for @autoDeleteRule.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String autoDeleteRule(String name);

  /// No description provided for @autoDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String autoDeleteTitle(String name);

  /// No description provided for @autoDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The rule stops running. Its run log stays. You can undo this for a short while.'**
  String get autoDeleteBody;

  /// No description provided for @autoDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get autoDeleteConfirm;

  /// No description provided for @autoDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\".'**
  String autoDeleted(String name);

  /// No description provided for @autoDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Copied \"{name}\". The copy is switched off until you turn it on.'**
  String autoDuplicated(String name);

  /// No description provided for @autoBuilderTitleNew.
  ///
  /// In en, this message translates to:
  /// **'New rule'**
  String get autoBuilderTitleNew;

  /// No description provided for @autoBuilderTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit rule'**
  String get autoBuilderTitleEdit;

  /// No description provided for @autoBuilderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose what starts the rule, what must be true, and what happens.'**
  String get autoBuilderSubtitle;

  /// No description provided for @autoBuilderGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This rule no longer exists'**
  String get autoBuilderGoneTitle;

  /// No description provided for @autoBuilderGoneBody.
  ///
  /// In en, this message translates to:
  /// **'It was deleted, possibly on another device.'**
  String get autoBuilderGoneBody;

  /// No description provided for @autoBuilderBack.
  ///
  /// In en, this message translates to:
  /// **'Back to automations'**
  String get autoBuilderBack;

  /// No description provided for @autoName.
  ///
  /// In en, this message translates to:
  /// **'Rule name'**
  String get autoName;

  /// No description provided for @autoNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Tag finished tasks'**
  String get autoNameHint;

  /// No description provided for @autoEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get autoEnabled;

  /// No description provided for @autoSecTrigger.
  ///
  /// In en, this message translates to:
  /// **'Trigger'**
  String get autoSecTrigger;

  /// No description provided for @autoSecTriggerHint.
  ///
  /// In en, this message translates to:
  /// **'Choose what event starts this rule.'**
  String get autoSecTriggerHint;

  /// No description provided for @autoSecConditions.
  ///
  /// In en, this message translates to:
  /// **'Conditions'**
  String get autoSecConditions;

  /// No description provided for @autoSecConditionsHint.
  ///
  /// In en, this message translates to:
  /// **'Only run when these are true. Optional.'**
  String get autoSecConditionsHint;

  /// No description provided for @autoSecActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get autoSecActions;

  /// No description provided for @autoSecActionsHint.
  ///
  /// In en, this message translates to:
  /// **'Choose what happens.'**
  String get autoSecActionsHint;

  /// No description provided for @autoSecReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get autoSecReview;

  /// No description provided for @autoStepLabel.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}: {name}'**
  String autoStepLabel(int step, int total, String name);

  /// No description provided for @autoStepBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get autoStepBack;

  /// No description provided for @autoStepNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get autoStepNext;

  /// No description provided for @autoTriggerEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get autoTriggerEvent;

  /// No description provided for @autoTrigFrom.
  ///
  /// In en, this message translates to:
  /// **'From status'**
  String get autoTrigFrom;

  /// No description provided for @autoTrigTo.
  ///
  /// In en, this message translates to:
  /// **'To status'**
  String get autoTrigTo;

  /// No description provided for @autoTrigDays.
  ///
  /// In en, this message translates to:
  /// **'Days before the due date'**
  String get autoTrigDays;

  /// No description provided for @autoTrigAt.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get autoTrigAt;

  /// No description provided for @autoTrigOnDays.
  ///
  /// In en, this message translates to:
  /// **'On these days'**
  String get autoTrigOnDays;

  /// No description provided for @autoTrigDaysHint.
  ///
  /// In en, this message translates to:
  /// **'No day chosen means every day.'**
  String get autoTrigDaysHint;

  /// No description provided for @autoTrigDueNote.
  ///
  /// In en, this message translates to:
  /// **'Runs on the day a task\'s due date arrives, for tasks that are still open.'**
  String get autoTrigDueNote;

  /// No description provided for @autoTrigCompletedNote.
  ///
  /// In en, this message translates to:
  /// **'Runs when a task is marked completed, wherever it was made.'**
  String get autoTrigCompletedNote;

  /// No description provided for @autoTrigCreatedNote.
  ///
  /// In en, this message translates to:
  /// **'Runs when a task is created on this device.'**
  String get autoTrigCreatedNote;

  /// No description provided for @autoCondNone.
  ///
  /// In en, this message translates to:
  /// **'No conditions: the rule runs for every task the trigger finds.'**
  String get autoCondNone;

  /// No description provided for @autoCondTimeNote.
  ///
  /// In en, this message translates to:
  /// **'A time of day has no task to check, so it cannot have conditions.'**
  String get autoCondTimeNote;

  /// No description provided for @autoCondAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a condition'**
  String get autoCondAdd;

  /// No description provided for @autoCondAnd.
  ///
  /// In en, this message translates to:
  /// **'AND'**
  String get autoCondAnd;

  /// No description provided for @autoCondField.
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get autoCondField;

  /// No description provided for @autoCondOperator.
  ///
  /// In en, this message translates to:
  /// **'Comparison'**
  String get autoCondOperator;

  /// No description provided for @autoCondValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get autoCondValue;

  /// No description provided for @autoCondRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this condition'**
  String get autoCondRemove;

  /// No description provided for @autoChooseProject.
  ///
  /// In en, this message translates to:
  /// **'Choose a project'**
  String get autoChooseProject;

  /// No description provided for @autoNoProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get autoNoProjects;

  /// No description provided for @autoValAheadOption.
  ///
  /// In en, this message translates to:
  /// **'In some days'**
  String get autoValAheadOption;

  /// No description provided for @autoValBehindOption.
  ///
  /// In en, this message translates to:
  /// **'Some days ago'**
  String get autoValBehindOption;

  /// No description provided for @autoValDateOption.
  ///
  /// In en, this message translates to:
  /// **'On a date'**
  String get autoValDateOption;

  /// No description provided for @autoValDays.
  ///
  /// In en, this message translates to:
  /// **'Number of days'**
  String get autoValDays;

  /// No description provided for @autoActAdd.
  ///
  /// In en, this message translates to:
  /// **'Add an action'**
  String get autoActAdd;

  /// No description provided for @autoActKind.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get autoActKind;

  /// No description provided for @autoActRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this action'**
  String get autoActRemove;

  /// No description provided for @autoActNoSections.
  ///
  /// In en, this message translates to:
  /// **'Moving to a section is not available: this version has no sections.'**
  String get autoActNoSections;

  /// No description provided for @autoActNeedsTask.
  ///
  /// In en, this message translates to:
  /// **'A time of day has no task to change.'**
  String get autoActNeedsTask;

  /// No description provided for @autoParamPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get autoParamPriority;

  /// No description provided for @autoParamStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get autoParamStatus;

  /// No description provided for @autoParamTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get autoParamTag;

  /// No description provided for @autoParamMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get autoParamMessage;

  /// No description provided for @autoParamMessageHint.
  ///
  /// In en, this message translates to:
  /// **'What the notification says'**
  String get autoParamMessageHint;

  /// No description provided for @autoParamTitle.
  ///
  /// In en, this message translates to:
  /// **'Title of the new task'**
  String get autoParamTitle;

  /// No description provided for @autoParamDueIn.
  ///
  /// In en, this message translates to:
  /// **'Due in days'**
  String get autoParamDueIn;

  /// No description provided for @autoParamDueInHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for no due date.'**
  String get autoParamDueInHint;

  /// No description provided for @autoSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Rule summary'**
  String get autoSummaryTitle;

  /// No description provided for @autoTestCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Test and validate'**
  String get autoTestCardTitle;

  /// No description provided for @autoTestCardBody.
  ///
  /// In en, this message translates to:
  /// **'See how many tasks the rule would act on, and what it would do for a sample event. Nothing is changed.'**
  String get autoTestCardBody;

  /// No description provided for @autoPreviewCount.
  ///
  /// In en, this message translates to:
  /// **'{considered, plural, =1{1 task fits} other{{considered} tasks fit}} the trigger right now; the rule would act on {matching}.'**
  String autoPreviewCount(int matching, int considered);

  /// No description provided for @autoPreviewTime.
  ///
  /// In en, this message translates to:
  /// **'A time of day has no task, so there is nothing to count.'**
  String get autoPreviewTime;

  /// No description provided for @autoTestButton.
  ///
  /// In en, this message translates to:
  /// **'Test the rule'**
  String get autoTestButton;

  /// No description provided for @autoTestNeedsValid.
  ///
  /// In en, this message translates to:
  /// **'Fix the problems with the rule first.'**
  String get autoTestNeedsValid;

  /// No description provided for @autoSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\".'**
  String autoSaved(String name);

  /// No description provided for @autoSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The rule could not be saved.'**
  String get autoSaveFailed;

  /// No description provided for @autoRecentRuns.
  ///
  /// In en, this message translates to:
  /// **'Recent runs'**
  String get autoRecentRuns;

  /// No description provided for @autoRecentNone.
  ///
  /// In en, this message translates to:
  /// **'This rule has not run yet.'**
  String get autoRecentNone;

  /// No description provided for @autoTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Test result'**
  String get autoTestTitle;

  /// No description provided for @autoTestClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get autoTestClose;

  /// No description provided for @autoTestEvent.
  ///
  /// In en, this message translates to:
  /// **'Test event: {trigger}, for the task \"{title}\".'**
  String autoTestEvent(String trigger, String title);

  /// No description provided for @autoTestEventTime.
  ///
  /// In en, this message translates to:
  /// **'Test event: {trigger}{day}.'**
  String autoTestEventTime(String trigger, String day);

  /// A weekday and date, for example Mon, Nov 2.
  ///
  /// In en, this message translates to:
  /// **' on {date}'**
  String autoTestOnDay(DateTime date);

  /// No description provided for @autoTestSynthetic.
  ///
  /// In en, this message translates to:
  /// **'You have no tasks, so a made-up sample task was used.'**
  String get autoTestSynthetic;

  /// No description provided for @autoTestWouldRun.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This event would run 1 action.} other{This event would run {count} actions.}}'**
  String autoTestWouldRun(int count);

  /// No description provided for @autoTestWouldNotRun.
  ///
  /// In en, this message translates to:
  /// **'This rule would not run for this event.'**
  String get autoTestWouldNotRun;

  /// No description provided for @autoTestThisRule.
  ///
  /// In en, this message translates to:
  /// **'This rule'**
  String get autoTestThisRule;

  /// No description provided for @autoTestChanged.
  ///
  /// In en, this message translates to:
  /// **'would change the task'**
  String get autoTestChanged;

  /// No description provided for @autoTestNoChange.
  ///
  /// In en, this message translates to:
  /// **'nothing to change'**
  String get autoTestNoChange;

  /// No description provided for @autoTestNotify.
  ///
  /// In en, this message translates to:
  /// **'would notify: {text}'**
  String autoTestNotify(String text);

  /// No description provided for @autoTestNotifyDefault.
  ///
  /// In en, this message translates to:
  /// **'would notify'**
  String get autoTestNotifyDefault;

  /// No description provided for @autoTestCreated.
  ///
  /// In en, this message translates to:
  /// **'would create \"{title}\"'**
  String autoTestCreated(String title);

  /// No description provided for @autoTestAlreadyCreated.
  ///
  /// In en, this message translates to:
  /// **'already created'**
  String get autoTestAlreadyCreated;

  /// No description provided for @autoTestLoopGuard.
  ///
  /// In en, this message translates to:
  /// **'Some rules were stopped to prevent a loop: they had already run in this chain.'**
  String get autoTestLoopGuard;

  /// No description provided for @autoTestTruncated.
  ///
  /// In en, this message translates to:
  /// **'The test stopped early because the chain of rules was very long.'**
  String get autoTestTruncated;

  /// No description provided for @autoTestNothingWritten.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed or sent.'**
  String get autoTestNothingWritten;

  /// No description provided for @autoLogDryRun.
  ///
  /// In en, this message translates to:
  /// **'Test run'**
  String get autoLogDryRun;

  /// No description provided for @autoLogNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing to change.'**
  String get autoLogNothing;

  /// No description provided for @autoLogAlready.
  ///
  /// In en, this message translates to:
  /// **'Already created.'**
  String get autoLogAlready;

  /// No description provided for @autoLogArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived the task.'**
  String get autoLogArchived;

  /// No description provided for @autoLogNotifyOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for TaskFlow, so the notification was not shown.'**
  String get autoLogNotifyOff;

  /// No description provided for @autoLogNoSections.
  ///
  /// In en, this message translates to:
  /// **'Moving to a section is not available in this version.'**
  String get autoLogNoSections;

  /// No description provided for @autoLogNotified.
  ///
  /// In en, this message translates to:
  /// **'Notified: {text}'**
  String autoLogNotified(String text);

  /// No description provided for @autoLogTagged.
  ///
  /// In en, this message translates to:
  /// **'Added the tag \"{tag}\".'**
  String autoLogTagged(String tag);

  /// No description provided for @autoLogCreated.
  ///
  /// In en, this message translates to:
  /// **'Created the task \"{title}\".'**
  String autoLogCreated(String title);

  /// No description provided for @autoLogPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority set to {value}.'**
  String autoLogPriority(String value);

  /// No description provided for @autoLogStatus.
  ///
  /// In en, this message translates to:
  /// **'Status set to {value}.'**
  String autoLogStatus(String value);

  /// No description provided for @autoLogFailed.
  ///
  /// In en, this message translates to:
  /// **'The action could not run.'**
  String get autoLogFailed;

  /// No description provided for @autoPrimaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Where scheduled triggers and time rules run'**
  String get autoPrimaryTitle;

  /// No description provided for @autoPrimaryToggle.
  ///
  /// In en, this message translates to:
  /// **'Run them on this device'**
  String get autoPrimaryToggle;

  /// No description provided for @autoPrimaryOn.
  ///
  /// In en, this message translates to:
  /// **'This is the automation device: it runs rules with a time, due dates, and scheduled triggers while TaskFlow is open. Only one of your devices should.'**
  String get autoPrimaryOn;

  /// No description provided for @autoPrimaryOff.
  ///
  /// In en, this message translates to:
  /// **'Another device runs rules with a time and scheduled triggers. They will not fire here.'**
  String get autoPrimaryOff;

  /// No description provided for @autoOpenOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'They fire only while TaskFlow is open on that device.'**
  String get autoOpenOnlyNote;

  /// No description provided for @autoNotifyOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off'**
  String get autoNotifyOffTitle;

  /// No description provided for @autoNotifyOffBody.
  ///
  /// In en, this message translates to:
  /// **'Triggers and notification actions cannot show anything until notifications are allowed for TaskFlow.'**
  String get autoNotifyOffBody;

  /// No description provided for @autoNotifyOffAction.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get autoNotifyOffAction;

  /// No description provided for @autoSchedNew.
  ///
  /// In en, this message translates to:
  /// **'New scheduled trigger'**
  String get autoSchedNew;

  /// No description provided for @autoSchedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No scheduled triggers'**
  String get autoSchedEmptyTitle;

  /// No description provided for @autoSchedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A scheduled trigger shows a message at a time you choose, every day or on the days you pick. For example, a review reminder at 17:00 on weekdays.'**
  String get autoSchedEmptyBody;

  /// No description provided for @autoSchedWhen.
  ///
  /// In en, this message translates to:
  /// **'{frequency} at {time}'**
  String autoSchedWhen(String frequency, String time);

  /// No description provided for @autoSchedNeverFired.
  ///
  /// In en, this message translates to:
  /// **'Has not fired on this device'**
  String get autoSchedNeverFired;

  /// A date, for example Nov 2, 2026.
  ///
  /// In en, this message translates to:
  /// **'Last fired on this device: {date}'**
  String autoSchedLastFired(DateTime date);

  /// No description provided for @autoSchedNotHere.
  ///
  /// In en, this message translates to:
  /// **'Does not fire on this device: another device runs scheduled triggers.'**
  String get autoSchedNotHere;

  /// No description provided for @autoSchedNoPermission.
  ///
  /// In en, this message translates to:
  /// **'Cannot show its message: notifications are turned off for TaskFlow.'**
  String get autoSchedNoPermission;

  /// No description provided for @autoSchedTest.
  ///
  /// In en, this message translates to:
  /// **'Test {name} now'**
  String autoSchedTest(String name);

  /// No description provided for @autoSchedEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String autoSchedEdit(String name);

  /// No description provided for @autoSchedDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String autoSchedDelete(String name);

  /// No description provided for @autoSchedDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String autoSchedDeleteTitle(String name);

  /// No description provided for @autoSchedDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It stops firing. You can undo this for a short while.'**
  String get autoSchedDeleteBody;

  /// No description provided for @autoSchedDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\".'**
  String autoSchedDeleted(String name);

  /// No description provided for @autoSchedTested.
  ///
  /// In en, this message translates to:
  /// **'Test notification sent.'**
  String get autoSchedTested;

  /// No description provided for @autoSchedTestFailed.
  ///
  /// In en, this message translates to:
  /// **'The notification could not be sent.'**
  String get autoSchedTestFailed;

  /// No description provided for @autoSchedFormNew.
  ///
  /// In en, this message translates to:
  /// **'New scheduled trigger'**
  String get autoSchedFormNew;

  /// No description provided for @autoSchedFormEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit scheduled trigger'**
  String get autoSchedFormEdit;

  /// No description provided for @autoSchedTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get autoSchedTime;

  /// No description provided for @autoSchedFrequency.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get autoSchedFrequency;

  /// No description provided for @autoSchedChosen.
  ///
  /// In en, this message translates to:
  /// **'On chosen days'**
  String get autoSchedChosen;

  /// No description provided for @autoSchedMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get autoSchedMessage;

  /// No description provided for @autoSchedMessageHint.
  ///
  /// In en, this message translates to:
  /// **'What the notification says'**
  String get autoSchedMessageHint;

  /// No description provided for @autoSchedNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the trigger a name.'**
  String get autoSchedNameRequired;

  /// No description provided for @autoSchedDaysRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day.'**
  String get autoSchedDaysRequired;

  /// No description provided for @autoLogsRule.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get autoLogsRule;

  /// No description provided for @autoLogsAllRules.
  ///
  /// In en, this message translates to:
  /// **'All rules'**
  String get autoLogsAllRules;

  /// No description provided for @autoLogsStatus.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get autoLogsStatus;

  /// No description provided for @autoLogsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get autoLogsAll;

  /// No description provided for @autoLogsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear old entries'**
  String get autoLogsClear;

  /// No description provided for @autoLogsExport.
  ///
  /// In en, this message translates to:
  /// **'Export log'**
  String get autoLogsExport;

  /// No description provided for @autoLogsExportName.
  ///
  /// In en, this message translates to:
  /// **'automation-log.csv'**
  String get autoLogsExportName;

  /// No description provided for @autoLogsExportNothing.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to export.'**
  String get autoLogsExportNothing;

  /// No description provided for @autoLogsExported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Exported 1 entry.} other{Exported {count} entries.}}'**
  String autoLogsExported(int count);

  /// No description provided for @autoLogsExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The log could not be exported.'**
  String get autoLogsExportFailed;

  /// No description provided for @autoLogsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No automation has run yet'**
  String get autoLogsEmptyTitle;

  /// No description provided for @autoLogsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'When a rule runs, what it did is listed here.'**
  String get autoLogsEmptyBody;

  /// No description provided for @autoLogsNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No entries match'**
  String get autoLogsNoMatchTitle;

  /// No description provided for @autoLogsNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Change the rule or the result to see more.'**
  String get autoLogsNoMatchBody;

  /// No description provided for @autoLogsClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get autoLogsClearFilters;

  /// No description provided for @autoLogsTruncated.
  ///
  /// In en, this message translates to:
  /// **'Showing the newest {shown} of {total} entries. Choose a rule to see fewer.'**
  String autoLogsTruncated(int shown, int total);

  /// No description provided for @autoLogTask.
  ///
  /// In en, this message translates to:
  /// **'Task: {title}'**
  String autoLogTask(String title);

  /// No description provided for @autoLogTaskGone.
  ///
  /// In en, this message translates to:
  /// **'The task no longer exists'**
  String get autoLogTaskGone;

  /// Date and time of a log entry, for example Nov 2, 9:41 AM.
  ///
  /// In en, this message translates to:
  /// **'{date} {time}'**
  String autoLogTime(DateTime date, DateTime time);

  /// No description provided for @autoLogsClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear old entries'**
  String get autoLogsClearTitle;

  /// No description provided for @autoLogsClearBody.
  ///
  /// In en, this message translates to:
  /// **'Removes older entries from the run log. The last week is always kept, because rules read recent runs to avoid running twice. This cannot be undone.'**
  String get autoLogsClearBody;

  /// No description provided for @autoLogsClearAge.
  ///
  /// In en, this message translates to:
  /// **'Older than'**
  String get autoLogsClearAge;

  /// No description provided for @autoLogsClearDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String autoLogsClearDays(int days);

  /// No description provided for @autoLogsClearCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No entries are that old.} =1{1 entry will be removed.} other{{count} entries will be removed.}}'**
  String autoLogsClearCount(int count);

  /// No description provided for @autoLogsClearNothing.
  ///
  /// In en, this message translates to:
  /// **'There are no entries that old.'**
  String get autoLogsClearNothing;

  /// No description provided for @autoLogsClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear entries'**
  String get autoLogsClearConfirm;

  /// No description provided for @autoLogsCleared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Cleared 1 entry.} other{Cleared {count} entries.}}'**
  String autoLogsCleared(int count);

  /// No description provided for @autoCsvTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get autoCsvTime;

  /// No description provided for @autoCsvRule.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get autoCsvRule;

  /// No description provided for @autoCsvStatus.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get autoCsvStatus;

  /// No description provided for @autoCsvMessage.
  ///
  /// In en, this message translates to:
  /// **'What happened'**
  String get autoCsvMessage;

  /// No description provided for @autoCsvTask.
  ///
  /// In en, this message translates to:
  /// **'Task id'**
  String get autoCsvTask;

  /// No description provided for @autoTplTagDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag finished tasks'**
  String get autoTplTagDoneTitle;

  /// No description provided for @autoTplTagDoneBody.
  ///
  /// In en, this message translates to:
  /// **'When a task is completed, add a tag to it.'**
  String get autoTplTagDoneBody;

  /// No description provided for @autoTplTagDoneTag.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get autoTplTagDoneTag;

  /// No description provided for @autoTplDueTitle.
  ///
  /// In en, this message translates to:
  /// **'Raise the priority the day before'**
  String get autoTplDueTitle;

  /// No description provided for @autoTplDueBody.
  ///
  /// In en, this message translates to:
  /// **'One day before a task is due, make it very high priority.'**
  String get autoTplDueBody;

  /// No description provided for @autoTplReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review reminder'**
  String get autoTplReviewTitle;

  /// No description provided for @autoTplReviewBody.
  ///
  /// In en, this message translates to:
  /// **'On weekdays at 17:00, remind me to look over the day.'**
  String get autoTplReviewBody;

  /// No description provided for @autoTplReviewMessage.
  ///
  /// In en, this message translates to:
  /// **'Review your day'**
  String get autoTplReviewMessage;

  /// No description provided for @autoTplFollowTitle.
  ///
  /// In en, this message translates to:
  /// **'Follow up on completion'**
  String get autoTplFollowTitle;

  /// No description provided for @autoTplFollowBody.
  ///
  /// In en, this message translates to:
  /// **'When a task is completed, create a follow-up task due in a week.'**
  String get autoTplFollowBody;

  /// No description provided for @autoTplFollowTask.
  ///
  /// In en, this message translates to:
  /// **'Follow up'**
  String get autoTplFollowTask;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
