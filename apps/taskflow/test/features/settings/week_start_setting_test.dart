/// The first day of the week (P16-J4, S-84 Language and region): the default
/// follows the language (CLDR), a fixed Monday, Sunday or Saturday replaces
/// it, the choice is stored per device and forgotten when "Follow the
/// language" is chosen again, and the Calendar month, the year heatmap and
/// the weekday spending chart all read the one `weekStartProvider`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/locale_providers.dart';
import 'package:taskflow/src/features/calendar/calendar_providers.dart';
import 'package:taskflow/src/features/calendar/heatmap/heatmap_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/appearance_providers_test.dart' show FlakyStore;
import '../../support/pump_app.dart';

Future<AppHarness> _app(
  WidgetTester tester,
  FlakyStore store, {
  List<Locale> system = const [Locale('en', 'US')],
}) async {
  tester.platformDispatcher.localesTestValue = system;
  final h = await pumpApp(
    tester,
    useApp: true,
    size: const Size(1280, 1600),
    overrides: [
      preferenceStoreProvider.overrideWith((ref) async => store),
      systemLocalesProvider.overrideWithValue(system),
    ],
  );
  await _settle(tester, h);
  return h;
}

Future<void> _settle(WidgetTester tester, AppHarness h) async {
  for (var i = 0; i < 3; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
}

/// Scrolls the Appearance page (a lazy list) until [target] is built.
Future<void> _reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('appearance-screen')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(target);
}

Future<void> _choose(WidgetTester tester, AppHarness h, String label) async {
  final select = find.byKey(const ValueKey('week-start-select'));
  await _reveal(tester, select);
  await tester.pump();
  await tester.tap(select);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await _settle(tester, h);
}

WeekStart _week(AppHarness h) => h.container.read(weekStartProvider);

void main() {
  setUp(() => testLocale = null);

  testWidgets('the default follows the language', (tester) async {
    final h = await _app(tester, FlakyStore());
    expect(
        h.container.read(languageProvider).weekStart, WeekStartChoice.language);
    // English (United States in CLDR) and Urdu (Pakistan) start on Sunday,
    // Spanish on Monday, Arabic (Egypt) on Saturday.
    expect(_week(h), WeekStart.sunday);
    for (final (tag, expected) in [
      ('ur', WeekStart.sunday),
      ('es', WeekStart.monday),
      ('ar', WeekStart.saturday),
      ('zh-Hans', WeekStart.sunday),
    ]) {
      await h.container
          .read(languageProvider.notifier)
          .setLocale(Locale.fromSubtags(
            languageCode: tag.split('-').first,
            scriptCode: tag.contains('-') ? tag.split('-').last : null,
          ));
      await _settle(tester, h);
      expect(_week(h), expected, reason: tag);
    }
  });

  testWidgets('a fixed day in Settings applies, is stored, and is forgotten',
      (tester) async {
    final store = FlakyStore();
    final h = await _app(tester, store);
    h.container.read(appRouterProvider).go('/settings/$appearancePath');
    await _settle(tester, h);
    final select = find.byKey(const ValueKey('week-start-select'));
    await _reveal(tester, select);
    expect(find.text('First day of the week'), findsWidgets);
    expect(find.text('Follow the language (Sunday)'), findsOneWidget);

    await _choose(tester, h, 'Saturday');
    expect(_week(h), WeekStart.saturday);
    expect(store.values[LanguageKeys.weekStart], 'saturday');

    await _choose(tester, h, 'Monday');
    expect(_week(h), WeekStart.monday);
    expect(store.values[LanguageKeys.weekStart], 'monday');

    await _choose(tester, h, 'Follow the language (Sunday)');
    expect(_week(h), WeekStart.sunday);
    expect(store.values.containsKey(LanguageKeys.weekStart), isFalse);
  });

  testWidgets('a stored choice is read back on start; damage means default',
      (tester) async {
    final h = await _app(
      tester,
      FlakyStore()..values[LanguageKeys.weekStart] = 'saturday',
    );
    expect(_week(h), WeekStart.saturday);
    await h.dispose();
  });

  testWidgets('an unknown stored value follows the language', (tester) async {
    final h = await _app(
      tester,
      FlakyStore()..values[LanguageKeys.weekStart] = 'thursday',
    );
    expect(
        h.container.read(languageProvider).weekStart, WeekStartChoice.language);
    expect(_week(h), WeekStart.sunday);
  });

  testWidgets('the Calendar month and the year heatmap start on the same day',
      (tester) async {
    final h = await _app(
      tester,
      FlakyStore()..values[LanguageKeys.weekStart] = 'saturday',
    );
    // Calendar, month mode: the weekday header starts on Saturday.
    h.container.read(appRouterProvider).go(const CalendarRoute().location);
    await _settle(tester, h);
    h.container.read(calendarViewProvider.notifier).setMode(CalendarView.month);
    await _settle(tester, h);
    final sat = tester.getTopLeft(find.text('Sat').first).dx;
    final sun = tester.getTopLeft(find.text('Sun').first).dx;
    final fri = tester.getTopLeft(find.text('Fri').first).dx;
    expect(sat, lessThan(sun));
    expect(sun, lessThan(fri), reason: 'Friday is the last column');

    // The heatmap: 1 January 2026 (a Thursday) is the sixth row when the
    // week starts on Saturday.
    final handle = tester.ensureSemantics();
    h.container
        .read(appRouterProvider)
        .go(const CalendarHeatmapRoute().location);
    await _settle(tester, h);
    expect(find.byType(CalendarHeatmapScreen), findsOneWidget);
    double top(String label) =>
        tester.getTopLeft(find.bySemanticsLabel(RegExp(label))).dy;
    final row = top(r'^Fri, Jan 2, 2026') - top(r'^Thu, Jan 1, 2026');
    expect(
      (top(r'^Thu, Jan 1, 2026') - top(r'^Sat, Jan 3, 2026')) / row,
      closeTo(5, 0.01),
      reason: 'Saturday 3 January starts the next column at the top row',
    );
    handle.dispose();
  });
}
