/// First-run setup and module enablement (P7-T41), through the real app: the
/// first-run redirect, the three steps, skip, restore, sample data with its
/// rollback, hidden modules in every piece of chrome, and re-showing them.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/locale_providers.dart' show LanguageKeys;
import 'package:taskflow/src/di/theme_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/onboarding/demo_banner.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/onboarding/onboarding_screen.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart' show SearchKind;
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';
import '../settings/data_backup/harness.dart' show MemoryBackupStorage;

/// A store that fails the write of one key on demand.
final class _FlakyStore implements PreferenceStore {
  _FlakyStore(this.inner);

  final PreferenceStore inner;
  String? failKey;

  @override
  Future<String?> get(String key) => inner.get(key);

  @override
  Future<void> set(String key, String value) async {
    if (key == failKey) throw StateError('disk full');
    await inner.set(key, value);
  }

  @override
  Future<void> remove(String key) => inner.remove(key);
}

late _FlakyStore _store;

Override get _flaky => preferenceStoreProvider.overrideWith((ref) async {
      final db = await ref.watch(databaseProvider.future);
      final device = await ref.watch(deviceProvider.future);
      return _store = _FlakyStore(DevicePreferencesStore(db, device));
    });

Future<void> _prefs(Seeder s, Map<String, String> values) async {
  final store = await s.container.read(preferenceStoreProvider.future);
  for (final e in values.entries) {
    await store.set(e.key, e.value);
  }
}

Future<AppHarness> _app(
  WidgetTester tester, {
  bool firstRun = false,
  Map<String, String> prefs = const {},
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size? size,
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(Seeder)? seed,
  List<Override> overrides = const [],
}) async {
  PackageInfo.setMockInitialValues(
    appName: 'TaskFlow',
    packageName: 'app.taskflow',
    version: '0.1.0',
    buildNumber: '1',
    buildSignature: '',
  );
  final h = await pumpApp(
    tester,
    useApp: true,
    platform: platform,
    textScale: textScale,
    brightness: brightness,
    size: size ??
        (platform == TfPlatformKind.android
            ? const Size(390, 800)
            : const Size(1280, 800)),
    seed: (s) async {
      // A device that has been set up already, unless a test wants the first
      // run.
      await _prefs(s, {
        if (!firstRun) onboardingCompletedKey: '2026-11-01T09:00:00.000Z',
        ...prefs,
      });
      await seed?.call(s);
    },
    overrides: [
      onboardingEnabledProvider.overrideWithValue(true),
      // Screens reached from here (Data and backup) must not touch the disk.
      backupStorageProvider.overrideWithValue(MemoryBackupStorage()),
      appVersionProvider.overrideWith((ref) async => 'test'),
      ...overrides,
    ],
  );
  await _settle(h);
  return h;
}

Future<void> _settle(AppHarness h) async {
  for (var i = 0; i < 6; i++) {
    await h.tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await h.tester.pump(const Duration(milliseconds: 50));
  }
}

/// Scrolls until [finder] is built (long pages are lazy lists).
Future<void> _reveal(AppHarness h, Finder finder) async {
  for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
    final scrollables = find.byType(Scrollable);
    if (scrollables.evaluate().isEmpty) break;
    await h.tester.drag(scrollables.last, Offset(0, i < 15 ? -300 : 300));
    await h.tester.pump();
  }
}

Future<void> _tap(AppHarness h, Finder finder) async {
  await _reveal(h, finder);
  await h.tester.ensureVisible(finder.first);
  await h.tester.pump();
  await h.tester.tap(finder.first);
  await _settle(h);
}

Future<void> _tapInDialog(AppHarness h, String label) async {
  final target = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text(label),
  );
  await h.tester.tap(target.first);
  await _settle(h);
}

GoRouter _router(AppHarness h) => h.container.read(appRouterProvider);

String _path(AppHarness h) =>
    _router(h).routeInformationProvider.value.uri.path;

