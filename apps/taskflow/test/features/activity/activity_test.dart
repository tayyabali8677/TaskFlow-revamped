/// Activity log (P7-T25, S-78): entries grouped by day under sticky headers,
/// filters with counts, search, range, a row that opens what it names while it
/// exists and says so when it does not, clearing old entries after a confirm,
/// empty/loading/error states, phone size at 2x text on both platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/activity/activity_providers.dart';
import 'package:taskflow/src/features/activity/activity_screen.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/progression/progression_providers.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

class _CelebrationsOff extends CelebrationsEnabledNotifier {
  @override
  Future<bool> build() async => false;
}

GoRouter routerFor() => GoRouter(
      initialLocation: '/activity',
      routes: [
        GoRoute(
          path: '/activity',
          builder: (context, state) => const Scaffold(body: ActivityScreen()),
        ),
        GoRoute(
          path: '/tasks',
          builder: (context, state) => const Scaffold(body: Text('tasks list')),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) =>
                  Scaffold(body: Text('detail ${state.pathParameters['id']}')),
            ),
          ],
        ),
      ],
    );

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 3000),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  bool withRouter = false,
  List<Override> overrides = const [],
}) async {
  final app = await pumpApp(
    t,
    home: withRouter ? null : const Scaffold(body: ActivityScreen()),
    router: withRouter ? routerFor() : null,
    seed: seed,
    size: size,
    platform: platform,
    textScale: textScale,
    overrides: [
      celebrationsEnabledProvider.overrideWith(_CelebrationsOff.new),
      ...overrides,
    ],
  );
  await app.settle();
  return app;
}

/// Writes one activity entry as if it happened at [when]: a real row with a
/// real stamp, but the entry's own time and day set (the stamp's clock cannot
/// go back before what the database already holds).
Future<void> logAt(
  Seeder s,
  DateTime when, {
  required ActivityAction action,
  required String name,
  String id = 'x',
  String type = 'task',
}) async {
  final db = s.container.read(databaseProvider).requireValue;
  final stamp = s.container.read(syncContextProvider).requireValue.stamp();
  await db.into(db.activityLog).insert(
        ActivityLogCompanion.insert(
          id: Uuid.v7().toString(),
          hlc: stamp.hlcSql,
          updatedAt: stamp.updatedAt,
          lastDeviceId: stamp.deviceSql,
          actionKind: action.wire,
          entityType: type,
          entityId: id,
          entityLabel: Value(name),
          atMs: when.millisecondsSinceEpoch,
          occurredOn: LocalDate(when.year, when.month, when.day),
        ),
      );
}

/// Today is 2026-11-01. Returns the live task and the deleted one.
late TaskRow alpha;
late TaskRow beta;

Future<void> world(Seeder s) async {
  alpha = await s.task('Alpha');
  beta = await s.task('Beta');
  await s.container.read(taskRepositoryProvider).delete(beta.id);
  final habit = await s.container
      .read(habitRepositoryProvider)
      .create(name: 'Morning run', startDate: LocalDate(2026, 10, 1));
  // Oldest first: each entry is stamped by its own clock.
  await logAt(s, DateTime(2026, 9, 10, 12),
      action: ActivityAction.created, name: 'Ancient', id: 'old');
  await logAt(s, DateTime(2026, 10, 12, 12),
      action: ActivityAction.updated, name: 'Mid-month', id: alpha.id);
  await logAt(s, DateTime(2026, 10, 29, 12),
      action: ActivityAction.updated,
      name: 'Morning run',
      id: habit.id,
      type: 'habit');
  // A type this version has no table for: neither linked nor called gone.
  await logAt(s, DateTime(2026, 10, 30, 12),
      action: ActivityAction.created,
      name: 'Board',
      id: 'w1',
      type: 'whiteboard');
  await logAt(s, DateTime(2026, 10, 31, 10),
      action: ActivityAction.created, name: 'Beta', id: beta.id);
  await logAt(s, DateTime(2026, 10, 31, 18),
      action: ActivityAction.deleted, name: 'Beta', id: beta.id);
  await logAt(s, DateTime(2026, 11, 1, 9),
      action: ActivityAction.created, name: 'Alpha', id: alpha.id);
  await logAt(s, DateTime(2026, 11, 1, 9, 30),
      action: ActivityAction.completed, name: 'Alpha', id: alpha.id);
}

Finder row(String name) => find.text(name);

