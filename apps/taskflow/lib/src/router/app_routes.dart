/// Typed locations for every P1 route.
///
/// Screens and tests never build a path by string concatenation: they make an
/// [AppRoute] and call `go` / `push` on it. The same classes parse a
/// `GoRouterState` back into typed values, so a path parameter is decoded in
/// exactly one place.
///
/// Route table (all inside the one shell, see `app_router.dart`):
///
/// | Location            | Route class          | Shell branch |
/// |---------------------|----------------------|--------------|
/// | `/tasks?view&project&tag` | [TasksRoute]   | Tasks        |
/// | `/tasks/:id`        | [TaskDetailRoute]    | Tasks        |
/// | `/recurrence`       | [RecurrenceRoute]    | Tasks        |
/// | `/eisenhower`       | [EisenhowerRoute]    | Tasks        |
/// | `/logbook`          | [LogbookRoute]       | Tasks        |
/// | `/schedule`         | [ScheduleRoute]      | Tasks        |
/// | `/daily`            | [DailyNoteRoute]     | Notes        |
/// | `/sprints`          | [SprintsRoute]       | Projects     |
/// | `/activity`         | [ActivityRoute]      | Analytics    |
/// | `/automations`, `/automations/rule/:id` | [AutomationsRoute], [RuleBuilderRoute] | Automations |
/// | `/student`          | [StudentRoute]       | Projects     |
/// | `/habits/:id`       | [HabitDetailRoute]   | Habits       |
/// | `/routine`          | [RoutineRoute]       | Habits       |
/// | `/goals`           | [GoalsRoute]         | Habits       |
/// | `/milestones`      | [MilestonesRoute]    | Projects     |
/// | `/wellness`, `/wellness/{mood,sleep,gratitude,water,report}` | [WellnessRoute], [MoodRoute], [SleepRoute], [GratitudeRoute], [WaterStepsRoute], [WellbeingReportRoute] | Habits |
/// | `/ritual?kind`      | [RitualRoute]        | Today        |
/// | `/weekly-review?week` | [WeeklyReviewRoute] | Today       |
/// | `/calendar?view&date` | [CalendarRoute]    | Calendar     |
/// | `/plan?date`        | [PlanRoute]          | Calendar     |
/// | `/plan/energy`      | [EnergyZonesRoute]   | Calendar     |
/// | `/focus?task`       | [FocusRoute]         | Focus        |
/// | `/focus/history`   | [FocusHistoryRoute]  | Focus        |
/// | `/focus/sound`     | [FocusSoundRoute]    | Focus        |
/// | `/focus/blocker`   | [FocusBlockerRoute]  | Focus        |
/// | `/inbox`            | [InboxRoute]         | Inbox        |
/// | `/projects`         | [ProjectsRoute]      | Projects     |
/// | `/projects/:id`     | [ProjectDetailRoute] | Projects     |
/// | `/areas`, `/areas/:id` | [AreasRoute]      | Projects     |
/// | `/tags`             | [TagsRoute]          | Projects     |
/// | `/notes`, `/notes/:id` | [NotesRoute], [NoteDetailRoute] | Notes |
/// | `/reading`          | [ReadingRoute]       | Notes        |
/// | `/templates?kind`   | [TemplatesRoute]     | Tasks        |
/// | `/rpg`, `/rpg/{collection,program,achievements,seasons,records}` | [RpgRoute] | Habits |
/// | `/finance`          | [FinanceRoute]       | Finance      |
/// | `/finance/transactions?account` | [FinanceTransactionsRoute] | Finance |
/// | `/finance/accounts` | [FinanceAccountsRoute] | Finance    |
/// | `/finance/transfers` | [FinanceTransfersRoute] | Finance   |
/// | `/finance/budgets` | [FinanceBudgetsRoute] | Finance     |
/// | `/finance/goals` | [FinanceSavingsRoute] | Finance       |
/// | `/finance/debts` | [FinanceDebtsRoute] | Finance         |
/// | `/finance/debts/:id` | [FinanceDebtRoute] | Finance       |
/// | `/finance/receipts` | [FinanceReceiptsRoute] | Finance    |
/// | `/finance/statements?account&month` | [FinanceStatementsRoute] | Finance |
/// | `/finance/analytics` | [FinanceAnalyticsRoute] | Finance   |
/// | `/calendar/heatmap` | [CalendarHeatmapRoute] | Calendar     |
/// | `/search?q=`        | [SearchRoute]        | none (full screen) |
///
/// Areas and tags organise projects and tasks but are not among the twelve
/// destinations (app scaffold spec section 3), so they live in the branch of
/// the destination they organise; the sidebar highlights that destination.
///
/// The command palette and quick capture are overlays, not routes: see
/// `features/capture` and `features/search`.
library;

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_domain/tf_domain.dart';

