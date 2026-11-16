/// The Today dashboard (P7-T29): the default layout, arranging, hiding, adding,
/// settings, removing with a guarded Undo, per-widget error isolation, module
/// hiding, three column layouts, the keyboard, and phone size on both
/// platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/dashboard_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/url_opener.dart';
import 'package:taskflow/src/features/dashboard/dashboard_model.dart';
import 'package:taskflow/src/features/dashboard/dashboard_providers.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/today/today_providers.dart';
import 'package:taskflow/src/features/today/today_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

/// Every test unmounts the screen at the end so no live stream stays open.
void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

DashboardWidgetRepository repoOf(AppHarness a) =>
    a.container.read(dashboardWidgetRepositoryProvider);

Future<List<DashboardWidgetRow>> rowsOf(AppHarness a) =>
    a.write(() => repoOf(a).list());

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 1000),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  final app = await pumpApp(
    t,
    home: const TodayScreen(),
    seed: seed,
    size: size,
    platform: platform,
    textScale: textScale,
    overrides: overrides,
  );
  await app.settle();
  return app;
}

/// Stores the default layout, then adds [extra] in order.
Future<List<DashboardWidgetRow>> seedLayout(
  Seeder s, [
  List<({String kind, String config, String size})> extra = const [],
]) async {
  final repo = s.container.read(dashboardWidgetRepositoryProvider);
  await repo.seedDefaults(['quickAdd', 'routine', 'tasks', 'rituals']);
  final out = <DashboardWidgetRow>[];
  for (final e in extra) {
    out.add(await repo.add(kind: e.kind, configJson: e.config, size: e.size));
  }
  return out;
}

({String kind, String config, String size}) card(
  String kind, {
  String config = '{}',
  String size = 'small',
}) =>
    (kind: kind, config: config, size: size);

/// Scrolls [target] into view (the editor is a long page: every panel is
/// previewed), then taps it.
Future<void> tapVisible(WidgetTester t, Finder target) async {
  if (target.evaluate().isEmpty) {
    // The page builds lazily: scroll to where it is.
    final list = find.byType(Scrollable).first;
    try {
      await t.scrollUntilVisible(target, -400, scrollable: list);
    } on Object {
      await t.scrollUntilVisible(target, 400, scrollable: list);
    }
  }
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
}

