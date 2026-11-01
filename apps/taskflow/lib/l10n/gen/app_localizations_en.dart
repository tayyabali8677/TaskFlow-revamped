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
  String get navMoreSheetTitle => 'More destinations';

  @override
  String get shellSearchHint => 'Search tasks, notes, projects';

  @override
  String get shellSearchClear => 'Clear search';

  @override
  String get shellSearchDisabledReason => 'Search arrives in a later phase';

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
      one: '1 task',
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
  String routeNotFoundBody(String location) {
    return 'There is no page at $location.';
  }

  @override
  String get commonClose => 'Close';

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
  String get undoAction => 'Undo';

  @override
  String get undoFailed => 'That change could not be undone.';

  @override
  String get tasksDetailTitle => 'Task';

  @override
  String get projectsDetailTitle => 'Project';

  @override
  String get areasTitle => 'Areas';

  @override
  String get tagsTitle => 'Tags';

  @override
  String get recurrenceTitle => 'Recurring tasks';

  @override
  String get searchPaletteTitle => 'Search and commands';

  @override
  String get searchPaletteBody =>
      'Search and commands arrive in a later phase.';
}
