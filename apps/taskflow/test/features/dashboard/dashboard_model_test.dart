/// The rules of the Today dashboard (P7-T29) without a screen: settings
/// encoding, what a module hides, the grid, and the neighbours of a move.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/dashboard/dashboard_model.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';

DashboardItem item(
  String id,
  DashboardKind kind, {
  DashboardSize size = DashboardSize.medium,
  bool enabled = true,
}) =>
    DashboardItem(
      id: id,
      kind: kind,
      config: DashboardConfig.empty,
      size: size,
      enabled: enabled,
      hlc: 'h',
    );

void main() {
  group('DashboardConfig', () {
    test('encodes with sorted keys so equal settings store equal text', () {
      final a =
          DashboardConfig.empty.set('title', 'A').set('source', 'overdue');
      final b =
          DashboardConfig.empty.set('source', 'overdue').set('title', 'A');
      expect(a.encode(), b.encode());
      expect(a, b);
      expect(a.encode(), '{"source":"overdue","title":"A"}');
    });

    test('a blank value removes the key; text is trimmed', () {
      final c = DashboardConfig.empty.set('title', '  Exam  ');
      expect(c.title, 'Exam');
      expect(c.set('title', '   ').values, isEmpty);
      expect(c.set('title', null).values, isEmpty);
    });

    test('damaged or foreign JSON reads as the defaults, never throws', () {
      for (final bad in ['', '   ', '{', '[1,2]', '"x"', 'null', '42']) {
        final c = DashboardConfig.decode(bad);
        expect(c.values, isEmpty, reason: bad);
        expect(c.numberSource, NumberSource.openTasks);
        expect(c.progressStyle, ProgressStyle.bar);
        expect(c.date, isNull);
      }
      expect(DashboardConfig.decode(null).values, isEmpty);
    });

    test('a wrong type or an unknown value gives the default', () {
      final c = DashboardConfig.decode(
        '{"source":"from-the-future","style":7,"date":"2026-13-45",'
        '"title":5,"url":""}',
      );
      expect(c.numberSource, NumberSource.openTasks);
      expect(c.progressStyle, ProgressStyle.bar);
      expect(c.date, isNull);
      expect(c.title, isNull);
      expect(c.url, isNull);
    });

    test('reads a date, a source and a style', () {
      final c = DashboardConfig.decode(
        '{"date":"2026-12-25","source":"overdue","style":"ring"}',
      );
      expect(c.date.toString(), '2026-12-25');
      expect(c.numberSource, NumberSource.overdue);
      expect(c.progressStyle, ProgressStyle.ring);
    });
  });

  group('kinds', () {
    test('names round trip and an unknown name is null', () {
      for (final k in DashboardKind.values) {
        expect(DashboardKind.fromName(k.name), k);
      }
      expect(DashboardKind.fromName('hologram'), isNull);
    });

    test('the default layout is the four panels Today always had, in order',
        () {
      expect(defaultDashboardKinds, [
        DashboardKind.quickAdd,
        DashboardKind.routine,
        DashboardKind.tasks,
        DashboardKind.rituals,
      ]);
      final layout = DashboardLayout.defaults();
      expect(layout.stored, isFalse);
      expect([for (final i in layout.items) i.kind], defaultDashboardKinds);
    });

    test('built-in panels are not configurable or sizeable', () {
      for (final k in DashboardKind.values.where((k) => k.builtin)) {
        expect(k.configurable, isFalse, reason: k.name);
        expect(k.sizeable, isFalse, reason: k.name);
      }
      expect(DashboardKind.countdown.configurable, isTrue);
      expect(DashboardKind.focus.configurable, isFalse);
      expect(DashboardKind.focus.sizeable, isTrue);
    });
  });

  group('modules', () {
    final layout = DashboardLayout(
      items: [
        item('a', DashboardKind.routine),
        item('b', DashboardKind.focus),
        item('c', DashboardKind.note),
        item('d', DashboardKind.tasks, enabled: false),
      ],
      stored: true,
    );

    test('everything shows while every module is on', () {
      expect(
        [for (final i in layout.visible(ModuleSelection.all)) i.id],
        ['a', 'b', 'c'],
      );
      expect(layout.arrangeable(ModuleSelection.all), hasLength(4));
    });

    test('a hidden module takes its widgets away everywhere', () {
      const habitsOff = ModuleSelection(hidden: {AppModule.habits});
      const focusOff = ModuleSelection(hidden: {AppModule.focus});
      expect([for (final i in layout.visible(habitsOff)) i.id], ['b', 'c']);
      expect([for (final i in layout.visible(focusOff)) i.id], ['a', 'c']);
      expect(
        [for (final i in layout.arrangeable(focusOff)) i.id],
        ['a', 'c', 'd'],
      );
    });

    test('the add panel offers new kinds always, built-ins only when missing',
        () {
      final kinds = addableKinds(layout, ModuleSelection.all);
      expect(kinds, contains(DashboardKind.number));
      expect(kinds, contains(DashboardKind.note), reason: 'a second note');
      expect(kinds, contains(DashboardKind.quickAdd), reason: 'missing');
      expect(kinds, isNot(contains(DashboardKind.tasks)), reason: 'present');
      expect(kinds, isNot(contains(DashboardKind.routine)));
      const focusOff = ModuleSelection(hidden: {AppModule.focus});
      expect(
        addableKinds(layout, focusOff),
        isNot(contains(DashboardKind.focus)),
      );
    });
  });

  group('grid', () {
    test('one, two or three columns by width', () {
      expect(dashboardColumns(320), 1);
      expect(dashboardColumns(459), 1);
      expect(dashboardColumns(460), 2);
      expect(dashboardColumns(699), 2);
      expect(dashboardColumns(700), 3);
      expect(dashboardColumns(760), 3);
    });

    test('built-ins take the full width, cards span by their size', () {
      final tasks = item('t', DashboardKind.tasks);
      final small = item('s', DashboardKind.number, size: DashboardSize.small);
      final medium = item('m', DashboardKind.note);
      final large = item('l', DashboardKind.note, size: DashboardSize.large);
      for (final cols in [1, 2, 3]) {
        expect(dashboardSpan(tasks, cols), cols);
        expect(dashboardSpan(large, cols), cols);
      }
      expect([1, 2, 3].map((c) => dashboardSpan(small, c)), [1, 1, 1]);
      expect([1, 2, 3].map((c) => dashboardSpan(medium, c)), [1, 2, 2]);
    });
  });

  group('moving', () {
    // Stored order: a, b (hidden by the person), c, d.
    const full = ['a', 'b', 'c', 'd'];
    const arranged = ['a', 'b', 'c', 'd'];

    test('up lands between the stored neighbours of the one it passes', () {
      expect(neighboursForMove(full, arranged, 'c', up: true),
          (afterId: 'a', beforeId: 'b'));
      expect(neighboursForMove(full, arranged, 'b', up: true),
          (afterId: null, beforeId: 'a'));
    });

    test('down lands after the one it passes', () {
      expect(neighboursForMove(full, arranged, 'a', up: false),
          (afterId: 'b', beforeId: 'c'));
      expect(neighboursForMove(full, arranged, 'c', up: false),
          (afterId: 'd', beforeId: null));
    });

    test('the ends do not move further, an unknown id does nothing', () {
      expect(neighboursForMove(full, arranged, 'a', up: true), isNull);
      expect(neighboursForMove(full, arranged, 'd', up: false), isNull);
      expect(neighboursForMove(full, arranged, 'zz', up: true), isNull);
    });

    test('rows the person cannot see (a hidden module) are stepped over', () {
      // b belongs to a hidden module: the person sees a, c, d.
      const seen = ['a', 'c', 'd'];
      expect(neighboursForMove(full, seen, 'c', up: true),
          (afterId: null, beforeId: 'a'));
      expect(neighboursForMove(full, seen, 'a', up: false),
          (afterId: 'c', beforeId: 'd'));
    });

    test('neighboursNow reports where it sits to put it back', () {
      expect(neighboursNow(full, 'b'), (afterId: 'a', beforeId: 'c'));
      expect(neighboursNow(full, 'a'), (afterId: null, beforeId: 'b'));
      expect(neighboursNow(full, 'd'), (afterId: 'c', beforeId: null));
    });
  });

  group('helpers', () {
    test('a link opens only as http or https with a host', () {
      expect(
          safeWebAddress('example.com/a')!.toString(), 'https://example.com/a');
      expect(safeWebAddress('http://example.com')!.scheme, 'http');
      expect(safeWebAddress('  https://example.com  '), isNotNull);
      for (final bad in [
        null,
        '',
        '   ',
        'javascript:alert(1)',
        'file:///etc/passwd',
        'mailto:a@b.c',
        'ftp://example.com',
        'https://',
      ]) {
        expect(safeWebAddress(bad), isNull, reason: '$bad');
      }
    });

    test('percent done is whole, rounded down, and null when nothing is due',
        () {
      expect(percentDone(0, 0), isNull);
      expect(percentDone(0, 4), 0);
      expect(percentDone(1, 2), 33);
      expect(percentDone(2, 1), 66);
      expect(percentDone(3, 0), 100);
    });
  });
}
