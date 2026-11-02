import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/notifications/notification_link.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_domain/tf_domain.dart';

/// Reads [AppRoute]s back out of a real `GoRouterState`, so parsing is tested
/// against what go_router hands a builder rather than a hand-made fake.
Future<GoRouterState> _stateFor(WidgetTester tester, String location) async {
  GoRouterState? captured;
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/tasks',
        builder: (context, state) {
          captured = state;
          return const SizedBox();
        },
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              captured = state;
              return const SizedBox();
            },
          ),
        ],
      ),
      GoRoute(
        path: '/plan',
        builder: (context, state) {
          captured = state;
          return const SizedBox();
        },
      ),
      GoRoute(
        path: '/calendar',
        builder: (context, state) {
          captured = state;
          return const SizedBox();
        },
      ),
      GoRoute(
        path: '/areas',
        builder: (context, state) {
          captured = state;
          return const SizedBox();
        },
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              captured = state;
              return const SizedBox();
            },
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(WidgetsApp.router(
    routerConfig: router,
    color: const Color(0xFF000000),
  ));
  return captured!;
}

void main() {
  group('locations', () {
    test('plain destinations', () {
      expect(const InboxRoute().location, '/inbox');
      expect(const ProjectsRoute().location, '/projects');
      expect(const TagsRoute().location, '/tags');
      expect(const RecurrenceRoute().location, '/recurrence');
      expect(const EnergyZonesRoute().location, '/plan/energy');
      expect(const FocusRoute().location, '/focus');
      expect(const FocusRoute(taskId: 'a b').location, '/focus?task=a+b');
      expect(const FocusHistoryRoute().location, '/focus/history');
      expect(const AreasRoute().location, '/areas');
      expect(const HabitsRoute().location, '/habits');
      expect(const RoutineRoute().location, '/routine');
      expect(const GoalsRoute().location, '/goals');
      expect(const MilestonesRoute().location, '/milestones');
      expect(const WellnessRoute().location, '/wellness');
      expect(const MoodRoute().location, '/wellness/mood');
      expect(const SleepRoute().location, '/wellness/sleep');
      expect(const GratitudeRoute().location, '/wellness/gratitude');
      expect(const WaterStepsRoute().location, '/wellness/water');
      expect(const WellbeingReportRoute().location, '/wellness/report');
      expect(const HabitDetailRoute('abc').location, '/habits/abc');
    });

    test('calendar carries an optional view and day', () {
      expect(const CalendarRoute().location, '/calendar');
      expect(
        const CalendarRoute(view: CalendarView.month).location,
        '/calendar?view=month',
      );
      expect(
        CalendarRoute(view: CalendarView.week, date: LocalDate(2027, 1, 15))
            .location,
        '/calendar?view=week&date=2027-01-15',
      );
    });

    test('plan carries an optional day', () {
      expect(const PlanRoute().location, '/plan');
      expect(PlanRoute(date: LocalDate(2026, 11, 4)).location,
          '/plan?date=2026-11-04');
    });

    test('search carries the query, encoded, and omits a blank one', () {
      expect(const SearchRoute().location, '/search');
      expect(const SearchRoute('  ').location, '/search');
      expect(const SearchRoute('a b&c').location, '/search?q=a+b%26c');
      expect(
        Uri.parse(const SearchRoute('caf\u00e9 #1').location)
            .queryParameters['q'],
        'caf\u00e9 #1',
      );
    });

    test('detail routes carry the id as a path parameter', () {
      expect(const TaskDetailRoute('t1').location, '/tasks/t1');
      expect(const ProjectDetailRoute('p1').location, '/projects/p1');
      expect(const AreasRoute('a1').location, '/areas/a1');
    });

    test('an id is percent-encoded so it cannot change the path', () {
      expect(const TaskDetailRoute('a/b c').location, '/tasks/a%2Fb%20c');
      expect(const TaskDetailRoute('../x').location, '/tasks/..%2Fx');
    });

    test('tasks list query: only what is set', () {
      expect(const TasksRoute().location, '/tasks');
      expect(const TasksRoute(view: SmartView.someday).location,
          '/tasks?view=someday');
      expect(
        const TasksRoute(
          view: SmartView.all,
          projectId: 'p',
          tagId: 't',
        ).location,
        '/tasks?view=all&project=p&tag=t',
      );
    });

    test('routes compare by location', () {
      expect(const TaskDetailRoute('a'), const TaskDetailRoute('a'));
      expect(const TaskDetailRoute('a'), isNot(const TaskDetailRoute('b')));
      expect(const TaskDetailRoute('a'), isNot(const ProjectDetailRoute('a')));
    });

    test('a notification link and the typed route agree', () {
      final link = NotificationLink.tryParse(NotificationLink.forTask('abc'));
      expect(link!.location, const TaskDetailRoute('abc').location);
    });
  });

  group('parsing', () {
    testWidgets(
        'detail id round-trips, including characters that need '
        'encoding', (tester) async {
      for (final id in ['abc', 'a b', 'a/b', 'é-ü', '019f-4c2e']) {
        final state = await _stateFor(tester, TaskDetailRoute(id).location);
        expect(TaskDetailRoute.fromState(state).id, id);
      }
    });

    testWidgets('tasks query round-trips', (tester) async {
      const route = TasksRoute(
        view: SmartView.upcoming,
        projectId: 'p 1',
        tagId: 'tag&x',
      );
      final state = await _stateFor(tester, route.location);
      final parsed = TasksRoute.fromState(state);
      expect(parsed.view, SmartView.upcoming);
      expect(parsed.projectId, 'p 1');
      expect(parsed.tagId, 'tag&x');
    });

    testWidgets('calendar view and day round-trip; bad values are ignored',
        (tester) async {
      var state = await _stateFor(
        tester,
        CalendarRoute(view: CalendarView.month, date: LocalDate(2027, 1, 15))
            .location,
      );
      var parsed = CalendarRoute.fromState(state);
      expect(parsed.view, CalendarView.month);
      expect(parsed.date, LocalDate(2027, 1, 15));

      state = await _stateFor(tester, '/calendar?view=year&date=soon');
      parsed = CalendarRoute.fromState(state);
      expect(parsed.view, isNull);
      expect(parsed.date, isNull);
    });

    testWidgets('plan day round-trips; a bad date is ignored', (tester) async {
      var state = await _stateFor(
        tester,
        PlanRoute(date: LocalDate(2026, 11, 4)).location,
      );
      expect(PlanRoute.fromState(state).date, LocalDate(2026, 11, 4));
      state = await _stateFor(tester, '/plan?date=tomorrow');
      expect(PlanRoute.fromState(state).date, isNull);
    });

    testWidgets('an unknown view or blank filter is ignored, not an error',
        (tester) async {
      final state = await _stateFor(tester, '/tasks?view=bogus&project=%20');
      final parsed = TasksRoute.fromState(state);
      expect(parsed.view, isNull);
      expect(parsed.projectId, isNull);
      expect(parsed.tagId, isNull);
    });

    testWidgets('areas id is optional', (tester) async {
      expect(
        AreasRoute.fromState(await _stateFor(tester, '/areas')).id,
        isNull,
      );
      expect(
        AreasRoute.fromState(await _stateFor(tester, '/areas/a1')).id,
        'a1',
      );
    });
  });
}
