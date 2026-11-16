/// Today on real data: an in-memory database seeded through the real
/// repositories, rendered through the real providers. Only the date and the
/// stamping clock are pinned.
///
/// Run once more with `TZ=Pacific/Kiritimati` (UTC+14) to check the date
/// boundaries: every instant below is built with the local-time constructor, so
/// the suite must pass in any zone.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/today/today_providers.dart';
import 'package:taskflow/src/features/today/today_screen.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/shell/page_column.dart';
import 'package:taskflow/src/shell/android_shell.dart' show androidFabSize;
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';

final _today = LocalDate(2026, 11, 1);
final _yesterday = LocalDate(2026, 10, 31);
final _lastWeek = LocalDate(2026, 10, 25);
final _tomorrow = LocalDate(2026, 11, 2);

/// 09:00 local on [_today]: when every write in these tests "happens".
final _now = DateTime(2026, 11, 1, 9);

/// Today on the shared `pumpApp`: the screen inside a Scaffold, optionally with
/// stand-ins for the Android FAB and bottom bar.
class _Harness {
  _Harness(this.tester, this.db);

  final WidgetTester tester;
  final TaskFlowDatabase db;
  late ProviderContainer container;
  late AppHarness _app;

  TaskRepository get tasks => container.read(taskRepositoryProvider);

  Future<void> start({
    List<Override> overrides = const [],
    Size size = const Size(1280, 800),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    LocalDate? today,
    DateTime Function()? clock,
    Future<void> Function()? seed,
    bool androidChrome = false,
  }) async {
    _app = await pumpApp(
      tester,
      db: db,
      now: _now,
      today: today ?? _today,
      clock: clock,
      size: size,
      textScale: textScale,
      brightness: brightness,
      overrides: overrides,
      seed: seed == null
          ? null
          : (s) {
              container = s.container;
              return seed();
            },
      home: Scaffold(
        body: const TodayScreen(),
        // Stand-ins with the shell's real FAB size and a bottom bar, so the
        // Scaffold places the button exactly as the Android shell does.
        floatingActionButton: androidChrome
            ? const SizedBox.square(
                key: ValueKey('test-fab'),
                dimension: androidFabSize,
              )
            : null,
        bottomNavigationBar: androidChrome ? const SizedBox(height: 64) : null,
      ),
    );
    container = _app.container;
  }

  /// Unmounts the screen and disposes the container, cancelling the
  /// midnight-rollover timer that the real `todayProvider` schedules. Tests
  /// that use the real provider call this before they finish.
  Future<void> dispose() => _app.dispose();

  /// Lets Drift's timer-driven streams deliver, then rebuilds.
  Future<void> settle() => _app.settle();

  Future<void> write(Future<void> Function() body) => _app.write(body);
}

