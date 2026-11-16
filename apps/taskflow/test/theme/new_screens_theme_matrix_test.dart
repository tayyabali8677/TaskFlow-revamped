/// P14-T01 theme pass over the screens built in P12, P13 and P15: every
/// registered palette, light and dark, at 360 px with 2x text on the Android
/// shell, with seeded data. Each screen must draw with no framework error (no
/// overflow), in the palette, and pass text contrast and labelled tap
/// targets (the shared allow-list applies). One mount per palette and
/// brightness; see `theme_matrix_support.dart`.
///
/// Screens: Today Balanced (with the backup notice) and Full, the Logbook,
/// the daily note, the Saved views sheet, the Schedule, the year heatmap,
/// monthly statements, finance trends, the guided tour, the update check on
/// About (a newer release found), Voice input settings, the app blocker
/// settings and the onboarding look step.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/blocker_providers.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/finance_providers.dart' show fileStoreProvider;
import 'package:taskflow/src/di/update_providers.dart';
import 'package:taskflow/src/di/voice_providers.dart';
import 'package:taskflow/src/features/dashboard/dashboard_model.dart';
import 'package:taskflow/src/features/dashboard/today_board_providers.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/settings/about/updates/update_manifest.dart';
import 'package:taskflow/src/features/settings/data_backup/backup_controller.dart';
import 'package:taskflow/src/features/tasks/views/saved_view.dart';
import 'package:taskflow/src/features/tasks/views/saved_views_sheet.dart';
import 'package:taskflow/src/features/tour/tour_controller.dart';
import 'package:taskflow/src/platform/blocker/fake_blocker_platform.dart';
import 'package:taskflow/src/platform/updates/fake_update_feed_client.dart';
import 'package:taskflow/src/platform/voice/fake_voice_model_store.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../hardening/overflow_sweep_support.dart' show seedSweep;
import '../support/seed.dart';
import 'theme_matrix_support.dart';

const _release = '{"version":"0.2.0","build":120,"published":"2026-11-20",'
    '"notes":{"en":"Faster lists and a calmer Today."},'
    '"page":"https://github.com/o/r/releases/tag/v0.2.0",'
    '"android":{"url":"https://github.com/o/r/releases/download/v0.2.0/a.apk",'
    '"sha256":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",'
    '"size":31457280}}';

/// The shared world plus long names, a finance ledger and a debt
/// ([seedSweep]), a saved view, the Balanced layout, and setup finished a
/// month ago with no backup (so the backup notice shows on Today).
Future<void> seedNewScreens(Seeder s) async {
  final ids = await seedSweep(s);
  await s.task('Send the weekly report', dueInDays: -3, completed: true);
  final prefs = await s.container.read(preferenceStoreProvider.future);
  await prefs.set(todayLayoutPreferenceKey, TodayLayout.balanced.name);
  await prefs.set(onboardingCompletedKey, '2026-10-01T09:00:00.000Z');
  await prefs.set(
    savedViewsKey,
    SavedViews([
      SavedView(
        id: 'a',
        name: 'Launch work, high priority',
        projectId: ids.project,
        priorities: const {Priority.high, Priority.veryHigh},
      ),
      const SavedView(id: 'b', name: 'Errands', text: 'buy'),
    ]).encode(),
  );
}

final newScreenOverrides = [
  backupStatusProvider.overrideWith(
    (ref) async => const BackupStatus(
      autoEnabled: false,
      lastSuccess: null,
      lastFailure: null,
    ),
  ),
  fileStoreProvider.overrideWith((ref) async => MemoryFileStore()),
  updateFeedClientProvider
      .overrideWithValue(FakeUpdateFeedClient(body: _release)),
  installedVersionProvider
      .overrideWith((ref) async => AppVersion.tryParse('0.1.0', 100)),
  voiceSupportedProvider.overrideWithValue(true),
  voiceModelStoreProvider.overrideWithValue(FakeVoiceModelStore()),
  blockerPlatformProvider.overrideWithValue(FakeBlockerPlatform()),
];

Finder _key(String k) => find.byKey(ValueKey(k));

