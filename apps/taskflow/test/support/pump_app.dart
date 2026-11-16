/// One way to mount the app (or a piece of it) in a widget test.
///
/// `pumpApp` builds what a screen sees in production and nothing else: a
/// `ProviderScope` over an in-memory `TaskFlowDatabase`, a fixed clock, the
/// real theme, the real localisation delegates and a `TfOverlayScope` (so
/// toasts and dialogs work). Tests override providers, never the widget tree.
///
/// Every instant is built with the local-time constructor, so the suite passes
/// in any `TZ` (run it once with `TZ=Pacific/Kiritimati`).
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/app.dart';
import 'package:taskflow/src/core/theme/appearance.dart';
import 'package:taskflow/src/di/theme_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/reminders/reminder_service_providers.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import 'seed.dart';

/// The language every `pumpApp` mounts in, when a test does not pass `locale`.
/// A test that runs whole harnesses (finance, calendar) in Urdu or Arabic sets
/// this in a `setUp` and clears it in a `tearDown`; null means the platform
/// default (English).
Locale? testLocale;

/// 09:00 local on 2026-11-01: when every write in a test "happens".
final DateTime testNow = DateTime(2026, 11, 1, 9);

/// The calendar date of [testNow].
final LocalDate testToday = LocalDate(2026, 11, 1);

/// What `pumpApp` hands back: the pieces a test needs to read and write.
class AppHarness {
  AppHarness._(
    this.tester,
    this.db,
    this.container,
    this.router, {
    required this.ownsDb,
  });

  final WidgetTester tester;
  final TaskFlowDatabase db;
  final ProviderContainer container;

  /// The router when the app was pumped with one, else null.
  final GoRouter? router;

  /// Whether `pumpApp` made [db] (and so closes it). A database passed in
  /// belongs to the test.
  final bool ownsDb;

  bool _disposed = false;

  /// Builds data through the real repositories (see `seed.dart`).
  Seeder get seed => Seeder(container);

  TaskRepository get tasks => container.read(taskRepositoryProvider);
  ProjectRepository get projects => container.read(projectRepositoryProvider);
  AreaRepository get areas => container.read(areaRepositoryProvider);
  TagRepository get tags => container.read(tagRepositoryProvider);

  /// Runs [body] on the real event loop (database work needs it) and then
  /// lets streams deliver and rebuilds.
  Future<T> write<T>(Future<T> Function() body) async {
    final result = await tester.runAsync(body);
    await settle();
    return result as T;
  }

  /// Lets Drift's timer-driven streams deliver, then rebuilds.
  Future<void> settle() async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Unmounts the tree and disposes the container, which cancels the
  /// midnight-rollover timer a real `todayProvider` schedules. Idempotent; also
  /// registered as a tear-down, so most tests never call it.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(milliseconds: 50));
    if (ownsDb) await tester.runAsync(db.close);
  }
}

