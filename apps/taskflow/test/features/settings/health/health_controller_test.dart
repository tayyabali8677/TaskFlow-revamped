/// The rules behind "compact only when it is safe" (P7-T43), stated without a
/// widget: a state, other work running, and what is offered.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/settings/health/health_controller.dart';
import 'package:taskflow/src/features/settings/health/table_groups.dart';
import 'package:tf_data/tf_data.dart';

const _clean = IntegrityReport(structureProblems: 0, brokenLinks: {});

void main() {
  CompactBlock block(HealthViewState s, {bool busy = false}) =>
      s.compactBlock(otherOperationRunning: busy);

  test('nothing checked yet: run the check first', () {
    expect(block(const HealthViewState()), CompactBlock.needsCheck);
  });

  test('a check is running: busy, whatever the old result was', () {
    expect(
      block(const HealthViewState(phase: CheckPhase.running, report: _clean)),
      CompactBlock.busy,
    );
  });

  test('a check that failed to finish is not an all clear', () {
    expect(
      block(const HealthViewState(phase: CheckPhase.failed)),
      CompactBlock.needsCheck,
    );
  });

  test('a clean check allows it', () {
    expect(
      block(const HealthViewState(phase: CheckPhase.done, report: _clean)),
      CompactBlock.none,
    );
  });

  test('either kind of problem forbids it', () {
    expect(
      block(const HealthViewState(
        phase: CheckPhase.done,
        report: IntegrityReport(structureProblems: 1, brokenLinks: {}),
      )),
      CompactBlock.problems,
    );
    expect(
      block(const HealthViewState(
        phase: CheckPhase.done,
        report: IntegrityReport(structureProblems: 0, brokenLinks: {'x': 1}),
      )),
      CompactBlock.problems,
    );
  });

  test('other whole-database work, or compacting itself, makes it busy', () {
    const ok = HealthViewState(phase: CheckPhase.done, report: _clean);
    expect(block(ok, busy: true), CompactBlock.busy);
    expect(
      block(const HealthViewState(
        phase: CheckPhase.done,
        report: _clean,
        compacting: true,
      )),
      CompactBlock.busy,
    );
  });

  test('copyWith keeps what it is not told to change, and can clear', () {
    const s = HealthViewState(
      phase: CheckPhase.done,
      stepsDone: 3,
      stepsTotal: 3,
      report: _clean,
      notice: HealthNotice.backedUp,
    );
    final t = s.copyWith(compacting: true);
    expect(t.report, same(_clean));
    expect(t.notice, HealthNotice.backedUp);
    expect(t.stepsDone, 3);
    final cleared = s.copyWith(report: null, notice: null);
    expect(cleared.report, isNull);
    expect(cleared.notice, isNull);
  });

  test('the groups a report names are those of its tables, in group order', () {
    const s = HealthViewState(
      phase: CheckPhase.done,
      report: IntegrityReport(
        structureProblems: 0,
        brokenLinks: {'transactions': 1, 'tasks': 2, 'subtasks': 1},
      ),
    );
    expect(s.brokenGroups, [HealthGroup.tasks, HealthGroup.money]);
    expect(const HealthViewState().brokenGroups, isEmpty);
  });
}
