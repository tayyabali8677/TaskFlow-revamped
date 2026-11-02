/// Tests for the wellness repositories (P4-T08): one row per date however many
/// times it is logged, editing instead of adding, sleep that crosses midnight,
/// and a removed day that comes back as the same row.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late MoodRepository mood;
  late SleepRepository sleep;
  late GratitudeRepository gratitude;
  late WellnessDayRepository days;

  final d1 = LocalDate(2026, 11, 2);
  final d2 = LocalDate(2026, 11, 3);
  final d3 = LocalDate(2026, 11, 4);

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    final t = TombstoneService(db, fixture.sync);
    mood = MoodRepository(db, fixture.sync, t);
    sleep = SleepRepository(db, fixture.sync, t);
    gratitude = GratitudeRepository(db, fixture.sync, t);
    days = WellnessDayRepository(db, fixture.sync, t);
  });

  tearDown(() => db.close());

  Future<int> count(String table, {bool live = false}) async => (await db
          .customSelect('SELECT COUNT(*) AS n FROM $table'
              '${live ? ' WHERE deleted_at IS NULL' : ''}')
          .getSingle())
      .read<int>('n');

  group('sleep duration', () {
    test('a night that crosses midnight, same-day sleep and equal times', () {
      expect(sleepDurationMinutes('23:30', '07:00'), 450);
      expect(sleepDurationMinutes('00:30', '08:00'), 450);
      expect(sleepDurationMinutes('22:00', '22:00'), 1440,
          reason: 'at or before the bedtime means the next day');
      expect(sleepDurationMinutes('23:59', '00:00'), 1);
      expect(sleepDurationMinutes('13:00', '14:30'), 90);
    });

    test('rejects anything but HH:mm', () {
      for (final bad in ['7:00', '24:00', '07:60', 'noon', '']) {
        expect(() => sleepDurationMinutes(bad, '07:00'), throwsArgumentError);
        expect(() => sleepDurationMinutes('23:00', bad), throwsArgumentError);
      }
    });
  });

  group('mood', () {
    test(
        'one mood per day: logging again edits, an identical log writes '
        'nothing', () async {
      final a = await mood.log(d1, 3, note: 'ok');
      final same = await mood.log(d1, 3, note: 'ok');
      expect(same.hlc, a.hlc);
      final b = await mood.log(d1, 5, note: 'great');
      expect(b.id, a.id);
      expect(b.level, 5);
      expect(b.note, 'great');
      expect(b.hlc.compareTo(a.hlc), greaterThan(0));
      expect(await count('mood_logs'), 1);
      expect(a.id, moodLogRowId(d1));
      expect(a.id, moodLogId(d1).toString());
    });

    test('level range, ranges and the removed day', () async {
      expect(() => mood.log(d1, 0), throwsArgumentError);
      expect(() => mood.log(d1, 6), throwsArgumentError);
      await mood.log(d3, 4);
      await mood.log(d1, 2);
      await mood.log(d2, 3);
      expect([for (final m in await mood.between(d1, d2)) m.level], [2, 3]);
      expect(await mood.clear(d2), isTrue);
      expect(await mood.clear(d2), isFalse);
      expect(await mood.onDate(d2), isNull);
      final back = await mood.log(d2, 1);
      expect(back.id, moodLogRowId(d2));
      expect(await count('mood_logs'), 3);
      expect(await count('mood_logs', live: true), 3);
    });

    test('the write was captured for sync', () async {
      final m = await mood.log(d1, 3);
      final q = await db
          .customSelect("SELECT row_id FROM sync_outbox WHERE entity_table = "
              "'mood_logs'")
          .get();
      expect([for (final r in q) r.read<String>('row_id')], [m.id]);
      expect(m.lastDeviceId, fixture.device.toString());
    });
  });

  group('sleep', () {
    test('one night per date, cross-midnight stored as local text', () async {
      final a = await sleep.log(d1, bedtime: '23:30', wakeTime: '07:00');
      expect(a.bedtime, '23:30');
      expect(sleepDurationMinutes(a.bedtime, a.wakeTime), 450);
      final same = await sleep.log(d1, bedtime: '23:30', wakeTime: '07:00');
      expect(same.hlc, a.hlc);
      final b = await sleep.log(d1,
          bedtime: '00:15', wakeTime: '07:30', quality: 4, notes: 'woke once');
      expect(b.id, a.id);
      expect(b.quality, 4);
      expect(await count('sleep_logs'), 1);
      expect(a.id, sleepLogRowId(d1));
    });

    test('validation, range and clear', () async {
      expect(() => sleep.log(d1, bedtime: '7:00', wakeTime: '08:00'),
          throwsArgumentError);
      expect(
          () => sleep.log(d1, bedtime: '23:00', wakeTime: '07:00', quality: 6),
          throwsArgumentError);
      await sleep.log(d1, bedtime: '23:00', wakeTime: '07:00');
      await sleep.log(d2, bedtime: '22:00', wakeTime: '06:00');
      expect(await sleep.between(d1, d2), hasLength(2));
      expect(await sleep.clear(d1), isTrue);
      expect(await sleep.between(d1, d2), hasLength(1));
      final back = await sleep.log(d1, bedtime: '23:30', wakeTime: '07:00');
      expect(back.id, sleepLogRowId(d1));
      expect(await count('sleep_logs'), 2);
    });
  });

  group('gratitude', () {
    test('a line per slot and day; writing again edits; blank removes',
        () async {
      final a = await gratitude.setEntry(d1, 0, '  coffee  ');
      expect(a!.body, 'coffee');
      expect(a.id, gratitudeEntryId(d1, 0));
      await gratitude.setEntry(d1, 1, 'sun');
      final edited = await gratitude.setEntry(d1, 0, 'tea');
      expect(edited!.id, a.id);
      expect(edited.body, 'tea');
      final same = await gratitude.setEntry(d1, 0, 'tea');
      expect(same!.hlc, edited.hlc);
      expect([for (final g in await gratitude.forDate(d1)) g.body],
          ['tea', 'sun']);
      expect(await gratitude.setEntry(d1, 1, '   '), isNull);
      expect(await gratitude.forDate(d1), hasLength(1));
      expect(await gratitude.setEntry(d1, 5, ''), isNull,
          reason: 'blanking a slot that was never written writes nothing');
      expect(await count('gratitude_entries'), 2);
      final back = await gratitude.setEntry(d1, 1, 'rain');
      expect(back!.id, gratitudeEntryId(d1, 1));
      expect(await count('gratitude_entries'), 2);
      expect(() => gratitude.setEntry(d1, -1, 'x'), throwsArgumentError);
    });

    test('search is case-insensitive, newest day first', () async {
      await gratitude.setEntry(d1, 0, 'Morning Coffee');
      await gratitude.setEntry(d2, 0, 'cold brew COFFEE');
      await gratitude.setEntry(d3, 0, 'a walk');
      expect(
          [for (final g in await gratitude.search('coffee')) g.date], [d2, d1]);
      expect(await gratitude.search('  '), isEmpty);
      expect(await gratitude.between(d2, d3), hasLength(2));
    });
  });

  group('water and steps', () {
    test('one row per day; the two counters are separate fields', () async {
      final a = await days.setWater(d1, 3);
      final steps = await days.setSteps(d1, 4200);
      expect(steps.id, a.id);
      expect(steps.waterCount, 3);
      expect(steps.steps, 4200);
      expect(await count('wellness_days'), 1);
      expect(a.id, wellnessDayId(d1));
      final same = await days.setWater(d1, 3);
      expect(same.hlc, steps.hlc);
    });

    test('addWater clamps at zero and never goes negative', () async {
      expect((await days.addWater(d1)).waterCount, 1);
      expect((await days.addWater(d1, by: 4)).waterCount, 5);
      expect((await days.addWater(d1, by: -9)).waterCount, 0);
      expect(() => days.setSteps(d1, -1), throwsArgumentError);
      expect(await count('wellness_days'), 1);
    });

    test('a removed day comes back from zero as the same row', () async {
      final a = await days.setWater(d1, 6);
      await days.setSteps(d1, 100);
      expect(await days.clear(d1), isTrue);
      expect(await days.onDate(d1), isNull);
      final back = await days.setWater(d1, 2);
      expect(back.id, a.id);
      expect(back.waterCount, 2);
      expect(back.steps, 0, reason: 'not what it held before the removal');
      expect(await count('wellness_days'), 1);
      expect(await days.between(d1, d1), hasLength(1));
    });
  });
}