final List<ThemeStep> newScreenSteps = [
  ThemeStep('today balanced, backup notice', (r) async {
    await r.go('/today');
    r.expectShown(_key('backup-age-notice'), 'the backup notice');
  }, route: '/today', pages: 4, seen: {'today-schedule': 'the schedule'}),
  ThemeStep('today full', (r) async {
    await r.tester.runAsync(() => r.app.container
        .read(todayLayoutProvider.notifier)
        .set(TodayLayout.full));
    await r.go('/today');
    await r.settle();
  }, route: '/today', pages: 6, seen: {
    'today-projects': 'the projects panel',
    'today-calendar': 'the mini calendar',
  }),
  ThemeStep.path('logbook', '/logbook', pages: 2),
  ThemeStep('daily note', (r) async {
    await r.go('/daily');
    await r.settle();
    final at = r.router.routeInformationProvider.value.uri.path;
    if (!at.startsWith('/notes/')) r.notes.add('stayed on $at');
  }, route: '/daily'),
  ThemeStep(
    'saved views sheet',
    (r) async {
      await r.go('/tasks');
      // Not awaited: the sheet's future ends when it closes.
      showSavedViewsSheet(r.rootContext).ignore();
      await r.settle();
      r.expectShown(find.text('Launch work, high priority'), 'a saved view');
    },
    route: '/tasks',
    close: (r) async {
      r.router.routerDelegate.navigatorKey.currentState!.pop();
      await r.settle();
    },
  ),
  ThemeStep.path('schedule', '/schedule', pages: 2),
  ThemeStep.path('year heatmap', '/calendar/heatmap', pages: 3),
  ThemeStep.path('statements', '/finance/statements', pages: 3),
  ThemeStep.path('finance trends', '/finance/analytics', pages: 4),
  ThemeStep(
    'guided tour',
    (r) async {
      await r.go('/today');
      r.app.container.read(tourControllerProvider.notifier).start();
      await r.settle();
      r.expectShown(find.bySemanticsLabel('Guided tour'), 'the tour bubble');
      r.app.container.read(tourControllerProvider.notifier).next();
      await r.settle();
    },
    route: '/today',
    close: (r) async {
      r.app.container.read(tourControllerProvider.notifier).finish();
      await r.settle();
    },
  ),
  ThemeStep('update check on About', (r) async {
    await r.go('/settings/about');
    await r.tap(_key('upd-check'));
    await r.reveal(_key('upd-available'));
    r.expectShown(_key('upd-available'), 'the newer release');
  }, route: '/settings/about'),
  ThemeStep.path('voice settings', '/settings/voice', pages: 3),
  ThemeStep.path('blocker settings', '/focus/blocker', pages: 4),
  ThemeStep('onboarding look step', (r) async {
    await r.go('/onboarding');
    await r.tap(find.text('Next'));
    r.expectShown(_key('theme-grove'), 'the theme choices');
  }, route: '/onboarding', pages: 3),
];

void main() {
  testWidgets('the matrix can fail: unreadable buttons are reported',
      (tester) async {
    final grove = TfPalettes.byId(TfPalettes.defaultId)!;
    final paper = grove.light.surface;
    final broken = TfPalette(
      id: 'broken',
      name: 'Broken',
      group: grove.group,
      light: grove.light.copyWith(
        primary: paper,
        accentText: paper,
        accentFill: paper,
      ),
      dark: grove.dark,
      fonts: grove.fonts,
      signal: grove.signal,
    );
    final failures = await runThemeMatrix(
      tester,
      palette: broken,
      brightness: Brightness.light,
      textScale: 1,
      steps: [ThemeStep.path('voice settings', '/settings/voice')],
      overrides: newScreenOverrides,
    );
    expect(failures.where((f) => f.contains('contrast')), isNotEmpty,
        reason: failures.join('\n'));
  });

  for (final p in TfPalettes.all) {
    for (final b in Brightness.values) {
      testWidgets('${p.id} ${b.name}: the new screens at 360 px, 2x text',
          (tester) async {
        final failures = await runThemeMatrix(
          tester,
          palette: p,
          brightness: b,
          steps: newScreenSteps,
          seed: seedNewScreens,
          overrides: newScreenOverrides,
        );
        expect(failures, isEmpty,
            reason: '${p.id} ${b.name}:\n${failures.join('\n')}');
      }, timeout: const Timeout(Duration(minutes: 4)));
    }
  }
}
