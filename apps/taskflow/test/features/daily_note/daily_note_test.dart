/// Today's note (S-04, P15-T02): find or create the note titled with the local
/// date in a "Daily" folder, open the editor.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/features/daily_note/daily_note_link.dart';
import 'package:taskflow/src/features/daily_note/daily_note_service.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_screen.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 12));
    });

class _HiddenNotes extends ModuleSelectionNotifier {
  @override
  Future<ModuleSelection> build() async =>
      ModuleSelection.all.withEnabled(AppModule.notes, false);
}

final _day = LocalDate(2026, 11, 1);

Future<DailyNoteService> serviceOf(AppHarness h) async => DailyNoteService(
      h.container.read(noteRepositoryProvider),
      h.container.read(noteFolderRepositoryProvider),
    );

Future<void> settleAll(WidgetTester tester, AppHarness h) async {
  for (var i = 0; i < 4; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
}

void main() {
  group('the service', () {
    tw('creates the Daily folder and a note titled with the ISO date',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final service = await serviceOf(h);
      final out = await h.write(() => service.findOrCreate(_day));
      expect(out.created, isTrue);
      expect(out.note.title, '2026-11-01');
      expect(out.createdFolder?.name, 'Daily');
      expect(out.note.folderId, out.createdFolder!.id);
      expect(dailyNoteTitle(LocalDate(2026, 3, 9)), '2026-03-09');
    });

    tw('asking twice opens the same note and makes no second one',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final service = await serviceOf(h);
      final a = await h.write(() => service.findOrCreate(_day));
      final b = await h.write(() => service.findOrCreate(_day));
      expect(b.created, isFalse);
      expect(b.note.id, a.note.id);
      final notes = h.container.read(noteRepositoryProvider);
      final folders = h.container.read(noteFolderRepositoryProvider);
      expect(await h.write(() => notes.list()), hasLength(1));
      expect(await h.write(() => folders.list()), hasLength(1));
    });

    tw('two overlapping calls share one run', (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final service = await serviceOf(h);
      final both = await h.write(
        () => Future.wait([
          service.findOrCreate(_day),
          service.findOrCreate(_day),
        ]),
      );
      expect(both[0].note.id, both[1].note.id);
      final notes = h.container.read(noteRepositoryProvider);
      expect(await h.write(() => notes.list()), hasLength(1));
    });

    tw('another day is another note in the same folder', (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final service = await serviceOf(h);
      final a = await h.write(() => service.findOrCreate(_day));
      final b = await h.write(() => service.findOrCreate(_day.addDays(1)));
      expect(b.created, isTrue);
      expect(b.createdFolder, isNull);
      expect(b.note.folderId, a.note.folderId);
      expect(b.note.title, '2026-11-02');
    });

    tw('an existing Daily folder (any case) and a note in it are reused',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final folders = h.container.read(noteFolderRepositoryProvider);
      final notes = h.container.read(noteRepositoryProvider);
      final folder = await h.write(() => folders.create(name: 'daily'));
      final note = await h.write(
        () => notes.create(title: '2026-11-01', folderId: folder.id),
      );
      final service = await serviceOf(h);
      final out = await h.write(() => service.findOrCreate(_day));
      expect(out.created, isFalse);
      expect(out.note.id, note.id);
      expect(await h.write(() => folders.list()), hasLength(1));
    });

    tw('a note with the date as title outside Daily does not count',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final notes = h.container.read(noteRepositoryProvider);
      await h.write(() => notes.create(title: '2026-11-01'));
      final service = await serviceOf(h);
      final out = await h.write(() => service.findOrCreate(_day));
      expect(out.created, isTrue);
    });

    tw('undo of a create is guarded by the note staying as it was',
        (tester) async {
      final h = await pumpApp(tester, home: const SizedBox());
      final service = await serviceOf(h);
      final notes = h.container.read(noteRepositoryProvider);
      final folders = h.container.read(noteFolderRepositoryProvider);

      final first = await h.write(() => service.findOrCreate(_day));
      expect(await h.write(() => service.untouched(first)), isTrue);
      await h.write(() => service.undoCreate(first));
      expect(await h.write(() => notes.list()), isEmpty);
      expect(await h.write(() => folders.list()), isEmpty);

      final second = await h.write(() => service.findOrCreate(_day));
      await h.write(
        () => notes.saveBody(
          second.note.id,
          second.note.body,
          title: '2026-11-01 plans',
        ),
      );
      expect(await h.write(() => service.untouched(second)), isFalse);
    });
  });

  group('the route', () {
    tw('/daily opens today\'s note in the editor and offers Undo',
        (tester) async {
      final router = buildAppRouter(initialLocation: '/daily');
      addTearDown(router.dispose);
      final h = await pumpApp(tester, router: router);
      await settleAll(tester, h);
      final notes = h.container.read(noteRepositoryProvider);
      final all = await h.write(() => notes.list());
      expect(all, hasLength(1));
      expect(all.single.title, '2026-11-01');
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/notes/${all.single.id}',
      );
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      expectToast("Created today's note.", action: 'Undo');

      // Undo removes what the create made.
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await h.write(() => notes.list()), isEmpty);
    });

    tw('the second visit opens the same note without a create toast',
        (tester) async {
      final router = buildAppRouter(initialLocation: '/daily');
      addTearDown(router.dispose);
      final h = await pumpApp(tester, router: router);
      await settleAll(tester, h);
      final notes = h.container.read(noteRepositoryProvider);
      final id = (await h.write(() => notes.list())).single.id;
      await letToastsExpire(tester);

      router.go('/today');
      await settleAll(tester, h);
      router.go('/daily');
      await settleAll(tester, h);
      expect(await h.write(() => notes.list()), hasLength(1));
      expect(router.routerDelegate.currentConfiguration.uri.path, '/notes/$id');
      expectNoToast("Created today's note.");
    });

    tw('with the Notes module hidden /daily opens Today and creates nothing',
        (tester) async {
      final h = await pumpApp(
        tester,
        overrides: [moduleSelectionProvider.overrideWith(_HiddenNotes.new)],
        useApp: true,
      );
      await h.write(() => h.container.read(moduleSelectionProvider.future));
      final router = h.container.read(appRouterProvider);
      router.go('/daily');
      await settleAll(tester, h);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/today');
      final notes = h.container.read(noteRepositoryProvider);
      expect(await h.write(() => notes.list()), isEmpty);
    });
  });

  group('entry points', () {
    tw('Today shows a quiet link and it opens the note', (tester) async {
      final router = buildAppRouter(initialLocation: '/today');
      addTearDown(router.dispose);
      final h = await pumpApp(tester, router: router);
      await settleAll(tester, h);
      final link = find.byKey(const ValueKey('today-daily-note'));
      expect(link, findsOneWidget);
      expect(find.text("Today's note"), findsOneWidget);
      await tester.tap(link);
      await settleAll(tester, h);
      expect(find.byType(NoteEditorScreen), findsOneWidget);
    });

    tw('Today hides the link with the Notes module', (tester) async {
      final router = buildAppRouter(initialLocation: '/today');
      addTearDown(router.dispose);
      final h = await pumpApp(
        tester,
        router: router,
        overrides: [moduleSelectionProvider.overrideWith(_HiddenNotes.new)],
      );
      await settleAll(tester, h);
      expect(find.byKey(const ValueKey('today-daily-note')), findsNothing);
      expect(h.container.read(notesModuleShownProvider), isFalse);
    });

    tw('the palette offers the command, and not with Notes hidden',
        (tester) async {
      late AppLocalizations l10n;
      final h = await pumpApp(
        tester,
        home: Builder(builder: (context) {
          l10n = context.l10n;
          return const SizedBox();
        }),
        overrides: [moduleSelectionProvider.overrideWith(_HiddenNotes.new)],
      );
      final all = [
        for (final b in defaultPaletteCommandBuilders)
          for (final c in b(l10n)) c.id,
      ];
      expect(all, contains(PaletteCommandIds.goDailyNote));
      await h.write(() => h.container.read(moduleSelectionProvider.future));
      final shown = [
        for (final c in allPaletteCommands(h.container, l10n)) c.id,
      ];
      expect(shown, isNot(contains(PaletteCommandIds.goDailyNote)));
      expect(shown, contains(PaletteCommandIds.goLogbook));
    });

    test('the route is /daily and belongs to the Notes module', () {
      expect(const DailyNoteRoute().location, '/daily');
      expect(moduleForPath('/daily'), AppModule.notes);
    });
  });
}
