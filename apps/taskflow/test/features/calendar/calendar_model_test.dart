/// The calendar's pure rules: which day an item sits on, how a day is packed,
/// what its heading counts, and how dense a month cell is. No widgets.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/src/features/calendar/calendar_labels.dart';
import 'package:taskflow/src/features/calendar/calendar_model.dart';
import 'package:taskflow/src/l10n/l10n.dart' show AppLocalizations;
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../recurrence/series_fixture.dart';

CalendarItem _item(
  String id,
  LocalDate day, {
  int? start,
  int minutes = 60,
  CalendarItemKind kind = CalendarItemKind.task,
  bool completed = false,
}) =>
    CalendarItem(
      id: id,
      kind: kind,
      title: id,
      date: day,
      startMinute: start,
      durationMinutes: minutes,
      completed: completed,
      hasBlock: start != null && kind == CalendarItemKind.task,
      taskId: id,
    );

void main() {
  final mon = LocalDate(2026, 11, 2);
  final tue = LocalDate(2026, 11, 3);

  group('itemOfTask', () {
    test('a scheduled task with a start is a timed block on its day', () async {
      final fx = await _rows();
      final row = fx.timed;
      final item = itemOfTask(row)!;
      expect(item.date, mon);
      expect(item.startMinute, 9 * 60);
      expect(item.durationMinutes, 90);
      expect(item.hasBlock, isTrue);
      expect(item.editable, isTrue);
      expect(item.dueOnly, isFalse);
      await fx.close();
    });

    test('a task with only a due date is all-day and cannot be dragged',
        () async {
      final fx = await _rows();
      final item = itemOfTask(fx.dueOnly)!;
      expect(item.date, tue);
      expect(item.startMinute, isNull);
      expect(item.dueOnly, isTrue);
      expect(item.editable, isFalse);
      await fx.close();
    });

    test('a scheduled date wins over the due date; no estimate is 30 minutes',
        () async {
      final fx = await _rows();
      final item = itemOfTask(fx.both)!;
      expect(item.date, mon);
      expect(item.startMinute, isNull, reason: 'scheduled day, no start');
      expect(item.durationMinutes, defaultBlockMinutes);
      expect(item.isTimed, isFalse);
      await fx.close();
    });

    test('a task with no day is not on the calendar', () async {
      final fx = await _rows();
      expect(itemOfTask(fx.undated), isNull);
      await fx.close();
    });

    test('a closed task is completed', () async {
      final fx = await _rows();
      expect(itemOfTask(fx.done)!.completed, isTrue);
      await fx.close();
    });
  });

  group('focus sessions', () {
    test('work phases become neutral, read-only blocks on their start day', () {
      final started = DateTime(2026, 11, 2, 14, 30);
      final rows = [
        _focusRow('a', started, 25 * 60, 'work'),
        _focusRow('b', started, 5 * 60, 'short_break'),
      ];
      final items = itemsOfFocus(rows);
      expect(items, hasLength(1), reason: 'breaks are not shown');
      final item = items.single;
      expect(item.kind, CalendarItemKind.focus);
      expect(item.startMinute, 14 * 60 + 30);
      expect(item.durationMinutes, 25);
      expect(item.editable, isFalse);
      expect(item.date, mon);
    });

    test('a few seconds still take one minute', () {
      final rows = [_focusRow('a', DateTime(2026, 11, 2, 8), 20, 'work')];
      expect(itemsOfFocus(rows).single.durationMinutes, 1);
    });
  });

  group('groupByDay', () {
    final items = [
      _item('t', mon, start: 600),
      _item('r', mon, start: 700, kind: CalendarItemKind.recurring),
      _item('f', mon, start: 800, kind: CalendarItemKind.focus),
      _item('d', tue),
    ];

    test('groups by day and orders by start, all-day first', () {
      final byDay = groupByDay(items);
      expect(byDay[mon]!.map((i) => i.id), ['t', 'r', 'f']);
      expect(byDay[tue]!.map((i) => i.id), ['d']);
    });

    test('filters drop whole kinds', () {
      final byDay = groupByDay(
        items,
        filters: const CalendarFilters(tasks: false, focus: false),
      );
      expect(byDay[mon]!.map((i) => i.id), ['r']);
      expect(byDay.containsKey(tue), isFalse);
    });
  });

  group('planDay', () {
    test('splits all-day from timed and packs overlaps side by side', () {
      final plan = planDay([
        _item('a', mon, start: 540, minutes: 60),
        _item('b', mon, start: 570, minutes: 60),
        _item('c', mon, start: 720, minutes: 30),
        _item('x', mon),
      ]);
      expect(plan.allDay.map((i) => i.id), ['x']);
      final byId = {for (final p in plan.timed) p.item.id: p.placed};
      expect(byId['a']!.columnCount, 2);
      expect(byId['b']!.columnCount, 2);
      expect(byId['a']!.column, isNot(byId['b']!.column));
      expect(byId['c']!.columnCount, 1);
    });

    test('twelve blocks at the same time all stay visible', () {
      final plan = planDay([
        for (var i = 0; i < 12; i++) _item('b$i', mon, start: 600),
      ]);
      expect(plan.timed, hasLength(12));
      expect({for (final p in plan.timed) p.placed.column}, hasLength(12));
    });

    test('a short block is drawn at least 15 minutes tall', () {
      final plan = planDay([_item('s', mon, start: 600, minutes: 5)]);
      expect(plan.timed.single.placed.visualEndMinute, 615);
    });

    test('an empty day has nothing', () {
      final plan = planDay(const []);
      expect(plan.allDay, isEmpty);
      expect(plan.timed, isEmpty);
    });
  });

  group('totals and density', () {
    test('count and scheduled minutes skip focus phases and all-day items', () {
      final totals = totalsOf([
        _item('a', mon, start: 540, minutes: 60),
        _item('b', mon, start: 600, minutes: 30),
        _item('x', mon),
        _item('f', mon, start: 900, kind: CalendarItemKind.focus),
      ]);
      expect(totals.count, 3);
      expect(totals.scheduledMinutes, 90);
    });

    test('density levels grow with weighted priority', () {
      DayDensity d(int count, int weight) =>
          DayDensity(count: count, weightedPriority: weight);
      expect(densityLevel(null), 0);
      expect(densityLevel(d(0, 0)), 0);
      expect(densityLevel(d(1, 3)), 1);
      expect(densityLevel(d(2, 8)), 2);
      expect(densityLevel(d(4, 16)), 3);
      expect(densityLevel(d(9, 40)), 4);
    });

    test('a past day with open work is overdue, with only done work is not',
        () {
      final today = LocalDate(2026, 11, 5);
      expect(isOverdueDay(mon, today, [_item('a', mon)]), isTrue);
      expect(
        isOverdueDay(mon, today, [_item('a', mon, completed: true)]),
        isFalse,
      );
      expect(isOverdueDay(today, today, [_item('a', today)]), isFalse);
      expect(
        isOverdueDay(
            mon, today, [_item('f', mon, kind: CalendarItemKind.focus)]),
        isFalse,
      );
    });

    test('month totals count only the month\'s own days', () {
      final byDay = {
        LocalDate(2026, 10, 31): [
          _item('a', LocalDate(2026, 10, 31), start: 0)
        ],
        mon: [_item('b', mon, start: 540, minutes: 30)],
      };
      final totals = monthTotals(mon, byDay);
      expect(totals.count, 1);
      expect(totals.scheduledMinutes, 30);
    });

    test('a month grid is whole weeks and includes the neighbours', () {
      final cells = monthCells(mon, WeekStart.monday);
      expect(cells.length % 7, 0);
      expect(cells.first, LocalDate(2026, 10, 26));
      expect(cells.last, LocalDate(2026, 12, 6));
    });
  });

  group('labels', () {
    setUpAll(() => initializeDateFormatting('en'));

    test('durations read as hours and minutes', () {
      // A real l10n instance, so the plural and placeholder paths run.
      final l10n = _l10n();
      expect(durationText(l10n, 45), '45m');
      expect(durationText(l10n, 120), '2h');
      expect(durationText(l10n, 90), '1h 30m');
      expect(dayTotalsText(l10n, DayTotals.none), isNull);
      expect(
        dayTotalsText(l10n, const DayTotals(count: 1, scheduledMinutes: 0)),
        '1 task',
      );
      expect(
        dayTotalsText(l10n, const DayTotals(count: 3, scheduledMinutes: 240)),
        '3 tasks, 4h',
      );
      expect(rangeText(l10n, 9 * 60, 10 * 60 + 30), contains('to'));
    });
  });
}

