/// The logbook (S-14, P15-T01): completed tasks, newest first, grouped by the
/// local day they were completed on.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/logbook/logbook_model.dart';
import 'package:taskflow/src/features/logbook/logbook_screen.dart';
import 'package:taskflow/src/features/logbook/logbook_providers.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    });

Future<AppHarness> open(
  WidgetTester tester, {
  Future<void> Function(Seeder s)? seed,
  bool android = false,
  double textScale = 1,
  Size? size,
}) =>
    pumpApp(
      tester,
      home: const LogbookScreen(),
      seed: seed,
      textScale: textScale,
      size: size ?? (android ? const Size(412, 915) : const Size(1280, 800)),
      platform: android ? TfPlatformKind.android : TfPlatformKind.desktop,
    );

/// A completed task finished at [at] (local wall time).
Future<TaskRow> doneAt(Seeder s, String title, DateTime at) async {
  final repo = s.container.read(taskRepositoryProvider);
  final row = await s.task(title, completed: true);
  return repo.update(
    row.id,
    completedAt: Value(at.millisecondsSinceEpoch),
  );
}

/// The calendar day of [epochMillis] in a zone [offsetHours] from UTC.
DayOfMillis zone(int offsetHours) => (ms) {
      final t = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
          .add(Duration(hours: offsetHours));
      return LocalDate(t.year, t.month, t.day);
    };

