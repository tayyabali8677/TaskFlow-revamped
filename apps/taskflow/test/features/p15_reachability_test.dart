/// P15 lane D: the year heatmap, monthly statements and finance trends can all
/// be reached by tapping (Calendar, the Finance sections, an account, the
/// Export screen) and by a palette command, each opens inside the shell with
/// its destination selected on both platform kinds, and each goes away with
/// its module (Calendar for the heatmap, Finance for the other two).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/calendar/heatmap/heatmap_screen.dart';
import 'package:taskflow/src/features/finance/analytics/finance_analytics_screen.dart';
import 'package:taskflow/src/features/finance/statements/statement_providers.dart';
import 'package:taskflow/src/features/finance/statements/statements_screen.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../support/pump_app.dart';
import 'finance/finance_harness.dart';

class _Hidden extends ModuleSelectionNotifier {
  _Hidden(this.module);

  final AppModule module;

  @override
  Future<ModuleSelection> build() async =>
      ModuleSelection.all.withEnabled(module, false);
}

late AccountRow _bank;
late AccountRow _wallet;

Future<void> _seed(FinanceSeed s) async {
  _bank = await s.account('Bank', opening: 100000);
  _wallet = await s.account('Wallet', opening: 5000);
  await s.expense(_bank, 2500, description: 'Groceries');
  await s.expense(_wallet, 500, description: 'Tea');
}

Future<(AppHarness, GoRouter)> _open(
  WidgetTester tester,
  String location, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size? size,
  List<Override> overrides = const [],
}) async {
  final router = buildAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  final h = await pumpApp(
    tester,
    router: router,
    platform: platform,
    size: size ??
        (platform == TfPlatformKind.android
            ? const Size(360, 800)
            : const Size(1280, 900)),
    overrides: [
      fileStoreProvider.overrideWith((ref) async => MemoryFileStore()),
      ...overrides,
    ],
    seed: (s) => _seed(FinanceSeed(s.container)),
  );
  await _settle(h, tester);
  return (h, router);
}

Future<void> _settle(AppHarness h, WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
}

String _path(GoRouter r) => r.state.uri.path;