/// Path of the Tasks list, also the base of the detail route.
const String tasksPath = '/tasks';
const String inboxPath = '/inbox';
const String projectsPath = '/projects';
const String areasPath = '/areas';
const String tagsPath = '/tags';
const String recurrencePath = '/recurrence';
const String eisenhowerPath = '/eisenhower';
const String logbookPath = '/logbook';
const String schedulePath = '/schedule';
const String dailyNotePath = '/daily';
const String sprintsPath = '/sprints';
const String activityPath = '/activity';
const String automationsPath = '/automations';
const String studentPath = '/student';
const String calendarPath = '/calendar';
const String calendarHeatmapPath = '/calendar/heatmap';
const String planPath = '/plan';
const String energyZonesPath = '/plan/energy';
const String habitsPath = '/habits';
const String routinePath = '/routine';
const String focusPath = '/focus';
const String focusHistoryPath = '/focus/history';
const String focusSoundPath = '/focus/sound';
const String focusBlockerPath = '/focus/blocker';
const String wellnessPath = '/wellness';
const String goalsPath = '/goals';
const String milestonesPath = '/milestones';
const String ritualPath = '/ritual';
const String weeklyReviewPath = '/weekly-review';
const String searchPath = '/search';
const String notesPath = '/notes';
const String readingPath = '/reading';
const String templatesPath = '/templates';
const String financePath = '/finance';
const String financeStatementsPath = '/finance/statements';
const String financeAnalyticsPath = '/finance/analytics';
const String rpgPath = '/rpg';
const String roadmapPath = '/roadmap';
const String dependenciesPath = '/dependencies';
const String whiteboardPath = '/whiteboard';
const String knowledgeGraphPath = '/knowledge-graph';

/// Relative paths (under [financePath]) of the finance sections.
const String financeTransactionsSegment = 'transactions';
const String financeAccountsSegment = 'accounts';
const String financeTransfersSegment = 'transfers';
const String financeBudgetsSegment = 'budgets';
const String financeSavingsSegment = 'goals';
const String financeDebtsSegment = 'debts';
const String financeReceiptsSegment = 'receipts';
const String financeStatementsSegment = 'statements';
const String financeAnalyticsSegment = 'analytics';

/// Relative path (under [calendarPath]) of the year heatmap.
const String calendarHeatmapSegment = 'heatmap';

/// Relative paths (under [wellnessPath]) of the wellness sub-sections.
const String moodSegment = 'mood';
const String sleepSegment = 'sleep';
const String gratitudeSegment = 'gratitude';
const String waterSegment = 'water';
const String reportSegment = 'report';

/// Name of the `:id` parameter of every detail route.
const String idParam = 'id';

/// A typed location. [location] is a complete, encoded router location.
sealed class AppRoute {
  const AppRoute();

  String get location;

  void go(BuildContext context) => context.go(location);

  Future<T?> push<T extends Object?>(BuildContext context) =>
      context.push<T>(location);

  @override
  bool operator ==(Object other) =>
      other is AppRoute &&
      other.runtimeType == runtimeType &&
      other.location == location;

  @override
  int get hashCode => Object.hash(runtimeType, location);

  @override
  String toString() => '$runtimeType($location)';
}

String _withId(String base, String id) => '$base/${Uri.encodeComponent(id)}';

/// The Tasks list. [view] picks a smart view, [projectId] and [tagId] filter
/// it (the "filter to items with this tag" links of the Tags screen).
final class TasksRoute extends AppRoute {
  const TasksRoute({this.view, this.projectId, this.tagId});

  final SmartView? view;
  final String? projectId;
  final String? tagId;