void main() {
  late TaskFlowDatabase db;

  setUp(() => db = TaskFlowDatabase(NativeDatabase.memory()));
  tearDown(() async {
    await db.close();
  });

  Finder text(String s) => find.text(s);

  /// Titles in the order they appear on screen.
  List<String> listedTitles(WidgetTester tester, Iterable<String> candidates) {
    final found = <String, double>{};
    for (final t in candidates) {
      final f = find.text(t);
      if (f.evaluate().isNotEmpty) found[t] = tester.getTopLeft(f).dy;
    }
    final titles = found.keys.toList()
      ..sort((a, b) => found[a]!.compareTo(found[b]!));
    return titles;
  }

  Future<void> seedMixed(_Harness h) async {
    final repo = h.tasks;
    await repo.create(title: 'Overdue old', dueDate: _lastWeek);
    await repo.create(title: 'Overdue yesterday', dueDate: _yesterday);
    await repo.create(title: 'Task for today', dueDate: _today);
    await repo.create(title: 'Future task', dueDate: _tomorrow);
    await repo.create(title: 'No date task');
    final done = await repo.create(title: 'Finished task', dueDate: _today);
    await repo.setStatus(done.id, TaskStatus.completed);
    final cancelled = await repo.create(
      title: 'Cancelled task',
      dueDate: _today,
    );
    await repo.setStatus(cancelled.id, TaskStatus.cancelled);
    final gone = await repo.create(title: 'Deleted task', dueDate: _today);
    await repo.delete(gone.id);
  }

  testWidgets('the content column is centred on a wide window', (
    tester,
  ) async {
    final h = _Harness(tester, db);
    await h.start(
      size: const Size(1440, 900),
      seed: () async => seedMixed(h),
    );

    final column = tester.getRect(find.byType(ListView));
    expect(column.width, lessThanOrEqualTo(dashboardColumnMaxWidth));
    expect(column.center.dx, closeTo(720, 0.5));
  });

  testWidgets('a wide window puts the tasks left and the side panels right', (
    tester,
  ) async {
    final h = _Harness(tester, db);
    await h.start(
      size: const Size(1440, 900),
      seed: () async => seedMixed(h),
    );
    expect(find.byKey(const ValueKey('dash-two-pane')), findsOneWidget);
    // Balanced (the default, D-9): the lead and the tasks on the left, the
    // schedule, focus and habits panels on the right.
    final tasks = tester.getTopLeft(find.text('Overdue')).dx;
    final lead = tester.getTopLeft(find.byKey(const ValueKey('today-lead'))).dx;
    final schedule = tester.getTopLeft(text("Today's schedule")).dx;
    expect(lead, lessThanOrEqualTo(tasks));
    expect(schedule, greaterThan(tasks + 600));
  });

  testWidgets('a phone keeps one column', (tester) async {
    final h = _Harness(tester, db);
    await h.start(
      size: const Size(412, 915),
      androidChrome: true,
      seed: () async => seedMixed(h),
    );
    expect(find.byKey(const ValueKey('dash-two-pane')), findsNothing);
  });

  testWidgets('the last row scrolls fully clear of the FAB on a phone', (
    tester,
  ) async {
    final h = _Harness(tester, db);
    await h.start(
      size: const Size(412, 915),
      androidChrome: true,
      seed: () async {
        for (var i = 0; i < 14; i++) {
          await h.tasks.create(
            title: 'Row $i',
            dueDate: _today,
            priority: Priority.high,
          );
        }
      },
    );

    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pump(const Duration(milliseconds: 500));

    final fab = tester.getRect(find.byKey(const ValueKey('test-fab')));
    final icons = find.byType(TfPriorityIndicator);
    final last = icons.evaluate().length - 1;
    final lastIcon = tester.getRect(icons.at(last));
    expect(lastIcon.overlaps(fab), isFalse, reason: '$lastIcon vs $fab');
  });

  testWidgets('lists exactly overdue and due today, overdue first', (
    tester,
  ) async {
    final h = _Harness(tester, db);
    await h.start(seed: () async => seedMixed(h));

    expect(
      listedTitles(tester, [
        'Overdue old',
        'Overdue yesterday',
        'Task for today',
        'Future task',
        'No date task',
        'Finished task',
        'Cancelled task',
        'Deleted task',
      ]),
      ['Overdue old', 'Overdue yesterday', 'Task for today'],
    );

    final l10n = AppLocalizations.of(tester.element(find.byType(TodayScreen)));
    final overdueY = tester.getTopLeft(text(l10n.todayOverdue)).dy;
    final todayY = tester.getTopLeft(text(l10n.todayDueToday)).dy;
    expect(overdueY, lessThan(todayY));
    expect(
      tester.getTopLeft(text('Overdue yesterday')).dy,
      lessThan(todayY),
    );
    expect(tester.getTopLeft(text('Task for today')).dy, greaterThan(todayY));
  });

  testWidgets('orders by due date, then priority, within the groups', (
    tester,
  ) async {
    final h = _Harness(tester, db);
    await h.start(
      seed: () async {
        final r = h.tasks;
        await r.create(
          title: 'T low',
          dueDate: _today,
          priority: Priority.low,
        );
        await r.create(
          title: 'T high',
          dueDate: _today,
          priority: Priority.high,
        );
        await r.create(
          title: 'T very high',
          dueDate: _today,
          priority: Priority.veryHigh,
        );
        await r.create(
          title: 'O newer high',
          dueDate: _yesterday,
          priority: Priority.veryHigh,
        );
        await r.create(
          title: 'O older low',
          dueDate: _lastWeek,
          priority: Priority.veryLow,
        );
      },
    );

    expect(
      listedTitles(tester, [
        'T low',
        'T high',
        'T very high',
        'O newer high',
        'O older low',
      ]),
      ['O older low', 'O newer high', 'T very high', 'T high', 'T low'],
    );
  });

  testWidgets(
      'shows counts with plurals, project name, and due date only '
      'on overdue rows', (tester) async {
    final h = _Harness(tester, db);
    await h.start(
      seed: () async {
        final project = await h.container
            .read(projectRepositoryProvider)
            .create(name: 'Kitchen refit');
        await h.tasks.create(
          title: 'Order tiles',
          projectId: project.id,
          dueDate: _today,
        );
        await h.tasks.create(
            title: 'Late one', dueDate: DateTime(2026, 10, 28).toLocalDate());
        await h.tasks.create(title: 'Late two', dueDate: _yesterday);
      },
    );

    expect(text('1 task'), findsOneWidget);
    expect(text('2 tasks'), findsOneWidget);
    expect(text('Kitchen refit'), findsOneWidget);
    expect(text('Due Oct 28'), findsOneWidget);
    expect(text('Due Oct 31'), findsOneWidget);
    // Due-today rows carry no due date.
    expect(find.textContaining('Due Nov'), findsNothing);
  });

  testWidgets('completing a row calls setStatus and removes it live', (
    tester,
  ) async {
    final h = _Harness(tester, db);
    late String id;
    await h.start(
      seed: () async {
        id = (await h.tasks.create(title: 'Pay invoice', dueDate: _today)).id;
        await h.tasks.create(title: 'Reply to Sam', dueDate: _today);
      },
    );
    expect(text('Pay invoice'), findsOneWidget);

    await tester.tap(find.byType(TfCheckbox).first);
    await h.settle();

    expect(text('Pay invoice'), findsNothing);
    expect(text('Reply to Sam'), findsOneWidget);
    final stored = await tester.runAsync(() => h.tasks.find(id));
    expect(stored!.status, TaskStatus.completed);
    expect(stored.completedAt, _now.millisecondsSinceEpoch);
    expect(text('1 task'), findsOneWidget);
  });

  testWidgets('completing the last row shows the all-done state', (
    tester,
  ) async {
    final h = _Harness(tester, db);
    await h.start(
      seed: () async {
        await h.tasks.create(title: 'Only task', dueDate: _today);
      },
    );
    await tester.tap(find.byType(TfCheckbox).first);
    await h.settle();

    expect(text('All done for today'), findsOneWidget);
    expect(text('Only task'), findsNothing);
  });

  testWidgets('a task changed elsewhere appears without a refresh', (
    tester,
  ) async {
    final h = _Harness(tester, db);
    await h.start();
    expect(text('Your day starts here'), findsOneWidget);

    await h.write(() async {
      await h.tasks.create(title: 'Arrived later', dueDate: _today);
    });

    expect(text('Arrived later'), findsOneWidget);
    expect(text('Your day starts here'), findsNothing);
  });

  group('empty states', () {
    testWidgets('brand new: no tasks at all', (tester) async {
      final h = _Harness(tester, db);
      await h.start();
      expect(text('Your day starts here'), findsOneWidget);
      expect(text('Nothing is due today'), findsNothing);
      expect(text('All done for today'), findsNothing);
    });

    testWidgets('nothing due: tasks exist but none is due', (tester) async {
      final h = _Harness(tester, db);
      await h.start(
        seed: () async {
          await h.tasks.create(title: 'Next week', dueDate: _tomorrow);
        },
      );
      expect(text('Nothing is due today'), findsOneWidget);
      expect(text('Your day starts here'), findsNothing);
      expect(text('All done for today'), findsNothing);
    });

    testWidgets('all done: work due was finished today', (tester) async {
      final h = _Harness(tester, db);
      await h.start(
        seed: () async {
          final t = await h.tasks.create(title: 'Done early', dueDate: _today);
          await h.tasks.setStatus(t.id, TaskStatus.completed);
        },
      );
      expect(text('All done for today'), findsOneWidget);
      expect(text('Nothing is due today'), findsNothing);
      expect(text('Your day starts here'), findsNothing);
    });

    testWidgets('only deleted tasks count as brand new', (tester) async {
      final h = _Harness(tester, db);
      await h.start(
        seed: () async {
          final t = await h.tasks.create(title: 'Gone', dueDate: _today);
          await h.tasks.delete(t.id);
        },
      );
      expect(text('Your day starts here'), findsOneWidget);
    });

    testWidgets('work finished on an earlier day is not "all done"', (
      tester,
    ) async {
      final h = _Harness(tester, db);
      await h.start(
        today: LocalDate(2026, 11, 2),
        seed: () async {
          final t = await h.tasks.create(title: 'Yesterday', dueDate: _today);
          await h.tasks.setStatus(t.id, TaskStatus.completed);
        },
      );
      expect(text('Nothing is due today'), findsOneWidget);
      expect(text('All done for today'), findsNothing);
    });
  });

  group('loading and error', () {
    testWidgets('shows a spinner, never a false empty state, while loading', (
      tester,
    ) async {
      final h = _Harness(tester, db);
      await h.start(
        overrides: [
          openDueTasksProvider.overrideWith(
            (ref) => const Stream<List<TaskRow>>.empty(),
          ),
        ],
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(text('Your day starts here'), findsNothing);
      expect(text('Nothing is due today'), findsNothing);
      // The frame is there regardless.
      expect(text('Today'), findsOneWidget);
    });

    testWidgets('shows plain error text and retry recovers', (tester) async {
      final h = _Harness(tester, db);
      var fail = true;
      await h.start(
        overrides: [
          openDueTasksProvider.overrideWith(
            (ref) => fail
                ? Stream<List<TaskRow>>.error(StateError('boom: secret'))
                : Stream<List<TaskRow>>.value(const []),
          ),
        ],
      );

      expect(text('Today could not be loaded'), findsOneWidget);
      // Never a raw exception message.
      expect(find.textContaining('boom'), findsNothing);
      // One failure, one retry: the lead card only says its numbers are
      // missing and leaves the retry to the task list.
      expect(text('Try again'), findsOneWidget);
      expect(
        text("The day's numbers are unavailable right now."),
        findsOneWidget,
      );
      // The header and quick add still work around the failure.
      expect(text('Today'), findsOneWidget);

      fail = false;
      h.container.read(todayDataProvider); // keep alive across the retry
      await tester.tap(text('Try again'));
      await h.settle();
      expect(text('Today could not be loaded'), findsNothing);
      expect(
          text("The day's numbers are unavailable right now."), findsNothing);
    });
  });

  group('quick add', () {
    testWidgets('creates a task due today and lists it', (tester) async {
      final h = _Harness(tester, db);
      await h.start();

      await tester.enterText(find.byType(EditableText), '  Book dentist ');
      await tester.tap(text('Add'));
      await h.settle();

      expect(text('Book dentist'), findsOneWidget);
      final all = await tester.runAsync(() => h.tasks.listDueOrOverdue(_today));
      expect(all!.single.title, 'Book dentist');
      expect(all.single.dueDate, _today);
      expect(all.single.projectId, isNull);
    });

    testWidgets('ignores a blank title', (tester) async {
      final h = _Harness(tester, db);
      await h.start();
      await tester.enterText(find.byType(EditableText), '   ');
      await tester.tap(text('Add'));
      await h.settle();
      expect(text('Your day starts here'), findsOneWidget);
    });
  });

  group('today and time zones', () {
    testWidgets('clock just before local midnight is still that day', (
      tester,
    ) async {
      final h = _Harness(tester, db);
      await h.start(
        clock: () => DateTime(2026, 11, 1, 23, 59),
        seed: () async {
          await h.tasks.create(title: 'Late night', dueDate: _today);
          await h.tasks.create(title: 'Tomorrow', dueDate: _tomorrow);
        },
      );
      expect(text('Late night'), findsOneWidget);
      expect(text('Tomorrow'), findsNothing);
      await h.dispose();
    });

    testWidgets('clock just after local midnight is the new day', (
      tester,
    ) async {
      final h = _Harness(tester, db);
      await h.start(
        clock: () => DateTime(2026, 11, 2, 0, 1),
        seed: () async {
          await h.tasks.create(title: 'Was today', dueDate: _today);
          await h.tasks.create(title: 'Is today', dueDate: _tomorrow);
        },
      );
      // Yesterday's task is now overdue, and shows its date.
      expect(text('Was today'), findsOneWidget);
      expect(text('Due Nov 1'), findsOneWidget);
      expect(text('Is today'), findsOneWidget);
      expect(text('Monday, November 2'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('midnight rollover keeps the list, no spinner flash', (
      tester,
    ) async {
      final h = _Harness(tester, db);
      var now = DateTime(2026, 11, 1, 23, 59);
      await h.start(
        clock: () => now,
        seed: () async {
          await h.tasks.create(title: 'Stays visible', dueDate: _today);
        },
      );
      expect(text('Stays visible'), findsOneWidget);

      now = DateTime(2026, 11, 2, 0, 1);
      h.container.invalidate(todayProvider);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(text('Stays visible'), findsOneWidget);
      await h.settle();
      expect(text('Due Nov 1'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('leaving the screen mid-write does not throw', (tester) async {
      final h = _Harness(tester, db);
      await h.start();
      await tester.enterText(find.byType(EditableText), 'Late write');
      await tester.tap(text('Add'));
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('header shows the long date beside the title', (tester) async {
      final h = _Harness(tester, db);
      await h.start();
      expect(text('Sunday, November 1'), findsOneWidget);
    });
  });

  group('layout matrix', () {
    const sizes = {
      '360x640': Size(360, 640),
      '1280x800': Size(1280, 800),
    };
    for (final entry in sizes.entries) {
      for (final brightness in Brightness.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets(
            '${entry.key} ${brightness.name} text x$scale renders cleanly',
            (tester) async {
              final h = _Harness(tester, db);
              await h.start(
                size: entry.value,
                brightness: brightness,
                textScale: scale,
                seed: () async {
                  final project = await h.container
                      .read(projectRepositoryProvider)
                      .create(name: 'A fairly long project name for wrapping');
                  await h.tasks.create(
                    title:
                        'An overdue task with a deliberately long title that '
                        'must wrap instead of overflowing the row',
                    projectId: project.id,
                    dueDate: _lastWeek,
                    priority: Priority.veryHigh,
                  );
                  await h.tasks.create(title: 'Short', dueDate: _today);
                },
              );

              expect(tester.takeException(), isNull);
              expect(text('Today'), findsOneWidget);
              expect(text('Overdue'), findsOneWidget);
              expect(text('Due today'), findsOneWidget);
            },
          );
        }
      }
    }

    testWidgets('the empty state fits at 360x640 with 2x text', (
      tester,
    ) async {
      final h = _Harness(tester, db);
      await h.start(size: const Size(360, 640), textScale: 2);
      expect(tester.takeException(), isNull);
      expect(text('Your day starts here'), findsOneWidget);
    });
  });

  testWidgets('has exactly one today rule, in the signal, and no quotes', (
    tester,
  ) async {
    final h = _Harness(tester, db);
    await h.start(seed: () async => seedMixed(h));
    // P12: the rule marks today, so it is the palette's signal fill (the
    // default palette has its own signal hue, not the accent).
    final signal = TfColorSet.light.signalFill;
    final rule = tester.widget<Container>(
      find.byKey(const ValueKey('today-rule')),
    );
    expect(rule.color, signal);
    expect(signal, isNot(TfColorSet.light.accentFill));
    final rules = find.byWidgetPredicate(
      (w) => w is Container && w.color == signal && w.constraints != null,
    );
    expect(rules, findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome), findsNothing);
  });
}

extension on DateTime {
  LocalDate toLocalDate() => LocalDate(year, month, day);
}
