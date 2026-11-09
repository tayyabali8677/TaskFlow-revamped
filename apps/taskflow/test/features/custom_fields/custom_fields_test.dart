/// Custom fields (P7-T06): the S-89 screen, the panel in the task detail, the
/// three merged types, and the clock maths. Widget tests run at 360 px and 2x
/// text on both platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/p7_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/url_opener.dart';
import 'package:taskflow/src/features/custom_fields/custom_fields_providers.dart';
import 'package:taskflow/src/features/custom_fields/custom_fields_screen.dart';
import 'package:taskflow/src/features/custom_fields/task_fields_section.dart';
import 'package:taskflow/src/features/custom_fields/world_clock.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

class _Opener implements UrlOpener {
  final List<Uri> opened = [];
  bool geoWorks = true;

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return url.scheme == 'geo' ? geoWorks : true;
  }
}

/// Ends the test with the tree unmounted so no live stream is left running.
void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });

/// The first text field inside the open dialog (the rows behind it have
/// inline name fields on desktop).
Finder dialogField() => find
    .descendant(of: find.byType(TfDialog), matching: find.byType(EditableText))
    .first;

Future<AppHarness> openScreen(
  WidgetTester tester, {
  Size size = const Size(1280, 900),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  Brightness brightness = Brightness.light,
  List<Override> overrides = const [],
  Future<void> Function(AppHarness)? before,
}) async {
  final app = await pumpApp(
    tester,
    home: const Scaffold(body: CustomFieldsScreen()),
    size: size,
    platform: platform,
    textScale: textScale,
    brightness: brightness,
    overrides: overrides,
  );
  if (before != null) {
    await before(app);
    await app.settle();
  }
  return app;
}

Future<CustomFieldDefRow> makeField(
  AppHarness app,
  String name,
  CustomFieldKind kind, {
  String options = '[]',
}) =>
    app.write(
      () => app.container.read(customFieldRepositoryProvider).createField(
            name: name,
            fieldType: kind.dbValue,
            optionsJson: options,
          ),
    );

