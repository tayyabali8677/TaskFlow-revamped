/// Saved views (S-12, P15-T03): named Tasks list settings kept on the device.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/tasks/task_list_state.dart';
import 'package:taskflow/src/features/tasks/view_mode.dart';
import 'package:taskflow/src/features/tasks/views/saved_view.dart';
import 'package:taskflow/src/features/tasks/views/saved_views_controller.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

SavedView view(
  String id,
  String name, {
  TasksViewMode mode = TasksViewMode.list,
  SmartView smart = SmartView.all,
  TaskSort sort = TaskSort.byDue,
  TaskGroupBy group = TaskGroupBy.none,
  String text = '',
  String? project,
  String? tag,
  Set<Priority> priorities = const {},
  Set<TaskStatus> statuses = const {},
}) =>
    SavedView(
      id: id,
      name: name,
      mode: mode,
      smartView: smart,
      sort: sort,
      groupBy: group,
      text: text,
      projectId: project,
      tagId: tag,
      priorities: priorities,
      statuses: statuses,
    );

/// Writes [views] to the device store before anything reads them.
Future<void> seedViews(AppHarness h, SavedViews views) => h.write(() async {
      final prefs = await h.container.read(preferenceStoreProvider.future);
      await prefs.set(savedViewsKey, views.encode());
    });

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 12));
    });

