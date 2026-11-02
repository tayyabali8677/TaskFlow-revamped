/// Quick capture with parse chips (P3-T12): type free text and chips show the
/// date, time, estimate, priority, project, tags, category and repeat phrase
/// found in it; each can be confirmed or rejected; the saved task gets the
/// fields in one transaction and its title is never empty.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Widget _page() => Consumer(
      builder: (context, ref, _) => Center(
        child: TextButton(
          onPressed: () => launchCapture(
            context,
            ref,
            asSheet: ref.read(platformKindProvider) == TfPlatformKind.android,
          ),
          child: const Text('open capture'),
        ),
      ),
    );

Future<AppHarness> open(
  WidgetTester tester, {
  Future<void> Function(Seeder)? seed,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
}) async {
  final h = await pumpApp(
    tester,
    home: _page(),
    seed: seed,
    platform: platform,
    size: size,
    textScale: textScale,
  );
  await tester.tap(find.text('open capture'));
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
  return h;
}

/// Ends the test with the tree unmounted, so no live Drift stream is left
/// running, and lets the toast timers run out.
void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const ValueKey('capture-title')), text);
  await tester.pump();
}

Future<void> submit(WidgetTester tester, AppHarness h) async {
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
}

/// Presses Add (after a chip was clicked the keyboard is on the chip, not on
/// the field, so Enter would not submit).
Future<void> pressAdd(WidgetTester tester, AppHarness h) async {
  await tester.tap(find.byKey(const ValueKey('capture-add')));
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
}

Finder get chipFinder => find.byType(TfParsedTokenChip);

List<TfParsedTokenChip> chips(WidgetTester tester) =>
    tester.widgetList<TfParsedTokenChip>(chipFinder).toList();

TfParsedTokenChip chipFor(WidgetTester tester, TfTokenType type) =>
    chips(tester).firstWhere((c) => c.type == type);

Finder chipOf(TfTokenType type) => find.byWidgetPredicate(
      (w) => w is TfParsedTokenChip && w.type == type,
    );

Future<void> reject(WidgetTester tester, TfTokenType type) async {
  await tester.tap(find.descendant(
    of: chipOf(type),
    matching: find.byIcon(TfIcons.close),
  ));
  await tester.pump();
}

Future<List<TaskRow>> allTasks(AppHarness h) => h.write(() async {
      final out = <TaskRow>[...await h.tasks.listForProject(null)];
      for (final p in await h.projects.watchAll().first) {
        out.addAll(await h.tasks.listForProject(p.id));
      }
      return out;
    });

Future<TaskRow> theTask(AppHarness h) async {
  final rows = await allTasks(h);
  expect(rows, hasLength(1), reason: 'exactly one task was made');
  return rows.single;
}