  /// Reads the query of [state]. An unknown `view` is ignored, never an error:
  /// a stale bookmark opens the default view.
  factory TasksRoute.fromState(GoRouterState state) {
    final query = state.uri.queryParameters;
    SmartView? view;
    final raw = query['view'];
    if (raw != null) {
      for (final candidate in SmartView.values) {
        if (candidate.dbValue == raw) view = candidate;
      }
    }
    return TasksRoute(
      view: view,
      projectId: _nonBlank(query['project']),
      tagId: _nonBlank(query['tag']),
    );
  }

  @override
  String get location {
    final query = <String, String>{
      if (view != null) 'view': view!.dbValue,
      if (projectId != null) 'project': projectId!,
      if (tagId != null) 'tag': tagId!,
    };
    return Uri(
      path: tasksPath,
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }
}

/// One task. The target of notification links (`taskflow://task/<id>`).
final class TaskDetailRoute extends AppRoute {
  const TaskDetailRoute(this.id);

  factory TaskDetailRoute.fromState(GoRouterState state) =>
      TaskDetailRoute(state.pathParameters[idParam]!);

  final String id;

  @override
  String get location => _withId(tasksPath, id);
}

/// The Habits list (S-36).
final class HabitsRoute extends AppRoute {
  const HabitsRoute();

  @override
  String get location => habitsPath;
}

/// The daily routine (S-39).
final class RoutineRoute extends AppRoute {
  const RoutineRoute();

  @override
  String get location => routinePath;
}

/// Milestones of every project (S-28 cross-project view), reached from the
/// milestones section of a project.
final class MilestonesRoute extends AppRoute {
  const MilestonesRoute();

  @override
  String get location => milestonesPath;
}

/// Goals (S-29), reached from the Habits header (decision D-6: no sidebar
/// item).
final class GoalsRoute extends AppRoute {
  const GoalsRoute();

  @override
  String get location => goalsPath;
}

/// The sections of the progression screens (S-70 to S-76). The first is the
/// character at `/rpg`; the others are `/rpg/<segment>`.
enum ProgressionTab {
  character(''),
  cards('collection'),
  program('program'),
  achievements('achievements'),
  seasons('seasons'),
  records('records');

  const ProgressionTab(this.segment);

  final String segment;

  static ProgressionTab fromSegment(String? segment) {
    for (final t in values) {
      if (t.segment == (segment ?? '')) return t;
    }
    return character;
  }
}

/// Progression: character, cards, 66-day program, achievements, seasons and
/// records. Reached from the Habits header (like Goals, decision D-6: no
/// sidebar item), so it belongs to the Habits module.
final class RpgRoute extends AppRoute {
  const RpgRoute([this.tab = ProgressionTab.character]);

  final ProgressionTab tab;

  @override
  String get location =>
      tab == ProgressionTab.character ? rpgPath : '$rpgPath/${tab.segment}';
}

/// The wellness hub (S-40).
final class WellnessRoute extends AppRoute {
  const WellnessRoute();

  @override
  String get location => wellnessPath;
}

/// The mood tracker (S-41).
final class MoodRoute extends AppRoute {
  const MoodRoute();

  @override
  String get location => '$wellnessPath/$moodSegment';
}

/// The sleep tracker (S-42).
final class SleepRoute extends AppRoute {
  const SleepRoute();

  @override
  String get location => '$wellnessPath/$sleepSegment';
}

/// The gratitude journal (S-43).
final class GratitudeRoute extends AppRoute {
  const GratitudeRoute();

  @override
  String get location => '$wellnessPath/$gratitudeSegment';
}

/// Water and steps (S-44).
final class WaterStepsRoute extends AppRoute {
  const WaterStepsRoute();

  @override
  String get location => '$wellnessPath/$waterSegment';
}

/// The weekly wellbeing report (S-45).
final class WellbeingReportRoute extends AppRoute {
  const WellbeingReportRoute();

  @override
  String get location => '$wellnessPath/$reportSegment';
}

/// Which of the three flows a ritual screen shows.
enum RitualKind {
  morning,
  evening,
  weekly;

  static RitualKind? tryParse(String name) {
    for (final k in values) {
      if (k.name == name) return k;
    }
    return null;
  }
}

/// The daily rituals (S-05): a hub for the morning, evening and weekly flows.
final class RitualRoute extends AppRoute {
  const RitualRoute({this.kind});

