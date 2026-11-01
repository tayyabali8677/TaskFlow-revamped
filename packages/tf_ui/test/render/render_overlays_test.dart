/// Renders each overlay and state component to a PNG for visual review.
///
/// Writes only when `TF_RENDER_DIR` is set (a scratch directory outside the
/// repo); otherwise each case just pumps and checks nothing threw, so this
/// file is a smoke test in CI.
///
///     TF_RENDER_DIR=/tmp/tf-render flutter test test/render
library;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/overlay_support.dart';
import '../support/render_png.dart';

/// A faux task list, so a scrim has something to sit on.
final class _Behind extends StatelessWidget {
  const _Behind();

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return ColoredBox(
      color: c.background,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tasks', style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 16),
            for (final t in [
              'Prepare launch presentation',
              'Review quarterly goals',
              'Design settings page',
              'Plan Q2 strategy session',
              'Send client follow-up',
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(Symbols.check_box_outline_blank,
                        color: c.borderInteractive),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(t,
                          style: Theme.of(context).textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Widget _host(
  Future<void> Function(BuildContext) onOpen, {
  Widget? extra,
}) =>
    Stack(
      children: [
        const Positioned.fill(child: _Behind()),
        Positioned(
          left: 24,
          bottom: 16,
          child: TriggerHost(onOpen: onOpen, label: 'Open', extra: extra),
        ),
      ],
    );

Future<void> _openIt(WidgetTester tester) async {
  await tester.tap(find.text('Open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(loadTfFonts);

  for (final brightness in Brightness.values) {
    final tag = brightness.name;

    testWidgets('render: dialogs ($tag)', (tester) async {
      final scenes = <String, Future<void> Function(BuildContext)>{
        'dialog-confirm': (c) => showTfConfirmDialog(
              c,
              title: 'Archive this project?',
              message:
                  'It will be hidden from your active projects. You can restore it later from the archive.',
              confirmLabel: 'Archive project',
              cancelLabel: 'Cancel',
            ),
        'dialog-destructive': (c) => showTfDestructiveDialog(
              c,
              title: 'Delete Website redesign?',
              message:
                  'This permanently deletes the project and everything in it. This cannot be undone.',
              confirmLabel: 'Delete project',
              cancelLabel: 'Cancel',
              consequences: const [
                TfConsequence(label: 'Tasks', count: '47'),
                TfConsequence(label: 'Subtasks', count: '112'),
                TfConsequence(label: 'Recurring rules', count: '2'),
              ],
            ),
        'dialog-typed': (c) => showTfTypedConfirmDialog(
              c,
              title: 'Erase all data?',
              message:
                  'Every task, habit and transaction on this device is removed. Back up first if you need a copy.',
              phrase: 'erase',
              fieldLabel: 'Type erase to confirm',
              disabledReason: 'Type erase to enable this',
              confirmLabel: 'Erase everything',
              cancelLabel: 'Cancel',
            ),
        'dialog-unsaved': (c) => showTfUnsavedChangesDialog(
              c,
              title: 'Discard your changes?',
              message: 'This task has edits that are not saved yet.',
              discardLabel: 'Discard',
              cancelLabel: 'Keep editing',
              saveLabel: 'Save',
            ),
      };
      for (final e in scenes.entries) {
        await renderPng(
          tester,
          _host(e.value),
          name: e.key,
          size: const Size(640, 420),
          brightness: brightness,
          interact: _openIt,
        );
        expect(find.byType(TfDialog), findsOneWidget);
      }
    });

    testWidgets('render: dialog with typed phrase and progress ($tag)', (
      tester,
    ) async {
      await renderPng(
        tester,
        _host(
          (c) => showTfTypedConfirmDialog(
            c,
            title: 'Erase all data?',
            message: 'Every task on this device is removed.',
            phrase: 'erase',
            fieldLabel: 'Type erase to confirm',
            disabledReason: 'Type erase to enable this',
            confirmLabel: 'Erase everything',
            cancelLabel: 'Cancel',
          ),
        ),
        name: 'dialog-typed-filled',
        size: const Size(640, 400),
        brightness: brightness,
        interact: (t) async {
          await _openIt(t);
          await t.enterText(find.byType(EditableText), 'erase');
          await t.pump();
        },
      );
      await renderPng(
        tester,
        _host(
          (c) async {
            showTfProgressDialog(
              c,
              title: 'Importing backup',
              message: 'Keep TaskFlow open until this finishes.',
              cancelLabel: 'Cancel',
              cancellingLabel: 'Cancelling',
              onCancel: () {},
              initial: const TfProgress(
                done: 7480,
                total: 12000,
                detail: '7,480 of 12,000 items',
              ),
            );
          },
        ),
        name: 'dialog-progress',
        size: const Size(640, 400),
        brightness: brightness,
        interact: _openIt,
      );
      expect(find.byType(TfProgressBar), findsOneWidget);
    });

    testWidgets('render: panel and sheet ($tag)', (tester) async {
      Future<void> panel(BuildContext c) => showTfPanel<void>(
            c,
            title: 'Task details',
            closeLabel: 'Close panel',
            resizeLabel: 'Resize panel',
            builder: (ctx) => Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prepare launch presentation',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create final slides for the product launch and include metrics, roadmap and next steps.',
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  const TfSkeletonList(
                    semanticLabel: 'Loading subtasks',
                    rows: 3,
                    animate: false,
                  ),
                ],
              ),
            ),
          );
      await renderPng(
        tester,
        _host(panel),
        name: 'panel-drawer-1280',
        size: const Size(1280, 720),
        brightness: brightness,
        interact: _openIt,
      );
      await renderPng(
        tester,
        _host(panel),
        name: 'panel-route-390',
        size: const Size(390, 760),
        platform: TargetPlatform.android,
        brightness: brightness,
        interact: _openIt,
      );
      await renderPng(
        tester,
        _host(
          (c) => showTfSheet<void>(
            c,
            dismissLabel: 'Close',
            title: 'Move to',
            handleLabel: 'Resize sheet',
            snapSizes: const [0.4, 0.7, 1],
            initialSnap: 1,
            builder: (ctx) => Column(
              children: [
                for (final n in [
                  'Personal',
                  'Work',
                  'Product launch',
                  'Marketing'
                ])
                  SizedBox(
                    height: 48,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(n),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        name: 'sheet-snap',
        size: const Size(390, 760),
        platform: TargetPlatform.android,
        brightness: brightness,
        interact: _openIt,
      );
      expect(find.byType(TfSheetSurface), findsOneWidget);
    });

    testWidgets('render: menus ($tag)', (tester) async {
      final entries = <TfMenuEntry>[
        TfMenuItem(
          label: 'Edit',
          icon: Symbols.edit,
          shortcut: 'Ctrl+E',
          onSelected: () {},
        ),
        TfMenuItem(
          label: 'Duplicate',
          icon: Symbols.content_copy,
          shortcut: 'Ctrl+D',
          onSelected: () {},
        ),
        TfMenuItem(
          label: 'Move to',
          icon: Symbols.folder,
          submenu: [TfMenuItem(label: 'Personal', onSelected: () {})],
        ),
        const TfMenuItem(
          label: 'Pin',
          icon: Symbols.push_pin,
          disabledReason: 'Only open tasks can be pinned',
        ),
        const TfMenuDivider(),
        TfMenuItem(
          label: 'Delete',
          icon: Symbols.delete,
          destructive: true,
          onSelected: () {},
        ),
      ];
      await renderPng(
        tester,
        _host(
          (c) => showTfMenu(
            c,
            semanticLabel: 'Task actions',
            entries: entries,
          ),
        ),
        name: 'menu-popover',
        size: const Size(560, 420),
        brightness: brightness,
        interact: (t) async {
          await _openIt(t);
          await hoverMenuRow(t, 'Duplicate');
        },
      );
      await renderPng(
        tester,
        _host(
          (c) => showTfMenu(
            c,
            semanticLabel: 'Sort',
            entries: [
              TfMenuItem(label: 'Due date', checked: true, onSelected: () {}),
              TfMenuItem(label: 'Priority', checked: false, onSelected: () {}),
              TfMenuItem(label: 'Title', checked: false, onSelected: () {}),
            ],
          ),
        ),
        name: 'menu-checks',
        size: const Size(560, 360),
        brightness: brightness,
        interact: (t) async {
          await _openIt(t);
          // Keyboard focus ring on the first row.
          await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await t.pump();
        },
      );
      await renderPng(
        tester,
        _host(
          (c) => showTfMenuSheet(
            c,
            entries: entries,
            semanticLabel: 'Task actions',
            dismissLabel: 'Close',
            title: 'Prepare launch presentation',
          ),
        ),
        name: 'menu-sheet',
        size: const Size(390, 760),
        platform: TargetPlatform.android,
        brightness: brightness,
        interact: _openIt,
      );
    });

    testWidgets('render: toasts ($tag)', (tester) async {
      await renderPng(
        tester,
        const _Behind(),
        name: 'toasts',
        size: const Size(640, 460),
        brightness: brightness,
        interact: (t) async {
          final o = TfOverlayScope.of(t.element(find.byType(_Behind)));
          o.showToast(
            const TfToastData(
              message: 'Task completed',
              dismissLabel: 'Dismiss',
              kind: TfToastKind.success,
              persistent: true,
            ),
          );
          o.showToast(
            TfToastData(
              message: 'Project archived. Marketing moved to the archive.',
              dismissLabel: 'Dismiss',
              actionLabel: 'Undo',
              onAction: () {},
              persistent: true,
            ),
          );
          o.showToast(
            const TfToastData(
              message: 'We could not save your changes.',
              dismissLabel: 'Dismiss',
              kind: TfToastKind.error,
              persistent: true,
            ),
          );
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
        },
      );
      await renderPng(
        tester,
        const _Behind(),
        name: 'toast-progress-android',
        size: const Size(390, 640),
        platform: TargetPlatform.android,
        brightness: brightness,
        interact: (t) async {
          final o = TfOverlayScope.of(t.element(find.byType(_Behind)));
          o.showToast(
            TfToastData(
              message: 'Exporting 1,240 tasks',
              dismissLabel: 'Dismiss',
              persistent: true,
              progress: ValueNotifier<double?>(0.6),
              progressLabel: 'Exporting',
              actionLabel: 'Cancel',
              onAction: () {},
            ),
          );
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
        },
      );
    });

    testWidgets('render: banners ($tag)', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => ColoredBox(
            color: TfColorSet.of(context).background,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 12,
                children: [
                  TfBanner(
                    kind: TfBannerKind.info,
                    title: 'New calendar view available',
                    message: 'Try the week view to plan your work.',
                    actionLabel: 'Open calendar',
                    onAction: () {},
                    onDismiss: () {},
                    dismissLabel: 'Dismiss',
                  ),
                  TfBanner(
                    kind: TfBannerKind.warning,
                    title: 'Large project ahead',
                    message:
                        'This project has over 50 tasks. Consider breaking it into phases.',
                    onDismiss: () {},
                    dismissLabel: 'Dismiss',
                  ),
                  TfBanner(
                    kind: TfBannerKind.error,
                    message:
                        'Notifications are turned off, so reminders will not fire.',
                    actionLabel: 'Open settings',
                    onAction: () {},
                  ),
                  TfBanner(
                    kind: TfBannerKind.promotional,
                    message: 'You are looking at demo data.',
                    actionLabel: 'Start fresh',
                    onAction: () {},
                    onDismiss: () {},
                    dismissLabel: 'Dismiss',
                  ),
                ],
              ),
            ),
          ),
        ),
        name: 'banners',
        size: const Size(720, 420),
        brightness: brightness,
      );
    });

    testWidgets('render: empty states ($tag)', (tester) async {
      Widget cell(Widget w) => SizedBox(width: 360, height: 300, child: w);
      await renderPng(
        tester,
        Builder(
          builder: (context) => ColoredBox(
            color: TfColorSet.of(context).background,
            child: SingleChildScrollView(
              child: Wrap(
                children: [
                  cell(
                    TfEmptyState.firstUse(
                      title: 'No tasks yet',
                      message:
                          'Tasks are the things you want to get done. Add your first one to get started.',
                      actionLabel: 'Create a task',
                      onAction: () {},
                    ),
                  ),
                  cell(
                    TfEmptyState.noResults(
                      title: 'No tasks match',
                      message: 'Nothing matches "invoice" with High priority.',
                      totalLabel: '42 tasks are hidden by these filters',
                      clearLabel: 'Clear filters',
                      onClear: () {},
                    ),
                  ),
                  cell(
                    const TfEmptyState.allDone(
                      title: 'All done for today',
                      message: 'You finished everything that was due.',
                      detail: 'Tomorrow has 3 tasks.',
                    ),
                  ),
                  cell(
                    TfEmptyState.notConfigured(
                      title: 'Add an account first',
                      message: 'Transactions need an account to belong to.',
                      actionLabel: 'Add an account',
                      onAction: () {},
                    ),
                  ),
                  cell(
                    TfEmptyState.unavailable(
                      title: 'Reminders are not available',
                      message: 'This device cannot schedule notifications.',
                      actionLabel: 'Use the calendar',
                      onAction: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        name: 'empty-states',
        size: const Size(1080, 620),
        brightness: brightness,
      );
    });

    testWidgets('render: error states ($tag)', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => ColoredBox(
            color: TfColorSet.of(context).background,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        const SizedBox(
                          width: 280,
                          child: TfErrorState.field(
                            message: 'Pick a date after today.',
                          ),
                        ),
                        TfErrorState.component(
                          title: 'Could not load the chart',
                          message:
                              'Your tasks are safe on this device. Try again.',
                          retryLabel: 'Retry',
                          onRetry: () {},
                          detailsLabel: 'Details',
                          details: 'Error code TF-CHART-2001',
                        ),
                        const TfErrorState.component(
                          title: 'Could not save your changes',
                          message: 'Check your storage space, then try again.',
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: 360,
                      child: TfErrorState.screen(
                        title: 'Something went wrong',
                        message:
                            'We could not open your tasks. Your data is safe.',
                        retryLabel: 'Try again',
                        onRetry: () {},
                        secondaryLabel: 'Go back',
                        onSecondary: () {},
                        detailsLabel: 'Details',
                        details:
                            'Database file C:\\Users\\Alex\\TaskFlow\\taskflow.db\nError code TF-DB-1003',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        name: 'error-states',
        size: const Size(900, 440),
        brightness: brightness,
        interact: (t) async {
          await t.tap(find.text('Details').last);
          await t.pump(const Duration(milliseconds: 400));
        },
      );
    });

    testWidgets('render: loading states ($tag)', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => ColoredBox(
            color: TfColorSet.of(context).background,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  const TfSkeletonList(
                    semanticLabel: 'Loading tasks',
                    rows: 4,
                    twoLines: true,
                    animate: false,
                  ),
                  const TfSkeleton(
                    semanticLabel: 'Loading summary',
                    animate: false,
                    child: TfSkeletonLines(),
                  ),
                  Row(
                    spacing: 12,
                    children: [
                      Text(
                        'Open tasks',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const TfLoadingValue(
                        text: null,
                        loadingLabel: 'Loading count',
                      ),
                    ],
                  ),
                  const TfProgressBar(value: 0.62, semanticLabel: 'Migrating'),
                  const TfProgressBar(semanticLabel: 'Working'),
                ],
              ),
            ),
          ),
        ),
        name: 'loading-states',
        size: const Size(560, 520),
        brightness: brightness,
      );
    });
  }

  testWidgets('render: compact density and 2x text (light)', (tester) async {
    await renderPng(
      tester,
      _host(
        (c) => showTfDestructiveDialog(
          c,
          title: 'Delete Website redesign?',
          message: 'This permanently deletes the project and everything in it.',
          confirmLabel: 'Delete project',
          cancelLabel: 'Cancel',
          consequences: const [
            TfConsequence(label: 'Tasks', count: '47'),
            TfConsequence(label: 'Subtasks', count: '112'),
          ],
        ),
      ),
      name: 'dialog-destructive-text2x-phone',
      size: const Size(360, 640),
      platform: TargetPlatform.android,
      textScale: 2,
      interact: _openIt,
    );
    expect(tester.takeException(), isNull);
  });
}

Future<void> hoverMenuRow(WidgetTester tester, String label) async {
  final g = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await g.addPointer(location: Offset.zero);
  await g.moveTo(tester.getCenter(find.text(label)));
  await tester.pump();
}
