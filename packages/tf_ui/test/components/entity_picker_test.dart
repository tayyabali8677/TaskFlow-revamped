import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';
import '../support/picker_support.dart';

const _projects = [
  TfEntityOption<String>(
      value: 'home', label: 'Home', color: Color(0xFF16A34A)),
  TfEntityOption<String>(
    value: 'work',
    label: 'Work',
    subtitle: 'Area: Career',
    color: Color(0xFF2563EB),
    trailingText: '12',
  ),
  TfEntityOption<String>(value: 'tax', label: 'Tax return 2026'),
  TfEntityOption<String>(
    value: 'archive',
    label: 'Archived project',
    enabled: false,
  ),
];

Widget panel({
  List<TfEntityOption<String>> options = _projects,
  List<String> selected = const [],
  bool multiple = false,
  ValueChanged<List<String>>? onChanged,
  VoidCallback? onDone,
  Future<TfEntityOption<String>?> Function(String)? onCreate,
  bool loading = false,
  bool searchable = true,
  TfEntityPickerLabels? labels,
}) =>
    SizedBox(
      width: 320,
      child: TfEntityPickerPanel<String>(
        options: options,
        selected: selected,
        labels: labels ?? entityLabels,
        multiple: multiple,
        onChanged: onChanged ?? (_) {},
        onDone: onDone,
        onCreate: onCreate,
        loading: loading,
        searchable: searchable,
      ),
    );