  /// Reads the query of [state]. An unknown `kind` is ignored, never an error.
  factory RitualRoute.fromState(GoRouterState state) {
    final raw = state.uri.queryParameters['kind'];
    return RitualRoute(kind: raw == null ? null : RitualKind.tryParse(raw));
  }

  /// The flow to open on; null keeps the one last used.
  final RitualKind? kind;

  @override
  String get location => Uri(
        path: ritualPath,
        queryParameters: kind == null ? null : {'kind': kind!.name},
      ).toString();
}

/// The weekly review (S-31), optionally on a week (any day of it; the screen
/// uses that week's Monday). A bare route opens the current week.
final class WeeklyReviewRoute extends AppRoute {
  const WeeklyReviewRoute({this.week});

  /// Reads the query of [state]. A malformed `week` is ignored.
  factory WeeklyReviewRoute.fromState(GoRouterState state) {
    final raw = state.uri.queryParameters['week'];
    return WeeklyReviewRoute(
      week: raw == null ? null : LocalDate.tryParse(raw),
    );
  }

  final LocalDate? week;

  @override
  String get location => Uri(
        path: weeklyReviewPath,
        queryParameters: week == null ? null : {'week': week.toString()},
      ).toString();
}

/// One habit's history and statistics (S-37), with its challenges (S-38).
final class HabitDetailRoute extends AppRoute {
  const HabitDetailRoute(this.id);

  factory HabitDetailRoute.fromState(GoRouterState state) =>
      HabitDetailRoute(state.pathParameters[idParam]!);

  final String id;

  @override
  String get location => _withId(habitsPath, id);
}

final class InboxRoute extends AppRoute {
  const InboxRoute();

  @override
  String get location => inboxPath;
}

final class ProjectsRoute extends AppRoute {
  const ProjectsRoute();

  @override
  String get location => projectsPath;
}

final class ProjectDetailRoute extends AppRoute {
  const ProjectDetailRoute(this.id);

  factory ProjectDetailRoute.fromState(GoRouterState state) =>
      ProjectDetailRoute(state.pathParameters[idParam]!);

  final String id;

  @override
  String get location => _withId(projectsPath, id);
}

/// The Areas screen, optionally scrolled to or editing one area. go_router has
/// no optional path segment, so `/areas` and `/areas/:id` are two routes that
/// build the same screen.
final class AreasRoute extends AppRoute {
  const AreasRoute([this.id]);

  factory AreasRoute.fromState(GoRouterState state) =>
      AreasRoute(state.pathParameters[idParam]);

  final String? id;

  @override
  String get location => id == null ? areasPath : _withId(areasPath, id!);
}

final class TagsRoute extends AppRoute {
  const TagsRoute();

  @override
  String get location => tagsPath;
}

final class RecurrenceRoute extends AppRoute {
  const RecurrenceRoute();

  @override
  String get location => recurrencePath;
}

/// The Eisenhower matrix (S-17), a lens on the open tasks.
final class EisenhowerRoute extends AppRoute {
  const EisenhowerRoute();

  @override
  String get location => eisenhowerPath;
}

/// The logbook (S-14): completed tasks by local day, newest first.
final class LogbookRoute extends AppRoute {
  const LogbookRoute();

  @override
  String get location => logbookPath;
}

/// The schedule (S-20): the next 30 days of repeating-task occurrences.
final class ScheduleRoute extends AppRoute {
  const ScheduleRoute();

  @override
  String get location => schedulePath;
}

/// Today's note (S-04): finds or creates the note for today's date and opens
/// it in the editor. Hidden with the Notes module.
final class DailyNoteRoute extends AppRoute {
  const DailyNoteRoute();

  @override
  String get location => dailyNotePath;
}

/// Sprints (S-30), a section of the Projects module.
final class SprintsRoute extends AppRoute {
  const SprintsRoute();

  @override
  String get location => sprintsPath;
}

/// The activity log (S-78), a section of the Analytics module.
final class ActivityRoute extends AppRoute {
  const ActivityRoute();

  @override
  String get location => activityPath;
}

/// The automations screen (S-79, S-81, S-82).
final class AutomationsRoute extends AppRoute {
  const AutomationsRoute();

  @override
  String get location => automationsPath;
}

/// The rule builder (S-80): a new rule (no [id]) or an existing one, optionally
/// starting from a template.
final class RuleBuilderRoute extends AppRoute {
  const RuleBuilderRoute({this.id, this.template});

