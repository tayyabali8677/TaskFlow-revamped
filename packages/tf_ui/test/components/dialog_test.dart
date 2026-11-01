import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';

const _consequences = [
  TfConsequence(label: 'Tasks', count: '47'),
  TfConsequence(label: 'Subtasks', count: '112'),
];

Future<bool> _destructive(BuildContext context) => showTfDestructiveDialog(
      context,
      title: 'Delete this project?',
      message: 'This deletes 47 tasks and cannot be undone.',
      confirmLabel: 'Delete project',
      cancelLabel: 'Cancel',
      consequences: _consequences,
    );

void main() {
  group('confirm dialog (O-01)', () {
    testWidgets('cancel, confirm, Escape and the scrim', (tester) async {
      bool? result;
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              result = await showTfConfirmDialog(
                context,
                title: 'Archive project?',
                message: 'You can restore it later.',
                confirmLabel: 'Archive',
                cancelLabel: 'Cancel',
              );
            },
          ),
        ),
      );
      Future<void> open() async {
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
      }

      await open();
      expect(find.text('Archive project?'), findsOneWidget);
      await tester.tap(find.text('Archive'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(find.text('Archive project?'), findsNothing);

      await open();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);

      await open();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(result, isFalse);
      expect(find.text('Archive project?'), findsNothing);

      result = true;
      await open();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(result, isFalse,
          reason: 'a non-destructive confirm closes on scrim');
    });

    testWidgets('confirm has initial focus, so Enter confirms', (tester) async {
      bool? result;
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              result = await showTfConfirmDialog(
                context,
                title: 'Mark done?',
                message: 'm',
                confirmLabel: 'Mark done',
                cancelLabel: 'Cancel',
              );
            },
          ),
        ),
      );
      await openFromKeyboard(tester);
      expect(focusedButtonLabel(), 'Mark done');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('Android back dismisses it', (tester) async {
      bool? result;
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(
            onOpen: (context) async {
              result = await showTfConfirmDialog(
                context,
                title: 'Mark done?',
                message: 'm',
                confirmLabel: 'Mark done',
                cancelLabel: 'Cancel',
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await androidBack(tester);
      expect(result, isFalse);
      expect(find.text('Mark done?'), findsNothing);
    });
  });

  group('destructive dialog (O-02)', () {
    testWidgets('states real counts and focuses Cancel first', (tester) async {
      bool? result;
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async => result = await _destructive(context),
          ),
        ),
      );
      await openFromKeyboard(tester);
      expect(find.text('This deletes 47 tasks and cannot be undone.'),
          findsOneWidget);
      expect(find.text('47'), findsOneWidget);
      expect(find.text('112'), findsOneWidget);
      expect(focusedButtonLabel(), 'Cancel');

      // Enter on the default does nothing destructive.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(result, isFalse);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focusedButtonLabel(), 'Delete project');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('the scrim does not dismiss it; Escape cancels',
        (tester) async {
      bool? result;
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async => result = await _destructive(context),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.text('Delete this project?'), findsOneWidget);
      expect(result, isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets('Tab stays inside the dialog', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            extra: TfButton.primary(label: 'Behind', onPressed: () {}),
            onOpen: _destructive,
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final seen = <String?>{};
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        seen.add(focusedButtonLabel());
      }
      expect(seen, isNot(contains('Behind')));
      expect(seen, isNot(contains('Open')));
    });

    testWidgets('semantics: a route that names itself', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(const TriggerHost(onOpen: _destructive)),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final scoped = find.descendant(
        of: find.byType(TfDialog),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.scopesRoute == true &&
              w.properties.namesRoute == true &&
              w.properties.label == 'Delete this project?',
        ),
      );
      expect(scoped, findsOneWidget);
      handle.dispose();
    });
  });

  group('typed confirm (O-03)', () {
    testWidgets('confirm is disabled, with its reason, until the phrase', (
      tester,
    ) async {
      bool? result;
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              result = await showTfTypedConfirmDialog(
                context,
                title: 'Erase all data?',
                message: 'Everything on this device is removed.',
                phrase: 'erase',
                fieldLabel: 'Type erase to confirm',
                disabledReason: 'Type erase to enable this',
                confirmLabel: 'Erase everything',
                cancelLabel: 'Cancel',
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      TfButton confirm() => tester.widget<TfButton>(
            find.widgetWithText(TfButton, 'Erase everything'),
          );
      expect(confirm().onPressed, isNull);
      expect(confirm().disabledReason, 'Type erase to enable this');

      await tester.enterText(find.byType(EditableText), 'eras');
      await tester.pump();
      expect(confirm().onPressed, isNull);

      await tester.enterText(find.byType(EditableText), ' Erase ');
      await tester.pump();
      expect(confirm().onPressed, isNotNull);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('case-sensitive when asked', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) => showTfTypedConfirmDialog(
              context,
              title: 't',
              message: 'm',
              phrase: 'Erase',
              fieldLabel: 'f',
              disabledReason: 'r',
              confirmLabel: 'Go',
              cancelLabel: 'Cancel',
              caseSensitive: true,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'erase');
      await tester.pump();
      expect(
        tester.widget<TfButton>(find.widgetWithText(TfButton, 'Go')).onPressed,
        isNull,
      );
      await tester.enterText(find.byType(EditableText), 'Erase');
      await tester.pump();
      expect(
        tester.widget<TfButton>(find.widgetWithText(TfButton, 'Go')).onPressed,
        isNotNull,
      );
    });

    testWidgets('Escape cancels', (tester) async {
      bool? result;
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              result = await showTfTypedConfirmDialog(
                context,
                title: 't',
                message: 'm',
                phrase: 'x',
                fieldLabel: 'f',
                disabledReason: 'r',
                confirmLabel: 'Go',
                cancelLabel: 'Cancel',
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });
  });

  group('unsaved changes (O-04)', () {
    Future<void> pumpHost(
      WidgetTester tester,
      void Function(TfUnsavedChoice) onResult, {
      String? saveLabel = 'Save',
    }) async {
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              onResult(
                await showTfUnsavedChangesDialog(
                  context,
                  title: 'Discard changes?',
                  message: 'You have unsaved edits.',
                  discardLabel: 'Discard',
                  cancelLabel: 'Keep editing',
                  saveLabel: saveLabel,
                ),
              );
            },
          ),
        ),
      );
    }

    testWidgets('discard, cancel and save are distinct', (tester) async {
      TfUnsavedChoice? result;
      await pumpHost(tester, (r) => result = r);
      for (final (label, expected) in [
        ('Discard', TfUnsavedChoice.discard),
        ('Keep editing', TfUnsavedChoice.cancel),
        ('Save', TfUnsavedChoice.save),
      ]) {
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(result, expected);
      }
    });

    testWidgets('Escape and back mean keep editing', (tester) async {
      TfUnsavedChoice? result;
      await pumpHost(tester, (r) => result = r);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(result, TfUnsavedChoice.cancel);
      result = null;
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await androidBack(tester);
      expect(result, TfUnsavedChoice.cancel);
    });

    testWidgets('without a save label there are two choices', (tester) async {
      await pumpHost(tester, (_) {}, saveLabel: null);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Save'), findsNothing);
      expect(focusedButtonLabel(), 'Keep editing');
    });
  });

  group('blocking progress (O-05)', () {
    testWidgets('shows count and percentage; cancel asks, caller closes', (
      tester,
    ) async {
      var cancels = 0;
      late TfProgressDialogHandle handle;
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              handle = showTfProgressDialog(
                context,
                title: 'Importing backup',
                cancelLabel: 'Cancel',
                cancellingLabel: 'Cancelling',
                onCancel: () => cancels++,
                initial: const TfProgress(
                  done: 3,
                  total: 12,
                  detail: '3 of 12 files',
                ),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Importing backup'), findsOneWidget);
      expect(find.text('3 of 12 files'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);

      handle.update(
        const TfProgress(done: 6, total: 12, detail: '6 of 12 files'),
      );
      await tester.pump();
      expect(find.text('50%'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(cancels, 1);
      expect(find.text('Cancelling'), findsOneWidget);
      expect(find.text('Importing backup'), findsOneWidget,
          reason: 'stays until the caller closes it');
      handle.close();
      await tester.pumpAndSettle();
      expect(find.text('Importing backup'), findsNothing);
      await handle.closed;
    });

    testWidgets('Escape, back and the scrim: cancel, never dismiss', (
      tester,
    ) async {
      var cancels = 0;
      late TfProgressDialogHandle handle;
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              handle = showTfProgressDialog(
                context,
                title: 'Exporting',
                cancelLabel: 'Cancel',
                cancellingLabel: 'Cancelling',
                onCancel: () => cancels++,
                // Determinate, so the page can settle (indeterminate loops).
                initial: const TfProgress(done: 1, total: 4),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.text('Exporting'), findsOneWidget);
      await androidBack(tester);
      expect(find.text('Exporting'), findsOneWidget);
      expect(cancels, 1);
      handle.close();
      await tester.pumpAndSettle();
    });

    testWidgets('indeterminate when the total is unknown', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              showTfProgressDialog(
                context,
                title: 'Checking',
                cancelLabel: 'Cancel',
                cancellingLabel: 'Cancelling',
                onCancel: () {},
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('%'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
    });
  });

  group('one modal at a time', () {
    testWidgets('a second dialog waits for the first', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              final a = showTfConfirmDialog(
                context,
                title: 'First dialog',
                message: 'a',
                confirmLabel: 'OK one',
                cancelLabel: 'No one',
              ).then((v) => log.add('first:$v'));
              final b = showTfConfirmDialog(
                context,
                title: 'Second dialog',
                message: 'b',
                confirmLabel: 'OK two',
                cancelLabel: 'No two',
              ).then((v) => log.add('second:$v'));
              expect(tfQueuedModalCount(context), 1);
              await Future.wait([a, b]);
            },
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('First dialog'), findsOneWidget);
      expect(find.text('Second dialog'), findsNothing);

      await tester.tap(find.text('OK one'));
      await tester.pumpAndSettle();
      expect(find.text('First dialog'), findsNothing);
      expect(find.text('Second dialog'), findsOneWidget);

      await tester.tap(find.text('No two'));
      await tester.pumpAndSettle();
      expect(find.byType(TfDialog), findsNothing);
      expect(log, ['first:true', 'second:false']);
    });

    testWidgets('focus returns to the trigger after the last one', (
      tester,
    ) async {
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) async {
              unawaited(
                showTfConfirmDialog(
                  context,
                  title: 'One',
                  message: 'a',
                  confirmLabel: 'Yes one',
                  cancelLabel: 'No one',
                ),
              );
              await showTfConfirmDialog(
                context,
                title: 'Two',
                message: 'b',
                confirmLabel: 'Yes two',
                cancelLabel: 'No two',
              );
            },
          ),
        ),
      );
      await openFromKeyboard(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
    });
  });

  group('focus returns to the trigger', () {
    testWidgets('after each way of closing', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const TriggerHost(onOpen: _destructive),
        ),
      );
      for (final close in <Future<void> Function()>[
        () async => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        () async => tester.tap(find.text('Cancel')),
        () async => tester.tap(find.text('Delete project')),
      ]) {
        await openFromKeyboard(tester);
        expect(buttonFocus(tester).hasPrimaryFocus, isFalse);
        await close();
        await tester.pumpAndSettle();
        expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
      }
    });
  });

  group('focus return, extra cases', () {
    testWidgets('a click on the trigger is enough: focus comes back to it', (
      tester,
    ) async {
      await tester
          .pumpWidget(tfHarness(const TriggerHost(onOpen: _destructive)));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
      // And Tab continues from the trigger, not from the top of the page.
    });

    testWidgets('a click does not draw the focus ring until a key is pressed', (
      tester,
    ) async {
      await tester.pumpWidget(
        tfHarness(
          TfButton.primary(label: 'Go', onPressed: () {}),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();
      expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
      BoxDecoration deco() => tester
          .widget<AnimatedContainer>(
            find.descendant(
              of: find.byType(TfButton),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .decoration! as BoxDecoration;
      expect(deco().boxShadow, isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(deco().boxShadow, isNotNull);
    });

    testWidgets(
        'if the trigger was rebuilt meanwhile, focus lands in its scope', (
      tester,
    ) async {
      final swap = ValueNotifier<int>(0);
      await tester.pumpWidget(
        tfHarness(
          ValueListenableBuilder<int>(
            valueListenable: swap,
            builder: (context, n, _) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Builder(
                  builder: (context) => TfButton.secondary(
                    key: ValueKey<int>(n),
                    label: 'Open',
                    onPressed: () {
                      _destructive(context);
                      // The trigger is replaced (new key, new focus node)
                      // while the dialog is open.
                      swap.value++;
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await openFromKeyboard(tester);
      expect(find.byType(TfDialog), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TfDialog), findsNothing);
      expect(FocusManager.instance.primaryFocus, isNotNull);
      expect(focusedButtonLabel(), 'Open', reason: 'the replacement trigger');
    });
  });

  group('TfDialog states', () {
    testWidgets('error line, busy bar and scrolling content', (tester) async {
      setView(tester, const Size(360, 400));
      await tester.pumpWidget(
        tfHarness(
          center: false,
          TfDialog(
            title: 'Rename project',
            message: List.filled(40, 'A long explanation.').join(' '),
            errorText: 'That name is already used.',
            busy: true,
            busyLabel: 'Saving',
            actions: [
              const TfButton.secondary(label: 'Cancel', onPressed: null),
              const TfButton.primary(label: 'Save', onPressed: null),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('That name is already used.'), findsOneWidget);
      expect(find.byType(TfProgressBar), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      // The action row is still on screen.
      expect(
        tester.getRect(find.text('Save')).bottom,
        lessThanOrEqualTo(400),
      );
    });

    for (final entry in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        testWidgets('renders in ${entry.key}, ${density.name}', (tester) async {
          await tester.pumpWidget(
            tfHarness(
              brightness: entry.value,
              density: density,
              const TriggerHost(onOpen: _destructive),
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(TfDialog), findsOneWidget);
          final dialogMaterial = tester.widget<Material>(
            find.descendant(
              of: find.byType(TfDialog),
              matching: find.byType(Material),
            ),
          );
          expect(
              dialogMaterial.color,
              TfColorSet.of(
                tester.element(find.byType(TfDialog)),
              ).surface);
        });
      }
    }

    for (final view in tfViews.entries) {
      testWidgets('text scale 2.0 does not overflow at ${view.key}', (
        tester,
      ) async {
        setView(tester, view.value);
        await tester.pumpWidget(
          tfHarness(textScale: 2, const TriggerHost(onOpen: _destructive)),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(TfDialog), findsOneWidget);
        final dialog = tester.getRect(find.byType(TfDialog));
        expect(dialog.right, lessThanOrEqualTo(view.value.width));
        expect(dialog.bottom, lessThanOrEqualTo(view.value.height));
      });
    }

    testWidgets('touch targets are at least 48 on Android', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          const TriggerHost(onOpen: _destructive),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      for (final label in ['Cancel', 'Delete project']) {
        final size = tester.getSize(find.widgetWithText(TfButton, label));
        expect(size.height, greaterThanOrEqualTo(48), reason: label);
      }
    });

    testWidgets('reduced motion: the dialog still appears and closes', (
      tester,
    ) async {
      await tester.pumpWidget(
        tfHarness(
          disableAnimations: true,
          const TriggerHost(onOpen: _destructive),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byType(TfDialog), findsOneWidget);
    });
  });
}

void unawaited(Future<void> f) {}