/// Mounts [home], or the app described by [router], and returns the harness.
///
/// * [seed] runs after the providers exist and before the first frame, with
///   writes stamped at [now].
/// * [now] is the fixed wall clock. With [realToday] false (default) the
///   `todayProvider` is pinned to its date (or to [today]); with true the real
///   provider runs off the clock and the test must advance time itself.
/// * [scheduler] replaces the fake notification scheduler (to share one across
///   a simulated restart, or to initialise it).
/// * [clock] replaces the fixed clock with a function the test can move, and
///   implies [realToday]; writes are still stamped at [now].
/// * [useApp] mounts the real `TaskFlowApp` (router, overlay scope, app-wide
///   shortcuts, toast inset) instead of a bare `MaterialApp`; pass neither
///   [home] nor [router] then.
/// * [platform] sets `platformKindProvider` and the theme platform together.
/// * [overrides] are added last, so they win.
Future<AppHarness> pumpApp(
  WidgetTester tester, {
  Widget? home,
  GoRouter? router,
  List<Override> overrides = const [],
  Future<void> Function(Seeder seed)? seed,
  TaskFlowDatabase? db,
  DateTime? now,
  DateTime Function()? clock,
  FakeNotificationScheduler? scheduler,
  LocalDate? today,
  bool realToday = false,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  bool overlayScope = true,
  bool useApp = false,
  Locale? locale,

  /// Draws [home] or [router] in this palette (light and dark) and makes it
  /// the active palette; null keeps the default theme.
  TfPalette? palette,

  /// Replaces the localisation delegates (the pseudo-locale sweep serves
  /// `pseudo_l10n.dart` strings this way).
  List<LocalizationsDelegate<dynamic>>? delegates,
}) async {
  locale ??= testLocale;
  assert(
    useApp
        ? home == null && router == null
        : (home == null) != (router == null),
    'pass exactly one of home and router, or useApp: true with neither',
  );
  // Tests open several in-memory databases in one process on purpose.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });

  final wallClock = now ?? testNow;
  final database = db ?? TaskFlowDatabase(NativeDatabase.memory());
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWith((ref) async => database),
      platformKindProvider.overrideWithValue(platform),
      // The real plugin needs a device; reminders are exercised with the fake.
      notificationSchedulerProvider.overrideWithValue(
        scheduler ?? FakeNotificationScheduler(now: wallClock),
      ),
      // No background reminder timers in widget tests of other features.
      reminderServiceEnabledProvider.overrideWithValue(false),
      clockProvider.overrideWithValue(clock ?? () => wallClock),
      if (!realToday && clock == null)
        todayProvider.overrideWithValue(
          today ?? LocalDate.today(clock: () => wallClock),
        ),
      syncContextProvider.overrideWith((ref) async {
        final id = await ref.watch(deviceProvider.future);
        return SyncContext(
          deviceId: id,
          wallClock: () => wallClock.millisecondsSinceEpoch,
        );
      }),
      if (palette != null) activePaletteProvider.overrideWithValue(palette),
      ...overrides,
    ],
  );

  await tester.runAsync(() => container.read(syncContextProvider.future));
  final harness = AppHarness._(
    tester,
    database,
    container,
    router,
    ownsDb: db == null,
  );
  addTearDown(harness.dispose);
  if (seed != null) await tester.runAsync(() => seed(harness.seed));

  // Component density and tooltips follow the theme's platform; the test
  // binding defaults to Android, so say which one this run is.
  final themePlatform = platform == TfPlatformKind.android
      ? TargetPlatform.android
      : TargetPlatform.windows;
  Widget scoped(BuildContext context, Widget? child) {
    final media = MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale));
    final content = child ?? const SizedBox.shrink();
    final scoped = MediaQuery(
      data: media,
      child: overlayScope ? TfOverlayScope(child: content) : content,
    );
    // The app rebuilds the text theme for non-Latin scripts (P9-T02).
    final active = Localizations.localeOf(context);
    return TfScripts.of(active) == TfScript.latin
        ? scoped
        : Theme(
            data: TfTheme.localize(Theme.of(context), active), child: scoped);
  }

  final theme = (palette == null
          ? TfTheme.light()
          : appearanceTheme(Brightness.light, defaultAccentId,
              palette: palette))
      .copyWith(platform: themePlatform);
  final darkTheme = (palette == null
          ? TfTheme.dark()
          : appearanceTheme(Brightness.dark, defaultAccentId, palette: palette))
      .copyWith(platform: themePlatform);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: useApp
          ? const TaskFlowApp()
          : router != null
              ? MaterialApp.router(
                  locale: locale,
                  routerConfig: router,
                  theme: theme,
                  darkTheme: darkTheme,
                  themeMode: ThemeMode.system,
                  localizationsDelegates:
                      delegates ?? AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  builder: scoped,
                )
              : MaterialApp(
                  locale: locale,
                  theme: theme,
                  darkTheme: darkTheme,
                  themeMode: ThemeMode.system,
                  localizationsDelegates:
                      delegates ?? AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  builder: scoped,
                  home: home is Scaffold ? home : Scaffold(body: home),
                ),
    ),
  );
  await harness.settle();
  return harness;
}