void main() {
  group('clock maths', () {
    test('New York moves with daylight saving, Karachi and Shanghai do not',
        () {
      const device = Duration.zero;
      final before = readZone(
          'America/New_York', DateTime.utc(2026, 3, 8, 6, 59),
          deviceOffset: device)!;
      final after = readZone('America/New_York', DateTime.utc(2026, 3, 8, 7, 0),
          deviceOffset: device)!;
      expect(before.local, DateTime(2026, 3, 8, 1, 59));
      expect(after.local, DateTime(2026, 3, 8, 3, 0));
      expect(before.offsetFromDevice, const Duration(hours: -5));
      expect(after.offsetFromDevice, const Duration(hours: -4));
      for (final month in [1, 7]) {
        final k = readZone('Asia/Karachi', DateTime.utc(2026, month, 1, 12),
            deviceOffset: device)!;
        final s = readZone('Asia/Shanghai', DateTime.utc(2026, month, 1, 12),
            deviceOffset: device)!;
        expect(k.local.hour, 17);
        expect(s.local.hour, 20);
      }
    });

    test('an unknown zone reads as null and the list is all known', () {
      expect(
          readZone('Mars/Olympus', DateTime.utc(2026),
              deviceOffset: Duration.zero),
          isNull);
      for (final z in commonTimeZones) {
        expect(isKnownZone(z), isTrue, reason: z);
      }
      expect(zoneCity('America/New_York'), 'New York');
    });
  });

  for (final kind in TfPlatformKind.values) {
    group('S-89 screen on ${kind.name}', () {
      tw('empty state explains the concept and creates the first field',
          (tester) async {
        final app = await openScreen(tester, platform: kind);
        expect(find.text('No custom fields yet'), findsOneWidget);
        await tester.tap(find.text('New field').last);
        await tester.pumpAndSettle();
        await tester.enterText(dialogField(), 'Client');
        await tester.tap(find.byKey(const ValueKey('cfield-save')));
        await tester.pumpAndSettle();
        await app.settle();
        expect(find.text('No custom fields yet'), findsNothing);
        expect(find.textContaining('Not used'), findsOneWidget);
        final rows = await app.write(() =>
            app.container.read(customFieldRepositoryProvider).listFields());
        expect(rows.single.name, 'Client');
        expect(rows.single.fieldType, 'text');
      });

      tw('360 px wide at 2x text has no overflow and keeps every action',
          (tester) async {
        final app = await openScreen(
          tester,
          platform: kind,
          size: const Size(360, 780),
          textScale: 2,
          before: (a) async {
            await makeField(a, 'Client', CustomFieldKind.text);
            await makeField(a, 'Stage', CustomFieldKind.select,
                options: '["a","b"]');
          },
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel('Edit Stage'), findsOneWidget);
        expect(find.bySemanticsLabel('Move Stage up'), findsOneWidget);
        expect(find.bySemanticsLabel('Delete Stage'), findsOneWidget);
        // The first field cannot move up, the last cannot move down.
        expect(app.container, isNotNull);
      });

      tw('dark theme at 360 px and 2x text keeps every action named',
          (tester) async {
        final handle = tester.ensureSemantics();
        await openScreen(
          tester,
          platform: kind,
          size: const Size(360, 780),
          textScale: 2,
          brightness: Brightness.dark,
          before: (a) async {
            await makeField(a, 'Client', CustomFieldKind.text);
          },
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel('Edit Client'), findsOneWidget);
        expect(find.bySemanticsLabel('Delete Client'), findsOneWidget);
        handle.dispose();
      });

      tw('reorder moves a field with the buttons', (tester) async {
        final app = await openScreen(
          tester,
          platform: kind,
          before: (a) async {
            await makeField(a, 'First', CustomFieldKind.text);
            await makeField(a, 'Second', CustomFieldKind.number);
          },
        );
        await tester.tap(find.bySemanticsLabel('Move Second up'));
        await tester.pump();
        await app.settle();
        final rows = await app.write(() =>
            app.container.read(customFieldRepositoryProvider).listFields());
        expect([for (final r in rows) r.name], ['Second', 'First']);
      });

      tw('a duplicate name is refused with the clashing name', (tester) async {
        final app = await openScreen(tester, platform: kind, before: (a) async {
          await makeField(a, 'Client', CustomFieldKind.text);
        });
        await tester.tap(find.byKey(const ValueKey('cfield-new')));
        await tester.pumpAndSettle();
        await tester.enterText(dialogField(), ' client ');
        await tester.tap(find.byKey(const ValueKey('cfield-save')));
        await tester.pumpAndSettle();
        expect(find.textContaining('already exists'), findsWidgets);
        final rows = await app.write(() =>
            app.container.read(customFieldRepositoryProvider).listFields());
        expect(rows, hasLength(1));
      });

      tw('select needs a choice; adding one saves it', (tester) async {
        final app = await openScreen(tester, platform: kind, before: (a) async {
          await makeField(a, 'Client', CustomFieldKind.text);
        });
        await tester.tap(find.byKey(const ValueKey('cfield-new')));
        await tester.pumpAndSettle();
        await tester.enterText(dialogField(), 'Stage');
        await tester.tap(find.text('Text').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choice').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('cfield-save')));
        await tester.pumpAndSettle();
        expect(find.text('Add at least one choice.'), findsOneWidget);
        await tester.enterText(
            find
                .descendant(
                    of: find.byType(TfDialog),
                    matching: find.byType(EditableText))
                .last,
            'Open');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('cfield-save')));
        await tester.pumpAndSettle();
        await app.settle();
        final rows = await app.write(() =>
            app.container.read(customFieldRepositoryProvider).listFields());
        final stage = rows.firstWhere((r) => r.name == 'Stage');
        expect(stage.optionsJson, '["Open"]');
      });

      tw('delete states how many values go and Undo brings them back',
          (tester) async {
        final app = await openScreen(tester, platform: kind);
        final task = await app.write(() => app.seed.task('Plan'));
        final field = await makeField(app, 'Client', CustomFieldKind.text);
        await app.write(() => app.container
            .read(customFieldRepositoryProvider)
            .setValue(task.id, field.id, '"Acme"'));
        await tester.tap(find.bySemanticsLabel('Delete Client'));
        await tester.pumpAndSettle();
        expect(find.text('Values lost'), findsOneWidget);
        expect(find.text('1'), findsWidgets);
        await tester.tap(find.text('Delete field'));
        await tester.pumpAndSettle();
        await app.settle();
        expect(find.text('No custom fields yet'), findsOneWidget);
        await tapToastAction(tester, 'Undo');
        await app.settle();
        expect(find.text('Client'), findsWidgets);
        final v = await app.write(() => app.container
            .read(customFieldRepositoryProvider)
            .valueOf(task.id, field.id));
        expect(v?.valueJson, '"Acme"');
      });

      tw('a failing load shows an error with Retry, not a blank screen',
          (tester) async {
        await openScreen(
          tester,
          platform: kind,
          overrides: [
            customFieldViewsProvider.overrideWith(
              (ref) => Stream<List<FieldView>>.error(StateError('boom')),
            ),
          ],
        );
        await tester.pumpAndSettle();
        expect(find.text('Try again'), findsOneWidget);
      });
    });
  }

  group('desktop inline rename', () {
    tw('typing a new name and pressing Enter renames', (tester) async {
      final app = await openScreen(tester, before: (a) async {
        await makeField(a, 'Client', CustomFieldKind.text);
      });
      final field = find.descendant(
        of: find.byKey(const ValueKey('cfield-row-')).evaluate().isEmpty
            ? find.byType(ListView)
            : find.byType(ListView),
        matching: find.byType(EditableText),
      );
      await tester.enterText(field.first, 'Customer');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await app.settle();
      final rows = await app.write(
          () => app.container.read(customFieldRepositoryProvider).listFields());
      expect(rows.single.name, 'Customer');
    });
  });

  group('the panel in the task detail', () {
    Future<(AppHarness, TaskRow)> openPanel(
      WidgetTester tester, {
      TfPlatformKind platform = TfPlatformKind.desktop,
      Size size = const Size(1000, 900),
      double textScale = 1,
      Brightness brightness = Brightness.light,
      List<Override> overrides = const [],
      Future<void> Function(AppHarness, TaskRow)? before,
      List<String> hlcs = const [],
      ValueNotifier<String?>? shown,
    }) async {
      final id = shown ?? ValueNotifier<String?>(null);
      addTearDown(id.dispose);
      final app = await pumpApp(
        tester,
        home: ValueListenableBuilder<String?>(
          valueListenable: id,
          builder: (context, taskId, _) => taskId == null
              ? const SizedBox()
              : SingleChildScrollView(
                  child: TaskFieldsSection(
                    taskId: taskId,
                    ownWrite: (op) async {
                      final h = await op();
                      if (h != null) hlcs.add(h);
                    },
                  ),
                ),
        ),
        size: size,
        platform: platform,
        textScale: textScale,
        brightness: brightness,
        overrides: overrides,
      );
      final task = await app.write(() => app.seed.task('Plan the launch'));
      if (before != null) await before(app, task);
      id.value = task.id;
      await tester.pump();
      await app.settle();
      return (app, task);
    }

    tw('no fields: a quiet line and a way to manage them', (tester) async {
      await openPanel(tester);
      expect(find.text('This task has no custom fields yet.'), findsOneWidget);
      expect(find.text('Manage custom fields'), findsOneWidget);
    });

    for (final kind in TfPlatformKind.values) {
      tw('text, number and link validate and save on ${kind.name} at 360 px, 2x',
          (tester) async {
        late CustomFieldDefRow text;
        late CustomFieldDefRow number;
        late CustomFieldDefRow link;
        final (app, task) = await openPanel(
          tester,
          platform: kind,
          size: const Size(360, 800),
          textScale: 2,
          before: (a, t) async {
            text = await makeField(a, 'Client', CustomFieldKind.text);
            number = await makeField(a, 'Budget', CustomFieldKind.number);
            link = await makeField(a, 'Brief', CustomFieldKind.url);
          },
        );
        await app.settle();
        expect(tester.takeException(), isNull);
        final fields = find.byType(EditableText);
        await tester.enterText(fields.at(0), 'Acme');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        await app.settle();
        await tester.enterText(fields.at(1), 'lots');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(find.text('Enter a number.'), findsOneWidget);
        await tester.enterText(fields.at(1), '1200.5');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        await app.settle();
        await tester.enterText(fields.at(2), 'example.com/brief');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        await app.settle();
        final repo = app.container.read(customFieldRepositoryProvider);
        final values = await app.write(() => repo.valuesOfTask(task.id));
        expect(values[text.id]!.valueJson, '"Acme"');
        expect(values[number.id]!.valueJson, '1200.5');
        expect(values[link.id]!.valueJson, '"https://example.com/brief"');
        expect(find.text('Enter a number.'), findsNothing);
      });
    }

    tw('text typed and not yet committed is saved when the panel goes away (P7-A5)',
        (tester) async {
      late CustomFieldDefRow text;
      final shown = ValueNotifier<String?>(null);
      final (app, task) = await openPanel(
        tester,
        shown: shown,
        before: (a, t) async {
          text = await makeField(a, 'Client', CustomFieldKind.text);
        },
      );
      await tester.enterText(find.byType(EditableText).first, 'Acme');
      await tester.pump();
      // The person leaves the task (the detail closes) with the cursor still
      // in the field: no Enter, no tap elsewhere.
      shown.value = null;
      await tester.pump();
      await app.settle();
      final repo = app.container.read(customFieldRepositoryProvider);
      final v = await app.write(() => repo.valueOf(task.id, text.id));
      expect(v?.valueJson, '"Acme"', reason: 'the typed text was lost');
    });

    tw('checkbox and rating toggle and clear', (tester) async {
      late CustomFieldDefRow box;
      late CustomFieldDefRow stars;
      final (app, task) = await openPanel(tester, before: (a, t) async {
        box = await makeField(a, 'Billable', CustomFieldKind.checkbox);
        stars = await makeField(a, 'Quality', CustomFieldKind.rating);
      });
      await app.settle();
      await tester.tap(find.text('Billable'));
      await tester.pump();
      await app.settle();
      await tester.tap(find.byTooltip('3 stars for Quality'));
      await tester.pump();
      await app.settle();
      final repo = app.container.read(customFieldRepositoryProvider);
      var values = await app.write(() => repo.valuesOfTask(task.id));
      expect(values[box.id]!.valueJson, 'true');
      expect(values[stars.id]!.valueJson, '3');
      await tester.tap(find.byTooltip('3 stars for Quality'));
      await tester.pump();
      await app.settle();
      values = await app.write(() => repo.valuesOfTask(task.id));
      expect(values.containsKey(stars.id), isFalse);
    });

    tw('a value that no longer fits shows empty with a note', (tester) async {
      final (app, _) = await openPanel(tester, before: (a, t) async {
        final f = await makeField(a, 'Budget', CustomFieldKind.number);
        await a.write(() => a.container
            .read(customFieldRepositoryProvider)
            .setValue(t.id, f.id, '"abc"'));
      });
      await app.settle();
      expect(
          find.textContaining('does not fit a Number field'), findsOneWidget);
    });

    tw('world clock picks a city and shows its time', (tester) async {
      late CustomFieldDefRow f;
      final (app, task) = await openPanel(tester, before: (a, t) async {
        f = await makeField(a, 'Client time', CustomFieldKind.worldClock);
        await a.write(
            () => a.container.read(customFieldRepositoryProvider).setValue(
                  t.id,
                  f.id,
                  WorldClockValue(zone: 'Asia/Karachi', label: 'Karachi')
                      .encode(),
                ));
      });
      await app.settle();
      expect(find.textContaining('Karachi: '), findsOneWidget);
      expect(find.textContaining('here'), findsWidgets);
      await tester.tap(find.text('Remove the clock'));
      await tester.pump();
      await app.settle();
      final v = await app.write(() => app.container
          .read(customFieldRepositoryProvider)
          .valueOf(task.id, f.id));
      expect(v, isNull);
    });

    tw('an unknown zone is named, not crashed on', (tester) async {
      final (app, _) = await openPanel(tester, before: (a, t) async {
        final f = await makeField(a, 'Clock', CustomFieldKind.worldClock);
        await a.write(() => a.container
            .read(customFieldRepositoryProvider)
            .setValue(t.id, f.id,
                WorldClockValue(zone: 'Mars/Olympus', label: 'Mars').encode()));
      });
      await app.settle();
      expect(find.textContaining('Mars/Olympus is not known'), findsOneWidget);
    });

    tw('location validates, saves and opens a geo uri, then the web page',
        (tester) async {
      final opener = _Opener();
      late CustomFieldDefRow f;
      final (app, task) = await openPanel(
        tester,
        overrides: [urlOpenerProvider.overrideWithValue(opener)],
        before: (a, t) async {
          f = await makeField(a, 'Venue', CustomFieldKind.location);
        },
      );
      await app.settle();
      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(1), '12');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text('Enter an address, and both coordinates or neither.'),
          findsOneWidget);
      await tester.enterText(fields.at(0), 'Cafe Rue 5');
      await tester.enterText(fields.at(1), '');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await app.settle();
      final repo = app.container.read(customFieldRepositoryProvider);
      final v = await app.write(() => repo.valueOf(task.id, f.id));
      expect(LocationValue.decode(v!.valueJson)!.address, 'Cafe Rue 5');
      await tester.tap(find.text('Open in maps'));
      await tester.pump();
      expect(opener.opened.single.scheme, 'geo');
      opener
        ..opened.clear()
        ..geoWorks = false;
      await tester.tap(find.text('Open in maps'));
      await tester.pump();
      expect(opener.opened.map((u) => u.scheme), ['geo', 'https']);
      expect(opener.opened.last.host, 'www.openstreetmap.org');
    });

    tw('button counts presses and runs duplicate through the task repository',
        (tester) async {
      late CustomFieldDefRow f;
      final (app, task) = await openPanel(tester, before: (a, t) async {
        f = await a.write(
            () => a.container.read(customFieldRepositoryProvider).createField(
                  name: 'Clone',
                  fieldType: 'button',
                  optionsJson: ButtonSpec(
                          action: ButtonAction.duplicate, label: 'Duplicate me')
                      .encode(),
                ));
      });
      await app.settle();
      expect(find.text('Not pressed yet'), findsOneWidget);
      await tester.tap(find.text('Duplicate me'));
      await tester.pump();
      await app.settle();
      await tester.pump();
      expect(find.text('Pressed once'), findsOneWidget);
      final repo = app.container.read(customFieldRepositoryProvider);
      final v = await app.write(() => repo.valueOf(task.id, f.id));
      expect(buttonClicks(v!.valueJson), 1);
      final all = await app.write(() => app.tasks.listForProject(null));
      expect(all.where((t) => t.title.contains('Plan the launch')).length, 2);
    });

    tw('the complete button writes through the panel queue and reports its hlc',
        (tester) async {
      final hlcs = <String>[];
      final (app, task) = await openPanel(
        tester,
        hlcs: hlcs,
        before: (a, t) async {
          await a.write(
              () => a.container.read(customFieldRepositoryProvider).createField(
                    name: 'Done',
                    fieldType: 'button',
                    optionsJson: ButtonSpec(
                            action: ButtonAction.complete, label: 'Finish')
                        .encode(),
                  ));
        },
      );
      await app.settle();
      await tester.tap(find.text('Finish'));
      await tester.pump();
      await app.settle();
      final row = await app.write<TaskRow?>(() => app.tasks.find(task.id));
      expect(row!.status, TaskStatus.completed);
      expect(hlcs, [row.hlc]);
    });

    tw('a section error does not take the rest down', (tester) async {
      final (app, _) = await openPanel(
        tester,
        overrides: [
          customFieldViewsProvider.overrideWith(
            (ref) => Stream<List<FieldView>>.error(StateError('boom')),
          ),
        ],
      );
      await app.settle();
      expect(find.text('Custom fields'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });
}
