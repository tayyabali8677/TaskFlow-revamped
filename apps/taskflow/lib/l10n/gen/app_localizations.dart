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
  /// **'The database could not be opened. Nothing was changed. The technical message is below.'**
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

  /// Error toast when the closure behind an Undo button throws.
  ///
  /// In en, this message translates to:
  /// **'That change could not be undone.'**
  String get undoFailed;

  /// No description provided for @tasksDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get tasksDetailTitle;

  /// No description provided for @projectsDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get projectsDetailTitle;

  /// No description provided for @areasTitle.
  ///
  /// In en, this message translates to:
  /// **'Areas'**
  String get areasTitle;

  /// No description provided for @tagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsTitle;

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

  /// No description provided for @searchPaletteTitle.
  ///
  /// In en, this message translates to:
  /// **'Search and commands'**
  String get searchPaletteTitle;

  /// No description provided for @searchPaletteBody.
  ///
  /// In en, this message translates to:
  /// **'Search and commands arrive in a later phase.'**
  String get searchPaletteBody;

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