  factory RuleBuilderRoute.fromState(GoRouterState state) => RuleBuilderRoute(
        id: state.pathParameters[idParam],
        template: state.uri.queryParameters['template'],
      );

  final String? id;
  final String? template;

  @override
  String get location {
    final query = template == null ? '' : '?template=$template';
    return '$automationsPath/rule/${id ?? 'new'}$query';
  }
}

/// Student mode (S-35), a drill-down from Projects.
final class StudentRoute extends AppRoute {
  const StudentRoute();

  @override
  String get location => studentPath;
}

/// Which calendar view is open.
enum CalendarView { week, month }

/// The Calendar, optionally opened on a view and a day. Both parts are
/// optional: a bare `/calendar` keeps whatever the person last looked at, so a
/// tab switch never resets the week.
final class CalendarRoute extends AppRoute {
  const CalendarRoute({this.view, this.date});

  /// Reads the query of [state]. An unknown `view` or a malformed `date` is
  /// ignored, never an error: a stale bookmark opens the current view.
  factory CalendarRoute.fromState(GoRouterState state) {
    final query = state.uri.queryParameters;
    CalendarView? view;
    for (final candidate in CalendarView.values) {
      if (candidate.name == query['view']) view = candidate;
    }
    final raw = query['date'];
    return CalendarRoute(
      view: view,
      date: raw == null ? null : LocalDate.tryParse(raw),
    );
  }

  final CalendarView? view;
  final LocalDate? date;

  @override
  String get location {
    final query = <String, String>{
      if (view != null) 'view': view!.name,
      if (date != null) 'date': date.toString(),
    };
    return Uri(
      path: calendarPath,
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }
}

/// The year heatmap of completions (S-23), a drill-down from the Calendar.
final class CalendarHeatmapRoute extends AppRoute {
  const CalendarHeatmapRoute();

  @override
  String get location => calendarHeatmapPath;
}

/// The daily plan (S-06), optionally opened on a day. A bare `/plan` keeps the
/// day last planned.
final class PlanRoute extends AppRoute {
  const PlanRoute({this.date});

  /// Reads the query of [state]. A malformed `date` is ignored, never an
  /// error.
  factory PlanRoute.fromState(GoRouterState state) {
    final raw = state.uri.queryParameters['date'];
    return PlanRoute(date: raw == null ? null : LocalDate.tryParse(raw));
  }

  final LocalDate? date;

  @override
  String get location => Uri(
        path: planPath,
        queryParameters: date == null ? null : {'date': date.toString()},
      ).toString();
}

/// The energy zones editor (S-88), reached from the daily plan and Settings.
final class EnergyZonesRoute extends AppRoute {
  const EnergyZonesRoute();

  @override
  String get location => energyZonesPath;
}

/// The Focus hub (S-46), optionally with a task chosen to work on
/// (`/focus?task=<id>`): the link behind every "Start focus" entry point and
/// the phase-end notification (a bare `/focus`).
final class FocusRoute extends AppRoute {
  const FocusRoute({this.taskId});

  /// Reads the query of [state]. A blank `task` is ignored.
  factory FocusRoute.fromState(GoRouterState state) =>
      FocusRoute(taskId: _nonBlank(state.uri.queryParameters['task']));

  final String? taskId;

  @override
  String get location => Uri(
        path: focusPath,
        queryParameters: taskId == null ? null : {'task': taskId!},
      ).toString();
}

/// Focus history and totals (S-48), under the Focus hub.
final class FocusHistoryRoute extends AppRoute {
  const FocusHistoryRoute();

  @override
  String get location => focusHistoryPath;
}

/// Focus sound (S-49), under the Focus hub.
final class FocusSoundRoute extends AppRoute {
  const FocusSoundRoute();

  @override
  String get location => focusSoundPath;
}

/// Distraction blocker (S-50), under the Focus hub.
final class FocusBlockerRoute extends AppRoute {
  const FocusBlockerRoute();

  @override
  String get location => focusBlockerPath;
}

/// The full results screen of the command palette (S-83): the Android search
/// route and the desktop "Show more results" page. Outside the shell, so it is
/// full screen on both platforms.
final class SearchRoute extends AppRoute {
  const SearchRoute([this.query = '']);

  factory SearchRoute.fromState(GoRouterState state) =>
      SearchRoute(state.uri.queryParameters['q'] ?? '');