void main() {
  group('chips follow the text', () {
    tw('they appear and disappear as it changes', (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk');
      expect(chipFinder, findsNothing);
      expect(find.byKey(const ValueKey('capture-parsed')), findsNothing);

      await type(tester, 'Buy milk tomorrow');
      expect(chips(tester), hasLength(1));
      expect(chips(tester).single.type, TfTokenType.date);
      expect(chips(tester).single.label, 'Tomorrow');
      expect(chips(tester).single.state, TfTokenState.detected);

      await type(tester, 'Buy milk tomorrow p1');
      expect(
        chips(tester).map((c) => c.type),
        [TfTokenType.date, TfTokenType.priority],
      );

      await type(tester, 'Buy milk');
      expect(chipFinder, findsNothing);
      await h.dispose();
    });

    tw('each kind of token has its chip', (tester) async {
      final h = await open(tester, seed: (s) async {
        await s.project('Launch');
      });
      await type(
        tester,
        'Call Sam tomorrow at 4pm p2 +Launch @phone #health ~30m '
        'every weekday',
      );
      final byType = {for (final c in chips(tester)) c.type: c};
      expect(
          byType.keys,
          containsAll(<TfTokenType>[
            TfTokenType.date,
            TfTokenType.time,
            TfTokenType.priority,
            TfTokenType.project,
            TfTokenType.tag,
            TfTokenType.estimate,
            TfTokenType.recurrence,
          ]));
      expect(byType[TfTokenType.project]!.label, 'Launch');
      expect(byType[TfTokenType.estimate]!.label, '30m');
      expect(byType[TfTokenType.priority]!.label, 'High');
      expect(byType[TfTokenType.recurrence]!.label, 'Every weekday');
      expect(chips(tester).map((c) => c.label), contains('@phone'));
      expect(chips(tester).map((c) => c.label), contains('#health'));
      await h.dispose();
    });

    tw('the words themselves are marked in the text', (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk tomorrow');
      final state = tester.state<EditableTextState>(
        find.descendant(
          of: find.byKey(const ValueKey('capture-title')),
          matching: find.byType(EditableText),
        ),
      );
      final span = state.buildTextSpan();
      TextSpan? marked;
      void walk(InlineSpan s) {
        if (s is TextSpan) {
          if (s.text == 'tomorrow' && s.style?.backgroundColor != null) {
            marked = s;
          }
          s.children?.forEach(walk);
        }
      }

      walk(span);
      expect(marked, isNotNull, reason: 'tomorrow is highlighted');
      expect(marked!.style!.decoration, TextDecoration.underline,
          reason: 'never by colour alone');
      // Rejecting it takes the mark away.
      await reject(tester, TfTokenType.date);
      marked = null;
      walk(state.buildTextSpan());
      expect(marked, isNull);
      await h.dispose();
    });

    tw('the manual chips show what the text says', (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk tomorrow');
      final tomorrow = tester.widget<TfChip>(
        find.byKey(const ValueKey('capture-due-tomorrow')),
      );
      expect(tomorrow.selected, isTrue);
      await type(tester, 'Buy milk p1');
      expect(
        tester
            .widget<TfChip>(find.byKey(const ValueKey('capture-priority')))
            .label,
        'Very high',
      );
      await h.dispose();
    });

    tw('placeholder teaches the syntax while the field is empty',
        (tester) async {
      final h = await open(tester);
      expect(find.textContaining('p1 to p5'), findsOneWidget);
      await type(tester, 'x');
      expect(find.textContaining('p1 to p5'), findsNothing);
      await h.dispose();
    });
  });

  group('saving', () {
    tw('stores every parsed field, in one go', (tester) async {
      late ProjectRow launch;
      final h = await open(tester, seed: (s) async {
        launch = await s.project('Launch');
      });
      await type(
        tester,
        'Call Sam tomorrow at 4pm p2 +Launch @phone #health ~30m',
      );
      await submit(tester, h);
      final t = await theTask(h);
      expect(t.title, 'Call Sam');
      expect(t.projectId, launch.id);
      expect(t.dueDate, testToday.addDays(1));
      expect(t.dueTimeMinute, 16 * 60);
      expect(t.priority, Priority.high);
      expect(t.estimateMinutes, 30);
      expect(t.category, 'health');
      final tags = await h.write<List<TagRow>>(
        () => h.container
            .read(taskTagRepositoryProvider)
            .watchTagsForTask(t.id)
            .first,
      );
      expect(tags.map((x) => x.name), ['phone']);
      await h.dispose();
    });

    tw('an existing tag is used, not duplicated', (tester) async {
      late TagRow phone;
      final h = await open(tester, seed: (s) async {
        phone = await s.tag('phone');
      });
      await type(tester, 'Ring Sam @Phone');
      await submit(tester, h);
      final t = await theTask(h);
      final ids = await h.write<List<String>>(
        () => h.container.read(taskTagRepositoryProvider).tagIdsForTask(t.id),
      );
      expect(ids, [phone.id]);
      expect(await h.write(() => h.tags.list()), hasLength(1));
      await h.dispose();
    });

    tw('a time alone means today', (tester) async {
      final h = await open(tester);
      await type(tester, 'Stand up at 9:30');
      await submit(tester, h);
      final t = await theTask(h);
      expect(t.title, 'Stand up');
      expect(t.dueDate, testToday);
      expect(t.dueTimeMinute, 9 * 60 + 30);
      await h.dispose();
    });

    tw('a task with nothing to find is saved as typed', (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk');
      await submit(tester, h);
      final t = await theTask(h);
      expect(t.title, 'Buy milk');
      expect(t.dueDate, isNull);
      expect(t.priority, Priority.medium);
      await h.dispose();
    });

    tw('an unparseable date is plain title text, not an error', (tester) async {
      final h = await open(tester);
      await type(tester, 'Pay rent on the 45th of Smarch');
      expect(chipFinder, findsNothing);
      await submit(tester, h);
      expect((await theTask(h)).title, 'Pay rent on the 45th of Smarch');
      await h.dispose();
    });

    tw(
        'one transaction: a failing write leaves no task and no tag, and the '
        'text comes back', (tester) async {
      final h = await open(tester);
      await tester.runAsync(() => h.db.customStatement(
            "CREATE TRIGGER boom BEFORE INSERT ON tags "
            "BEGIN SELECT RAISE(ABORT, 'injected'); END",
          ));
      await type(tester, 'Ring Mum @mum tomorrow');
      await submit(tester, h);
      expect(await allTasks(h), isEmpty);
      expect(await h.write(() => h.tags.list()), isEmpty);
      expect(
        find.text('The task could not be added. What you typed is still here.'),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey('capture-title')),
          matching: find.byType(TextField),
        ),
      );
      expect(field.controller!.text, 'Ring Mum @mum tomorrow');
      // And its chips are back with it.
      expect(chips(tester).map((c) => c.type),
          containsAll([TfTokenType.tag, TfTokenType.date]));
      await h.dispose();
    });

    tw('Undo removes the captured task, parsed fields and all', (tester) async {
      final h = await open(tester);
      await type(tester, 'Call Sam tomorrow p1');
      await submit(tester, h);
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await allTasks(h), isEmpty);
      await h.dispose();
    });
  });

  group('confirming and rejecting', () {
    tw('rejecting a chip keeps its words in the title', (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk tomorrow');
      await reject(tester, TfTokenType.date);
      expect(chipFor(tester, TfTokenType.date).state, TfTokenState.rejected);
      await submit(tester, h);
      final t = await theTask(h);
      expect(t.title, 'Buy milk tomorrow');
      expect(t.dueDate, isNull);
      await h.dispose();
    });

    tw('pressing a rejected chip brings it back', (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk tomorrow');
      await reject(tester, TfTokenType.date);
      await tester.tap(chipOf(TfTokenType.date));
      await tester.pump();
      expect(chipFor(tester, TfTokenType.date).state, TfTokenState.detected);
      await pressAdd(tester, h);
      expect((await theTask(h)).dueDate, testToday.addDays(1));
      await h.dispose();
    });

    tw('pressing a detected chip confirms it', (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk tomorrow');
      await tester.tap(chipOf(TfTokenType.date));
      await tester.pump();
      expect(chipFor(tester, TfTokenType.date).state, TfTokenState.confirmed);
      await h.dispose();
    });

    tw('a chip rejected for one word does not reject the next one typed',
        (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk tomorrow');
      await reject(tester, TfTokenType.date);
      await type(tester, 'Buy milk');
      await type(tester, 'Buy milk tomorrow');
      expect(chipFor(tester, TfTokenType.date).state, TfTokenState.detected);
      await h.dispose();
    });

    tw('an ambiguous time waits for the person: unconfirmed, it stays text',
        (tester) async {
      final h = await open(tester);
      await type(tester, 'Call Sam at 5');
      expect(chipFor(tester, TfTokenType.time).state, TfTokenState.ambiguous);
      await submit(tester, h);
      final t = await theTask(h);
      expect(t.title, 'Call Sam at 5');
      expect(t.dueTimeMinute, isNull);
      await h.dispose();
    });

    tw('an ambiguous time is used once the person accepts it', (tester) async {
      final h = await open(tester);
      await type(tester, 'Call Sam at 5');
      await tester.tap(chipOf(TfTokenType.time));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Use '));
      await tester.pumpAndSettle();
      expect(chipFor(tester, TfTokenType.time).state, TfTokenState.confirmed);
      await submit(tester, h);
      final t = await theTask(h);
      expect(t.title, 'Call Sam');
      expect(t.dueTimeMinute, isNotNull);
      expect(t.dueDate, testToday);
      await h.dispose();
    });

    tw('a project that fits two names shows a choice', (tester) async {
      late ProjectRow landing;
      final h = await open(tester, seed: (s) async {
        await s.project('Launch');
        landing = await s.project('Landing');
      });
      await type(tester, 'Plan it +La');
      expect(
        chipFor(tester, TfTokenType.project).state,
        TfTokenState.ambiguous,
      );
      await tester.tap(chipOf(TfTokenType.project));
      await tester.pumpAndSettle();
      expect(find.text('Launch'), findsWidgets);
      expect(find.text('Landing'), findsWidgets);
      await tester.tap(find.text('Landing').last);
      await tester.pumpAndSettle();
      expect(find.text('Goes to Landing'), findsOneWidget);
      await submit(tester, h);
      final t = await theTask(h);
      expect(t.title, 'Plan it');
      expect(t.projectId, landing.id);
      await h.dispose();
    });

    tw(
        'a project that does not exist is created with the task, only when '
        'confirmed', (tester) async {
      final h = await open(tester);
      await type(tester, 'Plan it +"Brand New"');
      final chip = chipFor(tester, TfTokenType.project);
      expect(chip.state, TfTokenState.ambiguous);
      expect(chip.label, 'New project Brand New');
      await tester.tap(chipOf(TfTokenType.project));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create project Brand New'));
      await tester.pumpAndSettle();
      expect(find.text('Goes to a new project, Brand New'), findsOneWidget);
      await submit(tester, h);
      final projects = await h.write(() => h.projects.watchAll().first);
      expect(projects.map((p) => p.name), ['Brand New']);
      final t = await theTask(h);
      expect(t.title, 'Plan it');
      expect(t.projectId, projects.single.id);
      await h.dispose();
    });

    tw('an unconfirmed new project makes nothing and stays in the title',
        (tester) async {
      final h = await open(tester);
      await type(tester, 'Plan it +"Brand New"');
      await submit(tester, h);
      expect(await h.write(() => h.projects.watchAll().first), isEmpty);
      expect((await theTask(h)).title, 'Plan it +"Brand New"');
      await h.dispose();
    });

    tw('"Keep as text" on a choice rejects the chip', (tester) async {
      final h = await open(tester);
      await type(tester, 'Call Sam at 5');
      await tester.tap(chipOf(TfTokenType.time));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep as text'));
      await tester.pumpAndSettle();
      expect(chipFor(tester, TfTokenType.time).state, TfTokenState.rejected);
      await h.dispose();
    });
  });

  group('the title is never empty', () {
    tw('only chips: Add is off and says why; Enter adds nothing',
        (tester) async {
      final h = await open(tester);
      await type(tester, 'tomorrow p1');
      final add =
          tester.widget<TfButton>(find.byKey(const ValueKey('capture-add')));
      expect(add.onPressed, isNull);
      expect(add.disabledReason,
          'Add what the task is, besides the details found above.');
      expect(find.byKey(const ValueKey('capture-needs-title')), findsOneWidget);
      await submit(tester, h);
      expect(await allTasks(h), isEmpty);
      await h.dispose();
    });

    tw('leaving the words as text gives it a title', (tester) async {
      final h = await open(tester);
      await type(tester, 'tomorrow');
      await reject(tester, TfTokenType.date);
      expect(find.byKey(const ValueKey('capture-needs-title')), findsNothing);
      await submit(tester, h);
      final t = await theTask(h);
      expect(t.title, 'tomorrow');
      expect(t.dueDate, isNull);
      await h.dispose();
    });

    tw('a title typed beside the chips is enough', (tester) async {
      final h = await open(tester);
      await type(tester, 'tomorrow p1');
      await type(tester, 'Pay tomorrow p1');
      final add =
          tester.widget<TfButton>(find.byKey(const ValueKey('capture-add')));
      expect(add.onPressed, isNotNull);
      await h.dispose();
    });
  });

  group('with the manual chips', () {
    tw('a manual choice takes a field over from the text', (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk tomorrow');
      await tester.tap(find.byKey(const ValueKey('capture-due-today')));
      await tester.pump();
      expect(chipFor(tester, TfTokenType.date).state, TfTokenState.rejected);
      await pressAdd(tester, h);
      final t = await theTask(h);
      expect(t.dueDate, testToday);
      expect(t.title, 'Buy milk tomorrow');
      await h.dispose();
    });

    tw('rapid entry starts the next task clean', (tester) async {
      final h = await open(tester);
      await type(tester, 'First tomorrow');
      await reject(tester, TfTokenType.date);
      await submit(tester, h);
      expect(chipFinder, findsNothing);
      expect(
        tester
            .widget<TextField>(find.descendant(
              of: find.byKey(const ValueKey('capture-title')),
              matching: find.byType(TextField),
            ))
            .controller!
            .text,
        '',
      );
      // What was decided about the last task does not reach this one.
      await type(tester, 'Second tomorrow');
      expect(chipFor(tester, TfTokenType.date).state, TfTokenState.detected);
      await submit(tester, h);
      final rows = await allTasks(h);
      expect(rows.map((t) => t.title).toSet(), {'First tomorrow', 'Second'});
      expect(
        rows.firstWhere((t) => t.title == 'Second').dueDate,
        testToday.addDays(1),
      );
      await h.dispose();
    });

    tw('More options carries the parsed fields to the full form',
        (tester) async {
      final h = await open(tester);
      await type(tester, 'Call Sam tomorrow p1');
      await tester.tap(find.byKey(const ValueKey('capture-more')));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.byKey(const ValueKey('capture-title')), findsNothing);
      expect(find.text('Call Sam'), findsWidgets);
      await h.dispose();
    });
  });

  group('a repeat phrase', () {
    tw('offers the rule form, prefilled', (tester) async {
      final h = await open(tester);
      await type(tester, 'Water the plants every weekday');
      expect(chipFor(tester, TfTokenType.recurrence).label, 'Every weekday');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await h.settle();
      final t = await theTask(h);
      expect(t.title, 'Water the plants');
      expect(find.textContaining('Make it repeat'), findsOneWidget);
      await tester.tap(find.text('Set up repeat'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      // The form opened on the weekday rule, not on its default (weekly).
      final selected = find.byWidgetPredicate(
        (w) =>
            w is TfSelect && w.options.any((o) => o.label == 'Every weekday'),
      );
      expect(selected, findsOneWidget);
      expect(
        tester.widget<TfSelect<dynamic>>(selected).value.toString(),
        contains('weekdays'),
      );
      await h.dispose();
    });

    tw('rejecting the chip makes no offer and keeps the words', (tester) async {
      final h = await open(tester);
      await type(tester, 'Water the plants every weekday');
      await reject(tester, TfTokenType.recurrence);
      await submit(tester, h);
      expect((await theTask(h)).title, 'Water the plants every weekday');
      expect(find.textContaining('Make it repeat'), findsNothing);
      await h.dispose();
    });
  });

  group('keyboard', () {
    tw('Enter on a focused chip confirms it, Delete leaves it as text',
        (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk tomorrow');
      final label = tester.element(find.descendant(
        of: chipOf(TfTokenType.date),
        matching: find.text('Tomorrow'),
      ));
      Focus.of(label).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(chipFor(tester, TfTokenType.date).state, TfTokenState.confirmed);
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();
      expect(chipFor(tester, TfTokenType.date).state, TfTokenState.rejected);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(chipFor(tester, TfTokenType.date).state, TfTokenState.detected);
      await h.dispose();
    });

    tw('Tab reaches the chips from the field', (tester) async {
      final h = await open(tester);
      await type(tester, 'Buy milk tomorrow');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final chip = tester.state<State>(chipFinder.first);
      expect(chip, isNotNull);
      final focused = FocusManager.instance.primaryFocus;
      expect(focused, isNotNull);
      expect(
        find.descendant(of: chipFinder, matching: find.byType(Focus)),
        findsWidgets,
      );
      // A Tab from the field lands inside the chips block, not on Add.
      final ctx = focused!.context!;
      expect(
        ctx.findAncestorWidgetOfExactType<TfParsedTokenChip>(),
        isNotNull,
      );
      await h.dispose();
    });
  });

  group('large text and phone size', () {
    for (final platform in TfPlatformKind.values) {
      tw(
          '${platform.name}: 360 px at 2x text shows chips, no overflow, and '
          'saves', (tester) async {
        final h = await open(
          tester,
          platform: platform,
          size: const Size(360, 740),
          textScale: 2,
        );
        await type(tester, 'Call Sam tomorrow at 4pm p2 ~30m');
        expect(tester.takeException(), isNull);
        expect(chips(tester), hasLength(4));
        await submit(tester, h);
        final t = await theTask(h);
        expect(t.title, 'Call Sam');
        expect(t.estimateMinutes, 30);
        expect(tester.takeException(), isNull);
        await h.dispose();
      });
    }
  });
}