void main() {
  group('panel states', () {
    for (final entry in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('${entry.key} ${density.name} x$scale: results',
              (tester) async {
            setView(tester, const Size(400, 900));
            await tester.pumpWidget(
              tfHarness(
                panel(selected: const ['work'], multiple: true, onDone: () {}),
                brightness: entry.value,
                density: density,
                textScale: scale,
              ),
            );
            await tester.pump();
            expect(tester.takeException(), isNull);
            expect(find.text('Work'), findsOneWidget);
            expect(find.text('Area: Career'), findsOneWidget);
            expect(find.text('Done'), findsOneWidget);
          });
        }
      }
    }

    testWidgets('loading shows a skeleton, not rows', (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(panel(loading: true), disableAnimations: true),
      );
      await tester.pump();
      expect(find.byType(TfSkeletonList), findsOneWidget);
      expect(find.text('Home'), findsNothing);
    });

    testWidgets('empty options and no results are different messages',
        (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(tfHarness(panel(options: const [])));
      await tester.pump();
      expect(find.text('No projects yet'), findsOneWidget);
      await tester.pumpWidget(tfHarness(panel()));
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();
      expect(find.text('Nothing matches'), findsOneWidget);
      expect(find.text('No projects yet'), findsNothing);
    });

    testWidgets('a disabled option cannot be chosen', (tester) async {
      setView(tester, const Size(400, 600));
      final picked = <List<String>>[];
      await tester.pumpWidget(tfHarness(panel(onChanged: picked.add)));
      await tester.tap(find.text('Archived project'));
      expect(picked, isEmpty);
    });
  });

  group('search', () {
    testWidgets('filters case-insensitively as you type', (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(tfHarness(panel()));
      await tester.enterText(find.byType(TextField), 'TAX');
      await tester.pump();
      expect(find.text('Tax return 2026'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
    });

    testWidgets('onQueryChanged reports the trimmed query', (tester) async {
      setView(tester, const Size(400, 600));
      final queries = <String>[];
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 320,
            child: TfEntityPickerPanel<String>(
              options: _projects,
              selected: const [],
              labels: entityLabels,
              onChanged: (_) {},
              onQueryChanged: queries.add,
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '  ho ');
      expect(queries, ['ho']);
    });

    testWidgets('a custom filter replaces the match', (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 320,
            child: TfEntityPickerPanel<String>(
              options: _projects,
              selected: const [],
              labels: entityLabels,
              onChanged: (_) {},
              filter: (o, q) => o.value == q,
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'work');
      await tester.pump();
      expect(find.text('Work'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
    });

    testWidgets('searchable false hides the box', (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(tfHarness(panel(searchable: false)));
      expect(find.byType(TextField), findsNothing);
    });
  });

  group('single select', () {
    testWidgets('tap reports one value; None clears', (tester) async {
      setView(tester, const Size(400, 600));
      final picked = <List<String>>[];
      await tester.pumpWidget(
        tfHarness(panel(selected: const ['home'], onChanged: picked.add)),
      );
      await tester.tap(find.text('Tax return 2026'));
      await tester.tap(find.text('No project'));
      expect(picked, [
        ['tax'],
        <String>[],
      ]);
    });

    testWidgets('the None row hides while searching', (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(tfHarness(panel(selected: const ['home'])));
      expect(find.text('No project'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ho');
      await tester.pump();
      expect(find.text('No project'), findsNothing);
    });

    testWidgets('keyboard: Down, Down, Enter picks the second match',
        (tester) async {
      setView(tester, const Size(400, 600));
      final picked = <List<String>>[];
      await tester.pumpWidget(tfHarness(panel(onChanged: picked.add)));
      await tester.pump();
      final state = tester.state<TfEntityPickerPanelState<String>>(
        find.byType(TfEntityPickerPanel<String>),
      );
      expect(state.highlightIndex, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(state.highlightIndex, 1);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(picked.single, ['work']);
    });

    testWidgets('Up from the first wraps to the last', (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(tfHarness(panel()));
      await tester.pump();
      final state = tester.state<TfEntityPickerPanelState<String>>(
        find.byType(TfEntityPickerPanel<String>),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(state.highlightIndex, _projects.length - 1);
    });

    testWidgets('typing resets the highlight to the first match',
        (tester) async {
      setView(tester, const Size(400, 600));
      final picked = <List<String>>[];
      await tester.pumpWidget(tfHarness(panel(onChanged: picked.add)));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.enterText(find.byType(TextField), 'tax');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(picked.single, ['tax']);
    });
  });

  group('multi select (tag picker) and inline create', () {
    testWidgets('toggles in place and keeps the list open', (tester) async {
      setView(tester, const Size(400, 600));
      final picked = <List<String>>[];
      await tester.pumpWidget(
        tfHarness(
          panel(
            multiple: true,
            selected: const ['home'],
            onChanged: picked.add,
            onDone: () {},
          ),
        ),
      );
      await tester.tap(find.text('Work'));
      await tester.pump();
      await tester.tap(find.text('Home'));
      await tester.pump();
      expect(picked, [
        ['home', 'work'],
        ['work'],
      ]);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('a Create row appears for a new name and not for an exact one',
        (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(panel(multiple: true, onCreate: (n) async => null)),
      );
      await tester.enterText(find.byType(TextField), 'urgent');
      await tester.pump();
      expect(find.text('Create "urgent"'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'HOME');
      await tester.pump();
      expect(find.text('Create "HOME"'), findsNothing);
    });

    testWidgets('no Create row without onCreate or with an empty query',
        (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(tfHarness(panel(multiple: true)));
      await tester.enterText(find.byType(TextField), 'urgent');
      await tester.pump();
      expect(find.text('Create "urgent"'), findsNothing);
      expect(find.text('Nothing matches'), findsOneWidget);
    });

    testWidgets('creating selects the new entity and clears the search',
        (tester) async {
      setView(tester, const Size(400, 600));
      final picked = <List<String>>[];
      String? created;
      await tester.pumpWidget(
        tfHarness(
          panel(
            multiple: true,
            onChanged: picked.add,
            onCreate: (name) async {
              created = name;
              return TfEntityOption<String>(value: 'id-$name', label: name);
            },
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'urgent');
      await tester.pump();
      await tester.tap(find.text('Create "urgent"'));
      await tester.pump();
      await tester.pump();
      expect(created, 'urgent');
      expect(picked.last, ['id-urgent']);
      // The search box was cleared and the new tag is a row.
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(find.text('urgent'), findsOneWidget);
    });

    testWidgets('Enter on the Create row creates', (tester) async {
      setView(tester, const Size(400, 600));
      String? created;
      await tester.pumpWidget(
        tfHarness(
          panel(
            multiple: true,
            onCreate: (name) async {
              created = name;
              return TfEntityOption<String>(value: name, label: name);
            },
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(created, 'zzz');
    });

    testWidgets('a failed create shows a message and keeps the query',
        (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(
          panel(
            multiple: true,
            onCreate: (name) async => throw StateError('disk'),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'urgent');
      await tester.pump();
      await tester.tap(find.text('Create "urgent"'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Could not create'), findsOneWidget);
      expect(find.text('Create "urgent"'), findsOneWidget);
      // No raw exception text.
      expect(find.textContaining('disk'), findsNothing);
    });

    testWidgets('Done is the primary action', (tester) async {
      setView(tester, const Size(400, 600));
      var done = false;
      await tester.pumpWidget(
        tfHarness(panel(multiple: true, onDone: () => done = true)),
      );
      await tester.tap(find.text('Done'));
      expect(done, isTrue);
    });
  });

  group('priority and status options', () {
    testWidgets('priority rows carry the glyph, not just a colour',
        (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 320,
            child: TfEntityPickerPanel<int>(
              searchable: false,
              selected: const [3],
              labels: entityLabels,
              onChanged: (_) {},
              options: [
                for (final (i, level) in TfPriorityLevel.values.indexed)
                  TfEntityOption<int>.priority(i, level, 'P${i + 1}'),
              ],
            ),
          ),
        ),
      );
      for (final level in TfPriorityLevel.values) {
        expect(
          find.byWidgetPredicate(
            (w) => w is Icon && w.icon == TfIcons.priority[level],
          ),
          findsOneWidget,
          reason: level.name,
        );
      }
    });

    testWidgets('status rows carry their glyph', (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 320,
            child: TfEntityPickerPanel<int>(
              searchable: false,
              selected: const [],
              labels: entityLabels,
              onChanged: (_) {},
              options: [
                for (final (i, tone) in TfStatusTone.values.indexed)
                  TfEntityOption<int>.status(i, tone, 'S${i + 1}'),
              ],
            ),
          ),
        ),
      );
      for (final tone in TfStatusTone.values) {
        expect(
          find.byWidgetPredicate(
            (w) => w is Icon && w.icon == TfIcons.status[tone],
          ),
          findsOneWidget,
          reason: tone.name,
        );
      }
    });
  });

  group('semantics', () {
    testWidgets('rows are selectable buttons with subtitle in the name',
        (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(panel(selected: const ['work'], multiple: true)),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Work, Area: Career')),
        matchesSemantics(
          label: 'Work, Area: Career',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Archived project')),
        matchesSemantics(
          label: 'Archived project',
          isButton: true,
          hasSelectedState: true,
          hasEnabledState: true,
        ),
      );
      expect(find.bySemanticsLabel('Search projects'), findsOneWidget);
      handle.dispose();
    });
  });

  group('field', () {
    Widget single({String? value, ValueChanged<String?>? onChanged}) =>
        SizedBox(
          width: 300,
          child: TfEntityPicker<String>.single(
            options: _projects,
            value: value,
            onChanged: onChanged,
            labels: entityLabels,
            semanticLabel: 'Project',
            hintText: 'No project',
          ),
        );

    Widget multi({
      List<String> values = const [],
      ValueChanged<List<String>>? onChanged,
      Future<TfEntityOption<String>?> Function(String)? onCreate,
    }) =>
        SizedBox(
          width: 300,
          child: TfEntityPicker<String>.multiple(
            options: _projects,
            values: values,
            onChanged: onChanged,
            labels: entityLabels,
            semanticLabel: 'Tags',
            hintText: 'Add tags',
            onCreate: onCreate,
          ),
        );

    testWidgets('closed states: hint, value, many tags, disabled',
        (tester) async {
      setView(tester, const Size(500, 500));
      await tester.pumpWidget(tfHarness(single(onChanged: (_) {})));
      expect(find.text('No project'), findsOneWidget);
      await tester.pumpWidget(
        tfHarness(single(value: 'work', onChanged: (_) {})),
      );
      expect(find.text('Work'), findsOneWidget);
      await tester.pumpWidget(
        tfHarness(
          multi(
              values: const ['home', 'work', 'tax', 'archive'],
              onChanged: (_) {}),
        ),
      );
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      await tester.pumpWidget(tfHarness(single(value: 'home')));
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(TfEntityPickerPanel<String>), findsNothing);
    });

    testWidgets('desktop: keyboard open, search, Enter picks, focus returns',
        (tester) async {
      setView(tester, const Size(800, 800));
      String? value;
      await tester.pumpWidget(
        tfHarness(single(onChanged: (v) => value = v), center: false),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(TfEntityPickerPanel<String>), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'tax');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(value, 'tax');
      expect(find.byType(TfEntityPickerPanel<String>), findsNothing);
      // Escape from a reopened picker returns focus to the field.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TfEntityPickerPanel<String>), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(TfEntityPickerPanel<String>), findsOneWidget);
    });

    testWidgets('None clears to null', (tester) async {
      setView(tester, const Size(800, 800));
      String? value = 'work';
      var calls = 0;
      await tester.pumpWidget(
        tfHarness(
          single(
            value: value,
            onChanged: (v) {
              calls++;
              value = v;
            },
          ),
        ),
      );
      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No project'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(value, isNull);
    });

    testWidgets('multi: toggles report live; Done closes', (tester) async {
      setView(tester, const Size(800, 800));
      final reported = <List<String>>[];
      await tester.pumpWidget(
        tfHarness(multi(onChanged: reported.add)),
      );
      await tester.tap(find.text('Add tags'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pump();
      await tester.tap(find.text('Tax return 2026'));
      await tester.pump();
      expect(reported, [
        ['home'],
        ['home', 'tax'],
      ]);
      expect(find.byType(TfEntityPickerPanel<String>), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(TfEntityPickerPanel<String>), findsNothing);
    });

    testWidgets('multi with inline create', (tester) async {
      setView(tester, const Size(800, 800));
      final reported = <List<String>>[];
      await tester.pumpWidget(
        tfHarness(
          multi(
            onChanged: reported.add,
            onCreate: (n) async =>
                TfEntityOption<String>(value: 'new-$n', label: n),
          ),
        ),
      );
      await tester.tap(find.text('Add tags'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'fresh');
      await tester.pump();
      await tester.tap(find.text('Create "fresh"'));
      await tester.pumpAndSettle();
      expect(reported.last, ['new-fresh']);
    });

    testWidgets('Android: search sheet with create', (tester) async {
      setView(tester, const Size(390, 844));
      final reported = <List<String>>[];
      await tester.pumpWidget(
        tfHarness(
          multi(
            onChanged: reported.add,
            onCreate: (n) async =>
                TfEntityOption<String>(value: 'new-$n', label: n),
          ),
          platform: TargetPlatform.android,
        ),
      );
      await tester.tap(find.text('Add tags'));
      await tester.pumpAndSettle();
      expect(find.byType(TfSheetSurface), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'fresh');
      await tester.pump();
      await tester.tap(find.text('Create "fresh"'));
      await tester.pumpAndSettle();
      expect(reported.last, ['new-fresh']);
    });
  });
}