  final String query;

  @override
  String get location => Uri(
        path: searchPath,
        queryParameters: query.trim().isEmpty ? null : {'q': query},
      ).toString();
}

/// The notes list (S-51), optionally on a folder.
final class NotesRoute extends AppRoute {
  const NotesRoute({this.folderId});

  factory NotesRoute.fromState(GoRouterState state) =>
      NotesRoute(folderId: _nonBlank(state.uri.queryParameters['folder']));

  final String? folderId;

  @override
  String get location => Uri(
        path: notesPath,
        queryParameters: folderId == null ? null : {'folder': folderId!},
      ).toString();
}

/// One note in the editor (S-52). The target of `taskflow://note/<id>`.
final class NoteDetailRoute extends AppRoute {
  const NoteDetailRoute(this.id);

  factory NoteDetailRoute.fromState(GoRouterState state) =>
      NoteDetailRoute(state.pathParameters[idParam]!);

  final String id;

  @override
  String get location => _withId(notesPath, id);
}

/// The finance overview (S-58 comes later; today the entry to the sections).
final class FinanceRoute extends AppRoute {
  const FinanceRoute();

  @override
  String get location => financePath;
}

/// Transactions (S-59). [accountId] limits the list to one account (the
/// deep link of an account card).
final class FinanceTransactionsRoute extends AppRoute {
  const FinanceTransactionsRoute({
    this.accountId,
    this.categoryId,
    this.uncategorised = false,
    this.from,
    this.to,
    this.currency,
  });

  final String? accountId;

  /// A category drill-down (S-69): the category, the period and the currency
  /// the list opens on. A malformed value is ignored, never an error.
  final String? categoryId;

  /// The spending that has no category (`uncategorised=1`, P17-N4): the list
  /// opens on the expenses with no category. A [categoryId] wins over it.
  final bool uncategorised;
  final LocalDate? from;
  final LocalDate? to;
  final Currency? currency;

  /// Whether the link narrows the list beyond the account.
  bool get isDrillDown =>
      categoryId != null ||
      uncategorised ||
      from != null ||
      to != null ||
      currency != null;

  factory FinanceTransactionsRoute.fromState(GoRouterState state) {
    final q = state.uri.queryParameters;
    LocalDate? date(String key) {
      final raw = q[key];
      return raw == null ? null : LocalDate.tryParse(raw);
    }

    Currency? currency;
    final code = q['currency'];
    for (final c in Currency.known) {
      if (c.code == code) currency = c;
    }
    return FinanceTransactionsRoute(
      accountId: _nonBlank(q['account']),
      categoryId: _nonBlank(q['category']),
      uncategorised: q['uncategorised'] == '1',
      from: date('from'),
      to: date('to'),
      currency: currency,
    );
  }

  @override
  String get location {
    final query = <String, String>{
      if (accountId != null) 'account': accountId!,
      if (categoryId != null) 'category': categoryId!,
      if (uncategorised && categoryId == null) 'uncategorised': '1',
      if (from != null) 'from': from.toString(),
      if (to != null) 'to': to.toString(),
      if (currency != null) 'currency': currency!.code,
    };
    return Uri(
      path: '$financePath/$financeTransactionsSegment',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }
}

/// Monthly statements (S-68). [accountId] and [month] open one statement (the
/// deep link of an account row); both are optional and a malformed value is
/// ignored, never an error.
final class FinanceStatementsRoute extends AppRoute {
  const FinanceStatementsRoute({this.accountId, this.month});

  factory FinanceStatementsRoute.fromState(GoRouterState state) {
    final query = state.uri.queryParameters;
    final raw = query['month'];
    return FinanceStatementsRoute(
      accountId: _nonBlank(query['account']),
      month: raw == null ? null : LocalMonth.tryParse(raw),
    );
  }

  final String? accountId;
  final LocalMonth? month;

  @override
  String get location {
    final query = <String, String>{
      if (accountId != null) 'account': accountId!,
      if (month != null) 'month': month.toString(),
    };
    return Uri(
      path: financeStatementsPath,
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }
}

/// Finance analytics: net worth, category trends and cash flow (S-69).
final class FinanceAnalyticsRoute extends AppRoute {
  const FinanceAnalyticsRoute();

