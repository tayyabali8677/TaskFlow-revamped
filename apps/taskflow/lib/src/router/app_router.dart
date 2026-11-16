import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Provider;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_ui/tf_ui.dart';

import '../di/health_providers.dart' show startLocationProvider;
import '../features/capture/voice/voice_settings_screen.dart';
import '../features/activity/activity_screen.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/areas/areas_screen.dart';
import '../features/automations/automations_screen.dart';
import '../features/automations/rule_builder.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/calendar/heatmap/heatmap_screen.dart';
import '../features/custom_fields/custom_fields_screen.dart';
import '../features/daily_note/daily_note_screen.dart';
import '../features/eisenhower/eisenhower_screen.dart';
import '../features/dependencies/dependency_graph_screen.dart';
import '../features/finance/finance_routes.dart';
import '../features/finance/finance_screen.dart';
import '../features/focus/focus_history_screen.dart';
import '../features/focus/focus_screen.dart';
import '../features/focus/blocker/blocker_screen.dart';
import '../features/focus/sound/focus_sound_screen.dart';
import '../features/goals/goals_screen.dart';
import '../features/habits/habit_detail_screen.dart';
import '../features/habits/habits_screen.dart';
import '../features/inbox/inbox_screen.dart';
import '../features/knowledge/knowledge_graph_screen.dart';
import '../features/logbook/logbook_screen.dart';
import '../features/milestones/milestones_overview_screen.dart';
import '../features/people/people_screen.dart';
import '../features/settings/categories/categories_screen.dart';
import '../features/sprints/sprints_screen.dart';
import '../features/student/student_screen.dart';
import '../features/notes/editor/note_editor_screen.dart';
import '../features/notes/notes_screen.dart';
import '../features/reading/reading_screen.dart';
import '../features/templates/templates_screen.dart';
import '../features/plan/energy_zones_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/projects/project_detail_screen.dart';
import '../features/review/weekly_review_screen.dart';
import '../features/roadmap/roadmap_screen.dart';
import '../features/ritual/ritual_hub_screen.dart';
import '../features/routine/routine_screen.dart';
import '../features/progression/progression_screen.dart';
import '../features/projects/projects_screen.dart';
import '../features/recurrence/recurrence_screen.dart';
import '../features/schedule/schedule_screen.dart';
import '../features/search/search_screen.dart';
import '../features/whiteboard/whiteboard_screen.dart';
import '../features/wellness/gratitude_screen.dart';
import '../features/wellness/mood_screen.dart';
import '../features/wellness/sleep_screen.dart';
import '../features/wellness/water_steps_screen.dart';
import '../features/wellness/wellbeing_report_screen.dart';
import '../features/wellness/wellness_hub_screen.dart';
import '../features/settings/appearance/appearance_screen.dart';
import '../features/settings/about/about_screen.dart';
import '../features/settings/data_backup/data_backup_screen.dart';
import '../features/settings/health/health_screen.dart';
import '../features/settings/help/help_screen.dart';
import '../features/onboarding/modules_settings_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/settings/export/export_screen.dart';
import '../features/settings/notifications/notification_settings_screen.dart';
import '../features/settings/notifications/reminders_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/spikes/notification_spike_screen.dart';
import '../features/sync/sync_screen.dart';
import '../features/tags/tags_screen.dart';
import '../features/tasks/task_detail_screen.dart';
import '../features/tasks/tasks_screen.dart';
import '../features/today/today_screen.dart';
import '../l10n/l10n.dart';
import '../shell/app_shell.dart';
import 'app_routes.dart';
import 'route_guard.dart';

export 'route_guard.dart' show onboardingPath;

part 'app_router.g.dart';

/// The route path of [destination]: `/today`, `/inbox`, and so on.
String destinationPath(TfDestination destination) => '/${destination.name}';

/// Relative path (under `/settings`) of the hidden notification check.
const String notificationSpikePath = 'notification-check';

/// Relative path (under `/settings`) of Data and backup (S-90).
const String dataBackupPath = 'data-backup';

