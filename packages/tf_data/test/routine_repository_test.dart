/// Tests for the routine repository (P4-T06): one log per item and day however
/// often it is written, counters that clamp at zero, and an item delete that
/// takes its logs with it and can be undone.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late RoutineRepository routine;

  final d1 = LocalDate(2026, 11, 2);
  final d2 = LocalDate(2026, 11, 3);

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    routine = RoutineRepository(
      db,
      fixture.sync,
      TombstoneService(db, fixture.sync),
    );
  });

  tearDown(() => db.close());

  Future<int> count(String table, {bool live = false}) async => (await db
          .customSelect('SELECT COUNT(*) AS n FROM $table'
              '${live ? ' WHERE deleted_at IS NULL' : ''}')
          .getSingle())
      .read<int>('n');

  Future<RoutineItemRow> water() =>
      routine.createItem(name: 'Water', kind: 'counter', target: 8);
  Future<RoutineItemRow> stretch() => routine.createItem(name: 'Stretch');

  group('items', () {
    test('create stamps and queues; a check item always has target 1',
        () async {
      final i = await routine.createItem(
          name: 'Stretch', kind: 'check', target: 5, icon: 'yoga');
      expect(i.target, 1);
      expect(i.kind, 'check');
      expect(i.position, 0);
      expect(i.lastDeviceId, fixture.device.toString());
      expect(await count('sync_outbox'), 1);
      expect((await water()).position, 1);
    });

    test('validation', () {
      expect(() => routine.createItem(name: ' '), throwsArgumentError);
      expect(() => routine.createItem(name: 'x', kind: 'timer'),
          throwsArgumentError);
      expect(() => routine.createItem(name: 'x', kind: 'counter', target: 0),
          throwsArgumentError);
    });

    test('update: no-op is not stamped; becoming a check resets the target',
        () async {
      final w = await water();
      final same = await routine.updateItem(w.id, name: const Value('Water'));
      expect(same.hlc, w.hlc);
      final more = await routine.updateItem(w.id, target: const Value(10));
      expect(more.target, 10);
      final check = await routine.updateItem(w.id, kind: const Value('check'));
      expect(check.target, 1);
      await expectLater(
          routine.updateItem('nope', name: const Value('x')), throwsStateError);
    });

    test('archived items leave the day but keep their logs; reorder works',
        () async {
      final a = await stretch();
      final w = await water();
      await routine.setValue(a.id, d1, 1);
      await routine.archiveItem(a.id);
      expect([for (final e in (await routine.day(d1)).entries) e.item.name],
          ['Water']);
      expect(await routine.logsBetween(d1, d1), hasLength(1));
      await routine.unarchiveItem(a.id);
      await routine.reorder([w.id, a.id]);
      expect([for (final i in await routine.listItems()) i.name],
          ['Water', 'Stretch']);
      expect(() => routine.reorder([a.id, a.id]), throwsArgumentError);
    });
  });

  group('logs', () {
    test('setting a value twice for one item and day is one row', () async {
      final w = await water();
      final first = await routine.setValue(w.id, d1, 3);
      final same = await routine.setValue(w.id, d1, 3);
      expect(same.hlc, first.hlc, reason: 'unchanged value: no write');
      final edited = await routine.setValue(w.id, d1, 5);
      expect(edited.id, first.id);
      expect(edited.value, 5);
      expect(edited.hlc.compareTo(first.hlc), greaterThan(0));
      expect(await count('routine_logs'), 1);
      expect(first.id, routineLogId(w.id, d1));
    });

    test('decrement below zero clamps at zero', () async {
      final w = await water();
      expect((await routine.decrement(w.id, d1)).value, 0);
      await routine.setValue(w.id, d1, 2);
      expect((await routine.decrement(w.id, d1, by: 5)).value, 0);
      expect((await routine.increment(w.id, d1, by: 3)).value, 3);
      expect(await count('routine_logs'), 1);
    });

    test('a check item stores 0 or 1', () async {
      final s = await stretch();
      expect((await routine.setValue(s.id, d1, 7)).value, 1);
      expect((await routine.setValue(s.id, d1, 0)).value, 0);
      expect(() => routine.setValue(s.id, d1, -1), throwsArgumentError);
    });

    test('clear tombstones the row and setting again revives the same one',
        () async {
      final w = await water();
      final a = await routine.setValue(w.id, d1, 4);
      expect(await routine.clear(w.id, d1), isTrue);
      expect(await routine.clear(w.id, d1), isFalse);
      expect(await routine.valueOn(w.id, d1), 0);
      expect(await routine.logsBetween(d1, d1), isEmpty);
      final b = await routine.setValue(w.id, d1, 4);
      expect(b.id, a.id);
      expect(b.deletedAt, isNull);
      expect(await count('routine_logs'), 1);
      expect(await count('routine_logs', live: true), 1);
    });

    test('an unknown or deleted item cannot be logged', () async {
      final w = await water();
      await routine.deleteItem(w.id);
      await expectLater(routine.setValue(w.id, d1, 1), throwsStateError);
      await expectLater(routine.increment('nope', d1), throwsStateError);
    });

    test('range reads are inclusive and ordered, per item or all', () async {
      final w = await water();
      final s = await stretch();
      await routine.setValue(w.id, d2, 1);
      await routine.setValue(w.id, d1, 2);
      await routine.setValue(s.id, d1, 1);
      final all = await routine.logsBetween(d1, d2);
      expect(all, hasLength(3));
      expect(all.first.date, d1);
      expect(await routine.logsBetween(d1, d2, itemId: w.id), hasLength(2));
      expect(await routine.logsBetween(d2, d2), hasLength(1));
    });

    test('every write was captured for sync', () async {
      final w = await water();
      final l = await routine.setValue(w.id, d1, 1);
      final queued = await db
          .customSelect("SELECT row_id FROM sync_outbox WHERE entity_table = "
              "'routine_logs'")
          .get();
      expect([for (final r in queued) r.read<String>('row_id')], [l.id]);
    });
  });

  group('the day', () {
    test(
        'completion maths: done at the target, over-target flagged, an '
        'empty day is 0 not 100', () async {
      expect((await routine.day(d1)).completion, 0);
      final w = await water();
      final s = await stretch();
      var day = await routine.day(d1);
      expect(day.completion, 0);
      await routine.setValue(w.id, d1, 8);
      await routine.setValue(s.id, d1, 1);
      day = await routine.day(d1);
      expect(day.completeCount, 2);
      expect(day.completion, 1);
      await routine.setValue(w.id, d1, 10);
      day = await routine.day(d1);
      final entry = day.entries.firstWhere((e) => e.item.id == w.id);
      expect(entry.overTarget, isTrue);
      expect(entry.complete, isTrue);
      expect(entry.fraction, 1);
      await routine.setValue(w.id, d1, 4);
      expect((await routine.day(d1)).entries.first.fraction, 0.5);
      expect((await routine.day(d1)).completion, 0.5);
    });
  });

  group('delete and restore', () {
    test('deleting an item tombstones its logs; restore brings them back',
        () async {
      final w = await water();
      final a = await routine.setValue(w.id, d1, 3);
      final b = await routine.setValue(w.id, d2, 4);
      await routine.clear(w.id, d2);
      final counts = await routine.deleteItem(w.id);
      expect(counts.byTable, {'routine_items': 1, 'routine_logs': 1});
      expect(await routine.findItem(w.id), isNull);
      expect(await routine.logsBetween(d1, d2), isEmpty);
      await routine.restoreItem(w.id, expectedHlc: counts.deleteHlc!);
      expect(await routine.valueOn(w.id, d1), 3);
      expect(await fixture.isLive('routine_logs', a.id), isTrue);
      expect(await fixture.isLive('routine_logs', b.id), isFalse,
          reason: 'a log cleared earlier stays cleared');
    });

    test(
        'an injected failure leaves nothing tombstoned; restore is refused '
        'when the item changed', () async {
      final w = await water();
      final l = await routine.setValue(w.id, d1, 3);
      await db.customStatement(
        'CREATE TRIGGER fail_items BEFORE UPDATE ON routine_items '
        "BEGIN SELECT RAISE(ABORT, 'injected failure'); END",
      );
      await expectLater(routine.deleteItem(w.id), throwsA(anything));
      await db.customStatement('DROP TRIGGER fail_items');
      expect(await fixture.isLive('routine_logs', l.id), isTrue);
      expect(await fixture.isLive('routine_items', w.id), isTrue);

      await routine.deleteItem(w.id);
      await expectLater(
        routine.restoreItem(w.id, expectedHlc: 'stale'),
        throwsA(isA<RestoreRefused>()),
      );
    });
  });
}
