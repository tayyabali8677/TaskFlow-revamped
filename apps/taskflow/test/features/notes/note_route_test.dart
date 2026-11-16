/// Routes to notes: the typed locations, the `taskflow://note/<id>` link and
/// the real route tree opening the editor and coming back to the list.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_screen.dart';
import 'package:taskflow/src/features/notes/notes_screen.dart';
import 'package:taskflow/src/notifications/notification_link.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart';

import '../../support/back_finder.dart';
import '../../support/pump_app.dart';

void main() {
  group('typed locations', () {
    test('notes, one note, reading and templates', () {
      expect(const NotesRoute().location, '/notes');
      expect(const NotesRoute(folderId: 'f 1').location, '/notes?folder=f+1');
      expect(const NoteDetailRoute('abc').location, '/notes/abc');
      expect(const ReadingRoute().location, '/reading');
      expect(const TemplatesRoute().location, '/templates');
      expect(
        const TemplatesRoute(kind: TemplateKind.project).location,
        '/templates?kind=project',
      );
    });

    test('taskflow://note/<id> opens the editor route', () {
      expect(
        NotificationLink.tryParse('taskflow://note/abc')?.location,
        '/notes/abc',
      );
      expect(NotificationLink.tryParse('taskflow://note'), isNull);
      expect(NotificationLink.tryParse('taskflow://note/'), isNull);
    });
  });

  group('the real route tree', () {
    testWidgets('/notes/<id> opens the editor and Back returns to the list', (
      tester,
    ) async {
      final router = buildAppRouter(initialLocation: '/notes');
      addTearDown(router.dispose);
      late String id;
      final h = await pumpApp(
        tester,
        router: router,
        seed: (s) async {
          final n = await s.container
              .read(noteRepositoryProvider)
              .create(title: 'Deep');
          id = n.id;
        },
      );
      for (var i = 0; i < 4; i++) {
        await h.settle();
        await tester.pumpAndSettle();
      }
      expect(find.byType(NotesScreen), findsOneWidget);
      router.go('/notes/$id');
      for (var i = 0; i < 4; i++) {
        await h.settle();
        await tester.pumpAndSettle();
      }
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('editor-title')), findsOneWidget);
      await tester.tap(findBackArrow('Back to notes'));
      for (var i = 0; i < 4; i++) {
        await h.settle();
        await tester.pumpAndSettle();
      }
      expect(find.byType(NotesScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });

    testWidgets('a link to a note that does not exist says so', (tester) async {
      final router = buildAppRouter(initialLocation: '/notes/ghost');
      addTearDown(router.dispose);
      final h = await pumpApp(tester, router: router);
      for (var i = 0; i < 4; i++) {
        await h.settle();
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('editor-gone')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });
  });
}