void main() {
  group('grouping by completion day', () {
    // 2026-11-01 20:30 UTC: already 01:30 on Nov 2 in Karachi (+5), still
    // Nov 1 in Los Angeles (-8) and already Nov 2 in Kiritimati (+14).
    final instant = DateTime.utc(2026, 11, 1, 20, 30).millisecondsSinceEpoch;

    /// Completed tasks at [millis], read back through the screen's query.
    Future<List<TaskRow>> rowsAt(WidgetTester tester, List<int> millis) async {
      final h = await open(
        tester,
        seed: (s) async {
          for (var i = 0; i < millis.length; i++) {
            await doneAt(
              s,
              'T$i',
              DateTime.fromMillisecondsSinceEpoch(millis[i]),
            );
          }
        },
      );
      return h.container.read(logbookRowsProvider).requireValue;
    }

    for (final (name, hours, day) in [
      ('Asia/Karachi (+5)', 5, LocalDate(2026, 11, 2)),
      ('Pacific/Kiritimati (+14)', 14, LocalDate(2026, 11, 2)),
      ('America/Los_Angeles (-8)', -8, LocalDate(2026, 11, 1)),
      ('UTC', 0, LocalDate(2026, 11, 1)),
    ]) {
      tw('the same instant lands on the right day in $name', (tester) async {
        final rows = await rowsAt(tester, [instant]);
        final data = buildLogbook(rows, dayOf: zone(hours));
        final header = data.entries.first as LogbookDayHeader;
        expect(header.day, day);
        expect(header.count, 1);
      });
    }

    tw('a day boundary splits two tasks, newest first', (tester) async {
      // 23:30 and 00:30 local, one hour apart: two days in every zone.
      final late = DateTime(2026, 11, 1, 23, 30).millisecondsSinceEpoch;
      final early = DateTime(2026, 11, 2, 0, 30).millisecondsSinceEpoch;
      final rows = await rowsAt(tester, [late, early]);
      final data = buildLogbook(rows);
      expect(data.entries.length, 4);
      final first = data.entries[0] as LogbookDayHeader;
      final second = data.entries[2] as LogbookDayHeader;
      expect(first.day, LocalDate(2026, 11, 2));
      expect(second.day, LocalDate(2026, 11, 1));
      expect((data.entries[1] as LogbookTaskEntry).task.title, 'T1');
      expect((data.entries[3] as LogbookTaskEntry).task.title, 'T0');
    });

    test('the device zone conversion is the local calendar day', () {
      expect(
        localDayOfMillis(DateTime(2026, 11, 1, 23, 59).millisecondsSinceEpoch),
        LocalDate(2026, 11, 1),
      );
      expect(
        localDayOfMillis(DateTime(2026, 11, 2).millisecondsSinceEpoch),
        LocalDate(2026, 11, 2),
      );
    });
  });

  tw('the empty state says nothing is completed yet', (tester) async {
    await open(tester);
    expect(find.text('Nothing completed yet'), findsOneWidget);
    expect(find.text('Go to Tasks'), findsOneWidget);
  });

  tw('days are headed Today, Yesterday and the date, newest first',
      (tester) async {
    await open(
      tester,
      seed: (s) async {
        await doneAt(s, 'Morning run', DateTime(2026, 11, 1, 7, 15));
        await doneAt(s, 'Send invoice', DateTime(2026, 11, 1, 8, 5));
        await doneAt(s, 'Water plants', DateTime(2026, 10, 31, 18, 0));
        await doneAt(s, 'Tax forms', DateTime(2026, 10, 28, 12, 0));
      },
    );
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Wed, Oct 28, 2026'), findsOneWidget);
    expect(find.text('2 tasks'), findsOneWidget);
    expect(find.text('1 task'), findsNWidgets(2));
    // Newest first, and the newest task of a day first.
    double y(String t) => tester.getTopLeft(find.text(t)).dy;
    expect(y('Send invoice'), lessThan(y('Morning run')));
    expect(y('Morning run'), lessThan(y('Water plants')));
    expect(y('Water plants'), lessThan(y('Tax forms')));
    expect(find.textContaining('8:05'), findsOneWidget);
  });

  tw('archived, deleted, open and cancelled tasks are not listed',
      (tester) async {
    final h = await open(
      tester,
      seed: (s) async {
        await doneAt(s, 'Kept', DateTime(2026, 11, 1, 8));
        final archived = await doneAt(s, 'Archived one', DateTime(2026, 11, 1));
        await s.container
            .read(taskRepositoryProvider)
            .update(archived.id, isArchived: const Value(true));
        final gone = await doneAt(s, 'Deleted one', DateTime(2026, 11, 1));
        await s.container.read(taskRepositoryProvider).delete(gone.id);
        await s.task('Still open', dueInDays: 0);
        await s.task('Dropped', status: TaskStatus.cancelled);
      },
    );
    expect(find.text('Kept'), findsOneWidget);
    expect(find.text('Archived one'), findsNothing);
    expect(find.text('Deleted one'), findsNothing);
    expect(find.text('Still open'), findsNothing);
    expect(find.text('Dropped'), findsNothing);
    expect(h.container.read(logbookRowsProvider).value, hasLength(1));
  });

  tw('a change made while the screen is open shows without a refresh',
      (tester) async {
    late TaskRow back;
    final h = await open(
      tester,
      seed: (s) async {
        await doneAt(s, 'Old', DateTime(2026, 10, 30, 9));
        back = await doneAt(s, 'Brought back', DateTime(2026, 11, 1, 8, 59));
        await s.container
            .read(taskRepositoryProvider)
            .update(back.id, isArchived: const Value(true));
      },
    );
    expect(find.text('Brought back'), findsNothing);
    await h.write(
      () => h.tasks.update(back.id, isArchived: const Value(false)),
    );
    expect(find.text('Brought back'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    await h.write(() => h.tasks.update(back.id, isArchived: const Value(true)));
    expect(find.text('Brought back'), findsNothing);
  });

  tw('a long history builds only the rows on screen and pages on demand',
      (tester) async {
    final h = await open(
      tester,
      seed: (s) async {
        for (var i = 0; i < 230; i++) {
          await doneAt(s, 'Done $i', DateTime(2026, 11, 1, 8));
        }
      },
    );
    // Only the visible part of the list exists in the tree.
    final built = tester.widgetList(find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey &&
          '${(w.key! as ValueKey).value}'.startsWith('logbook-task-'),
    ));
    expect(built.length, lessThan(40));
    // The first page is 200 rows; the rest waits behind the button.
    expect(h.container.read(logbookRowsProvider).value, hasLength(200));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('logbook-more')),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('logbook-more')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('logbook-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('logbook-more')));
    await tester.pump();
    expect(h.container.read(logbookLimitProvider), 400);
    for (var i = 0; i < 4; i++) {
      await h.settle();
    }
    expect(h.container.read(logbookRowsProvider).value, hasLength(230));
  });

  tw('360 px at 2x text and RTL do not overflow', (tester) async {
    testLocale = const Locale('ar');
    addTearDown(() => testLocale = null);
    await open(
      tester,
      android: true,
      textScale: 2,
      size: const Size(360, 740),
      seed: (s) async {
        await doneAt(
          s,
          'A rather long task title that has to wrap onto several lines',
          DateTime(2026, 11, 1, 8),
        );
      },
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('logbook')), findsOneWidget);
  });

  test('the route is /logbook', () {
    expect(const LogbookRoute().location, '/logbook');
  });
}