/// Relative path (under `/settings`) of the Export screen (S-90, P7-T38).
const String exportPath = 'export';

/// Relative path (under `/settings`) of Custom fields (S-89, P7-T06).
const String customFieldsPath = 'custom-fields';

/// Relative path (under `/settings`) of People (P7-T07).
const String peoplePath = 'people';

/// Relative path (under `/settings`) of Categories (S-86, P7-T36).
const String categoriesPath = 'categories';

/// Relative path (under `/settings`) of Modules and setup (S-92, P7-T41).
const String modulesPath = 'modules';

/// Relative path (under `/settings`) of Sync (P2-T16): `/settings/sync`.
const String syncPath = 'sync';

/// Relative paths (under `/settings`) of Notification settings (S-87) and
/// Reminders (S-24).
const String notificationSettingsPath = 'notifications';
const String remindersPath = 'reminders';

/// Relative path (under `/settings`) of Appearance (S-85).
const String appearancePath = 'appearance';

/// Relative path (under `/settings`) of Help (S-93); `?topic=<id>` opens one
/// topic.
const String helpPath = 'help';

/// Relative paths (under `/settings`) of Database health (S-95) and About
/// (S-96).
const String databaseHealthPath = 'database-health';
const String aboutPath = 'about';

/// Relative path (under `/settings`) of Voice input and its speech model
/// (ST-12, P15-T10).
const String voiceSettingsPath = 'voice';

/// The destination whose path is [location] or lies under it, if any.
TfDestination? destinationForLocation(String location) {
  for (final destination in TfDestination.values) {
    final path = destinationPath(destination);
    if (location == path || location.startsWith('$path/')) return destination;
  }
  return null;
}

Widget _screenFor(TfDestination destination) => switch (destination) {
      TfDestination.today => const TodayScreen(),
      TfDestination.inbox => const InboxScreen(),
      TfDestination.tasks => const TasksScreen(),
      TfDestination.calendar => const CalendarScreen(),
      TfDestination.projects => const ProjectsScreen(),
      TfDestination.habits => const HabitsScreen(),
      TfDestination.focus => const FocusScreen(),
      TfDestination.notes => const NotesScreen(),
      TfDestination.finance => const FinanceScreen(),
      TfDestination.analytics => const AnalyticsScreen(),
      TfDestination.automations => const AutomationsScreen(),
      TfDestination.settings => const SettingsScreen(),
    };

