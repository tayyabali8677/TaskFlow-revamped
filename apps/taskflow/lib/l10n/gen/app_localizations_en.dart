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
  String get todayTitle => 'Today';

  @override
  String get todayOverdue => 'Overdue';

  @override
  String get todayDueToday => 'Due today';

  @override
  String get todayEmptyNew =>
      'No tasks yet. Add your first task to see it here.';

  @override
  String get todayEmptyNothingDue => 'Nothing is due today.';

  @override
  String get todayAllDone => 'Everything due has been done.';

  @override
  String get todayLoadError => 'Today could not be loaded.';

  @override
  String get placeholderComingSoon => 'This area arrives in a later phase.';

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
}
