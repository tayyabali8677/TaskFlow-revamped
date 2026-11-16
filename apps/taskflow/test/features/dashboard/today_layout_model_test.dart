/// The rules of Today v2 (P12) without a screen: the new panel kinds, the
/// layout presets and how the shown layout is resolved, the lead card's
/// figures and the next scheduled entry.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/dashboard/dashboard_model.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';

void main() {
  group('panel kinds', () {
    test('the eight Today v2 panels are single, removable and not built-in',
        () {
      final panels = [
        for (final k in DashboardKind.values)
          if (k.panel) k,
      ];
      expect(panels, [
        DashboardKind.summary,
        DashboardKind.schedule,
        DashboardKind.focusTimer,
        DashboardKind.calendar,
        DashboardKind.habits,
        DashboardKind.projects,
        DashboardKind.money,
        DashboardKind.level,
      ]);
      for (final k in panels) {
        expect(k.builtin, isFalse, reason: k.name);
        expect(k.single, isTrue, reason: k.name);
        expect(k.configurable, isFalse, reason: k.name);
        expect(DashboardKind.fromName(k.name), k);
      }
    });

    test('stored names of the older kinds never changed', () {
      expect(
        [for (final k in DashboardKind.values.take(10)) k.name],
        [
          'quickAdd',
          'routine',
          'tasks',
          'rituals',
          'number',
          'progress',
          'countdown',
          'note',
          'url',
          'focus',
        ],
      );
    });

    test('each panel follows its module; the lead follows none', () {
      expect(DashboardKind.summary.module, isNull);
      expect(DashboardKind.schedule.module, AppModule.calendar);
      expect(DashboardKind.calendar.module, AppModule.calendar);
      expect(DashboardKind.focusTimer.module, AppModule.focus);
      expect(DashboardKind.habits.module, AppModule.habits);
      expect(DashboardKind.projects.module, AppModule.projects);
      expect(DashboardKind.money.module, AppModule.finance);
      expect(DashboardKind.level.module, AppModule.habits);
    });

    test('the main pane holds the lead, quick add, tasks and projects', () {
      expect(
        [
          for (final k in DashboardKind.values)
            if (k.main) k,
        ],
        [
          DashboardKind.quickAdd,
          DashboardKind.tasks,
          DashboardKind.summary,
          DashboardKind.projects,
        ],
      );
    });

    test('a panel is offered only while it is missing', () {
      const layout = DashboardLayout(
        items: [
          DashboardItem(
            id: 'a',
            kind: DashboardKind.schedule,
            config: DashboardConfig.empty,
            size: DashboardSize.large,
            enabled: false,
            hlc: 'h',
          ),
        ],
        stored: true,
      );
      final offered = addableKinds(layout, ModuleSelection.all);
      expect(offered, isNot(contains(DashboardKind.schedule)));
      expect(offered, contains(DashboardKind.level));
      expect(offered, contains(DashboardKind.money));
      final noMoney = addableKinds(
        layout,
        ModuleSelection.all.withEnabled(AppModule.finance, false),
      );
      expect(noMoney, isNot(contains(DashboardKind.money)));
    });
  });

  group('layouts', () {
    test('names round trip; anything else is no choice', () {
      for (final l in TodayLayout.values) {
        expect(TodayLayout.fromName(l.name), l);
      }
      expect(TodayLayout.fromName(null), isNull);
      expect(TodayLayout.fromName('compact'), isNull);
      expect(TodayLayout.custom.isPreset, isFalse);
      expect(TodayLayout.simple.isPreset, isTrue);
    });

    test('no choice: Balanced, unless a layout was stored (Custom)', () {
      expect(
        resolveTodayLayout(null, stored: false),
        TodayLayout.balanced,
      );
      expect(resolveTodayLayout(null, stored: true), TodayLayout.custom);
    });

    test('a choice wins over what is stored', () {
      for (final l in TodayLayout.values) {
        expect(resolveTodayLayout(l, stored: true), l);
        expect(resolveTodayLayout(l, stored: false), l);
      }
    });

    test('Simple is the lead number, quick add and the tasks only', () {
      expect(presetKinds(TodayLayout.simple), [
        DashboardKind.summary,
        DashboardKind.quickAdd,
        DashboardKind.tasks,
      ]);
      final lead = presetLayout(TodayLayout.simple).items.first;
      expect(lead.config.values[summaryCompactKey], isTrue);
    });

    test('Balanced adds a few side panels; Full has every panel but Level', () {
      final balanced = presetKinds(TodayLayout.balanced);
      expect(
          balanced,
          containsAll([
            DashboardKind.schedule,
            DashboardKind.focusTimer,
            DashboardKind.habits,
          ]));
      expect(balanced, isNot(contains(DashboardKind.money)));
      final full = presetKinds(TodayLayout.full);
      for (final k in DashboardKind.values.where((k) => k.panel)) {
        if (k == DashboardKind.level) {
          expect(full, isNot(contains(k)), reason: 'Level is off by default');
        } else {
          expect(full, contains(k), reason: k.name);
        }
      }
      for (final p in [TodayLayout.simple, TodayLayout.balanced]) {
        expect(presetKinds(p), isNot(contains(DashboardKind.level)));
      }
    });

    test('every preset leads with the number and keeps the tasks', () {
      for (final p in TodayLayout.values.where((l) => l.isPreset)) {
        final kinds = presetKinds(p);
        expect(kinds.first, DashboardKind.summary);
        expect(kinds, contains(DashboardKind.tasks));
        expect(kinds.toSet().length, kinds.length, reason: 'no duplicates');
      }
    });

    test('a preset is never stored and hides a hidden module\'s panels', () {
      final full = presetLayout(TodayLayout.full);
      expect(full.stored, isFalse);
      expect(full.items.every((i) => i.id.startsWith('preset:')), isTrue);
      final modules = ModuleSelection.all
          .withEnabled(AppModule.finance, false)
          .withEnabled(AppModule.calendar, false);
      final shown = full.visible(modules).map((i) => i.kind);
      expect(shown, isNot(contains(DashboardKind.money)));
      expect(shown, isNot(contains(DashboardKind.schedule)));
      expect(shown, isNot(contains(DashboardKind.calendar)));
      expect(shown, contains(DashboardKind.tasks));
    });

    test('Custom without a stored layout is the classic default', () {
      expect(presetKinds(TodayLayout.custom), defaultDashboardKinds);
    });
  });

  group('lead', () {
    test('work left leads with what is open', () {
      const l = TodayLead(open: 4, done: 2, overdue: 1);
      expect(l.kind, TodayLeadKind.left);
      expect(l.total, 6);
    });

    test('all done, and a clear day', () {
      expect(
        const TodayLead(open: 0, done: 3, overdue: 0).kind,
        TodayLeadKind.allDone,
      );
      expect(
        const TodayLead(open: 0, done: 0, overdue: 0).kind,
        TodayLeadKind.clear,
      );
    });

    test('the next entry is the first not done that has not started', () {
      final next = nextScheduled(
        [
          (start: 540, title: 'Past', done: false),
          (start: 780, title: 'Later', done: false),
          (start: 700, title: 'Done already', done: true),
          (start: 720, title: 'Next', done: false),
        ],
        600,
      );
      expect(next, (start: 720, title: 'Next'));
    });

    test('nothing left on the schedule is null', () {
      expect(nextScheduled(const [], 600), isNull);
      expect(
        nextScheduled([(start: 60, title: 'x', done: false)], 600),
        isNull,
      );
    });
  });
}
