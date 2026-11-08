import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

/// A fake zone with a gap at 02:00-03:00 and an overlap at 01:00-02:00 on
/// 2026-03-08 / 2026-11-01 style days, expressed on a fixed -8h offset.
class _FakeZone implements ZoneResolver {
  _FakeZone(this.gapDay, this.gapStart, this.gapEnd);
  final LocalDate gapDay;
  final int gapStart;
  final int gapEnd;
  int calls = 0;

  @override
  ResolvedMoment resolve(LocalMoment wall) {
    calls++;
    var local = wall;
    if (wall.date == gapDay &&
        wall.minute >= gapStart &&
        wall.minute < gapEnd) {
      local = LocalMoment(gapDay, gapEnd);
    }
    return (
      local: local,
      utc: DateTime.utc(
        local.date.year,
        local.date.month,
        local.date.day,
      ).add(Duration(minutes: local.minute + 480)),
    );
  }
}

void main() {
  final now = DateTime(2026, 11, 1, 10);

  test('undated on-hold task is Someday only, never Anytime', () {
    final t = TaskSnapshot(
      id: 'h',
      title: 'h',
      status: TaskStatus.onHold,
      createdAt: DateTime(2026),
      projectId: 'p',
    );
    final today = LocalDate(2026, 11, 1);
    expect(SmartView.anytime.rule.matches(t, today: today, now: now), isFalse);
    expect(SmartView.someday.rule.matches(t, today: today, now: now), isTrue);
  });

  test('a UTC now is read on the device clock', () {
    final task = TaskSnapshot(
      id: 't',
      title: 't',
      status: TaskStatus.pending,
      createdAt: DateTime(2026),
      dueDate: LocalDate(2026, 11, 2),
      dueTimeMinute: 600,
    );
    final r = ReminderSpec(id: 'r', taskId: 't', mode: ReminderMode.atDue);
    final local = ReminderPlanner.plan(reminders: [r], tasks: [task], now: now);
    final utcNow = ReminderPlanner.plan(
      reminders: [r],
      tasks: [task],
      now: now.toUtc(),
    );
    expect(utcNow, local);
  });

  group('ZoneResolver', () {
    final gapDay = LocalDate(2026, 3, 8);
    ReminderSpec at() =>
        ReminderSpec(id: 'r', taskId: 't', mode: ReminderMode.atDue);
    TaskSnapshot due(int minute) => TaskSnapshot(
      id: 't',
      title: 't',
      status: TaskStatus.pending,
      createdAt: DateTime(2026),
      dueDate: gapDay,
      dueTimeMinute: minute,
    );

    test('planner uses the resolver and shows the resolved local time', () {
      final zone = _FakeZone(gapDay, 120, 180);
      final out = ReminderPlanner.plan(
        reminders: [at()],
        tasks: [due(150)],
        now: DateTime(2026, 3, 7, 12),
        zone: zone,
      );
      expect(out.single.fireAtLocal.toString(), '2026-03-08 03:00');
      expect(out.single.fireAtUtc, DateTime.utc(2026, 3, 8, 11));
      expect(zone.calls, greaterThan(0));
    });

    test('platform resolver keeps invariants in every zone', () {
      for (final minute in [0, 90, 120, 150, 179, 180, 300]) {
        for (final day in [
          gapDay,
          LocalDate(2026, 11, 1),
          LocalDate(2026, 3, 29),
        ]) {
          final wall = LocalMoment(day, minute);
          final r = platformZone.resolve(wall);
          expect(r.local.epochMinutes >= wall.epochMinutes, isTrue);
          expect(r.local.epochMinutes - wall.epochMinutes, lessThan(180));
          final back = LocalMoment.fromDateTime(r.utc.toLocal());
          expect(back, r.local, reason: '$wall');
        }
      }
    });

    test(
      'Los Angeles: gap goes forward, overlap takes the first occurrence',
      () {
        // Only meaningful where the zone has US DST rules.
        final probe = DateTime(2026, 7, 1).timeZoneOffset;
        if (probe != const Duration(hours: -7)) {
          markTestSkipped('needs TZ=America/Los_Angeles');
          return;
        }
        final gap = platformZone.resolve(LocalMoment(gapDay, 150));
        expect(gap.local.toString(), '2026-03-08 03:00');
        final first = platformZone.resolve(
          LocalMoment(LocalDate(2026, 11, 1), 90),
        );
        // First 01:30 is PDT (UTC-7) = 08:30Z; the second is PST = 09:30Z.
        expect(first.utc, DateTime.utc(2026, 11, 1, 8, 30));
        expect(first.local.toString(), '2026-11-01 01:30');
      },
    );
  });

  test('FNV id matches the reference value', () {
    // FNV-1a 32 of "a|" masked to 31 bits, computed with BigInt.
    var h = BigInt.from(0x811c9dc5);
    final prime = BigInt.from(0x01000193);
    for (final u in 'a|'.codeUnits) {
      h = ((h ^ BigInt.from(u)) * prime) & BigInt.from(0xffffffff);
    }
    expect(
      ReminderPlanner.notificationId('a', null),
      (h & BigInt.from(0x7fffffff)).toInt(),
    );
  });
}
