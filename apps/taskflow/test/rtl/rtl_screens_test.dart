/// Urdu and Arabic lay the app out right to left (P9-T04, D-12): representative
/// screens are mounted in `ur` and `ar`, at a wide window and at 360 px, and
/// must read right to left, not overflow, put the sidebar and the side panel on
/// the reading-start / reading-end sides, and draw user titles in the direction
/// of their own text.
///
/// Time axes (the calendar's day columns) mirror; the spatial canvases do not
/// (they are not mounted here: they are listed in `rtl_allowlist.txt`).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/finance_screen.dart';
import 'package:taskflow/src/features/habits/habits_screen.dart';
import 'package:taskflow/src/features/settings/settings_screen.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:taskflow/src/features/today/today_screen.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/l10n/locale_support.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/calendar/calendar_harness.dart';
import '../features/finance/finance_harness.dart';
import '../support/pump_app.dart';
import '../support/seed.dart';
import '../support/shell_support.dart';

const _ur = Locale('ur');
const _ar = Locale('ar');

/// Titles of every direction a person types: Urdu, English with trailing
/// punctuation, Urdu with a Latin name, English with an Arabic word.
const _urduTitle = 'خریداری کی فہرست';
const _englishTitle = 'Call Ali?';
const _urduWithLatin = 'اجلاس with Ahmed';
const _englishWithArabic = 'Review عرض';

const _wide = Size(1280, 800);
const _narrow = Size(360, 740);

typedef _Open = Future<AppHarness?> Function(
  WidgetTester tester,
  Size size,
  TfPlatformKind platform,
);

TfPlatformKind _platformFor(Size size) =>
    size.width < 600 ? TfPlatformKind.android : TfPlatformKind.desktop;

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

Future<void> _settle(WidgetTester tester, AppHarness? h) async {
  for (var i = 0; i < 4; i++) {
    await h?.settle();
    await tester.pumpAndSettle();
  }
}

GoRouter _tasksRouter() => GoRouter(
      initialLocation: '/tasks',
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
        ),
      ],
    );

Future<void> _mixedTasks(Seeder s) async {
  await s.task(_urduTitle, dueInDays: 0);
  await s.task(_englishTitle, dueInDays: 0);
  await s.task(_urduWithLatin, dueInDays: 0);
  await s.task(_englishWithArabic, dueInDays: 0);
}

PackageInfo _info() => PackageInfo(
      appName: 'TaskFlow',
      packageName: 'taskflow',
      version: '0.1.0',
      buildNumber: '1',
    );

/// The screens, each mounted the way its own tests mount it.
final Map<String, _Open> _screens = {
  'today': (tester, size, platform) => pumpApp(
        tester,
        home: const TodayScreen(),
        size: size,
        platform: platform,
        seed: _mixedTasks,
      ),
  'tasks list': (tester, size, platform) => pumpApp(
        tester,
        router: _tasksRouter(),
        size: size,
        platform: platform,
        seed: _mixedTasks,
      ),
  'settings': (tester, size, platform) => pumpApp(
        tester,
        home: SettingsScreen(packageInfo: Future.value(_info())),
        size: size,
        platform: platform,
      ),
  'calendar week': (tester, size, platform) => pumpCalendar(
        tester,
        size: size,
        platform: platform,
        seed: (s) async {
          await s.task(_englishTitle, dueInDays: 0);
        },
      ),
  'finance': (tester, size, platform) => openFinance(
        tester,
        const FinanceScreen(),
        size: size,
        platform: platform,
        seed: (s) async {
          final cash = await s.account('Cash', opening: 1000000);
          await s.expense(cash, 25000, description: _urduWithLatin);
          await s.expense(cash, 1200, description: _englishTitle, daysAgo: 1);
        },
      ),
  'habits': (tester, size, platform) => pumpApp(
        tester,
        home: const HabitsScreen(),
        size: size,
        platform: platform,
        seed: (s) async {
          final repo = s.container.read(habitRepositoryProvider);
          await repo.create(name: _urduTitle, startDate: s.day(-10));
          await repo.create(name: _englishWithArabic, startDate: s.day(-10));
        },
      ),
  'task form': (tester, size, platform) async {
    final h = await pumpApp(
      tester,
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => showTaskForm(context),
            child: const Text('open form'),
          ),
        ),
      ),
      size: size,
      platform: platform,
    );
    await tester.tap(find.text('open form'));
    await tester.pumpAndSettle();
    return h;
  },
};