Future<void> tapKey(WidgetTester t, String key) async {
  await tapVisible(t, find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

Future<void> customise(WidgetTester t) => tapKey(t, 'dash-customise');

/// The text fields of the open dialog (the page behind has its own).
Finder dialogFields() => find.descendant(
      of: find.byType(TfDialog),
      matching: find.byType(EditableText),
    );

Finder editFrame(String id) => find.byKey(ValueKey('dash-edit-$id'));

String builtinId(String kind) => builtinDashboardWidgetId(kind);

class _Opener implements UrlOpener {
  final opened = <Uri>[];
  bool succeed = true;

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return succeed;
  }
}

class _HiddenHabits extends ModuleSelectionNotifier {
  @override
  Future<ModuleSelection> build() async =>
      ModuleSelection.all.withEnabled(AppModule.habits, false);
}

class _HiddenFocus extends ModuleSelectionNotifier {
  @override
  Future<ModuleSelection> build() async =>
      ModuleSelection.all.withEnabled(AppModule.focus, false);
}

void main() {
  group('the default layout', () {
    tw('shows the Balanced layout (P12, D-9) and writes nothing', (t) async {
      final app = await open(t, seed: (s) async {
        await s.task('Due now', dueInDays: 0);
      });
      expect(find.text('Due now'), findsOneWidget);
      expect(find.text('Layout: Balanced'), findsOneWidget);
      expect(find.byKey(const ValueKey('today-lead')), findsOneWidget);
      expect(find.byKey(const ValueKey('dash-customise')), findsOneWidget);
      expect(find.text('Add widget'), findsNothing);
      expect(await rowsOf(app), isEmpty,
          reason: 'looking at Today never writes a layout');
    });

    tw(
        'the editor arranges Custom: the four classic panels, no size or '
        'settings', (t) async {
      await open(t);
      await customise(t);
      for (final name in [
        'Quick add',
        'Routine',
        'Tasks due',
        'Daily rituals'
      ]) {
        expect(find.text(name), findsWidgets, reason: name);
      }
      expect(find.byKey(const ValueKey('dash-configure')), findsNothing);
      expect(find.text('Small'), findsNothing);
      expect(find.text('Done'), findsNWidgets(2),
          reason: 'one at the top, one at the end of a long page');
    });

    tw('Done leaves the editor', (t) async {
      await open(t);
      await customise(t);
      expect(find.byKey(const ValueKey('dash-editor')), findsOneWidget);
      await tapKey(t, 'dash-done');
      expect(find.byKey(const ValueKey('dash-editor')), findsNothing);
      expect(find.byKey(const ValueKey('dash-customise')), findsOneWidget);
    });
  });

  group('hide and show', () {
    tw('hiding a panel stores the layout once, hides it, and Undo shows it',
        (t) async {
      final app = await open(t, seed: (s) async {
        await s.task('Due now', dueInDays: 0);
      });
      await customise(t);
      await tapVisible(t, find.byKey(const ValueKey('dash-hide')).at(2));
      await t.pumpAndSettle();
      await app.settle();
      final rows = await rowsOf(app);
      expect(rows.map((r) => r.kind), [
        'quickAdd',
        'routine',
        'tasks',
        'rituals',
      ]);
      expect(rows.map((r) => r.enabled), [true, true, false, true]);
      expect(find.text('Widget hidden.'), findsOneWidget);
      expect(find.text('Tasks due (hidden)'), findsOneWidget);
      await tapKey(t, 'dash-done');
      expect(find.text('Due now'), findsNothing);
      await customise(t);
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect((await rowsOf(app)).map((r) => r.enabled), everyElement(isTrue));
      await tapKey(t, 'dash-done');
      expect(find.text('Due now'), findsOneWidget);
    });

    tw('a hidden panel is not seeded again and Show brings it back', (t) async {
      final app = await open(t, seed: (s) async {
        await seedLayout(s);
        await s.container
            .read(dashboardWidgetRepositoryProvider)
            .update(builtinId('rituals'), enabled: false);
      });
      await customise(t);
      expect(find.text('Daily rituals (hidden)'), findsOneWidget);
      await tapKey(t, 'dash-show');
      await app.settle();
      final rows = await rowsOf(app);
      expect(rows, hasLength(4));
      expect(rows.last.enabled, isTrue);
    });

    tw('Undo declines when the widget changed since', (t) async {
      final app = await open(t);
      await customise(t);
      await tapVisible(t, find.byKey(const ValueKey('dash-hide')).first);
      await t.pumpAndSettle();
      await app.settle();
      await app.write(() =>
          repoOf(app).update(builtinId('quickAdd'), configJson: '{"x":1}'));
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(find.text('That item was changed since, so the undo was skipped.'),
          findsOneWidget);
      expect((await rowsOf(app)).first.enabled, isFalse);
    });

    tw('every widget hidden says so and Customise brings them back', (t) async {
      final app = await open(t, seed: (s) async {
        await seedLayout(s);
        final repo = s.container.read(dashboardWidgetRepositoryProvider);
        for (final k in ['quickAdd', 'routine', 'tasks', 'rituals']) {
          await repo.update(builtinId(k), enabled: false);
        }
      });
      expect(find.byKey(const ValueKey('dash-nothing')), findsOneWidget);
      expect(find.text('Every widget is hidden'), findsOneWidget);
      await customise(t);
      expect(find.byKey(const ValueKey('dash-show')), findsNWidgets(4));
      expect(app.db, isNotNull);
    });
  });

  group('order', () {
    tw('Move up writes one column of one row and Undo puts it back', (t) async {
      late List<DashboardWidgetRow> before;
      final app = await open(t, seed: (s) async {
        before = await seedLayout(s);
        before =
            await s.container.read(dashboardWidgetRepositoryProvider).list();
      });
      await customise(t);
      // Daily rituals is the last panel: move it up one place.
      await tapVisible(t, find.bySemanticsLabel('Move Daily rituals up'));
      await t.pumpAndSettle();
      await app.settle();
      final rows = await rowsOf(app);
      expect(
          rows.map((r) => r.kind), ['quickAdd', 'routine', 'rituals', 'tasks']);
      final changed = [
        for (final r in rows)
          if (r.hlc != before.firstWhere((b) => b.id == r.id).hlc) r.kind,
      ];
      expect(changed, ['rituals'], reason: 'only the moved row is written');
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect((await rowsOf(app)).map((r) => r.kind),
          ['quickAdd', 'routine', 'tasks', 'rituals']);
    });

    tw('Move down on the first stores the default and reorders it', (t) async {
      final app = await open(t);
      await customise(t);
      await tapVisible(t, find.bySemanticsLabel('Move Quick add down'));
      await t.pumpAndSettle();
      await app.settle();
      expect((await rowsOf(app)).map((r) => r.kind),
          ['routine', 'quickAdd', 'tasks', 'rituals']);
    });

    tw('the first cannot move up and the last cannot move down', (t) async {
      await open(t);
      await customise(t);
      final up =
          t.widget<TfIconButton>(find.byKey(const ValueKey('dash-up')).first);
      final down =
          t.widget<TfIconButton>(find.byKey(const ValueKey('dash-down')).last);
      expect(up.onPressed, isNull);
      expect(down.onPressed, isNull);
    });

    tw('the screen shows the stored order', (t) async {
      await open(t, seed: (s) async {
        final rows = await seedLayout(s, [
          card('note', config: '{"text":"First note"}'),
          card('note', config: '{"text":"Second note"}'),
        ]);
        await s.container
            .read(dashboardWidgetRepositoryProvider)
            .move(rows.last.id, beforeId: rows.first.id);
      });
      final first = t.getTopLeft(find.text('Second note')).dy;
      final second = t.getTopLeft(find.text('First note')).dy;
      expect(first, lessThan(second));
    });
  });

  group('adding and settings', () {
    tw('Number: pick it, save, and it counts today\'s open tasks', (t) async {
      final app = await open(t, seed: (s) async {
        await s.task('Late', dueInDays: -2);
        await s.task('Now', dueInDays: 0);
        await s.task('Soon', dueInDays: 3);
      });
      await customise(t);
      await tapKey(t, 'dash-add');
      expect(find.text('Add a widget'), findsOneWidget);
      await tapKey(t, 'dash-add-number');
      expect(find.byKey(const ValueKey('dash-config-save')), findsOneWidget);
      await tapKey(t, 'dash-config-save');
      await app.settle();
      final rows = await rowsOf(app);
      expect(rows.last.kind, 'number');
      expect(rows, hasLength(5), reason: 'the four panels, then the new one');
      expect(find.text('Widget added.'), findsOneWidget);
      await tapKey(t, 'dash-done');
      expect(find.text('Open tasks'), findsOneWidget);
      expect(find.bySemanticsLabel('2 Open tasks'), findsOneWidget);
    });

    tw('Number counts what the setting says', (t) async {
      await open(t, seed: (s) async {
        await seedLayout(s, [
          card('number', config: '{"source":"overdue"}'),
          card('number', config: '{"source":"dueToday","title":"Right now"}'),
        ]);
        await s.task('Late', dueInDays: -2);
        await s.task('Late too', dueInDays: -1);
        await s.task('Now', dueInDays: 0);
      });
      expect(find.bySemanticsLabel('2 Overdue'), findsOneWidget);
      expect(find.bySemanticsLabel('1 Due today'), findsOneWidget);
      expect(find.text('Right now'), findsOneWidget);
    });

    tw('Progress shows done of total, as a bar or a ring', (t) async {
      await open(t, seed: (s) async {
        await seedLayout(s, [
          card('progress'),
          card('progress', config: '{"style":"ring"}'),
        ]);
        await s.task('Open', dueInDays: 0);
        await s.task('Finished', dueInDays: 0, completed: true);
      });
      expect(find.text('1 of 2 done'), findsNWidgets(2));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^50 percent')), findsNWidgets(2));
    });

    tw('Progress with nothing due says so, never a false 0 percent', (t) async {
      await open(t, seed: (s) async {
        await seedLayout(s, [card('progress')]);
      });
      expect(find.text('Nothing is due today.'), findsOneWidget);
    });

    tw('Countdown needs a title and a date, then counts the days', (t) async {
      final app = await open(t);
      await customise(t);
      await tapKey(t, 'dash-add');
      await tapKey(t, 'dash-add-countdown');
      await tapKey(t, 'dash-config-save');
      expect(find.text('Give the countdown a title.'), findsOneWidget);
      expect(find.text('Choose the date to count to.'), findsOneWidget);
      expect(await rowsOf(app), isEmpty);
      await t.enterText(dialogFields().first, 'Exam');
      await t.pump();
      t.widget<TfDateField>(find.byType(TfDateField)).onChanged!(
        const TfDate(2026, 11, 11),
      );
      await t.pumpAndSettle();
      await tapKey(t, 'dash-config-save');
      await app.settle();
      final rows = await rowsOf(app);
      expect(rows.last.kind, 'countdown');
      expect(rows.last.configJson, contains('"title":"Exam"'));
      expect(rows.last.configJson, contains('2026-11-11'));
      await tapKey(t, 'dash-done');
      expect(find.text('Exam'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('days to go'), findsOneWidget);
    });

    tw('Countdown on the day, after it, and a single day', (t) async {
      await open(t, seed: (s) async {
        await seedLayout(s, [
          card('countdown',
              config: '{"title":"Today one","date":"2026-11-01"}'),
          card('countdown', config: '{"title":"Past one","date":"2026-10-30"}'),
          card('countdown', config: '{"title":"Next one","date":"2026-11-02"}'),
          card('countdown', config: '{"title":"Unset one"}'),
        ]);
      });
      expect(find.text('Today'), findsWidgets);
      expect(find.text('days ago'), findsOneWidget);
      expect(find.text('day to go'), findsOneWidget);
      expect(
          find.text('Choose a date in the widget settings.'), findsOneWidget);
    });

    tw('Note: text is required, shows on Today, and is edited in place',
        (t) async {
      final app = await open(t);
      await customise(t);
      await tapKey(t, 'dash-add');
      await tapKey(t, 'dash-add-note');
      await tapKey(t, 'dash-config-save');
      expect(find.text('Write something for the note.'), findsOneWidget);
      await t.enterText(dialogFields().last, 'Buy stamps');
      await tapKey(t, 'dash-config-save');
      await app.settle();
      expect((await rowsOf(app)).last.configJson, contains('Buy stamps'));
      // Settings: change the text, then Undo puts the old one back.
      await letToastsExpire(t);
      await tapVisible(t, find.bySemanticsLabel('Settings for Note'));
      await t.pumpAndSettle();
      await t.enterText(dialogFields().last, 'Buy envelopes');
      await tapKey(t, 'dash-config-save');
      await app.settle();
      expect((await rowsOf(app)).last.configJson, contains('envelopes'));
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect((await rowsOf(app)).last.configJson, contains('stamps'));
    });

    tw('Link: only http and https, opens outside the app, reports a failure',
        (t) async {
      final opener = _Opener();
      final app = await open(
        t,
        overrides: [urlOpenerProvider.overrideWithValue(opener)],
        seed: (s) async {
          await seedLayout(s, [
            card('url', config: '{"title":"Docs","url":"example.com/guide"}'),
          ]);
        },
      );
      expect(find.text('Docs'), findsOneWidget);
      await tapVisible(t, find.text('Open link'));
      await t.pumpAndSettle();
      expect(opener.opened.single.toString(), 'https://example.com/guide');
      opener.succeed = false;
      await tapVisible(t, find.text('Open link'));
      await t.pumpAndSettle();
      expect(find.text('The link could not be opened.'), findsOneWidget);
      // The form refuses another scheme.
      await customise(t);
      await tapVisible(t, find.bySemanticsLabel('Settings for Link'));
      await t.pumpAndSettle();
      await t.enterText(dialogFields().last, 'javascript:alert(1)');
      await tapKey(t, 'dash-config-save');
      expect(find.text('Enter a web address that starts with http or https.'),
          findsOneWidget);
      expect(app.db, isNotNull);
    });

    tw('Link with a damaged address shows a calm message, not a button',
        (t) async {
      await open(t, seed: (s) async {
        await seedLayout(s, [
          card('url', config: '{"url":"file:///etc/passwd"}'),
        ]);
      });
      expect(
          find.text(
              'This address cannot be opened. Check the widget settings.'),
          findsOneWidget);
      expect(find.text('Open link'), findsNothing);
    });

    tw('Focus today shows the minutes', (t) async {
      await open(t, seed: (s) async {
        await seedLayout(s, [card('focus')]);
      });
      expect(find.text('Focus today'), findsWidgets);
      expect(find.text('0'), findsOneWidget);
    });

    tw('a size change is stored and Undo reverts it', (t) async {
      final app = await open(t, seed: (s) async {
        await seedLayout(s, [card('note', config: '{"text":"Hi"}')]);
      });
      await customise(t);
      await tapVisible(t, find.text('Large'));
      await t.pumpAndSettle();
      await app.settle();
      expect((await rowsOf(app)).last.size, 'large');
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect((await rowsOf(app)).last.size, 'small');
    });

    tw('Cancel in the add dialog adds nothing', (t) async {
      final app = await open(t);
      await customise(t);
      await tapKey(t, 'dash-add');
      await tapKey(t, 'dash-add-note');
      await tapVisible(t, find.text('Cancel'));
      await t.pumpAndSettle();
      expect(await rowsOf(app), isEmpty);
    });
  });

  group('removing', () {
    tw('asks first, deletes only the card, and Undo restores it', (t) async {
      late DashboardWidgetRow note;
      final app = await open(t, seed: (s) async {
        note = (await seedLayout(s, [
          card('note', config: '{"text":"Keep me?"}'),
        ]))
            .single;
      });
      await customise(t);
      // Panels are hidden, never removed.
      expect(find.byKey(const ValueKey('dash-remove')), findsOneWidget);
      await tapKey(t, 'dash-remove');
      expect(find.text('Remove Note?'), findsOneWidget);
      await tapVisible(t, find.text('Cancel'));
      await t.pumpAndSettle();
      expect(await rowsOf(app), hasLength(5));
      await tapKey(t, 'dash-remove');
      await tapVisible(t, find.text('Remove widget'));
      await t.pumpAndSettle();
      await app.settle();
      expect(await rowsOf(app), hasLength(4));
      expect(find.text('Widget removed.'), findsOneWidget);
      await tapToastAction(t, 'Undo');
      await app.settle();
      final back = await rowsOf(app);
      expect(back.map((r) => r.id), contains(note.id));
    });
  });

  group('error isolation', () {
    tw('a widget whose data fails shows its own error, the others carry on',
        (t) async {
      await open(
        t,
        overrides: [
          todayDataProvider.overrideWithValue(
            AsyncError<TodayData>(StateError('boom'), StackTrace.empty),
          ),
        ],
        seed: (s) async {
          await seedLayout(s, [
            card('number'),
            card('note', config: '{"text":"Still here"}'),
            card('countdown', config: '{"title":"Trip","date":"2026-11-21"}'),
          ]);
        },
      );
      expect(find.text('This part could not be loaded'), findsWidgets);
      expect(find.text('Still here'), findsOneWidget);
      expect(find.text('Trip'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('Try again'), findsWidgets);
    });

    tw('a layout that fails to load falls back to the default panels',
        (t) async {
      await open(
        t,
        overrides: [
          dashboardLayoutProvider.overrideWith(
            (ref) => Stream.error(StateError('boom')),
          ),
        ],
        seed: (s) async {
          await s.task('Due now', dueInDays: 0);
        },
      );
      expect(find.text('Due now'), findsOneWidget);
      expect(find.byKey(const ValueKey('dash-customise')), findsOneWidget);
    });

    tw('a stored kind from a newer version is skipped, not an error',
        (t) async {
      await open(t, seed: (s) async {
        await seedLayout(s, [card('note', config: '{"text":"Known"}')]);
        await s.container
            .read(dashboardWidgetRepositoryProvider)
            .add(kind: 'hologram');
      });
      expect(find.text('Known'), findsOneWidget);
    });

    tw('a layout still loading shows the default panels', (t) async {
      await open(
        t,
        overrides: [
          dashboardLayoutProvider.overrideWith(
            (ref) => const Stream<DashboardLayout>.empty(),
          ),
        ],
        seed: (s) async {
          await s.task('Due now', dueInDays: 0);
        },
      );
      expect(find.text('Due now'), findsOneWidget);
    });

    tw('a write that fails says so and changes nothing', (t) async {
      final app = await open(t);
      await customise(t);
      await app.write(() => app.db.customStatement(
          'ALTER TABLE dashboard_widgets RENAME TO dashboard_widgets_gone'));
      await tapVisible(t, find.byKey(const ValueKey('dash-hide')).first);
      await t.pumpAndSettle();
      expect(find.text('That change could not be saved. It was put back.'),
          findsOneWidget);
      expect(find.text('Quick add (hidden)'), findsNothing);
    });
  });

  group('modules', () {
    tw('Routine disappears from Today and from the editor with Habits',
        (t) async {
      await open(
        t,
        overrides: [moduleSelectionProvider.overrideWith(_HiddenHabits.new)],
        seed: (s) async {
          await seedLayout(s);
        },
      );
      await customise(t);
      expect(find.text('Routine'), findsNothing);
      expect(find.text('Quick add'), findsWidgets);
      await tapKey(t, 'dash-add');
      expect(find.byKey(const ValueKey('dash-add-number')), findsOneWidget);
    });

    tw('Focus today is not offered, and not drawn, with Focus hidden',
        (t) async {
      await open(
        t,
        overrides: [moduleSelectionProvider.overrideWith(_HiddenFocus.new)],
        seed: (s) async {
          await seedLayout(s, [card('focus')]);
        },
      );
      expect(find.text('Focus today'), findsNothing);
      await customise(t);
      expect(find.text('Focus today'), findsNothing);
      await tapKey(t, 'dash-add');
      expect(find.byKey(const ValueKey('dash-add-focus')), findsNothing);
      expect(find.byKey(const ValueKey('dash-add-note')), findsOneWidget);
    });
  });

  group('breakpoints', () {
    Future<List<double>> lefts(WidgetTester t) async {
      final out = <double>[];
      for (final n in ['One', 'Two', 'Three']) {
        out.add(t.getTopLeft(find.text(n)).dx);
      }
      return out;
    }

    Future<void> seedThree(Seeder s) => seedLayout(s, [
          card('note', config: '{"text":"One"}'),
          card('note', config: '{"text":"Two"}'),
          card('note', config: '{"text":"Three"}'),
        ]).then((_) {});

    tw('one column on a phone: the cards stack', (t) async {
      await open(t, size: const Size(360, 900), seed: seedThree);
      final x = await lefts(t);
      expect(x.toSet(), hasLength(1));
    });

    tw('two columns on a tablet: two cards side by side', (t) async {
      await open(t, size: const Size(560, 900), seed: (s) async {
        await seedLayout(s, [
          card('number', size: 'small'),
          card('number', config: '{"title":"Two"}', size: 'small'),
        ]);
      });
      final a = t.getTopLeft(find.text('Number'));
      final b = t.getTopLeft(find.text('Two'));
      expect(a.dy, b.dy, reason: 'same row');
      expect(b.dx, greaterThan(a.dx));
    });

    tw('a wide window stacks the cards in the side pane beside the tasks',
        (t) async {
      await open(t, size: const Size(1280, 900), seed: (s) async {
        await seedLayout(s, [
          card('number', config: '{"title":"One"}'),
          card('number', config: '{"title":"Two"}'),
          card('number', config: '{"title":"Three"}'),
        ]);
      });
      final x = await lefts(t);
      expect(find.byKey(const ValueKey('dash-two-pane')), findsOneWidget);
      // One column on the right, one card under another.
      expect(x[0], x[1]);
      expect(x[1], x[2]);
      final ys = [
        for (final n in ['One', 'Two', 'Three']) t.getTopLeft(find.text(n)).dy,
      ];
      expect(ys[0], lessThan(ys[1]));
      expect(ys[1], lessThan(ys[2]));
    });

    tw('three columns below the two-pane width: three small cards in a row',
        (t) async {
      await open(t, size: const Size(800, 900), seed: (s) async {
        await seedLayout(s, [
          card('number', config: '{"title":"One"}'),
          card('number', config: '{"title":"Two"}'),
          card('number', config: '{"title":"Three"}'),
        ]);
      });
      final x = await lefts(t);
      expect(find.byKey(const ValueKey('dash-two-pane')), findsNothing);
      expect(x[0], lessThan(x[1]));
      expect(x[1], lessThan(x[2]));
      final ys = {
        for (final n in ['One', 'Two', 'Three']) t.getTopLeft(find.text(n)).dy,
      };
      expect(ys, hasLength(1));
    });

    tw('a large card takes the whole row', (t) async {
      await open(t, size: const Size(1280, 900), seed: (s) async {
        await seedLayout(s, [
          card('number', config: '{"title":"One"}'),
          card('number', config: '{"title":"Two"}', size: 'large'),
        ]);
      });
      expect(t.getTopLeft(find.text('Two')).dy,
          greaterThan(t.getTopLeft(find.text('One')).dy));
    });
  });

  group('keyboard', () {
    tw('Tab reaches Customise and Enter starts arranging', (t) async {
      await open(t);
      var guard = 0;
      bool onCustomise() {
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused == null) return false;
        var found = false;
        focused.visitAncestorElements((e) {
          if (e.widget.key == const ValueKey('dash-customise')) found = true;
          return !found;
        });
        return found;
      }

      while (!onCustomise() && guard++ < 20) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      expect(onCustomise(), isTrue, reason: 'Customise is a tab stop');
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('dash-editor')), findsOneWidget);
    });

    tw('Move down can be activated from the keyboard', (t) async {
      final app = await open(t, seed: (s) async {
        await seedLayout(s);
      });
      await customise(t);
      final target = find.byKey(const ValueKey('dash-down')).first;
      TfIconButton button() => t.widget<TfIconButton>(target);
      expect(button().onPressed, isNotNull);
      var guard = 0;
      bool focused() {
        final ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx == null) return false;
        var found = false;
        ctx.visitAncestorElements((e) {
          if (e.widget.key == const ValueKey('dash-down') &&
              identical(e, target.evaluate().first)) {
            found = true;
          }
          return !found;
        });
        return found;
      }

      while (!focused() && guard++ < 30) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      expect(focused(), isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      await app.settle();
      expect((await rowsOf(app)).map((r) => r.kind).first, 'routine');
    });
  });

  group('the phone header (P17-P)', () {
    tw('three icon buttons share one row with the title and keep their words',
        (t) async {
      await open(
        t,
        size: const Size(360, 800),
        platform: TfPlatformKind.android,
      );
      final note = find.byKey(const ValueKey('today-daily-note'));
      final layout = find.byKey(const ValueKey('dash-layout'));
      final custom = find.byKey(const ValueKey('dash-customise'));
      for (final f in [note, layout, custom]) {
        expect(t.widget(f), isA<TfIconButton>());
      }
      expect(
        t.widget<TfIconButton>(layout).semanticLabel,
        'Layout: Balanced',
      );
      expect(t.widget<TfIconButton>(custom).semanticLabel, 'Customise');
      expect(t.widget<TfIconButton>(note).semanticLabel, "Today's note");
      expect(t.getTopLeft(note).dy, t.getTopLeft(layout).dy);
      expect(t.getTopLeft(layout).dy, t.getTopLeft(custom).dy);
      // One row: the title is on it too.
      expect(t.getTopLeft(find.text('Today').first).dy,
          lessThan(t.getBottomLeft(custom).dy));
      await tapKey(t, 'dash-customise');
      expect(find.byKey(const ValueKey('dash-editor')), findsOneWidget);
    });

    tw('a wide window keeps the words', (t) async {
      await open(t);
      expect(find.text('Customise'), findsOneWidget);
      expect(find.text("Today's note"), findsOneWidget);
    });
  });

  group('phone size and large text', () {
    for (final platform in TfPlatformKind.values) {
      tw('360 px at 2x text on ${platform.name}: Today, the editor, the panel',
          (t) async {
        await open(
          t,
          size: const Size(360, 700),
          platform: platform,
          textScale: 2,
          seed: (s) async {
            await seedLayout(s, [
              card('number'),
              card('progress', size: 'medium'),
              card('countdown',
                  config: '{"title":"A very long countdown title for wrapping",'
                      '"date":"2026-12-25"}'),
              card('note',
                  config: '{"text":"A note long enough to wrap onto several '
                      'lines at twice the text size on a phone."}',
                  size: 'large'),
              card('url',
                  config: '{"title":"A long link title","url":"example.com"}'),
              card('focus'),
            ]);
            await s.task('Task with a deliberately long title that wraps',
                dueInDays: 0);
          },
        );
        expect(t.takeException(), isNull);
        await customise(t);
        expect(t.takeException(), isNull);
        expect(find.byKey(const ValueKey('dash-editor')), findsOneWidget);
        await tapKey(t, 'dash-add');
        expect(t.takeException(), isNull);
        expect(find.text('Add a widget'), findsOneWidget);
      });
    }

    tw('the empty editor and the nothing-shown page fit at 360 px and 2x',
        (t) async {
      await open(t, size: const Size(360, 640), textScale: 2, seed: (s) async {
        await seedLayout(s);
        final repo = s.container.read(dashboardWidgetRepositoryProvider);
        for (final k in ['quickAdd', 'routine', 'tasks', 'rituals']) {
          await repo.update(builtinId(k), enabled: false);
        }
      });
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('dash-nothing')), findsOneWidget);
    });
  });
}
