import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_import/tf_import.dart';

import '../support/fixtures.dart';

String uid(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

LegacyHabit habit(
  int n, {
  String frequency = 'daily',
  List<int> days = const [],
  String? createdAt = '2026-03-10T08:00:00.000Z',
  bool? archived,
}) =>
    LegacyHabit.fromJson({
      'id': uid(n),
      'name': 'Habit $n',
      'frequency': frequency,
      'targetDays': days,
      'color': '#fff',
      'icon': 'x',
      'streak': 4,
      'longestStreak': 9,
      if (createdAt != null) 'createdAt': createdAt,
      if (archived != null) 'isArchived': archived,
    });

LegacyHabitCompletion done(int n, int habitN, String date,
        {String? at = '2026-04-01T07:00:00.000Z'}) =>
    LegacyHabitCompletion.fromJson({
      'id': uid(n),
      'habitId': uid(habitN),
      'date': date,
      if (at != null) 'completedAt': at,
    });

HabitsMappingResult map(
  List<LegacyHabit> h, [
  List<LegacyHabitCompletion> c = const [],
  List<LegacyHabitSkipLog> s = const [],
  HabitsMappingOptions options = const HabitsMappingOptions(),
]) =>
    mapHabits(habits: h, completions: c, skips: s, options: options);

String days(HabitsMappingResult r, [int i = 0]) =>
    r.habits[i].values['scheduleDays']! as String;

void main() {
  group('weekday mapping (legacy 0=Sun..6=Sat to ISO 1=Mon..7=Sun)', () {
    test('every day converts', () {
      expect([for (var d = 0; d <= 6; d++) legacyWeekdayToIso(d)],
          [7, 1, 2, 3, 4, 5, 6]);
    });
    test('out of range is null', () {
      expect(legacyWeekdayToIso(-1), isNull);
      expect(legacyWeekdayToIso(7), isNull);
    });
    for (var legacy = 0; legacy <= 6; legacy++) {
      test('single day $legacy lands on the right ISO weekday', () {
        final r = map([
          habit(1, frequency: 'weekly', days: [legacy])
        ]);
        final iso = legacy == 0 ? 7 : legacy;
        expect(days(r), '$iso');
        // The schema string means the same weekday for the domain.
        final schedule = HabitSchedule.onWeekdays(
            {for (final c in days(r).split('')) int.parse(c)});
        // 2026-11-02 is a Monday (ISO 1), 2026-11-08 a Sunday (ISO 7).
        final date =
            LocalDate(2026, 11, 1).addDays(iso); // iso-th day after Sun
        expect(date.weekday, iso);
        expect(schedule.isScheduledOn(date), isTrue);
      });
    }
    test('Mon/Wed/Fri is 135; Sat/Sun is 67; sorted and unique', () {
      expect(
          days(map([
            habit(1, frequency: 'weekly', days: [5, 1, 3, 3])
          ])),
          '135');
      expect(
          days(map([
            habit(1, frequency: 'weekly', days: [6, 0])
          ])),
          '67');
    });
    test('all seven days is 1234567', () {
      expect(
          days(map([
            habit(1, frequency: 'weekly', days: [0, 1, 2, 3, 4, 5, 6])
          ])),
          '1234567');
    });
    test('out of range values are dropped with a warning', () {
      final r = map([
        habit(1, frequency: 'weekly', days: [1, 9, -2])
      ]);
      expect(days(r), '1');
      expect(
          r.warnings.map((w) => w.code), contains('target_day_out_of_range'));
    });
  });

  group('habit schedule defaults', () {
    test('daily with no targetDays is every day, silently', () {
      final r = map([habit(1)]);
      expect(days(r), '1234567');
      expect(
          r.warnings.where(
              (w) => w.legacyId == uid(1) && w.code != 'streak_history_lost'),
          isEmpty);
    });
    test('weekly with no targetDays is every day and flagged', () {
      final r = map([habit(1, frequency: 'weekly')]);
      expect(days(r), '1234567');
      expect(r.warnings.map((w) => w.code),
          contains('weekly_without_target_days'));
    });
    test('daily with targetDays keeps them and flags', () {
      final r = map([
        habit(1, days: [1, 3])
      ]);
      expect(days(r), '13');
      expect(r.warnings.map((w) => w.code), contains('daily_with_target_days'));
    });
    test('unknown frequency is treated as daily with a warning', () {
      final r = map([habit(1, frequency: 'monthly')]);
      expect(days(r), '1234567');
      expect(r.warnings.map((w) => w.code), contains('unknown_frequency'));
    });
  });

  group('habit fields', () {
    test('startDate: earliest completion, else createdAt, else fallback', () {
      final r = map(
        [habit(1), habit(2), habit(3, createdAt: null)],
        [
          done(10, 1, '2026-05-02'),
          done(11, 1, '2026-04-20'),
          done(12, 9, '2020-01-01'), // belongs to nobody
        ],
      );
      expect(r.habits[0].values['startDate'], LocalDate.parse('2026-04-20'));
      expect(r.habits[1].values['startDate'], LocalDate.parse('2026-03-10'));
      expect(r.habits, hasLength(2)); // habit 3: nothing to derive from
      expect(r.counters['habits']!.skippedInvalid, 1);
      expect(r.warnings.map((w) => w.code), contains('no_start_date'));

      final withFallback = map(
        [habit(3, createdAt: null)],
        const [],
        const [],
        HabitsMappingOptions(fallbackStartDate: LocalDate(2026, 11, 1)),
      );
      expect(withFallback.habits.single.values['startDate'],
          LocalDate.parse('2026-11-01'));
    });
    test('archived, colour, icon, shields, stored streak', () {
      final r = map([habit(1, archived: true), habit(2)]);
      expect(r.habits[0].values['archived'], isTrue);
      expect(r.habits[1].values['archived'], isFalse);
      expect(r.habits[0].values['colour'], '#fff');
      expect(r.habits[0].values['shieldsAvailable'], 0);
      expect(r.legacyStreaks[uid(1)], (streak: 4, longestStreak: 9));
      expect(r.warnings.map((w) => w.code), contains('shields_defaulted'));
      // Stored streak never becomes a column.
      expect(r.habits[0].values.keys, isNot(contains('streak')));
    });
    test('missing name skipped; duplicate id collapsed', () {
      final nameless =
          LegacyHabit.fromJson({'id': uid(5), 'frequency': 'daily'});
      final r = map([nameless, habit(1), habit(1)]);
      expect(r.habits, hasLength(1));
      expect(r.counters['habits']!.skippedInvalid, 1);
      expect(r.counters['habits']!.collapsedDuplicates, 1);
      expect(r.counters['habits']!.balanced, isTrue);
    });
  });

  group('completions and skips', () {
    test('natural-key ids over the mapped habit id', () {
      final r = map([habit(1)], [done(10, 1, '2026-04-01')]);
      expect(r.completions.single.id,
          habitCompletionId(uid(1), LocalDate(2026, 4, 1)).toString());
      expect(r.completions.single.dependsOn, [RowRef('habits', uid(1))]);
      expect(r.completions.single.values['recordedAt'],
          DateTime.utc(2026, 4, 1, 7).millisecondsSinceEpoch);
    });
    test('duplicate (habit, date) collapse deterministically', () {
      final a = done(10, 1, '2026-04-03', at: '2026-04-03T21:00:00.000Z');
      final b = done(11, 1, '2026-04-03', at: '2026-04-03T07:00:00.000Z');
      for (final order in [
        [a, b],
        [b, a],
      ]) {
        final r = map([habit(1)], order);
        expect(r.completions, hasLength(1));
        expect(r.completions.single.legacyId, uid(11)); // earliest wins
        expect(r.counters['habitCompletions']!.collapsedDuplicates, 1);
        expect(r.counters['habitCompletions']!.balanced, isTrue);
        expect(r.collapsed, {
          'habitCompletions/${uid(10)}': 'habitCompletions/${uid(11)}',
        });
      }
    });
    test('orphan habit, bad date, missing completedAt', () {
      final r = map([
        habit(1)
      ], [
        done(10, 99, '2026-04-01'),
        done(11, 1, 'yesterday'),
        done(12, 1, '2026-04-02', at: null),
      ]);
      expect(r.counters['habitCompletions']!.skippedOrphans, 1);
      expect(r.counters['habitCompletions']!.skippedInvalid, 1);
      expect(r.completions.single.values['recordedAt'],
          LocalDate(2026, 4, 2).epochDay * Duration.millisecondsPerDay);
      expect(
          r.warnings.map((w) => w.code),
          containsAll(
              ['orphan_habit', 'invalid_date', 'missing_completed_at']));
    });
    test('skips map with reason and collapse by (habit, date)', () {
      LegacyHabitSkipLog skip(int n, String date, String? reason) =>
          LegacyHabitSkipLog.fromJson({
            'id': uid(n),
            'habitId': uid(1),
            'date': date,
            if (reason != null) 'reason': reason,
            'createdAt': '2026-04-01T08:00:00.000Z',
          });
      final r = map([
        habit(1)
      ], const [], [
        skip(30, '2026-04-07', 'travel'),
        skip(31, '2026-04-07', 'dup'),
        skip(32, '2026-04-08', ''),
      ]);
      expect(r.skips, hasLength(2));
      expect(
          r.skips[0].id, habitSkipId(uid(1), LocalDate(2026, 4, 7)).toString());
      expect(r.skips[0].values['reason'], 'travel');
      expect(r.skips[1].values['reason'], isNull);
      expect(r.counters['habitSkipLogs']!.collapsedDuplicates, 1);
    });
  });

  group('streak history', () {
    test('warns when stored longestStreak exceeds the derivable run', () {
      // habit() stores longestStreak 9; two consecutive days are derivable.
      final r = map(
          [habit(1)], [done(10, 1, '2026-04-01'), done(11, 1, '2026-04-02')]);
      final w = r.warnings.where((w) => w.code == 'streak_history_lost');
      expect(w.single.legacyId, uid(1));
      expect(w.single.message, isNot(contains('9')));
    });
    test('no warning when completions cover the stored longest run', () {
      final dates = [for (var d = 1; d <= 9; d++) '2026-04-0$d'];
      final r = map(
          [habit(1)], [for (var i = 0; i < 9; i++) done(10 + i, 1, dates[i])]);
      expect(r.warnings.map((w) => w.code),
          isNot(contains('streak_history_lost')));
    });
  });

  group('rich fixture and golden', () {
    Future<LegacyDataset> rich() async =>
        LegacyDataset.parse(LegacySource.fromBytes(await fixtureBytes('rich')));

    test('counts balance and plan is deterministic', () async {
      final data = await rich();
      final a = mapHabitsDataset(data);
      final b = mapHabitsDataset(data);
      expect(jsonEncode(a.toJson()), jsonEncode(b.toJson()));
      for (final c in a.counters.values) {
        expect(c.balanced, isTrue);
      }
      expect(a.habits, hasLength(4));
      expect(a.completions, hasLength(4)); // 6 read: 1 duplicate, 1 orphan
      expect(days(a, 1), '135');
      expect(days(a, 2), '1234567'); // weekly, no days
      expect(days(a, 3), '67'); // [0, 6]
    });

    test('golden JSON (regenerate with UPDATE_GOLDENS=1)', () async {
      final data = await rich();
      final plan = {
        'habits': mapHabitsDataset(data).toJson(),
        'finance': mapFinanceDataset(data).toJson(),
      };
      final text = '${const JsonEncoder.withIndent('  ').convert(plan)}\n';
      final root = File.fromUri((await Isolate.resolvePackageUri(
              Uri.parse('package:tf_import/tf_import.dart')))!)
          .parent
          .parent;
      final file = File('${root.path}/test/golden/mapping_habits_finance.json');
      if (Platform.environment['UPDATE_GOLDENS'] == '1') {
        await file.parent.create(recursive: true);
        await file.writeAsString(text);
      }
      expect(file.existsSync(), isTrue,
          reason: 'run once with UPDATE_GOLDENS=1 to create it');
      expect(await file.readAsString(), text);
    });
  });
}
