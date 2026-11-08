/// The reading list (S-57) on real data: the grouped list and the queue
/// totals, the filters, the form (a doubtful link is kept and flagged, never
/// rejected), mark read with a rating, move, open a link, convert to a task
/// (once), delete, a guarded Undo for each, the Android swipe, the empty,
/// loading and error states, keyboard operation and the layout at 360 px and
/// 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/url_opener.dart';
import 'package:taskflow/src/features/reading/reading_providers.dart';
import 'package:taskflow/src/features/reading/reading_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

class _Opener implements UrlOpener {
  final List<Uri> opened = [];
  bool result = true;

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return result;
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

ReadingRepository _repo(AppHarness h) =>
    h.container.read(readingRepositoryProvider);

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Future<void> Function(ReadingRepository repo)? seed,
  List<Override> overrides = const [],
  _Opener? opener,
}) async {
  final h = await pumpApp(
    tester,
    home: const ReadingScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: [
      if (opener != null) urlOpenerProvider.overrideWithValue(opener),
      ...overrides,
    ],
    seed: seed == null
        ? null
        : (s) => seed(s.container.read(readingRepositoryProvider)),
  );
  for (var i = 0; i < 6; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

Finder _menuButton(String title) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == 'Actions for $title',
    );

Future<void> _menu(WidgetTester tester, String title, String item) async {
  await tester.tap(_menuButton(title).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(
    find
        .descendant(
          of: find.bySemanticsLabel(label),
          matching: find.byType(EditableText),
        )
        .first,
    text,
  );
  await tester.pump();
}

Future<void> _seedMixed(ReadingRepository repo) async {
  await repo.create(
    title: 'Long essay',
    url: 'https://example.com/essay',
    estMinutes: 90,
    priority: Priority.high,
  );
  await repo.create(title: 'Short post', estMinutes: 15);
  final reading = await repo.create(title: 'Book in progress');
  await repo.setStatus(reading.id, ReadingStatus.reading);
  final done = await repo.create(title: 'Finished paper');
  await repo.markRead(done.id, rating: 4);
}

void main() {
  group('the list', () {
    testWidgets('groups by status and totals the time left', (tester) async {
      await _open(tester, seed: _seedMixed);
      expect(find.text('Long essay'), findsOneWidget);
      expect(find.text('Finished paper'), findsOneWidget);
      // Two to read and one reading are open; 105 minutes are estimated and
      // one open item has no estimate.
      expect(
        find.text('3 items to read · about 1 h 45 min · 1 has no estimate'),
        findsOneWidget,
      );
      final reading = tester.getTopLeft(find.text('Book in progress')).dy;
      final toRead = tester.getTopLeft(find.text('Long essay')).dy;
      final read = tester.getTopLeft(find.text('Finished paper')).dy;
      expect(reading, lessThan(toRead));
      expect(toRead, lessThan(read));
      expect(find.text('Rated 4 of 5'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a status chip filters and shows its count', (tester) async {
      await _open(tester, seed: _seedMixed);
      expect(find.text('To read 2'), findsOneWidget);
      await tester.tap(find.text('Read 1'));
      await tester.pumpAndSettle();
      expect(find.text('Finished paper'), findsOneWidget);
      expect(find.text('Long essay'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('filter by priority', (tester) async {
      await _open(tester, seed: _seedMixed);
      await tester.tap(find.text('Any priority').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('High').last);
      await tester.pumpAndSettle();
      expect(find.text('Long essay'), findsOneWidget);
      expect(find.text('Short post'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('filter by tag', (tester) async {
      final h = await _open(tester, seed: _seedMixed);
      final tags = h.container.read(tagRepositoryProvider);
      final tag = await h.write(() => tags.create(name: 'Science'));
      final all = await h.write(() => _repo(h).list());
      final paper = all.firstWhere((i) => i.title == 'Finished paper');
      await h.write(() => _repo(h).setTags(paper.id, {tag.id}));
      await tester.tap(find.text('All tags').first);
      await tester.pumpAndSettle();
      // The option is in the filter row, above the list that holds the chip.
      await tester.tap(find.text('Science').first);
      await tester.pumpAndSettle();
      expect(find.text('Finished paper'), findsOneWidget);
      expect(find.text('Long essay'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('filters that match nothing say so and clear', (tester) async {
      await _open(tester, seed: _seedMixed);
      await tester.tap(find.text('Dropped 0'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reading-no-results')), findsOneWidget);
      expect(find.byKey(const ValueKey('reading-empty')), findsNothing);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Long essay'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('the form', () {
    testWidgets('adds an item', (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Add an item').first);
      await tester.pumpAndSettle();
      await _type(tester, 'Title', 'Dune');
      await _type(tester, 'Minutes to read', '600');
      await tester.tap(find.text('Add item'));
      await tester.pumpAndSettle();
      await h.settle();
      final all = await h.write(() => _repo(h).list());
      expect(all.single.title, 'Dune');
      expect(all.single.estMinutes, 600);
      await _unmount(tester);
    });

    testWidgets('a title is required and minutes must be a number',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Add an item').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add item'));
      await tester.pumpAndSettle();
      expect(find.text('Give the item a title.'), findsOneWidget);
      await _type(tester, 'Title', 'X');
      await _type(tester, 'Minutes to read', '0');
      await tester.tap(find.text('Add item'));
      await tester.pumpAndSettle();
      expect(find.textContaining('whole number of minutes'), findsOneWidget);
      expect(await h.write(() => _repo(h).list()), isEmpty);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await _unmount(tester);
    });

    testWidgets('a doubtful link is saved as typed and flagged, not rejected',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Add an item').first);
      await tester.pumpAndSettle();
      await _type(tester, 'Title', 'Odd');
      await _type(tester, 'Link', 'not a link');
      expect(
        find.text(
            'This does not look like a web address. It is saved as typed.'),
        findsWidgets,
      );
      await tester.tap(find.text('Add item'));
      await tester.pumpAndSettle();
      await h.settle();
      final all = await h.write(() => _repo(h).list());
      expect(all.single.url, 'not a link');
      expect(
        find.byKey(ValueKey('reading-flag-${all.single.id}')),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('a link that only lacks https:// offers to add it',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Add an item').first);
      await tester.pumpAndSettle();
      await _type(tester, 'Title', 'Site');
      await _type(tester, 'Link', 'example.com/post');
      await tester.tap(find.text('Add https://'));
      await tester.pump();
      await tester.tap(find.text('Add item'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(
        (await h.write(() => _repo(h).list())).single.url,
        'https://example.com/post',
      );
      await _unmount(tester);
    });

    testWidgets('editing writes only what changed', (tester) async {
      final h = await _open(tester, seed: (r) async {
        await r.create(
          title: 'Essay',
          url: 'https://example.com',
          estMinutes: 20,
        );
      });
      final before = (await h.write(() => _repo(h).list())).single;
      await _menu(tester, 'Essay', 'Edit');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await h.settle();
      final same = (await h.write(() => _repo(h).list())).single;
      expect(same.hlc, before.hlc, reason: 'nothing changed, nothing written');
      await _menu(tester, 'Essay', 'Edit');
      await _type(tester, 'Minutes to read', '45');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await h.settle();
      final after = (await h.write(() => _repo(h).list())).single;
      expect(after.estMinutes, 45);
      expect(after.title, 'Essay');
      await _unmount(tester);
    });
  });

  group('actions', () {
    testWidgets('mark read asks for a rating; Undo puts the status back',
        (tester) async {
      final h = await _open(tester, seed: (r) async {
        await r.create(title: 'Essay');
      });
      await _menu(tester, 'Essay', 'Mark as read');
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as read').last);
      await tester.pumpAndSettle();
      await h.settle();
      var item = (await h.write(() => _repo(h).list())).single;
      expect(item.status, 'read');
      expect(item.rating, 4);
      expectToast('Moved to Read.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      item = (await h.write(() => _repo(h).list())).single;
      expect(item.status, 'to_read');
      expect(item.rating, isNull);
      await _unmount(tester);
    });

    testWidgets('cancelling the rating leaves the item alone', (tester) async {
      final h = await _open(tester, seed: (r) async {
        await r.create(title: 'Essay');
      });
      await _menu(tester, 'Essay', 'Mark as read');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        (await h.write(() => _repo(h).list())).single.status,
        'to_read',
      );
      await _unmount(tester);
    });

    testWidgets('Undo is refused when the item changed since', (tester) async {
      final h = await _open(tester, seed: (r) async {
        await r.create(title: 'Essay');
      });
      await _menu(tester, 'Essay', 'Move to Reading');
      final id = (await h.write(() => _repo(h).list())).single.id;
      // Another edit lands before Undo is pressed.
      await h.write(() => _repo(h).update(id, estMinutes: const Value(30)));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(
        (await h.write(() => _repo(h).list())).single.status,
        'reading',
        reason: 'the newer change is not overwritten',
      );
      await _unmount(tester);
    });

    testWidgets('open link adds https:// and uses the opener', (tester) async {
      final opener = _Opener();
      await _open(tester, opener: opener, seed: (r) async {
        await r.create(title: 'Essay', url: 'example.com/post');
      });
      await tester.tap(find.bySemanticsLabel('Open the link for Essay').first);
      await tester.pumpAndSettle();
      expect(opener.opened.single.toString(), 'https://example.com/post');
      await _unmount(tester);
    });

    testWidgets('a link that cannot be opened says so', (tester) async {
      final opener = _Opener()..result = false;
      await _open(tester, opener: opener, seed: (r) async {
        await r.create(title: 'Essay', url: 'https://example.com');
      });
      await tester.tap(find.bySemanticsLabel('Open the link for Essay').first);
      await tester.pumpAndSettle();
      expectToast('The link could not be opened.');
      await _unmount(tester);
    });

    testWidgets('an invalid link has no open button', (tester) async {
      await _open(tester, seed: (r) async {
        await r.create(title: 'Odd', url: 'javascript:alert(1)');
      });
      expect(find.bySemanticsLabel('Open the link for Odd'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('make a task once; the second time opens the same task',
        (tester) async {
      final h = await _open(tester, seed: (r) async {
        await r.create(title: 'Essay', estMinutes: 30);
      });
      await _menu(tester, 'Essay', 'Make a task');
      await h.settle();
      expectToast('Task created from Essay.', action: 'Open task');
      final tasks = h.container.read(taskRepositoryProvider);
      expect(
        await h.write(() => tasks.search('Essay')),
        hasLength(1),
      );
      await letToastsExpire(tester);
      // The menu now offers the task, not another conversion.
      await tester.tap(_menuButton('Essay').first);
      await tester.pumpAndSettle();
      expect(find.text('Make a task'), findsNothing);
      expect(find.text('Open the task'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await _unmount(tester);
    });

    testWidgets('delete can be undone', (tester) async {
      final h = await _open(tester, seed: (r) async {
        await r.create(title: 'Essay');
      });
      await _menu(tester, 'Essay', 'Delete');
      await h.settle();
      expect(await h.write(() => _repo(h).list()), isEmpty);
      expectToast('Item deleted.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await h.write(() => _repo(h).list()), hasLength(1));
      await _unmount(tester);
    });

    testWidgets('on Android a swipe drops an item, and Undo restores it',
        (tester) async {
      final h = await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(400, 800),
        seed: (r) async {
          await r.create(title: 'Essay');
        },
      );
      await tester.drag(find.text('Essay'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await h.settle();
      expect(
        (await h.write(() => _repo(h).list())).single.status,
        'abandoned',
      );
      expectToast('Moved to Dropped.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(
        (await h.write(() => _repo(h).list())).single.status,
        'to_read',
      );
      await _unmount(tester);
    });
  });

  group('empty, loading and error', () {
    testWidgets('empty explains and offers the first item', (tester) async {
      final h = await _open(tester);
      expect(find.byKey(const ValueKey('reading-empty')), findsOneWidget);
      await tester.tap(find.text('Add your first item'));
      await tester.pumpAndSettle();
      await _type(tester, 'Title', 'First');
      await tester.tap(find.text('Add item'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await h.write(() => _repo(h).list()), hasLength(1));
      await _unmount(tester);
    });

    testWidgets('loading shows a skeleton', (tester) async {
      final never = Completer<List<ReadingItemRow>>();
      await pumpApp(
        tester,
        home: const ReadingScreen(),
        overrides: [
          readingItemsProvider.overrideWith(
            (ref, view) =>
                Stream<List<ReadingItemRow>>.fromFuture(never.future),
          ),
        ],
      );
      expect(find.byKey(const ValueKey('reading-loading')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text',
        (tester) async {
      var attempts = 0;
      await pumpApp(
        tester,
        home: const ReadingScreen(),
        overrides: [
          readingItemsProvider.overrideWith((ref, view) {
            attempts++;
            return Stream<List<ReadingItemRow>>.error(StateError('db is gone'));
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('The reading list could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });

    testWidgets('totals that fail leave the items visible', (tester) async {
      await pumpApp(
        tester,
        home: const ReadingScreen(),
        overrides: [
          readingQueueProvider.overrideWith(
            (ref) => Future<ReadingQueue>.error(StateError('x')),
          ),
        ],
        seed: (s) async {
          await s.container
              .read(readingRepositoryProvider)
              .create(title: 'Survivor');
        },
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Survivor'), findsOneWidget);
      expect(find.text('The totals could not be read.'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('keyboard', () {
    testWidgets('Tab reaches the row actions and Enter opens the menu',
        (tester) async {
      await _open(tester, seed: (r) async {
        await r.create(title: 'Essay');
      });
      for (var i = 0; i < 30; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focus = FocusManager.instance.primaryFocus;
        if (focus?.context != null &&
            find
                .ancestor(
                  of: find.byWidget(focus!.context!.widget),
                  matching: _menuButton('Essay'),
                )
                .evaluate()
                .isNotEmpty) {
          break;
        }
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsWidgets);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await _unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('360 px wide at 2x text, ${platform.name}', (tester) async {
        await _open(
          tester,
          platform: platform,
          size: const Size(360, 740),
          textScale: 2,
          seed: (r) async {
            await _seedMixed(r);
            await r.create(
              title: 'A very long title that has to wrap over several lines',
              url: 'not a link',
            );
          },
        );
        for (var i = 0; i < 3; i++) {
          await tester.drag(find.byKey(const ValueKey('reading-list')),
              const Offset(0, -300));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.ensureVisible(find.text('Add an item').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add an item').first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await _unmount(tester);
      });
    }
  });
}