AppLocalizations _l10n() => AppLocalizationsEn();

FocusSessionRow _focusRow(
  String id,
  DateTime started,
  int seconds,
  String kind,
) =>
    FocusSessionRow(
      id: id,
      updatedAt: 0,
      hlc: 'h',
      lastDeviceId: 'd',
      taskId: null,
      taskTitleSnapshot: 'Write',
      kind: kind,
      startedAt: started.millisecondsSinceEpoch,
      endedAt: started.millisecondsSinceEpoch + seconds * 1000,
      plannedSeconds: seconds,
      actualSeconds: seconds,
      completed: true,
      localDate: LocalDate(started.year, started.month, started.day),
    );

class _Rows {
  _Rows(this._close, this.timed, this.dueOnly, this.both, this.undated,
      this.done);

  final Future<void> Function() _close;
  final TaskRow timed;
  final TaskRow dueOnly;
  final TaskRow both;
  final TaskRow undated;
  final TaskRow done;

  Future<void> close() => _close();
}

Future<_Rows> _rows() async {
  final w = await SeriesWorld.open();
  final schedule = SchedulingRepository(w.db, w.sync);
  final mon = LocalDate(2026, 11, 2);
  final tue = LocalDate(2026, 11, 3);
  final timed = await w.tasks.create(title: 'Standup');
  await schedule.scheduleBlock(timed.id,
      date: mon, startMinute: 9 * 60, estimateMinutes: 90);
  final dueOnly = await w.tasks.create(title: 'Pay', dueDate: tue);
  final both =
      await w.tasks.create(title: 'Plan', dueDate: tue, scheduledDate: mon);
  final undated = await w.tasks.create(title: 'Someday');
  final done = await w.tasks.create(title: 'Done', dueDate: mon);
  await w.tasks.complete(done.id);
  return _Rows(
    w.close,
    (await w.tasks.find(timed.id))!,
    dueOnly,
    both,
    undated,
    (await w.tasks.find(done.id))!,
  );
}
