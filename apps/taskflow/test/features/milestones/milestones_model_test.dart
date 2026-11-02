/// The derived parts of the milestone screens: due state, grouping and the
/// timeline strip.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/milestones/milestones_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

final LocalDate today = LocalDate(2026, 11, 1);

MilestoneView view(
  String name, {
  LocalDate? due,
  String status = 'upcoming',
  int position = 0,
  int tasks = 0,
  int done = 0,
}) =>
    MilestoneView(
      milestone: MilestoneRow(
        id: name,
        hlc: 'h',
        updatedAt: 0,
        lastDeviceId: 'd',
        projectId: 'p',
        name: name,
        dueDate: due,
        status: status,
        position: position,
      ),
      state: MilestoneState.derive(
        storedStatus: status,
        dueDate: due,
        today: today,
      ),
      daysRemaining: due == null ? null : due.epochDay - today.epochDay,
      taskCount: tasks,
      doneCount: done,
    );

void main() {
  group('due state', () {
    test('none, today, future and overdue', () {
      expect(milestoneDue(view('a')), MilestoneDue.none);
      expect(milestoneDue(view('a', due: today)), MilestoneDue.today);
      expect(
        milestoneDue(view('a', due: today.addDays(3))),
        MilestoneDue.future,
      );
      expect(
        milestoneDue(view('a', due: today.addDays(-3))),
        MilestoneDue.overdue,
      );
    });
  });

  group('groups', () {
    test('missed, open and completed are split', () {
      final g = MilestoneGroups.of([
        view('late', due: today.addDays(-2)),
        view('soon', due: today.addDays(2)),
        view('going', status: 'in_progress'),
        view('done', status: 'completed', due: today.addDays(-9)),
      ]);
      expect(g.missed.map((v) => v.milestone.name), ['late']);
      expect(g.open.map((v) => v.milestone.name), ['soon', 'going']);
      // A completed milestone is complete even when its date has passed.
      expect(g.completed.map((v) => v.milestone.name), ['done']);
      expect(g.isEmpty, isFalse);
    });

    test('nothing is empty', () {
      expect(MilestoneGroups.of(const []).isEmpty, isTrue);
    });
  });

  group('derived progress', () {
    test('completeness is done over linked tasks, 0 with none', () {
      expect(view('a', tasks: 4, done: 1).completeness, 0.25);
      expect(view('a').completeness, 0);
      expect(view('a').hasTasks, isFalse);
    });
  });

  group('the timeline', () {
    test('only dated milestones, in date order', () {
      final nodes = timelineNodes([
        view('b', due: today.addDays(5)),
        view('none'),
        view('a', due: today.addDays(1)),
      ], today: today);
      expect(nodes.map((v) => v.milestone.name), ['a', 'b']);
    });

    test('over the limit keeps those nearest today, still in date order', () {
      final nodes = timelineNodes([
        for (var i = 0; i < 10; i++)
          view('m$i', due: today.addDays(i * 10 - 30)),
      ], today: today, max: 4);
      expect(nodes, hasLength(4));
      final days = [for (final v in nodes) v.daysRemaining!];
      expect(days, [...days]..sort());
      expect(days.map((d) => d.abs()).reduce((a, b) => a > b ? a : b),
          lessThanOrEqualTo(20));
    });
  });
}
