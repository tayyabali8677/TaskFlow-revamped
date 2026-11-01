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

  /// No description provided for @shellSearchDisabledReason.
  ///
  /// In en, this message translates to:
  /// **'Search arrives in a later phase'**
  String get shellSearchDisabledReason;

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
  /// **'{count, plural, =1{1 task} other{{count} tasks}}'**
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

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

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