/// Routes that hang off a destination's own path, as children.
List<RouteBase> _childrenOf(TfDestination destination) => switch (destination) {
      TfDestination.settings => [
          GoRoute(
            path: appearancePath,
            builder: (context, state) => const AppearanceScreen(),
          ),
          GoRoute(
            path: databaseHealthPath,
            builder: (context, state) => const HealthScreen(),
          ),
          GoRoute(
            path: aboutPath,
            builder: (context, state) => const AboutScreen(),
          ),
          GoRoute(
            path: voiceSettingsPath,
            builder: (context, state) => const VoiceSettingsScreen(),
          ),
          GoRoute(
            path: helpPath,
            builder: (context, state) =>
                HelpScreen(topicId: state.uri.queryParameters['topic']),
          ),
          GoRoute(
            path: dataBackupPath,
            builder: (context, state) => const DataBackupScreen(),
          ),
          GoRoute(
            path: exportPath,
            builder: (context, state) => const ExportScreen(),
          ),
          GoRoute(
            path: customFieldsPath,
            builder: (context, state) => const CustomFieldsScreen(),
          ),
          GoRoute(
            path: peoplePath,
            builder: (context, state) => const PeopleScreen(),
          ),
          GoRoute(
            path: categoriesPath,
            builder: (context, state) => const CategoriesScreen(),
          ),
          GoRoute(
            path: modulesPath,
            builder: (context, state) => const ModulesSettingsScreen(),
          ),
          GoRoute(
            path: syncPath,
            builder: (context, state) => const SyncScreen(),
          ),
          GoRoute(
            path: notificationSettingsPath,
            builder: (context, state) => const NotificationSettingsScreen(),
          ),
          GoRoute(
            path: remindersPath,
            builder: (context, state) => const RemindersScreen(),
          ),
          GoRoute(
            path: notificationSpikePath,
            builder: (context, state) => const NotificationSpikeScreen(),
          ),
        ],
      TfDestination.notes => [
          GoRoute(
            path: ':$idParam',
            name: 'note-detail',
            builder: (context, state) => NoteEditorScreen(
              noteId: NoteDetailRoute.fromState(state).id,
            ),
          ),
        ],
      TfDestination.finance => financeChildren(),
      TfDestination.automations => [
          GoRoute(
            path: 'rule/:$idParam',
            name: 'automation-rule',
            builder: (context, state) {
              final route = RuleBuilderRoute.fromState(state);
              return RuleBuilderScreen(
                ruleId: route.id,
                template: route.template,
              );
            },
          ),
        ],
      TfDestination.focus => [
          GoRoute(
            path: 'history',
            name: 'focus-history',
            builder: (context, state) => const FocusHistoryScreen(),
          ),
          GoRoute(
            path: 'sound',
            name: 'focus-sound',
            builder: (context, state) => const FocusSoundScreen(),
          ),
          GoRoute(
            path: 'blocker',
            name: 'focus-blocker',
            builder: (context, state) => const BlockerScreen(),
          ),
        ],
      TfDestination.tasks => [
          GoRoute(
            path: ':$idParam',
            name: 'task-detail',
            // At drawer width the page is transparent so the list stays
            // visible beside the drawer; below it the page is a full route.
            pageBuilder: (context, state) => CustomTransitionPage<void>(
              key: state.pageKey,
              opaque: !taskDetailIsDrawer(MediaQuery.sizeOf(context).width),
              // Section 17.3: `slow` in with the emphasized curve, a quicker
              // exit; the drawer fades and slides a few pixels from the end
              // side (RTL-aware). Reduced motion is a short crossfade with no
              // movement (the Theme override on routes drops it to a swap).
              transitionDuration: TfMotion.of(context).slow,
              reverseTransitionDuration: TfMotion.of(context).reduced
                  ? TfMotion.of(context).slow
                  : TfMotion.of(context).base,
              transitionsBuilder: (context, animation, _, child) =>
                  TfPageTransition.drawerWithBackGesture(
                      context, animation, child),
              child: TaskDetailScreen(
                taskId: TaskDetailRoute.fromState(state).id,
              ),
            ),
          ),
        ],
      TfDestination.projects => [
          GoRoute(
            path: ':$idParam',
            name: 'project-detail',
            builder: (context, state) => ProjectDetailScreen(
              projectId: ProjectDetailRoute.fromState(state).id,
            ),
          ),
        ],
      TfDestination.calendar => [
          GoRoute(
            path: calendarHeatmapSegment,
            name: 'calendar-heatmap',
            builder: (context, state) => const CalendarHeatmapScreen(),
          ),
        ],
      TfDestination.habits => [
          GoRoute(
            path: ':$idParam',
            name: 'habit-detail',
            builder: (context, state) => HabitDetailScreen(
              habitId: HabitDetailRoute.fromState(state).id,
            ),
          ),
        ],
      _ => const [],
    };

