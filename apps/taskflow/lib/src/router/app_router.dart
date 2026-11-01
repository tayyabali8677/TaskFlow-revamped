import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/analytics/analytics_screen.dart';
import '../features/automations/automations_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/finance/finance_screen.dart';
import '../features/focus/focus_screen.dart';
import '../features/habits/habits_screen.dart';
import '../features/inbox/inbox_screen.dart';
import '../features/notes/notes_screen.dart';
import '../features/projects/projects_screen.dart';
import '../features/settings/data_backup/data_backup_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/spikes/notification_spike_screen.dart';
import '../features/tasks/tasks_screen.dart';
import '../features/today/today_screen.dart';
import '../l10n/l10n.dart';
import '../shell/app_shell.dart';

part 'app_router.g.dart';

/// The route path of [destination]: `/today`, `/inbox`, and so on.
String destinationPath(TfDestination destination) => '/${destination.name}';

/// Relative path (under `/settings`) of the hidden notification check.
const String notificationSpikePath = 'notification-check';

/// Relative path (under `/settings`) of Data and backup (S-90).
const String dataBackupPath = 'data-backup';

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

/// One route tree for both platforms: a single [StatefulShellRoute] whose twelve
/// branches follow [TfDestination.values] (app scaffold spec section 3). The
/// platform decides the chrome around it, never the set of destinations.
GoRouter buildAppRouter({
  String initialLocation = '/today',
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    navigatorKey: navigatorKey,
    errorBuilder: (context, state) =>
        RouteNotFoundScreen(location: state.uri.toString()),
    routes: [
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
                  builder: (context, state) => _screenFor(destination),
                  routes: [
                    if (destination == TfDestination.settings) ...[
                      GoRoute(
                        path: dataBackupPath,
                        builder: (context, state) => const DataBackupScreen(),
                      ),
                      GoRoute(
                        path: notificationSpikePath,
                        builder: (context, state) =>
                            const NotificationSpikeScreen(),
                      ),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
    ],
  );
}

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final router = buildAppRouter();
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