void main() {
  group('typed routes', () {
    test('locations', () {
      expect(const CalendarHeatmapRoute().location, '/calendar/heatmap');
      expect(const FinanceStatementsRoute().location, '/finance/statements');
      expect(
        FinanceStatementsRoute(accountId: 'a b', month: LocalMonth(2026, 3))
            .location,
        '/finance/statements?account=a+b&month=2026-03',
      );
      expect(const FinanceAnalyticsRoute().location, '/finance/analytics');
    });

    test('they belong to the Calendar and Finance modules', () {
      expect(moduleForPath('/calendar/heatmap'), AppModule.calendar);
      expect(moduleForPath('/finance/statements'), AppModule.finance);
      expect(moduleForPath('/finance/analytics'), AppModule.finance);
      expect(
        paletteCommandModule(PaletteCommandIds.goHeatmap),
        AppModule.calendar,
      );
      expect(
        paletteCommandModule(PaletteCommandIds.goStatements),
        AppModule.finance,
      );
      expect(
        paletteCommandModule(PaletteCommandIds.goFinanceAnalytics),
        AppModule.finance,
      );
    });
  });

  for (final kind in TfPlatformKind.values) {
    group('on ${kind.name}', () {
      testWidgets('each route opens its screen inside the shell',
          (tester) async {
        for (final (path, type) in <(String, Type)>[
          ('/calendar/heatmap', CalendarHeatmapScreen),
          ('/finance/statements', StatementsScreen),
          ('/finance/analytics', FinanceAnalyticsScreen),
        ]) {
          final (h, router) = await _open(tester, path, platform: kind);
          expect(find.byType(type), findsOneWidget, reason: path);
          expect(_path(router), path);
          expect(tester.takeException(), isNull, reason: path);
          await h.dispose();
          await tester.pumpWidget(const SizedBox());
        }
      });

      testWidgets('Calendar leads to the year view and back', (tester) async {
        final (h, router) = await _open(tester, '/calendar', platform: kind);
        final link = find.byKey(const ValueKey('calendar-heatmap-link'));
        if (kind == TfPlatformKind.android) {
          // A phone keeps the link behind the one Filters and more button.
          expect(link, findsNothing);
          await tester.tap(find.byKey(const ValueKey('calendar-more')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Year view'));
        } else {
          await tester.ensureVisible(link);
          await tester.pumpAndSettle();
          await tester.tap(link);
        }
        await _settle(h, tester);
        expect(find.byType(CalendarHeatmapScreen), findsOneWidget);
        expect(_path(router), '/calendar/heatmap');
        await tester.tap(find.byKey(const ValueKey('heatmap-back')));
        await _settle(h, tester);
        expect(_path(router), '/calendar');
        await h.dispose();
      });

      testWidgets('the Finance sections lead to Statements and Trends',
          (tester) async {
        final (h, router) = await _open(tester, '/finance', platform: kind);
        // Desktop: a tab each. Android: a row of the overview list.
        Future<void> open(String label) async {
          final link = find.text(label);
          if (link.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              link,
              200,
              scrollable: find.byType(Scrollable).last,
            );
          }
          await tester.ensureVisible(link.first);
          await tester.pumpAndSettle();
          await tester.tap(link.first);
        }

        await open('Statements');
        await _settle(h, tester);
        expect(_path(router), '/finance/statements');
        expect(find.byType(StatementsScreen), findsOneWidget);
        router.go('/finance');
        await _settle(h, tester);
        await open('Trends');
        await _settle(h, tester);
        expect(_path(router), '/finance/analytics');
        expect(find.byType(FinanceAnalyticsScreen), findsOneWidget);
        await h.dispose();
      });

      testWidgets('an account leads to its own statement', (tester) async {
        final (h, router) = await _open(
          tester,
          '/finance/accounts',
          platform: kind,
          size: kind == TfPlatformKind.android
              ? const Size(360, 1400)
              : const Size(1280, 1400),
        );
        final button = find.byKey(ValueKey('account-statement-${_wallet.id}'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await _settle(h, tester);
        expect(_path(router), '/finance/statements');
        expect(router.state.uri.queryParameters['account'], _wallet.id);
        expect(find.byType(StatementsScreen), findsOneWidget);
        expect(h.container.read(statementAccountIdProvider), _wallet.id);
        expect(find.text('Tea'), findsOneWidget);
        expect(find.text('Groceries'), findsNothing);
        await h.dispose();
      });
    });
  }

  testWidgets('a link with an account and a month opens that statement',
      (tester) async {
    final (h, router) = await _open(
      tester,
      '/finance/statements?account=${'unknown'}&month=2026-10',
    );
    expect(_path(router), '/finance/statements');
    final selection = h.container.read(statementSelectionProvider);
    expect(selection.month, LocalMonth(2026, 10));
    expect(h.container.read(statementAccountIdProvider), _bank.id,
        reason: 'an unknown account falls back to the first one');
    await h.dispose();
  });

  testWidgets('a malformed month in a link is ignored, not an error',
      (tester) async {
    final (h, _) = await _open(tester, '/finance/statements?month=soon');
    expect(find.byType(StatementsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(h.container.read(statementSelectionProvider).month,
        LocalMonth(2026, 11));
    await h.dispose();
  });

  group('palette commands', () {
    testWidgets('are registered and open their screens', (tester) async {
      final (h, router) = await _open(tester, '/today');
      final l10n = AppLocalizationsEn();
      final commands = {
        for (final c in allPaletteCommands(h.container, l10n)) c.id: c,
      };
      for (final (id, path) in [
        (PaletteCommandIds.goHeatmap, '/calendar/heatmap'),
        (PaletteCommandIds.goStatements, '/finance/statements'),
        (PaletteCommandIds.goFinanceAnalytics, '/finance/analytics'),
      ]) {
        expect(commands, contains(id));
        final context = tester.element(find.byType(Scaffold).first);
        await tester.runAsync(
          () => commands[id]!.run(PaletteRun(context, h.container)),
        );
        await _settle(h, tester);
        expect(_path(router), path, reason: id);
      }
      expect(commands[PaletteCommandIds.goHeatmap]!.title,
          'Open the year heatmap');
      await h.dispose();
    });

    for (final (module, ids) in [
      (
        AppModule.finance,
        [
          PaletteCommandIds.goStatements,
          PaletteCommandIds.goFinanceAnalytics,
        ]
      ),
      (AppModule.calendar, [PaletteCommandIds.goHeatmap]),
    ]) {
      testWidgets('go away with the ${module.name} module', (tester) async {
        final (h, _) = await _open(
          tester,
          '/today',
          overrides: [
            moduleSelectionProvider.overrideWith(() => _Hidden(module)),
          ],
        );
        await tester.runAsync(
          () => h.container.read(moduleSelectionProvider.future),
        );
        final shown = {
          for (final c in allPaletteCommands(h.container, AppLocalizationsEn()))
            c.id,
        };
        for (final id in ids) {
          expect(shown, isNot(contains(id)), reason: id);
        }
        expect(shown, contains(PaletteCommandIds.goToday));
        await h.dispose();
      });
    }
  });

  group('the Export screen', () {
    testWidgets('lists the statement outputs with the chosen account and month',
        (tester) async {
      final (h, router) = await _open(tester, '/settings/export');
      expect(find.byKey(const ValueKey('export-stmt-pdf')), findsOneWidget);
      expect(find.byKey(const ValueKey('export-stmt-csv')), findsOneWidget);
      expect(find.text('Monthly statement (PDF)'), findsOneWidget);
      expect(find.text('Monthly statement (CSV)'), findsOneWidget);
      expect(
        find.text('Bank, November 2026. '
            'Choose the account and month on the Statements screen.'),
        findsNWidgets(2),
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('export-stmt-pdf-change')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('export-stmt-pdf-change')));
      await _settle(h, tester);
      expect(_path(router), '/finance/statements');
      await h.dispose();
    });

    testWidgets('does not list them with the Finance module hidden',
        (tester) async {
      final (h, _) = await _open(
        tester,
        '/settings/export',
        overrides: [
          moduleSelectionProvider
              .overrideWith(() => _Hidden(AppModule.finance)),
        ],
      );
      await tester.runAsync(
        () => h.container.read(moduleSelectionProvider.future),
      );
      await _settle(h, tester);
      expect(find.byKey(const ValueKey('export-stmt-pdf')), findsNothing);
      expect(find.byKey(const ValueKey('export-stmt-csv')), findsNothing);
      await h.dispose();
    });
  });
}
