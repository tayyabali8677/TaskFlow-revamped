import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);

AutomationLogEntry entry(
  String rule,
  String event,
  RunStatus status,
  int at, {
  int action = 0,
  String? task,
}) => AutomationLogEntry(
  ruleId: rule,
  ruleName: 'Rule $rule',
  eventKey: event,
  actionIndex: action,
  status: status,
  message: status == RunStatus.success ? 'ok' : 'boom',
  atMs: at,
  occurredOn: d('2026-03-20'),
  taskId: task,
);

void main() {
  group('log entry ids', () {
    test('the same run on two devices has one id', () {
      final a = entry('r', 'e1', RunStatus.success, 100);
      final b = entry('r', 'e1', RunStatus.success, 999);
      expect(a.id, b.id);
      expect(a.id.version, 5);
    });

    test('rule, event and action index all matter', () {
      final base = entry('r', 'e1', RunStatus.success, 1).id;
      expect(entry('r2', 'e1', RunStatus.success, 1).id, isNot(base));
      expect(entry('r', 'e2', RunStatus.success, 1).id, isNot(base));
      expect(entry('r', 'e1', RunStatus.success, 1, action: 1).id, isNot(base));
    });
  });

  group('run stats are derived from the log', () {
    test('no entries: unknown, zero runs, not failing', () {
      final s = RuleRunStats.fromLog(const []);
      expect(s.runCount, 0);
      expect(s.health, RuleHealth.unknown);
      expect(s.lastStatus, isNull);
      expect(s.failingRepeatedly, isFalse);
    });

    test('a run is one event however many actions it logged', () {
      final s = RuleRunStats.fromLog([
        entry('r', 'e1', RunStatus.success, 10, action: 0),
        entry('r', 'e1', RunStatus.success, 11, action: 1),
        entry('r', 'e1', RunStatus.success, 12, action: 2),
        entry('r', 'e2', RunStatus.success, 20),
      ]);
      expect(s.runCount, 2);
      expect(s.lastRunAtMs, 20);
      expect(s.lastStatus, RunStatus.success);
      expect(s.health, RuleHealth.healthy);
    });

    test('a run fails if any of its actions failed', () {
      final s = RuleRunStats.fromLog([
        entry('r', 'e1', RunStatus.success, 10, action: 0),
        entry('r', 'e1', RunStatus.failed, 11, action: 1),
      ]);
      expect(s.lastStatus, RunStatus.failed);
      expect(s.health, RuleHealth.degraded);
    });

    test('health judged on the last five runs', () {
      List<AutomationLogEntry> runs(List<bool> failed) => [
        for (var i = 0; i < failed.length; i++)
          entry(
            'r',
            'e$i',
            failed[i] ? RunStatus.failed : RunStatus.success,
            i * 10,
          ),
      ];
      expect(
        RuleRunStats.fromLog(runs([false, false, false])).health,
        RuleHealth.healthy,
      );
      expect(
        RuleRunStats.fromLog(runs([true, false, false, false, false])).health,
        RuleHealth.degraded,
      );
      expect(
        RuleRunStats.fromLog(runs([true, true, false, false, false])).health,
        RuleHealth.degraded,
      );
      expect(
        RuleRunStats.fromLog(runs([true, true, true, false, false])).health,
        RuleHealth.failing,
      );
      // Old failures fall out of the window of five.
      expect(
        RuleRunStats.fromLog(
          runs([true, true, true, false, false, false, false, false]),
        ).health,
        RuleHealth.healthy,
      );
    });

    test('failing repeatedly means the last three runs all failed', () {
      List<AutomationLogEntry> runs(List<bool> failed) => [
        for (var i = 0; i < failed.length; i++)
          entry(
            'r',
            'e$i',
            failed[i] ? RunStatus.failed : RunStatus.success,
            i * 10,
          ),
      ];
      expect(
        RuleRunStats.fromLog(runs([false, true, true, true])).failingRepeatedly,
        isTrue,
      );
      expect(
        RuleRunStats.fromLog(runs([true, true, false, true])).failingRepeatedly,
        isFalse,
      );
      expect(
        RuleRunStats.fromLog(runs([true, true])).failingRepeatedly,
        isFalse,
      );
    });

    test('order of arrival and duplicate rows do not matter', () {
      final rows = [
        entry('r', 'e1', RunStatus.failed, 10),
        entry('r', 'e2', RunStatus.failed, 20),
        entry('r', 'e3', RunStatus.failed, 30),
      ];
      final a = RuleRunStats.fromLog(rows);
      final b = RuleRunStats.fromLog([...rows.reversed, ...rows]);
      expect(b.runCount, a.runCount);
      expect(b.health, a.health);
      expect(b.failingRepeatedly, a.failingRepeatedly);
      expect(b.lastRunAtMs, a.lastRunAtMs);
    });

    test('byRule splits a whole log', () {
      final stats = RuleRunStats.byRule([
        entry('a', 'e1', RunStatus.success, 1),
        entry('b', 'e1', RunStatus.failed, 2),
        entry('a', 'e2', RunStatus.success, 3),
      ]);
      expect(stats['a']!.runCount, 2);
      expect(stats['b']!.lastStatus, RunStatus.failed);
      expect(stats.keys.toSet(), {'a', 'b'});
    });
  });

  group('log filters (S-82)', () {
    final log = [
      entry('a', 'e1', RunStatus.success, 10),
      entry('a', 'e2', RunStatus.failed, 30),
      entry('b', 'e1', RunStatus.success, 20),
    ];

    test('newest first, by rule and by status', () {
      expect(filterLog(log).map((e) => e.atMs), [30, 20, 10]);
      expect(filterLog(log, ruleId: 'a').map((e) => e.atMs), [30, 10]);
      expect(filterLog(log, status: RunStatus.failed).single.ruleId, 'a');
      expect(filterLog(log, ruleId: 'b', status: RunStatus.failed), isEmpty);
    });

    test('duplicates collapse', () {
      expect(filterLog([...log, ...log]).length, 3);
    });
  });

  group('activity log (S-78)', () {
    ActivityLogEntry a(
      String id,
      ActivityAction action,
      String type,
      String name,
      int at,
      String day,
    ) => ActivityLogEntry(
      id: id,
      action: action,
      entityType: type,
      entityId: 'x',
      entityName: name,
      atMs: at,
      occurredOn: d(day),
    );

    final log = [
      a('1', ActivityAction.created, 'task', 'Write report', 100, '2026-03-19'),
      a(
        '2',
        ActivityAction.completed,
        'task',
        'Write report',
        200,
        '2026-03-20',
      ),
      a('3', ActivityAction.updated, 'habit', 'Read', 300, '2026-03-20'),
      a('4', ActivityAction.deleted, 'task', 'Old idea', 150, '2026-03-20'),
      a('5', ActivityAction.created, 'sprint', 'Sprint 4', 50, '2026-03-18'),
    ];

    test('grouped by day, newest day first, newest entry first', () {
      final g = groupActivityByDay(log);
      expect(g.map((x) => x.date.toString()), [
        '2026-03-20',
        '2026-03-19',
        '2026-03-18',
      ]);
      expect(g.first.entries.map((e) => e.id), ['3', '2', '4']);
    });

    test('filters by action, type, search and range', () {
      expect(
        groupActivityByDay(
          log,
          actions: {ActivityAction.created},
        ).expand((x) => x.entries).map((e) => e.id).toSet(),
        {'1', '5'},
      );
      expect(
        groupActivityByDay(
          log,
          entityTypes: {'habit'},
        ).single.entries.single.id,
        '3',
      );
      expect(
        groupActivityByDay(
          log,
          search: ' REPORT ',
        ).expand((x) => x.entries).length,
        2,
      );
      expect(
        groupActivityByDay(
          log,
          from: d('2026-03-19'),
          to: d('2026-03-19'),
        ).single.entries.single.id,
        '1',
      );
      expect(groupActivityByDay(log, search: 'nothing here'), isEmpty);
    });

    test(
      'an entry about a deleted entity still reads from its name snapshot',
      () {
        final deleted = groupActivityByDay(
          log,
          actions: {ActivityAction.deleted},
        ).single.entries.single;
        expect(deleted.entityName, 'Old idea');
      },
    );

    test('an empty log has no days', () {
      expect(groupActivityByDay(const []), isEmpty);
    });
  });
}