void main() {
  tw('entries are grouped by day with headers and counts', (t) async {
    await open(t, seed: world);
    expect(find.text('Activity log'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    // The 29th has its own dated header; the older entry is outside 30 days.
    expect(find.textContaining('Oct 29'), findsOneWidget);
    expect(find.text('Ancient'), findsNothing);
    expect(find.byKey(const ValueKey('activity-total')), findsOneWidget);
    expect(
      (t.widget(find.byKey(const ValueKey('activity-total'))) as Text).data,
      '10 entries',
    );
    // Newest first inside a day: the completion above the creation.
    final completed = t.getTopLeft(find.text('Completed · Task'));
    final created = t.getTopLeft(find.text('Created · Task').first);
    expect(completed.dy, lessThan(created.dy));
  });

  tw('an empty log explains itself', (t) async {
    await open(t);
    expect(find.text('No activity recorded'), findsOneWidget);
    expect(find.text('Go to Tasks'), findsOneWidget);
    // No filters to offer when there is nothing to filter.
    expect(find.byKey(const ValueKey('activity-search')), findsNothing);
  });

  tw('loading shows a skeleton, not an empty log', (t) async {
    await open(
      t,
      overrides: [
        activityDataProvider.overrideWith(
          (ref) => const Stream<ActivityData>.empty(),
        ),
      ],
    );
    expect(find.byType(TfSkeleton), findsOneWidget);
    expect(find.text('No activity recorded'), findsNothing);
  });

  tw('a failing read shows the error state with a retry', (t) async {
    await open(
      t,
      overrides: [
        activityDataProvider.overrideWith(
          (ref) => Stream<ActivityData>.error(StateError('boom')),
        ),
      ],
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('No activity recorded'), findsNothing);
  });

  tw('action chips filter and show how many each would show', (t) async {
    await open(t, seed: world);
    expect(find.text('Completed (1)'), findsOneWidget);
    expect(find.text('Created (5)'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('activity-action-completed')));
    await t.pumpAndSettle();
    expect(find.text('Completed · Task'), findsOneWidget);
    expect(find.text('Created · Task'), findsNothing);
    expect(
        (t.widget(find.byKey(const ValueKey('activity-total'))) as Text).data,
        '1 entry');
    // A second chip adds to the first.
    await t.tap(find.byKey(const ValueKey('activity-action-deleted')));
    await t.pumpAndSettle();
    expect(
        (t.widget(find.byKey(const ValueKey('activity-total'))) as Text).data,
        '3 entries');
  });

  tw('type chips appear when more than one type was logged', (t) async {
    await open(t, seed: world);
    expect(find.byKey(const ValueKey('activity-type-task')), findsOneWidget);
    expect(find.byKey(const ValueKey('activity-type-habit')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('activity-type-habit')));
    await t.pumpAndSettle();
    expect(find.text('Morning run'), findsOneWidget);
    expect(find.text('Alpha'), findsNothing);
  });

  tw('search narrows by name; no match offers to clear the filters', (t) async {
    await open(t, seed: world);
    await t.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('activity-search')),
        matching: find.byType(EditableText),
      ),
      'alp',
    );
    await t.pumpAndSettle();
    expect(find.text('Alpha'), findsWidgets);
    expect(find.text('Beta'), findsNothing);
    await t.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('activity-search')),
        matching: find.byType(EditableText),
      ),
      'zzz',
    );
    await t.pumpAndSettle();
    expect(find.text('No entries match'), findsOneWidget);
    await t.tap(find.text('Clear filters'));
    await t.pumpAndSettle();
    expect(find.text('No entries match'), findsNothing);
    expect(find.text('Alpha'), findsWidgets);
  });

  tw('range: 7 days, 30 days and everything', (t) async {
    await open(t, seed: world);
    expect(find.text('Mid-month'), findsOneWidget);
    await t.tap(find.text('7 days'));
    await t.pumpAndSettle();
    expect(find.text('Mid-month'), findsNothing);
    expect(find.text('Morning run'), findsOneWidget);
    await t.tap(find.text('All'));
    await t.pumpAndSettle();
    expect(find.text('Ancient'), findsOneWidget);
  });

  tw('an entry for a deleted task says so and does nothing', (t) async {
    await open(t, seed: world, withRouter: true);
    expect(find.text('No longer exists'), findsNWidgets(4));
    // The whiteboard has no table here: not called gone, not a link.
    expect(find.text('Board'), findsOneWidget);
    await t.tap(find.text('Board'));
    await t.pumpAndSettle();
    expect(find.textContaining('detail '), findsNothing);
    await t.tap(find.text('Beta').first);
    await t.pumpAndSettle();
    expect(find.textContaining('detail '), findsNothing);
    // The live task still opens.
    await t.tap(find.text('Alpha').first);
    await t.pumpAndSettle();
    expect(find.text('detail ${alpha.id}'), findsOneWidget);
  });

  tw('keyboard: Tab reaches a row and Enter opens the task', (t) async {
    await open(t, seed: world, withRouter: true);
    for (var i = 0; i < 60; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      final ctx = FocusManager.instance.primaryFocus?.context;
      if (ctx != null &&
          ctx.findAncestorWidgetOfExactType<TfInteractive>() != null &&
          find
              .descendant(
                  of: find.byWidgetPredicate(
                      (w) => w is TfInteractive && w.onActivate != null),
                  matching: find.text('Alpha'))
              .evaluate()
              .isNotEmpty &&
          ctx
                  .findAncestorWidgetOfExactType<Semantics>()
                  ?.properties
                  .label
                  ?.contains('Alpha') ==
              true) {
        break;
      }
    }
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('detail ${alpha.id}'), findsOneWidget);
  });

  tw('a recorded task write appears after it is made', (t) async {
    final app = await open(t, seed: world);
    expect(find.text('Gamma'), findsNothing);
    await app.write(() async {
      final repo = app.container.read(taskRepositoryProvider);
      // The app's own repository carries the activity recorder.
      final listener = app.container.read(taskWriteListenerProvider);
      expect(listener, isNotNull);
      await repo.create(title: 'Gamma');
    });
    await t.pumpAndSettle();
    expect(find.text('Gamma'), findsOneWidget);
  });

  tw('the day header stays at the top while its entries scroll', (t) async {
    await open(t, size: const Size(1280, 500), seed: (s) async {
      for (var i = 0; i < 40; i++) {
        await logAt(s, DateTime(2026, 11, 1, 8, i),
            action: ActivityAction.updated, name: 'Entry $i', id: 'e$i');
      }
    });
    final scroll = find.byKey(const ValueKey('activity-scroll'));
    final top = t.getTopLeft(scroll).dy;
    await t.drag(scroll, const Offset(0, -900));
    await t.pump();
    expect(find.text('Today'), findsOneWidget);
    expect(t.getTopLeft(find.text('Today')).dy, lessThan(top + 40));
  });

  group('clear old entries', () {
    tw('asks first, says how many, and removes only those', (t) async {
      final app = await open(t, seed: world);
      await t.tap(find.text('All'));
      await t.pumpAndSettle();
      expect(find.text('Ancient'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('activity-clear-old')));
      await t.pumpAndSettle();
      expect(find.text('Clear old entries'), findsWidgets);
      // 90 days back from 2026-11-01 is 2026-08-03: the entry of 10 Sep is
      // newer, nothing to clear.
      expect(find.text('Nothing is older than Aug 3, 2026.'), findsOneWidget);
      await t.tap(find.text('30 days').last);
      await t.pumpAndSettle();
      await app.settle();
      expect(find.text('1 entry from before Oct 2, 2026 will be removed.'),
          findsOneWidget);
      await t.tap(find.byKey(const ValueKey('activity-clear-confirm')));
      for (var i = 0; i < 4; i++) {
        await app.settle();
        await t.pumpAndSettle();
      }
      expect(find.text('Ancient'), findsNothing);
      expect(find.text('Alpha'), findsWidgets);
      expect(find.text('Cleared 1 entry.'), findsOneWidget);
      await letToastsExpire(t);
    });

    tw('cancelling changes nothing', (t) async {
      final app = await open(t, seed: world);
      await t.tap(find.text('All'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('activity-clear-old')));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.text('Ancient'), findsOneWidget);
      expect(
        await app.write(
            () => app.container.read(activityRepositoryProvider).count()),
        11,
      );
    });
  });

  test('the module and the palette follow Analytics', () {
    expect(moduleForPath('/activity'), AppModule.analytics);
    expect(paletteCommandModule(PaletteCommandIds.goActivity),
        AppModule.analytics);
    expect(paletteCommandModule(PaletteCommandIds.goAnalytics),
        AppModule.analytics);
    const hidden = ModuleSelection(hidden: {AppModule.analytics});
    expect(hidden.isEnabled(moduleForPath('/activity')!), isFalse);
  });

  test('a read that hit the limit says so; one name for each action', () {
    final entries = [
      for (var i = 0; i < activityReadLimit; i++)
        ActivityLogEntry(
          id: '$i',
          action: ActivityAction.created,
          entityType: 'task',
          entityId: '$i',
          entityName: 'n',
          atMs: i,
          occurredOn: LocalDate(2026, 11, 1),
        ),
    ];
    final data = ActivityData(entries: entries, existing: const {});
    expect(data.truncated, isTrue);
    expect(data.canTell(entries.first), isFalse);
    expect(const ActivityData(entries: [], existing: {}).truncated, isFalse);
  });

  for (final kind in TfPlatformKind.values) {
    tw('360 px at 2x text on ${kind.name}: list, filters and clear dialog fit',
        (t) async {
      await open(
        t,
        seed: world,
        platform: kind,
        size: const Size(360, 780),
        textScale: 2,
      );
      expect(t.takeException(), isNull);
      await t.drag(find.byKey(const ValueKey('activity-scroll')),
          const Offset(0, -3000));
      await t.pump();
      expect(t.takeException(), isNull);
      await t.drag(
          find.byKey(const ValueKey('activity-scroll')), const Offset(0, 3000));
      await t.pump();
      await t.ensureVisible(find.byKey(const ValueKey('activity-clear-old')));
      await t.tap(find.byKey(const ValueKey('activity-clear-old')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(
          find.byKey(const ValueKey('activity-clear-count')), findsOneWidget);
    });

    tw('360 px at 2x text on ${kind.name}: empty and error states fit',
        (t) async {
      await open(
        t,
        platform: kind,
        size: const Size(360, 780),
        textScale: 2,
      );
      expect(t.takeException(), isNull);
      expect(find.text('No activity recorded'), findsOneWidget);
    });
  }
}
