/// Today v2 (P12): the layout presets and their switch, the stored Custom
/// layout kept while a preset is tried, each new panel with its data, empty
/// and module-hidden states, the scoreboard numerals, and the layout at
/// 360 px with 2x text, in RTL, in dark and in every palette.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/dashboard_providers.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/theme_providers.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/dashboard/dashboard_model.dart';
import 'package:taskflow/src/features/dashboard/dashboard_providers.dart';
import 'package:taskflow/src/features/dashboard/today_board_providers.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/settings/appearance/appearance_screen.dart';
import 'package:taskflow/src/features/today/today_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/appearance_providers_test.dart' show FlakyStore;
import '../../support/pump_app.dart';
import '../../support/seed.dart';

/// Every test unmounts the screen at the end so no live stream stays open.
void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

Future<void> chooseLayout(Seeder s, TodayLayout layout) async {
  final store = await s.container.read(preferenceStoreProvider.future);
  await store.set(todayLayoutPreferenceKey, layout.name);
}

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  TodayLayout? layout,
  Size size = const Size(1440, 2600),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Locale? locale,
  List<Override> overrides = const [],
  Widget home = const TodayScreen(),

  /// Mounts the real app (shell and theme from the palette provider).
  bool useApp = false,
}) async {
  final app = await pumpApp(
    t,
    home: useApp ? null : home,
    useApp: useApp,
    size: size,
    textScale: textScale,
    brightness: brightness,
    locale: locale,
    now: DateTime(2026, 11, 1, 11, 10),
    overrides: overrides,
    seed: (s) async {
      if (layout != null) await chooseLayout(s, layout);
      await seed?.call(s);
    },
  );
  await app.settle();
  await t.pumpAndSettle();
  return app;
}

Future<String?> storedLayout(AppHarness a) => a.write(() async {
      final store = await a.container.read(preferenceStoreProvider.future);
      return store.get(todayLayoutPreferenceKey);
    });

Finder key(String k) => find.byKey(ValueKey(k));

/// Text with any narrow or no-break space read as a plain space (CLDR puts
/// U+202F before AM and PM).
Finder plain(String text) => find.byWidgetPredicate(
      (w) =>
          w is Text &&
          w.data?.replaceAll(RegExp('[\u202f\u00a0]'), ' ') == text,
    );

Future<void> tapKey(WidgetTester t, String k) async {
  await t.ensureVisible(key(k));
  await t.pumpAndSettle();
  await t.tap(key(k));
  await t.pumpAndSettle();
}

class _Hidden extends ModuleSelectionNotifier {
  _Hidden(this.off);

  final Set<AppModule> off;

  @override
  Future<ModuleSelection> build() async {
    var s = ModuleSelection.all;
    for (final m in off) {
      s = s.withEnabled(m, false);
    }
    return s;
  }
}

Override hide(Set<AppModule> off) =>
    moduleSelectionProvider.overrideWith(() => _Hidden(off));

/// A day with something in every panel.
Future<void> seedDay(Seeder s) async {
  final c = s.container;
  final tasks = c.read(taskRepositoryProvider);
  final launch = await s.project('Launch');
  await s.task('Send invoice', dueInDays: -2, project: launch);
  await s.task('Write notes', dueInDays: 0, priority: Priority.high);
  await s.task('Old done', dueInDays: 0, completed: true, project: launch);
  final block = await tasks.create(title: 'Plan sprint', estimateMinutes: 60);
  await c
      .read(schedulingRepositoryProvider)
      .scheduleBlock(block.id, date: testToday, startMinute: 9 * 60);
  await tasks.create(
    title: 'Call the plumber',
    dueDate: testToday,
    dueTimeMinute: 16 * 60,
  );
  final habit = await c
      .read(habitRepositoryProvider)
      .create(name: 'Walk', startDate: testToday.addDays(-10));
  await c
      .read(habitRepositoryProvider)
      .complete(habit.id, testToday.addDays(-1));
  final cash = await c.read(accountRepositoryProvider).create(
        name: 'Cash',
        kind: 'cash',
        openingBalance: const Money(0, Currency.pkr),
      );
  final tx = c.read(transactionRepositoryProvider);
  await tx.create(
    accountId: cash.id,
    type: EntryType.income,
    amount: const Money(500000, Currency.pkr),
    date: testToday,
  );
  await tx.create(
    accountId: cash.id,
    type: EntryType.expense,
    amount: const Money(120000, Currency.pkr),
    date: testToday,
  );
}