void main() {
  tearDown(() => testLocale = null);

  for (final locale in [_ur, _ar]) {
    group('${locale.languageCode}: screens', () {
      for (final MapEntry(key: name, value: open) in _screens.entries) {
        for (final (label, size) in [('wide', _wide), ('360 px', _narrow)]) {
          testWidgets('$name at $label reads right to left, no overflow', (
            tester,
          ) async {
            testLocale = locale;
            final h = await open(tester, size, _platformFor(size));
            await _settle(tester, h);

            final anchor = find.byType(Scaffold).first;
            expect(
              Directionality.of(tester.element(anchor)),
              TextDirection.rtl,
            );
            // Text sits under the same direction.
            final someText = find.byType(Text).first;
            expect(
              Directionality.of(tester.element(someText)),
              TextDirection.rtl,
            );
            expect(tester.takeException(), isNull);
            await _unmount(tester);
          });
        }
      }
    });
  }

  group('shell', () {
    for (final locale in [_ur, _ar]) {
      testWidgets('${locale.languageCode}: sidebar is on the right at 1280', (
        tester,
      ) async {
        testLocale = locale;
        await pumpShell(
          tester,
          platform: TfPlatformKind.desktop,
          size: _wide,
        );
        final today = tester.getCenter(find.byKey(const ValueKey('nav-today')));
        final screen = tester.getCenter(
          find.byKey(const ValueKey('screen-today')),
        );
        expect(today.dx, greaterThan(_wide.width * 3 / 4),
            reason: 'the sidebar is at the right edge');
        expect(screen.dx, lessThan(today.dx));
        expect(tester.takeException(), isNull);
      });

      testWidgets('${locale.languageCode}: bottom bar starts at the right', (
        tester,
      ) async {
        testLocale = locale;
        await pumpShell(
          tester,
          platform: TfPlatformKind.android,
          size: _narrow,
        );
        final first =
            tester.getCenter(find.byKey(const ValueKey('bottom-today')));
        final second =
            tester.getCenter(find.byKey(const ValueKey('bottom-tasks')));
        expect(first.dx, greaterThan(second.dx),
            reason: 'the first destination is at the reading start');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('English keeps the sidebar on the left', (tester) async {
      await pumpShell(tester, platform: TfPlatformKind.desktop, size: _wide);
      final today = tester.getCenter(find.byKey(const ValueKey('nav-today')));
      expect(today.dx, lessThan(_wide.width / 4));
    });
  });

  group('panels and navigation', () {
    testWidgets('task form drawer opens on the left in Urdu', (tester) async {
      testLocale = _ur;
      await _screens['task form']!(tester, _wide, TfPlatformKind.desktop);
      final title =
          AppLocalizations.of(tester.element(find.byType(Scaffold).first))
              .taskFormTitleNew;
      expect(tester.getCenter(find.text(title).first).dx,
          lessThan(_wide.width / 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('task form drawer opens on the right in English',
        (tester) async {
      await _screens['task form']!(tester, _wide, TfPlatformKind.desktop);
      final title =
          AppLocalizations.of(tester.element(find.byType(Scaffold).first))
              .taskFormTitleNew;
      expect(tester.getCenter(find.text(title).first).dx,
          greaterThan(_wide.width / 2));
    });

    for (final locale in [_ur, _ar]) {
      testWidgets('${locale.languageCode}: calendar days run right to left', (
        tester,
      ) async {
        testLocale = locale;
        final h = await pumpCalendar(tester);
        await seedBlock(h, 'Standup', calMon, 9 * 60);
        await seedBlock(h, 'Review', calTue, 9 * 60);
        await h.settle();

        final grid = tester.getRect(find.byType(TfTimeGrid));
        final monday = tester.getRect(blockChip('Standup'));
        final tuesday = tester.getRect(blockChip('Review'));
        expect(
          monday.center.dx,
          greaterThan(tuesday.center.dx),
          reason: 'Monday comes first, so it is the rightmost column (D-12)',
        );
        // The hour labels sit in the gutter at the reading start: the right.
        final gutterLabels = [
          for (final e in find
              .descendant(
                of: find.byType(TfTimeGrid),
                matching: find.byType(Text),
              )
              .evaluate())
            if (tester.getCenter(find.byWidget(e.widget)).dx > monday.right)
              e.widget,
        ];
        expect(
          gutterLabels,
          isNotEmpty,
          reason: 'the time gutter is right of every day column',
        );
        expect(grid.width, greaterThan(1000));
        expect(tester.takeException(), isNull);
        await _unmount(tester);
      });
    }
  });

  group('mixed-direction titles', () {
    Future<void> check(
      WidgetTester tester,
      Locale locale,
      String title,
      TextDirection own,
    ) async {
      final bidi = find.widgetWithText(TfBidiText, title);
      expect(bidi, findsWidgets, reason: title);
      final text = tester.widget<Text>(
        find.descendant(of: bidi.first, matching: find.byType(Text)),
      );
      expect(text.textDirection, own, reason: title);
      final ui = isRtlLocale(locale) ? TextDirection.rtl : TextDirection.ltr;
      expect(
        text.textAlign,
        own == ui ? TextAlign.start : TextAlign.end,
        reason: '$title hugs the interface start edge',
      );
    }

    for (final locale in [_ur, _ar]) {
      testWidgets('${locale.languageCode}: Today titles follow their text', (
        tester,
      ) async {
        testLocale = locale;
        final h =
            await _screens['today']!(tester, _wide, TfPlatformKind.desktop);
        await _settle(tester, h);
        await check(tester, locale, _urduTitle, TextDirection.rtl);
        await check(tester, locale, _englishTitle, TextDirection.ltr);
        await check(tester, locale, _urduWithLatin, TextDirection.rtl);
        await check(tester, locale, _englishWithArabic, TextDirection.ltr);
        expect(tester.takeException(), isNull);
        await _unmount(tester);
      });

      testWidgets('${locale.languageCode}: task list titles at 360 px', (
        tester,
      ) async {
        testLocale = locale;
        final h = await _screens['tasks list']!(
          tester,
          // 360 px wide, tall enough to build all four rows.
          const Size(360, 1600),
          TfPlatformKind.android,
        );
        for (var i = 0; i < 10; i++) {
          await _settle(tester, h);
          if (find.text(_englishTitle).evaluate().isNotEmpty) break;
        }
        await check(tester, locale, _englishTitle, TextDirection.ltr);
        await check(tester, locale, _urduTitle, TextDirection.rtl);
        expect(tester.takeException(), isNull);
        await _unmount(tester);
      });
    }

    testWidgets('an Urdu title in the English interface starts at the left', (
      tester,
    ) async {
      final h = await _screens['today']!(tester, _wide, TfPlatformKind.desktop);
      await _settle(tester, h);
      await check(tester, const Locale('en'), _urduTitle, TextDirection.rtl);
      await check(tester, const Locale('en'), _englishTitle, TextDirection.ltr);
      await _unmount(tester);
    });
  });
}
