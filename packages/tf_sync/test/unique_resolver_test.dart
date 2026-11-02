import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/testing.dart';

import 'support/builders.dart';

InMemoryReplicaStore newStore() => InMemoryReplicaStore(
      schema: buildSimSchema(),
      clock: HlcClock(deviceId: devA, wallClock: () => 1),
    );

RowState tag(String id, String name, String at, {String dev = devA}) => row(
      table: 'tags',
      id: id,
      values: {'name': name},
      at: at,
      lastDeviceId: dev,
    );

RowState member(String task, String tagId, String at) => row(
      table: 'task_tags',
      id: membershipId(task, tagId),
      values: {'task_id': task, 'tag_id': tagId},
      at: at,
    );

RowState task(String id, String at) => row(
      table: 'tasks',
      id: id,
      values: {
        'title': 't',
        'notes': 'n',
        'due': null,
        'status': 'open',
        'project_id': null,
      },
      at: at,
    );

UniqueResolver tagResolver() => simResolvers().single;

void main() {
  group('KeyedWinnerResolver', () {
    test('no collision, nothing to do', () async {
      final s = newStore();
      await s.applyBatch([tag('g1', 'work', hlc(1))], nowMs: 5);
      expect(await tagResolver().resolve((await s.read('tags', 'g1'))!, s),
          isEmpty);
    });

    test('lowest id wins and the loser is tombstoned', () async {
      final s = newStore();
      await s.applyBatch([
        tag('g2', 'work', hlc(1)),
        tag('g1', 'work', hlc(2, dev: devB), dev: devB),
        tag('g3', 'home', hlc(3)),
      ], nowMs: 5);
      final out = await tagResolver().resolve((await s.read('tags', 'g2'))!, s);
      expect(out.map((r) => '${r.id}:${r.isDeleted}'), ['g2:true']);
    });

    test('the answer is the same whichever row triggers it', () async {
      final s = newStore();
      await s.applyBatch([
        tag('g2', 'work', hlc(1)),
        tag('g1', 'work', hlc(2)),
        tag('g3', 'work', hlc(3)),
      ], nowMs: 5);
      final r = tagResolver();
      final a = await r.resolve((await s.read('tags', 'g1'))!, s);
      final b = await r.resolve((await s.read('tags', 'g3'))!, s);
      expect(a, b);
      expect(a.map((x) => x.id).toSet(), {'g2', 'g3'});
    });

    test('two stores that see the rows in different orders derive equal writes',
        () async {
      final rows = [
        tag('g2', 'work', hlc(1)),
        tag('g1', 'work', hlc(2, dev: devB), dev: devB),
      ];
      final s1 = newStore();
      final s2 = newStore();
      await s1.applyBatch(rows, nowMs: 5);
      await s2.applyBatch(rows.reversed.toList(), nowMs: 5);
      final a = await tagResolver().resolve((await s1.read('tags', 'g1'))!, s1);
      final b = await tagResolver().resolve((await s2.read('tags', 'g2'))!, s2);
      expect(a, b);
    });

    test('a tombstoned row never triggers anything', () async {
      final s = newStore();
      final g = tag('g1', 'work', hlc(1));
      await s.applyBatch([g, tag('g2', 'work', hlc(1))], nowMs: 5);
      expect(await tagResolver().resolve(deleted(g, hlc(2)), s), isEmpty);
    });

    test('memberships of the loser move to the winner with the old clock',
        () async {
      final s = newStore();
      await s.applyBatch([
        task('t1', hlc(1)),
        tag('g1', 'work', hlc(1)),
        tag('g2', 'work', hlc(1)),
        member('t1', 'g2', hlc(4)),
      ], nowMs: 5);
      final out = await tagResolver().resolve((await s.read('tags', 'g1'))!, s);
      final moved = out.firstWhere((r) => r.table == 'task_tags');
      expect(moved.id, membershipId('t1', 'g1'));
      expect(moved.fields['tag_id']!.value, 'g1');
      expect(moved.deletedAt.hlc, hlc(4));
      expect(moved.isDeleted, isFalse);
      expect(out.where((r) => r.table == 'tags').single.id, 'g2');
    });

    test('rescue moves dependants before a remote tombstone kills them',
        () async {
      final s = newStore();
      await s.applyBatch([
        task('t1', hlc(1)),
        tag('g1', 'work', hlc(1)),
        tag('g2', 'work', hlc(1)),
        member('t1', 'g2', hlc(4)),
      ], nowMs: 5);
      final tomb = deleted(tag('g2', 'work', hlc(1)), hlc(6));
      final out = await tagResolver().rescue(tomb, s);
      expect(out.single.id, membershipId('t1', 'g1'));
      // Without a survivor there is nothing to move to.
      final s2 = newStore();
      await s2.applyBatch([
        task('t1', hlc(1)),
        tag('g2', 'work', hlc(1)),
        member('t1', 'g2', hlc(4)),
      ], nowMs: 5);
      expect(await tagResolver().rescue(tomb, s2), isEmpty);
    });

    test('adopt follows a merged-away tag to the survivor', () async {
      final s = newStore();
      final g2 = tag('g2', 'work', hlc(1));
      await s.applyBatch([
        task('t1', hlc(1)),
        tag('g1', 'work', hlc(1)),
        g2,
        deleted(g2, hlc(5)),
      ], nowMs: 5);
      final late = member('t1', 'g2', hlc(7));
      final out = await tagResolver().adopt(late, s);
      expect(out.single.id, membershipId('t1', 'g1'));
      // Rows for live tags, and removals, are left alone.
      expect(await tagResolver().adopt(member('t1', 'g1', hlc(7)), s), isEmpty);
      expect(await tagResolver().adopt(deleted(late, hlc(8)), s), isEmpty);
      expect(await tagResolver().adopt(task('t9', hlc(1)), s), isEmpty);
    });

    test('lowestHlcThenId orders recurrence-rule style collisions', () async {
      final r = KeyedWinnerResolver(
        table: 'areas',
        keyColumns: const ['name'],
        order: lowestHlcThenId,
      );
      final s = newStore();
      await s.applyBatch([
        row(table: 'areas', id: 'a1', values: {'name': 'k'}, at: hlc(9)),
        row(table: 'areas', id: 'a2', values: {'name': 'k'}, at: hlc(3)),
        row(table: 'areas', id: 'a3', values: {'name': 'k'}, at: hlc(3)),
      ], nowMs: 5);
      final out = await r.resolve((await s.read('areas', 'a1'))!, s);
      // a2 and a3 share the oldest clock, so the lower id (a2) wins.
      expect(out.map((x) => x.id).toSet(), {'a1', 'a3'});
    });

    test('composite keys compare every column', () async {
      final r = KeyedWinnerResolver(
        table: 'projects',
        keyColumns: const ['name', 'area_id'],
      );
      final s = newStore();
      RowState p(String id, String name) => row(
            table: 'projects',
            id: id,
            values: {'name': name, 'description': 'd', 'area_id': null},
            at: hlc(1),
          );
      await s.applyBatch([p('p1', 'x'), p('p2', 'y')], nowMs: 5);
      // area_id is null in both: a null key part means "no key", no collision.
      expect(await r.resolve((await s.read('projects', 'p1'))!, s), isEmpty);
    });

    test('an empty key list is refused', () {
      expect(
        () => KeyedWinnerResolver(table: 't', keyColumns: const []),
        throwsArgumentError,
      );
    });
  });
}