/// Top-level routes that are not destinations but belong to a destination's
/// branch, so they keep the shell and the branch's own back stack.
List<RouteBase> _siblingsOf(TfDestination destination) => switch (destination) {
      TfDestination.notes => [
          GoRoute(
            path: readingPath,
            name: 'reading',
            builder: (context, state) => const ReadingScreen(),
          ),
          GoRoute(
            path: dailyNotePath,
            name: 'daily-note',
            builder: (context, state) => const DailyNoteScreen(),
          ),
          GoRoute(
            path: knowledgeGraphPath,
            name: 'knowledge-graph',
            builder: (context, state) => const KnowledgeGraphScreen(),
          ),
          GoRoute(
            path: whiteboardPath,
            name: 'whiteboard',
            builder: (context, state) => WhiteboardScreen(
              boardId: WhiteboardRoute.fromState(state).boardId,
            ),
          ),
        ],
      TfDestination.tasks => [
          GoRoute(
            path: recurrencePath,
            name: 'recurrence',
            builder: (context, state) => const RecurrenceScreen(),
          ),
          GoRoute(
            path: eisenhowerPath,
            name: 'eisenhower',
            builder: (context, state) => const EisenhowerScreen(),
          ),
          GoRoute(
            path: logbookPath,
            name: 'logbook',
            builder: (context, state) => const LogbookScreen(),
          ),
          GoRoute(
            path: schedulePath,
            name: 'schedule',
            builder: (context, state) => const ScheduleScreen(),
          ),
          GoRoute(
            path: templatesPath,
            name: 'templates',
            builder: (context, state) =>
                TemplatesScreen(link: TemplatesRoute.fromState(state)),
          ),
        ],
      TfDestination.analytics => [
          GoRoute(
            path: activityPath,
            name: 'activity',
            builder: (context, state) => const ActivityScreen(),
          ),
        ],
      TfDestination.calendar => [
          GoRoute(
            path: planPath,
            name: 'plan',
            builder: (context, state) =>
                PlanScreen(link: PlanRoute.fromState(state)),
          ),
          GoRoute(
            path: energyZonesPath,
            name: 'energy-zones',
            builder: (context, state) => const EnergyZonesScreen(),
          ),
        ],
      TfDestination.today => [
          GoRoute(
            path: ritualPath,
            name: 'ritual',
            builder: (context, state) =>
                RitualHubScreen(link: RitualRoute.fromState(state)),
          ),
          GoRoute(
            path: weeklyReviewPath,
            name: 'weekly-review',
            builder: (context, state) =>
                WeeklyReviewScreen(link: WeeklyReviewRoute.fromState(state)),
          ),
        ],
      TfDestination.habits => [
          GoRoute(
            path: rpgPath,
            name: 'rpg',
            builder: (context, state) =>
                const ProgressionScreen(tab: ProgressionTab.character),
            routes: [
              for (final tab in ProgressionTab.values)
                if (tab != ProgressionTab.character)
                  GoRoute(
                    path: tab.segment,
                    name: 'rpg-${tab.segment}',
                    builder: (context, state) => ProgressionScreen(tab: tab),
                  ),
            ],
          ),
          GoRoute(
            path: routinePath,
            name: 'routine',
            builder: (context, state) => const RoutineScreen(),
          ),
          GoRoute(
            path: goalsPath,
            name: 'goals',
            builder: (context, state) => const GoalsScreen(),
          ),
          GoRoute(
            path: wellnessPath,
            name: 'wellness',
            builder: (context, state) => const WellnessHubScreen(),
            routes: [
              GoRoute(
                path: moodSegment,
                name: 'mood',
                builder: (context, state) => const MoodScreen(),
              ),
              GoRoute(
                path: sleepSegment,
                name: 'sleep',
                builder: (context, state) => const SleepScreen(),
              ),
              GoRoute(
                path: gratitudeSegment,
                name: 'gratitude',
                builder: (context, state) => const GratitudeScreen(),
              ),
              GoRoute(
                path: waterSegment,
                name: 'water-steps',
                builder: (context, state) => const WaterStepsScreen(),
              ),
              GoRoute(
                path: reportSegment,
                name: 'wellbeing-report',
                builder: (context, state) => const WellbeingReportScreen(),
              ),
            ],
          ),
        ],
      TfDestination.projects => [
          // go_router has no optional segment: `/areas` and `/areas/:id` are
          // two routes for one screen.
          GoRoute(
            path: areasPath,
            name: 'areas',
            builder: (context, state) => const AreasScreen(),
            routes: [
              GoRoute(
                path: ':$idParam',
                name: 'area',
                builder: (context, state) =>
                    AreasScreen(areaId: AreasRoute.fromState(state).id),
              ),
            ],
          ),
          GoRoute(
            path: tagsPath,
            name: 'tags',
            builder: (context, state) => const TagsScreen(),
          ),
          GoRoute(
            path: roadmapPath,
            name: 'roadmap',
            builder: (context, state) => const RoadmapScreen(),
          ),
          GoRoute(
            path: dependenciesPath,
            name: 'dependencies',
            builder: (context, state) => DependencyGraphScreen(
              projectId: DependenciesRoute.fromState(state).projectId,
            ),
          ),
          GoRoute(
            path: milestonesPath,
            name: 'milestones',
            builder: (context, state) => const MilestonesOverviewScreen(),
          ),
          GoRoute(
            path: sprintsPath,
            name: 'sprints',
            builder: (context, state) => const SprintsScreen(),
          ),
          GoRoute(
            path: studentPath,
            name: 'student',
            builder: (context, state) => const StudentScreen(),
          ),
        ],
      _ => const [],
    };