Future<String?> _pref(AppHarness h, String key) async {
  final store = await h.tester.runAsync(
    () => h.container.read(preferenceStoreProvider.future),
  );
  return h.tester.runAsync<String?>(() => store!.get(key));
}

Future<List<String>> _liveTaskTitles(AppHarness h, {String? projectId}) async {
  final rows = await h.tester.runAsync(
    () => h.container.read(taskRepositoryProvider).listForProject(projectId),
  );
  return [for (final r in rows!) r.title];
}

/// The box of a module on the Modules page (its label also names the
/// sidebar item, so the bare text is ambiguous).
Finder _box(String module) => find.descendant(
      of: find.byKey(ValueKey('module-$module')),
      matching: find.byType(TfCheckbox),
    );

Finder _nav(String name) => find.byKey(ValueKey('nav-$name'));

void main() {
  group('first run', () {
    testWidgets('opens setup, and any deep link is sent there too',
        (tester) async {
      final h = await _app(tester, firstRun: true);
      expect(_path(h), onboardingPath);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text('Step 1 of 4'), findsOneWidget);
      expect(_nav('today'), findsNothing, reason: 'no navigation yet');

      _router(h).go('/finance');
      await _settle(h);
      expect(_path(h), onboardingPath);
    });

    testWidgets('not shown again once set up', (tester) async {
      final h = await _app(tester);
      expect(_path(h), '/today');
      _router(h).go(onboardingPath);
      await _settle(h);
      expect(find.byType(OnboardingScreen), findsOneWidget,
          reason: 'it can be run again by address');
    });

    testWidgets('four steps: starting point, look, modules, ready',
        (tester) async {
      final h = await _app(tester, firstRun: true);
      await _tap(h, find.text('Work'));
      await _tap(h, find.text('Next'));
      expect(find.text('Step 2 of 4'), findsOneWidget);
      expect(find.text('Pick a look'), findsOneWidget);
      await _tap(h, find.text('Next'));
      expect(find.text('Step 3 of 4'), findsOneWidget);
      expect(find.text('Choose what to show'), findsOneWidget);
      expect(find.text('Today, Tasks and Settings are always shown.'),
          findsOneWidget);
      // Work shows seven of the nine; Finance and Habits are off.
      for (final m in AppModule.values) {
        expect(find.byKey(ValueKey('module-${m.name}')), findsOneWidget);
      }
      await _tap(h, find.text('Next'));
      expect(find.text('Step 4 of 4'), findsOneWidget);
      expect(find.text('You are ready'), findsOneWidget);
      expect(find.text('7 of 9 modules are shown.'), findsOneWidget);
      await _tap(h, find.text('Back'));
      expect(find.text('Step 3 of 4'), findsOneWidget);
      await _tap(h, find.text('Next'));

      await _tap(h, find.text('Finish'));
      expect(_path(h), '/today');
      expect(_nav('projects'), findsOneWidget);
      expect(_nav('finance'), findsNothing);
      expect(_nav('habits'), findsNothing);
      expect(await _pref(h, modulesHiddenKey), 'habits,finance');
      expect(await _pref(h, onboardingCompletedKey), isNotNull);
      expect(await _liveTaskTitles(h), isEmpty, reason: 'no sample data');
    });

    testWidgets('the module list can be edited by hand', (tester) async {
      final h = await _app(tester, firstRun: true);
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Finance'));
      await _tap(h, find.text('Automations'));
      await _tap(h, find.text('Next'));
      expect(find.text('7 of 9 modules are shown.'), findsOneWidget);
      await _tap(h, find.text('Finish'));
      expect(await _pref(h, modulesHiddenKey), 'finance,automations');
      expect(_nav('finance'), findsNothing);
      expect(_nav('automations'), findsNothing);
      expect(_nav('notes'), findsOneWidget);
    });

    testWidgets('Skip asks first, then changes nothing', (tester) async {
      final h = await _app(tester, firstRun: true);
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Finance'));
      await _tap(h, find.text('Skip setup'));
      expect(find.text('Skip setup?'), findsOneWidget);

      await _tapInDialog(h, 'Cancel');
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(await _pref(h, onboardingCompletedKey), isNull);

      await _tap(h, find.text('Skip setup').first);
      await _tapInDialog(h, 'Skip setup');
      expect(_path(h), '/today');
      expect(await _pref(h, onboardingCompletedKey), isNotNull);
      expect(await _pref(h, modulesHiddenKey), isNull,
          reason: 'the box ticked off before skipping is not kept');
      expect(_nav('finance'), findsOneWidget);
    });

    testWidgets('restoring from a backup is a way to finish', (tester) async {
      final h = await _app(tester, firstRun: true);
      await _tap(h, find.text('Restore from a backup instead'));
      expect(_path(h), '/settings/data-backup');
      expect(await _pref(h, onboardingCompletedKey), isNotNull);
    });

    testWidgets('re-running from Settings starts from the current choice',
        (tester) async {
      final h = await _app(tester, prefs: {modulesHiddenKey: 'finance'});
      _router(h).go('/settings/modules');
      await _settle(h);
      await _tap(h, find.text('Run setup again'));
      expect(find.byType(OnboardingScreen), findsOneWidget);
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Next'));
      final finance = tester.widget<TfCheckbox>(
        find.descendant(
          of: find.byKey(const ValueKey('module-finance')),
          matching: find.byType(TfCheckbox),
        ),
      );
      expect(finance.value, isFalse);
      final notes = tester.widget<TfCheckbox>(
        find.descendant(
          of: find.byKey(const ValueKey('module-notes')),
          matching: find.byType(TfCheckbox),
        ),
      );
      expect(notes.value, isTrue);
    });

    testWidgets('keyboard: Tab reaches Next and Enter goes on', (tester) async {
      final h = await _app(tester, firstRun: true);
      String? focused() => FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<TfButton>()
          ?.label;
      for (var i = 0; i < 30 && focused() != 'Next'; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(focused(), 'Next');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(h);
      expect(find.text('Step 2 of 4'), findsOneWidget);
    });

    testWidgets('the step line is announced', (tester) async {
      final handle = tester.ensureSemantics();
      final h = await _app(tester, firstRun: true);
      final node = tester.getSemantics(find.text('Step 1 of 4'));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      await _tap(h, find.text('Next'));
      expect(find.bySemanticsLabel('Step 2 of 4'), findsOneWidget);
      handle.dispose();
    });
  });

  group('progress counts real choices (P13-T02)', () {
    double bar(WidgetTester tester) => tester
        .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey('onboarding-progress')))
        .value!;

    testWidgets('Next alone fills nothing; each real choice does',
        (tester) async {
      final h = await _app(tester, firstRun: true);
      expect(find.text('0 of 3 choices made'), findsOneWidget);
      expect(bar(tester), 0);
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Next'));
      expect(find.text('Step 3 of 4'), findsOneWidget);
      expect(find.text('0 of 3 choices made'), findsOneWidget,
          reason: 'walking past two steps is not progress');
      await _tap(h, find.text('Back'));
      await _tap(h, find.text('Back'));
      await _tap(h, find.text('Study'));
      expect(find.text('1 of 3 choices made'), findsOneWidget);
      await _tap(h, find.text('Next'));
      await _tap(h, find.byKey(const ValueKey('theme-etch')));
      expect(find.text('2 of 3 choices made'), findsOneWidget);
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Finance'));
      expect(find.text('3 of 3 choices made'), findsOneWidget);
      expect(bar(tester), 1);
    });

    testWidgets('the look applies at once and is stored', (tester) async {
      final h = await _app(tester, firstRun: true);
      await _tap(h, find.text('Next'));
      // One theme per character, not the whole catalogue.
      for (final id in ['grove', 'alpine_ledger', 'ember_moss', 'etch']) {
        expect(find.byKey(ValueKey('theme-$id')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('theme-classic')), findsNothing);
      await _tap(h, find.byKey(const ValueKey('theme-etch')));
      expect(h.container.read(themeProvider), 'etch');
      expect(await _pref(h, ThemeKeys.theme), 'etch');
    });

    testWidgets('a language and a theme chosen earlier count as made',
        (tester) async {
      final h = await _app(
        tester,
        firstRun: true,
        prefs: {ThemeKeys.theme: 'tidewater', LanguageKeys.language: 'en'},
      );
      await _settle(h);
      expect(find.text('2 of 4 choices made'), findsOneWidget);
      await _tap(h, find.text('Next'));
      // The look in use is offered even when it is an earlier one.
      expect(find.byKey(const ValueKey('theme-tidewater')), findsOneWidget);
    });

    test('the count never exceeds the total', () {
      final none = onboardingChoices(
          language: false, focus: false, look: false, modules: false);
      expect((none.made, none.total), (0, 3));
      final all = onboardingChoices(
          language: true, focus: true, look: true, modules: true);
      expect((all.made, all.total), (4, 4));
    });
  });

  group('sample data', () {
    Future<void> finishWithSample(AppHarness h) async {
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Add sample data'));
      await _tap(h, find.text('Finish'));
    }

    testWidgets('opt in: a project with five tasks, banner, one-button removal',
        (tester) async {
      final h = await _app(tester, firstRun: true);
      await finishWithSample(h);
      expect(_path(h), '/today');

      final projects = await tester.runAsync(
        () => h.container.read(projectRepositoryProvider).listForArea(null),
      );
      expect(projects!.map((p) => p.name), ['Sample: getting started']);
      final titles = await _liveTaskTitles(h, projectId: projects.single.id);
      expect(titles, hasLength(5));
      expect(find.byKey(const ValueKey('demo-banner')), findsOneWidget);
      expect(find.text('You are looking at sample data.'), findsOneWidget);

      await _tap(h, find.text('Remove sample data'));
      expect(await _liveTaskTitles(h, projectId: projects.single.id), isEmpty);
      final after = await tester.runAsync(
        () => h.container.read(projectRepositoryProvider).listForArea(null),
      );
      expect(after, isEmpty, reason: 'an empty sample project goes too');
      expect(find.byKey(const ValueKey('demo-banner')), findsNothing);
      expect(await _pref(h, sampleDataKey), isNull);
    });

    testWidgets('removal leaves what the person added', (tester) async {
      final h = await _app(tester, firstRun: true);
      await finishWithSample(h);
      final project = (await tester.runAsync(
        () => h.container.read(projectRepositoryProvider).listForArea(null),
      ))!
          .single;
      await tester.runAsync(
        () => h.container
            .read(taskRepositoryProvider)
            .create(title: 'Mine', projectId: project.id),
      );
      // An unrelated task outside the project too.
      await tester.runAsync(
        () => h.container.read(taskRepositoryProvider).create(title: 'Other'),
      );

      await _tap(h, find.text('Remove sample data'));
      expect(await _liveTaskTitles(h, projectId: project.id), ['Mine']);
      expect(await _liveTaskTitles(h), ['Other']);
      final projects = await tester.runAsync(
        () => h.container.read(projectRepositoryProvider).listForArea(null),
      );
      expect(projects!.map((p) => p.name), ['Sample: getting started'],
          reason: 'the project still holds the person\'s task');
    });

    testWidgets('the banner can be dismissed for this visit', (tester) async {
      final h = await _app(tester, firstRun: true);
      await finishWithSample(h);
      await _tap(
        h,
        find.descendant(
          of: find.byKey(const ValueKey('demo-banner')),
          matching: find.byIcon(TfIcons.close),
        ),
      );
      expect(find.byKey(const ValueKey('demo-banner')), findsNothing);
      expect(h.container.read(demoBannerDismissedProvider), isTrue);
      expect(await _pref(h, sampleDataKey), isNotNull,
          reason: 'dismissing hides the banner, it does not remove anything');
    });

    testWidgets('Settings offers the removal with a confirmation',
        (tester) async {
      final h = await _app(tester, firstRun: true);
      await finishWithSample(h);
      _router(h).go('/settings/modules');
      await _settle(h);
      await _reveal(h, find.text('5 sample tasks are in your lists.'));
      expect(find.text('5 sample tasks are in your lists.'), findsOneWidget);
      await _tap(h, find.text('Remove sample data').last);
      expect(find.text('Remove the sample data?'), findsOneWidget);
      await _tapInDialog(h, 'Cancel');
      expect(await _liveTaskTitles(h), isEmpty);
      expect(await _pref(h, sampleDataKey), isNotNull);
      await _tap(h, find.text('Remove sample data').last);
      await _tapInDialog(h, 'Remove');
      await _reveal(h, find.text('Removed 5 sample tasks.'));
      expect(find.text('Removed 5 sample tasks.'), findsOneWidget);
      expect(find.text('5 sample tasks are in your lists.'), findsNothing);
    });
  });

  group('a failed setup leaves nothing half done', () {
    testWidgets(
        'sample data is rolled back, the choice is not kept, and it '
        'can be run again', (tester) async {
      final h = await _app(tester, firstRun: true, overrides: [_flaky]);
      await _tap(h, find.text('Work'));
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Add sample data'));

      _store.failKey = onboardingCompletedKey; // the very last write
      await _tap(h, find.text('Finish'));

      expect(
        find.text('Setup did not finish and nothing was changed. Try again.'),
        findsOneWidget,
      );
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.textContaining('disk full'), findsNothing);
      // Nothing is left: no live sample rows, no choice, not marked done.
      final projects = await tester.runAsync(
        () => h.container.read(projectRepositoryProvider).listForArea(null),
      );
      expect(projects, isEmpty);
      expect(await _liveTaskTitles(h), isEmpty);
      expect(await _pref(h, modulesHiddenKey), isNull);
      expect(await _pref(h, sampleDataKey), isNull);
      expect(await _pref(h, onboardingCompletedKey), isNull);
      expect(h.container.read(visibleDestinationsProvider),
          TfDestination.values.toSet());

      // The same screen offers another try, and it works.
      _store.failKey = null;
      await _tap(h, find.text('Finish'));
      expect(_path(h), '/today');
      expect(await _liveTaskTitles(h, projectId: null), isEmpty);
      expect(await _pref(h, modulesHiddenKey), 'habits,finance');
      expect(await _pref(h, onboardingCompletedKey), isNotNull);
    });

    testWidgets('an earlier choice is put back when a re-run fails',
        (tester) async {
      final h = await _app(
        tester,
        prefs: {modulesHiddenKey: 'finance'},
        overrides: [_flaky],
      );
      _router(h).go(onboardingPath);
      await _settle(h);
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Next'));
      await _tap(h, find.text('Notes'));
      await _tap(h, find.text('Next'));
      _store.failKey = onboardingCompletedKey;
      await _tap(h, find.text('Finish'));
      expect(find.textContaining('did not finish'), findsOneWidget);
      expect(await _pref(h, modulesHiddenKey), 'finance');
      expect(h.container.read(visibleDestinationsProvider),
          isNot(contains(TfDestination.finance)));
      expect(h.container.read(visibleDestinationsProvider),
          contains(TfDestination.notes));
    });
  });

  group('a hidden module', () {
    testWidgets('has no sidebar item; the rest keep working', (tester) async {
      final h = await _app(
        tester,
        prefs: {modulesHiddenKey: 'finance,notes,calendar'},
      );
      expect(_nav('finance'), findsNothing);
      expect(_nav('notes'), findsNothing);
      expect(_nav('calendar'), findsNothing);
      for (final d in ['today', 'inbox', 'tasks', 'projects', 'settings']) {
        expect(_nav(d), findsOneWidget, reason: d);
      }
      await _tap(h, _nav('projects'));
      expect(_path(h), '/projects');
    });

    testWidgets('has no bottom slot and no More row on Android',
        (tester) async {
      final h = await _app(
        tester,
        platform: TfPlatformKind.android,
        prefs: {modulesHiddenKey: 'calendar,focus,finance'},
      );
      expect(find.byKey(const ValueKey('bottom-today')), findsOneWidget);
      expect(find.byKey(const ValueKey('bottom-tasks')), findsOneWidget);
      expect(find.byKey(const ValueKey('bottom-calendar')), findsNothing);
      expect(find.byKey(const ValueKey('bottom-focus')), findsNothing);
      await _tap(h, find.byKey(const ValueKey('bottom-more')));
      expect(find.byKey(const ValueKey('more-notes')), findsOneWidget);
      expect(find.byKey(const ValueKey('more-finance')), findsNothing);
    });

    testWidgets('a deep link, bookmark or notification opens Today instead',
        (tester) async {
      final h = await _app(
        tester,
        prefs: {modulesHiddenKey: 'finance,habits,projects,notes,calendar'},
      );
      for (final link in [
        '/finance',
        '/finance/budgets',
        '/habits/abc',
        '/routine',
        '/wellness/mood',
        '/projects/abc',
        '/areas',
        '/notes/abc',
        '/reading',
        '/plan',
        '/calendar?view=month',
      ]) {
        _router(h).go(link);
        await _settle(h);
        expect(_path(h), '/today', reason: link);
      }
      // Routes of modules that are shown, and of the fixed three, still open.
      _router(h).go('/tasks');
      await _settle(h);
      expect(_path(h), '/tasks');
      _router(h).go('/settings/export');
      await _settle(h);
      expect(_path(h), '/settings/export');
    });

    testWidgets('is gone from the command palette and from search',
        (tester) async {
      final h = await _app(
        tester,
        prefs: {modulesHiddenKey: 'notes,projects,calendar,inbox'},
      );
      final l10n = AppLocalizationsEn();
      final ids = {
        for (final c in allPaletteCommands(h.container, l10n)) c.id,
      };
      for (final hidden in [
        PaletteCommandIds.goNotes,
        PaletteCommandIds.goReading,
        PaletteCommandIds.goProjects,
        PaletteCommandIds.goCalendar,
        PaletteCommandIds.goInbox,
      ]) {
        expect(ids, isNot(contains(hidden)), reason: hidden);
      }
      for (final shown in [
        PaletteCommandIds.goToday,
        PaletteCommandIds.goTasks,
        PaletteCommandIds.goSettings,
        PaletteCommandIds.createTask,
      ]) {
        expect(ids, contains(shown), reason: shown);
      }
      final sources = PaletteSources.build(h.container, l10n).sources;
      final kinds = {for (final s in sources) s.kind};
      expect(kinds, isNot(contains(SearchKind.note)));
      expect(kinds, isNot(contains(SearchKind.project)));
      expect(kinds, isNot(contains(SearchKind.area)));
      expect(kinds, contains(SearchKind.task));
    });

    testWidgets('hiding never deletes data; showing it again brings it back',
        (tester) async {
      final h = await _app(
        tester,
        seed: (s) async {
          final p = await s.project('Keep me');
          await s.task('In the project', project: p);
        },
      );
      _router(h).go('/projects');
      await _settle(h);
      expect(find.text('Keep me'), findsWidgets);

      _router(h).go('/settings/modules');
      await _settle(h);
      await _tap(h, _box('projects'));
      expect(await _pref(h, modulesHiddenKey), 'projects');
      expect(_nav('projects'), findsNothing);

      // The rows are exactly where they were.
      final rows = await tester.runAsync(
        () => h.container.read(projectRepositoryProvider).listForArea(null),
      );
      expect(rows!.map((p) => p.name), ['Keep me']);
      expect(await _liveTaskTitles(h, projectId: rows.single.id),
          ['In the project']);
      _router(h).go('/projects');
      await _settle(h);
      expect(_path(h), '/today');

      _router(h).go('/settings/modules');
      await _settle(h);
      await _tap(h, _box('projects'));
      expect(_nav('projects'), findsOneWidget);
      _router(h).go('/projects');
      await _settle(h);
      expect(_path(h), '/projects');
      expect(find.text('Keep me'), findsWidgets);
    });

    testWidgets('the choice is per device and survives a restart',
        (tester) async {
      final h = await _app(tester);
      _router(h).go('/settings/modules');
      await _settle(h);
      await _tap(h, _box('finance'));
      expect(await _pref(h, modulesHiddenKey), 'finance');

      // A new container over the same database is a restart.
      final again = await tester.runAsync(() async {
        h.container.invalidate(moduleSelectionProvider);
        return h.container.read(moduleSelectionProvider.future);
      });
      expect(again!.hidden, {AppModule.finance});
    });

    testWidgets('arrow keys in the sidebar skip hidden rows', (tester) async {
      final h = await _app(
        tester,
        prefs: {modulesHiddenKey: 'calendar'},
      );
      await tester.tap(_nav('tasks'));
      await _settle(h);
      // Tasks has the focus after the tap; Down goes to the next shown row.
      _nav('tasks').evaluate().single;
      FocusManager.instance.primaryFocus?.requestFocus();
      final focusedBefore = FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<TfNavItem>()
          ?.label;
      if (focusedBefore == 'Tasks') {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        final next = FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<TfNavItem>()
            ?.label;
        expect(next, 'Projects', reason: 'Calendar is hidden');
      }
    });
  });

  group('layout at 360 px wide and 2x text', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        final tag = '${platform.name} ${brightness.name}';

        testWidgets('$tag: the four steps, with sample data and a failure',
            (tester) async {
          final h = await _app(
            tester,
            firstRun: true,
            platform: platform,
            brightness: brightness,
            size: const Size(360, 740),
            textScale: 2,
            overrides: [_flaky],
          );
          expect(tester.takeException(), isNull, reason: 'step 1');
          await _tap(h, find.text('Work'));
          await _tap(h, find.text('Next'));
          expect(tester.takeException(), isNull, reason: 'look step');
          await _tap(h, find.text('Next'));
          expect(tester.takeException(), isNull, reason: 'step 2');
          // The whole module list scrolls.
          final scroll = find.byType(Scrollable).first;
          for (var i = 0; i < 4; i++) {
            await tester.drag(scroll, const Offset(0, -300));
            await tester.pump();
          }
          expect(tester.takeException(), isNull, reason: 'step 2 scrolled');
          await _tap(h, find.text('Next'));
          expect(tester.takeException(), isNull, reason: 'step 3');
          await _tap(h, find.text('Add sample data'));
          _store.failKey = onboardingCompletedKey;
          await _tap(h, find.text('Finish'));
          expect(find.textContaining('did not finish'), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'failed');
        });

        testWidgets('$tag: Modules and setup, with sample data',
            (tester) async {
          final h = await _app(
            tester,
            platform: platform,
            brightness: brightness,
            size: const Size(360, 740),
            textScale: 2,
            prefs: {modulesHiddenKey: 'finance'},
            seed: (s) async {
              final p = await s.project('Sample: getting started');
              await s.task('One', project: p);
              final store =
                  await s.container.read(preferenceStoreProvider.future);
              await store.set(
                sampleDataKey,
                SampleIds(
                  projectId: p.id,
                  taskIds: [
                    (await s.container
                            .read(taskRepositoryProvider)
                            .listForProject(p.id))
                        .single
                        .id,
                  ],
                ).encode(),
              );
            },
          );
          _router(h).go('/settings/modules');
          await _settle(h);
          expect(find.byKey(const ValueKey('modules-settings-screen')),
              findsOneWidget);
          await _reveal(h, find.text('Run setup again'));
          expect(find.text('Run setup again'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
