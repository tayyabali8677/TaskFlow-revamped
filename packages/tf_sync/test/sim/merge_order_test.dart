/// Reproductions the simulator found, kept as named regressions.
library;

import 'package:test/test.dart';
import 'package:tf_sync/testing.dart';

void main() {
  test(
    'a tag assignment on a duplicate tag survives when the merge tombstone '
    'arrives before the surviving tag',
    () async {
      // Device 2's clock is frozen, so device 0's tag (a day ahead of it) is
      // held back by the skew guard. Device 2 tags a task with its own
      // duplicate meanwhile; the merge tombstone for that duplicate arrives
      // while the survivor is still held back, and its cascade kills the
      // assignment before it can be moved.
      final ops = <SimOp>[
        const ClockFreezeOp(2, true),
        const CreateOp(0, 'tasks', 't5', {
          'title': 'title-8',
          'notes': 'note-9',
          'due': 25,
          'status': 'open',
          'project_id': null,
        }),
        const CreateOp(2, 'tags', 'g7', {'name': 'later'}),
        const SyncOp(0),
        const AdvanceOp(86400000),
        const CreateOp(0, 'tags', 'g23', {'name': 'later'}),
        const SyncOp(2),
        const MemberAddOp(2, 't5', 'g7'),
        const SyncOp(0),
        const SyncOp(2),
      ];
      final o = await runScenario(
        ops,
        SimConfig(driver: EngineDriver.factory(), resolvesDuplicates: true),
        seed: 9149,
      );
      expect(o.violations, isEmpty);
    },
  );
}