/// One route tree for both platforms: a single [StatefulShellRoute] whose twelve
/// branches follow [TfDestination.values] (app scaffold spec section 3). The
/// platform decides the chrome around it, never the set of destinations.
///
/// The P1 detail routes (`/tasks/:id`, `/projects/:id`) are children of their
/// destination; Areas, Tags and Recurrence are extra top-level routes inside
/// the branch they organise. All of them render inside the shell, so a deep
/// link opens with the sidebar or bottom bar in place and the right
/// destination selected. See `app_routes.dart` for the typed locations.
GoRouter buildAppRouter({
  String initialLocation = '/today',
  GlobalKey<NavigatorState>? navigatorKey,
  AppRouteGuard? guard,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    navigatorKey: navigatorKey,
    redirect: guard == null
        ? null
        : (context, state) => guard.redirect(state.uri.toString()),
    refreshListenable: guard?.refresh,
    errorBuilder: (context, state) =>
        RouteNotFoundScreen(location: state.uri.toString()),
    routes: [
      // A bare `taskflow://` link or a stale bookmark lands on Today.
      GoRoute(
        path: '/',
        redirect: (context, state) => destinationPath(TfDestination.today),
      ),
      // First run, outside the shell: no navigation is shown until setup is
      // done or skipped. Also opened from Settings to run it again.
      GoRoute(
        path: onboardingPath,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: searchPath,
        name: 'search',
        builder: (context, state) =>
            SearchScreen(initialQuery: SearchRoute.fromState(state).query),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          for (final destination in TfDestination.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: destinationPath(destination),
                  name: destination.name,
                  builder: (context, state) => switch (destination) {
                    TfDestination.calendar =>
                      CalendarScreen(link: CalendarRoute.fromState(state)),
                    TfDestination.focus =>
                      FocusScreen(link: FocusRoute.fromState(state)),
                    TfDestination.notes =>
                      NotesScreen(link: NotesRoute.fromState(state)),
                    _ => _screenFor(destination),
                  },
                  routes: _childrenOf(destination),
                ),
                ..._siblingsOf(destination),
              ],
            ),
        ],
      ),
    ],
  );
}

/// The root navigator's key. Overlays opened from outside the widget tree
/// below the router (app-wide shortcuts) reach the navigator through it.
final appNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(debugLabel: 'root'),
);

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final router = buildAppRouter(
    // The recovery screen can ask the app to open somewhere other than Today.
    initialLocation: ref.read(startLocationProvider) ?? '/today',
    navigatorKey: ref.watch(appNavigatorKeyProvider),
    guard: ProviderRouteGuard(ref),
  );
  ref.onDispose(router.dispose);
  return router;
}

/// Shown for a location no route matches.
class RouteNotFoundScreen extends StatelessWidget {
  const RouteNotFoundScreen({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(TfSpacing.s6),
        children: [
          Text(
            context.l10n.routeNotFoundTitle,
            style: theme.textTheme.headlineLarge,
          ),
          const SizedBox(height: TfSpacing.s4),
          Text(
            context.l10n.routeNotFoundBody(location),
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: TfSpacing.s5),
          TfButton.primary(
            label: context.l10n.destToday,
            onPressed: () => context.go(destinationPath(TfDestination.today)),
          ),
        ],
      ),
    );
  }
}
