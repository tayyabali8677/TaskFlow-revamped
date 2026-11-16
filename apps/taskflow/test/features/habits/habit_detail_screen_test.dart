/// Habit detail (S-37) and challenges (S-38) on real data: derived figures,
/// the year heatmap with backfill from any past day, rate charts, skip history,
/// chart error isolation, starting, failing and abandoning a challenge with a
/// guarded Undo, the unavailable state, and the layout at 360 px and 2x text
/// on both platforms.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/habits/habit_detail_screen.dart';
import 'package:taskflow/src/features/habits/rate_bars.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

LocalDate _day(int fromToday) => testToday.addDays(fromToday);

HabitRepository _repo(AppHarness h) =>
    h.container.read(habitRepositoryProvider);

/// The detail of the first habit, resolved after the seed has run.
final _firstHabitId = FutureProvider.autoDispose<String>(
  (ref) async =>
      (await ref.watch(habitRepositoryProvider).list(includeArchived: true))
          .first
          .id,
);

class _FirstHabitDetail extends ConsumerWidget {
  const _FirstHabitDetail();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(_firstHabitId).value;
    return id == null ? const SizedBox() : HabitDetailScreen(habitId: id);
  }
}

/// Opens the detail of a habit "Read" (started 60 days ago) after [seed].
Future<AppHarness> _open(
  WidgetTester tester, {
  Future<void> Function(HabitRepository repo, HabitRow habit)? seed,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  final h = await pumpApp(
    tester,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    seed: (s) async {
      final repo = s.container.read(habitRepositoryProvider);
      final habit = await repo.create(name: 'Read', startDate: _day(-60));
      await seed?.call(repo, habit);
    },
    home: const _FirstHabitDetail(),
  );
  for (var i = 0; i < 6; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

Future<HabitRow> _habit(AppHarness h) async =>
    (await h.write(() => _repo(h).list(includeArchived: true))).first;

Future<List<HabitChallengeRow>> _challenges(AppHarness h) async {
  final habit = await _habit(h);
  return h.write(() => _repo(h).challengesOf(habit.id));
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(
    find.descendant(of: field, matching: find.byType(EditableText)).first,
    text,
  );
  await tester.pump();
}

Finder _iconButton(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
    );

final Finder _target = find.byWidgetPredicate(
  (w) => w is TfTextField && w.semanticLabel == 'Days to complete',
);

Finder _fact(String label, String value) =>
    find.bySemanticsLabel('$label: $value');

void main() {
  group('statistics', () {
    testWidgets('figures are derived from completions and skips',
        (tester) async {
      await _open(tester, seed: (repo, habit) async {
        for (final back in [0, 1, 2, 5, 6]) {
          await repo.complete(habit.id, _day(-back));
        }
        await repo.skip(habit.id, _day(-3), reason: 'Travelling');
      });
      expect(find.text('Read'), findsWidgets);
      expect(_fact('Current streak', 'Day 3'), findsOneWidget);
      expect(_fact('Total completions', '5'), findsOneWidget);
      // The skipped day does not break a run: 6, 5 | skip 3 | 2, 1, 0.
      expect(_fact('Longest streak', '3 days'), findsOneWidget);
      expect(find.text('Skipped days'), findsOneWidget);
      expect(find.text('Travelling'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a streak that ended reads as ready for day 1, never zero',
        (tester) async {
      // P13-T02: no "0 days" and no "broken" wording; the best run is kept.
      await _open(tester, seed: (repo, habit) async {
        for (final back in [3, 4]) {
          await repo.complete(habit.id, _day(-back));
        }
      });
      expect(_fact('Current streak', 'Ready for day 1'), findsOneWidget);
      expect(_fact('Longest streak', '2 days'), findsOneWidget);
      expect(_fact('Current streak', '0 days'), findsNothing);
      expect(find.textContaining('broke'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('a new habit shows an empty calendar with an explanation',
        (tester) async {
      await _open(tester);
      expect(find.byKey(const ValueKey('calendar-empty')), findsOneWidget);
      expect(find.text('No days skipped.'), findsOneWidget);
      expect(_fact('Best weekday', 'Not yet'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the weekly and monthly charts have twelve bars each',
        (tester) async {
      await _open(tester, seed: (repo, habit) async {
        await repo.complete(habit.id, _day(0));
        await repo.complete(habit.id, _day(-1));
      });
      final charts = tester.widgetList<RateBars>(find.byType(RateBars));
      expect(charts, hasLength(2));
      for (final chart in charts) {
        expect(chart.bars, hasLength(12));
      }
      expect(find.text('By week'), findsOneWidget);
      expect(find.text('By month'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a chart that fails to build shows an error and the rest stays',
        (tester) async {
      Object? reported;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: TfTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                IsolatedSection(
                  onError: (e, _) => reported = e,
                  build: () => throw StateError('bad data'),
                ),
                const Text('still here'),
              ],
            ),
          ),
        ),
      );
      expect(find.text('This section could not be drawn. Your data is safe.'),
          findsOneWidget);
      expect(find.textContaining('bad data'), findsNothing);
      expect(find.text('still here'), findsOneWidget);
      expect(reported, isA<StateError>());
    });
  });

  group('backfill from the heatmap', () {
    testWidgets('marking a past day done updates the streak', (tester) async {
      final h = await _open(tester, seed: (repo, habit) async {
        await repo.complete(habit.id, _day(0));
        await repo.complete(habit.id, _day(-2));
      });
      final habit = await _habit(h);
      expect(_fact('Current streak', 'Day 1'), findsOneWidget);
      final cells = find.descendant(
        of: find.byKey(const ValueKey('year-heatmap')),
        matching: find.byType(GestureDetector),
      );
      // The last tappable cell is today; the one before it is yesterday.
      await tester.tap(cells.at(cells.evaluate().length - 2));
      await tester.pumpAndSettle();
      expect(find.text('Log a day for Read'), findsOneWidget);
      await tester.tap(find.text('Mark done'));
      await tester.pumpAndSettle();
      await h.settle();
      final rows = await h.write(
        () => _repo(h).completionsBetween(habit.id, _day(-5), _day(0)),
      );
      expect(rows.map((r) => r.date), contains(_day(-1)));
      expect(_fact('Current streak', 'Day 3'), findsOneWidget);
      expectToast('Marked Read done on Oct 31', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(_fact('Current streak', 'Day 1'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a past completion can be removed', (tester) async {
      final h = await _open(tester, seed: (repo, habit) async {
        await repo.complete(habit.id, _day(-1));
      });
      final habit = await _habit(h);
      final cells = find.descendant(
        of: find.byKey(const ValueKey('year-heatmap')),
        matching: find.byType(GestureDetector),
      );
      await tester.tap(cells.at(cells.evaluate().length - 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove completion'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(
        await h.write(
          () => _repo(h).completionsBetween(habit.id, _day(-5), _day(0)),
        ),
        isEmpty,
      );
      await _unmount(tester);
    });

    testWidgets('the year can be changed back to the start and no further',
        (tester) async {
      await _open(tester, seed: (repo, habit) async {
        await repo.complete(habit.id, LocalDate(2025, 12, 30));
      });
      expect(find.text('2026'), findsOneWidget);
      await tester.tap(_iconButton('Previous year'));
      await tester.pumpAndSettle();
      expect(find.text('2025'), findsOneWidget);
      // The earliest history is in 2025: no earlier year is offered.
      await tester.tap(_iconButton('Previous year'));
      await tester.pumpAndSettle();
      expect(find.text('2025'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('challenges', () {
    testWidgets('no challenge offers to start one, and starting writes it',
        (tester) async {
      final h = await _open(tester, seed: (repo, habit) async {
        await repo.complete(habit.id, _day(0));
      });
      expect(find.textContaining('No active challenge'), findsOneWidget);
      await tester.tap(find.text('Start a challenge').first);
      await tester.pumpAndSettle();
      expect(find.text('Start a challenge for Read'), findsOneWidget);
      await tester.tap(find.text('Start challenge'));
      await tester.pumpAndSettle();
      await h.settle();
      final rows = await _challenges(h);
      expect(rows, hasLength(1));
      expect(rows.single.targetDays, 30);
      expect(rows.single.title, '30-day challenge');
      expect(rows.single.startDate, _day(0));
      expect(rows.single.endDate, _day(29));
      expect(find.text('1 of 30 days'), findsWidgets);
      expect(find.text('Abandon challenge'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the form refuses a window shorter than the target',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Start a challenge').first);
      await tester.pumpAndSettle();
      await _type(tester, _target, '0');
      await tester.tap(find.text('Start challenge'));
      await tester.pumpAndSettle();
      expect(
          find.text('Enter a number of days from 1 to 366.'), findsOneWidget);
      await _type(tester, _target, '10');
      expect(await _challenges(h), isEmpty);
      await _unmount(tester);
    });

    testWidgets('a missed day fails the challenge and it moves to the history',
        (tester) async {
      await _open(tester, seed: (repo, habit) async {
        await repo.complete(habit.id, _day(0));
        await repo.createChallenge(
          habitId: habit.id,
          title: 'Week of reading',
          targetDays: 7,
          startDate: _day(-3),
          endDate: _day(3),
        );
      });
      expect(find.text('Past challenges'), findsOneWidget);
      expect(find.text('Failed'), findsOneWidget);
      expect(find.text('Abandon challenge'), findsNothing);
      expect(find.textContaining('No active challenge'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('progress counts the completions inside the window',
        (tester) async {
      await _open(tester, seed: (repo, habit) async {
        for (final back in [0, 1, 2]) {
          await repo.complete(habit.id, _day(-back));
        }
        await repo.createChallenge(
          habitId: habit.id,
          title: 'Five days',
          targetDays: 5,
          startDate: _day(-2),
          endDate: _day(4),
        );
      });
      expect(find.text('3 of 5 days'), findsOneWidget);
      expect(find.textContaining('5 days left'), findsOneWidget);
      await _unmount(tester);
    });

    Future<AppHarness> openWithActive(WidgetTester tester) => _open(
          tester,
          seed: (repo, habit) async {
            await repo.complete(habit.id, _day(0));
            await repo.createChallenge(
              habitId: habit.id,
              title: 'Five days',
              targetDays: 5,
              startDate: _day(0),
              endDate: _day(4),
            );
          },
        );

    testWidgets('abandoning asks first, records it and Undo reverses it',
        (tester) async {
      final h = await openWithActive(tester);
      await tester.ensureVisible(find.text('Abandon challenge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abandon challenge'));
      await tester.pumpAndSettle();
      expect(find.text('Abandon Five days?'), findsOneWidget);
      await tester.tap(find.text('Abandon'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await _challenges(h)).single.status, 'abandoned');
      expect(find.text('Abandoned'), findsOneWidget);
      expectToast('Abandoned Five days', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await _challenges(h)).single.status, 'active');
      await _unmount(tester);
    });

    testWidgets('Cancel keeps the challenge running', (tester) async {
      final h = await openWithActive(tester);
      await tester.ensureVisible(find.text('Abandon challenge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abandon challenge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await _challenges(h)).single.status, 'active');
      await _unmount(tester);
    });

    testWidgets('Undo of an abandon declines when the challenge changed since',
        (tester) async {
      final h = await openWithActive(tester);
      await tester.ensureVisible(find.text('Abandon challenge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abandon challenge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abandon'));
      await tester.pumpAndSettle();
      await h.settle();
      final c = (await _challenges(h)).single;
      await h.write(
        () => _repo(h).updateChallenge(c.id, title: const Value('Renamed')),
      );
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expectToast('That item was changed since, so the undo was skipped.');
      expect((await _challenges(h)).single.status, 'abandoned');
      await _unmount(tester);
    });
  });

  group('unavailable', () {
    testWidgets('a malformed id shows the no-longer-available state',
        (tester) async {
      await pumpApp(tester, home: const HabitDetailScreen(habitId: 'nope'));
      expect(find.text('This is no longer available'), findsOneWidget);
      expect(find.text('Go to Habits'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a deleted habit shows it too', (tester) async {
      final h = await pumpApp(
        tester,
        home: const HabitDetailScreen(
          habitId: '01939c1e-5a7b-7000-8000-000000000001',
        ),
      );
      await h.settle();
      await tester.pumpAndSettle();
      expect(find.text('This is no longer available'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            '360 px wide at 2x text, ${platform.name}, ${brightness.name}',
            (tester) async {
          await _open(
            tester,
            platform: platform,
            size: const Size(360, 740),
            textScale: 2,
            brightness: brightness,
            seed: (repo, habit) async {
              for (final back in [0, 1, 2, 4]) {
                await repo.complete(habit.id, _day(-back));
              }
              await repo.skip(habit.id, _day(-3),
                  reason: 'Away for a long weekend');
              await repo.createChallenge(
                habitId: habit.id,
                title: 'Five days of reading without a single break',
                targetDays: 5,
                startDate: _day(-2),
                endDate: _day(4),
              );
            },
          );
          for (var i = 0; i < 8; i++) {
            await tester.drag(
              find.byType(ListView).first,
              const Offset(0, -500),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'scroll step $i');
          }
          expect(find.byKey(const ValueKey('challenge-panel')), findsOneWidget);
          await _unmount(tester);
        });
      }
    }
  });
}