void main() {
  group('presets', () {
    tw('Balanced is the default: lead, tasks and three side panels', (t) async {
      final app = await open(t, seed: seedDay);
      expect(find.text('Layout: Balanced'), findsOneWidget);
      expect(key('today-lead'), findsOneWidget);
      expect(key('today-schedule'), findsOneWidget);
      expect(key('today-focus'), findsOneWidget);
      expect(key('today-habits'), findsOneWidget);
      expect(key('today-money'), findsNothing);
      expect(key('today-calendar'), findsNothing);
      expect(key('today-projects'), findsNothing);
      expect(key('dash-two-pane'), findsOneWidget);
      expect(await storedLayout(app), isNull, reason: 'looking writes nothing');
      expect(
        await app.write(
            () => app.container.read(dashboardWidgetRepositoryProvider).list()),
        isEmpty,
      );
    });

    tw('Simple: the lead number, quick add and the tasks only', (t) async {
      await open(t, seed: seedDay, layout: TodayLayout.simple);
      expect(key('today-lead'), findsOneWidget);
      expect(find.text('Write notes'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
      for (final k in [
        'today-schedule',
        'today-focus',
        'today-habits',
        'today-money',
      ]) {
        expect(key(k), findsNothing, reason: k);
      }
      // No counts row in Simple: one number, not a dashboard.
      expect(find.text('1 overdue'), findsNothing);
      // Nothing for a side pane: one column.
      expect(key('dash-two-pane'), findsNothing);
    });

    tw('Full: every panel, and the money card', (t) async {
      await open(t, seed: seedDay, layout: TodayLayout.full);
      for (final k in [
        'today-lead',
        'today-schedule',
        'today-focus',
        'today-habits',
        'today-calendar',
        'today-projects',
        'today-money',
      ]) {
        expect(key(k), findsOneWidget, reason: k);
      }
      expect(key('today-level'), findsNothing, reason: 'Level is off');
    });

    tw('Full without Money and Calendar hides their panels', (t) async {
      await open(
        t,
        seed: seedDay,
        layout: TodayLayout.full,
        overrides: [
          hide({AppModule.finance, AppModule.calendar})
        ],
      );
      expect(key('today-money'), findsNothing);
      expect(key('today-schedule'), findsNothing);
      expect(key('today-calendar'), findsNothing);
      expect(key('today-projects'), findsOneWidget);
      // The lead drops the count that belongs to the hidden module.
      expect(find.textContaining('planned'), findsNothing);
    });

    tw('the layout menu switches and remembers the choice', (t) async {
      final app = await open(t, seed: seedDay);
      await tapKey(t, 'dash-layout');
      await t.tap(find.text('Full dashboard').last);
      await t.pumpAndSettle();
      await app.settle();
      expect(await storedLayout(app), 'full');
      expect(find.text('Layout: Full dashboard'), findsOneWidget);
      expect(key('today-money'), findsOneWidget);
    });

    tw('a stored Custom layout survives trying a preset, and comes back',
        (t) async {
      final app = await open(t, seed: (s) async {
        final repo = s.container.read(dashboardWidgetRepositoryProvider);
        await repo.seedDefaults(['quickAdd', 'routine', 'tasks', 'rituals']);
        await repo.add(
          kind: 'note',
          configJson: '{"text":"My own note"}',
          size: 'small',
        );
        await s.task('Due now', dueInDays: 0);
      });
      final rows = await app.write(
        () => app.container.read(dashboardWidgetRepositoryProvider).list(),
      );
      // Arranged before presets existed: Today stays Custom.
      expect(find.text('Layout: Custom'), findsOneWidget);
      expect(find.text('My own note'), findsOneWidget);

      await tapKey(t, 'dash-layout');
      await t.tap(find.text('Simple').last);
      await t.pumpAndSettle();
      await app.settle();
      expect(find.text('My own note'), findsNothing);
      expect(key('dash-preset-offer'), findsOneWidget);
      expect(
        find.text('Showing the Simple layout. Your custom layout is kept.'),
        findsOneWidget,
      );
      final after = await app.write(
        () => app.container.read(dashboardWidgetRepositoryProvider).list(),
      );
      expect(
        [for (final r in after) '${r.id} ${r.hlc} ${r.enabled}'],
        [for (final r in rows) '${r.id} ${r.hlc} ${r.enabled}'],
        reason: 'a preset never writes the stored layout',
      );

      await tapKey(t, 'dash-back-custom');
      await app.settle();
      expect(await storedLayout(app), 'custom');
      expect(find.text('My own note'), findsOneWidget);
      expect(key('dash-preset-offer'), findsNothing);
    });

    tw(
        'Customise over a preset says what it edits; a change switches to '
        'Custom', (t) async {
      final app = await open(t, seed: seedDay);
      await tapKey(t, 'dash-customise');
      expect(key('dash-preset-note'), findsOneWidget);
      // The editor arranges Custom (the classic panels until stored).
      expect(find.text('Routine'), findsWidgets);
      await t.ensureVisible(find.byKey(const ValueKey('dash-hide')).first);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('dash-hide')).first);
      await t.pumpAndSettle();
      await app.settle();
      expect(await storedLayout(app), 'custom');
      expect(key('dash-preset-note'), findsNothing);
    });

    tw('Settings, Appearance offers the same four layouts', (t) async {
      final app = await open(
        t,
        home: const AppearanceScreen(),
        size: const Size(1440, 2400),
      );
      expect(key('appearance-today-layout'), findsOneWidget);
      for (final name in ['Simple', 'Balanced', 'Full dashboard', 'Custom']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      await t.ensureVisible(key('today-layout-simple'));
      await t.pumpAndSettle();
      await t.tap(key('today-layout-simple'));
      await t.pumpAndSettle();
      await app.settle();
      expect(await storedLayout(app), 'simple');
    });

    tw('a layout that cannot be saved says so and changes nothing', (t) async {
      final store = FlakyStore()..failWrites = true;
      await open(
        t,
        overrides: [
          preferenceStoreProvider.overrideWith((ref) async => store),
        ],
      );
      await tapKey(t, 'dash-layout');
      await t.tap(find.text('Full dashboard').last);
      await t.pumpAndSettle();
      expect(find.text('Layout: Balanced'), findsOneWidget);
      expect(
        find.text('The layout could not be saved. Nothing was changed.'),
        findsOneWidget,
      );
    });

    tw('the Appearance theme cards sit two to a row on a wide window',
        (t) async {
      await open(
        t,
        home: const AppearanceScreen(),
        size: const Size(1440, 2400),
      );
      final grove = t.getTopLeft(key('theme-grove'));
      final groups = TfPalettes.grouped().toList();
      final calm = groups.firstWhere((g) => g.$2.length >= 2).$2;
      final a = t.getTopLeft(key('theme-${calm[0].id}'));
      final b = t.getTopLeft(key('theme-${calm[1].id}'));
      expect(a.dy, b.dy, reason: 'side by side');
      expect(b.dx, greaterThan(a.dx + 300));
      expect(grove, isNotNull);
    });

    tw('and one to a row on a phone', (t) async {
      await open(
        t,
        home: const AppearanceScreen(),
        size: const Size(390, 4000),
      );
      final calm =
          TfPalettes.grouped().toList().firstWhere((g) => g.$2.length >= 2).$2;
      final a = t.getTopLeft(key('theme-${calm[0].id}'));
      final b = t.getTopLeft(key('theme-${calm[1].id}'));
      expect(b.dy, greaterThan(a.dy));
    });
  });

  group('panels', () {
    tw(
        'lead: open items in the numerals face, a ring that says it in '
        'words, and quiet counts', (t) async {
      final handle = t.ensureSemantics();
      await open(t, seed: seedDay);
      // Open: Send invoice, Write notes, Call the plumber; done: Old done.
      final figure = t.widget<Text>(key('today-lead-figure'));
      expect(figure.data, '3');
      final fonts = TfPalettes.byId(TfPalettes.defaultId)!.fonts;
      expect(figure.style!.fontFamily, contains(fonts.numerals));
      expect(
        figure.style!.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(find.bySemanticsLabel('1 of 4 done today'), findsOneWidget);
      expect(find.text('tasks left today'), findsOneWidget);
      expect(plain('Next: 4:00 PM, Call the plumber'), findsOneWidget);
      expect(find.text('1 overdue'), findsOneWidget);
      expect(find.text('1 done'), findsOneWidget);
      expect(find.text('2 planned'), findsOneWidget);
      handle.dispose();
    });

    tw('lead in Etch: the scoreboard face', (t) async {
      final etch = TfPalettes.byId('etch')!;
      await open(
        t,
        seed: seedDay,
        useApp: true,
        overrides: [activePaletteProvider.overrideWithValue(etch)],
      );
      final figure = t.widget<Text>(key('today-lead-figure'));
      expect(figure.style!.fontFamily, contains('BigShouldersDisplay'));
      final digits = t.widget<Text>(key('today-focus-digits'));
      expect(digits.style!.fontFamily, contains('BigShouldersDisplay'));
    });

    tw('lead on a clear day says so', (t) async {
      await open(t, layout: TodayLayout.simple);
      expect(find.text('Nothing due today'), findsOneWidget);
      expect(t.widget<Text>(key('today-lead-figure')).data, '0');
    });

    tw('schedule: blocks and due times in order with the now line between',
        (t) async {
      await open(t, seed: seedDay);
      final block = t.getTopLeft(find.text('Plan sprint')).dy;
      final now = t.getTopLeft(key('today-now-line')).dy;
      final due = t.getTopLeft(find.text('Call the plumber').last).dy;
      expect(block, lessThan(now));
      expect(now, lessThan(due));
      expect(plain('9:00 AM to 10:00 AM'), findsOneWidget);
      expect(plain('Due at 4:00 PM'), findsOneWidget);
      expect(plain('Now, 11:10 AM'), findsOneWidget);
    });

    tw('schedule: nothing timed is a sentence and a way to plan', (t) async {
      await open(t);
      expect(
        find.text('Nothing is planned at a set time today.'),
        findsOneWidget,
      );
      expect(find.text('Plan the day'), findsOneWidget);
      expect(key('today-now-line'), findsNothing);
    });

    tw('calendar: the month with today named and marked', (t) async {
      final handle = t.ensureSemantics();
      await open(t, seed: seedDay, layout: TodayLayout.full);
      expect(find.text('November 2026'), findsOneWidget);
      // The day itself, and the grid's own label, which names the chosen
      // day (today until the keyboard or a screen reader moves it; P16-K1).
      expect(
        find.bySemanticsLabel(RegExp(r'^Sunday, November 1, today, 3 tasks$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(
            r'^Days of this month\. Chosen day: Sunday, November 1, today, 3 tasks')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'November 2, nothing planned')),
        findsOneWidget,
      );
      handle.dispose();
    });

    tw('focus: Start runs the session here and on the Focus screen', (t) async {
      final app = await open(t);
      expect(find.text('25:00'), findsOneWidget);
      await tapKey(t, 'today-focus-start');
      await app.settle();
      expect(key('today-focus-pause'), findsOneWidget);
      await tapKey(t, 'today-focus-pause');
      await app.settle();
      expect(key('today-focus-resume'), findsOneWidget);
    });

    tw('habits: today\'s habits with their dots, and a check that logs it',
        (t) async {
      final app = await open(t, seed: seedDay);
      expect(find.text('Walk'), findsOneWidget);
      expect(find.text('0 of 1 done'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Done today: Walk'));
      await t.pumpAndSettle();
      await app.settle();
      expect(find.text('1 of 1 done'), findsOneWidget);
    });

    tw('habits: none at all invites one', (t) async {
      await open(t);
      expect(
        find.text('Add a habit to see it here each day.'),
        findsOneWidget,
      );
    });

    tw('projects: progress per active project', (t) async {
      final handle = t.ensureSemantics();
      await open(t, seed: seedDay, layout: TodayLayout.full);
      expect(
        find.bySemanticsLabel('Launch: 1 of 2 tasks done, 50 percent'),
        findsOneWidget,
      );
      handle.dispose();
    });

    tw('projects: none with open work says so', (t) async {
      await open(t, layout: TodayLayout.full);
      expect(find.text('No active project has open tasks.'), findsOneWidget);
    });

    tw('money: net, income and spending this month, no budget yet', (t) async {
      await open(t, seed: seedDay, layout: TodayLayout.full);
      expect(key('today-money-net'), findsOneWidget);
      expect(find.text('Income'), findsOneWidget);
      expect(find.text('Spent'), findsOneWidget);
      expect(find.text('No budget is set this month.'), findsOneWidget);
    });

    tw('money: the budget is anchored, spent of budgeted (P13-T04)', (t) async {
      await open(
        t,
        layout: TodayLayout.full,
        seed: (s) async {
          final c = s.container;
          final cash = await c.read(accountRepositoryProvider).create(
                name: 'Cash',
                kind: 'cash',
                openingBalance: const Money(0, Currency.pkr),
              );
          final food = await c
              .read(financeCategoryRepositoryProvider)
              .create(name: 'Groceries', kind: 'expense');
          await c.read(budgetRepositoryProvider).setLimit(
                categoryId: food.id,
                month: LocalMonth(testToday.year, testToday.month),
                limit: const Money(400000, Currency.pkr),
              );
          await c.read(transactionRepositoryProvider).create(
                accountId: cash.id,
                type: EntryType.expense,
                amount: const Money(50000, Currency.pkr),
                categoryId: food.id,
                date: testToday,
              );
        },
      );
      expect(
        t.widget<Text>(key('today-money-budget')).data,
        '₨ 500.00 of ₨ 4,000.00 budgeted, 12% used',
      );
    });

    tw('money: an empty month says so instead of zeros', (t) async {
      await open(t, layout: TodayLayout.full);
      expect(find.text('Nothing is recorded this month yet.'), findsOneWidget);
      expect(key('today-money-net'), findsNothing);
    });

    tw('level: added in Customise, compact, gone with the Habits module',
        (t) async {
      await open(
        t,
        seed: (s) async {
          final repo = s.container.read(dashboardWidgetRepositoryProvider);
          await repo.seedDefaults(['quickAdd', 'routine', 'tasks', 'rituals']);
          await repo.add(kind: 'level', configJson: '{}', size: 'small');
        },
      );
      expect(key('today-level'), findsOneWidget);
      expect(find.text('Level 1'), findsOneWidget);
    });

    tw('level: hidden while Habits (and progress) is hidden', (t) async {
      await open(
        t,
        overrides: [
          hide({AppModule.habits})
        ],
        seed: (s) async {
          final repo = s.container.read(dashboardWidgetRepositoryProvider);
          await repo.seedDefaults(['quickAdd', 'routine', 'tasks', 'rituals']);
          await repo.add(kind: 'level', configJson: '{}', size: 'small');
        },
      );
      expect(key('today-level'), findsNothing);
    });

    tw('a panel that fails is its own small error; the rest carry on',
        (t) async {
      await open(
        t,
        seed: seedDay,
        overrides: [
          todayScheduleProvider.overrideWith(
            (ref) => Stream<List<TodayScheduleEntry>>.error(
              StateError('boom'),
            ),
          ),
        ],
      );
      expect(find.textContaining('boom'), findsNothing);
      expect(key('today-schedule'), findsOneWidget);
      expect(find.text('Plan sprint'), findsNothing);
      expect(find.text('Write notes'), findsOneWidget);
      expect(key('today-habits'), findsOneWidget);
      expect(find.text('Walk'), findsOneWidget);
    });
  });

  group('layout matrix', () {
    for (final layout in [TodayLayout.simple, TodayLayout.full]) {
      for (final b in Brightness.values) {
        tw('${layout.name} at 360 px with 2x text, ${b.name}', (t) async {
          await open(
            t,
            seed: seedDay,
            layout: layout,
            size: const Size(360, 3200),
            textScale: 2,
            brightness: b,
          );
          expect(t.takeException(), isNull);
          expect(key('dash-two-pane'), findsNothing);
          expect(key('today-lead'), findsOneWidget);
        });
      }
    }

    tw('Full in Arabic, right to left, at 360 px', (t) async {
      await open(
        t,
        seed: seedDay,
        layout: TodayLayout.full,
        size: const Size(360, 3200),
        locale: const Locale('ar'),
      );
      expect(t.takeException(), isNull);
      final ctx = t.element(key('today-lead'));
      expect(Directionality.of(ctx), TextDirection.rtl);
      // Figures and timers keep reading left to right.
      final digits = t.element(key('today-focus-digits'));
      expect(Directionality.of(digits), TextDirection.ltr);
    });

    tw('Full on a phone stacks the panels in reading order', (t) async {
      await open(
        t,
        seed: seedDay,
        layout: TodayLayout.full,
        size: const Size(390, 3600),
      );
      double y(String k) => t.getTopLeft(key(k)).dy;
      expect(y('today-lead'), lessThan(y('today-schedule')));
      expect(y('today-projects'), lessThan(y('today-schedule')));
      expect(y('today-schedule'), lessThan(y('today-focus')));
      expect(y('today-calendar'), lessThan(y('today-habits')));
    });

    for (final p in TfPalettes.all) {
      for (final b in Brightness.values) {
        tw('${p.id} ${b.name}: Full draws with no exception', (t) async {
          await open(
            t,
            seed: seedDay,
            layout: TodayLayout.full,
            brightness: b,
            useApp: true,
            overrides: [activePaletteProvider.overrideWithValue(p)],
          );
          expect(t.takeException(), isNull);
          final rule = t.widget<Container>(key('today-rule'));
          expect(rule.color, p.colorsFor(b).signalFill);
        });
      }
    }
  });

  group('providers', () {
    test('the layout choice loads, persists and puts back a failed write',
        () async {
      final store = FlakyStore()..values[todayLayoutPreferenceKey] = 'full';
      final c = ProviderContainer(
        overrides: [preferenceStoreProvider.overrideWith((ref) async => store)],
      );
      addTearDown(c.dispose);
      expect(await c.read(todayLayoutProvider.future), TodayLayout.full);
      await c.read(todayLayoutProvider.notifier).set(TodayLayout.simple);
      expect(store.values[todayLayoutPreferenceKey], 'simple');
      store.failWrites = true;
      await expectLater(
        c.read(todayLayoutProvider.notifier).set(TodayLayout.custom),
        throwsStateError,
      );
      expect(c.read(todayLayoutProvider).value, TodayLayout.simple);
    });

    test('an unreadable or unknown value is no choice', () async {
      final store = FlakyStore()..values[todayLayoutPreferenceKey] = 'mosaic';
      final c = ProviderContainer(
        overrides: [preferenceStoreProvider.overrideWith((ref) async => store)],
      );
      addTearDown(c.dispose);
      expect(await c.read(todayLayoutProvider.future), isNull);
    });

    tw('the board resolves the shown layout from the choice', (t) async {
      final app = await open(t, layout: TodayLayout.simple);
      final sub = app.container.listen(todayBoardProvider, (_, __) {});
      final board = sub.read();
      expect(board.layout, TodayLayout.simple);
      expect(board.shown.stored, isFalse);
      expect(board.custom.stored, isFalse);
      sub.close();
      final layout = app.container.listen(dashboardLayoutProvider, (_, __) {});
      expect(layout.read().value?.stored, isFalse);
      layout.close();
    });

    tw('money glance: the month in the finance currency', (t) async {
      final app = await open(t, seed: seedDay, layout: TodayLayout.full);
      final sub = app.container.listen(todayMoneyProvider, (_, __) {});
      await app.settle();
      final g = sub.read().requireValue;
      expect(g.income, const Money(500000, Currency.pkr));
      expect(g.spent, const Money(120000, Currency.pkr));
      expect(g.net, const Money(380000, Currency.pkr));
      expect(g.budgetUsedPercent, isNull);
      sub.close();
    });
  });
}