  @override
  String get location => financeAnalyticsPath;
}

/// Accounts (S-61).
final class FinanceAccountsRoute extends AppRoute {
  const FinanceAccountsRoute();

  @override
  String get location => '$financePath/$financeAccountsSegment';
}

/// Transfers (S-62).
final class FinanceTransfersRoute extends AppRoute {
  const FinanceTransfersRoute();

  @override
  String get location => '$financePath/$financeTransfersSegment';
}

/// Budgets (S-63).
final class FinanceBudgetsRoute extends AppRoute {
  const FinanceBudgetsRoute();

  @override
  String get location => '$financePath/$financeBudgetsSegment';
}

/// Savings goals (S-64).
final class FinanceSavingsRoute extends AppRoute {
  const FinanceSavingsRoute();

  @override
  String get location => '$financePath/$financeSavingsSegment';
}

/// Debts and loans (S-65).
final class FinanceDebtsRoute extends AppRoute {
  const FinanceDebtsRoute();

  @override
  String get location => '$financePath/$financeDebtsSegment';
}

/// One debt with its repayments (S-66).
final class FinanceDebtRoute extends AppRoute {
  const FinanceDebtRoute(this.id);

  factory FinanceDebtRoute.fromState(GoRouterState state) =>
      FinanceDebtRoute(state.pathParameters[idParam]!);

  final String id;

  @override
  String get location => _withId('$financePath/$financeDebtsSegment', id);
}

/// The receipt vault (S-67).
final class FinanceReceiptsRoute extends AppRoute {
  const FinanceReceiptsRoute();

  @override
  String get location => '$financePath/$financeReceiptsSegment';
}

/// The Gantt roadmap (S-33).
final class RoadmapRoute extends AppRoute {
  const RoadmapRoute();

  @override
  String get location => roadmapPath;
}

/// The dependency graph (S-32). [projectId] scopes it to one project; null is
/// the tasks that belong to no project.
final class DependenciesRoute extends AppRoute {
  const DependenciesRoute({this.projectId});

  factory DependenciesRoute.fromState(GoRouterState state) => DependenciesRoute(
        projectId: _nonBlank(state.uri.queryParameters['project']),
      );

  final String? projectId;

  @override
  String get location => Uri(
        path: dependenciesPath,
        queryParameters: projectId == null ? null : {'project': projectId},
      ).toString();
}

/// The whiteboard (S-55); [boardId] opens one board.
final class WhiteboardRoute extends AppRoute {
  const WhiteboardRoute({this.boardId});

  factory WhiteboardRoute.fromState(GoRouterState state) => WhiteboardRoute(
        boardId: _nonBlank(state.uri.queryParameters['board']),
      );

  final String? boardId;

  @override
  String get location => Uri(
        path: whiteboardPath,
        queryParameters: boardId == null ? null : {'board': boardId},
      ).toString();
}

/// The knowledge graph (S-56); [focus] centres it on a note or task node.
final class KnowledgeGraphRoute extends AppRoute {
  const KnowledgeGraphRoute();

  @override
  String get location => knowledgeGraphPath;
}

/// The reading list (S-57).
final class ReadingRoute extends AppRoute {
  const ReadingRoute();

  @override
  String get location => readingPath;
}

/// Which template list a templates screen opens on.
enum TemplateKind {
  task,
  project;

  static TemplateKind? tryParse(String? name) {
    for (final k in values) {
      if (k.name == name) return k;
    }
    return null;
  }
}

/// Task templates (S-16) and project templates (S-34), one screen with a
/// switch; [kind] picks the list it opens on.
final class TemplatesRoute extends AppRoute {
  const TemplatesRoute({this.kind});

  factory TemplatesRoute.fromState(GoRouterState state) => TemplatesRoute(
        kind: TemplateKind.tryParse(state.uri.queryParameters['kind']),
      );

  final TemplateKind? kind;

  @override
  String get location => Uri(
        path: templatesPath,
        queryParameters: kind == null ? null : {'kind': kind!.name},
      ).toString();
}

String? _nonBlank(String? value) =>
    value == null || value.trim().isEmpty ? null : value;

/// Back for drill-down screens on desktop, where there is no system back
/// (03 section 7): pops when this screen was pushed, else goes to [fallback]
/// so a deep link still has a way out.
void goBackOr(BuildContext context, AppRoute fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    fallback.go(context);
  }
}
