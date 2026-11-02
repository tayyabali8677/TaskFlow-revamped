import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/testing.dart';

import 'support/builders.dart';

/// The shared store contract, run against the in-memory store.
final class _InMemoryRows implements ContractRows {
  @override
  RowState area(String id, String name, String at, {String dev = devA}) => row(
        table: 'areas',
        id: id,
        values: {'name': name},
        at: at,
        lastDeviceId: dev,
      );

  @override
  RowState project(String id, String at, {String? areaId}) => row(
        table: 'projects',
        id: id,
        values: {'name': 'p', 'description': 'd', 'area_id': areaId},
        at: at,
      );

  @override
  RowState task(String id, String at, {String? projectId}) => row(
        table: 'tasks',
        id: id,
        values: {
          'title': 't',
          'notes': 'n',
          'due': null,
          'status': 'open',
          'project_id': projectId,
        },
        at: at,
      );

  @override
  RowState subtask(String id, String taskId, String at) => row(
        table: 'subtasks',
        id: id,
        values: {'title': 's', 'done': false, 'task_id': taskId},
        at: at,
      );
}

final class _InMemoryHarness implements ReplicaStoreHarness {
  _InMemoryHarness()
      : store = InMemoryReplicaStore(
          schema: buildSimSchema(),
          clock: HlcClock(deviceId: devA, wallClock: () => 1),
        );

  @override
  final InMemoryReplicaStore store;

  @override
  final ContractRows rows = _InMemoryRows();

  @override
  String issueClock() => store.clock.issue().toString();

  @override
  Future<void> writeLocal(List<RowState> rows) async => store.writeLocal(rows);

  @override
  Future<int> outboxLength() async => store.outboxLength;

  @override
  Future<void> dispose() async {}
}

void main() {
  runReplicaStoreContract(
      'InMemoryReplicaStore', () async => _InMemoryHarness());

  group('digest', () {
    test('stateDigest is order independent', () {
      final a =
          row(table: 'areas', id: 'a1', values: {'name': 'x'}, at: hlc(1));
      final b =
          row(table: 'areas', id: 'a2', values: {'name': 'y'}, at: hlc(1));
      expect(stateDigest([a, b]), stateDigest([b, a]));
    });
  });

  group('derived tombstones', () {
    test('succClock carries the counter into the millisecond', () {
      expect(succClock(hlc(5, counter: 1)), hlc(5, counter: 2));
      expect(succClock(hlc(5, counter: 0xFFFF)), hlc(6));
    });

    test('a tombstone with no parent is the clock after the row\'s own', () {
      final r =
          row(table: 'areas', id: 'a1', values: {'name': 'x'}, at: hlc(5));
      final d = derivedTombstone(r);
      expect(d.isDeleted, isTrue);
      expect(d.deletedAt.hlc, hlc(5, counter: 1));
      expect(d.fields, r.fields);
      expect(derivedTombstone(r), d);
    });
  });
}
