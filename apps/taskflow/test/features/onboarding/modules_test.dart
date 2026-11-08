import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  group('AppModule', () {
    test('nine modules own nine destinations; Today, Tasks, Settings own none',
        () {
      expect(AppModule.values, hasLength(9));
      final owned = {for (final m in AppModule.values) m.destination};
      expect(owned, hasLength(9));
      expect(
        TfDestination.values.toSet().difference(owned),
        {TfDestination.today, TfDestination.tasks, TfDestination.settings},
      );
      for (final d in [
        TfDestination.today,
        TfDestination.tasks,
        TfDestination.settings,
      ]) {
        expect(AppModule.forDestination(d), isNull);
      }
      for (final m in AppModule.values) {
        expect(AppModule.forDestination(m.destination), m);
      }
    });
  });

  group('moduleForPath', () {
    test('a module owns its own path and everything under it', () {
      expect(moduleForPath('/finance'), AppModule.finance);
      expect(moduleForPath('/finance/transactions'), AppModule.finance);
      expect(moduleForPath('/habits/abc'), AppModule.habits);
      expect(moduleForPath('/notes/some-id'), AppModule.notes);
      expect(moduleForPath('/projects/1'), AppModule.projects);
      expect(moduleForPath('/focus/history'), AppModule.focus);
      expect(moduleForPath('/inbox'), AppModule.inbox);
      expect(moduleForPath('/calendar?view=month'), AppModule.calendar);
      expect(moduleForPath('/analytics'), AppModule.analytics);
      expect(moduleForPath('/automations'), AppModule.automations);
    });

    test('routes that belong to a module without living under its path', () {
      expect(moduleForPath('/plan'), AppModule.calendar);
      expect(moduleForPath('/plan/energy'), AppModule.calendar);
      expect(moduleForPath('/routine'), AppModule.habits);
      expect(moduleForPath('/goals'), AppModule.habits);
      expect(moduleForPath('/wellness/mood'), AppModule.habits);
      expect(moduleForPath('/reading'), AppModule.notes);
      expect(moduleForPath('/areas/1'), AppModule.projects);
      expect(moduleForPath('/tags'), AppModule.projects);
      expect(moduleForPath('/milestones'), AppModule.projects);
    });

    test('Today, Tasks, Settings, search and unknown paths belong to none', () {
      for (final p in [
        '/today',
        '/tasks',
        '/tasks/abc',
        '/recurrence',
        '/templates',
        '/ritual',
        '/weekly-review',
        '/settings',
        '/settings/modules',
        '/search',
        '/onboarding',
        '/',
        '/nowhere',
      ]) {
        expect(moduleForPath(p), isNull, reason: p);
      }
    });
  });

  group('ModuleSelection', () {
    test('everything is shown by default', () {
      expect(ModuleSelection.all.hidden, isEmpty);
      expect(ModuleSelection.all.enabledCount, 9);
      expect(
        ModuleSelection.all.visibleDestinations,
        TfDestination.values.toSet(),
      );
    });

    test('hiding takes a destination out; the three fixed ones stay', () {
      final s = ModuleSelection.all
          .withEnabled(AppModule.finance, false)
          .withEnabled(AppModule.notes, false);
      expect(s.isEnabled(AppModule.finance), isFalse);
      expect(s.isVisible(TfDestination.finance), isFalse);
      expect(s.isVisible(TfDestination.notes), isFalse);
      expect(s.isVisible(TfDestination.today), isTrue);
      expect(s.isVisible(TfDestination.tasks), isTrue);
      expect(s.isVisible(TfDestination.settings), isTrue);
      expect(s.enabledCount, 7);
      expect(s.visibleDestinations, hasLength(10));
      final back = s.withEnabled(AppModule.finance, true);
      expect(back.isEnabled(AppModule.finance), isTrue);
      expect(back.isEnabled(AppModule.notes), isFalse);
    });

    test('showing exactly a set hides the rest', () {
      final s = ModuleSelection.showing([AppModule.habits, AppModule.focus]);
      expect(s.enabledCount, 2);
      expect(s.isEnabled(AppModule.habits), isTrue);
      expect(s.isEnabled(AppModule.finance), isFalse);
    });

    test('encode is stable and decode reads it back', () {
      final s = ModuleSelection.all
          .withEnabled(AppModule.notes, false)
          .withEnabled(AppModule.inbox, false);
      expect(s.encode(), 'inbox,notes', reason: 'declaration order');
      expect(ModuleSelection.decode(s.encode()), s);
      expect(ModuleSelection.all.encode(), '');
      expect(ModuleSelection.decode(''), ModuleSelection.all);
    });

    test('decode tolerates null, spaces, repeats and names from a newer app',
        () {
      expect(ModuleSelection.decode(null), ModuleSelection.all);
      expect(ModuleSelection.decode('   '), ModuleSelection.all);
      final s = ModuleSelection.decode(' finance , finance,holograms,,notes ');
      expect(s.hidden, {AppModule.finance, AppModule.notes});
    });

    test('equal selections are equal and hash alike', () {
      final a = ModuleSelection.all.withEnabled(AppModule.habits, false);
      final b = ModuleSelection.decode('habits');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(ModuleSelection.all));
    });
  });

  group('SetupFocus', () {
    test('no choice shows everything', () {
      expect(ModuleSelection.forFocus(const []), ModuleSelection.all);
    });

    test('one choice shows its modules only', () {
      final work = ModuleSelection.forFocus([SetupFocus.work]);
      expect(work.isEnabled(AppModule.projects), isTrue);
      expect(work.isEnabled(AppModule.finance), isFalse);
      expect(work.isEnabled(AppModule.habits), isFalse);
      expect(work.enabledCount, SetupFocus.work.modules.length);
    });

    test('several choices show the union', () {
      final s =
          ModuleSelection.forFocus([SetupFocus.work, SetupFocus.personal]);
      expect(s.isEnabled(AppModule.finance), isTrue);
      expect(s.isEnabled(AppModule.projects), isTrue);
      expect(s.isEnabled(AppModule.automations), isTrue);
    });

    test('every starting point keeps at least Focus and a calendar or notes',
        () {
      for (final f in SetupFocus.values) {
        expect(f.modules, isNotEmpty);
        expect(f.modules.contains(AppModule.focus), isTrue, reason: f.name);
      }
    });
  });
}
