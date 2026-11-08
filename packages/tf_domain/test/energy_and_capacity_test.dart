import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

EnergyZone z(int s, int e, EnergyLevel l, [String? id]) =>
    EnergyZone(startMinute: s, endMinute: e, level: l, id: id);

ScheduleEntry b(String id, int start, int duration) =>
    ScheduleEntry(id: id, startMinute: start, durationMinutes: duration);

void main() {
  group('EnergyProfile defaults', () {
    test('match the old app: morning peak, afternoon low, evening good', () {
      expect(EnergyProfile.defaults.length, 3);
      expect(
        EnergyProfile.levelAt(EnergyProfile.defaults, 8 * 60),
        EnergyLevel.peak,
      );
      expect(
        EnergyProfile.levelAt(EnergyProfile.defaults, 14 * 60),
        EnergyLevel.low,
      );
      expect(
        EnergyProfile.levelAt(EnergyProfile.defaults, 19 * 60),
        EnergyLevel.good,
      );
    });

    test('the defaults are already clean', () {
      expect(EnergyProfile.hasOverlap(EnergyProfile.defaults), isFalse);
      expect(
        EnergyProfile.normalise(EnergyProfile.defaults),
        EnergyProfile.defaults,
      );
    });

    test('boundaries are half-open; a gap counts as low', () {
      expect(
        EnergyProfile.levelAt(EnergyProfile.defaults, 359),
        EnergyLevel.low,
      );
      expect(
        EnergyProfile.levelAt(EnergyProfile.defaults, 360),
        EnergyLevel.peak,
      );
      expect(
        EnergyProfile.levelAt(EnergyProfile.defaults, 719),
        EnergyLevel.peak,
      );
      expect(
        EnergyProfile.levelAt(EnergyProfile.defaults, 720),
        EnergyLevel.low,
      );
      expect(EnergyProfile.zoneAt(EnergyProfile.defaults, 1320), isNull);
    });
  });

  group('overlap detection', () {
    test('finds overlapping pairs, earliest first', () {
      final zones = [
        z(600, 720, EnergyLevel.good),
        z(360, 660, EnergyLevel.peak),
      ];
      final pairs = EnergyProfile.findOverlaps(zones);
      expect(pairs.length, 1);
      expect(pairs.single.$1.startMinute, 360);
      expect(pairs.single.$2.startMinute, 600);
    });

    test('touching zones do not overlap', () {
      expect(
        EnergyProfile.hasOverlap([
          z(0, 60, EnergyLevel.low),
          z(60, 120, EnergyLevel.peak),
        ]),
        isFalse,
      );
    });

    test('a zone swallowing two others overlaps both', () {
      final pairs = EnergyProfile.findOverlaps([
        z(0, 600, EnergyLevel.low),
        z(60, 120, EnergyLevel.peak),
        z(200, 300, EnergyLevel.good),
      ]);
      expect(pairs.length, 2);
    });

    test('invalid zones are ignored', () {
      expect(
        EnergyProfile.hasOverlap([
          z(100, 100, EnergyLevel.low),
          z(50, 150, EnergyLevel.low),
        ]),
        isFalse,
      );
    });
  });

  group('normalise', () {
    test('sorts', () {
      final out = EnergyProfile.normalise([
        z(600, 700, EnergyLevel.good),
        z(0, 100, EnergyLevel.low),
      ]);
      expect(out.map((e) => e.startMinute), [0, 600]);
    });

    test('clamps to the day and drops empties', () {
      final out = EnergyProfile.normalise([
        z(-50, 60, EnergyLevel.low),
        z(1400, 2000, EnergyLevel.good),
        z(500, 500, EnergyLevel.peak),
        z(700, 600, EnergyLevel.peak),
        z(1500, 1600, EnergyLevel.peak),
      ]);
      expect(out, [z(0, 60, EnergyLevel.low), z(1400, 1440, EnergyLevel.good)]);
    });

    test('the earlier zone wins an overlap; the later is trimmed', () {
      final out = EnergyProfile.normalise([
        z(360, 660, EnergyLevel.peak, 'a'),
        z(600, 900, EnergyLevel.good, 'b'),
      ]);
      expect(out, [
        z(360, 660, EnergyLevel.peak, 'a'),
        z(660, 900, EnergyLevel.good, 'b'),
      ]);
    });

    test('a zone wholly inside another disappears', () {
      final out = EnergyProfile.normalise([
        z(0, 600, EnergyLevel.peak),
        z(100, 200, EnergyLevel.low),
      ]);
      expect(out, [z(0, 600, EnergyLevel.peak)]);
    });

    test('merges touching zones of the same level, keeping the first id', () {
      final out = EnergyProfile.normalise([
        z(0, 100, EnergyLevel.peak, 'a'),
        z(100, 200, EnergyLevel.peak, 'b'),
        z(200, 300, EnergyLevel.low, 'c'),
      ]);
      expect(out, [
        z(0, 200, EnergyLevel.peak, 'a'),
        z(200, 300, EnergyLevel.low, 'c'),
      ]);
    });

    test('property: output is clean, sorted, in range, idempotent', () {
      for (var seed = 1; seed <= 300; seed++) {
        final rng = Random(seed);
        final zones = [
          for (var i = 0; i < rng.nextInt(8); i++)
            z(
              rng.nextInt(1700) - 100,
              rng.nextInt(1700) - 100,
              EnergyLevel.values[rng.nextInt(3)],
            ),
        ];
        final out = EnergyProfile.normalise(zones);
        expect(EnergyProfile.hasOverlap(out), isFalse, reason: 'seed $seed');
        for (var i = 0; i < out.length; i++) {
          expect(out[i].isValid, isTrue);
          if (i > 0) {
            expect(
              out[i].startMinute,
              greaterThanOrEqualTo(out[i - 1].endMinute),
            );
          }
        }
        expect(EnergyProfile.normalise(out), out, reason: 'seed $seed');
      }
    });
  });

  group('place', () {
    test('the new zone wins and splits what it lands inside', () {
      final out = EnergyProfile.place([
        z(0, 600, EnergyLevel.low),
      ], z(100, 200, EnergyLevel.peak));
      expect(out, [
        z(0, 100, EnergyLevel.low),
        z(100, 200, EnergyLevel.peak),
        z(200, 600, EnergyLevel.low),
      ]);
    });

    test('trims neighbours and removes covered zones', () {
      final out = EnergyProfile.place([
        z(0, 100, EnergyLevel.low),
        z(100, 200, EnergyLevel.good),
        z(200, 300, EnergyLevel.low),
      ], z(50, 250, EnergyLevel.peak));
      expect(out, [
        z(0, 50, EnergyLevel.low),
        z(50, 250, EnergyLevel.peak),
        z(250, 300, EnergyLevel.low),
      ]);
    });

    test('an invalid zone changes nothing', () {
      expect(
        EnergyProfile.place(
          EnergyProfile.defaults,
          z(50, 50, EnergyLevel.peak),
        ),
        EnergyProfile.defaults,
      );
    });
  });

  group('minutesByLevel', () {
    test('splits a range across zones and counts gaps as low', () {
      final m = EnergyProfile.minutesByLevel(
        EnergyProfile.defaults,
        5 * 60, // 05:00, a gap before the morning zone
        13 * 60,
      );
      expect(m[EnergyLevel.low], 60 + 60);
      expect(m[EnergyLevel.peak], 6 * 60);
      expect(m[EnergyLevel.good], 0);
    });

    test('always sums to the range length', () {
      for (var seed = 1; seed <= 100; seed++) {
        final rng = Random(seed);
        final s = rng.nextInt(1440);
        final e = s + rng.nextInt(1440 - s + 1);
        final m = EnergyProfile.minutesByLevel(EnergyProfile.defaults, s, e);
        expect(m.values.fold<int>(0, (a, v) => a + v), e - s);
      }
    });

    test('an empty or inverted range is all zero', () {
      final m = EnergyProfile.minutesByLevel(EnergyProfile.defaults, 600, 600);
      expect(m.values.every((v) => v == 0), isTrue);
    });
  });

  group('PlanCapacity', () {
    test('an empty day has everything available', () {
      final c = PlanCapacity.compute(const []);
      expect(c.scheduledMinutes, 0);
      expect(c.availableMinutes, 480);
      expect(c.remainingMinutes, 480);
      expect(c.isOverCommitted, isFalse);
      expect(c.utilisation, 0);
    });

    test('sums timed entries and ignores all-day ones', () {
      final c = PlanCapacity.compute([
        b('a', 9 * 60, 60),
        b('b', 11 * 60, 90),
        ScheduleEntry(id: 'c', durationMinutes: 999),
      ]);
      expect(c.scheduledMinutes, 150);
      expect(c.remainingMinutes, 330);
      expect(c.isOverCommitted, isFalse);
    });

    test('flags over-commitment', () {
      final c = PlanCapacity.compute(
        [b('a', 9 * 60, 300), b('b', 13 * 60, 300)],
        windowStart: 9 * 60,
        windowEnd: 17 * 60,
      );
      // Second block is clipped to the window: 4 h of its 5.
      expect(c.scheduledMinutes, 300 + 240);
      expect(c.isOverCommitted, isTrue);
      expect(c.remainingMinutes, lessThan(0));
    });

    test('exactly full is not over-committed', () {
      final c = PlanCapacity.compute([b('a', 9 * 60, 480)]);
      expect(c.isOverCommitted, isFalse);
      expect(c.utilisation, 1);
    });

    test('only the in-window part of a block counts', () {
      final c = PlanCapacity.compute([b('early', 8 * 60, 120)]);
      expect(c.scheduledMinutes, 60);
    });

    test(
      'overlapping entries both count and are reported as double-booked',
      () {
        final c = PlanCapacity.compute([
          b('a', 9 * 60, 60),
          b('b', 9 * 60 + 30, 60),
          b('c', 15 * 60, 30),
        ]);
        expect(c.scheduledMinutes, 150);
        expect(c.overlapMinutes, 30);
        expect(c.hasDoubleBooking, isTrue);
      },
    );

    test('three-deep overlap is counted once as overlap time', () {
      final c = PlanCapacity.compute([
        b('a', 9 * 60, 60),
        b('b', 9 * 60, 60),
        b('c', 9 * 60, 60),
      ]);
      expect(c.overlapMinutes, 60);
    });

    test('splits scheduled and available minutes by energy level', () {
      // 09:00-17:00 under defaults: 3h peak (9-12), 5h... 12-17 low = 5h.
      final c = PlanCapacity.compute([b('deep', 9 * 60, 240)]);
      expect(c.availableByLevel[EnergyLevel.peak], 180);
      expect(c.availableByLevel[EnergyLevel.low], 300);
      expect(c.scheduledByLevel[EnergyLevel.peak], 180);
      expect(c.scheduledByLevel[EnergyLevel.low], 60);
    });

    test('overCommittedIn reports asking for more peak time than exists', () {
      final c = PlanCapacity.compute(
        [b('a', 9 * 60, 120), b('b', 9 * 60, 120)],
        windowStart: 9 * 60,
        windowEnd: 17 * 60,
        zones: [z(9 * 60, 11 * 60, EnergyLevel.peak)],
      );
      expect(c.availableByLevel[EnergyLevel.peak], 120);
      expect(c.scheduledByLevel[EnergyLevel.peak], 240);
      expect(c.overCommittedIn(EnergyLevel.peak), 120);
      expect(c.overCommittedIn(EnergyLevel.good), 0);
    });

    test('an empty window has nothing available', () {
      final c = PlanCapacity.compute(
        [b('a', 600, 60)],
        windowStart: 600,
        windowEnd: 600,
      );
      expect(c.availableMinutes, 0);
      expect(c.scheduledMinutes, 0);
      expect(c.utilisation, 0);
    });
  });
}