void main() {
  group('the stored format', () {
    test('round trips every field and carries a version', () {
      final all = SavedViews([
        view(
          'a',
          'Work',
          mode: TasksViewMode.board,
          smart: SmartView.upcoming,
          sort: const TaskSort(TaskSortField.priority, descending: true),
          group: TaskGroupBy.project,
          text: 'invoice',
          project: 'p1',
          tag: 't1',
          priorities: {Priority.high, Priority.veryHigh},
          statuses: {TaskStatus.inProgress},
        ),
        view('b', 'Plain'),
      ]);
      final json = jsonDecode(all.encode()) as Map<String, dynamic>;
      expect(json['v'], savedViewsVersion);
      final back = SavedViews.decode(all.encode());
      expect(back.views, hasLength(2));
      final w = back.views.first;
      expect(w.name, 'Work');
      expect(w.mode, TasksViewMode.board);
      expect(w.smartView, SmartView.upcoming);
      expect(w.sort, const TaskSort(TaskSortField.priority, descending: true));
      expect(w.groupBy, TaskGroupBy.project);
      expect(w.text, 'invoice');
      expect(w.projectId, 'p1');
      expect(w.tagId, 't1');
      expect(w.priorities, {Priority.high, Priority.veryHigh});
      expect(w.statuses, {TaskStatus.inProgress});
      expect(back.encode(), all.encode());
    });

    test('nothing, damage and strangers read as no views', () {
      for (final text in [
        null,
        '',
        '   ',
        'not json',
        '[]',
        '"x"',
        '{"v":1}',
        '{"v":1,"views":"no"}',
      ]) {
        expect(SavedViews.decode(text).isEmpty, isTrue, reason: '$text');
      }
    });

    test('an unusable entry is skipped, the rest still load', () {
      final text = jsonEncode({
        'v': 1,
        'views': [
          {'id': 'a', 'name': 'Good'},
          {'name': 'No id'},
          {'id': 'c'},
          {'id': 'd', 'name': '   '},
          'junk',
          {'id': 'a', 'name': 'Same id again'},
          {'id': 'e', 'name': 'Also good'},
        ],
      });
      expect(
        SavedViews.decode(text).views.map((v) => v.name),
        ['Good', 'Also good'],
      );
    });

    test('unknown values fall back to defaults; unknown fields are ignored',
        () {
      final text = jsonEncode({
        'v': 99,
        'future': {'x': 1},
        'views': [
          {
            'id': 'a',
            'name': 'Newer',
            'mode': 'hologram',
            'view': 'someday-ish',
            'sort': 'mood',
            'group': 'planet',
            'priorities': ['high', 'galactic', 7],
            'statuses': 'nope',
            'extra': true,
          },
        ],
      });
      final v = SavedViews.decode(text).views.single;
      expect(v.mode, TasksViewMode.list);
      expect(v.smartView, SmartView.all);
      expect(v.sort, TaskSort.byDue);
      expect(v.groupBy, TaskGroupBy.none);
      expect(v.priorities, {Priority.high});
      expect(v.statuses, isEmpty);
    });

    test('a long name is cut and the list is capped when read', () {
      final text = jsonEncode({
        'v': 1,
        'views': [
          {'id': 'long', 'name': 'x' * 100},
          for (var i = 0; i < 40; i++) {'id': 'v$i', 'name': 'View $i'},
        ],
      });
      final read = SavedViews.decode(text);
      expect(read.views, hasLength(savedViewsMax));
      expect(read.views.first.name.length, savedViewNameMax);
    });
  });

  group('names', () {
    final views = SavedViews([view('a', 'Work'), view('b', 'Home')]);

    test('empty, too long, repeated (any case, trimmed) and full are refused',
        () {
      expect(views.checkName('  '), SavedViewNameCheck.empty);
      expect(views.checkName('x' * 41), SavedViewNameCheck.tooLong);
      expect(views.checkName('x' * 40), SavedViewNameCheck.ok);
      expect(views.checkName('work'), SavedViewNameCheck.duplicate);
      expect(views.checkName(' WORK '), SavedViewNameCheck.duplicate);
      expect(views.checkName('Errands'), SavedViewNameCheck.ok);
      final full = SavedViews([
        for (var i = 0; i < savedViewsMax; i++) view('v$i', 'View $i'),
      ]);
      expect(full.checkName('One more'), SavedViewNameCheck.full);
      // Renaming one of a full list is fine.
      expect(full.checkName('Renamed', exceptId: 'v3'), SavedViewNameCheck.ok);
    });

    test(
        'renaming a view to its own name, or its own name in other case, is ok',
        () {
      expect(views.checkName('Work', exceptId: 'a'), SavedViewNameCheck.ok);
      expect(views.checkName('WORK', exceptId: 'a'), SavedViewNameCheck.ok);
      expect(
          views.checkName('home', exceptId: 'a'), SavedViewNameCheck.duplicate);
    });
  });

  group('resolving against what exists', () {
    test('a deleted project or tag falls back to no filter for that part', () {
      final v = view('a', 'Work', project: 'gone', tag: 'kept', text: 'x');
      final r = resolveSavedView(v, projectIds: {'p'}, tagIds: {'kept'});
      expect(r.missingProject, isTrue);
      expect(r.missingTag, isFalse);
      expect(r.view.projectId, isNull);
      expect(r.view.tagId, 'kept');
      expect(r.view.text, 'x');
      final both = resolveSavedView(v, projectIds: {}, tagIds: {});
      expect(both.missingProject && both.missingTag, isTrue);
      expect(both.view.filters.projectId, isNull);
      expect(both.view.filters.tagId, isNull);
      final none = resolveSavedView(
        view('b', 'Plain'),
        projectIds: {},
        tagIds: {},
      );
      expect(none.hasMissing, isFalse);
    });
  });

  group('in the app', () {
    Future<AppHarness> openTasks(
      WidgetTester tester, {
      bool android = true,
      Future<void> Function(AppHarness h)? before,
    }) async {
      final router = buildAppRouter(initialLocation: '/tasks');
      addTearDown(router.dispose);
      final h = await pumpApp(
        tester,
        router: router,
        platform: android ? TfPlatformKind.android : TfPlatformKind.desktop,
        size: android ? const Size(412, 915) : const Size(1280, 800),
        seed: (s) async => s.world(),
      );
      for (var i = 0; i < 3; i++) {
        await h.settle();
        await tester.pumpAndSettle();
      }
      if (before != null) await before(h);
      return h;
    }

    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('tasks-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saved views'));
      await tester.pumpAndSettle();
    }

    Future<String?> stored(AppHarness h) async {
      final text = await h.tester.runAsync<String?>(() async {
        final prefs = await h.container.read(preferenceStoreProvider.future);
        return prefs.get(savedViewsKey);
      });
      return text;
    }

    Future<void> nameIt(WidgetTester tester, String name) async {
      await tester.enterText(find.byType(EditableText).last, name);
      await tester.pump();
      await tester.tap(find.widgetWithText(TfButton, 'Save').last);
      await tester.pumpAndSettle();
    }

    tw('the sheet teaches the idea when there are none', (tester) async {
      await openTasks(tester);
      await openSheet(tester);
      expect(find.text('No saved views yet'), findsOneWidget);
      expect(find.textContaining('stay on this device'), findsOneWidget);
    });

    tw('the rows and the Save button line up with the sheet title',
        (tester) async {
      final h = await openTasks(tester);
      await seedViews(
          h,
          SavedViews([
            view('a', 'A long view name', text: 'a search that is long'),
            view('b', 'Short'),
          ]));
      await openSheet(tester);
      final title = tester.getTopLeft(find.text('Saved views').last).dx;
      expect(title, greaterThan(0), reason: 'the sheet body is inset');
      expect(tester.getTopLeft(find.byKey(const ValueKey('sview-save'))).dx,
          title);
      expect(tester.getTopLeft(find.text('A long view name')).dx, title);
      expect(tester.getTopLeft(find.text('Short')).dx, title,
          reason: 'a short row is not centred');
    });

    tw('save, then apply restores the filters, sort and grouping',
        (tester) async {
      final h = await openTasks(tester);
      // Set the list up: Board mode, high priority, sorted by title.
      final prefs = h.container.read(taskListPrefsProvider.notifier);
      prefs
        ..setMode(TasksViewMode.board)
        ..setSort(const TaskSort(TaskSortField.title))
        ..setGroupBy(TaskGroupBy.priority);
      h.container
          .read(taskListFiltersProvider.notifier)
          .update((f) => f.copyWith(priorities: {Priority.high}, text: 'a'));
      for (var i = 0; i < 3; i++) {
        await h.settle();
        await tester.pumpAndSettle();
      }

      await openSheet(tester);
      await tester.tap(find.widgetWithText(TfButton, 'Save current view'));
      await tester.pumpAndSettle();
      await nameIt(tester, 'High ones');
      await h.settle();
      expect(find.text('High ones'), findsOneWidget);
      expectToast('Saved view “High ones”.');
      await letToastsExpire(tester);
      final json = jsonDecode((await stored(h))!) as Map<String, dynamic>;
      expect(json['v'], 1);
      final saved = SavedViews.decode(await stored(h)).views.single;
      expect(saved.name, 'High ones');

      // Change everything, then apply.
      prefs
        ..setMode(TasksViewMode.list)
        ..setSort(TaskSort.manual)
        ..setGroupBy(TaskGroupBy.none);
      h.container.read(taskListFiltersProvider.notifier).clear();
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('sview-${saved.id}')));
      await tester.pumpAndSettle();
      await h.settle();
      final now = h.container.read(taskListPrefsProvider).requireValue;
      final filters = h.container.read(taskListFiltersProvider);
      expect(now.mode, TasksViewMode.board);
      expect(now.sort, const TaskSort(TaskSortField.title));
      expect(now.groupBy, TaskGroupBy.priority);
      expect(filters.priorities, {Priority.high});
      expect(filters.text, 'a');
    });

    tw('a name already used is refused with a message and nothing is saved',
        (tester) async {
      final h = await openTasks(tester);
      await openSheet(tester);
      await tester.tap(find.widgetWithText(TfButton, 'Save current view'));
      await tester.pumpAndSettle();
      await nameIt(tester, 'Work');
      await h.settle();
      await tester.tap(find.byKey(const ValueKey('sview-save')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last, ' work ');
      await tester.tap(find.widgetWithText(TfButton, 'Save').last);
      await tester.pumpAndSettle();
      expect(
          find.text('A view with that name already exists.'), findsOneWidget);
      // The dialog stays open; cancelling leaves exactly one view.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      final read = SavedViews.decode(await stored(h));
      expect(read.views, hasLength(1));
    });

    tw('an empty name is refused', (tester) async {
      await openTasks(tester);
      await openSheet(tester);
      await tester.tap(find.widgetWithText(TfButton, 'Save current view'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfButton, 'Save').last);
      await tester.pumpAndSettle();
      expect(find.text('Give the view a name.'), findsOneWidget);
    });

    tw('rename keeps the settings; delete offers an Undo', (tester) async {
      final h = await openTasks(tester);
      await seedViews(
          h,
          SavedViews([
            view('a', 'Work', priorities: {Priority.high}),
            view('b', 'Home'),
          ]));
      await openSheet(tester);

      await tester.tap(find.byKey(const ValueKey('sview-more-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last, 'Office');
      await tester.tap(find.widgetWithText(TfButton, 'Rename').last);
      await tester.pumpAndSettle();
      await h.settle();
      final renamed = SavedViews.decode(await stored(h));
      expect(renamed.views.map((v) => v.name), ['Office', 'Home']);
      expect(renamed.views.first.priorities, {Priority.high});

      await tester.tap(find.byKey(const ValueKey('sview-more-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(SavedViews.decode(await stored(h)).views.map((v) => v.id), ['b']);
      expectToast('Deleted view “Office”.', action: 'Undo');

      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(SavedViews.decode(await stored(h)).views.map((v) => v.id),
          ['a', 'b']);
    });

    tw('Undo declines when the name was taken in the meantime', (tester) async {
      final h = await openTasks(tester);
      await seedViews(h, SavedViews([view('a', 'Work')]));
      final ctl = h.container.read(savedViewsProvider.notifier);
      final gone = await h.write(() => ctl.delete('a'));
      await h.write(() => ctl.save(
            'Work',
            prefs: h.container.read(taskListPrefsProvider).requireValue,
            filters: const TaskListFilters(),
          ));
      final restored = await h.write(() => ctl.restore(gone!.view, gone.index));
      expect(restored, isFalse);
      expect(
        h.container.read(savedViewsProvider).requireValue.views,
        hasLength(1),
      );
    });

    tw('at the limit the Save button is off and says why', (tester) async {
      final h = await openTasks(tester);
      await seedViews(
          h,
          SavedViews([
            for (var i = 0; i < savedViewsMax; i++) view('v$i', 'View $i'),
          ]));
      await openSheet(tester);
      expect(
        find.textContaining('up to $savedViewsMax saved views'),
        findsOneWidget,
      );
      final save = tester.widget<TfButton>(
        find.byKey(const ValueKey('sview-save')),
      );
      expect(save.onPressed, isNull);
      // The controller refuses too.
      final out = await h.write(
        () => h.container.read(savedViewsProvider.notifier).save(
              'Extra',
              prefs: h.container.read(taskListPrefsProvider).requireValue,
              filters: const TaskListFilters(),
            ),
      );
      expect(out.check, SavedViewNameCheck.full);
      expect(out.view, isNull);
    });

    tw('a view naming a deleted project and tag applies without them and says so',
        (tester) async {
      final h = await openTasks(tester);
      await seedViews(
          h,
          SavedViews([
            view(
              'a',
              'Old work',
              project: 'ghost-project',
              tag: 'ghost-tag',
              priorities: {Priority.low},
            ),
          ]));
      await openSheet(tester);
      expect(find.textContaining('Project: deleted'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sview-a')));
      await tester.pumpAndSettle();
      await h.settle();
      final f = h.container.read(taskListFiltersProvider);
      expect(f.projectId, isNull);
      expect(f.tagId, isNull);
      expect(f.priorities, {Priority.low});
      expectToast(
        'Applied “Old work”. Its project and tag no longer exist, so those '
        'filters were left out.',
      );
    });

    tw('views survive a restart of the list state (read back from the device)',
        (tester) async {
      final h = await openTasks(tester);
      final ctl = h.container.read(savedViewsProvider.notifier);
      await h.write(() => ctl.save(
            'Kept',
            prefs: h.container.read(taskListPrefsProvider).requireValue,
            filters: const TaskListFilters(),
          ));
      h.container.invalidate(savedViewsProvider);
      final again = await h.write(
        () => h.container.read(savedViewsProvider.future),
      );
      expect(again.views.single.name, 'Kept');
    });

    tw('the Filters sheet lists Saved views and opens it', (tester) async {
      await openTasks(tester);
      await tester.tap(find.byKey(const ValueKey('tasks-filters-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saved views'));
      await tester.pumpAndSettle();
      expect(find.text('No saved views yet'), findsOneWidget);
    });

    tw('on desktop the header menu reaches Saved views, Schedule and Logbook',
        (tester) async {
      await openTasks(tester, android: false);
      await tester.tap(find.byKey(const ValueKey('tasks-more-desktop')));
      await tester.pumpAndSettle();
      expect(find.text('Schedule'), findsOneWidget);
      expect(find.text('Logbook'), findsOneWidget);
      await tester.tap(find.text('Saved views'));
      await tester.pumpAndSettle();
      expect(find.text('No saved views yet'), findsOneWidget);
    });

    tw('the overflow menu also reaches the Logbook and the Schedule',
        (tester) async {
      await openTasks(tester);
      await tester.tap(find.byKey(const ValueKey('tasks-more')));
      await tester.pumpAndSettle();
      expect(find.text('Logbook'), findsOneWidget);
      expect(find.text('Schedule'), findsOneWidget);
      await tester.tap(find.text('Logbook'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('logbook')), findsWidgets);
    });

    tw('the palette offers Saved views', (tester) async {
      late AppLocalizations l10n;
      await pumpApp(
        tester,
        home: Builder(builder: (context) {
          l10n = context.l10n;
          return const SizedBox();
        }),
      );
      final ids = [
        for (final b in defaultPaletteCommandBuilders)
          for (final c in b(l10n)) c.id,
      ];
      expect(
          ids,
          containsAll([
            PaletteCommandIds.openSavedViews,
            PaletteCommandIds.goLogbook,
            PaletteCommandIds.goSchedule,
            PaletteCommandIds.goDailyNote,
          ]));
    });

    tw('360 px at 2x text in Urdu does not overflow', (tester) async {
      testLocale = const Locale('ur');
      addTearDown(() => testLocale = null);
      final router = buildAppRouter(initialLocation: '/tasks');
      addTearDown(router.dispose);
      final h = await pumpApp(
        tester,
        router: router,
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
        textScale: 2,
        seed: (s) async => s.world(),
      );
      await seedViews(
          h,
          SavedViews([
            view(
              'a',
              'A long saved view name that wraps',
              priorities: {Priority.high, Priority.low},
              text: 'some search words',
            ),
          ]));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tasks-more')));
      await tester.pumpAndSettle();
      // The overflow menu is open; the layout took the big text.
      expect(tester.takeException(), isNull);
    });
  });
}
